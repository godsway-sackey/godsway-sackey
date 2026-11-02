import 'package:flutter/material.dart';

import '../../models/onboarding_state.dart';
import '../../services/onboarding_service.dart';
import '../widgets/onboarding_ui_widgets.dart';

class Step6SummaryCompleteStep extends StatefulWidget {
  final OnboardingState state;
  final VoidCallback onBack;
  final VoidCallback onCompleted;

  const Step6SummaryCompleteStep({
    super.key,
    required this.state,
    required this.onBack,
    required this.onCompleted,
  });

  @override
  State<Step6SummaryCompleteStep> createState() =>
      _Step6SummaryCompleteStepState();
}

class _Step6SummaryCompleteStepState extends State<Step6SummaryCompleteStep> {
  bool _isSaving = false;

  Future<void> _completeSetup() async {
    setState(() => _isSaving = true);
    try {
      await OnboardingService.instance.completeOnboarding(widget.state);
      widget.onCompleted();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving setup: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final f = s.facility;
    final admin = s.initialAdmin;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const OnboardingHeader(
            step: 6,
            title: 'Setup Verification & Completion',
            subtitle:
                'Review the verified facility configuration before initializing clinical operations.',
          ),
          OnboardingCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.apartment_outlined, color: Colors.blue),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        f.name,
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 18),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                _summaryRow('Facility Code', f.identifier),
                _summaryRow('Classification', f.tier.name),
                _summaryRow('Region & District',
                    '${f.region} • ${f.district} (${f.subdistrict})'),
                if (f.catchmentCommunities.isNotEmpty)
                  _summaryRow(
                      'Catchment Zone', f.catchmentCommunities.join(', ')),
              ],
            ),
          ),
          OnboardingCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.admin_panel_settings_outlined,
                        color: Colors.indigo),
                    SizedBox(width: 8),
                    Text(
                      'Administrator Provisioned',
                      style:
                          TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                _summaryRow('Admin Name', admin?.name ?? 'Not set'),
                _summaryRow('Username', '@${admin?.username ?? ""}'),
                _summaryRow('Role', admin?.professionalRole ?? 'Administrator'),
                _summaryRow('Enrolled PIN', '•••••• (Configured)'),
              ],
            ),
          ),
          OnboardingCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.people_outline, color: Colors.teal),
                    const SizedBox(width: 8),
                    Text(
                      'Staff Roster (${s.staffMembers.length} Workers)',
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ...s.staffMembers.map((w) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Text('• ${w.name} (${w.professionalRole})'),
                    )),
              ],
            ),
          ),
          OnboardingCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.health_and_safety_outlined, color: Colors.green),
                    SizedBox(width: 8),
                    Text(
                      'Clinical Capabilities & Licensing',
                      style:
                          TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                _summaryRow('Enabled Services',
                    '${s.enabledServices.length} active modules'),
                _summaryRow(
                    'NHIS HI Code',
                    s.nhisConfig.hiCode.isNotEmpty
                        ? s.nhisConfig.hiCode
                        : 'None'),
                _summaryRow(
                    'NHIS Classification', s.nhisConfig.claimsClassification),
                _summaryRow('Ownership', s.nhisConfig.ownership),
                _summaryRow('Accreditation', s.nhisConfig.accreditationStatus),
                _summaryRow('Software Entitlement',
                    '${s.softwareLicence.status.toUpperCase()} (${s.softwareLicence.edition} - Expires ${s.softwareLicence.effectiveExpiresAt})'),
              ],
            ),
          ),
          OnboardingNavButtons(
            onBack: widget.onBack,
            onNext: _completeSetup,
            nextLabel: 'Complete Setup & Open Facility',
            isSubmitting: _isSaving,
          ),
        ],
      ),
    );
  }

  Widget _summaryRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(
              label,
              style: const TextStyle(color: Colors.grey, fontSize: 13),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}
