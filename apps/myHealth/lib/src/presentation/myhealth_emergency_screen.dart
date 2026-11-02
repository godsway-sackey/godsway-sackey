import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gs_mpi/gs_mpi.dart';

import '../models/myhealth_family.dart';
import '../models/patient_profile.dart';
import '../services/myhealth_service.dart';
import '../theme/gs_brand.dart';
import '../theme/gs_spacing.dart';
import 'myhealth_qr_screen.dart';
import 'widgets/myhealth_qr_view.dart';
import 'widgets/myhealth_ui.dart';

/// Emergency card screen: blood group, allergies, emergency contacts and an
/// emergency-only QR code.
///
/// The emergency QR is intentionally separate from the main patient ID code so
/// the patient can decide, per context, whether to carry blood group and allergy
/// detail around with them.
class MyHealthEmergencyScreen extends StatefulWidget {
  final MyHealthService service;

  const MyHealthEmergencyScreen({super.key, required this.service});

  @override
  State<MyHealthEmergencyScreen> createState() => _MyHealthEmergencyScreenState();
}

class _MyHealthEmergencyScreenState extends State<MyHealthEmergencyScreen> {
  bool _qrPayloadResolved = false;
  String? _qrPayload;
  String? _qrNotice;
  List<MyHealthQrDetail> _qrDetails = const [];

  @override
  void initState() {
    super.initState();
    _resolveEmergencyQr();
  }

  void _resolveEmergencyQr() {
    final profile = widget.service.getMasterPatientProfile();
    if (profile == null) {
      _qrPayloadResolved = false;
      return;
    }
    final summary = widget.service.emergencySummary(profile: profile);
    if (summary.isEmpty) {
      _qrPayloadResolved = true;
      _qrPayload = 'MYHEALTH-EMERGENCY-EMPTY-${profile.profileUuid.value}';
      _qrNotice =
          'No emergency details have been recorded yet. Add blood group, allergies or an emergency contact to include them in this code.';
      _qrDetails = [
        MyHealthQrDetail(
          label: 'Patient',
          value: '${profile.givenName} ${profile.familyName}',
        ),
        const MyHealthQrDetail(
          label: 'Emergency details',
          value: 'None recorded on this device',
        ),
      ];
      return;
    }
    _qrPayloadResolved = true;
    _qrPayload = jsonEncode({
      'contract': 'gs-mpi-emergency/v1',
      'profileUuid': profile.profileUuid.value,
      'emergency': summary.toJson(),
    });
    _qrDetails = [
      if (summary.bloodGroup != null)
        MyHealthQrDetail(
          label: 'Blood group',
          value: summary.bloodGroupDisplay,
        ),
      if (summary.allergies != null)
        MyHealthQrDetail(label: 'Allergies', value: summary.allergies!),
      if (summary.emergencyContact != null)
        MyHealthQrDetail(
          label: 'Emergency contact',
          value: summary.emergencyContact!,
        ),
    ];
    _qrNotice =
        'This code carries blood group, allergy and emergency contact details. Share it only with people or facilities that need to act in an emergency.';
  }

  Future<void> _regenerate() async {
    if (!mounted) return;
    setState(() {
      _qrPayloadResolved = false;
      _qrPayload = null;
      _qrNotice = null;
      _qrDetails = const [];
    });
    _resolveEmergencyQr();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brand = context.gsBrand;
    final profile = widget.service.getMasterPatientProfile();
    final contacts = widget.service.getEmergencyContacts();

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 68,
        title: Text(
          'Emergency Card',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
            fontSize: 22,
          ),
        ),
      ),
      body: SafeArea(
        child: profile == null
            ? _emptyState()
            : RefreshIndicator(
                onRefresh: () async => _regenerate(),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(
                    GSSpacing.phonePagePadding,
                    GSSpacing.sm,
                    GSSpacing.phonePagePadding,
                    GSSpacing.huge,
                  ),
                  children: [
                    _header(profile),
                    const SizedBox(height: GSSpacing.lg),
                    if (contacts.isEmpty) ...[
                      MyHealthInfoBanner(
                        message:
                            'No emergency contacts recorded. Add one below so this card can reach someone who can act for you.',
                      ),
                      const SizedBox(height: GSSpacing.lg),
                    ],
                    _emergencyCard(
                      theme,
                      brand,
                      summary: widget.service.emergencySummary(profile: profile),
                    ),
                    const SizedBox(height: GSSpacing.lg),
                    if (_qrPayloadResolved && _qrPayload != null) ...[
                      _qrSection(theme, brand),
                    ],
                    const SizedBox(height: GSSpacing.lg),
                    _contactsSection(theme, brand, contacts),
                    const SizedBox(height: GSSpacing.lg),
                    MyHealthListRow(
                      icon: Icons.person_add_outlined,
                      title: 'Add Emergency Contact',
                      subtitle: 'Name, relationship and phone number',
                      onTap: () => _addContact(context),
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _qrSection(ThemeData theme, GSBrandExtension brand) {
    return Column(
      children: [
        MyHealthSectionHeader(
          title: 'Emergency QR Code',
          subtitle:
              'Present this at an emergency desk. It carries only the details above.',
        ),
        const SizedBox(height: GSSpacing.base),
        Center(
          child: MyHealthQrView(
            payload: _qrPayload!,
            caption: 'myHealth Emergency Card',
          ),
        ),
        const SizedBox(height: GSSpacing.base),
        MyHealthCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var index = 0;
                  index < _qrDetails.length;
                  index++) ...[
                if (index > 0) const Divider(height: GSSpacing.lg),
                _qrDetailRow(theme, brand, _qrDetails[index]),
              ],
            ],
          ),
        ),
        if (_qrNotice != null) ...[
          const SizedBox(height: GSSpacing.base),
          MyHealthInfoBanner(message: _qrNotice!),
        ],
        const SizedBox(height: GSSpacing.lg),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(double.infinity, 52),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(brand.buttonRadius),
            ),
          ),
          onPressed: _regenerate,
          icon: const Icon(Icons.refresh_rounded, size: 22),
          label: const Text(
            'Update Emergency Code',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }

  Widget _emptyState() {
    return ListView(
      padding: const EdgeInsets.all(GSSpacing.phonePagePadding),
      children: [
        MyHealthEmptyState(
          icon: Icons.person_outline_rounded,
          title: 'Create your patient profile first',
          message:
              'Your emergency card uses the profile and contacts stored on this device.',
        ),
      ],
    );
  }

  Widget _header(PatientProfile profile) {
    return MyHealthSectionHeader(
      title: 'Emergency details',
      subtitle: 'Emergency essentials for ${profile.fullName}',
    );
  }

  Widget _qrDetailRow(
    ThemeData theme,
    GSBrandExtension brand,
    MyHealthQrDetail detail,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          detail.label,
          style: theme.textTheme.bodySmall?.copyWith(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: brand.muted,
          ),
        ),
        const SizedBox(height: 2),
        SelectableText(
          detail.value,
          style: theme.textTheme.bodyLarge?.copyWith(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: brand.text,
          ),
        ),
      ],
    );
  }

  Widget _emergencyCard(
    ThemeData theme,
    GSBrandExtension brand, {
    required MpiEmergencySummary summary,
  }) {
    return MyHealthCard(
      emphasise: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Responder information',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: brand.text,
            ),
          ),
          const SizedBox(height: GSSpacing.md),
          _qrDetailRow(
            theme,
            brand,
            MyHealthQrDetail(
              label: 'Blood group',
              value: summary.bloodGroupDisplay,
            ),
          ),
          if (summary.allergies != null) ...[
            const Divider(height: GSSpacing.lg),
            _qrDetailRow(
              theme,
              brand,
              MyHealthQrDetail(label: 'Allergies', value: summary.allergies!),
            ),
          ],
          if (summary.emergencyContact != null) ...[
            const Divider(height: GSSpacing.lg),
            _qrDetailRow(
              theme,
              brand,
              MyHealthQrDetail(
                label: 'Emergency contact',
                value: summary.emergencyContact!,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _contactsSection(
    ThemeData theme,
    GSBrandExtension brand,
    List<EmergencyContact> contacts,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const MyHealthSectionHeader(
          title: 'Emergency contacts',
          subtitle: 'People who can be contacted when you need support',
        ),
        if (contacts.isEmpty)
          const MyHealthEmptyState(
            icon: Icons.contact_phone_outlined,
            title: 'No contacts yet',
            message: 'Add a trusted person below.',
          )
        else
          for (final contact in contacts)
            Padding(
              padding: const EdgeInsets.only(bottom: GSSpacing.sm),
              child: MyHealthListRow(
                icon: contact.isPrimary
                    ? Icons.star_rounded
                    : Icons.contact_phone_outlined,
                title: contact.name,
                subtitle: '${contact.relationship} • ${contact.phoneNumber}',
                trailing: contact.isPrimary
                    ? MyHealthPill(
                        label: 'Primary',
                        icon: Icons.star_rounded,
                        background: brand.highlight.withValues(alpha: 0.16),
                        foreground: brand.highlight,
                      )
                    : null,
              ),
            ),
      ],
    );
  }

  Future<void> _addContact(BuildContext context) async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            _AddEmergencyContactSurveyScreen(service: widget.service),
      ),
    );
    if (result == true && mounted) {
      await _regenerate();
    }
  }
}

class _AddEmergencyContactSurveyScreen extends StatefulWidget {
  final MyHealthService service;

  const _AddEmergencyContactSurveyScreen({required this.service});

  @override
  State<_AddEmergencyContactSurveyScreen> createState() =>
      _AddEmergencyContactSurveyScreenState();
}

class _AddEmergencyContactSurveyScreenState
    extends State<_AddEmergencyContactSurveyScreen> {
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  String _selectedRelationship = 'Spouse / Partner';
  int _currentStep = 0;
  String? _error;

  static const int _totalSteps = 3;

  static const List<(String, IconData)> _relationships = [
    ('Spouse / Partner', Icons.favorite_outline_rounded),
    ('Parent', Icons.elderly_rounded),
    ('Child', Icons.child_care_rounded),
    ('Sibling', Icons.people_outline_rounded),
    ('Friend / Neighbour', Icons.handshake_outlined),
    ('Family Doctor', Icons.medical_services_outlined),
  ];

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  void _nextStep() {
    if (_currentStep == 0 && _nameCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Please enter their full name to continue.');
      return;
    }
    setState(() => _error = null);
    if (_currentStep < _totalSteps - 1) {
      setState(() => _currentStep++);
    } else {
      _submit();
    }
  }

  void _prevStep() {
    setState(() => _error = null);
    if (_currentStep > 0) {
      setState(() => _currentStep--);
    }
  }

  void _autoAdvance() {
    Future.delayed(const Duration(milliseconds: 280), () {
      if (!mounted) return;
      _nextStep();
    });
  }

  void _submit() {
    if (_nameCtrl.text.trim().isEmpty) {
      setState(() {
        _currentStep = 0;
        _error = 'Please enter their full name.';
      });
      return;
    }
    final digits = _phoneCtrl.text.replaceAll(RegExp(r'\D'), '');
    if (digits.length != 10) {
      setState(() => _error = 'Please enter a valid 10-digit phone number.');
      return;
    }
    final saved = widget.service.addEmergencyContact(
      name: _nameCtrl.text.trim(),
      relationship: _selectedRelationship,
      phoneNumber: digits,
      isPrimary: widget.service.getEmergencyContacts().isEmpty,
    );
    if (saved.isSuccess) {
      Navigator.of(context).pop(true);
    } else {
      setState(() => _error = saved.errorOrNull ?? 'Could not save contact.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final brand = context.gsBrand;
    final progress = (_currentStep + 1) / _totalSteps;
    final isLastStep = _currentStep == _totalSteps - 1;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Emergency Contact'),
        leading: IconButton(
          icon: const Icon(Icons.close_rounded, size: 28),
          tooltip: 'Cancel',
          onPressed: () => Navigator.of(context).pop(false),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(
                GSSpacing.phonePagePadding,
                GSSpacing.sm,
                GSSpacing.phonePagePadding,
                GSSpacing.sm,
              ),
              decoration: BoxDecoration(
                color: brand.cardSolid,
                border: Border(bottom: BorderSide(color: brand.border)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Question ${_currentStep + 1} of $_totalSteps',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: brand.primary,
                        ),
                      ),
                      Text(
                        '${(progress * 100).round()}% Done',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: brand.muted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 8,
                      backgroundColor: brand.border,
                      valueColor: AlwaysStoppedAnimation<Color>(brand.primary),
                    ),
                  ),
                ],
              ),
            ),

            if (_error != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  GSSpacing.phonePagePadding,
                  GSSpacing.sm,
                  GSSpacing.phonePagePadding,
                  0,
                ),
                child: MyHealthInfoBanner(
                  icon: Icons.error_outline,
                  message: _error!,
                  attention: true,
                ),
              ),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(GSSpacing.phonePagePadding),
                child: _buildCurrentStep(brand),
              ),
            ),

            Container(
              padding: const EdgeInsets.fromLTRB(
                GSSpacing.phonePagePadding,
                GSSpacing.sm,
                GSSpacing.phonePagePadding,
                GSSpacing.sm,
              ),
              decoration: BoxDecoration(
                color: brand.cardSolid,
                border: Border(top: BorderSide(color: brand.border)),
              ),
              child: Row(
                children: [
                  if (_currentStep > 0) ...[
                    Expanded(
                      flex: 2,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 56),
                          side: BorderSide(color: brand.border, width: 1.5),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        onPressed: _prevStep,
                        icon: const Icon(Icons.arrow_back_rounded, size: 22),
                        label: const Text(
                          'Previous',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    flex: 3,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 56),
                        backgroundColor: brand.primary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: _nextStep,
                      icon: Icon(
                        isLastStep
                            ? Icons.check_circle_rounded
                            : Icons.arrow_forward_rounded,
                        size: 22,
                      ),
                      label: Text(
                        isLastStep ? 'Save Contact' : 'Next',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCurrentStep(GSBrandExtension brand) {
    switch (_currentStep) {
      case 0:
        return _buildStepCard(
          brand: brand,
          icon: Icons.person_outline_rounded,
          title: 'Who should we contact in an emergency?',
          subtitle: 'Enter the full name of your trusted emergency contact.',
          child: TextField(
            controller: _nameCtrl,
            textInputAction: TextInputAction.next,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            onSubmitted: (_) => _nextStep(),
            decoration: const InputDecoration(
              labelText: 'Full Name *',
              hintText: 'e.g. Kofi Boateng',
              prefixIcon: Icon(Icons.badge_outlined),
              border: OutlineInputBorder(),
            ),
          ),
        );
      case 1:
        return _buildStepCard(
          brand: brand,
          icon: Icons.diversity_1_rounded,
          title: 'How are they related to you?',
          subtitle: 'Tap one option below — it highlights and advances automatically.',
          child: LayoutBuilder(
            builder: (context, constraints) {
              final tileWidth = (constraints.maxWidth - 10) / 2;
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: _relationships.map((item) {
                  final (label, iconData) = item;
                  final selected = _selectedRelationship == label;
                  return SizedBox(
                    width: tileWidth,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () {
                        setState(() => _selectedRelationship = label);
                        _autoAdvance();
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: selected
                              ? brand.primary.withValues(alpha: 0.16)
                              : brand.cardSolid,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: selected ? brand.primary : brand.border,
                            width: selected ? 2.5 : 1.4,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? brand.primary
                                        : brand.primary.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Icon(
                                    iconData,
                                    size: 22,
                                    color:
                                        selected ? Colors.white : brand.primary,
                                  ),
                                ),
                                Icon(
                                  selected
                                      ? Icons.check_circle_rounded
                                      : Icons.circle_outlined,
                                  size: 24,
                                  color: selected ? brand.primary : brand.muted,
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              label,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: selected ? brand.primary : brand.text,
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
        );
      case 2:
      default:
        return _buildStepCard(
          brand: brand,
          icon: Icons.phone_in_talk_rounded,
          title: 'What is their 10-digit phone number?',
          subtitle:
              'Health workers can call this number directly in an emergency.',
          child: TextField(
            controller: _phoneCtrl,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.done,
            maxLength: 10,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(10),
            ],
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.5,
            ),
            onSubmitted: (_) => _submit(),
            decoration: const InputDecoration(
              labelText: 'Phone Number (10 digits) *',
              hintText: '0241234567',
              counterText: '',
              prefixIcon: Icon(Icons.phone_android_rounded),
              border: OutlineInputBorder(),
            ),
          ),
        );
    }
  }

  Widget _buildStepCard({
    required GSBrandExtension brand,
    required IconData icon,
    required String title,
    required String subtitle,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: brand.cardSolid,
        borderRadius: BorderRadius.circular(brand.cardRadius),
        border: Border.all(color: brand.border, width: 1.4),
        boxShadow: brand.shadow,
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
                  color: brand.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, size: 26, color: brand.primary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Emergency Support',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: brand.accent,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            title,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: brand.text,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: 14,
              color: brand.muted,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

