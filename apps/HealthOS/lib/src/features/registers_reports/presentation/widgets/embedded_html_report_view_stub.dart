import 'package:flutter/material.dart';

class EmbeddedHtmlReportView extends StatelessWidget {
  final String html;
  final String viewKey;
  final Widget? fallback;

  const EmbeddedHtmlReportView({
    super.key,
    required this.html,
    required this.viewKey,
    this.fallback,
  });

  @override
  Widget build(BuildContext context) {
    return fallback ??
        const Center(
          child: Text('Report preview is available on web or via PDF export.'),
        );
  }
}

