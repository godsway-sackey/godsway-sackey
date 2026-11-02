import 'package:flutter/material.dart';
import '../../theme/gs_brand.dart';
import '../../theme/gs_spacing.dart';

enum GuardBannerSeverity {
  info,
  warning,
  critical,
  success,
}

class GuardBanner extends StatelessWidget {
  final String title;
  final String message;
  final GuardBannerSeverity severity;
  final IconData? icon;
  final VoidCallback? onAction;
  final String? actionLabel;

  const GuardBanner({
    super.key,
    required this.title,
    required this.message,
    this.severity = GuardBannerSeverity.warning,
    this.icon,
    this.onAction,
    this.actionLabel,
  });

  @override
  Widget build(BuildContext context) {
    final brand = Theme.of(context).extension<GSBrandExtension>() ??
        GSBrandExtension.godsway;
    final theme = Theme.of(context);

    Color bg;
    Color border;
    Color textCol;
    IconData defaultIcon;

    switch (severity) {
      case GuardBannerSeverity.critical:
        bg = const Color(0xFFFEE2E2);
        border = const Color(0xFFDC2626);
        textCol = const Color(0xFF991B1B);
        defaultIcon = Icons.report_problem;
        break;
      case GuardBannerSeverity.warning:
        bg = const Color(0xFFFEF3C7);
        border = const Color(0xFFD97706);
        textCol = const Color(0xFF92400E);
        defaultIcon = Icons.warning_amber_rounded;
        break;
      case GuardBannerSeverity.info:
        bg = brand.accentGlow;
        border = brand.accent;
        textCol = brand.primary;
        defaultIcon = Icons.info_outline;
        break;
      case GuardBannerSeverity.success:
        bg = const Color(0xFFDCFCE7);
        border = const Color(0xFF16A34A);
        textCol = const Color(0xFF166534);
        defaultIcon = Icons.check_circle_outline;
        break;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(GSSpacing.md),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(brand.cardRadius),
        border: Border.all(color: border, width: 1.5),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon ?? defaultIcon, color: border, size: 24),
          const SizedBox(width: GSSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: textCol,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  message,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: textCol,
                    fontSize: 13,
                    height: 1.3,
                  ),
                ),
                if (onAction != null && actionLabel != null) ...[
                  const SizedBox(height: GSSpacing.sm),
                  ElevatedButton(
                    onPressed: onAction,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: border,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 36),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                    child: Text(actionLabel!),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

