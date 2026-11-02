import 'file_io.dart';

bool get supportsBrowserFileDownload => false;

bool downloadTextFile({
  required String filename,
  required String content,
  required String mimeType,
}) =>
    false;

Future<GsPickedFile?> pickTextFile({required String accept}) async => null;

