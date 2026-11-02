import 'package:flutter/material.dart';

import '../../theme/gs_brand.dart';
import '../../theme/gs_spacing.dart';

/// Section heading used across the myHealth screens.
///
/// Mirrors the prototype's "title + optional action" rows while keeping the
/// existing Godsway/Sackey brand tokens.
class HealthOSSectionHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;

  const HealthOSSectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brand = context.healthOSBrand;

    return Padding(
      padding: const EdgeInsets.only(bottom: HealthOSSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    fontSize: 20,
                    color: brand.text,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: brand.muted,
                      fontSize: 14,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// Brand-token card shell: solid surface, brand border, brand radius.
class HealthOSCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? accent;
  final Color? color;
  final bool emphasise;

  const HealthOSCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(HealthOSSpacing.base),
    this.onTap,
    this.accent,
    this.color,
    this.emphasise = false,
  });

  @override
  Widget build(BuildContext context) {
    final brand = context.healthOSBrand;
    final radius = BorderRadius.circular(brand.cardRadius);
    final accent = this.accent ?? brand.accent;
    final shape = RoundedRectangleBorder(
      borderRadius: radius,
      side: BorderSide(
        color: emphasise ? accent : brand.border,
        width: emphasise ? 1.6 : 1.2,
      ),
    );

    final content = Padding(padding: padding, child: child);

    return Card(
      elevation: 0,
      color: color ?? brand.cardSolid,
      shape: shape,
      child: onTap == null
          ? content
          : InkWell(
              borderRadius: radius,
              onTap: onTap,
              child: content,
            ),
    );
  }
}

/// Rounded icon tile used by list rows and the ecosystem grid.
class HealthOSIconTile extends StatelessWidget {
  final IconData icon;
  final bool filled;
  final double size;
  final Color? background;
  final Color? foreground;

  const HealthOSIconTile({
    super.key,
    required this.icon,
    this.filled = false,
    this.size = 48,
    this.background,
    this.foreground,
  });

  @override
  Widget build(BuildContext context) {
    final brand = context.healthOSBrand;
    final background = this.background ??
        (filled ? brand.primary : brand.accentGlow);
    final foreground = this.foreground ??
        (filled ? brand.cardSolid : brand.accent);

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(brand.cardRadius),
      ),
      child: Icon(icon, size: size * 0.52, color: foreground),
    );
  }
}

/// Small status pill.
class HealthOSPill extends StatelessWidget {
  final String label;
  final Color? background;
  final Color? foreground;
  final IconData? icon;

  const HealthOSPill({
    super.key,
    required this.label,
    this.background,
    this.foreground,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final brand = context.healthOSBrand;
    final background = this.background ?? brand.accentGlow;
    final foreground = this.foreground ?? brand.accent;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(brand.buttonRadius),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: foreground),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: foreground,
            ),
          ),
        ],
      ),
    );
  }
}

/// Dark stat card modelled on the prototype's "Balances"-style tiles, rendered
/// in the brand's primary colour instead of the prototype's grey/black.
class HealthOSStatCard extends StatelessWidget {
  final String label;
  final String value;
  final String caption;
  final String? actionLabel;
  final VoidCallback? onAction;
  final IconData? glyph;

  const HealthOSStatCard({
    super.key,
    required this.label,
    required this.value,
    required this.caption,
    this.actionLabel,
    this.onAction,
    this.glyph,
  });

  @override
  Widget build(BuildContext context) {
    final brand = context.healthOSBrand;
    final highlight = brand.highlight;

    return Container(
      padding: const EdgeInsets.all(HealthOSSpacing.base),
      decoration: BoxDecoration(
        color: brand.primary,
        borderRadius: BorderRadius.circular(brand.cardRadius),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -28,
            bottom: -28,
            child: Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.14),
                  width: 8,
                ),
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Colors.white.withValues(alpha: 0.72),
                      ),
                    ),
                  ),
                  if (glyph != null) Icon(glyph, size: 18, color: highlight),
                ],
              ),
              const SizedBox(height: HealthOSSpacing.sm),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  height: 1.1,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Text(
                caption,
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.white.withValues(alpha: 0.72),
                ),
              ),
              if (actionLabel != null) ...[
                const SizedBox(height: HealthOSSpacing.md),
                SizedBox(
                  height: 34,
                  child: FilledButton(
                    onPressed: onAction,
                    style: FilledButton.styleFrom(
                      backgroundColor: highlight,
                      foregroundColor: brand.primary,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      minimumSize: const Size(0, 34),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(brand.buttonRadius),
                      ),
                      textStyle: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    child: Text(actionLabel!),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}



/// Card-styled navigation row: icon tile, title, subtitle, chevron.
class HealthOSListRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final Widget? trailing;
  final bool filledIcon;
  final Color? accent;

  const HealthOSListRow({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.onTap,
    this.trailing,
    this.filledIcon = true,
    this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brand = context.healthOSBrand;
    final hasAccent = accent != null;

    return HealthOSCard(
      padding: const EdgeInsets.symmetric(
        horizontal: HealthOSSpacing.base,
        vertical: HealthOSSpacing.md,
      ),
      onTap: onTap,
      child: Row(
        children: [
          HealthOSIconTile(
            icon: icon,
            filled: filledIcon,
            background: hasAccent
                ? accent!.withValues(alpha: filledIcon ? 1 : 0.14)
                : null,
            foreground: hasAccent ? brand.cardSolid : null,
          ),
          const SizedBox(width: HealthOSSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: brand.text,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontSize: 13,
                      color: brand.muted,
                      height: 1.35,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: HealthOSSpacing.sm),
          trailing ??
              Icon(Icons.chevron_right_rounded, size: 24, color: brand.muted),
        ],
      ),
    );
  }
}

/// Empty-state block with an optional action.
class HealthOSEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  const HealthOSEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brand = context.healthOSBrand;

    return HealthOSCard(
      padding: const EdgeInsets.all(HealthOSSpacing.lg),
      child: Column(
        children: [
          HealthOSIconTile(icon: icon, size: 64),
          const SizedBox(height: HealthOSSpacing.md),
          Text(
            title,
            style: theme.textTheme.titleMedium?.copyWith(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: brand.text,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: HealthOSSpacing.xs),
          Text(
            message,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontSize: 15,
              color: brand.muted,
              height: 1.45,
            ),
            textAlign: TextAlign.center,
          ),
          if (action != null) ...[
            const SizedBox(height: HealthOSSpacing.base),
            action!,
          ],
        ],
      ),
    );
  }
}

/// Informational banner for honesty notices and capability status.
class HealthOSInfoBanner extends StatelessWidget {
  final String message;
  final IconData icon;
  final bool attention;

  const HealthOSInfoBanner({
    super.key,
    required this.message,
    this.icon = Icons.info_outline_rounded,
    this.attention = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brand = context.healthOSBrand;
    final tone = attention ? brand.highlight : brand.utility;

    return Container(
      padding: const EdgeInsets.all(HealthOSSpacing.md),
      decoration: BoxDecoration(
        color: tone.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(brand.cardRadius),
        border: Border.all(color: tone.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: tone),
          const SizedBox(width: HealthOSSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: theme.textTheme.bodySmall?.copyWith(
                fontSize: 14,
                height: 1.4,
                color: brand.text,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
