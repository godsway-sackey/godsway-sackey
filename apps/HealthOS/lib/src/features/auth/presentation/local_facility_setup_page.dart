import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'healthos_pin_pad.dart';

import '../../../core/data/health_centre_local_store.dart';
import '../../../core/domain/worker.dart';

/// First-use administrator enrolment. Facility selection is deliberately
/// deferred to the authenticated administration workspace.
class LocalFacilitySetupPage extends StatefulWidget {
  const LocalFacilitySetupPage({
    super.key,
    required this.onCompleted,
    required this.onBack,
  });

  /// The PIN is passed in memory only, so the host can verify the new
  /// persisted PBKDF2 hash before beginning the current administrative session.
  final Future<void> Function(String username, String pin) onCompleted;
  final VoidCallback onBack;

  @override
  State<LocalFacilitySetupPage> createState() => _LocalFacilitySetupPageState();
}

class _LocalFacilitySetupPageState extends State<LocalFacilitySetupPage> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _username = TextEditingController();
  final _pin = TextEditingController();
  final _confirm = TextEditingController();
  bool _saving = false;
  bool _editingConfirmPin = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _username.dispose();
    _pin.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final store = HealthCentreLocalStore.instance;
      // Never overwrite a partially enrolled workstation or existing site.
      if ((await store.workers.getWorkers()).isNotEmpty ||
          await store.facility.getFacility() != null) {
        throw StateError('This device already contains local setup data. '
            'Use an authorised account or recovery instead.');
      }
      final username = _username.text.trim().toLowerCase();
      final pin = _pin.text;
      final id = List.generate(
        16,
        (_) => Random.secure().nextInt(256).toRadixString(16).padLeft(2, '0'),
      ).join();
      final worker = Worker(
        id: 'healthos-admin-$id',
        displayName: _name.text.trim(),
        username: username,
        pinHash: Worker.hashPin(pin),
        role: 'HealthOS Administrator',
        permissions: WorkerPermission.values,
      );
      await store.workers.saveWorker(worker);
      // No facility is invented, no cloud account is provisioned, and no
      // clinical permissions are added during administrator enrolment.
      await widget.onCompleted(username, pin);
      _pin.clear();
      _confirm.clear();
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString().replaceFirst('StateError: ', '');
          _saving = false;
        });
      }
    }
  }

  Widget _entry(
    String label,
    TextEditingController controller, {
    required Key key,
    bool secure = false,
    String? Function(String?)? validator,
  }) => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: TextFormField(
          key: key,
          controller: controller,
          obscureText: secure,
          keyboardType: secure ? TextInputType.number : TextInputType.text,
          inputFormatters: secure
              ? [FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(6)]
              : null,
          onTap: secure ? () => setState(
              () => _editingConfirmPin = controller == _confirm) : null,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(
            labelText: label,
            border: const OutlineInputBorder(),
          ),
          validator: validator,
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('Set up HealthOS'),
          leading: IconButton(
            tooltip: 'Back',
            icon: const Icon(Icons.arrow_back),
            onPressed: _saving ? null : widget.onBack,
          ),
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 500),
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  20, 24, 20, 24 + MediaQuery.viewInsetsOf(context).bottom),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('Create administrator',
                          style: Theme.of(context).textTheme.headlineSmall),
                      const SizedBox(height: 8),
                      const Text('Create the first administrator offline. '
                          'Register your facility inside HealthOS. '
                          'No email or internet connection is required.'),
                      const SizedBox(height: 24),
                      _entry('Administrator name', _name,
                          key: const Key('local_admin_name'),
                          validator: (v) =>
                              v == null || v.trim().isEmpty
                                  ? 'Enter your name.' : null),
                      _entry('Username', _username,
                          key: const Key('local_admin_username'),
                          validator: (v) =>
                              RegExp(r'^[a-zA-Z0-9._-]{3,40}$')
                                      .hasMatch(v?.trim() ?? '')
                                  ? null
                                  : 'Use 3–40 letters, numbers, dots, dashes or underscores.'),
                      _entry('PIN (6 digits)', _pin,
                          key: const Key('local_admin_pin'),
                          secure: true,
                          validator: (v) =>
                              RegExp(r'^\d{6}),
                      _entry('Confirm PIN', _confirm,
                          key: const Key('local_admin_confirm_pin'),
                          secure: true,
                          validator: (v) => v == _pin.text
                              ? null : 'PINs do not match.'),
                      Text(
                        _editingConfirmPin
                          ? 'Keypad: Confirm PIN' : 'Keypad: Administrator PIN',
                        style: Theme.of(context).textTheme.bodySmall,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      HealthOsPinPad(
                        key: const Key('healthos_setup_keypad'),
                        controller: _editingConfirmPin ? _confirm : _pin,
                        enabled: !_saving,
                      ),
                      const SizedBox(height: 12),
                      const Text('PIN is stored only as a salted PBKDF2 '
                          'hash. It unlocks this device offline.',
                          textAlign: TextAlign.center),
                      if (_error != null) ...[
                        const SizedBox(height: 12),
                        Text(_error!,
                          key: const Key('local_setup_error'),
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ],
                      const SizedBox(height: 20),
                      FilledButton(
                        key: const Key('local_setup_create'),
                        onPressed: _saving ? null : _create,
                        child: Text(_saving ? 'Creating…' : 'Create administrator'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}
).hasMatch(v ?? '')
                                  ? null : 'Use exactly 6 digits.'),
                      _entry('Confirm PIN', _confirm,
                          key: const Key('local_admin_confirm_pin'),
                          secure: true,
                          validator: (v) => v == _pin.text
                              ? null : 'PINs do not match.'),
                      const Text('The PIN is stored only as a salted PBKDF2 '
                          'hash. You will use it to unlock this device later.'),
                      if (_error != null) ...[
                        const SizedBox(height: 12),
                        Text(_error!,
                          key: const Key('local_setup_error'),
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ],
                      const SizedBox(height: 20),
                      FilledButton(
                        key: const Key('local_setup_create'),
                        onPressed: _saving ? null : _create,
                        child: Text(_saving ? 'Creating…' : 'Create administrator'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}
