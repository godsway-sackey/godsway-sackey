import 'package:flutter/material.dart';
import '../../features/patients/domain/patient.dart';
import '../../theme/gs_brand.dart';
import '../../theme/gs_spacing.dart';

class ClientSummaryBadge {
  final String label;
  final Color? color;
  final IconData? icon;

  const ClientSummaryBadge({
    required this.label,
    this.color,
    this.icon,
  });
}

class ClientSummaryAction {
  final String label;
  final IconData icon;
  final VoidCallback onPressed;
  final bool isPrimary;

  const ClientSummaryAction({
    required this.label,
    required this.icon,
    required this.onPressed,
    this.isPrimary = false,
  });
}

/// Reusable Shared Client Summary layout across clinical modules:
/// - Patient identification header
/// - Relevant demographic details
/// - Module-specific service or episode summary
/// - Relevant status, follow-up and referral information
/// - Previous encounters and important history
/// - Clearly labelled Add Record action(s)
class SharedClientSummary extends StatelessWidget {
  final Patient patient;
  final String moduleTitle;
  final VoidCallback onBackToModuleHome;
  final String primaryAddRecordLabel;
  final IconData primaryAddRecordIcon;
  final VoidCallback? onAddRecord;
  final List<ClientSummaryAction> secondaryActions;
  final List<ClientSummaryBadge> statusBadges;
  final Widget episodeSummarySection;
  final Widget? followUpAndReferralSection;
  final Widget historySection;

  const SharedClientSummary({
    super.key,
    required this.patient,
    required this.moduleTitle,
    required this.onBackToModuleHome,
    required this.primaryAddRecordLabel,
    this.primaryAddRecordIcon = Icons.add_circle_outline,
    this.onAddRecord,
    this.secondaryActions = const [],
    this.statusBadges = const [],
    required this.episodeSummarySection,
    this.followUpAndReferralSection,
    required this.historySection,
  });

  @override
  Widget build(BuildContext context) {
    final brand = Theme.of(context).extension<GSBrandExtension>() ??
        GSBrandExtension.godsway;
    final theme = Theme.of(context);
    final ghanaCard = (patient.ghanaCard ?? '').trim();
    final nhis = (patient.nhisNumber ?? '').trim();
    final phone = (patient.phone ?? '').trim();
    final occupation = patient.occupation.trim();
    final locality = (patient.community ?? '').trim();
    final initial = patient.fullName.trim().isNotEmpty
        ? patient.fullName.trim()[0].toUpperCase()
        : 'P';

    return ListView(
      padding: const EdgeInsets.all(GSSpacing.phonePagePadding),
      children: [
        // Top Breadcrumb & Back to Module Home
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: onBackToModuleHome,
            icon: const Icon(Icons.arrow_back, size: 18),
            label: Text('Back to $moduleTitle Home'),
          ),
        ),
        const SizedBox(height: GSSpacing.xs),

        // 1. Patient Identification Header & Demographics + Primary Add Record Action
        Container(
          padding: const EdgeInsets.all(GSSpacing.lg),
          decoration: BoxDecoration(
            color: brand.cardSolid,
            borderRadius: BorderRadius.circular(brand.cardRadius),
            border: Border.all(color: brand.border),
            boxShadow: brand.shadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: brand.primary.withValues(alpha: 0.12),
                    child: Text(
                      initial,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: brand.primary,
                        fontSize: 20,
                      ),
                    ),
                  ),
                  const SizedBox(width: GSSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          patient.fullName,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: brand.primary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            _InfoTag(
                              icon: Icons.folder_shared_outlined,
                              label: 'Folder: ${patient.folderNumber}',
                              highlight: true,
                            ),
                            _InfoTag(
                              icon: Icons.person_outline,
                              label:
                                  '${patient.sex} • ${patient.formattedAge} (DOB ${patient.dateOfBirth})',
                            ),
                            if (phone.isNotEmpty)
                              _InfoTag(
                                icon: Icons.phone_outlined,
                                label: phone,
                              ),
                            if (ghanaCard.isNotEmpty)
                              _InfoTag(
                                icon: Icons.badge_outlined,
                                label: 'Ghana Card: $ghanaCard',
                              ),
                            if (nhis.isNotEmpty)
                              _InfoTag(
                                icon: Icons.health_and_safety_outlined,
                                label:
                                    'NHIS (HIN): $nhis (${patient.sponsorType})',
                              ),
                            if (occupation.isNotEmpty)
                              _InfoTag(
                                icon: Icons.work_outline,
                                label: occupation,
                              ),
                            if (locality.isNotEmpty)
                              _InfoTag(
                                icon: Icons.location_on_outlined,
                                label: locality,
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (statusBadges.isNotEmpty) ...[
                const SizedBox(height: GSSpacing.md),
                Wrap(
                  spacing: GSSpacing.sm,
                  runSpacing: GSSpacing.xs,
                  children: statusBadges.map((b) {
                    final badgeColor = b.color ?? brand.accent;
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: badgeColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(brand.buttonRadius),
                        border: Border.all(
                          color: badgeColor.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (b.icon != null) ...[
                            Icon(b.icon, size: 14, color: badgeColor),
                            const SizedBox(width: 5),
                          ],
                          Text(
                            b.label,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: badgeColor,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ],
              const SizedBox(height: GSSpacing.md),
              const Divider(height: 1),
              const SizedBox(height: GSSpacing.md),
              Wrap(
                spacing: GSSpacing.sm,
                runSpacing: GSSpacing.sm,
                children: [
                  if (onAddRecord != null)
                    FilledButton.icon(
                      onPressed: onAddRecord,
                      icon: Icon(primaryAddRecordIcon),
                      label: Text(primaryAddRecordLabel),
                    ),
                  ...secondaryActions.map(
                    (action) => action.isPrimary
                        ? FilledButton.tonalIcon(
                            onPressed: action.onPressed,
                            icon: Icon(action.icon, size: 18),
                            label: Text(action.label),
                          )
                        : OutlinedButton.icon(
                            onPressed: action.onPressed,
                            icon: Icon(action.icon, size: 18),
                            label: Text(action.label),
                          ),
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: GSSpacing.lg),

        // 2. Module-Specific Service or Episode Summary
        episodeSummarySection,

        // 3. Follow-Up, Status & Referral Information (if applicable)
        if (followUpAndReferralSection != null) ...[
          const SizedBox(height: GSSpacing.lg),
          followUpAndReferralSection!,
        ],

        const SizedBox(height: GSSpacing.lg),

        // 4. Previous Encounters & Important History
        historySection,
      ],
    );
  }
}

class _InfoTag extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool highlight;

  const _InfoTag({
    required this.icon,
    required this.label,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    final brand = Theme.of(context).extension<GSBrandExtension>() ??
        GSBrandExtension.godsway;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color:
            highlight ? brand.primary.withValues(alpha: 0.1) : brand.cardSolid,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color:
              highlight ? brand.primary.withValues(alpha: 0.3) : brand.border,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 14,
            color: highlight ? brand.primary : brand.muted,
          ),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: highlight ? FontWeight.w700 : FontWeight.w500,
                color: highlight ? brand.primary : brand.text,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
