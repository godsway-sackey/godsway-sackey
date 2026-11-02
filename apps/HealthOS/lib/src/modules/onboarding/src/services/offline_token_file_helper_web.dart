import 'dart:async';
import 'dart:js_interop';
import 'package:web/web.dart' as web;

import 'offline_token_file_helper_stub.dart'
    show PickedTokenFile, TokenFileWriteResult, TokenFileWriteStatus;
export 'offline_token_file_helper_stub.dart'
    show PickedTokenFile, TokenFileWriteResult, TokenFileWriteStatus;

PickedTokenFile? mockPickedTokenFileForTest;
Future<TokenFileWriteResult> platformDownloadTokenFile({
  required String filename,
  required String content,
}) async {
  final blob = web.Blob(
    [content.toJS].toJS,
    web.BlobPropertyBag(type: 'application/octet-stream'),
  );
  final url = web.URL.createObjectURL(blob);
  final anchor = web.HTMLAnchorElement()
    ..href = url
    ..download = filename;
  anchor.style.display = 'none';
  web.document.body?.appendChild(anchor);
  anchor.click();
  anchor.remove();
  Timer(const Duration(seconds: 2), () {
    web.URL.revokeObjectURL(url);
  });
  return const TokenFileWriteResult(
    TokenFileWriteStatus.shared,
    message:
        'Browser download started; confirm its destination in the browser.',
  );
}

Future<PickedTokenFile?> platformPickTokenFile() async {
  if (mockPickedTokenFileForTest != null) {
    return mockPickedTokenFileForTest;
  }
  final completer = Completer<PickedTokenFile?>();
  final input = web.HTMLInputElement()
    ..type = 'file'
    ..accept =
        '.healthos,.enc,.json,.txt,application/octet-stream,application/json';
  input.style.display = 'none';
  web.document.body?.appendChild(input);

  input.onChange.listen((_) {
    final files = input.files;
    if (files == null || files.length == 0) {
      input.remove();
      if (!completer.isCompleted) completer.complete(null);
      return;
    }
    final file = files.item(0);
    if (file == null) {
      input.remove();
      if (!completer.isCompleted) completer.complete(null);
      return;
    }
    final reader = web.FileReader();
    reader.onLoadEnd.listen((_) {
      input.remove();
      final result = reader.result;
      final text = (result as JSString?)?.toDart ?? '';
      if (!completer.isCompleted) {
        completer.complete(PickedTokenFile(filename: file.name, content: text));
      }
    });
    reader.readAsText(file);
  });

  input.click();
  return completer.future;
}
