import 'dart:typed_data';

import 'file_download_helper_stub.dart' show FileExportResult;
export 'file_download_helper_stub.dart'
    show
        FileExportResult,
        FileExportStatus,
        FileExportOverride,
        fileExportOverrideForTest;

import 'file_download_helper_stub.dart'
    if (dart.library.js_interop) 'file_download_helper_web.dart' as platform;

/// Downloads a file in the browser or saves it locally depending on the platform.
Future<FileExportResult> downloadFile({
  required String filename,
  required String content,
  required String mimeType,
}) =>
    platform.downloadFile(
      filename: filename,
      content: content,
      mimeType: mimeType,
    );

Future<FileExportResult> downloadBytes({
  required String filename,
  required Uint8List bytes,
  required String mimeType,
}) =>
    platform.downloadBytes(
      filename: filename,
      bytes: bytes,
      mimeType: mimeType,
    );

abstract final class FileDownloadHelper {
  static Future<FileExportResult> downloadFile({
    required String filename,
    required String content,
    required String mimeType,
  }) =>
      platform.downloadFile(
        filename: filename,
        content: content,
        mimeType: mimeType,
      );

  static Future<FileExportResult> downloadBytes({
    required String filename,
    required Uint8List bytes,
    required String mimeType,
  }) =>
      platform.downloadBytes(
        filename: filename,
        bytes: bytes,
        mimeType: mimeType,
      );
}
