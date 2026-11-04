import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../../core/data/health_centre_local_store.dart';
import '../../../core/data/local_storage_adapter.dart';
import '../../../core/domain/facility.dart';
import '../../../core/domain/worker.dart';
import '../../../shared/widgets/workstation_ui.dart';
import 'local_access_settings_page.dart';
import 'healthos_facility_settings_page.dart';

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
  final _community = TextEditingController();
  final _location = TextEditingController();
  String? _editingSiteId;
  final _organisation = TextEditingController();
  String _type = 'CHPS_COMPOUND';
  String _ownership = 'Government';
  String _mode = 'single';
  List<Map<String, String>> _sites = [];
  bool _loading = true;
  bool _directoryUnreadable = false;
  bool _saving = false;
  bool _showAdd = false;
  int _section = 0;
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
    _community.dispose();
    _location.dispose();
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
            _directoryUnreadable = true;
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
        'community': primary.community,
        'locationDescription': primary.locationDescription,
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

  Future<void> _saveFacility() async {
    if (_saving || _directoryUnreadable || !widget.administrator.isAdmin ||
        !_facilityForm.currentState!.validate()) return;
    setState(() { _saving = true; _error = null; });
    try {
      final store = HealthCentreLocalStore.instance;
      final active = await store.workers.getActiveWorker();
      if (active == null || active.id != widget.administrator.id ||
          !active.isAdmin || !active.active) {
        throw StateError('An authenticated administrator is required.');
      }
      final editing = _editingSiteId;
      final id = editing ?? _id();
      final entry = <String, String>{
        'id': id,
        'name': _name.text.trim(),
        'type': _type,
        'ownership': _ownership,
        'region': _region.text.trim(),
        'district': _district.text.trim(),
        'subdistrict': _subdistrict.text.trim(),
        'community': _community.text.trim(),
        'locationDescription': _location.text.trim(),
      };
      if (_sites.any((s) => s['id'] != id &&
          s['name']?.toLowerCase() == entry['name']!.toLowerCase())) {
        throw StateError('A facility with that name is already listed.');
      }
      // The clinical store is intentionally singular. A second directory
      // entry is administrative metadata, never a second clinical tenant.
      var primary = await store.facility.getFacility();
      if (editing != null) {
        if (!_sites.any((s) => s['id'] == editing)) {
          throw StateError('Facility record was not found.');
        }
        if (primary?.id == editing) {
          final updated = primary!.copyWith(
            name: entry['name'],
            facilityType: entry['type'],
            ownership: entry['ownership'],
            region: entry['region'],
            district: entry['district'],
            subdistrict: entry['subdistrict'],
            community: entry['community'],
            locationDescription: entry['locationDescription'],
          );
          await store.facility.saveFacility(updated);
          await widget.onPrimaryFacilityAdded(updated);
        }
      } else if (primary == null && _sites.isEmpty) {
        // Register the first live clinical facility; never overwrite an
        // existing clinical facility when adding an administrative site.
        final created = Facility(
          id: id,
          name: entry['name']!,
          region: entry['region']!,
          district: entry['district']!,
          subdistrict: entry['subdistrict']!,
          community: entry['community']!,
          locationDescription: entry['locationDescription']!,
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
            opd: true, diagnostics: false, anc: false, pnc: false,
            cwc: false, immunisation: false, familyPlanning: false,
            authorisedDelivery: false, observationBeds: false,
            nhisClaims: false,
          ),
          createdAt: DateTime.now(),
        );
        if (await store.facility.getFacility() != null) {
          throw StateError('Another clinical facility already exists.');
        }
        await store.facility.saveFacility(created);
        await widget.onPrimaryFacilityAdded(created);
        primary = created;
      }
      final next = editing == null
          ? [..._sites, entry]
          : _sites.map((site) => site['id'] == editing
              ? {...site, ...entry} : site).toList();
      await _persist(next, mode: next.length > 1 ? 'multi' : 'single');
      if (!mounted) return;
      _name.clear();
      _region.clear();
      _district.clear();
      _subdistrict.clear();
      _community.clear();
      _location.clear();
      setState(() {
        _sites = next;
        _mode = next.length > 1 ? 'multi' : 'single';
        _saving = false;
        _showAdd = false;
        _editingSiteId = null;
      });
    } catch (e) {
      if (mounted) setState(() {
        _error = e.toString().replaceFirst('StateError: ', '');
        _saving = false;
      });
    }
  }

  Future<void> _openUserManagement() async {
    final active = await HealthCentreLocalStore.instance.workers
        .getActiveWorker();
    if (!mounted || active == null || !active.isAdmin ||
        active.id != widget.administrator.id) return;
    await Navigator.of(context).push<void>(MaterialPageRoute(
      builder: (_) => HealthOsLocalUsersPage(administrator: active),
    ));
    if (mounted) setState(() {});
  }

  void _openSettings() {
    Navigator.of(context).push<void>(MaterialPageRoute(
      builder: (_) => HealthOsLocalAccessSettingsPage(
        administrator: widget.administrator,
        onSignOut: widget.onSignOut,
      ),
    ));
  }

  Widget _facilityTile(Map<String, String> site) {
    final provisioned = site['id'] == widget.primaryFacility?.id;
    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ListTile(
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
              '${site['community']?.isNotEmpty == true ? site['community'] : 'Community not recorded'}'
              '${site['locationDescription']?.isNotEmpty == true ? ' • ${site['locationDescription']}' : ''}\n'
              '${provisioned ? "Local clinical facility" : "Directory only • clinical records are not shared"}',
            ),
            trailing: provisioned
                ? null : const Icon(Icons.lock_outline),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            child: Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                TextButton.icon(
                  key: Key('healthos_edit_facility_${site['id']}'),
                  onPressed: () => _editFacility(site),
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Edit profile'),
                ),
                if (provisioned) ...[
                  TextButton.icon(
                    key: const Key('healthos_facility_settings'),
                    onPressed: () {
                      final facility = widget.primaryFacility;
                      if (facility == null) return;
                      Navigator.of(context).push<void>(MaterialPageRoute(
                        builder: (_) => HealthOsFacilitySettingsPage(
                          facility: facility,
                          administrator: widget.administrator,
                        ),
                      ));
                    },
                    icon: const Icon(Icons.tune_outlined),
                    label: const Text('Facility Settings'),
                  ),
                  TextButton.icon(
                    key: const Key('healthos_facility_manage_users'),
                    onPressed: _openUserManagement,
                    icon: const Icon(Icons.group_outlined),
                    label: const Text('Manage users'),
                  ),
                  TextButton.icon(
                    key: const Key('healthos_open_primary_clinical'),
                    onPressed: widget.onOpenClinical,
                    icon: const Icon(Icons.medical_services_outlined),
                    label: const Text('Open Clinical'),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _selectSection(int index) {
    setState(() {
      _section = index;
      if (index != 1) _showAdd = false;
    });
  }

  void _openAddFacility() {
    if (_saving || _directoryUnreadable) return;
    _name.clear();
    _region.clear();
    _district.clear();
    _subdistrict.clear();
    _community.clear();
    _location.clear();
    setState(() {
      _section = 1;
      _showAdd = true;
      _editingSiteId = null;
      _error = null;
      _type = 'CHPS_COMPOUND';
      _ownership = 'Government';
    });
  }

  void _editFacility(Map<String, String> site) {
    if (_saving || _directoryUnreadable) return;
    _name.text = site['name'] ?? '';
    _region.text = site['region'] ?? '';
    _district.text = site['district'] ?? '';
    _subdistrict.text = site['subdistrict'] ?? '';
    _community.text = site['community'] ?? '';
    _location.text = site['locationDescription'] ?? '';
    setState(() {
      _section = 1;
      _showAdd = true;
      _editingSiteId = site['id'];
      _error = null;
      _type = site['type'] ?? 'CHPS_COMPOUND';
      _ownership = site['ownership'] ?? 'Government';
    });
  }

  Widget _overview() => ListView(
        key: const Key('healthos_admin_overview'),
        padding: const EdgeInsets.all(24),
        children: [
          Text('HealthOS Overview',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          const Text('Facility administration'),
          const SizedBox(height: 20),
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton.icon(
              key: const Key('healthos_admin_add_facility'),
              onPressed: _directoryUnreadable ? null : _openAddFacility,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add facility'),
            ),
          ),
          const SizedBox(height: 20),
          WorkstationGroup(children: [
            WorkstationRow(
              key: const Key('admin_overview_facilities'),
              icon: Icons.apartment_outlined,
              title: 'Registered Facilities',
              value: '${_sites.length}',
              onTap: () => _selectSection(1),
            ),
          ]),
          if (_sites.isEmpty) ...[
            const SizedBox(height: 14),
            const Text('Register the facility to manage its users and '
              'clinical workspace.'),
          ],
        ],
      );

  Widget _facilities() => ListView(
        key: const Key('healthos_admin_facilities'),
        padding: const EdgeInsets.all(24),
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 12,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text('Facilities',
                style: Theme.of(context).textTheme.headlineSmall),
              FilledButton.icon(
                key: const Key('healthos_admin_add_facility'),
                onPressed: _directoryUnreadable ? null : _openAddFacility,
                icon: const Icon(Icons.add),
                label: const Text('Add facility'),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (_sites.isEmpty && !_showAdd)
            const WorkstationGroup(children: [
              Padding(
                padding: EdgeInsets.all(22),
                child: Text('No registered facilities on this device.'),
              ),
            ]),
                  if (_showAdd) ...[
                    const SizedBox(height: 18),
                    Text(
                      _editingSiteId == null
                          ? (_sites.isEmpty ? 'Register clinical facility'
                              : 'Add facility to directory')
                          : 'Edit facility profile',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    if (_editingSiteId == null && _sites.isNotEmpty)
                      const Padding(
                        padding: EdgeInsets.only(top: 8, bottom: 12),
                        child: Text('Additional facilities are directory-only '
                            'until isolated clinical storage is available. '
                            'Patient records will not be shared.'),
                      ),
                    const SizedBox(height: 12),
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
                          const SizedBox(height: 12),
                          TextFormField(
                            key: const Key('healthos_admin_community'),
                            controller: _community,
                            textCapitalization: TextCapitalization.words,
                            decoration: const InputDecoration(
                              labelText: 'Community / locality *',
                              border: OutlineInputBorder(),
                            ),
                            validator: (value) =>
                                value == null || value.trim().isEmpty
                                    ? 'Enter the community.' : null,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            key: const Key('healthos_admin_location'),
                            controller: _location,
                            textCapitalization: TextCapitalization.sentences,
                            decoration: const InputDecoration(
                              labelText: 'Address / landmark (optional)',
                              border: OutlineInputBorder(),
                            ),
                          ),
                          const SizedBox(height: 14),
                          FilledButton(
                            key: const Key('healthos_admin_save_facility'),
                            onPressed: _saving ? null : _saveFacility,
                            child: Text(_saving ? 'Saving…' :
                                _editingSiteId == null ? 'Save facility' : 'Save changes'),
                          ),
                          const SizedBox(height: 8),
                          TextButton(
                            onPressed: _saving ? null : () => setState(() {
                              _showAdd = false;
                              _editingSiteId = null;
                            }),
                            child: const Text('Cancel'),
                          ),
                        ],
                      ),
                    ),
                  ],

          for (final site in _sites) _facilityTile(site),
          if (_error != null) ...[
            const SizedBox(height: 14),
            Text(_error!, key: const Key('healthos_admin_error'),
              style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ],
        ],
      );

  Widget _currentSection() =>
      _section == 1 ? _facilities() : _overview();

  @override
  Widget build(BuildContext context) {
    if (!widget.administrator.isAdmin) {
      return const Scaffold(
        body: Center(child: Text('Administrator access required.')),
      );
    }
    final wide = MediaQuery.sizeOf(context).width >= 720;
    const destinations = [
      NavigationDestination(
        icon: Icon(Icons.dashboard_outlined),
        selectedIcon: Icon(Icons.dashboard),
        label: 'Overview'),
      NavigationDestination(
        icon: Icon(Icons.apartment_outlined),
        selectedIcon: Icon(Icons.apartment),
        label: 'Facilities'),
    ];
    return Scaffold(
      appBar: AppBar(
        title: const Text('Administration'),
        centerTitle: true,
        leading: widget.primaryFacility != null &&
                widget.administrator.canAccessClinical
            ? IconButton(
                key: const Key('healthos_admin_back_to_clinical'),
                tooltip: 'Back to Clinical',
                icon: const Icon(Icons.arrow_back),
                onPressed: widget.onOpenClinical,
              )
            : null,
        actions: [
          IconButton(
            key: const Key('healthos_admin_top_settings'),
            onPressed: _openSettings,
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined),
          ),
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
          : wide
              ? Row(children: [
                  NavigationRail(
                    selectedIndex: _section,
                    onDestinationSelected: _selectSection,
                    labelType: NavigationRailLabelType.all,
                    destinations: const [
                      NavigationRailDestination(
                        icon: Icon(Icons.dashboard_outlined),
                        selectedIcon: Icon(Icons.dashboard),
                        label: Text('Overview')),
                      NavigationRailDestination(
                        icon: Icon(Icons.apartment_outlined),
                        selectedIcon: Icon(Icons.apartment),
                        label: Text('Facilities')),
                    ],
                  ),
                  const VerticalDivider(width: 1),
                  Expanded(child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1180),
                      child: _currentSection(),
                    ),
                  )),
                ])
              : Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1180),
                    child: _currentSection(),
                  ),
                ),
      bottomNavigationBar: wide || _loading ? null : SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 7, 12, 10),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(36),
            child: NavigationBar(
              height: 72,
              selectedIndex: _section,
              onDestinationSelected: _selectSection,
              destinations: destinations,
            ),
          ),
        ),
      ),
    );
  }
}
