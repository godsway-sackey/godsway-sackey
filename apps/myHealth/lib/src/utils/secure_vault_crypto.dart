import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:gs_mpi/gs_mpi.dart';

/// Cryptographically secure backup packaging using standard AES-GCM-256 and PBKDF2-HMAC-SHA256.
///
/// Replaces the insecure custom XOR/PIN keystream construction.
/// Uses high-entropy key derivation (PBKDF2 with 100,000 iterations and 16-byte random salt)
/// and authenticated encryption (AES-256-GCM with 12-byte random nonce and 16-byte auth tag).
class SecureVaultCrypto {
  static const String formatIdentifier = 'gs-myhealth-vault-encrypted-v2';
  static const int pbkdf2Iterations = 100000;

  static final AesGcm _aesGcm = AesGcm.with256bits();
  static final Pbkdf2 _pbkdf2 = Pbkdf2(
    macAlgorithm: Hmac.sha256(),
    iterations: pbkdf2Iterations,
    bits: 256,
  );

  /// Generates a human-readable 24-character high-entropy recovery passphrase.
  static String generateRecoveryKey() {
    const chars = 'abcdefghjkmnpqrstuvwxyz23456789';
    final random = Random.secure();
    final parts = <String>[];
    for (var i = 0; i < 6; i++) {
      final chunk = List.generate(4, (_) => chars[random.nextInt(chars.length)]).join();
      parts.add(chunk);
    }
    return parts.join('-');
  }

  /// Encrypts plaintext JSON vault with a user-provided passphrase or high-entropy recovery key.
  static Future<String> encryptVault({
    required String plainVaultJson,
    required String passphrase,
  }) async {
    final cleanPass = passphrase.trim();
    if (cleanPass.length < 6) {
      throw ArgumentError('Passphrase must be at least 6 characters.');
    }

    // 1. Generate 16-byte salt
    final random = Random.secure();
    final saltBytes = Uint8List.fromList(List.generate(16, (_) => random.nextInt(256)));

    // 2. Derive 256-bit key via PBKDF2
    final secretKey = await _pbkdf2.deriveKeyFromPassword(
      password: cleanPass,
      nonce: saltBytes,
    );

    // 3. Encrypt via AES-GCM
    final plainBytes = utf8.encode(plainVaultJson);
    final secretBox = await _aesGcm.encrypt(
      plainBytes,
      secretKey: secretKey,
    );

    final payload = {
      'format': formatIdentifier,
      'version': 2,
      'kdf': {
        'algorithm': 'PBKDF2-HMAC-SHA256',
        'iterations': pbkdf2Iterations,
        'salt': base64Encode(saltBytes),
      },
      'cipher': {
        'algorithm': 'AES-256-GCM',
        'nonce': base64Encode(secretBox.nonce),
        'tag': base64Encode(secretBox.mac.bytes),
        'ciphertext': base64Encode(secretBox.cipherText),
      },
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
    };

    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  /// Decrypts an encrypted vault envelope. Returns the plain JSON string or a Failure.
  static Future<Result<String, String>> decryptVault({
    required String encryptedJson,
    required String passphrase,
  }) async {
    final cleanPass = passphrase.trim();
    if (cleanPass.isEmpty) {
      return const Failure('Passphrase or recovery key is required.');
    }

    try {
      final dynamic parsed = jsonDecode(encryptedJson.trim());
      if (parsed is! Map<String, dynamic>) {
        return const Failure('Invalid file: not a JSON object.');
      }

      if (parsed['format'] != formatIdentifier) {
        // Fallback check for legacy v1 or unencrypted
        if (parsed['format'] == 'myhealth-vault-backup') {
          return const Failure(
            'This backup file is unencrypted (v1 format). Please export a secure v2 backup.',
          );
        }
        return const Failure(
          'Unrecognized backup format. Expected standard gs-myhealth-vault-encrypted-v2.',
        );
      }

      final kdf = parsed['kdf'] as Map<String, dynamic>?;
      final cipher = parsed['cipher'] as Map<String, dynamic>?;
      if (kdf == null || cipher == null) {
        return const Failure('Malformed backup: missing KDF or cipher block.');
      }

      final saltBase64 = kdf['salt'] as String?;
      final iterations = (kdf['iterations'] as num?)?.toInt() ?? pbkdf2Iterations;
      final nonceBase64 = cipher['nonce'] as String?;
      final tagBase64 = cipher['tag'] as String?;
      final ciphertextBase64 = cipher['ciphertext'] as String?;

      if (saltBase64 == null ||
          nonceBase64 == null ||
          tagBase64 == null ||
          ciphertextBase64 == null) {
        return const Failure('Malformed encryption parameters in backup envelope.');
      }

      final salt = base64Decode(saltBase64);
      final nonce = base64Decode(nonceBase64);
      final macBytes = base64Decode(tagBase64);
      final ciphertext = base64Decode(ciphertextBase64);

      final pbkdf2 = Pbkdf2(
        macAlgorithm: Hmac.sha256(),
        iterations: iterations,
        bits: 256,
      );

      final secretKey = await pbkdf2.deriveKeyFromPassword(
        password: cleanPass,
        nonce: salt,
      );

      final secretBox = SecretBox(
        ciphertext,
        nonce: nonce,
        mac: Mac(macBytes),
      );

      final clearBytes = await _aesGcm.decrypt(
        secretBox,
        secretKey: secretKey,
      );

      return Success(utf8.decode(clearBytes));
    } on SecretBoxAuthenticationError {
      return const Failure(
        'Decryption failed: Incorrect passphrase or recovery key, or file has been tampered with.',
      );
    } catch (e) {
      return Failure('Decryption error: ${e.toString()}');
    }
  }
}
