import 'package:gs_mpi/gs_mpi.dart';
import 'package:flutter/material.dart';

import '../models/patient_profile.dart';
import '../services/myhealth_service.dart';

/// Create/edit master patient profile form.
///
/// Implemented as its own [StatefulWidget] because the gender/blood-group
/// dropdowns must update dynamically (the dialog route documentation
/// recommends a [StatefulWidget] for dynamic dialog content).
class ProfileFormDialog extends StatefulWidget {
  final MyHealthService service;
  final PatientProfile? profile;

  const ProfileFormDialog({super.key, required this.service, this.profile});

  @override
  State<ProfileFormDialog> createState() => _ProfileFormDialogState();
}

class _ProfileFormDialogState extends State<ProfileFormDialog> {
  late final TextEditingController _givenCtrl;
  late final TextEditingController _familyCtrl;
  late final TextEditingController _dobCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _allergyCtrl;
  late final TextEditingController _emergencyCtrl;
  String _gender = 'unspecified';
  String _bloodGroup = 'Unknown';
  String? _error;

  @override
  void initState() {
    super.initState();
    final profile = widget.profile;
    _givenCtrl = TextEditingController(text: profile?.givenName ?? '');
    _familyCtrl = TextEditingController(text: profile?.familyName ?? '');
    _dobCtrl = TextEditingController(text: profile?.dateOfBirthText ?? '');
    _phoneCtrl = TextEditingController(text: profile?.phoneNumber ?? '');
    _allergyCtrl = TextEditingController(text: profile?.allergies ?? '');
    _emergencyCtrl = TextEditingController(
      text: profile?.emergencyContact ?? '',
    );
    _gender = profile?.gender ?? 'unspecified';
    _bloodGroup = profile?.bloodGroup ?? 'Unknown';
  }


  @override
  Widget build(BuildContext context) {
    final isEdit = widget.profile != null;

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      title: Text(
        isEdit
            ? 'Edit Master Patient Profile'
            : 'Create Master Patient Profile',
        style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
      ),
      content: SizedBox(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _textField(_givenCtrl, 'First name(s)'),
              const SizedBox(height: 12),
              _textField(_familyCtrl, 'Family name'),
              const SizedBox(height: 12),
              _textField(
                _dobCtrl,
                'Date of birth (DD-MM-YYYY)',
                hint: '21-05-1984',
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 12),
              _textField(
                _phoneCtrl,
                isEdit && _phoneCtrl.text.isNotEmpty
                    ? 'Phone number (Locked to account)'
                    : 'Phone number (optional)',
                keyboardType: TextInputType.phone,
                readOnly: isEdit && _phoneCtrl.text.isNotEmpty,
              ),
              const SizedBox(height: 12),
              DropdownMenu<String>(
                initialSelection: _bloodGroup,
                dropdownMenuEntries: [
                  for (final group
                      in PatientProfile.bloodGroups.toList()..sort())
                    DropdownMenuEntry<String>(
                      value: group,
                      label: group,
                    ),
                ],
                onSelected: (String? value) {
                  setState(() => _bloodGroup = value ?? 'Unknown');
                },
                label: Text(
                  'Blood group (optional)',
                  style: const TextStyle(fontSize: 16),
                ),
              ),
              const SizedBox(height: 12),
              _textField(_allergyCtrl, 'Known allergies (optional)'),
              const SizedBox(height: 12),
              _textField(_emergencyCtrl, 'Emergency contact (optional)'),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.red,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actionsPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      actions: [
        TextButton(
          style: TextButton.styleFrom(
            minimumSize: const Size(80, 48),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          ),
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel', style: TextStyle(fontSize: 16)),
        ),
        const SizedBox(width: 12),
        FilledButton(
          style: FilledButton.styleFrom(
            minimumSize: const Size(120, 48),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          ),
          onPressed: () => _save(context),
          child: const Text(
            'Save Profile',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }

  Widget _textField(
    TextEditingController controller,
    String label, {
    String? hint,
    TextInputType? keyboardType,
    bool readOnly = false,
  }) {
    return TextField(
      controller: controller,
      readOnly: readOnly,
      style: const TextStyle(fontSize: 16),
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        labelStyle: const TextStyle(fontSize: 15),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
      ),
    );
  }
  void _save(BuildContext context) {
    final given = _givenCtrl.text.trim();
    final family = _familyCtrl.text.trim();
    if (given.isEmpty || family.isEmpty) {
      setState(() => _error = 'First and family names are required.');
      return;
    }
    final dobRaw = _dobCtrl.text.trim();
    final dob = dobRaw.isEmpty ? null : PatientProfile.parseDateOnly(dobRaw);

    final profile = widget.profile;
    final Result<PatientProfile, String> result;
    if (profile == null) {
      result = widget.service.createMasterPatientProfile(
        givenName: given,
        familyName: family,
        dateOfBirth: dob,
        gender: _gender,
        phoneNumber: _phoneCtrl.text,
        bloodGroup: _bloodGroup == 'Unknown' ? null : _bloodGroup,
        allergies: _allergyCtrl.text,
        emergencyContact: _emergencyCtrl.text,
      );
    } else {
      result = widget.service.updateMasterPatientProfile(
        givenName: given,
        familyName: family,
        dateOfBirth: dob,
        gender: _gender,
        phoneNumber: _phoneCtrl.text,
        bloodGroup: _bloodGroup == 'Unknown' ? null : _bloodGroup,
        allergies: _allergyCtrl.text,
        emergencyContact: _emergencyCtrl.text,
      );
    }

    if (result.isSuccess) {
      Navigator.of(context).pop();
    } else {
      setState(() => _error = result.errorOrNull);
    }
  }
}