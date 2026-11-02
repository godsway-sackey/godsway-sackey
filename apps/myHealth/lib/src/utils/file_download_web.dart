import 'dart:js_interop';
import 'package:web/web.dart' as web;

/// Web implementation for downloading a JSON file in the browser.
Future<bool> downloadJsonFile(String filename, String content) async {
  try {
    final blob = web.Blob(
      [content.toJS].toJS,
      web.BlobPropertyBag(type: 'application/json'),
    );
    final url = web.URL.createObjectURL(blob);
    final anchor = web.document.createElement('a') as web.HTMLAnchorElement
      ..href = url
      ..download = filename;
    web.document.body?.appendChild(anchor);
    anchor.click();
    anchor.remove();
    web.URL.revokeObjectURL(url);
    return true;
  } catch (_) {
    return false;
  }
}

/// Triggers a browser navigation/download for the given URL.
Future<bool> openDownloadUrl(String url) async {
  try {
    final anchor = web.document.createElement('a') as web.HTMLAnchorElement
      ..href = url
      ..target = '_blank'
      ..rel = 'noopener';
    web.document.body?.appendChild(anchor);
    anchor.click();
    anchor.remove();
    return true;
  } catch (_) {
    return false;
  }
}

