import 'package:flutter/material.dart';
import 'package:gs_brand/gs_brand.dart';
import '../models/user_role.dart';
import '../phone_formatter.dart';
import '../services/auth_service.dart';

/// Dedicated full-page form for creating or editing a user.
/// Strictly enforces AGENTS.md NO MODAL FORMS rule.
class GsUserFormPage extends StatefulWidget {
  const GsUserFormPage({
    super.key,
    required this.authService,
    this.user,
  });

  final GsAuthService authService;
  final GsUser? user;

  bool get isEdit => user != null;

  @override
  State<GsUserFormPage> createState() => _GsUserFormPageState();
}

class _GsUserFormPageState extends State<GsUserFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _pinCtrl;
  late String _selectedRole;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.user?.name ?? '');
    _phoneCtrl = TextEditingController(text: widget.user?.phone ?? '');
    _pinCtrl = TextEditingController();
    _selectedRole = widget.user?.roleId ??
        (widget.authService.roles.isNotEmpty
            ? widget.authService.roles.first.id
            : GsRole.admin.id);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _pinCtrl.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    try {
      if (widget.isEdit) {
        final newPin = _pinCtrl.text.trim();
        final updated = widget.user!.copyWith(
          name: _nameCtrl.text.trim(),
          phone: _phoneCtrl.text.trim().isEmpty ? '' : formatGhanaPhone(_phoneCtrl.text),
          roleId: _selectedRole,
          pin: newPin.isNotEmpty ? newPin : null,
        );
        widget.authService.updateUser(updated);
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: GsColors.emerald,
            content: Text('User "${widget.user!.name}" updated successfully!'),
          ),
        );
      } else {
        widget.authService.createUser(
          name: _nameCtrl.text.trim(),
          phone: _phoneCtrl.text.trim().isEmpty ? '' : formatGhanaPhone(_phoneCtrl.text),
          roleId: _selectedRole,
          pin: _pinCtrl.text.trim(),
        );
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: GsColors.emerald,
            content: Text('User "${_nameCtrl.text.trim()}" created successfully!'),
          ),
        );
      }
    } catch (e) {
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(backgroundColor: GsColors.navActiveRed, content: Text('Error: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.isEdit ? 'Edit ${widget.user!.name}' : 'Add New User';

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        leading: BackButton(onPressed: () => Navigator.pop(context)),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  Text(
                    widget.isEdit
                        ? 'Update user information and access permissions below.'
                        : 'Configure staff access credentials and role permissions for this device.',
                    style: const TextStyle(fontSize: 14, color: GsColors.muted),
                  ),
                  const SizedBox(height: 24),
                  const Text('Full Name *', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _nameCtrl,
                    decoration: const InputDecoration(
                      hintText: 'e.g. Kwame Mensah',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) => (v ?? '').trim().isEmpty ? 'Enter full name' : null,
                  ),
                  const SizedBox(height: 20),
                  const Text('Phone Number (Optional)', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _phoneCtrl,
                    keyboardType: TextInputType.phone,
                    inputFormatters: const [GhanaPhoneFormatter()],
                    decoration: const InputDecoration(
                      hintText: '024 478 9900',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) => validateGhanaPhone(v, required: false),
                  ),
                  const SizedBox(height: 20),
                  const Text('Assigned Role *', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: widget.authService.roles.any((r) => r.id == _selectedRole)
                        ? _selectedRole
                        : (widget.authService.roles.isNotEmpty ? widget.authService.roles.first.id : GsRole.admin.id),
                    isExpanded: true,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                    ),
                    items: widget.authService.roles
                        .map((r) => DropdownMenuItem(value: r.id, child: Text(r.name)))
                        .toList(),
                    onChanged: (v) => setState(() => _selectedRole = v ?? _selectedRole),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    widget.isEdit ? 'New 6-digit PIN (Optional)' : '6-digit Access PIN *',
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _pinCtrl,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    decoration: InputDecoration(
                      hintText: widget.isEdit ? 'Leave blank to keep current PIN' : 'e.g. 123456',
                      counterText: '',
                      border: const OutlineInputBorder(),
                    ),
                    validator: (v) {
                      final trimmed = (v ?? '').trim();
                      if (widget.isEdit && trimmed.isEmpty) return null;
                      if (!RegExp(r'^\d{6}$').hasMatch(trimmed)) {
                        return 'PIN must be exactly 6 digits';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 32),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _isSaving ? null : () => Navigator.pop(context),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 48),
                            side: const BorderSide(color: GsColors.line),
                          ),
                          child: const Text('Cancel'),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: FilledButton(
                          onPressed: _isSaving ? null : _save,
                          style: FilledButton.styleFrom(
                            backgroundColor: GsColors.teal,
                            foregroundColor: Colors.white,
                            minimumSize: const Size(0, 48),
                          ),
                          child: _isSaving
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                )
                              : Text(widget.isEdit ? 'Save Changes' : 'Create User'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Dedicated full-page screen for resetting a user's PIN.
class GsResetPinPage extends StatefulWidget {
  const GsResetPinPage({
    super.key,
    required this.authService,
    required this.user,
  });

  final GsAuthService authService;
  final GsUser user;

  @override
  State<GsResetPinPage> createState() => _GsResetPinPageState();
}

class _GsResetPinPageState extends State<GsResetPinPage> {
  final _formKey = GlobalKey<FormState>();
  final _pinCtrl = TextEditingController();
  bool _isSaving = false;

  @override
  void dispose() {
    _pinCtrl.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    try {
      final updated = widget.user.copyWith(pin: _pinCtrl.text.trim());
      widget.authService.updateUser(updated);
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: GsColors.emerald,
          content: Text('PIN for "${widget.user.name}" has been reset successfully!'),
        ),
      );
    } catch (e) {
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(backgroundColor: GsColors.navActiveRed, content: Text('Error: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Reset PIN — ${widget.user.name}'),
        leading: BackButton(onPressed: () => Navigator.pop(context)),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  const Text(
                    'Enter a new 6-digit access PIN for this user account. The user will be required to enter this PIN to unlock the workstation.',
                    style: TextStyle(fontSize: 14, color: GsColors.muted),
                  ),
                  const SizedBox(height: 24),
                  const Text('New 6-digit PIN *', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _pinCtrl,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    autofocus: true,
                    decoration: const InputDecoration(
                      hintText: 'e.g. 654321',
                      counterText: '',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) =>
                        !RegExp(r'^\d{6}$').hasMatch(v ?? '') ? 'PIN must be exactly 6 digits' : null,
                  ),
                  const SizedBox(height: 32),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _isSaving ? null : () => Navigator.pop(context),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 48),
                            side: const BorderSide(color: GsColors.line),
                          ),
                          child: const Text('Cancel'),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: FilledButton(
                          onPressed: _isSaving ? null : _save,
                          style: FilledButton.styleFrom(
                            backgroundColor: GsColors.teal,
                            foregroundColor: Colors.white,
                            minimumSize: const Size(0, 48),
                          ),
                          child: _isSaving
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                )
                              : const Text('Reset PIN'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
