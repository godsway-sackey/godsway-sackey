import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';

/// Standard RFC 2898 / NIST SP 800-132 synchronous PBKDF2-HMAC-SHA256 PIN hasher.
///
/// Designed for synchronous UI PIN unlock callbacks while ensuring zero plaintext
/// PINs are ever persisted in local storage or exported backups.
class GsPinHasher {
  const GsPinHasher._();

  static const int defaultIterations = 25000;
  static const int keyLengthBytes = 32;

  static String generateSalt({int lengthBytes = 16}) {
    final rng = Random.secure();
    final bytes = Uint8List(lengthBytes);
    for (var i = 0; i < lengthBytes; i++) {
      bytes[i] = rng.nextInt(256);
    }
    return base64UrlEncode(bytes);
  }

  /// Derives a base64url-encoded 256-bit PBKDF2-HMAC-SHA256 hash of [pin].
  static String hashPin(
    String pin,
    String saltBase64, {
    int iterations = defaultIterations,
  }) {
    final bytes = deriveKeyBytes(
      secret: pin.trim(),
      saltBytes: base64Url.decode(_normalizeBase64Url(saltBase64)),
      iterations: iterations,
      dkLen: keyLengthBytes,
    );
    return base64UrlEncode(bytes);
  }

  /// Constant-time verification of [candidatePin] against [expectedHashBase64].
  static bool verifyPin(
    String candidatePin, {
    required String saltBase64,
    required String expectedHashBase64,
    int iterations = defaultIterations,
  }) {
    if (saltBase64.isEmpty || expectedHashBase64.isEmpty) return false;
    try {
      final candidateBytes = deriveKeyBytes(
        secret: candidatePin.trim(),
        saltBytes: base64Url.decode(_normalizeBase64Url(saltBase64)),
        iterations: iterations,
        dkLen: keyLengthBytes,
      );
      final expectedBytes = base64Url.decode(_normalizeBase64Url(expectedHashBase64));
      if (candidateBytes.length != expectedBytes.length) return false;
      var diff = 0;
      for (var i = 0; i < candidateBytes.length; i++) {
        diff |= candidateBytes[i] ^ expectedBytes[i];
      }
      return diff == 0;
    } catch (_) {
      return false;
    }
  }

  /// RFC 2898 Section 5.2 PBKDF2-HMAC-SHA256 implementation.
  static Uint8List deriveKeyBytes({
    required String secret,
    required List<int> saltBytes,
    int iterations = defaultIterations,
    int dkLen = keyLengthBytes,
  }) {
    if (iterations < 1) {
      throw ArgumentError.value(iterations, 'iterations', 'Must be >= 1');
    }
    final hmac = Hmac(sha256, utf8.encode(secret));
    const hLen = 32; // SHA-256 output bytes
    final blocks = (dkLen + hLen - 1) ~/ hLen;
    final output = Uint8List(blocks * hLen);

    final saltAndBlock = Uint8List(saltBytes.length + 4);
    saltAndBlock.setRange(0, saltBytes.length, saltBytes);

    for (var block = 1; block <= blocks; block++) {
      saltAndBlock[saltBytes.length] = (block >> 24) & 0xff;
      saltAndBlock[saltBytes.length + 1] = (block >> 16) & 0xff;
      saltAndBlock[saltBytes.length + 2] = (block >> 8) & 0xff;
      saltAndBlock[saltBytes.length + 3] = block & 0xff;

      var u = Uint8List.fromList(hmac.convert(saltAndBlock).bytes);
      final t = Uint8List.fromList(u);

      for (var i = 1; i < iterations; i++) {
        u = Uint8List.fromList(hmac.convert(u).bytes);
        for (var j = 0; j < hLen; j++) {
          t[j] ^= u[j];
        }
      }

      output.setRange((block - 1) * hLen, block * hLen, t);
    }

    return Uint8List.sublistView(output, 0, dkLen);
  }

  static String _normalizeBase64Url(String input) {
    final rem = input.length % 4;
    if (rem == 0) return input;
    return input.padRight(input.length + (4 - rem), '=');
  }
}

