import 'package:flutter/material.dart';

import '../../models/staff_member.dart';
import '../widgets/onboarding_ui_widgets.dart';

class Step3AdminAccountStep extends StatefulWidget {
  final StaffMember? initialAdmin;
  final ValueChanged<StaffMember> onSave;
  final VoidCallback onBack;
  final VoidCallback onNext;

  const Step3AdminAccountStep({
    super.key,
    required this.initialAdmin,
    required this.onSave,
    required this.onBack,
    required this.onNext,
  });

  @override
  State<Step3AdminAccountStep> createState() => _Step3AdminAccountStepState();
}

class _Step3AdminAccountStepState extends State<Step3AdminAccountStep> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _nameCtrl;
  late TextEditingController _usernameCtrl;
  late TextEditingController _pinCtrl;
  late TextEditingController _confirmPinCtrl;

  @override
  void initState() {
    super.initState();
    final a = widget.initialAdmin;
    _nameCtrl = TextEditingController(text: a?.name ?? '');
    _usernameCtrl = TextEditingController(text: a?.username ?? '');
    _pinCtrl = TextEditingController(text: a?.pin ?? '');
    _confirmPinCtrl = TextEditingController(text: a?.pin ?? '');
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _usernameCtrl.dispose();
    _pinCtrl.dispose();
    _confirmPinCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    if (_pinCtrl.text.trim() != _confirmPinCtrl.text.trim()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('6-digit PIN confirmation does not match')),
      );
      return;
    }

    final admin = StaffMember(
      id: widget.initialAdmin?.id ??
          'admin-${DateTime.now().millisecondsSinceEpoch}',
      name: _nameCtrl.text.trim(),
      username: _usernameCtrl.text.trim(),
      pin: _pinCtrl.text.trim(),
      professionalRole: StandardRoles.facilityAdmin,
      permissions:
          StandardRoles.defaultPermissionsFor(StandardRoles.facilityAdmin),
      isActive: true,
      isInitialAdmin: true,
    );

    widget.onSave(admin);
    widget.onNext();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const OnboardingHeader(
              step: 3,
              title: 'Administrator Account Provisioning',
              subtitle:
                  'Create the first local administrator account. Access is managed through the connected backend after setup.',
            ),
            OnboardingTextField(
              label: 'Administrator Full Name *',
              hint: 'e.g. Dr. Joyce Addo / In-charge Victoria Mensah',
              controller: _nameCtrl,
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Administrator name is required'
                  : null,
            ),
            OnboardingTextField(
                label: 'Login Username *',
                hint: 'e.g. jmensah / incharge',
                controller: _usernameCtrl,
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Username required'
                    : null),
            OnboardingTextField(
                label: '6-Digit Access PIN *',
                hint: 'Enter 6-digit PIN',
                controller: _pinCtrl,
                obscureText: true,
                keyboardType: TextInputType.number,
                validator: (v) => (v == null || v.trim().length != 6)
                    ? 'Must be exactly 6 digits'
                    : null),
            OnboardingTextField(
                label: 'Confirm 6-Digit PIN *',
                hint: 'Re-enter 6-digit PIN',
                controller: _confirmPinCtrl,
                obscureText: true,
                keyboardType: TextInputType.number,
                validator: (v) => (v == null || v.trim().length != 6)
                    ? 'Must be exactly 6 digits'
                    : null),
            OnboardingNavButtons(
              onBack: widget.onBack,
              onNext: _submit,
              nextLabel: 'Continue to Staff Roster',
            ),
          ],
        ),
      ),
    );
  }
}
