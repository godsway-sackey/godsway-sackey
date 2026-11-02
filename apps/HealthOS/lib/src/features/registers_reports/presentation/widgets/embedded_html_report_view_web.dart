import 'dart:js_interop';
import 'dart:ui_web' as ui_web;
import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;

class EmbeddedHtmlReportView extends StatefulWidget {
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
  State<EmbeddedHtmlReportView> createState() => _EmbeddedHtmlReportViewState();
}

class _EmbeddedHtmlReportViewState extends State<EmbeddedHtmlReportView> {
  late final String _viewType;

  @override
  void initState() {
    super.initState();
    _viewType =
        'hc-report-${widget.viewKey}-${DateTime.now().microsecondsSinceEpoch}';
    ui_web.platformViewRegistry.registerViewFactory(_viewType, (int viewId) {
      final iframe = web.HTMLIFrameElement();
      iframe.srcdoc = widget.html.toJS;
      iframe.style.border = 'none';
      iframe.style.width = '100%';
      iframe.style.height = '100%';
      return iframe;
    });
  }

  @override
  Widget build(BuildContext context) {
    return HtmlElementView(viewType: _viewType);
  }
}
