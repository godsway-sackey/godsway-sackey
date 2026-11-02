import 'package:flutter/material.dart';
import 'embedded_html_report_view_stub.dart'
    if (dart.library.js_interop) 'embedded_html_report_view_web.dart'
    as platform;

/// Cross-platform viewer for authentic standard GHS statutory HTML returns.
/// On web, renders directly inside an iframe via HtmlElementView.
/// On other platforms, falls back to the provided fallback widget.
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
    return platform.EmbeddedHtmlReportView(
      html: html,
      viewKey: viewKey,
      fallback: fallback,
    );
  }
}

