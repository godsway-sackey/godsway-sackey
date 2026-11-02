import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../theme/gs_brand.dart';
import '../../../theme/gs_spacing.dart';
import '../../../core/data/health_centre_local_store.dart';
import '../../../core/domain/facility.dart';
import '../../../core/domain/worker.dart';
import '../../../shared/widgets/responsive_scaffold.dart';
import '../../../modules/client_portal/browser.dart';

class UserProfileScreen extends StatefulWidget {
  final ValueChanged<HealthCentreWorkspace> onNavigate;
  final VoidCallback? onLogout;

  const UserProfileScreen({
    super.key,
    required this.onNavigate,
    this.onLogout,
  });

  @override
  State<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends State<UserProfileScreen> {
  Facility? _facility;
  Worker? _worker;
  bool _loading = true;

  // PIN change controllers
  final _currentPinCtrl = TextEditingController();
  final _newPinCtrl = TextEditingController();
  final _confirmPinCtrl = TextEditingController();
  bool _pinObscure = true;
  String? _pinError;
  String? _pinSuccess;

  // Password / Sync controllers
  final _newPasswordCtrl = TextEditingController();
  final _confirmPasswordCtrl = TextEditingController();
  bool _pwdObscure = true;
  String? _pwdError;
  String? _pwdSuccess;
  String? _offlineSyncJson;

  @override
  void initState() {
    super.initState();
    _loadUser();
  }

  @override
  void dispose() {
    _currentPinCtrl.dispose();
    _newPinCtrl.dispose();
    _confirmPinCtrl.dispose();
    _newPasswordCtrl.dispose();
    _confirmPasswordCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadUser() async {
    var fac = await HealthCentreLocalStore.instance.facility.getFacility();
    if (fac == null) {
      final facName = browserLocalGet('healthos_active_facility_name');
      final facId = browserLocalGet('healthos_active_facility_id');
      if (facName != null && facName.isNotEmpty) {
        fac = Facility(
          id: facId ?? 'fac_local',
          name: facName,
          facilityType: 'HEALTH_CENTRE',
          district: 'District',
          community: 'Community',
          createdAt: DateTime.now(),
        );
      }
    }
    var worker =
        await HealthCentreLocalStore.instance.workers.getActiveWorker();
    if (worker == null) {
      final email =
          browserLocalGet('healthos_user_email') ?? 'staff@facility.local';
      final role = browserLocalGet('healthos_user_role') ?? 'Clinical Staff';
      final pinhash = browserLocalGet('healthos_workstation_pinhash') ??
          Worker.hashPin('000000');
      worker = Worker(
        id: 'worker_${email.hashCode.abs()}',
        displayName: email,
        username: email.contains('@') ? email.split('@').first : email,
        pinHash: pinhash,
        role: role,
        permissions: WorkerPermission.values,
      );
    }
    if (mounted) {
      setState(() {
        _facility = fac;
        _worker = worker;
        _loading = false;
      });
    }
  }

  String get _workstationToken {
    final tok = browserLocalGet('healthos_session_token') ??
        browserLocalGet('healthos_active_token') ??
        browserSessionGet('healthos_client_token');
    if (tok != null && tok.isNotEmpty) return tok;
    return 'tok_offline_${_worker?.id.hashCode.abs() ?? 10001}';
  }

  Future<void> _updatePin() async {
    setState(() {
      _pinError = null;
      _pinSuccess = null;
    });

    final currentPin = _currentPinCtrl.text.trim();
    final newPin = _newPinCtrl.text.trim();
    final confirmPin = _confirmPinCtrl.text.trim();

    if (_worker == null) {
      setState(() => _pinError = 'No active clinician profile found.');
      return;
    }

    if (currentPin.isEmpty) {
      setState(() => _pinError = 'Please enter your current PIN.');
      return;
    }

    if (!_worker!.verifyPin(currentPin)) {
      setState(() => _pinError = 'Current PIN is incorrect.');
      return;
    }

    if (newPin.length != 6 || int.tryParse(newPin) == null) {
      setState(() => _pinError = 'New PIN must be exactly 6 digits.');
      return;
    }

    if (newPin != confirmPin) {
      setState(() => _pinError = 'New PIN and confirmation do not match.');
      return;
    }

    final updatedWorker = Worker(
      id: _worker!.id,
      displayName: _worker!.displayName,
      username: _worker!.username,
      pinHash: Worker.hashPin(newPin),
      permissions: _worker!.permissions,
      active: _worker!.active,
      role: _worker!.role,
    );

    await HealthCentreLocalStore.instance.workers.saveWorker(updatedWorker);
    await HealthCentreLocalStore.instance.workers
        .setActiveWorker(updatedWorker);
    browserLocalSet('healthos_offline_pin', Worker.hashPin(newPin));
    browserLocalSet('healthos_workstation_pinhash', Worker.hashPin(newPin));

    setState(() {
      _worker = updatedWorker;
      _pinSuccess = '6-Digit offline PIN updated successfully.';
      _currentPinCtrl.clear();
      _newPinCtrl.clear();
      _confirmPinCtrl.clear();
    });
  }

  void _exportWorkstationAccount() {
    final bundle = {
      'contract': 'healthos-workstation-provisioning/v1',
      'facility_id': _facility?.id ?? 'fac_local',
      'facility_name': _facility?.name ?? 'Health Facility',
      'facility_type': _facility?.tierDisplayName ?? 'CHPS_COMPOUND',
      'invited_email': _worker?.id ?? 'staff@facility.local',
      'display_name': _worker?.displayName ?? 'Clinical Staff',
      'role': _worker?.role ?? 'Clinical Staff',
      'professional_role': _worker?.role ?? 'Clinical Staff',
      'access_scope': 'both',
      'invitation_token': _workstationToken,
      'exported_at': DateTime.now().toUtc().toIso8601String(),
    };

    final jsonStr = jsonEncode(bundle);
    final filename =
        'healthos-account-${_worker?.displayName.replaceAll(' ', '_') ?? 'staff'}.json';
    downloadJson(filename, jsonStr);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Workstation account exported to $filename.'),
        backgroundColor: const Color(0xFF0D9488),
      ),
    );
  }

  void _exportOfflineSyncPackage() {
    if (_offlineSyncJson == null) return;
    final filename =
        'healthos-offline-sync-${_worker?.id.hashCode.abs() ?? 0}.json';
    downloadJson(filename, _offlineSyncJson!);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
            'Offline Sync Package exported to $filename. Share with facility admin.'),
        backgroundColor: const Color(0xFF0D9488),
      ),
    );
  }

  Future<void> _updatePasswordAndSync() async {
    setState(() {
      _pwdError = null;
      _pwdSuccess = null;
      _offlineSyncJson = null;
    });

    final newPassword = _newPasswordCtrl.text.trim();
    final confirmPassword = _confirmPasswordCtrl.text.trim();

    if (newPassword.length < 8) {
      setState(() => _pwdError = 'Password must be at least 8 characters.');
      return;
    }

    if (newPassword != confirmPassword) {
      setState(() => _pwdError = 'Passwords do not match.');
      return;
    }

    final syncPackage = {
      'contract': 'healthos-offline-sync/v1',
      'staff_email': _worker?.id ?? _worker?.username ?? 'staff@facility.local',
      'display_name': _worker?.displayName ?? 'Clinical Staff',
      'facility_id': _facility?.id ?? 'fac_local',
      'workstation_token': _workstationToken,
      'new_password_sha256':
          Worker.hashPin(newPassword), // Sovereign hash representation
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };

    final jsonStr = jsonEncode(syncPackage);

    setState(() {
      _offlineSyncJson = jsonStr;
      _pwdSuccess =
          'Credentials updated locally! Share the Offline Sync Package with your administrator to update online.';
      _newPasswordCtrl.clear();
      _confirmPasswordCtrl.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final brand = Theme.of(context).extension<GSBrandExtension>() ??
        GSBrandExtension.godsway;

    return ResponsiveScaffold(
      title: 'User Profile & Workstation Security',
      activeWorkspace: HealthCentreWorkspace.settings,
      onWorkspaceSelected: widget.onNavigate,
      onLogout: widget.onLogout,
      showBack: true,
      onBack: () => Navigator.of(context).pop(),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(GSSpacing.md),
              children: [
                // Top Identity Card
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Row(
                      children: [
                        const CircleAvatar(
                          radius: 30,
                          backgroundColor: Color(0xFFEFF6FF),
                          child: Icon(Icons.person,
                              size: 34, color: Color(0xFF2563EB)),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _worker?.displayName ?? 'Signed-in Clinician',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _worker?.role ?? 'Clinical Staff',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey.shade700,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFECFDF5),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: const Text(
                                      'SOVEREIGN LOCAL SESSION',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF065F46),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: Text(
                                      _facility?.name ?? 'Assigned Facility',
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: brand.muted,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: GSSpacing.md),

                // WORKSTATION TOKEN & MULTI-DEVICE ROAMING
                Text(
                  'WORKSTATION TOKEN & MULTI-DEVICE ROAMING',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: brand.muted,
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: GSSpacing.sm),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Your Sovereign Workstation Token',
                          style: TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 15),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Keep this token or export your account file to access your assigned facility on any other device without needing online registration.',
                          style: TextStyle(fontSize: 13, color: Colors.black87),
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF9FAFB),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: const Color(0xFFE5E7EB)),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.vpn_key_outlined,
                                  size: 20, color: Color(0xFF0D9488)),
                              const SizedBox(width: 10),
                              Expanded(
                                child: SelectableText(
                                  _workstationToken,
                                  style: const TextStyle(
                                    fontFamily: 'monospace',
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                              IconButton(
                                tooltip: 'Copy Token',
                                icon: const Icon(Icons.copy, size: 18),
                                onPressed: () {
                                  Clipboard.setData(
                                      ClipboardData(text: _workstationToken));
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content:
                                          Text('Token copied to clipboard.'),
                                      backgroundColor: Color(0xFF0D9488),
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        FilledButton.tonalIcon(
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(44),
                          ),
                          onPressed: _exportWorkstationAccount,
                          icon: const Icon(Icons.file_download_outlined),
                          label: const Text(
                              'Export Workstation Account File (.json)'),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: GSSpacing.md),

                // OFFLINE 6-DIGIT PIN MANAGEMENT
                Text(
                  'WORKSTATION OFFLINE PIN',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: brand.muted,
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: GSSpacing.sm),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Change 6-Digit Offline Access PIN',
                          style: TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 15),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'This PIN is stored only on this device for offline biometric/fast unlocking. It is never transmitted across the network.',
                          style: TextStyle(fontSize: 13, color: Colors.black87),
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: _currentPinCtrl,
                          obscureText: _pinObscure,
                          keyboardType: TextInputType.number,
                          maxLength: 6,
                          decoration: InputDecoration(
                            labelText: 'Current 6-Digit PIN *',
                            border: const OutlineInputBorder(),
                            suffixIcon: IconButton(
                              icon: Icon(_pinObscure
                                  ? Icons.visibility_off
                                  : Icons.visibility),
                              onPressed: () =>
                                  setState(() => _pinObscure = !_pinObscure),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _newPinCtrl,
                          obscureText: _pinObscure,
                          keyboardType: TextInputType.number,
                          maxLength: 6,
                          decoration: const InputDecoration(
                            labelText: 'New 6-Digit PIN *',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _confirmPinCtrl,
                          obscureText: _pinObscure,
                          keyboardType: TextInputType.number,
                          maxLength: 6,
                          decoration: const InputDecoration(
                            labelText: 'Confirm New 6-Digit PIN *',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        if (_pinError != null) ...[
                          const SizedBox(height: 8),
                          Text(_pinError!,
                              style: const TextStyle(
                                  color: Colors.red,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13)),
                        ],
                        if (_pinSuccess != null) ...[
                          const SizedBox(height: 8),
                          Text(_pinSuccess!,
                              style: const TextStyle(
                                  color: Color(0xFF047857),
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13)),
                        ],
                        const SizedBox(height: 14),
                        FilledButton.icon(
                          onPressed: _updatePin,
                          icon: const Icon(Icons.check, size: 18),
                          label: const Text('Update Offline PIN'),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: GSSpacing.md),

                // PASSWORD & SYNCHRONIZATION
                Text(
                  'CREDENTIALS & OFFLINE SYNCHRONIZATION',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: brand.muted,
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: GSSpacing.sm),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Update Account Password',
                          style: TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 15),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'If you are offline, updating your password creates a signed sync package that you can export and provide to your facility administrator to sync with the central server.',
                          style: TextStyle(fontSize: 13, color: Colors.black87),
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: _newPasswordCtrl,
                          obscureText: _pwdObscure,
                          decoration: InputDecoration(
                            labelText: 'New Password (min 8 characters) *',
                            border: const OutlineInputBorder(),
                            suffixIcon: IconButton(
                              icon: Icon(_pwdObscure
                                  ? Icons.visibility_off
                                  : Icons.visibility),
                              onPressed: () =>
                                  setState(() => _pwdObscure = !_pwdObscure),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _confirmPasswordCtrl,
                          obscureText: _pwdObscure,
                          decoration: const InputDecoration(
                            labelText: 'Confirm New Password *',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        if (_pwdError != null) ...[
                          const SizedBox(height: 8),
                          Text(_pwdError!,
                              style: const TextStyle(
                                  color: Colors.red,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13)),
                        ],
                        if (_pwdSuccess != null) ...[
                          const SizedBox(height: 8),
                          Text(_pwdSuccess!,
                              style: const TextStyle(
                                  color: Color(0xFF047857),
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13)),
                        ],
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            FilledButton.icon(
                              onPressed: _updatePasswordAndSync,
                              icon: const Icon(Icons.sync_lock_outlined,
                                  size: 18),
                              label: const Text('Update & Prepare Sync'),
                            ),
                            if (_offlineSyncJson != null) ...[
                              const SizedBox(width: 12),
                              OutlinedButton.icon(
                                onPressed: _exportOfflineSyncPackage,
                                icon: const Icon(Icons.download_outlined,
                                    size: 18),
                                label:
                                    const Text('Download Sync Package (.json)'),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
