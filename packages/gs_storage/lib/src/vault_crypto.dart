import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:crypto/crypto.dart' as sync_crypto;
import 'package:cryptography/cryptography.dart';
import 'models.dart';

/// Standard NIST AES-256-GCM + PBKDF2-HMAC-SHA256 authenticated encryption
/// for local sensitive vaults and portable backup archives.
///
/// On Web, `package:cryptography` delegates automatically to the browser's
/// native hardware-accelerated `window.crypto.subtle` WebCrypto API.
class GsVaultCrypto {
  const GsVaultCrypto._();

  static const int currentEnvelopeVersion = 1;
  static const int defaultIterations = 100000;
  static final AesGcm _aesGcm = AesGcm.with256bits();

  static String sha256Hex(String input) =>
      sync_crypto.sha256.convert(utf8.encode(input)).toString();

  static Uint8List randomBytes(int length) {
    final rng = Random.secure();
    final out = Uint8List(length);
    for (var i = 0; i < length; i++) {
      out[i] = rng.nextInt(256);
    }
    return out;
  }

  static Future<Uint8List> deriveKey({
    required String passphrase,
    required List<int> salt,
    int iterations = defaultIterations,
  }) async {
    if (passphrase.isEmpty) {
      throw ArgumentError('Encryption passphrase must not be empty.');
    }
    final pbkdf2 = Pbkdf2(
      macAlgorithm: Hmac.sha256(),
      iterations: iterations,
      bits: 256,
    );
    final secretKey = await pbkdf2.deriveKeyFromPassword(
      password: passphrase,
      nonce: salt,
    );
    return Uint8List.fromList(await secretKey.extractBytes());
  }

  static Future<Map<String, dynamic>> encryptJsonWithPassphrase(
    Map<String, dynamic> data,
    String passphrase, {
    int iterations = defaultIterations,
    List<int>? aad,
  }) async {
    final salt = randomBytes(16);
    final keyBytes = await deriveKey(
      passphrase: passphrase,
      salt: salt,
      iterations: iterations,
    );
    final box = await _encryptBytes(
      utf8.encode(jsonEncode(data)),
      keyBytes,
      aad: aad,
    );
    return {
      'gsEncryptedEnvelope': currentEnvelopeVersion,
      'cipher': 'AES-256-GCM',
      'kdf': 'PBKDF2-HMAC-SHA256',
      'iterations': iterations,
      'salt': base64Encode(salt),
      'nonce': base64Encode(box.nonce),
      'ciphertext': base64Encode(box.cipherText),
      'mac': base64Encode(box.mac.bytes),
    };
  }

  static Future<Map<String, dynamic>> decryptJsonWithPassphrase(
    Map<String, dynamic> envelope,
    String passphrase, {
    List<int>? aad,
  }) async {
    if (envelope['gsEncryptedEnvelope'] != currentEnvelopeVersion ||
        envelope['cipher'] != 'AES-256-GCM') {
      throw const GsVaultDecryptionException('Unsupported encrypted envelope header.');
    }
    final saltB64 = envelope['salt'];
    final iterations = (envelope['iterations'] as num?)?.toInt() ?? defaultIterations;
    if (saltB64 is! String || iterations < 1000) {
      throw const GsVaultDecryptionException('Malformed KDF metadata in encrypted envelope.');
    }
    final keyBytes = await deriveKey(
      passphrase: passphrase,
      salt: base64Decode(saltB64),
      iterations: iterations,
    );
    return decryptJsonWithKey(envelope, keyBytes, aad: aad);
  }

  static Future<Map<String, dynamic>> encryptJsonWithKey(
    Map<String, dynamic> data,
    List<int> key32, {
    List<int>? aad,
  }) async {
    _checkKeyLength(key32);
    final box = await _encryptBytes(
      utf8.encode(jsonEncode(data)),
      key32,
      aad: aad,
    );
    return {
      'gsEncryptedEnvelope': currentEnvelopeVersion,
      'cipher': 'AES-256-GCM',
      'nonce': base64Encode(box.nonce),
      'ciphertext': base64Encode(box.cipherText),
      'mac': base64Encode(box.mac.bytes),
    };
  }

  static Future<Map<String, dynamic>> decryptJsonWithKey(
    Map<String, dynamic> envelope,
    List<int> key32, {
    List<int>? aad,
  }) async {
    _checkKeyLength(key32);
    final nonceB64 = envelope['nonce'];
    final cipherB64 = envelope['ciphertext'];
    final macB64 = envelope['mac'];
    if (nonceB64 is! String || cipherB64 is! String || macB64 is! String) {
      throw const GsVaultDecryptionException('Encrypted envelope is missing nonce, ciphertext, or MAC.');
    }
    try {
      final clearBytes = await _aesGcm.decrypt(
        SecretBox(
          base64Decode(cipherB64),
          nonce: base64Decode(nonceB64),
          mac: Mac(base64Decode(macB64)),
        ),
        secretKey: SecretKey(key32),
        aad: aad ?? const <int>[],
      );
      final decoded = jsonDecode(utf8.decode(clearBytes));
      if (decoded is! Map) {
        throw const GsVaultDecryptionException('Decrypted payload is not a JSON object.');
      }
      return Map<String, dynamic>.from(decoded);
    } on SecretBoxAuthenticationError {
      throw const GsVaultDecryptionException();
    } on FormatException catch (e) {
      throw GsVaultDecryptionException('Corrupt envelope encoding: ${e.message}');
    }
  }

  static bool isEncryptedEnvelope(Map<String, dynamic> map) =>
      map['gsEncryptedEnvelope'] == currentEnvelopeVersion && map['cipher'] == 'AES-256-GCM';

  static Future<SecretBox> _encryptBytes(
    List<int> clearBytes,
    List<int> key32, {
    List<int>? aad,
  }) {
    _checkKeyLength(key32);
    return _aesGcm.encrypt(
      clearBytes,
      secretKey: SecretKey(key32),
      nonce: randomBytes(12),
      aad: aad ?? const <int>[],
    );
  }

  static void _checkKeyLength(List<int> key32) {
    if (key32.length != 32) {
      throw ArgumentError.value(key32.length, 'key32', 'AES-256-GCM requires a 32-byte key.');
    }
  }
}

