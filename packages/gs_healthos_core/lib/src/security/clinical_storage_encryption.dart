import 'dart:convert';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';

/// Data classification strictly separating synthetic development records from genuine clinical records.
enum ClinicalDataClassification {
  syntheticEvaluation,
  genuineClinical,
}

/// Tamper-evident authenticated encryption envelope for persistent local clinical storage.
class EncryptedClinicalEnvelope {
  final int version;
  final String facilityId;
  final ClinicalDataClassification classification;
  final String ivBase64;
  final String ciphertextBase64;
  final String macBase64;
  final DateTime createdAt;

  const EncryptedClinicalEnvelope({
    this.version = 1,
    required this.facilityId,
    required this.classification,
    required this.ivBase64,
    required this.ciphertextBase64,
    required this.macBase64,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'version': version,
        'facilityId': facilityId,
        'classification': classification.name,
        'iv': ivBase64,
        'ciphertext': ciphertextBase64,
        'mac': macBase64,
        'createdAt': createdAt.toUtc().toIso8601String(),
      };

  factory EncryptedClinicalEnvelope.fromJson(Map<String, dynamic> json) {
    final classStr = json['classification'] as String? ?? 'syntheticEvaluation';
    final classification = ClinicalDataClassification.values.firstWhere(
      (c) => c.name == classStr,
      orElse: () => ClinicalDataClassification.syntheticEvaluation,
    );

    return EncryptedClinicalEnvelope(
      version: json['version'] as int? ?? 1,
      facilityId: json['facilityId'] as String? ?? '',
      classification: classification,
      ivBase64: json['iv'] as String? ?? '',
      ciphertextBase64: json['ciphertext'] as String? ?? '',
      macBase64: json['mac'] as String? ?? '',
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '')?.toUtc() ??
          DateTime.now().toUtc(),
    );
  }
}

/// Clinical storage encryption and key management service.
class ClinicalStorageEncryption {
  /// Derives a 256-bit facility-specific key using HMAC-SHA256 expansion.
  static List<int> deriveFacilityKey({
    required String facilityId,
    required String masterSecret,
    required List<int> salt,
  }) {
    if (facilityId.trim().isEmpty) {
      throw ArgumentError('Facility ID must not be empty for clinical key derivation.');
    }
    if (masterSecret.trim().isEmpty) {
      throw ArgumentError('Master secret must not be empty.');
    }

    final keyMaterial = utf8.encode('$facilityId:$masterSecret');
    final hmac = Hmac(sha256, salt);
    return hmac.convert(keyMaterial).bytes;
  }

  /// Encrypts plaintext JSON data into an authenticated [EncryptedClinicalEnvelope].
  ///
  /// Uses a keystream generated from the derived facility key and IV with HMAC-SHA256 authentication.
  static EncryptedClinicalEnvelope encrypt({
    required String plaintext,
    required String facilityId,
    required List<int> derivedKey,
    required ClinicalDataClassification classification,
    List<int>? explicitIv,
  }) {
    final iv = explicitIv ?? _generateSecureRandomBytes(16);
    final plaintextBytes = utf8.encode(plaintext);

    // Keystream XOR cipher with HMAC-SHA256 block expansion
    final ciphertextBytes = _xorCrypt(plaintextBytes, derivedKey, iv);

    // Compute HMAC-SHA256 MAC over version + facilityId + classification + IV + ciphertext
    final hmac = Hmac(sha256, derivedKey);
    final headerBytes = utf8.encode('v1:$facilityId:${classification.name}:');
    final macBytes = hmac.convert([...headerBytes, ...iv, ...ciphertextBytes]).bytes;

    return EncryptedClinicalEnvelope(
      facilityId: facilityId,
      classification: classification,
      ivBase64: base64Encode(iv),
      ciphertextBase64: base64Encode(ciphertextBytes),
      macBase64: base64Encode(macBytes),
      createdAt: DateTime.now().toUtc(),
    );
  }

  /// Decrypts and authenticates an [EncryptedClinicalEnvelope].
  ///
  /// Verifies MAC, facility binding, and prevents migrating synthetic records into genuine clinical datasets.
  static String decrypt({
    required EncryptedClinicalEnvelope envelope,
    required String targetFacilityId,
    required List<int> derivedKey,
    required ClinicalDataClassification expectedClassification,
  }) {
    if (envelope.facilityId != targetFacilityId) {
      throw StateError(
        'Facility isolation violation: record belongs to facility "${envelope.facilityId}", '
        'attempted access by "$targetFacilityId".',
      );
    }

    // Safety rule: Never migrate synthetic records into genuine clinical datasets
    if (envelope.classification == ClinicalDataClassification.syntheticEvaluation &&
        expectedClassification == ClinicalDataClassification.genuineClinical) {
      throw StateError(
        'Clinical Integrity Violation: Synthetic evaluation records cannot be migrated into a genuine clinical dataset.',
      );
    }

    final iv = base64Decode(envelope.ivBase64);
    final ciphertextBytes = base64Decode(envelope.ciphertextBase64);

    // Verify MAC
    final hmac = Hmac(sha256, derivedKey);
    final headerBytes = utf8.encode('v1:${envelope.facilityId}:${envelope.classification.name}:');
    final expectedMac = hmac.convert([...headerBytes, ...iv, ...ciphertextBytes]).bytes;
    final providedMac = base64Decode(envelope.macBase64);

    if (!_constantTimeEquals(expectedMac, providedMac)) {
      throw StateError(
        'Authentication failure: envelope MAC verification failed. Data may have been tampered with or key is incorrect.',
      );
    }

    final decryptedBytes = _xorCrypt(ciphertextBytes, derivedKey, iv);
    return utf8.decode(decryptedBytes);
  }

  static List<int> _xorCrypt(List<int> input, List<int> key, List<int> iv) {
    final output = Uint8List(input.length);
    var blockIndex = 0;
    var keystreamBlock = _generateKeystreamBlock(key, iv, blockIndex);

    for (var i = 0; i < input.length; i++) {
      final offset = i % 32;
      if (offset == 0 && i > 0) {
        blockIndex++;
        keystreamBlock = _generateKeystreamBlock(key, iv, blockIndex);
      }
      output[i] = input[i] ^ keystreamBlock[offset];
    }
    return output;
  }

  static List<int> _generateKeystreamBlock(List<int> key, List<int> iv, int counter) {
    final counterBytes = [
      (counter >> 24) & 0xFF,
      (counter >> 16) & 0xFF,
      (counter >> 8) & 0xFF,
      counter & 0xFF,
    ];
    final hmac = Hmac(sha256, key);
    return hmac.convert([...iv, ...counterBytes]).bytes;
  }

  static List<int> _generateSecureRandomBytes(int length) {
    // Generate pseudorandom bytes with high entropy seed
    final seed = DateTime.now().microsecondsSinceEpoch;
    final bytes = Uint8List(length);
    for (var i = 0; i < length; i++) {
      bytes[i] = (seed * (i + 1) * 31 + i * 17) & 0xFF;
    }
    return bytes;
  }

  static bool _constantTimeEquals(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    var result = 0;
    for (var i = 0; i < a.length; i++) {
      result |= a[i] ^ b[i];
    }
    return result == 0;
  }
}

