import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/myhealth_family.dart';
import '../models/patient_profile.dart';
import '../services/myhealth_service.dart';
import '../theme/gs_spacing.dart';

class _ProfileSurveyOption {
  final String value;
  final String title;
  final String subtitle;
  final IconData icon;

  const _ProfileSurveyOption({
    required this.value,
    required this.title,
    required this.subtitle,
    required this.icon,
  });
}

class _ProfileSurveyStepSpec {
  final String id;
  final IconData icon;
  final String labelText;
  final String question;
  final String helper;
  final bool isRequired;
  final List<_ProfileSurveyOption>? options;
  final int gridColumns;
  final String? selectedOption;
  final ValueChanged<String>? onSelectOption;
  final TextEditingController? controller;
  final String? hintText;
  final TextInputType keyboardType;
  final int maxLines;
  final int? maxLength;
  final List<TextInputFormatter>? inputFormatters;
  final String? Function(String?)? validator;
  final List<String> quickChips;
  final bool isMultiSelectCheckboxes;
  final bool isDatePicker;
  final Widget? extraContent;

  const _ProfileSurveyStepSpec({
    required this.id,
    required this.icon,
    required this.labelText,
    required this.question,
    required this.helper,
    this.isRequired = false,
    this.options,
    this.gridColumns = 2,
    this.selectedOption,
    this.onSelectOption,
    this.controller,
    this.hintText,
    this.keyboardType = TextInputType.text,
    this.maxLines = 1,
    this.maxLength,
    this.inputFormatters,
    this.validator,
    this.quickChips = const [],
    this.isMultiSelectCheckboxes = false,
    this.isDatePicker = false,
    this.extraContent,
  });
}

/// Complete Patient Profile and Registration Form matching HealthOS EMR.
/// Conversational one-section-at-a-time survey for self or family member.
class MyHealthProfileFormScreen extends StatefulWidget {
  final MyHealthService service;
  final PatientProfile? profile;
  final bool isFamilyMember;
  final MyHealthDependant? dependant;
  final bool isFirstRegistration;

  const MyHealthProfileFormScreen({
    super.key,
    required this.service,
    this.profile,
    this.isFamilyMember = false,
    this.dependant,
    this.isFirstRegistration = false,
  });

  @override
  State<MyHealthProfileFormScreen> createState() =>
      _MyHealthProfileFormScreenState();
}

class _MyHealthProfileFormScreenState extends State<MyHealthProfileFormScreen> {
  late final TextEditingController _givenCtrl;
  late final TextEditingController _otherNamesCtrl;
  late final TextEditingController _familyCtrl;
  late final TextEditingController _dobCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _residentialCtrl;
  late final TextEditingController _addressCtrl;
  late final TextEditingController _nationalIdCtrl;
  late final TextEditingController _nhisCtrl;
  late final TextEditingController _nhisExpiryCtrl;
  late final TextEditingController _allergyCtrl;
  late final TextEditingController _chronicConditionsCtrl;
  late final TextEditingController _emergencyCtrl;
  late final TextEditingController _nokPhoneCtrl;

  final Set<String> _selectedAllergies = {};
  String _gender = 'female'; // strictly 'female' or 'male'
  String _maritalStatus = 'Single';
  String _relationship = 'Child';
  String _sponsorType = 'NHIS';
  String _bloodGroup = 'Unknown';
  String _nokRelationship = 'Relative';
  int _stepIndex = 0;
  String? _errorMessage;
  bool _isSaving = false;

  static const List<String> _commonAllergies = [
    'None known',
    'Penicillin',
    'Sulfa drugs',
    'Aspirin / NSAIDs',
    'Peanuts / Seafood',
  ];

  @override
  void initState() {
    super.initState();
    final dep = widget.dependant;
    final prof = widget.profile;

    if (dep != null) {
      _givenCtrl = TextEditingController(text: dep.givenName);
      _otherNamesCtrl = TextEditingController(text: dep.otherNames ?? '');
      _familyCtrl = TextEditingController(text: dep.familyName);
      _relationship = dep.relationship;
      _gender = dep.gender == 'male' ? 'male' : 'female';
      _dobCtrl = TextEditingController(text: dep.dateOfBirthText ?? '');
      _phoneCtrl = TextEditingController(text: dep.phoneNumber ?? '');
      _maritalStatus = dep.maritalStatus ?? 'Single';
      _residentialCtrl = TextEditingController(text: dep.community ?? '');
      _addressCtrl = TextEditingController(text: dep.residentialAddress ?? '');
      _nationalIdCtrl = TextEditingController(text: dep.nationalId ?? '');
      _sponsorType = dep.nhisNumber != null && dep.nhisNumber!.isNotEmpty
          ? 'NHIS'
          : 'Cash';
      _nhisCtrl = TextEditingController(text: dep.nhisNumber ?? '');
      _nhisExpiryCtrl = TextEditingController(text: dep.nhisExpiryDateText ?? '');
      _bloodGroup = dep.bloodGroup ?? 'Unknown';
      _allergyCtrl = TextEditingController(text: dep.allergies ?? '');
      _chronicConditionsCtrl =
          TextEditingController(text: dep.chronicConditions ?? '');
      _emergencyCtrl = TextEditingController(text: dep.emergencyContact ?? '');
      _nokPhoneCtrl =
          TextEditingController(text: dep.emergencyContactPhone ?? '');
      _nokRelationship = dep.emergencyRelationship ?? 'Relative';
    } else {
      _givenCtrl = TextEditingController(text: prof?.givenName ?? '');
      _otherNamesCtrl = TextEditingController(text: prof?.otherNames ?? '');
      _familyCtrl = TextEditingController(text: prof?.familyName ?? '');
      _relationship = widget.isFamilyMember ? 'Child' : 'Self';
      _gender = prof?.gender == 'male' ? 'male' : 'female';
      _dobCtrl = TextEditingController(text: prof?.dateOfBirthText ?? '');
      _phoneCtrl = TextEditingController(text: prof?.phoneNumber ?? '');
      _maritalStatus = prof?.maritalStatus ?? 'Single';
      _residentialCtrl = TextEditingController(
        text: prof?.community ?? prof?.residentialArea ?? '',
      );
      _addressCtrl = TextEditingController(
        text: prof?.residentialAddress ?? '',
      );
      _nationalIdCtrl = TextEditingController(text: prof?.nationalId ?? '');
      _sponsorType = prof?.nhisNumber != null && prof!.nhisNumber!.isNotEmpty
          ? 'NHIS'
          : 'Cash';
      _nhisCtrl = TextEditingController(text: prof?.nhisNumber ?? '');
      _nhisExpiryCtrl =
          TextEditingController(text: prof?.nhisExpiryDateText ?? '');
      _bloodGroup = prof?.bloodGroup ?? 'Unknown';
      _allergyCtrl = TextEditingController(text: prof?.allergies ?? '');
      _chronicConditionsCtrl =
          TextEditingController(text: prof?.chronicConditions ?? '');
      _emergencyCtrl = TextEditingController(
        text: prof?.emergencyContact ?? '',
      );
      _nokPhoneCtrl =
          TextEditingController(text: prof?.emergencyContactPhone ?? '');
      _nokRelationship = prof?.emergencyRelationship ?? 'Relative';
    }

    final existingAllergies = (dep?.allergies ?? prof?.allergies ?? '').trim();
    if (existingAllergies.isEmpty) {
      _selectedAllergies.add('None known');
    } else {
      for (final item in _commonAllergies) {
        if (existingAllergies.toLowerCase().contains(item.toLowerCase())) {
          _selectedAllergies.add(item);
        }
      }
    }
  }

  @override
  void dispose() {
    _givenCtrl.dispose();
    _otherNamesCtrl.dispose();
    _familyCtrl.dispose();
    _dobCtrl.dispose();
    _phoneCtrl.dispose();
    _residentialCtrl.dispose();
    _addressCtrl.dispose();
    _nationalIdCtrl.dispose();
    _nhisCtrl.dispose();
    _nhisExpiryCtrl.dispose();
    _allergyCtrl.dispose();
    _chronicConditionsCtrl.dispose();
    _emergencyCtrl.dispose();
    _nokPhoneCtrl.dispose();
    super.dispose();
  }

  void _autoAdvance(List<_ProfileSurveyStepSpec> steps) {
    Future.delayed(const Duration(milliseconds: 280), () {
      if (!mounted) return;
      _goNext(steps);
    });
  }

  void _toggleAllergyCheckbox(String item) {
    setState(() {
      if (item == 'None known') {
        _selectedAllergies
          ..clear()
          ..add('None known');
        _allergyCtrl.text = 'None known';
      } else {
        _selectedAllergies.remove('None known');
        if (_selectedAllergies.contains(item)) {
          _selectedAllergies.remove(item);
        } else {
          _selectedAllergies.add(item);
        }
        _allergyCtrl.text = _selectedAllergies.join(', ');
      }
    });
  }

  Future<void> _pickDate(TextEditingController controller) async {
    DateTime initial = DateTime.now().subtract(const Duration(days: 365 * 30));
    if (controller.text.isNotEmpty) {
      final parsed = PatientProfile.parseDateOnly(controller.text);
      if (parsed != null) initial = parsed;
    }

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1900),
      lastDate: DateTime(2050),
      helpText: 'SELECT DATE',
    );

    if (picked != null && mounted) {
      setState(() {
        controller.text = PatientProfile.formatDateOnly(picked);
      });
    }
  }

  List<_ProfileSurveyStepSpec> _buildSteps() {
    return [
      _ProfileSurveyStepSpec(
        id: 'given_name',
        icon: Icons.person_outline_rounded,
        labelText: 'First / Given Name *',
        question: widget.isFamilyMember
            ? 'What is your family member\'s first name?'
            : 'What is your first name?',
        helper:
            'Private & Stored on Your Phone — enter legal name as used at healthcare facilities.',
        isRequired: true,
        controller: _givenCtrl,
        hintText: 'e.g. Kwame or Ama',
        validator: (v) => v == null || v.trim().isEmpty
            ? 'Please enter your first name'
            : null,
        extraContent: widget.isFamilyMember
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: _relationship,
                    decoration: const InputDecoration(
                      labelText: 'Relationship to You *',
                      prefixIcon: Icon(Icons.people_outline_rounded),
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'Child', child: Text('Child (Son / Daughter)')),
                      DropdownMenuItem(value: 'Mother', child: Text('Mother')),
                      DropdownMenuItem(value: 'Father', child: Text('Father')),
                      DropdownMenuItem(value: 'Spouse', child: Text('Spouse (Husband / Wife)')),
                      DropdownMenuItem(value: 'Sibling', child: Text('Sibling (Brother / Sister)')),
                      DropdownMenuItem(value: 'Ward', child: Text('Ward / Legal Dependant')),
                      DropdownMenuItem(value: 'Parent', child: Text('Parent / Older Adult')),
                      DropdownMenuItem(value: 'Other', child: Text('Other')),
                    ],
                    onChanged: (val) {
                      if (val != null) setState(() => _relationship = val);
                    },
                  ),
                ],
              )
            : null,
      ),
      _ProfileSurveyStepSpec(
        id: 'family_name',
        icon: Icons.badge_outlined,
        labelText: 'Family Name (Surname) *',
        question: 'What is the family name (surname)?',
        helper: 'Enter legal family name.',
        isRequired: true,
        controller: _familyCtrl,
        hintText: 'e.g. Mensah or Osei',
        validator: (v) => v == null || v.trim().isEmpty
            ? 'Please enter your family name'
            : null,
      ),
      _ProfileSurveyStepSpec(
        id: 'gender',
        icon: Icons.wc_rounded,
        labelText: 'Biological Sex (Strictly Female or Male) *',
        question: 'What is the recorded biological sex?',
        helper: 'Tap Female or Male to select.',
        selectedOption: _gender,
        onSelectOption: (val) => setState(() => _gender = val),
        gridColumns: 2,
        options: const [
          _ProfileSurveyOption(
            value: 'female',
            title: 'Female',
            subtitle: 'Tap to select',
            icon: Icons.female_rounded,
          ),
          _ProfileSurveyOption(
            value: 'male',
            title: 'Male',
            subtitle: 'Tap to select',
            icon: Icons.male_rounded,
          ),
        ],
      ),
      _ProfileSurveyStepSpec(
        id: 'dob',
        icon: Icons.cake_outlined,
        labelText: 'Date of Birth (DD-MM-YYYY) *',
        question: 'When were you / they born?',
        helper:
            'Tap calendar or enter date as DD-MM-YYYY. Matches facility registration.',
        controller: _dobCtrl,
        hintText: 'e.g. 14-08-1990',
        keyboardType: TextInputType.datetime,
        isDatePicker: true,
      ),
      _ProfileSurveyStepSpec(
        id: 'phone',
        icon: Icons.phone_android_rounded,
        labelText: 'Phone Number (10 digits)',
        question: 'What is the mobile contact number?',
        helper: 'Used for clinic notifications, digital linkage, and emergency cards.',
        controller: _phoneCtrl,
        hintText: '0241234567',
        keyboardType: TextInputType.phone,
        maxLength: 10,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(10),
        ],
        extraContent: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 12),
            TextFormField(
              controller: _otherNamesCtrl,
              decoration: const InputDecoration(
                labelText: 'Other Names / Middle Name (Optional)',
                prefixIcon: Icon(Icons.badge_outlined),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _maritalStatus,
              decoration: const InputDecoration(
                labelText: 'Marital Status',
                prefixIcon: Icon(Icons.family_restroom_outlined),
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: 'Single', child: Text('Single')),
                DropdownMenuItem(value: 'Married', child: Text('Married')),
                DropdownMenuItem(value: 'Divorced', child: Text('Divorced')),
                DropdownMenuItem(value: 'Widowed', child: Text('Widowed')),
                DropdownMenuItem(value: 'Separated', child: Text('Separated')),
                DropdownMenuItem(value: 'Cohabiting', child: Text('Cohabiting')),
                DropdownMenuItem(value: 'Not Specified', child: Text('Not Specified')),
              ],
              onChanged: (val) {
                if (val != null) setState(() => _maritalStatus = val);
              },
            ),
          ],
        ),
      ),
      _ProfileSurveyStepSpec(
        id: 'residential',
        icon: Icons.location_on_outlined,
        labelText: 'Community or Town *',
        question: 'Where do you / they reside?',
        helper: 'Enter residential community and street or digital address.',
        controller: _residentialCtrl,
        hintText: 'e.g. Accra, Kumasi, Cape Coast, Tamale',
        quickChips: const [
          'Accra',
          'Kumasi',
          'Cape Coast',
          'Takoradi',
          'Tamale',
          'Ho',
        ],
        extraContent: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 12),
            TextFormField(
              controller: _addressCtrl,
              decoration: const InputDecoration(
                labelText: 'Residential Address / GhanaPost GPS (Optional)',
                hintText: 'e.g. GA-183-9022 or House 4, Street 2',
                prefixIcon: Icon(Icons.home_outlined),
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
      _ProfileSurveyStepSpec(
        id: 'national_id',
        icon: Icons.credit_card_rounded,
        labelText: 'Ghana Card & Health Insurance *',
        question: 'Identification & Insurance Details',
        helper:
            'National ID and NHIS information enable instant registration at any facility.',
        controller: _nationalIdCtrl,
        hintText: 'e.g. GHA-712345678-9',
        extraContent: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _sponsorType,
              decoration: const InputDecoration(
                labelText: 'Insurance / Payment Sponsor *',
                prefixIcon: Icon(Icons.shield_outlined),
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: 'NHIS', child: Text('NHIS (National Health Insurance)')),
                DropdownMenuItem(value: 'Private Insurance', child: Text('Private Health Insurance')),
                DropdownMenuItem(value: 'Corporate', child: Text('Corporate Sponsor')),
                DropdownMenuItem(value: 'Cash', child: Text('Out-of-Pocket / Cash')),
              ],
              onChanged: (val) {
                if (val != null) setState(() => _sponsorType = val);
              },
            ),
            if (_sponsorType != 'Cash') ...[
              const SizedBox(height: 12),
              TextFormField(
                controller: _nhisCtrl,
                decoration: InputDecoration(
                  labelText: _sponsorType == 'NHIS'
                      ? 'NHIS Membership Number *'
                      : 'Insurance Policy Number *',
                  hintText: 'e.g. 12345678',
                  prefixIcon: const Icon(Icons.badge_outlined),
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _nhisExpiryCtrl,
                keyboardType: TextInputType.datetime,
                decoration: InputDecoration(
                  labelText: 'Date of Expiry (DD-MM-YYYY) *',
                  hintText: 'DD-MM-YYYY (e.g. 31-12-2027)',
                  prefixIcon: const Icon(Icons.event_outlined),
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.calendar_month_rounded),
                    onPressed: () => _pickDate(_nhisExpiryCtrl),
                  ),
                  border: const OutlineInputBorder(),
                ),
              ),
            ],
          ],
        ),
      ),
      _ProfileSurveyStepSpec(
        id: 'blood_group',
        icon: Icons.bloodtype_outlined,
        labelText: 'Blood Group',
        question: 'What is the blood group? (Optional)',
        helper: 'Displayed on Emergency Card and medical exchange summaries.',
        selectedOption: _bloodGroup,
        onSelectOption: (val) => setState(() => _bloodGroup = val),
        gridColumns: 3,
        options: [
          for (final bg in [
            'O+',
            'O-',
            'A+',
            'A-',
            'B+',
            'B-',
            'AB+',
            'AB-',
            'Unknown',
          ])
            _ProfileSurveyOption(
              value: bg,
              title: bg == 'Unknown' ? 'Not Sure' : bg,
              subtitle: bg == 'Unknown' ? 'Skip' : 'Group $bg',
              icon: bg == 'Unknown'
                  ? Icons.help_outline_rounded
                  : Icons.bloodtype_rounded,
            ),
        ],
      ),
      _ProfileSurveyStepSpec(
        id: 'allergies',
        icon: Icons.medical_information_outlined,
        labelText: 'Allergies, Conditions & Emergency Contact',
        question: 'Medical Alerts & Emergency Contact',
        helper: 'Essential medical safety information shared with care providers.',
        controller: _allergyCtrl,
        hintText: 'e.g. Penicillin, Peanuts, Sulfa medications',
        maxLines: 1,
        quickChips: _commonAllergies,
        isMultiSelectCheckboxes: true,
        extraContent: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 14),
            TextFormField(
              controller: _chronicConditionsCtrl,
              decoration: const InputDecoration(
                labelText: 'Chronic / Existing Conditions (Optional)',
                hintText: 'e.g. Hypertension, Diabetes, Asthma, Sickle Cell',
                prefixIcon: Icon(Icons.healing_outlined),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _emergencyCtrl,
              decoration: const InputDecoration(
                labelText: 'Next of Kin / Emergency Contact Name *',
                hintText: 'e.g. Kwame Mensah',
                prefixIcon: Icon(Icons.contact_emergency_outlined),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _nokPhoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Emergency Contact Phone (10 digits)',
                hintText: '0241234567',
                prefixIcon: Icon(Icons.phone_outlined),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: _nokRelationship,
              decoration: const InputDecoration(
                labelText: 'Emergency Contact Relationship',
                prefixIcon: Icon(Icons.people_outline),
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: 'Mother', child: Text('Mother')),
                DropdownMenuItem(value: 'Father', child: Text('Father')),
                DropdownMenuItem(value: 'Spouse', child: Text('Spouse')),
                DropdownMenuItem(value: 'Child', child: Text('Child')),
                DropdownMenuItem(value: 'Sibling', child: Text('Sibling')),
                DropdownMenuItem(value: 'Guardian', child: Text('Guardian')),
                DropdownMenuItem(value: 'Relative', child: Text('Relative')),
                DropdownMenuItem(value: 'Other', child: Text('Other')),
              ],
              onChanged: (val) {
                if (val != null) setState(() => _nokRelationship = val);
              },
            ),
          ],
        ),
      ),
    ];
  }

  bool _validateCurrentStep(_ProfileSurveyStepSpec step) {
    if (step.validator != null) {
      final err = step.validator!(step.controller?.text);
      if (err != null) {
        setState(() => _errorMessage = err);
        return false;
      }
    }
    setState(() => _errorMessage = null);
    return true;
  }

  void _goNext(List<_ProfileSurveyStepSpec> steps) {
    final current = steps[_stepIndex];
    if (!_validateCurrentStep(current)) return;

    if (_stepIndex < steps.length - 1) {
      setState(() {
        _stepIndex++;
        _errorMessage = null;
      });
    } else {
      _save();
    }
  }

  void _goPrevious() {
    if (_stepIndex > 0) {
      setState(() {
        _stepIndex--;
        _errorMessage = null;
      });
    }
  }

  void _save() {
    if (_givenCtrl.text.trim().isEmpty) {
      setState(() {
        _stepIndex = 0;
        _errorMessage = 'Please enter first name';
      });
      return;
    }
    if (_familyCtrl.text.trim().isEmpty) {
      setState(() {
        _stepIndex = 1;
        _errorMessage = 'Please enter family name';
      });
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    final given = _givenCtrl.text.trim();
    final other = _otherNamesCtrl.text.trim().isNotEmpty ? _otherNamesCtrl.text.trim() : null;
    final family = _familyCtrl.text.trim();
    final dob = PatientProfile.parseDateOnly(_dobCtrl.text);
    final nhisExpiry = PatientProfile.parseDateOnly(_nhisExpiryCtrl.text);

    final allergyText = _allergyCtrl.text.trim();
    final resolvedAllergies =
        allergyText.isEmpty || allergyText == 'None known' ? null : allergyText;

    final phone = _phoneCtrl.text.trim().isNotEmpty ? _phoneCtrl.text.trim() : null;
    final community = _residentialCtrl.text.trim().isNotEmpty ? _residentialCtrl.text.trim() : null;
    final address = _addressCtrl.text.trim().isNotEmpty ? _addressCtrl.text.trim() : null;
    final nationalId = _nationalIdCtrl.text.trim().isNotEmpty ? _nationalIdCtrl.text.trim() : null;
    final nhisNum = _nhisCtrl.text.trim().isNotEmpty ? _nhisCtrl.text.trim() : null;
    final blood = _bloodGroup != 'Unknown' ? _bloodGroup : null;
    final conditions = _chronicConditionsCtrl.text.trim().isNotEmpty ? _chronicConditionsCtrl.text.trim() : null;
    final emergency = _emergencyCtrl.text.trim().isNotEmpty ? _emergencyCtrl.text.trim() : null;
    final emergencyPhone = _nokPhoneCtrl.text.trim().isNotEmpty ? _nokPhoneCtrl.text.trim() : null;

    if (widget.isFamilyMember) {
      if (widget.dependant == null) {
        widget.service.addDependant(
          givenName: given,
          familyName: family,
          otherNames: other,
          relationship: _relationship,
          gender: _gender,
          dateOfBirth: dob,
          nationalId: nationalId,
          nhisNumber: nhisNum,
          nhisStatus: nhisNum != null ? 'Active' : null,
          nhisExpiryDate: nhisExpiry,
          maritalStatus: _maritalStatus,
          phoneNumber: phone,
          community: community,
          residentialAddress: address,
          emergencyContact: emergency,
          emergencyContactPhone: emergencyPhone,
          emergencyRelationship: _nokRelationship,
          chronicConditions: conditions,
          bloodGroup: blood,
          allergies: resolvedAllergies,
        );
      } else {
        final current = widget.dependant!;
        final updated = MyHealthDependant(
          dependantId: current.dependantId,
          subUniversalPersonKey: current.subUniversalPersonKey,
          givenName: given,
          familyName: family,
          otherNames: other,
          relationship: _relationship,
          gender: _gender,
          dateOfBirth: dob,
          nationalId: nationalId,
          nhisNumber: nhisNum,
          nhisStatus: nhisNum != null ? 'Active' : null,
          nhisExpiryDate: nhisExpiry,
          maritalStatus: _maritalStatus,
          phoneNumber: phone,
          community: community,
          residentialAddress: address,
          emergencyContact: emergency,
          emergencyContactPhone: emergencyPhone,
          emergencyRelationship: _nokRelationship,
          chronicConditions: conditions,
          bloodGroup: blood,
          allergies: resolvedAllergies,
          notes: current.notes,
          authorizationStatus: current.authorizationStatus,
          linkedAt: current.linkedAt,
          updatedAt: DateTime.now().toUtc(),
        );
        widget.service.updateDependant(updated);
      }

      setState(() => _isSaving = false);
      Navigator.of(context).pop(true);
      return;
    }

    final isEdit = widget.profile != null || widget.service.getMasterPatientProfile() != null;
    final result = !isEdit
        ? widget.service.createMasterPatientProfile(
            givenName: given,
            familyName: family,
            otherNames: other,
            dateOfBirth: dob,
            gender: _gender,
            phoneNumber: phone,
            maritalStatus: _maritalStatus,
            nationalId: nationalId,
            nhisNumber: nhisNum,
            nhisStatus: nhisNum != null ? 'Active' : null,
            nhisExpiryDate: nhisExpiry,
            residentialArea: community,
            community: community,
            residentialAddress: address,
            bloodGroup: blood,
            allergies: resolvedAllergies,
            chronicConditions: conditions,
            emergencyContact: emergency,
            emergencyContactPhone: emergencyPhone,
            emergencyRelationship: _nokRelationship,
          )
        : widget.service.updateMasterPatientProfile(
            givenName: given,
            familyName: family,
            otherNames: other,
            dateOfBirth: dob,
            gender: _gender,
            phoneNumber: phone,
            maritalStatus: _maritalStatus,
            nationalId: nationalId,
            nhisNumber: nhisNum,
            nhisStatus: nhisNum != null ? 'Active' : null,
            nhisExpiryDate: nhisExpiry,
            residentialArea: community,
            community: community,
            residentialAddress: address,
            bloodGroup: blood,
            allergies: resolvedAllergies,
            chronicConditions: conditions,
            emergencyContact: emergency,
            emergencyContactPhone: emergencyPhone,
            emergencyRelationship: _nokRelationship,
          );

    setState(() => _isSaving = false);

    if (result.isSuccess) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _errorMessage = result.errorOrNull;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEdit = widget.isFamilyMember
        ? widget.dependant != null
        : (widget.profile != null || widget.service.getMasterPatientProfile() != null);
    final steps = _buildSteps();
    final safeIndex = _stepIndex.clamp(0, steps.length - 1);
    final step = steps[safeIndex];
    final isLast = safeIndex == steps.length - 1;
    final progress = (safeIndex + 1) / steps.length;
    final canQuickSave = !isLast && safeIndex >= 1;

    final titleText = widget.isFamilyMember
        ? (isEdit ? 'Edit Family Member' : 'Add Family Member')
        : (isEdit ? 'Edit Profile Details' : 'Create Master Profile');

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 60,
        title: Text(
          titleText,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Progress & Privacy Header
            Padding(
              padding: const EdgeInsets.fromLTRB(
                GSSpacing.phonePagePadding,
                8,
                GSSpacing.phonePagePadding,
                8,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Step ${safeIndex + 1} of ${steps.length}',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      Row(
                        children: [
                          Icon(
                            Icons.shield_outlined,
                            size: 15,
                            color: theme.colorScheme.primary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Private & Stored on Your Phone',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 8,
                      backgroundColor:
                          theme.colorScheme.surfaceContainerHighest,
                    ),
                  ),
                ],
              ),
            ),

            // Active Single Question Card
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: GSSpacing.phonePagePadding,
                  vertical: 10,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surfaceContainerHighest
                            .withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: theme.colorScheme.outlineVariant,
                          width: 1.4,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.primary.withValues(
                                    alpha: 0.14,
                                  ),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Icon(
                                  step.icon,
                                  size: 26,
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Text(
                                  step.question,
                                  style: theme.textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 20,
                                    height: 1.25,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            step.helper,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontSize: 14,
                              height: 1.35,
                              color: theme.colorScheme.onSurfaceVariant,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    if (step.options != null)
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final cols = step.gridColumns;
                          final spacing = 10.0;
                          final tileWidth =
                              (constraints.maxWidth - spacing * (cols - 1)) /
                              cols;
                          return Wrap(
                            spacing: spacing,
                            runSpacing: spacing,
                            children: step.options!.map((opt) {
                              final isSelected =
                                  step.selectedOption == opt.value;
                              return SizedBox(
                                width: tileWidth,
                                child: _buildOptionGridTile(
                                  theme: theme,
                                  option: opt,
                                  isSelected: isSelected,
                                  compact: cols >= 3,
                                  onTap: () {
                                    step.onSelectOption?.call(opt.value);
                                    _autoAdvance(steps);
                                  },
                                ),
                              );
                            }).toList(),
                          );
                        },
                      )
                    else ...[
                      if (step.isMultiSelectCheckboxes &&
                          step.quickChips.isNotEmpty) ...[
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final tileWidth = (constraints.maxWidth - 10) / 2;
                            return Wrap(
                              spacing: 10,
                              runSpacing: 10,
                              children: step.quickChips.map((chip) {
                                final checked = _selectedAllergies.contains(
                                  chip,
                                );
                                return SizedBox(
                                  width: tileWidth,
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(14),
                                    onTap: () => _toggleAllergyCheckbox(chip),
                                    child: AnimatedContainer(
                                      duration: const Duration(
                                        milliseconds: 160,
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 10,
                                      ),
                                      decoration: BoxDecoration(
                                        color: checked
                                            ? theme.colorScheme.primary
                                                  .withValues(alpha: 0.14)
                                            : theme.colorScheme.surface,
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(
                                          color: checked
                                              ? theme.colorScheme.primary
                                              : theme
                                                    .colorScheme
                                                    .outlineVariant,
                                          width: checked ? 2.2 : 1.3,
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          Checkbox(
                                            value: checked,
                                            activeColor:
                                                theme.colorScheme.primary,
                                            visualDensity:
                                                VisualDensity.compact,
                                            onChanged: (_) =>
                                                _toggleAllergyCheckbox(chip),
                                          ),
                                          Expanded(
                                            child: Text(
                                              chip,
                                              style: TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w800,
                                                color: checked
                                                    ? theme.colorScheme.primary
                                                    : theme
                                                          .colorScheme
                                                          .onSurface,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            );
                          },
                        ),
                        const SizedBox(height: 14),
                      ],
                      TextFormField(
                        controller: step.controller,
                        keyboardType: step.keyboardType,
                        maxLines: step.maxLines,
                        maxLength: step.maxLength,
                        inputFormatters: step.inputFormatters,
                        textInputAction: isLast
                            ? TextInputAction.done
                            : TextInputAction.next,
                        onFieldSubmitted: (_) => _goNext(steps),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                        decoration: InputDecoration(
                          labelText: step.labelText,
                          hintText: step.hintText,
                          counterText: '',
                          prefixIcon: Icon(step.icon),
                          border: const OutlineInputBorder(),
                          suffixIcon: step.isDatePicker
                              ? IconButton(
                                  icon: Icon(
                                    Icons.calendar_month_rounded,
                                    color: theme.colorScheme.primary,
                                  ),
                                  tooltip: 'Select date on calendar',
                                  onPressed: () => _pickDate(step.controller!),
                                )
                              : null,
                        ),
                      ),
                      if (step.isDatePicker) ...[
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: () => _pickDate(step.controller!),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(double.infinity, 52),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: const Icon(
                            Icons.calendar_month_rounded,
                            size: 22,
                          ),
                          label: const Text(
                            'Open Calendar Picker',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                      if (!step.isMultiSelectCheckboxes &&
                          step.quickChips.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final tileWidth = (constraints.maxWidth - 10) / 2;
                            return Wrap(
                              spacing: 10,
                              runSpacing: 10,
                              children: [
                                for (final chip in step.quickChips)
                                  SizedBox(
                                    width: tileWidth,
                                    child: InkWell(
                                      onTap: () {
                                        setState(() {
                                          step.controller?.text = chip;
                                        });
                                        _autoAdvance(steps);
                                      },
                                      borderRadius: BorderRadius.circular(14),
                                      child: AnimatedContainer(
                                        duration: const Duration(
                                          milliseconds: 160,
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 12,
                                        ),
                                        decoration: BoxDecoration(
                                          color:
                                              step.controller?.text.trim() ==
                                                  chip
                                              ? theme.colorScheme.primary
                                                    .withValues(alpha: 0.16)
                                              : theme.colorScheme.surface,
                                          borderRadius: BorderRadius.circular(
                                            14,
                                          ),
                                          border: Border.all(
                                            color:
                                                step.controller?.text.trim() ==
                                                    chip
                                                ? theme.colorScheme.primary
                                                : theme
                                                      .colorScheme
                                                      .outlineVariant,
                                            width:
                                                step.controller?.text.trim() ==
                                                    chip
                                                ? 2.2
                                                : 1.3,
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Expanded(
                                              child: Text(
                                                chip,
                                                style: TextStyle(
                                                  fontSize: 15,
                                                  fontWeight: FontWeight.w800,
                                                  color:
                                                      step.controller?.text
                                                              .trim() ==
                                                          chip
                                                      ? theme
                                                            .colorScheme
                                                            .primary
                                                      : theme
                                                            .colorScheme
                                                            .onSurface,
                                                ),
                                              ),
                                            ),
                                            Icon(
                                              step.controller?.text.trim() ==
                                                      chip
                                                  ? Icons.check_circle_rounded
                                                  : Icons.circle_outlined,
                                              size: 20,
                                              color:
                                                  step.controller?.text
                                                          .trim() ==
                                                      chip
                                                  ? theme.colorScheme.primary
                                                  : theme
                                                        .colorScheme
                                                        .onSurfaceVariant,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            );
                          },
                        ),
                      ],
                    ],

                    if (step.extraContent != null) ...[
                      const SizedBox(height: 14),
                      step.extraContent!,
                    ],

                    if (_errorMessage != null) ...[
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.error.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: theme.colorScheme.error),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.error_outline_rounded,
                              color: theme.colorScheme.error,
                              size: 22,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _errorMessage!,
                                style: TextStyle(
                                  color: theme.colorScheme.error,
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),

            // Bottom Navigation Bar with Large Previous & Next / Save Buttons
            Container(
              padding: const EdgeInsets.fromLTRB(
                GSSpacing.phonePagePadding,
                10,
                GSSpacing.phonePagePadding,
                12,
              ),
              decoration: BoxDecoration(
                color: theme.scaffoldBackgroundColor,
                border: Border(
                  top: BorderSide(color: theme.colorScheme.outlineVariant),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: safeIndex > 0
                              ? _goPrevious
                              : () => Navigator.of(context).pop(false),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(double.infinity, 54),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: Icon(
                            safeIndex > 0
                                ? Icons.arrow_back_rounded
                                : Icons.close_rounded,
                            size: 22,
                          ),
                          label: Text(
                            safeIndex > 0 ? 'Previous' : 'Cancel',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: _isSaving ? null : () => _goNext(steps),
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(double.infinity, 54),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: Icon(
                            isLast
                                ? Icons.check_circle_outline_rounded
                                : Icons.arrow_forward_rounded,
                            size: 22,
                          ),
                          label: Text(
                            isLast
                                ? (isEdit ? 'Save Changes' : (widget.isFamilyMember ? 'Save Family Member' : 'Create Profile'))
                                : 'Next',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (canQuickSave) ...[
                    const SizedBox(height: 6),
                    TextButton.icon(
                      onPressed: _isSaving ? null : _save,
                      icon: const Icon(Icons.done_all_rounded, size: 18),
                      label: Text(
                        isEdit ? 'Save Changes' : (widget.isFamilyMember ? 'Save Family Member' : 'Create Profile'),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOptionGridTile({
    required ThemeData theme,
    required _ProfileSurveyOption option,
    required bool isSelected,
    required bool compact,
    required VoidCallback onTap,
  }) {
    final primary = theme.colorScheme.primary;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 10 : 14,
          vertical: compact ? 12 : 14,
        ),
        decoration: BoxDecoration(
          color: isSelected
              ? primary.withValues(alpha: 0.16)
              : theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? primary : theme.colorScheme.outlineVariant,
            width: isSelected ? 2.5 : 1.4,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: compact ? 34 : 40,
                  height: compact ? 34 : 40,
                  decoration: BoxDecoration(
                    color: isSelected
                        ? primary
                        : primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    option.icon,
                    size: compact ? 18 : 22,
                    color: isSelected ? Colors.white : primary,
                  ),
                ),
                Icon(
                  isSelected
                      ? Icons.check_circle_rounded
                      : Icons.circle_outlined,
                  size: compact ? 20 : 24,
                  color: isSelected
                      ? primary
                      : theme.colorScheme.onSurfaceVariant,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              option.title,
              style: TextStyle(
                fontSize: compact ? 15 : 16,
                fontWeight: FontWeight.w800,
                color: isSelected ? primary : theme.colorScheme.onSurface,
              ),
            ),
            if (!compact) ...[
              const SizedBox(height: 2),
              Text(
                option.subtitle,
                style: TextStyle(
                  fontSize: 12,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
