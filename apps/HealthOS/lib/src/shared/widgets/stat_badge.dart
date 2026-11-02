import 'package:flutter/material.dart';
import '../../theme/gs_brand.dart';

class StatBadge extends StatelessWidget {
  final String label;
  final Color? color;
  final Color? textColor;
  final IconData? icon;

  const StatBadge({
    super.key,
    required this.label,
    this.color,
    this.textColor,
    this.icon,
  });

  factory StatBadge.insured(BuildContext context) {
    final brand = Theme.of(context).extension<GSBrandExtension>() ??
        GSBrandExtension.godsway;
    return StatBadge(
      label: 'NHIS Insured',
      color: brand.cardSolid,
      textColor: brand.primary,
      icon: Icons.verified_user_outlined,
    );
  }

  factory StatBadge.nonInsured(BuildContext context) {
    final brand = Theme.of(context).extension<GSBrandExtension>() ??
        GSBrandExtension.godsway;
    return StatBadge(
      label: 'Non-Insured / Cash',
      color: brand.cardSolid,
      textColor: brand.muted,
      icon: Icons.payments_outlined,
    );
  }

  factory StatBadge.presumptiveTb(BuildContext context) {
    final brand = Theme.of(context).extension<GSBrandExtension>() ??
        GSBrandExtension.godsway;
    return StatBadge(
      label: 'Presumptive TB',
      color: brand.cardSolid,
      textColor: brand.textPrimary,
      icon: Icons.warning_amber_rounded,
    );
  }

  factory StatBadge.status(BuildContext context, String status) {
    final brand = Theme.of(context).extension<GSBrandExtension>() ??
        GSBrandExtension.godsway;
    final isDone = status == 'COMPLETED' ||
        status == 'VALIDATED' ||
        status == 'ACTIVE' ||
        status == 'ROUTINE';
    return StatBadge(
      label: status,
      color: brand.cardSolid,
      textColor: isDone ? brand.primary : brand.muted,
    );
  }

  @override
  Widget build(BuildContext context) {
    final brand = Theme.of(context).extension<GSBrandExtension>() ??
        GSBrandExtension.godsway;
    final bg = color ?? brand.cardSolid;
    final fg = textColor ?? brand.primary;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: brand.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: fg),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: fg,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

