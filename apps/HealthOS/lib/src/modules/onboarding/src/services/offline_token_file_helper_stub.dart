import 'dart:convert';
import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:share_plus/share_plus.dart';

/// Non-web implementation for device-entitlement file download and upload.
/// Tests may provide an explicit override; production always opens a platform
/// save/open surface and never records an in-memory success as a file write.
class PickedTokenFile {
  final String filename;
  final String content;
  final String? path;
  const PickedTokenFile(
      {required this.filename, required this.content, this.path});
}

enum TokenFileWriteStatus { saved, shared, cancelled }

class TokenFileWriteResult {
  final TokenFileWriteStatus status;
  final String? path;
  final String message;

  const TokenFileWriteResult(this.status, {this.path, required this.message});
}

typedef TokenFileWriteOverride = Future<TokenFileWriteResult> Function({
  required String filename,
  required String content,
});

PickedTokenFile? mockPickedTokenFileForTest;
TokenFileWriteOverride? tokenFileWriteOverrideForTest;

Future<TokenFileWriteResult> platformDownloadTokenFile({
  required String filename,
  required String content,
}) async {
  final override = tokenFileWriteOverrideForTest;
  if (override != null) return override(filename: filename, content: content);
  try {
    final destination = await getSaveLocation(suggestedName: filename);
    if (destination == null) {
      return const TokenFileWriteResult(
        TokenFileWriteStatus.cancelled,
        message: 'Save cancelled. No device entitlement file was written.',
      );
    }
    final file = XFile.fromData(
      Uint8List.fromList(utf8.encode(content)),
      name: filename,
      mimeType: 'application/vnd.healthos.device-entitlement+json',
    );
    await file.saveTo(destination.path);
    final reread = await XFile(destination.path).readAsString();
    if (reread != content) throw StateError('The saved file did not verify.');
    return TokenFileWriteResult(
      TokenFileWriteStatus.saved,
      path: destination.path,
      message: 'Saved to ${destination.path}.',
    );
  } on UnsupportedError {
    final shared = await Share.shareXFiles(
      [
        XFile.fromData(Uint8List.fromList(utf8.encode(content)), name: filename)
      ],
      subject: filename,
      text: 'HealthOS device entitlement',
    );
    if (shared.status == ShareResultStatus.dismissed) {
      return const TokenFileWriteResult(
        TokenFileWriteStatus.cancelled,
        message: 'Share cancelled. No save was confirmed.',
      );
    }
    if (shared.status != ShareResultStatus.success) {
      throw StateError('The Android share sheet did not complete the export.');
    }
    return const TokenFileWriteResult(
      TokenFileWriteStatus.shared,
      message:
          'Handed to Android share sheet; choose a destination to save it.',
    );
  }
}

Future<PickedTokenFile?> platformPickTokenFile() async {
  final testFile = mockPickedTokenFileForTest;
  if (testFile != null) return testFile;
  final picked = await openFile(
    acceptedTypeGroups: const [
      XTypeGroup(
        label: 'HealthOS device entitlement',
        extensions: ['healthos'],
      ),
    ],
  );
  if (picked == null) return null;
  return PickedTokenFile(
    filename: picked.name,
    content: await picked.readAsString(),
    path: picked.path,
  );
}
