import 'package:flutter/material.dart';

/// Unified Encounter Outcome, Referral and Completion Action Card.
///
/// Encapsulates clinical disposition, referral destination/urgency, and the
/// primary, draft, and cancel actions together in a single well-spaced, vertically arranged card.
class HealthOsEncounterOutcomeCard extends StatelessWidget {
  final String? outcome;
  final ValueChanged<String> onOutcomeChanged;
  final String facilityName;

  // Referral fields
  final String? referralDestination;
  final ValueChanged<String?> onReferralDestinationChanged;
  final List<String> referralDestinations;

  final String? referralReason;
  final ValueChanged<String?> onReferralReasonChanged;
  final List<String> referralReasons;

  final String? referralPriority;
  final ValueChanged<String?> onReferralPriorityChanged;

  // Completion action callbacks
  final VoidCallback onComplete;
  final VoidCallback onSaveDraft;
  final VoidCallback onCancel;
  final bool isSaving;

  const HealthOsEncounterOutcomeCard({
    super.key,
    required this.outcome,
    required this.onOutcomeChanged,
    this.facilityName = 'Facility',
    required this.referralDestination,
    required this.onReferralDestinationChanged,
    this.referralDestinations = const [
      'District Hospital',
      'Municipal Hospital',
      'Health Centre (Supervising)',
      'Specialist Regional Hospital',
      'Private Accredited Facility',
    ],
    required this.referralReason,
    required this.onReferralReasonChanged,
    this.referralReasons = const [
      'Severe respiratory distress / Hypoxia requiring inpatient oxygen',
      'Severe malaria / Inability to retain oral medications / Altered sensorium',
      'Suspected acute surgical abdomen / Intestinal obstruction',
      'Complicated obstetric condition / Antepartum haemorrhage',
      'Severe dehydration unresponsive to oral rehydration',
      'Non-healing wound / Deep tissue infection requiring debridement',
      'Diagnostic workup unavailable at current level',
    ],
    required this.referralPriority,
    required this.onReferralPriorityChanged,
    required this.onComplete,
    required this.onSaveDraft,
    required this.onCancel,
    this.isSaving = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isReferred = outcome == 'REFERRED';

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      color: theme.colorScheme.surface,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.assignment_turned_in_outlined, size: 20, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'CLINICAL OUTCOME & COMPLETION',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Text(
              'Encounter Outcome *',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            _OutcomeOptionTile(
              label: 'Discharged / Completed at $facilityName',
              icon: Icons.check_circle_outline,
              isSelected: outcome == 'COMPLETED',
              onTap: () => onOutcomeChanged('COMPLETED'),
            ),
            const SizedBox(height: 8),
            _OutcomeOptionTile(
              label: 'Referred to Higher Level Facility',
              icon: Icons.airport_shuttle_outlined,
              isSelected: isReferred,
              onTap: () => onOutcomeChanged('REFERRED'),
            ),
            if (isReferred) ...[
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: referralDestination,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Referral Destination *',
                  prefixIcon: Icon(Icons.local_hospital_outlined, size: 20),
                ),
                items: referralDestinations.map((d) {
                  return DropdownMenuItem<String>(
                    value: d,
                    child: Text(d, overflow: TextOverflow.ellipsis),
                  );
                }).toList(),
                onChanged: onReferralDestinationChanged,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: referralReason,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Reason for Referral *',
                  prefixIcon: Icon(Icons.help_outline, size: 20),
                ),
                items: referralReasons.map((r) {
                  return DropdownMenuItem<String>(
                    value: r,
                    child: Text(r, overflow: TextOverflow.ellipsis),
                  );
                }).toList(),
                onChanged: onReferralReasonChanged,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: referralPriority ?? 'Routine',
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Referral Priority *',
                  prefixIcon: Icon(Icons.priority_high, size: 20),
                ),
                items: const [
                  DropdownMenuItem(value: 'Routine', child: Text('Routine Transfer')),
                  DropdownMenuItem(value: 'Urgent', child: Text('Urgent (Within 2-4 hours)')),
                  DropdownMenuItem(value: 'Emergency', child: Text('Emergency Immediate Transfer')),
                ],
                onChanged: onReferralPriorityChanged,
              ),
            ],
            const SizedBox(height: 20),
            const Divider(height: 1),
            const SizedBox(height: 16),
            // Action Buttons
            SizedBox(
              height: 48,
              child: ElevatedButton.icon(
                onPressed: isSaving ? null : onComplete,
                icon: isSaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                      )
                    : const Icon(Icons.check_circle_outline, size: 20),
                label: Text(
                  isSaving ? 'Saving Encounter...' : 'Complete & Save Encounter',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 48,
              child: OutlinedButton.icon(
                onPressed: isSaving ? null : onSaveDraft,
                icon: const Icon(Icons.drafts_outlined, size: 20),
                label: const Text('Save as Draft', style: TextStyle(fontSize: 14)),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 48,
              child: TextButton.icon(
                onPressed: onCancel,
                icon: const Icon(Icons.close, size: 18),
                label: const Text('Cancel Encounter', style: TextStyle(fontSize: 14)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OutcomeOptionTile extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _OutcomeOptionTile({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? theme.colorScheme.primaryContainer.withValues(alpha: 0.3) : null,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? theme.colorScheme.primary : theme.colorScheme.outlineVariant,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
              size: 20,
              color: isSelected ? theme.colorScheme.primary : theme.hintColor,
            ),
            const SizedBox(width: 10),
            Icon(icon, size: 20, color: isSelected ? theme.colorScheme.primary : null),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
