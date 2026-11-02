import 'package:flutter/material.dart';

/// Keeps related actions easy to scan and tap on compact device screens.
///
/// Wider layouts preserve the compact horizontal arrangement. Below
/// [stackBelow], actions become full-width rows so their labels never compete
/// for space or clip at the edge of the screen.
class ResponsiveActionGroup extends StatelessWidget {
  const ResponsiveActionGroup({
    super.key,
    required this.children,
    this.stackBelow = 600,
    this.spacing = 12,
    this.runSpacing = 8,
  });

  final List<Widget> children;
  final double stackBelow;
  final double spacing;
  final double runSpacing;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= stackBelow) {
          return Wrap(
            spacing: spacing,
            runSpacing: runSpacing,
            children: children,
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var index = 0; index < children.length; index++) ...[
              SizedBox(width: double.infinity, child: children[index]),
              if (index < children.length - 1) SizedBox(height: runSpacing),
            ],
          ],
        );
      },
    );
  }
}
