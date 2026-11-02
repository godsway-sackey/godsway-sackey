import 'dart:typed_data';

/// Normalised (0–1) bounding box of recognised text.
class NormalizedBox {
  const NormalizedBox(this.left, this.top, this.width, this.height);
  final double left;
  final double top;
  final double width;
  final double height;

  double get centerY => top + height / 2;
}

/// One recognised line of text with optional geometry/confidence.
class OcrLine {
  const OcrLine(this.text, {this.box, this.confidence});
  final String text;
  final NormalizedBox? box;
  final double? confidence;
}

class OcrInput {
  const OcrInput({required this.bytes, this.quarterTurns = 0, this.mimeType});
  final Uint8List bytes;
  final int quarterTurns;
  final String? mimeType;
}

class OcrResult {
  const OcrResult({required this.engineId, required this.lines});
  final String engineId;
  final List<OcrLine> lines;

  String get plainText => lines.map((l) => l.text).join('\n');
}

class OcrException implements Exception {
  const OcrException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Stage A on-device text recognition (APP_SPEC §4 Channel A).
///
/// Implementations must run fully offline. They must never call a network
/// service.
abstract class OcrEngine {
  String get id;
  bool get isAvailable;

  /// Human-readable reason shown when [isAvailable] is false.
  String get unavailableReason;

  Future<OcrResult> recognize(OcrInput input);
}

/// Honest placeholder used until a vetted native OCR plugin is installed.
/// It never pretends to recognise text.
class UnavailableOcrEngine implements OcrEngine {
  const UnavailableOcrEngine();

  @override
  String get id => 'none';

  @override
  bool get isAvailable => false;

  @override
  String get unavailableReason =>
      'Enter document text directly. All processing stays securely on this device.';

  @override
  Future<OcrResult> recognize(OcrInput input) async =>
      throw OcrException(unavailableReason);
}

