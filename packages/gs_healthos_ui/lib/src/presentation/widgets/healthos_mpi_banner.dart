import 'package:flutter/material.dart';

/// Read-only Master Patient Index (MPI) banner component.
///
/// Adheres to HealthOS Global Rule 1: The Master Patient Index (MPI) is the
/// authoritative source of patient demographic information. All service forms
/// (ANC, OPD, CWC, EPI, FP, PNC, etc.) must display these demographic details as
/// read-only labels rather than requesting repeated entry.
class HealthOsMpiBanner extends StatelessWidget {
  final String fullName;
  final String mpiId;
  final String age;
  final String? sex;
  final String? address;
  final String? phone;
  final String? sponsorType;
  final String? nhisNumber;
  final String? encounterId;
  final String? visitBadge;
  final VoidCallback? onMpiCorrectionRequested;

  const HealthOsMpiBanner({
    super.key,
    required this.fullName,
    required this.mpiId,
    required this.age,
    this.sex,
    this.address,
    this.phone,
    this.sponsorType,
    this.nhisNumber,
    this.encounterId,
    this.visitBadge,
    this.onMpiCorrectionRequested,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      color: colorScheme.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  Icons.badge_outlined,
                  size: 20,
                  color: colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'MASTER PATIENT INDEX (MPI)',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                      color: colorScheme.primary,
                    ),
                  ),
                ),
                if (visitBadge != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      visitBadge!,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: colorScheme.onPrimaryContainer,
                      ),
                    ),
                  ),
                if (onMpiCorrectionRequested != null)
                  IconButton(
                    icon: const Icon(Icons.edit_note, size: 20),
                    tooltip: 'Request MPI Correction',
                    visualDensity: VisualDensity.compact,
                    onPressed: onMpiCorrectionRequested,
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 16,
              runSpacing: 10,
              children: [
                _DemographicField(
                  label: 'Patient',
                  value: fullName,
                  isPrimary: true,
                ),
                _DemographicField(
                  label: 'MPI / Folder ID',
                  value: mpiId.isNotEmpty ? mpiId : '—',
                ),
                _DemographicField(
                  label: 'Age / Sex',
                  value: sex != null ? '$age • $sex' : age,
                ),
                _DemographicField(
                  label: 'Address / Community',
                  value: (address != null && address!.trim().isNotEmpty)
                      ? address!.trim()
                      : '—',
                ),
                _DemographicField(
                  label: 'Phone',
                  value: (phone != null && phone!.trim().isNotEmpty)
                      ? phone!.trim()
                      : '—',
                ),
                if (nhisNumber != null && nhisNumber!.trim().isNotEmpty)
                  _DemographicField(
                    label: 'NHIS Number',
                    value: nhisNumber!.trim(),
                  )
                else if (sponsorType != null && sponsorType != 'NONE')
                  _DemographicField(
                    label: 'Sponsor',
                    value: sponsorType!,
                  ),
                if (encounterId != null && encounterId!.trim().isNotEmpty)
                  _DemographicField(
                    label: 'Encounter ID',
                    value: encounterId!.trim(),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DemographicField extends StatelessWidget {
  final String label;
  final String value;
  final bool isPrimary;

  const _DemographicField({
    required this.label,
    required this.value,
    this.isPrimary = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 120, maxWidth: 220),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label.toUpperCase(),
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.4,
              color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.8),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: isPrimary ? FontWeight.w700 : FontWeight.w600,
              color: isPrimary
                  ? theme.colorScheme.primary
                  : theme.colorScheme.onSurface,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
