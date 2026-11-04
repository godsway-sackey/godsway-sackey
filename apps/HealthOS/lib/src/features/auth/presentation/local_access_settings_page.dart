import 'dart:math';

import 'package:flutter/material.dart';
import 'package:gs_admin/gs_admin.dart';

import '../../../core/data/health_centre_local_store.dart';
import '../../../core/domain/worker.dart';
import '../../../features/settings/presentation/settings_screen.dart';
import '../../../features/settings/presentation/settings_tool_screens.dart';
import '../../../shared/widgets/responsive_scaffold.dart';
import 'healthos_facility_settings_page.dart';

/// Bridges the shared gs_admin settings shell to HealthOS's *existing*
/// authoritative local Worker store. Never creates a second GsAuthService.
class HealthOsLocalAccessSettingsPage extends StatefulWidget {
  const HealthOsLocalAccessSettingsPage({
    super.key,
    required this.administrator,
    required this.onSignOut,
  });

  final Worker administrator;
  final Future<void> Function() onSignOut;

  @override
  State<HealthOsLocalAccessSettingsPage> createState() =>
      _HealthOsLocalAccessSettingsPageState();
}

class _HealthOsLocalAccessSettingsPageState
    extends State<HealthOsLocalAccessSettingsPage> {
  Worker? _currentWorker;
  int _userCount = 0;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    final store = HealthCentreLocalStore.instance;
    final active = await store.workers.getActiveWorker();
    final users = await store.workers.getWorkers();
    if (mounted) setState(() {
      _currentWorker = active;
      _userCount = users.length;
    });
  }

  Future<void> _openProfile() async {
    await Navigator.of(context).push<void>(MaterialPageRoute(
      builder: (_) => const _HealthOsProfilePage(),
    ));
    await _reload();
  }

  Future<void> _openUsers() async {
    await Navigator.of(context).push<void>(MaterialPageRoute(
      builder: (_) => HealthOsLocalUsersPage(
        administrator: widget.administrator,
      ),
    ));
    await _reload();
  }

  Future<bool> _verifiedAdmin() async {
    final active =
        await HealthCentreLocalStore.instance.workers.getActiveWorker();
    return active != null && active.active && active.isAdmin &&
        active.id == widget.administrator.id;
  }

  Future<void> _openFacilitySettings() async {
    if (!await _verifiedAdmin()) return;
    final facility =
        await HealthCentreLocalStore.instance.facility.getFacility();
    if (!mounted || facility == null) return;
    await Navigator.of(context).push<void>(MaterialPageRoute(
      builder: (_) => HealthOsFacilitySettingsPage(
        facility: facility, administrator: widget.administrator),
    ));
  }

  Future<void> _openDataTools() async {
    if (!await _verifiedAdmin() || !mounted) return;
    await Navigator.of(context).push<void>(MaterialPageRoute(
      builder: (_) => SettingsScreen(
        toolsOnly: true,
        onNavigate: (_) => Navigator.of(context).maybePop(),
        onResetData: () => _signOut(),
        onLogout: _signOut,
      ),
    ));
  }

  Future<void> _openTraining() async {
    if (!await _verifiedAdmin() || !mounted ||
        !HealthCentreLocalStore.instance.safetyGate.isEvaluation) return;
    final store = HealthCentreLocalStore.instance;
    await Navigator.of(context).push<void>(MaterialPageRoute(
      builder: (_) => TrainingDataScreen(
        seed: () async {
          if (!store.safetyGate.isEvaluation) {
            throw StateError('Training is not enabled for live clinical data.');
          }
          await store.seedEvaluationData();
          await store.reload();
        },
        clear: () async {
          if (!store.safetyGate.isEvaluation) {
            throw StateError('Training is not enabled for live clinical data.');
          }
          final accepted = await showDialog<bool>(
            context: context,
            builder: (ctx) => AlertDialog(
              title: const Text('Clear synthetic training records?'),
              content: const Text('Only flagged training records should '
                  'be cleared. Verify this device is in evaluation mode.'),
              actions: [
                TextButton(onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('Cancel')),
                FilledButton(onPressed: () => Navigator.pop(ctx, true),
                  child: const Text('Clear training records')),
              ],
            ),
          );
          if (accepted != true) return;
          await store.clearTrainingData();
          await store.reload();
        },
      ),
    ));
  }

  Future<void> _signOut() async {
    // Remove any nested Settings tools before invalidating the session.
    if (mounted) Navigator.of(context).popUntil((route) => route.isFirst);
    await widget.onSignOut();
  }

  @override
  Widget build(BuildContext context) {
    final current = _currentWorker;
    if (current == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    return GsAccessSettingsScreen(
      key: const Key('healthos_shared_account_settings'),
      appName: 'HealthOS',
      displayName: current.displayName,
      roleName: current.role,
      primaryColor: Theme.of(context).colorScheme.primary,
      onOpenProfile: _openProfile,
      onOpenUserManagement: current.isAdmin ? _openUsers : null,
      userCount: current.isAdmin ? _userCount : null,
      onOpenFacilitySettings: current.isAdmin ? _openFacilitySettings : null,
      onOpenDataTools: current.isAdmin ? _openDataTools : null,
      onOpenTraining: current.isAdmin &&
          HealthCentreLocalStore.instance.safetyGate.isEvaluation
          ? _openTraining : null,
      onSignOut: _signOut,
    );
  }
}

class _HealthOsProfilePage extends StatefulWidget {
  const _HealthOsProfilePage();

  @override
  State<_HealthOsProfilePage> createState() =>
      _HealthOsProfilePageState();
}

class _HealthOsProfilePageState extends State<_HealthOsProfilePage> {
  final _name = TextEditingController();
  final _currentPin = TextEditingController();
  final _newPin = TextEditingController();
  final _confirmPin = TextEditingController();
  Worker? _worker;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final worker =
        await HealthCentreLocalStore.instance.workers.getActiveWorker();
    if (!mounted) return;
    _name.text = worker?.displayName ?? '';
    setState(() => _worker = worker);
  }

  @override
  void dispose() {
    _name.dispose();
    _currentPin.dispose();
    _newPin.dispose();
    _confirmPin.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || _worker == null) return;
    setState(() { _saving = true; _error = null; });
    try {
      final store = HealthCentreLocalStore.instance;
      final active = await store.workers.getActiveWorker();
      if (active == null || active.id != _worker!.id ||
          !active.verifyPin(_currentPin.text.trim())) {
        throw StateError('Enter your correct current PIN.');
      }
      final name = _name.text.trim();
      if (name.isEmpty) throw StateError('Enter your name.');
      final nextPin = _newPin.text.trim();
      if (nextPin.isNotEmpty) {
        if (!RegExp(r'^\d{6}$').hasMatch(nextPin) ||
            nextPin != _confirmPin.text.trim()) {
          throw StateError('Enter and confirm a new 6-digit PIN.');
        }
      }
      final updated = Worker(
        id: active.id,
        displayName: name,
        username: active.username,
        pinHash: nextPin.isEmpty ? active.pinHash : Worker.hashPin(nextPin),
        permissions: active.permissions,
        active: active.active,
        role: active.role,
        accessScope: active.accessScope,
      );
      await store.workers.saveWorker(updated);
      await store.workers.setActiveWorker(updated);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) setState(() {
        _saving = false;
        _error = e.toString().replaceFirst('StateError: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profile Manager')),
      body: SafeArea(child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 540),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text('Profile Manager',
                style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 18),
              TextField(
                key: const Key('healthos_profile_name'),
                controller: _name,
                decoration: const InputDecoration(labelText: 'Full name'),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('healthos_profile_current_pin'),
                controller: _currentPin,
                obscureText: true,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Current PIN *'),
              ),
              const SizedBox(height: 20),
              Text('Change PIN (optional)',
                style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 12),
              TextField(
                key: const Key('healthos_profile_new_pin'),
                controller: _newPin,
                obscureText: true,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'New 6-digit PIN'),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('healthos_profile_confirm_pin'),
                controller: _confirmPin,
                obscureText: true,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Confirm new PIN'),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, style: TextStyle(
                  color: Theme.of(context).colorScheme.error)),
              ],
              const SizedBox(height: 22),
              FilledButton(
                key: const Key('healthos_save_profile'),
                onPressed: _saving || _worker == null ? null : _save,
                child: Text(_saving ? 'Saving…' : 'Save profile'),
              ),
            ],
          ),
        ),
      )),
    );
  }
}

/// Local staff accounts for the currently provisioned facility. The clinical
/// repository remains the only source of truth, including salted PIN hashes.
/// Personal-device issuance/import is a separate, independently verified flow.
class HealthOsLocalUsersPage extends StatefulWidget {
  const HealthOsLocalUsersPage({
    super.key,
    required this.administrator,
  });

  final Worker administrator;

  @override
  State<HealthOsLocalUsersPage> createState() =>
      _HealthOsLocalUsersPageState();
}

class _HealthOsLocalUsersPageState extends State<HealthOsLocalUsersPage> {
  List<Worker> _users = const [];
  String? _facilityName;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final store = HealthCentreLocalStore.instance;
    final facility = await store.facility.getFacility();
    final users = await store.workers.getWorkers();
    if (mounted) setState(() {
      _users = users;
      _facilityName = facility?.name;
      _loading = false;
    });
  }

  Future<bool> _isAuthorized() async {
    final active =
        await HealthCentreLocalStore.instance.workers.getActiveWorker();
    return active != null && active.isAdmin && active.active &&
        active.id == widget.administrator.id;
  }

  Future<void> _edit([Worker? existing]) async {
    if (!await _isAuthorized()) return;
    await Navigator.of(context).push<void>(MaterialPageRoute(
      builder: (_) => _HealthOsUserForm(
        administrator: widget.administrator,
        existing: existing,
      ),
    ));
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (!widget.administrator.isAdmin) {
      return const Scaffold(
        body: Center(child: Text('Administrator access required.')),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('User Management'),
        actions: [
          IconButton(
            key: const Key('healthos_add_user'),
            tooltip: 'Add user',
            icon: const Icon(Icons.person_add_alt_1_outlined),
            onPressed: _loading || _facilityName == null
                ? null : () => _edit(),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Center(child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text('User Management',
                    style: theme.textTheme.headlineSmall),
                  const SizedBox(height: 6),
                  Text(_facilityName ?? 'No registered facility'),
                  const SizedBox(height: 10),
                  const Text('Local accounts have a 6-digit PIN and '
                    'assigned clinical permissions. The administrator '
                    'controls who can access this device.'),
                  const SizedBox(height: 18),
                  if (_facilityName == null)
                    const Card(child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('Register a facility before adding staff.'),
                    )),
                  if (_error != null)
                    Text(_error!, style: TextStyle(
                      color: theme.colorScheme.error)),
                  for (final worker in _users)
                    Card(child: ListTile(
                      key: Key('healthos_user_${worker.id}'),
                      leading: Icon(worker.isAdmin
                          ? Icons.shield_outlined : Icons.person_outline),
                      title: Text(worker.displayName),
                      subtitle: Text(
                        '@${worker.username} · ${worker.role} · '
                        '${worker.active ? "Active" : "Disabled"}'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: _facilityName == null
                          ? null : () => _edit(worker),
                    )),
                ],
              ),
            )),
    );
  }
}

/// Use a single small form for create, update, status and PIN reset. Changes
/// require the signed-in administrator's current PIN, never a browser token.
class _HealthOsUserForm extends StatefulWidget {
  const _HealthOsUserForm({
    required this.administrator,
    this.existing,
  });

  final Worker administrator;
  final Worker? existing;

  @override
  State<_HealthOsUserForm> createState() => _HealthOsUserFormState();
}

class _HealthOsUserFormState extends State<_HealthOsUserForm> {
  late final TextEditingController _name;
  late final TextEditingController _username;
  final _adminPin = TextEditingController();
  final _pin = TextEditingController();
  final _confirm = TextEditingController();
  late String _role;
  late bool _active;
  bool get _requiresSensitiveConfirmation {
    final existing = widget.existing;
    if (existing == null) return _role == 'Facility Administrator';
    return _role != existing.role || _active != existing.active ||
        _pin.text.trim().isNotEmpty;
  }
  bool _saving = false;
  String? _error;

  static const _roles = <String>[
    'Staff Nurse',
    'Clinician',
    'Midwife',
    'Laboratory',
    'Records Officer',
    'Pharmacy',
    'Facility Administrator',
  ];

  static List<WorkerPermission> _permissions(String role) {
    switch (role) {
      case 'Facility Administrator':
        return WorkerPermission.values;
      case 'Clinician':
        return const [
          WorkerPermission.patientRead, WorkerPermission.patientWrite,
          WorkerPermission.encounterWrite, WorkerPermission.diagnosticsOrder,
          WorkerPermission.reportsRead,
        ];
      case 'Midwife':
        return const [
          WorkerPermission.patientRead, WorkerPermission.patientWrite,
          WorkerPermission.maternalWrite, WorkerPermission.deliveryWrite,
          WorkerPermission.childHealthWrite,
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
  void initState() {
    super.initState();
    final worker = widget.existing;
    _name = TextEditingController(text: worker?.displayName ?? '');
    _username = TextEditingController(text: worker?.username ?? '');
    // Existing clinical roles must never be silently replaced by a
    // default role when an administrator merely edits a staff account.
    _role = worker?.role ?? 'Staff Nurse';
    _active = worker?.active ?? true;
  }

  @override
  void dispose() {
    _name.dispose();
    _username.dispose();
    _adminPin.dispose();
    _pin.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() { _saving = true; _error = null; });
    try {
      final store = HealthCentreLocalStore.instance;
      final activeAdmin = await store.workers.getActiveWorker();
      final facility = await store.facility.getFacility();
      if (activeAdmin == null || !activeAdmin.isAdmin ||
          !activeAdmin.active ||
          activeAdmin.id != widget.administrator.id) {
        throw StateError('Administrator session is no longer valid.');
      }
      if (_requiresSensitiveConfirmation &&
          !activeAdmin.verifyPin(_adminPin.text.trim())) {
        throw StateError('Confirm your own PIN to approve this sensitive change.');
      }
      if (facility == null) {
        throw StateError('Register the facility first.');
      }
      final name = _name.text.trim();
      final username = _username.text.trim().toLowerCase();
      if (name.isEmpty || !RegExp(r'^[a-z0-9._-]{3,50}$').hasMatch(username)) {
        throw StateError('Enter a name and username (3–50 characters).');
      }
      if (username == 'admin' && _role != 'Facility Administrator') {
        throw StateError('The username admin is reserved.');
      }
      final existingWorkers = await store.workers.getWorkers();
      if (existingWorkers.any((w) => w.id != widget.existing?.id &&
          w.username.toLowerCase() == username)) {
        throw StateError('This username already exists.');
      }
      final current = widget.existing;
      if (current != null && current.id == activeAdmin.id &&
          (!_active || _role != current.role)) {
        throw StateError('Use your profile to change your own details; '
            'you cannot remove your own admin access.');
      }
      final adminCount = existingWorkers.where(
        (w) => w.isAdmin && w.active).length;
      if (current != null && current.isAdmin && current.active &&
          (adminCount <= 1) &&
          (!_active || _role != current.role)) {
        throw StateError('The last active administrator cannot be disabled '
            'or demoted.');
      }
      final newPin = _pin.text.trim();
      if (current == null || newPin.isNotEmpty) {
        if (!RegExp(r'^\d{6}$').hasMatch(newPin) ||
            newPin != _confirm.text.trim()) {
          throw StateError('Enter and confirm a 6-digit local PIN.');
        }
      }
      final random = Random.secure();
      final generatedId = List<String>.generate(
        16, (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
      ).join();
      final id = current?.id ?? 'worker-$generatedId';
      final updated = Worker(
        id: id,
        username: username,
        displayName: name,
        pinHash: newPin.isEmpty ? current!.pinHash : Worker.hashPin(newPin),
        role: _role,
        permissions: _role == current?.role
            ? current!.permissions : _permissions(_role),
        active: _active,
        accessScope: current?.accessScope ?? 'both',
      );
      await store.workers.saveWorker(updated);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) setState(() {
        _saving = false;
        _error = e.toString().replaceFirst('StateError: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final creating = widget.existing == null;
    return Scaffold(
      appBar: AppBar(
        title: Text(creating ? 'Add User' : 'Edit User'),
      ),
      body: SafeArea(child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 540),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(creating ? 'Add User' : 'Edit User',
                style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 16),
              TextField(
                key: const Key('healthos_user_name'),
                controller: _name,
                decoration: const InputDecoration(labelText: 'Full name'),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('healthos_user_username'),
                controller: _username,
                decoration: const InputDecoration(labelText: 'Username'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                key: const Key('healthos_user_role'),
                initialValue: _role,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Role'),
                items: [
                  if (!_roles.contains(_role))
                    DropdownMenuItem(value: _role, child: Text(_role)),
                  ..._roles.map((role) => DropdownMenuItem(
                    value: role, child: Text(role))),
                ],
                onChanged: (role) {
                  if (role != null) setState(() => _role = role);
                },
              ),
              if (!creating) ...[
                const SizedBox(height: 8),
                SwitchListTile.adaptive(
                  key: const Key('healthos_user_active'),
                  title: const Text('Active user'),
                  value: _active,
                  onChanged: (active) => setState(() => _active = active),
                ),
              ],
              const SizedBox(height: 16),
              Text(creating ? 'Set a local PIN' : 'Reset local PIN (optional)',
                style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 12),
              TextField(
                key: const Key('healthos_user_pin'),
                controller: _pin,
                keyboardType: TextInputType.number,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: creating ? '6-digit PIN' : 'New 6-digit PIN'),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('healthos_user_confirm_pin'),
                controller: _confirm,
                keyboardType: TextInputType.number,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Confirm PIN'),
              ),
              if (_requiresSensitiveConfirmation) ...[
                const SizedBox(height: 20),
                Text(
                  'Sensitive change: confirm your own administrator PIN.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 8),
                TextField(
                  key: const Key('healthos_user_admin_pin'),
                  controller: _adminPin,
                  keyboardType: TextInputType.number,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Your administrator PIN'),
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: 14),
                Text(_error!, style: TextStyle(
                  color: Theme.of(context).colorScheme.error)),
              ],
              const SizedBox(height: 18),
              FilledButton(
                key: const Key('healthos_save_user'),
                onPressed: _saving ? null : _save,
                child: Text(_saving ? 'Saving…' : 'Save user'),
              ),
              const SizedBox(height: 12),
              Text('This account is local to this device. Access on another '
                'device requires a separately verified facility access file.',
                style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
      )),
    );
  }
}
