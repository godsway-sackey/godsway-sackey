import 'package:flutter/material.dart';
import 'package:health_centre_app/gs_healthos_core.dart';

import '../../models/nhis_and_licence_config.dart';
import '../widgets/onboarding_ui_widgets.dart';

class Step5NhisLicensingStep extends StatefulWidget {
  final FacilityTier tier;
  final FacilityNhisConfig initialNhis;
  final FacilityHefraConfig initialHefra;
  final SoftwareLicenceConfig initialLicence;
  final void Function(
    FacilityNhisConfig nhis,
    FacilityHefraConfig hefra,
    SoftwareLicenceConfig licence,
  ) onSave;
  final VoidCallback onBack;
  final VoidCallback onNext;

  const Step5NhisLicensingStep({
    super.key,
    required this.tier,
    required this.initialNhis,
    required this.initialHefra,
    required this.initialLicence,
    required this.onSave,
    required this.onBack,
    required this.onNext,
  });

  @override
  State<Step5NhisLicensingStep> createState() => _Step5NhisLicensingStepState();
}

class _Step5NhisLicensingStepState extends State<Step5NhisLicensingStep> {
  late TextEditingController _hiCodeCtrl;
  late TextEditingController _hefraNumCtrl;
  late String _accreditationStatus;
  late String _classification;
  late String _ownership;
  late bool _hefraVerified;
  late bool _deliveryAuthorised;
  late String _softwareStatus;

  @override
  void initState() {
    super.initState();
    final isChps = widget.tier == FacilityTier.chpsCompound;
    _hiCodeCtrl = TextEditingController(
      text: widget.initialNhis.hiCode.isNotEmpty
          ? widget.initialNhis.hiCode
          : (isChps ? 'HI-VR-CHPS-081' : 'HI-VR-HC-042'),
    );
    _hefraNumCtrl = TextEditingController(
      text: widget.initialHefra.licenceNumber.isNotEmpty
          ? widget.initialHefra.licenceNumber
          : (isChps ? 'HEFRA-VR-CHPS-902' : 'HEFRA-VR-HC-411'),
    );
    _accreditationStatus = widget.initialNhis.accreditationStatus;

    final rawClass = widget.initialNhis.claimsClassification;
    if (rawClass == 'Level A (CHPS)' || rawClass == NhisClassification.chps) {
      _classification = NhisClassification.chps;
    } else if (rawClass == 'Level B1 (Health Centre)' ||
        rawClass == NhisClassification.healthCentre ||
        rawClass == 'CHAG Health Centre / Clinic') {
      _classification = NhisClassification.healthCentre;
    } else if (rawClass == NhisClassification.clinic) {
      _classification = NhisClassification.clinic;
    } else if (rawClass == NhisClassification.maternityHome ||
        rawClass.toLowerCase() == 'maternity home') {
      _classification = NhisClassification.maternityHome;
    } else {
      _classification =
          isChps ? NhisClassification.chps : NhisClassification.healthCentre;
    }

    final rawOwner = widget.initialNhis.ownership;
    if (rawOwner.isNotEmpty && FacilityOwnership.all.contains(rawOwner)) {
      _ownership = rawOwner;
    } else if (rawClass.contains('CHAG')) {
      _ownership = FacilityOwnership.chag;
    } else {
      _ownership = FacilityOwnership.government;
    }

    _hefraVerified = widget.initialHefra.isVerified;
    _deliveryAuthorised = widget.initialHefra.deliveryAuthorised;
    _softwareStatus = widget.initialLicence.status;
  }

  @override
  void dispose() {
    _hiCodeCtrl.dispose();
    _hefraNumCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    final nhis = widget.initialNhis.copyWith(
      hiCode: _hiCodeCtrl.text.trim(),
      accreditationStatus: _accreditationStatus,
      claimsClassification: _classification,
      ownership: _ownership,
    );
    final hefra = widget.initialHefra.copyWith(
      licenceNumber: _hefraNumCtrl.text.trim(),
      isVerified: _hefraVerified,
      deliveryAuthorised: _deliveryAuthorised,
    );
    final licence = widget.initialLicence.copyWith(
      status: _softwareStatus,
    );

    widget.onSave(nhis, hefra, licence);
    widget.onNext();
  }

  @override
  Widget build(BuildContext context) {
    final isChps = widget.tier == FacilityTier.chpsCompound;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const OnboardingHeader(
            step: 5,
            title: 'NHIS Accreditation & Licensing Separation',
            subtitle:
                'Statutory HeFRA licensing, NHIA provider accreditation, and HealthOS software licensing are strictly separated.',
          ),
          OnboardingCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.verified_outlined, color: Colors.blue),
                    SizedBox(width: 8),
                    Text(
                      '1. NHIA Provider Accreditation',
                      style:
                          TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                OnboardingTextField(
                  label: 'Health Insurance (HI) Facility Code',
                  hint: 'e.g. HI-VR-CHPS-081',
                  controller: _hiCodeCtrl,
                  helperText:
                      'Assigned by National Health Insurance Authority.',
                ),
                DropdownButtonFormField<String>(
                  key: const Key('dropdown_nhis_classification'),
                  initialValue: _classification,
                  decoration: const InputDecoration(
                    labelText: 'NHIS Classification',
                  ),
                  items: NhisClassification.all
                      .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _classification = v);
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  key: const Key('dropdown_facility_ownership'),
                  initialValue: _ownership,
                  decoration: const InputDecoration(
                    labelText: 'Ownership',
                  ),
                  items: FacilityOwnership.all
                      .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _ownership = v);
                  },
                ),
                const SizedBox(height: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Accreditation Status',
                      style:
                          TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ChoiceChip(
                          label: const Text('Unverified'),
                          selected: _accreditationStatus == 'unverified',
                          onSelected: (v) => setState(
                              () => _accreditationStatus = 'unverified'),
                        ),
                        ChoiceChip(
                          label: const Text('Verified Active'),
                          selected: _accreditationStatus == 'verified',
                          onSelected: (v) =>
                              setState(() => _accreditationStatus = 'verified'),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
          OnboardingCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.gavel_outlined, color: Colors.deepPurple),
                    SizedBox(width: 8),
                    Text(
                      '2. HeFRA Statutory Facility Licence',
                      style:
                          TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                OnboardingTextField(
                  label: 'HeFRA Facility Licence Number',
                  hint: 'e.g. HEFRA-VR-CHPS-902',
                  controller: _hefraNumCtrl,
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _hefraVerified,
                  title: const Text('HeFRA Licence Verified by Directorate'),
                  onChanged: (v) => setState(() => _hefraVerified = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _deliveryAuthorised,
                  title: const Text('Maternity & Facility Delivery Authorised'),
                  subtitle: Text(
                    isChps
                        ? 'Requires standard delivery room, incubator and midwife station.'
                        : 'Requires primary health centre labour ward clearance.',
                    style: const TextStyle(fontSize: 12),
                  ),
                  onChanged: (v) => setState(() => _deliveryAuthorised = v),
                ),
              ],
            ),
          ),
          OnboardingNavButtons(
            onBack: widget.onBack,
            onNext: _submit,
            nextLabel: 'Continue to Summary',
          ),
        ],
      ),
    );
  }
}
