import 'package:flutter/material.dart';

import '../../theme/gs_brand.dart';

/// Shared HealthOS workstation presentation primitives.
///
/// Keep the density and proportions consistent with the EMR grouped home,
/// while sourcing colour from the active HealthOS palette (Orange or CHPS Teal).
/// No storage, permissions, domain state or navigation policy is owned here.
class WorkstationSectionTitle extends StatelessWidget {
  const WorkstationSectionTitle(this.title, {super.key});
  final String title;

  @override
  Widget build(BuildContext context) {
    final brand = context.gsBrand;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: brand.text,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}

class WorkstationGroup extends StatelessWidget {
  const WorkstationGroup({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final brand = context.gsBrand;
    return Material(
      color: brand.cardSolid,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: brand.divider.withValues(alpha: 0.7)),
        borderRadius: BorderRadius.circular(26),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0)
              Padding(
                padding: const EdgeInsets.only(left: 62, right: 18),
                child: Divider(
                  color: brand.divider.withValues(alpha: 0.65),
                  thickness: 0.7,
                  height: 1,
                ),
              ),
            children[i],
          ],
        ],
      ),
    );
  }
}

class WorkstationRow extends StatelessWidget {
  const WorkstationRow({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.value,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final String? value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final brand = context.gsBrand;
    return Semantics(
      button: onTap != null,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 68),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
            child: Row(
              children: [
                Icon(icon, color: brand.text, size: 25),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          color: brand.text,
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                        ),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 3),
                        Text(
                          subtitle!,
                          style: TextStyle(
                            color: brand.muted,
                            fontSize: 12,
                          ),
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
                        color: brand.muted,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
                if (onTap != null) ...[
                  const SizedBox(width: 6),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: brand.muted,
                    size: 23,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class WorkstationShortcut {
  const WorkstationShortcut({
    required this.icon,
    required this.label,
    required this.onTap,
    this.key,
  });
  final Key? key;
  final IconData icon;
  final String label;
  final VoidCallback onTap;
}

class WorkstationQuickActions extends StatelessWidget {
  const WorkstationQuickActions({
    super.key,
    required this.actions,
  });

  final List<WorkstationShortcut> actions;

  @override
  Widget build(BuildContext context) {
    final brand = context.gsBrand;
    return Material(
      color: brand.cardSolid,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: brand.divider.withValues(alpha: 0.7)),
        borderRadius: BorderRadius.circular(26),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 18),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth < 280 ? 2 : 4;
            final itemWidth = constraints.maxWidth / columns;
            return Wrap(
              runSpacing: 14,
              children: [
                for (final action in actions)
                  SizedBox(
                    width: itemWidth,
                    child: Semantics(
                      button: true,
                      label: action.label,
                      child: InkWell(
                        key: action.key,
                        onTap: action.onTap,
                        borderRadius: BorderRadius.circular(18),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 2,
                            vertical: 5,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 56,
                                height: 56,
                                decoration: BoxDecoration(
                                  color: brand.canvas,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  action.icon,
                                  size: 27,
                                  color: brand.text,
                                ),
                              ),
                              const SizedBox(height: 9),
                              Text(
                                action.label,
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: brand.text,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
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
