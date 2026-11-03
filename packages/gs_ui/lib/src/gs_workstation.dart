import 'package:flutter/material.dart';

/// Portfolio workstation layout primitives used by non-clinical GS apps.
///
/// Uses the live Material theme; it never changes routes, permissions, account
/// or financial state. Keep application-specific vocabulary in each home page.
class GsWorkstationGroup extends StatelessWidget {
  const GsWorkstationGroup({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(26),
        side: BorderSide(color: scheme.outline.withValues(alpha: 0.28)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var index = 0; index < children.length; index++) ...[
            if (index > 0)
              Padding(
                padding: const EdgeInsets.only(left: 64, right: 18),
                child: Divider(
                  color: scheme.outline.withValues(alpha: 0.27),
                  height: 1,
                ),
              ),
            children[index],
          ],
        ],
      ),
    );
  }
}

class GsWorkstationRow extends StatelessWidget {
  const GsWorkstationRow({
    super.key,
    required this.icon,
    required this.label,
    this.value,
    this.description,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final String? value;
  final String? description;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final disabled = onTap == null;
    return Semantics(
      button: !disabled,
      enabled: !disabled,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 66),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
            child: Row(
              children: [
                Icon(icon, size: 25, color: disabled ? scheme.onSurfaceVariant : scheme.onSurface),
                const SizedBox(width: 19),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: disabled ? scheme.onSurfaceVariant : scheme.onSurface,
                        ),
                      ),
                      if (description != null) ...[
                        const SizedBox(height: 3),
                        Text(
                          description!,
                          style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12),
                        ),
                      ],
                    ],
                  ),
                ),
                if (value != null) ...[
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      value!,
                      textAlign: TextAlign.end,
                      style: TextStyle(
                        color: scheme.onSurfaceVariant,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
                if (!disabled) ...[
                  const SizedBox(width: 6),
                  Icon(Icons.chevron_right_rounded, size: 23, color: scheme.onSurfaceVariant),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class GsWorkstationAction {
  const GsWorkstationAction({
    required this.label,
    required this.icon,
    required this.onTap,
    this.key,
  });
  final Key? key;
  final String label;
  final IconData icon;
  final VoidCallback? onTap;
}

class GsWorkstationShortcuts extends StatelessWidget {
  const GsWorkstationShortcuts({super.key, required this.actions});
  final List<GsWorkstationAction> actions;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(26),
        side: BorderSide(color: scheme.outline.withValues(alpha: 0.28)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 18),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth < 280 ? 2 : 4;
            final width = constraints.maxWidth / columns;
            return Wrap(
              runSpacing: 14,
              children: [
                for (final action in actions)
                  SizedBox(
                    width: width,
                    child: Semantics(
                      button: action.onTap != null,
                      enabled: action.onTap != null,
                      child: InkWell(
                        key: action.key,
                        onTap: action.onTap,
                        borderRadius: BorderRadius.circular(20),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 56,
                                height: 56,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: scheme.surfaceContainerHighest.withValues(alpha: 0.6),
                                ),
                                child: Icon(
                                  action.icon,
                                  size: 26,
                                  color: action.onTap == null
                                      ? scheme.onSurfaceVariant
                                      : scheme.onSurface,
                                ),
                              ),
                              const SizedBox(height: 9),
                              Text(
                                action.label,
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: action.onTap == null
                                      ? scheme.onSurfaceVariant
                                      : scheme.onSurface,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
