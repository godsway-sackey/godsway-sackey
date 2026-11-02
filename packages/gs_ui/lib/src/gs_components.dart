import 'package:flutter/material.dart';
import 'package:gs_brand/gs_brand.dart';

/// Low-clutter light glassmorphic content section on an Open Canvas background.
class GsPanel extends StatelessWidget {
  const GsPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.accentColor,
    this.borderRadius = 18,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? accentColor;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final effectiveAccent = accentColor ?? Theme.of(context).colorScheme.primary;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
          color: effectiveAccent.withValues(alpha: 0.16),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: effectiveAccent.withValues(alpha: 0.06),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(borderRadius),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: padding,
          child: child,
        ),
      ),
    );
  }
}

/// Modern light glassmorphic card surface with frosted translucency, ambient shadow, and subtle color accent border.
class GsGlassCard extends StatelessWidget {
  const GsGlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.accentColor,
    this.borderRadius = 22,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? accentColor;
  final double borderRadius;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final effectiveAccent = accentColor ?? Theme.of(context).colorScheme.primary;
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
          color: effectiveAccent.withValues(alpha: 0.16),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: effectiveAccent.withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(borderRadius),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(borderRadius),
          child: Padding(
            padding: padding,
            child: child,
          ),
        ),
      ),
    );
  }
}

class GsLargeAction extends StatelessWidget {
  const GsLargeAction({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
    this.accentColor,
  });
  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final Color? accentColor;

  @override
  Widget build(BuildContext context) {
    final primary = accentColor ?? Theme.of(context).colorScheme.primary;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: primary.withValues(alpha: 0.18),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: FilledButton.icon(
        style: FilledButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(GsSizes.minTap),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          elevation: 0,
        ),
        onPressed: onPressed,
        icon: Icon(icon, size: 28),
        label: Text(
          label,
          softWrap: true,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

class GsSectionTitle extends StatelessWidget {
  const GsSectionTitle(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Text(text, style: Theme.of(context).textTheme.titleLarge),
      );
}

/// Standard accessibility-friendly footer for Godsway Sackey applications.
class GsFooter extends StatelessWidget {
  const GsFooter({
    super.key,
    this.customText,
    this.padding = const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
  });

  final String? customText;
  final EdgeInsetsGeometry padding;

  static const String text =
      'Developed by Godsway Sackey. '
      'Apps are public, free to use, and provided "as is."';

  @override
  Widget build(BuildContext context) => Padding(
        padding: padding,
        child: Center(
          child: Text(
            customText ?? text,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13,
              color: GsColors.muted,
              fontWeight: FontWeight.w500,
              height: 1.4,
            ),
          ),
        ),
      );
}

// Backward compatibility aliases
typedef SoosPanel = GsPanel;
typedef SoosGlassCard = GsGlassCard;
typedef SoosLargeAction = GsLargeAction;
typedef SoosSectionTitle = GsSectionTitle;
typedef SoosFooter = GsFooter;
typedef gsPanel = GsPanel;
typedef gsGlassCard = GsGlassCard;
typedef gsLargeAction = GsLargeAction;
typedef gsSectionTitle = GsSectionTitle;
typedef gsFooter = GsFooter;

