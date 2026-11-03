import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';

/// Shared wire format for an encrypted portable backup or selected-record
/// exchange. The unencrypted header contains no clinical records.
class GsEncryptedExchange {
  GsEncryptedExchange._();

  static const format = 'gs-encrypted-exchange-v1';
  static const kdfIterations = 160000;
  static final _cipher = AesGcm.with256bits();
  static final _kdf = Pbkdf2(
    macAlgorithm: Hmac.sha256(),
    iterations: kdfIterations,
    bits: 256,
  );

  static List<int> _random(int count) {
    final random = Random.secure();
    return List.generate(count, (_) => random.nextInt(256));
  }

  static List<int> _aad(String appId, String facilityId, String purpose) =>
      utf8.encode('$format|$appId|$facilityId|$purpose');

  static Future<String> encrypt({
    required String json,
    required String passphrase,
    required String appId,
    required String facilityId,
    required String purpose,
  }) async {
    if (passphrase.trim().length < 12) {
      throw ArgumentError('Use a passphrase of at least 12 characters.');
    }
    if (appId.isEmpty || facilityId.isEmpty ||
        (purpose != 'backup' && purpose != 'share')) {
      throw ArgumentError('A valid app, facility and purpose are required.');
    }
    if (json.length > 50000000) {
      throw ArgumentError('Exchange exceeds the 50 MB safety limit.');
    }
    // Reject unparseable JSON before spending time on key derivation.
    if (jsonDecode(json) is! Map) {
      throw const FormatException('Exchange must contain a JSON object.');
    }
    final salt = _random(16);
    final nonce = _random(12);
    final key = await _kdf.deriveKeyFromPassword(
      password: passphrase,
      nonce: salt,
    );
    final secretBox = await _cipher.encrypt(
      utf8.encode(json),
      secretKey: key,
      nonce: nonce,
      aad: _aad(appId, facilityId, purpose),
    );
    return jsonEncode({
      'format': format,
      'version': 1,
      'app_id': appId,
      'facility_id': facilityId,
      'purpose': purpose,
      'kdf': {
        'name': 'PBKDF2-HMAC-SHA256',
        'iterations': kdfIterations,
        'salt': base64Encode(salt),
      },
      'cipher': {
        'name': 'AES-256-GCM',
        'nonce': base64Encode(nonce),
        'tag': base64Encode(secretBox.mac.bytes),
        'ciphertext': base64Encode(secretBox.cipherText),
      },
    });
  }

  static Future<String> decrypt({
    required String encryptedJson,
    required String passphrase,
    required String expectedAppId,
    required String expectedFacilityId,
  }) async {
    if (encryptedJson.length > 75000000) {
      throw const FormatException('Encrypted exchange exceeds size limit.');
    }
    final envelope = jsonDecode(encryptedJson);
    if (envelope is! Map<String, dynamic> ||
        envelope['format'] != format ||
        envelope['version'] != 1 ||
        envelope['app_id'] != expectedAppId ||
        envelope['facility_id'] != expectedFacilityId) {
      throw const FormatException(
        'This is not a matching encrypted exchange for this app and facility.');
    }
    final purpose = envelope['purpose'];
    if (purpose != 'backup' && purpose != 'share') {
      throw const FormatException('Unsupported exchange purpose.');
    }
    final kdf = envelope['kdf'];
    final cipher = envelope['cipher'];
    if (kdf is! Map || cipher is! Map ||
        kdf['name'] != 'PBKDF2-HMAC-SHA256' ||
        cipher['name'] != 'AES-256-GCM') {
      throw const FormatException('Unsupported encryption parameters.');
    }
    final iterations = kdf['iterations'];
    if (iterations is! int ||
        iterations < kdfIterations || iterations > 500000) {
      throw const FormatException('Unsafe or invalid key derivation cost.');
    }
    final salt = base64Decode(kdf['salt'] as String);
    final nonce = base64Decode(cipher['nonce'] as String);
    final tag = base64Decode(cipher['tag'] as String);
    final ciphertext = base64Decode(cipher['ciphertext'] as String);
    if (salt.length != 16 || nonce.length != 12 || tag.length != 16) {
      throw const FormatException('Invalid encryption salt, nonce or tag.');
    }
    final key = await Pbkdf2(
      macAlgorithm: Hmac.sha256(), iterations: iterations, bits: 256,
    ).deriveKeyFromPassword(password: passphrase, nonce: salt);
    // The authenticated header must match the facility and app: editing
    // either metadata or ciphertext invalidates the authentication tag.
    final clear = await _cipher.decrypt(
      SecretBox(ciphertext, nonce: nonce, mac: Mac(tag)),
      secretKey: key,
      aad: _aad(expectedAppId, expectedFacilityId, purpose as String),
    );
    final json = utf8.decode(clear);
    if (jsonDecode(json) is! Map) {
      throw const FormatException('Decrypted contents are not a JSON object.');
    }
    return json;
  }
}
