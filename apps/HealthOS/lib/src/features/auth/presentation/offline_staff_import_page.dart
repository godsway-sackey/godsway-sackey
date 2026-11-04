import 'package:flutter/material.dart';

import '../../../core/security/offline_staff_access_service.dart';
import '../../../modules/onboarding/src/services/offline_token_file_helper.dart';

/// First-time enrolment only. A verified file never logs a worker in:
/// staff set a new PIN, then use the ordinary PIN login on this device.
class OfflineStaffImportPage extends StatefulWidget {
  const OfflineStaffImportPage({
    super.key,
    required this.onBack,
    required this.onImported,
  });

  final VoidCallback onBack;
  final Future<void> Function() onImported;

  @override
  State<OfflineStaffImportPage> createState() => _OfflineStaffImportPageState();
}

class _OfflineStaffImportPageState extends State<OfflineStaffImportPage> {
  final _filePassword = TextEditingController();
  final _issuerCode = TextEditingController();
  final _pin = TextEditingController();
  final _confirmPin = TextEditingController();
  String? _selectedFile;
  String? _selectedFileName;
  String? _error;
  VerifiedOfflineStaffAccess? _verified;
  bool _busy = false;

  @override
  void dispose() {
    _filePassword.dispose();
    _issuerCode.dispose();
    _pin.dispose();
    _confirmPin.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    if (_busy) return;
    try {
      final picked = await OfflineTokenFileHelper.pickEncryptedText();
      if (picked == null) return;
      if (!picked.filename.toLowerCase().endsWith('.healthos')) {
        throw const FormatException('Select an encrypted .healthos file.');
      }
      if (mounted) setState(() {
        _selectedFile = picked.content;
        _selectedFileName = picked.filename;
        _verified = null;
        _error = null;
      });
    } catch (e) {
      if (mounted) setState(() {
        _error = e.toString().replaceFirst('FormatException: ', '');
      });
    }
  }

  Future<void> _verify() async {
    final file = _selectedFile;
    if (file == null || _busy) return;
    setState(() { _busy = true; _error = null; _verified = null; });
    try {
      final verified = await OfflineStaffAccessService.verify(
        fileContent: file,
        filePassword: _filePassword.text,
        administratorVerificationCode: _issuerCode.text,
      );
      if (mounted) setState(() {
        _verified = verified;
        _busy = false;
      });
    } catch (e) {
      if (mounted) setState(() {
        _busy = false;
        _error = e.toString().replaceFirst('StateError: ', '')
            .replaceFirst('FormatException: ', '');
      });
    }
  }

  Future<void> _enrol() async {
    final verified = _verified;
    if (verified == null || _busy) return;
    if (_pin.text != _confirmPin.text ||
        !RegExp(r'^\d{6,}$').hasMatch(_pin.text)) {
      setState(() => _error =
          'Enter and confirm a local PIN of at least 6 digits.');
      return;
    }
    setState(() { _busy = true; _error = null; });
    try {
      await OfflineStaffAccessService.install(
        verified: verified,
        localPin: _pin.text,
      );
      _pin.clear();
      _confirmPin.clear();
      _filePassword.clear();
      _issuerCode.clear();
      if (mounted) await widget.onImported();
    } catch (e) {
      if (mounted) setState(() {
        _busy = false;
        _error = e.toString().replaceFirst('StateError: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        title: const Text('Import staff access'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: 'Back to device setup',
          onPressed: _busy ? null : widget.onBack,
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540),
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                24, 24, 24, 24 + MediaQuery.viewInsetsOf(context).bottom),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(Icons.file_download_outlined,
                    size: 54, color: scheme.primary),
                  const SizedBox(height: 14),
                  Text('Use your facility access file',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700)),
                  const SizedBox(height: 12),
                  const Text(
                    'Import the encrypted file issued by your administrator. '
                    'You can do this without internet access.',
                    textAlign: TextAlign.center),
                  const SizedBox(height: 22),
                  OutlinedButton.icon(
                    key: const Key('healthos_pick_staff_file'),
                    onPressed: _busy ? null : _pick,
                    icon: const Icon(Icons.upload_file_outlined),
                    label: Text(_selectedFileName ?? 'Choose .healthos access file'),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    key: const Key('healthos_staff_file_password'),
                    controller: _filePassword,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'File unlock password'),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    key: const Key('healthos_staff_verification_code'),
                    controller: _issuerCode,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                      labelText: 'Facility verification code',
                      hintText: 'XXXXX-XXXXX-XXXXX-XXXXX'),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Confirm the code with your administrator through a '
                    'separate channel. Do not copy a code from the file.',
                    style: theme.textTheme.bodySmall),
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    key: const Key('healthos_verify_staff_file'),
                    onPressed: _busy || _selectedFile == null ? null : _verify,
                    icon: const Icon(Icons.verified_user_outlined),
                    label: Text(_busy ? 'Checking…' : 'Verify access file'),
                  ),
                  if (_verified != null) ...[
                    const SizedBox(height: 22),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Verified facility & staff',
                              style: theme.textTheme.titleMedium),
                            const SizedBox(height: 10),
                            Text('Facility: ${_verified!.facility.name}'),
                            Text('Name: ${_verified!.staff.displayName}'),
                            Text('Username: ${_verified!.staff.username}'),
                            Text('Role: ${_verified!.staff.role}'),
                            Text('Permissions: ${_verified!.staff.permissions.length}'),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text('Create your local unlock PIN',
                      style: theme.textTheme.titleMedium),
                    const SizedBox(height: 12),
                    TextField(
                      key: const Key('healthos_import_local_pin'),
                      controller: _pin,
                      obscureText: true,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Local PIN (6 or more digits)'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      key: const Key('healthos_import_confirm_pin'),
                      controller: _confirmPin,
                      obscureText: true,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Confirm local PIN'),
                    ),
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      key: const Key('healthos_activate_staff_device'),
                      onPressed: _busy ? null : _enrol,
                      icon: const Icon(Icons.check_circle_outline),
                      label: const Text('Activate this device'),
                    ),
                  ],
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(_error!, key: const Key('healthos_staff_import_error'),
                      style: TextStyle(color: scheme.error)),
                  ],
                  const SizedBox(height: 20),
                  const Text('This file grants staff access only. It does '
                    'not contain patient records or synchronize devices.'),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
