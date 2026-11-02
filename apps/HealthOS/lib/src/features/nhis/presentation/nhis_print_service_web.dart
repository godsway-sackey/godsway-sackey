import 'dart:js_interop';
import 'package:web/web.dart' as web;

/// Web implementation using Blob URL and browser print dialog.
Future<void> printNhisClaimHtml(String html) async {
  final blob = web.Blob(
    [html.toJS].toJS,
    web.BlobPropertyBag(type: 'text/html'),
  );
  final url = web.URL.createObjectURL(blob);
  final printWindow = web.window.open(url, '_blank');
  if (printWindow != null) {
    web.window.setTimeout(
      ((JSObject? _) {
        printWindow.print();
      }).toJS,
      400.toJS,
    );
  }
}

