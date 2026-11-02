import 'dart:convert';
import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:share_plus/share_plus.dart';

/// The outcome reported by a platform file operation.
///
/// A share-sheet completion is deliberately distinct from a saved path: Android
/// delegates the destination to the receiving application and cannot honestly
/// report a filesystem path back to HealthOS.
enum FileExportStatus { saved, shared, cancelled, downloadStarted }

class FileExportResult {
  final FileExportStatus status;
  final String? path;
  final String message;

  const FileExportResult(this.status, {this.path, required this.message});

  bool get wroteFile => status == FileExportStatus.saved;
  bool get wasCancelled => status == FileExportStatus.cancelled;
}

typedef FileExportOverride = Future<FileExportResult> Function({
  required String filename,
  required Uint8List bytes,
  required String mimeType,
});

/// Test seam only. Production calls always use the platform picker/share sheet.
FileExportOverride? fileExportOverrideForTest;

Future<FileExportResult> downloadFile({
  required String filename,
  required String content,
  required String mimeType,
}) =>
    downloadBytes(
      filename: filename,
      bytes: Uint8List.fromList(utf8.encode(content)),
      mimeType: mimeType,
    );

Future<FileExportResult> downloadBytes({
  required String filename,
  required Uint8List bytes,
  required String mimeType,
}) async {
  final override = fileExportOverrideForTest;
  if (override != null) {
    return override(filename: filename, bytes: bytes, mimeType: mimeType);
  }

  try {
    final destination = await getSaveLocation(suggestedName: filename);
    if (destination == null) {
      return const FileExportResult(
        FileExportStatus.cancelled,
        message: 'Save cancelled. No file was written.',
      );
    }
    final file = XFile.fromData(bytes, name: filename, mimeType: mimeType);
    await file.saveTo(destination.path);
    final written = await XFile(destination.path).readAsBytes();
    if (written.lengthInBytes != bytes.lengthInBytes) {
      throw StateError('The saved file could not be verified.');
    }
    return FileExportResult(
      FileExportStatus.saved,
      path: destination.path,
      message: 'Saved to ${destination.path}.',
    );
  } on UnsupportedError {
    // Android's Storage Access Framework exposes user-selected destinations
    // through compatible receiving apps rather than a path writable by us.
    final result = await Share.shareXFiles(
      [XFile.fromData(bytes, name: filename, mimeType: mimeType)],
      subject: filename,
      text: 'HealthOS export: $filename',
    );
    if (result.status == ShareResultStatus.dismissed) {
      return const FileExportResult(
        FileExportStatus.cancelled,
        message: 'Share cancelled. No save was confirmed.',
      );
    }
    if (result.status != ShareResultStatus.success) {
      throw StateError('The Android share sheet did not complete the export.');
    }
    return const FileExportResult(
      FileExportStatus.shared,
      message:
          'Handed to Android share sheet; choose a destination to save it.',
    );
  }
}
