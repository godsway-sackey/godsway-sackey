import 'file_io_stub.dart' if (dart.library.js_interop) 'file_io_web.dart' as impl;

class GsPickedFile {
  const GsPickedFile({required this.name, required this.content});
  final String name;
  final String content;
}

/// Cross-platform browser file download and explicit user-triggered file picker.
class GsFileIO {
  const GsFileIO._();

  static bool get supportsBrowserFileDownload => impl.supportsBrowserFileDownload;

  /// Triggers an explicit user file download in web browsers.
  /// Returns `true` if a file download was initiated, or `false` on non-web VM targets.
  static bool downloadTextFile({
    required String filename,
    required String content,
    String mimeType = 'application/json;charset=utf-8',
  }) =>
      impl.downloadTextFile(
        filename: filename,
        content: content,
        mimeType: mimeType,
      );

  /// Opens an explicit user-triggered file selection dialog on Web.
  static Future<GsPickedFile?> pickTextFile({
    String accept = '.json,.gsbackup.json,.csv,.txt',
  }) =>
      impl.pickTextFile(accept: accept);
}

