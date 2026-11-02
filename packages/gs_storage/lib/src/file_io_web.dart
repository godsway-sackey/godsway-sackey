import 'dart:async';
import 'dart:js_interop';
import 'package:web/web.dart' as web;
import 'file_io.dart';

bool get supportsBrowserFileDownload => true;

bool downloadTextFile({
  required String filename,
  required String content,
  required String mimeType,
}) {
  try {
    final parts = <JSAny>[content.toJS].toJS;
    final blob = web.Blob(parts, web.BlobPropertyBag(type: mimeType));
    final url = web.URL.createObjectURL(blob);
    final anchor = web.document.createElement('a') as web.HTMLAnchorElement
      ..href = url
      ..download = filename
      ..style.display = 'none';
    web.document.body?.appendChild(anchor);
    anchor.click();
    anchor.remove();
    Timer(const Duration(seconds: 2), () {
      web.URL.revokeObjectURL(url);
    });
    return true;
  } catch (_) {
    return false;
  }
}

Future<GsPickedFile?> pickTextFile({required String accept}) {
  final completer = Completer<GsPickedFile?>();
  try {
    final input = web.document.createElement('input') as web.HTMLInputElement
      ..type = 'file'
      ..accept = accept
      ..style.display = 'none';

    input.onchange = ((web.Event _) {
      final files = input.files;
      if (files == null || files.length == 0) {
        if (!completer.isCompleted) completer.complete(null);
        input.remove();
        return;
      }
      final file = files.item(0);
      if (file == null) {
        if (!completer.isCompleted) completer.complete(null);
        input.remove();
        return;
      }
      final reader = web.FileReader();
      reader.onload = ((web.Event _) {
        final res = reader.result;
        final text = res?.dartify()?.toString() ?? '';
        if (!completer.isCompleted) {
          completer.complete(GsPickedFile(name: file.name, content: text));
        }
        input.remove();
      }).toJS;
      reader.onerror = ((web.Event _) {
        if (!completer.isCompleted) completer.complete(null);
        input.remove();
      }).toJS;
      reader.readAsText(file);
    }).toJS;

    web.document.body?.appendChild(input);
    input.click();
  } catch (_) {
    if (!completer.isCompleted) completer.complete(null);
  }
  return completer.future;
}

