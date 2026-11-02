import 'dart:convert';

import 'package:cryptography/cryptography.dart';

/// Versioned AES-256-GCM envelope for vault content. It deliberately contains
/// only ciphertext, nonce and authentication tag; the key is never serialised.
class VaultEnvelope {
  const VaultEnvelope({
    required this.version,
    required this.nonce,
    required this.cipherText,
    required this.mac,
  });

  static const currentVersion = 1;

  final int version;
  final List<int> nonce;
  final List<int> cipherText;
  final List<int> mac;

  Map<String, Object> toJson() => {
    'version': version,
    'nonce': base64Encode(nonce),
    'ciphertext': base64Encode(cipherText),
    'mac': base64Encode(mac),
  };

  factory VaultEnvelope.fromJson(Map<String, Object?> json) {
    final version = json['version'];
    final nonce = json['nonce'];
    final cipherText = json['ciphertext'];
    final mac = json['mac'];
    if (version != currentVersion ||
        nonce is! String ||
        cipherText is! String ||
        mac is! String) {
      throw const VaultFormatException(
        'Unsupported or malformed vault envelope.',
      );
    }
    try {
      return VaultEnvelope(
        version: version as int,
        nonce: base64Decode(nonce),
        cipherText: base64Decode(cipherText),
        mac: base64Decode(mac),
      );
    } on FormatException {
      throw const VaultFormatException('Vault envelope encoding is invalid.');
    }
  }
}

class VaultFormatException implements Exception {
  const VaultFormatException(this.message);
  final String message;
}

class VaultIntegrityException implements Exception {
  const VaultIntegrityException();
}

class VaultCipher {
  VaultCipher({Cipher? cipher}) : _cipher = cipher ?? AesGcm.with256bits();

  final Cipher _cipher;

  Future<List<int>> newKey() async =>
      (await _cipher.newSecretKey()).extractBytes();

  Future<VaultEnvelope> encryptJson(
    Map<String, Object?> content,
    List<int> keyBytes,
  ) async {
    _validateKey(keyBytes);
    final box = await _cipher.encrypt(
      utf8.encode(jsonEncode(content)),
      secretKey: SecretKey(keyBytes),
      nonce: _cipher.newNonce(),
    );
    return VaultEnvelope(
      version: VaultEnvelope.currentVersion,
      nonce: box.nonce,
      cipherText: box.cipherText,
      mac: box.mac.bytes,
    );
  }

  Future<Map<String, Object?>> decryptJson(
    VaultEnvelope envelope,
    List<int> keyBytes,
  ) async {
    _validateKey(keyBytes);
    try {
      final clearText = await _cipher.decrypt(
        SecretBox(
          envelope.cipherText,
          nonce: envelope.nonce,
          mac: Mac(envelope.mac),
        ),
        secretKey: SecretKey(keyBytes),
      );
      final decoded = jsonDecode(utf8.decode(clearText));
      if (decoded is! Map<String, Object?>) {
        throw const VaultFormatException(
          'Vault content must be a JSON object.',
        );
      }
      return decoded;
    } on SecretBoxAuthenticationError {
      throw const VaultIntegrityException();
    } on FormatException {
      throw const VaultFormatException(
        'Vault content is not valid UTF-8 JSON.',
      );
    }
  }

  void _validateKey(List<int> keyBytes) {
    if (keyBytes.length != 32) {
      throw ArgumentError.value(
        keyBytes.length,
        'keyBytes.length',
        'AES-256 requires a 32-byte key.',
      );
    }
  }
}
