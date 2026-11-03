import 'dart:math';

import 'package:flutter/material.dart';

import '../../../core/data/health_centre_local_store.dart';
import '../../../core/domain/facility.dart';
import '../../../core/domain/worker.dart';

/// First-device setup only. This does not create an online account, pair
/// another site, or start an unverified LAN node.
class LocalFacilitySetupPage extends StatefulWidget {
  const LocalFacilitySetupPage({
    super.key,
    required this.onCompleted,
    required this.onBack,
  });

  final VoidCallback onCompleted;
  final VoidCallback onBack;

  @override
  State<LocalFacilitySetupPage> createState() => _LocalFacilitySetupPageState();
}

class _LocalFacilitySetupPageState extends State<LocalFacilitySetupPage> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _admin = TextEditingController();
  final _username = TextEditingController();
  final _pin = TextEditingController();
  final _confirm = TextEditingController();
  String _type = 'CHPS_COMPOUND';
  int _step = 0;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _admin.dispose();
    _username.dispose();
    _pin.dispose();
    _confirm.dispose();
    super.dispose();
  }

  String _newFacilityId() {
    final random = Random.secure();
    final suffix = List.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
    return 'local-$suffix';
  }

  Future<void> _create() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() { _saving = true; _error = null; });
    try {
      final store = HealthCentreLocalStore.instance;
      // Never overwrite a previously provisioned site, even if its worker
      // profile is incomplete. That requires an authorised recovery flow.
      if (await store.facility.getFacility() != null ||
          (await store.workers.getWorkers()).isNotEmpty) {
        throw StateError(
          'This device already contains facility or staff information. '
          'Use account recovery; local setup cannot overwrite these records.',
        );
      }
      final facility = Facility(
        id: _newFacilityId(),
        name: _name.text.trim(),
        district: '',
        community: '',
        country: 'Ghana',
        ownership: 'Not specified',
        facilityType: _type,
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
      final worker = Worker(
        id: 'admin-${facility.id}',
        displayName: _admin.text.trim(),
        username: _username.text.trim().toLowerCase(),
        pinHash: Worker.hashPin(_pin.text),
        role: 'Facility Administrator',
        permissions: WorkerPermission.values,
      );
      await store.facility.saveFacility(facility);
      await store.workers.saveWorker(worker);
      if (!mounted) return;
      _pin.clear();
      _confirm.clear();
      widget.onCompleted(); // Show PIN login; do not auto-authenticate.
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('StateError: ', '');
        _saving = false;
      });
    }
  }

  Widget _field(
    String label,
    TextEditingController controller, {
    required Key key,
    bool secret = false,
    TextInputType? inputType,
    String? Function(String?)? validator,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: TextFormField(
      key: key,
      controller: controller,
      keyboardType: inputType,
      obscureText: secret,
      textInputAction: TextInputAction.next,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
      validator: validator,
    ),
  );

  String? _required(String? input) =>
      input == null || input.trim().isEmpty
          ? 'This field is required.'
          : null;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Set up HealthOS'),
      leading: IconButton(
        tooltip: _step == 0 ? 'Back to welcome' : 'Previous step',
        icon: const Icon(Icons.arrow_back),
        onPressed: _saving ? null : () {
          if (_step == 0) {
            widget.onBack();
          } else {
            setState(() { _step = 0; _error = null; });
          }
        },
      ),
    ),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 540),
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              20, 24, 20,
              24 + MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    _step == 0 ? 'Your facility' : 'Local administrator',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  Text(_step == 0
                      ? 'Step 1 of 2. Start using this device without an email or internet connection.'
                      : 'Step 2 of 2. Create a username and PIN for your local administrator.'),
                  const SizedBox(height: 24),
                  if (_step == 0) ...[
                    _field(
                      'Facility name', _name,
                      key: const Key('local_facility_name'),
                      validator: _required,
                    ),
                    DropdownButtonFormField<String>(
                      key: const Key('local_facility_type'),
                      initialValue: _type,
                      decoration: const InputDecoration(
                        labelText: 'Facility type',
                        border: OutlineInputBorder(),
                      ),
                      isExpanded: true,
                      items: const [
                        DropdownMenuItem(
                          value: 'CHPS_COMPOUND',
                          child: Text('CHPS compound'),
                        ),
                        DropdownMenuItem(
                          value: 'HEALTH_CENTRE',
                          child: Text('Health centre'),
                        ),
                        DropdownMenuItem(
                          value: 'CLINIC',
                          child: Text('Clinic'),
                        ),
                      ],
                      onChanged: (value) {
                        if (value != null) setState(() => _type = value);
                      },
                    ),
                    const SizedBox(height: 20),
                    FilledButton(
                      key: const Key('local_facility_continue'),
                      onPressed: () {
                        if (_name.text.trim().isEmpty) {
                          _formKey.currentState!.validate();
                          return;
                        }
                        setState(() { _step = 1; _error = null; });
                      },
                      child: const Text('Continue'),
                    ),
                  ] else ...[
                    _field(
                      'Administrator name', _admin,
                      key: const Key('local_admin_name'),
                      validator: _required,
                    ),
                    _field(
                      'Username', _username,
                      key: const Key('local_admin_username'),
                      validator: (v) =>
                        RegExp(r'^[a-zA-Z0-9._-]{3,40}$').hasMatch(
                            v?.trim() ?? '')
                          ? null
                          : 'Use 3–40 letters, digits, dots, dashes or underscores.',
                    ),
                    _field(
                      'PIN (at least 6 digits)', _pin,
                      key: const Key('local_admin_pin'),
                      secret: true,
                      inputType: TextInputType.number,
                      validator: (v) =>
                          RegExp(r'^\d{6,}$').hasMatch(v ?? '')
                            ? null
                            : 'Use 6 or more digits.',
                    ),
                    _field(
                      'Confirm PIN', _confirm,
                      key: const Key('local_admin_confirm_pin'),
                      secret: true,
                      inputType: TextInputType.number,
                      validator: (v) =>
                          v == _pin.text ? null : 'PINs do not match.',
                    ),
                    const Text(
                      'Local setup creates an account only on this device. '
                      'Joining another site requires separately verified enrolment. '
                      'Paid modules and network sharing are not activated here.',
                    ),
                    const SizedBox(height: 18),
                    if (_error != null) ...[
                      Text(
                        _error!,
                        key: const Key('local_setup_error'),
                        style: TextStyle(color: Theme.of(context).colorScheme.error),
                      ),
                      const SizedBox(height: 12),
                    ],
                    FilledButton(
                      key: const Key('local_setup_create'),
                      onPressed: _saving ? null : _create,
                      child: Text(_saving ? 'Creating…' : 'Create facility'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
