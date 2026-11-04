import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../../core/data/health_centre_local_store.dart';
import '../../../core/data/local_storage_adapter.dart';
import '../../../core/domain/facility.dart';
import '../../../core/domain/worker.dart';

/// An on-device administration directory. Only the primary facility has a
/// clinical store. Additional sites are directory records, NOT working
/// clinical stations, until independently isolated storage and LAN pairing
/// have been implemented and verified.
class HealthOsLocalAdminHome extends StatefulWidget {
  const HealthOsLocalAdminHome({
    super.key,
    required this.administrator,
    required this.primaryFacility,
    required this.onPrimaryFacilityAdded,
    required this.onOpenClinical,
    required this.onSignOut,
  });

  final Worker administrator;
  final Facility? primaryFacility;
  final Future<void> Function(Facility) onPrimaryFacilityAdded;
  final VoidCallback onOpenClinical;
  final Future<void> Function() onSignOut;

  @override
  State<HealthOsLocalAdminHome> createState() => _HealthOsLocalAdminHomeState();
}

class _HealthOsLocalAdminHomeState extends State<HealthOsLocalAdminHome> {
  static const _key = 'healthos_admin_site_directory_v1';

  final _facilityForm = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _region = TextEditingController();
  final _district = TextEditingController();
  final _subdistrict = TextEditingController();
  final _organisation = TextEditingController();
  String _type = 'CHPS_COMPOUND';
  String _ownership = 'Government';
  String _mode = 'single';
  List<Map<String, String>> _sites = [];
  bool _loading = true;
  bool _saving = false;
  bool _showAdd = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _read();
  }

  @override
  void dispose() {
    _name.dispose();
    _region.dispose();
    _district.dispose();
    _subdistrict.dispose();
    _organisation.dispose();
    super.dispose();
  }

  Future<void> _read() async {
    final raw = await LocalStorageAdapter.getString(_key);
    var sites = <Map<String, String>>[];
    var mode = 'single';
    var organisation = '';
    if (raw != null && raw.isNotEmpty) {
      try {
        final json = jsonDecode(raw) as Map<String, dynamic>;
        mode = json['mode'] == 'multi' ? 'multi' : 'single';
        organisation = json['organisation']?.toString() ?? '';
        sites = (json['sites'] as List<dynamic>? ?? []).whereType<Map>()
            .map((value) => Map<String, String>.from(
              value.map((k, v) => MapEntry(k.toString(), v.toString()))))
            .toList();
      } catch (_) {
        // Malformed directory must not be overwritten without recovery.
        if (mounted) {
          setState(() {
            _error = 'The saved facility directory could not be read. '
                'No changes will be written until it is recovered.';
            _loading = false;
          });
        }
        return;
      }
    }
    final primary = widget.primaryFacility;
    if (primary != null) {
      // The typed, persisted Facility record is authoritative for the
      // primary site; older directory entries can lack reporting columns.
      final primaryEntry = <String, String>{
        'id': primary.id,
        'name': primary.name,
        'type': primary.facilityType,
        'ownership': primary.ownership,
        'region': primary.region,
        'district': primary.district,
        'subdistrict': primary.subdistrict,
      };
      final index = sites.indexWhere((site) => site['id'] == primary.id);
      if (index < 0) {
        sites.insert(0, primaryEntry);
      } else {
        sites[index] = {...sites[index], ...primaryEntry};
      }
    }
    if (!mounted) return;
    _organisation.text = organisation;
    setState(() {
      _sites = sites;
      _mode = sites.length > 1 ? 'multi' : mode;
      _loading = false;
    });
  }

  String _id() {
    final r = Random.secure();
    return 'site-${List.generate(16,
        (_) => r.nextInt(256).toRadixString(16).padLeft(2, '0')).join()}';
  }

  Future<void> _persist(List<Map<String, String>> sites,
      {String? mode, String? organisation}) async {
    await LocalStorageAdapter.setString(
      _key,
      jsonEncode({
        'schema': 1,
        'mode': mode ?? _mode,
        'organisation': organisation ?? _organisation.text.trim(),
        'sites': sites,
      }),
    );
  }

  Future<void> _setMode(String? mode) async {
    if (!widget.administrator.isAdmin || mode == null || _saving ||
        _error != null) return;
    // Do not hide site entries by switching back to single-site mode.
    if (mode == 'single' && _sites.length > 1) return;
    await _persist(_sites, mode: mode);
    if (mounted) setState(() => _mode = mode);
  }

  Future<void> _saveFacility() async {
    if (_saving || _error != null ||
        !widget.administrator.isAdmin ||
        !_facilityForm.currentState!.validate()) return;
    if (_mode == 'single' && _sites.isNotEmpty) return;
    setState(() { _saving = true; _error = null; });
    try {
      final id = _id();
      final entry = <String, String>{
        'id': id,
        'name': _name.text.trim(),
        'type': _type,
        'ownership': _ownership,
        'region': _region.text.trim(),
        'district': _district.text.trim(),
        'subdistrict': _subdistrict.text.trim(),
      };
      if (_sites.any((s) => s['name']?.toLowerCase() ==
              entry['name']!.toLowerCase())) {
        throw StateError('A facility with this name is already listed.');
      }
      var primary = widget.primaryFacility;
      if (primary == null) {
        // First and only live clinical store. Never bind it to a second
        // facility: clinical records would otherwise be mixed between sites.
        primary = Facility(
          id: id,
          name: entry['name']!,
          region: entry['region']!,
          district: entry['district']!,
          subdistrict: entry['subdistrict']!,
          community: '',
          country: 'Ghana',
          ownership: entry['ownership']!,
          facilityType: entry['type']!,
          hefraLicenceNumber: '',
          nhiaProviderCode: '',
          evaluationMode: true,
          licenceEvidence: '',
          stationCount: 1,
          observationBedCount: 0,
          capabilities: const FacilityCapabilities(
            opd: true,
            diagnostics: false,
            anc: false,
            pnc: false,
            cwc: false,
            immunisation: false,
            familyPlanning: false,
            authorisedDelivery: false,
            observationBeds: false,
            nhisClaims: false,
          ),
          createdAt: DateTime.now(),
        );
        // Recheck persisted state to prevent overwriting another site.
        if (await HealthCentreLocalStore.instance.facility.getFacility() != null) {
          throw StateError('Another facility is already provisioned here.');
        }
        await HealthCentreLocalStore.instance.facility.saveFacility(primary);
        await widget.onPrimaryFacilityAdded(primary);
      }
      final next = [..._sites, entry];
      await _persist(next);
      if (!mounted) return;
      _name.clear();
      _region.clear();
      _district.clear();
      _subdistrict.clear();
      _type = 'CHPS_COMPOUND';
      _ownership = 'Government';
      setState(() {
        _sites = next;
        _saving = false;
        _showAdd = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString().replaceFirst('StateError: ', '');
          _saving = false;
        });
      }
    }
  }

  Widget _facilityTile(Map<String, String> site) {
    final provisioned = site['id'] == widget.primaryFacility?.id;
    return Card(
      child: ListTile(
        leading: Icon(provisioned
          ? Icons.local_hospital_outlined
          : Icons.apartment_outlined),
        title: Text(site['name'] ?? 'Facility'),
        subtitle: Text(
          '${site['type'] ?? 'Type not recorded'} • '
          '${site['ownership'] ?? 'Ownership not recorded'}\n'
          '${site['region'] ?? 'Region not recorded'} / '
          '${site['district'] ?? 'District not recorded'} / '
          '${site['subdistrict'] ?? 'Sub-district not recorded'}\n'
          '${provisioned ? 'Local clinical station' : 'Directory only • separate clinical provisioning required'}',
        ),
        trailing: provisioned
          ? TextButton(
              key: const Key('healthos_open_primary_clinical'),
              onPressed: widget.onOpenClinical,
              child: const Text('Open Clinical'))
          : const Icon(Icons.lock_outline),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.administrator.isAdmin) {
      return const Scaffold(
        body: Center(child: Text('Administrator access required.')),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('HealthOS Administration'),
        actions: [
          IconButton(
            key: const Key('healthos_admin_sign_out'),
            onPressed: widget.onSignOut,
            tooltip: 'Sign out',
            icon: const Icon(Icons.logout_outlined),
          ),
        ],
      ),
      body: _loading
        ? const Center(child: CircularProgressIndicator())
        : Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 780),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                  Text('Welcome, ${widget.administrator.displayName}',
                    style: Theme.of(context).textTheme.headlineSmall),
                  const SizedBox(height: 8),
                  const Text('Set up your facilities here. There is no '
                      'separate account portal to complete for local use.'),
                  const SizedBox(height: 22),
                  Text('How will you use HealthOS?',
                    style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 10),
                  Wrap(
                    key: const Key('healthos_site_mode'),
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('Single site'),
                        selected: _mode == 'single',
                        onSelected: (_) => _setMode('single'),
                      ),
                      ChoiceChip(
                        label: const Text('Multiple sites'),
                        selected: _mode == 'multi',
                        onSelected: (_) => _setMode('multi'),
                      ),
                    ],
                  ),
                  if (_mode == 'multi') ...[
                    const SizedBox(height: 14),
                    TextField(
                      key: const Key('healthos_organisation_name'),
                      controller: _organisation,
                      decoration: const InputDecoration(
                        labelText: 'Organisation name (optional)',
                        border: OutlineInputBorder(),
                      ),
                      onSubmitted: (value) =>
                        _persist(_sites, organisation: value),
                    ),
                    const SizedBox(height: 8),
                    const Text('You can list several sites, but only the '
                        'primary site on this device has a clinical store. '
                        'Other sites require independently isolated '
                        'storage and verified provisioning.'),
                  ],
                  const SizedBox(height: 26),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text('Facilities',
                        style: Theme.of(context).textTheme.titleLarge),
                      FilledButton.icon(
                        key: const Key('healthos_admin_add_facility'),
                        onPressed: (_mode == 'single' && _sites.isNotEmpty)
                            ? null : () => setState(() => _showAdd = !_showAdd),
                        icon: const Icon(Icons.add),
                        label: const Text('Add facility'),
                      ),
                    ],
                  ),
                  if (_sites.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 18),
                      child: Text('No facility added yet. Create your first '
                          'facility to prepare this device for a clinical station.'),
                    ),
                  for (final site in _sites) _facilityTile(site),
                  if (_showAdd) ...[
                    const SizedBox(height: 18),
                    Form(
                      key: _facilityForm,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextFormField(
                            key: const Key('healthos_admin_facility_name'),
                            controller: _name,
                            decoration: const InputDecoration(
                              labelText: 'Facility name',
                              border: OutlineInputBorder(),
                            ),
                            validator: (v) => v == null || v.trim().isEmpty
                                ? 'Enter the facility name.' : null,
                          ),
                          const SizedBox(height: 12),
                          DropdownButtonFormField<String>(
                            key: const Key('healthos_admin_facility_type'),
                            initialValue: _type,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Facility type',
                              border: OutlineInputBorder(),
                            ),
                            items: const [
                              DropdownMenuItem(value: 'CHPS_COMPOUND',
                                  child: Text('CHPS compound')),
                              DropdownMenuItem(value: 'HEALTH_CENTRE',
                                  child: Text('Health centre')),
                              DropdownMenuItem(value: 'CLINIC',
                                  child: Text('Clinic')),
                            ],
                            onChanged: (value) {
                              if (value != null) setState(() => _type = value);
                            },
                          ),
                          const SizedBox(height: 12),
                          DropdownButtonFormField<String>(
                            key: const Key('healthos_admin_ownership'),
                            initialValue: _ownership,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Ownership *',
                              border: OutlineInputBorder(),
                            ),
                            items: const [
                              DropdownMenuItem(value: 'Government',
                                  child: Text('Government')),
                              DropdownMenuItem(value: 'Private',
                                  child: Text('Private')),
                              DropdownMenuItem(value: 'Faith-based',
                                  child: Text('Faith-based')),
                              DropdownMenuItem(value: 'NGO',
                                  child: Text('NGO')),
                              DropdownMenuItem(value: 'Quasi-government',
                                  child: Text('Quasi-government')),
                              DropdownMenuItem(value: 'Other',
                                  child: Text('Other')),
                            ],
                            onChanged: (value) {
                              if (value != null) {
                                setState(() => _ownership = value);
                              }
                            },
                            validator: (value) =>
                                value == null || value.trim().isEmpty
                                    ? 'Select facility ownership.' : null,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            key: const Key('healthos_admin_region'),
                            controller: _region,
                            textCapitalization: TextCapitalization.words,
                            decoration: const InputDecoration(
                              labelText: 'Region *',
                              border: OutlineInputBorder(),
                            ),
                            validator: (value) =>
                                value == null || value.trim().isEmpty
                                    ? 'Enter the region.' : null,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            key: const Key('healthos_admin_district'),
                            controller: _district,
                            textCapitalization: TextCapitalization.words,
                            decoration: const InputDecoration(
                              labelText: 'District *',
                              border: OutlineInputBorder(),
                            ),
                            validator: (value) =>
                                value == null || value.trim().isEmpty
                                    ? 'Enter the district.' : null,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            key: const Key('healthos_admin_subdistrict'),
                            controller: _subdistrict,
                            textCapitalization: TextCapitalization.words,
                            decoration: const InputDecoration(
                              labelText: 'Sub-district *',
                              border: OutlineInputBorder(),
                            ),
                            validator: (value) =>
                                value == null || value.trim().isEmpty
                                    ? 'Enter the sub-district.' : null,
                          ),
                          const SizedBox(height: 14),
                          FilledButton(
                            key: const Key('healthos_admin_save_facility'),
                            onPressed: _saving ? null : _saveFacility,
                            child: Text(_saving ? 'Saving…' : 'Save facility'),
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (_error != null) ...[
                    const SizedBox(height: 16),
                    Text(_error!, key: const Key('healthos_admin_error'),
                      style: TextStyle(color: Theme.of(context).colorScheme.error)),
                  ],
                  const SizedBox(height: 20),
                  const Text('Clinical use is still a controlled preview. '
                      'No LAN server, remote sync or multi-site record '
                      'replication has been enabled.'),
                  ],
                ),
              ),
            ),
          ),
    );
  }
}
