import 'dart:math';

import 'package:flutter/material.dart';
import '../../../core/data/health_centre_local_store.dart';
import '../../../core/domain/facility.dart';
import '../../../core/domain/worker.dart';
import '../../../core/security/offline_staff_access_service.dart';
import '../../../modules/onboarding/src/services/offline_token_file_helper.dart';

/// Offline-only staff management. No online account, backend, or modal form.
class OfflineStaffProvisionPage extends StatefulWidget {
  const OfflineStaffProvisionPage({super.key, required this.administrator});
  final Worker administrator;

  @override
  State<OfflineStaffProvisionPage> createState() =>
      _OfflineStaffProvisionPageState();
}

class _OfflineStaffProvisionPageState extends State<OfflineStaffProvisionPage> {
  List<Worker> _workers = const [];
  Facility? _facility;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final store = HealthCentreLocalStore.instance;
    final facility = await store.facility.getFacility();
    final workers = await store.workers.getWorkers();
    if (!mounted) return;
    setState(() {
      _facility = facility;
      _workers = workers.where((w) => !w.isAdmin).toList();
      _loading = false;
    });
  }

  Future<void> _openCreate() async {
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => _CreateStaffPage(administrator: widget.administrator),
    ));
    await _load();
  }

  Future<void> _openIssue(Worker worker) async {
    final facility = _facility;
    if (facility == null) return;
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => _IssueStaffFilePage(
        administrator: widget.administrator,
        facility: facility,
        worker: worker,
      ),
    ));
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Staff & Access')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Center(child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 740),
              child: ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  Text('Staff & Access',
                    style: Theme.of(context).textTheme.headlineSmall),
                  const SizedBox(height: 8),
                  const Text('Create local staff accounts and issue an '
                    'individual encrypted access file for each worker. '
                    'No internet connection is needed.'),
                  const SizedBox(height: 20),
                  if (_facility == null) ...[
                    const Text('Register your facility from the Facilities '
                      'page before creating staff access files.'),
                  ] else ...[
                    FilledButton.icon(
                      key: const Key('healthos_add_offline_staff'),
                      onPressed: _openCreate,
                      icon: const Icon(Icons.person_add_alt_1_outlined),
                      label: const Text('Add staff member'),
                    ),
                    const SizedBox(height: 18),
                    for (final worker in _workers)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(worker.displayName,
                                style: Theme.of(context).textTheme.titleMedium),
                              Text('${worker.role} · @${worker.username}'),
                              const SizedBox(height: 8),
                              OutlinedButton.icon(
                                key: Key('issue_staff_${worker.username}'),
                                onPressed: worker.active
                                    ? () => _openIssue(worker) : null,
                                icon: const Icon(Icons.file_download_outlined),
                                label: const Text('Issue access file'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    if (_workers.isEmpty)
                      Text('No staff members yet.',
                        style: TextStyle(color: scheme.onSurfaceVariant)),
                  ],
                ],
              ),
            )),
    );
  }
}

class _CreateStaffPage extends StatefulWidget {
  const _CreateStaffPage({required this.administrator});
  final Worker administrator;

  @override
  State<_CreateStaffPage> createState() => _CreateStaffPageState();
}

class _CreateStaffPageState extends State<_CreateStaffPage> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _username = TextEditingController();
  String _role = 'Staff Nurse';
  bool _saving = false;
  String? _error;

  static const _roles = [
    'Staff Nurse', 'Clinician', 'Midwife',
    'Laboratory', 'Records Officer', 'Pharmacy',
  ];

  List<WorkerPermission> _permissions(String role) {
    switch (role) {
      case 'Clinician':
        return const [
          WorkerPermission.patientRead, WorkerPermission.patientWrite,
          WorkerPermission.encounterWrite, WorkerPermission.diagnosticsOrder,
          WorkerPermission.maternalWrite, WorkerPermission.childHealthWrite,
          WorkerPermission.reportsRead,
        ];
      case 'Midwife':
        return const [
          WorkerPermission.patientRead, WorkerPermission.patientWrite,
          WorkerPermission.encounterWrite, WorkerPermission.maternalWrite,
          WorkerPermission.deliveryWrite, WorkerPermission.childHealthWrite,
          WorkerPermission.reportsRead,
        ];
      case 'Laboratory':
        return const [
          WorkerPermission.patientRead, WorkerPermission.diagnosticsProcess,
          WorkerPermission.diagnosticsVerify,
        ];
      case 'Records Officer':
        return const [
          WorkerPermission.patientRead, WorkerPermission.patientWrite,
          WorkerPermission.reportsRead,
        ];
      case 'Pharmacy':
        return const [
          WorkerPermission.patientRead, WorkerPermission.stockManage,
          WorkerPermission.stockDispense,
        ];
      default:
        return const [
          WorkerPermission.patientRead, WorkerPermission.patientWrite,
          WorkerPermission.encounterWrite, WorkerPermission.maternalWrite,
          WorkerPermission.childHealthWrite,
        ];
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _username.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    setState(() { _saving = true; _error = null; });
    try {
      final store = HealthCentreLocalStore.instance;
      final active = await store.workers.getActiveWorker();
      final facility = await store.facility.getFacility();
      if (!widget.administrator.isAdmin ||
          active?.id != widget.administrator.id || facility == null) {
        throw StateError('Sign in as a facility administrator first.');
      }
      final existing = await store.workers.getWorkers();
      final username = _username.text.trim().toLowerCase();
      if (existing.any((w) =>
          w.username.toLowerCase() == username)) {
        throw StateError('This username already exists.');
      }
      final random = Random.secure();
      final uid = List.generate(16, (_) =>
          random.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
      await store.workers.saveWorker(Worker(
        id: 'staff-$uid',
        username: username,
        displayName: _name.text.trim(),
        pinHash: '', // PIN is chosen privately during device import.
        role: _role,
        permissions: _permissions(_role),
      ));
      if (mounted) Navigator.of(context).pop();
    } catch (error) {
      if (mounted) setState(() {
        _error = error.toString().replaceFirst('StateError: ', '');
        _saving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Add staff member')),
    body: SafeArea(child: Center(child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 520),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Add staff member',
                style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 10),
              const Text('The worker chooses their own offline PIN '
                'when importing the administrator-issued file.'),
              const SizedBox(height: 22),
              TextFormField(
                key: const Key('staff_name'),
                controller: _name,
                decoration: const InputDecoration(labelText: 'Full name'),
                validator: (v) => (v?.trim().isEmpty ?? true)
                    ? 'Enter the staff name.' : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                key: const Key('staff_username'),
                controller: _username,
                decoration: const InputDecoration(labelText: 'Username'),
                validator: (v) =>
                  RegExp(r'^[a-zA-Z0-9._-]{3,40}$')
                      .hasMatch(v?.trim() ?? '')
                      ? null : 'Use 3–40 letters, numbers, dots, dashes or underscores.',
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                key: const Key('staff_role'),
                initialValue: _role,
                decoration: const InputDecoration(labelText: 'Role'),
                items: _roles.map((r) =>
                    DropdownMenuItem(value: r, child: Text(r))).toList(),
                onChanged: (v) { if (v != null) setState(() => _role = v); },
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, style: TextStyle(
                  color: Theme.of(context).colorScheme.error)),
              ],
              const SizedBox(height: 22),
              FilledButton(
                key: const Key('save_offline_staff'),
                onPressed: _saving ? null : _save,
                child: Text(_saving ? 'Saving…' : 'Create staff account'),
              ),
            ],
          ),
        ),
      ),
    ))),
  );
}

class _IssueStaffFilePage extends StatefulWidget {
  const _IssueStaffFilePage({
    required this.administrator,
    required this.facility,
    required this.worker,
  });
  final Worker administrator;
  final Facility facility;
  final Worker worker;

  @override
  State<_IssueStaffFilePage> createState() => _IssueStaffFilePageState();
}

class _IssueStaffFilePageState extends State<_IssueStaffFilePage> {
  final _adminPin = TextEditingController();
  final _signingPhrase = TextEditingController();
  final _filePassword = TextEditingController();
  bool _saving = false;
  String? _error;
  String? _fingerprint;
  String? _fileName;
  String? _downloadMessage;

  @override
  void dispose() {
    _adminPin.dispose();
    _signingPhrase.dispose();
    _filePassword.dispose();
    super.dispose();
  }

  Future<void> _issue() async {
    if (_saving) return;
    setState(() { _saving = true; _error = null; });
    try {
      if (!widget.administrator.verifyPin(_adminPin.text)) {
        throw StateError('Administrator PIN verification failed.');
      }
      final issue = await OfflineStaffAccessService.issue(
        administrator: widget.administrator,
        facility: widget.facility,
        staff: widget.worker,
        signingPassphrase: _signingPhrase.text,
        filePassword: _filePassword.text,
      );
      final status = await OfflineTokenFileHelper.downloadEncryptedText(
        filename: issue.filename,
        content: issue.fileContent,
      );
      _adminPin.clear();
      _signingPhrase.clear();
      _filePassword.clear();
      if (mounted) setState(() {
        _saving = false;
        _fingerprint = issue.verificationCode;
        _fileName = issue.filename;
        _downloadMessage = status.message;
      });
    } catch (e) {
      if (mounted) setState(() {
        _saving = false;
        _error = e.toString().replaceFirst('StateError: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Issue staff access')),
    body: SafeArea(child: Center(child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 560),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Issue staff access',
              style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 8),
            Text('${widget.worker.displayName} · @${widget.worker.username}'),
            const SizedBox(height: 12),
            const Text('The file is valid for 30 days. Keep the '
              'administrator signing passphrase private and use the same '
              'one when issuing future staff files for this facility.'),
            const SizedBox(height: 20),
            TextField(
              key: const Key('issue_admin_pin'),
              controller: _adminPin,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Your admin PIN'),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('issue_signing_phrase'),
              controller: _signingPhrase,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Private signing passphrase (20+ characters)'),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('issue_file_password'),
              controller: _filePassword,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Staff file password (20+ characters)'),
            ),
            const SizedBox(height: 12),
            const Text('Give the staff member the encrypted file, file '
              'password, and verification code through appropriately '
              'separate channels. Never share the signing passphrase.'),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: TextStyle(
                color: Theme.of(context).colorScheme.error)),
            ],
            const SizedBox(height: 20),
            FilledButton.icon(
              key: const Key('issue_offline_file'),
              onPressed: _saving ? null : _issue,
              icon: const Icon(Icons.download_outlined),
              label: Text(_saving ? 'Preparing…' : 'Download encrypted staff file'),
            ),
            if (_fingerprint != null) ...[
              const SizedBox(height: 20),
              SelectableText('Facility verification code: $_fingerprint',
                key: const Key('issued_verification_code'),
                style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 10),
              Text('File: $_fileName'),
              if (_downloadMessage != null) Text(_downloadMessage!),
              const Text('Confirm the browser/device saved the file before '
                'sharing it. Staff must enter this verification code from '
                'you, not from the access file.'),
            ],
          ],
        ),
      ),
    ))),
  );
}
