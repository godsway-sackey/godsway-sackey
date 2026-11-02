import 'package:flutter/material.dart';
import 'package:health_centre_app/gs_healthos_core.dart';

import '../../models/onboarding_facility.dart';
import '../widgets/onboarding_ui_widgets.dart';

class Step1FacilityIdentityStep extends StatefulWidget {
  final OnboardingFacility initialFacility;
  final ValueChanged<OnboardingFacility> onSave;
  final VoidCallback onNext;

  const Step1FacilityIdentityStep({
    super.key,
    required this.initialFacility,
    required this.onSave,
    required this.onNext,
  });

  @override
  State<Step1FacilityIdentityStep> createState() =>
      _Step1FacilityIdentityStepState();
}

class _Step1FacilityIdentityStepState extends State<Step1FacilityIdentityStep> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _nameCtrl;
  late TextEditingController _identifierCtrl;
  late TextEditingController _regionCtrl;
  late TextEditingController _districtCtrl;
  late TextEditingController _subdistrictCtrl;
  late TextEditingController _locationCtrl;
  late TextEditingController _phoneCtrl;
  late TextEditingController _emailCtrl;

  @override
  void initState() {
    super.initState();
    final f = widget.initialFacility;
    _nameCtrl = TextEditingController(text: f.name);
    _identifierCtrl = TextEditingController(text: f.identifier);
    _regionCtrl =
        TextEditingController(text: f.region.isEmpty ? 'Volta' : f.region);
    _districtCtrl =
        TextEditingController(text: f.district.isEmpty ? 'Anloga' : f.district);
    _subdistrictCtrl = TextEditingController(
        text: f.subdistrict.isEmpty ? 'Anyanui' : f.subdistrict);
    _locationCtrl = TextEditingController(text: f.communityOrTown);
    _phoneCtrl = TextEditingController(text: f.contactPhone);
    _emailCtrl = TextEditingController(text: f.contactEmail);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _identifierCtrl.dispose();
    _regionCtrl.dispose();
    _districtCtrl.dispose();
    _subdistrictCtrl.dispose();
    _locationCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    final updated = widget.initialFacility.copyWith(
      name: _nameCtrl.text.trim(),
      identifier: _identifierCtrl.text.trim(),
      region: _regionCtrl.text.trim(),
      district: _districtCtrl.text.trim(),
      subdistrict: _subdistrictCtrl.text.trim(),
      communityOrTown: _locationCtrl.text.trim(),
      contactPhone: _phoneCtrl.text.trim(),
      contactEmail: _emailCtrl.text.trim(),
    );

    widget.onSave(updated);
    widget.onNext();
  }

  @override
  Widget build(BuildContext context) {
    final isChps = widget.initialFacility.tier == FacilityTier.chpsCompound;
    final typeName = isChps ? 'CHPS Compound' : 'Health Centre';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const OnboardingHeader(
              step: 1,
              title: 'Facility Identity & Location',
              subtitle:
                  'Set up the essential facility identity and location. You can complete the facility profile later in Settings.',
            ),
            OnboardingCard(
              backgroundColor:
                  Theme.of(context).colorScheme.primary.withValues(alpha: 0.05),
              child: Row(
                children: [
                  Icon(
                    isChps
                        ? Icons.holiday_village_outlined
                        : Icons.local_hospital_outlined,
                    color: Theme.of(context).colorScheme.primary,
                    size: 32,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Facility Classification: $typeName',
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          isChps
                              ? 'Configured for frontline community and primary care zone workflows.'
                              : 'Configured for subdistrict primary care and referral reception.',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            OnboardingTextField(
              label: 'Facility Name *',
              hint: isChps
                  ? 'e.g. Atorkor CHPS Compound'
                  : 'e.g. Anyanui Health Centre',
              controller: _nameCtrl,
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Please enter facility name'
                  : null,
            ),
            OnboardingTextField(
              label: 'Facility Identifier / GHS Code *',
              hint: 'Enter the facility-issued code',
              controller: _identifierCtrl,
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Please enter facility identifier / GHS code'
                  : null,
            ),
            OnboardingTextField(
                label: 'Region *',
                hint: 'e.g. Volta',
                controller: _regionCtrl,
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Required' : null),
            OnboardingTextField(
                label: 'District *',
                hint: 'e.g. Anloga',
                controller: _districtCtrl,
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Required' : null),
            OnboardingTextField(
                label: 'Subdistrict',
                hint: 'e.g. Anyanui',
                controller: _subdistrictCtrl),
            OnboardingTextField(
                label: 'Town / Location',
                hint: 'e.g. Atorkor Central',
                controller: _locationCtrl),
            OnboardingTextField(
                label: 'Contact Phone',
                hint: 'e.g. 0244123456',
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone),
            OnboardingTextField(
                label: 'Official Email',
                hint: 'e.g. facility@ghs.gov.gh',
                controller: _emailCtrl,
                keyboardType: TextInputType.emailAddress),
            OnboardingNavButtons(
              onNext: _submit,
              nextLabel: 'Continue to Services',
            ),
          ],
        ),
      ),
    );
  }
}
