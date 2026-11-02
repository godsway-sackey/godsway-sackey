import 'package:flutter/material.dart';

/// Keeps a heading and its action usable at narrow widths and large text sizes.
///
/// The row uses the compact horizontal layout only when there is room; below
/// [breakpoint] it stacks the action below the heading at full available width.
/// This prevents clinical controls from being clipped or extending past the
/// screen edge while retaining normal desktop density.
class HealthOSResponsiveActionRow extends StatelessWidget {
  const HealthOSResponsiveActionRow({
    super.key,
    required this.leading,
    required this.action,
    this.breakpoint = 620,
    this.spacing = 12,
  });

  final Widget leading;
  final Widget action;
  final double breakpoint;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final stacked = constraints.maxWidth < breakpoint;
        if (stacked) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              leading,
              SizedBox(height: spacing),
              action,
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: leading),
            SizedBox(width: spacing),
            Flexible(child: action),
          ],
        );
      },
    );
  }
}
