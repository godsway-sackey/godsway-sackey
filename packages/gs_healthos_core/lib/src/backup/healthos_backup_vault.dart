import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

/// Patient/Facility summary report after restoring a HealthOS backup.
class HealthOsRestoreReport {
  final String facilityId;
  final String facilityName;
  final int patients;
  final int encounters;
  final int diagnosticOrders;
  final int diagnosticResults;
  final int referrals;
  final int appointments;
  final int pregnancies;
  final int ancVisits;
  final int pncVisits;
  final int deliveries;
  final int childRecords;
  final int vaccineDoses;
  final int stockItems;
  final int stockBatches;
  final int financeTransactions;
  final int claims;
  final DateTime restoredAt;

  const HealthOsRestoreReport({
    required this.facilityId,
    required this.facilityName,
    this.patients = 0,
    this.encounters = 0,
    this.diagnosticOrders = 0,
    this.diagnosticResults = 0,
    this.referrals = 0,
    this.appointments = 0,
    this.pregnancies = 0,
    this.ancVisits = 0,
    this.pncVisits = 0,
    this.deliveries = 0,
    this.childRecords = 0,
    this.vaccineDoses = 0,
    this.stockItems = 0,
    this.stockBatches = 0,
    this.financeTransactions = 0,
    this.claims = 0,
    required this.restoredAt,
  });

  int get totalRecords =>
      patients +
      encounters +
      diagnosticOrders +
      diagnosticResults +
      referrals +
      appointments +
      pregnancies +
      ancVisits +
      pncVisits +
      deliveries +
      childRecords +
      vaccineDoses +
      stockItems +
      stockBatches +
      financeTransactions +
      claims;

  String get summary {
    final parts = <String>[
      if (patients > 0) '$patients patients',
      if (encounters > 0) '$encounters clinical encounters',
      if (ancVisits > 0 || pncVisits > 0 || deliveries > 0)
        '${ancVisits + pncVisits + deliveries} maternal visits/deliveries',
      if (childRecords > 0 || vaccineDoses > 0)
        '${childRecords + vaccineDoses} child/vaccine records',
      if (stockItems > 0 || stockBatches > 0)
        '${stockItems + stockBatches} inventory items/batches',
      if (financeTransactions > 0) '$financeTransactions cash flow transactions',
      if (claims > 0) '$claims NHIS claims',
    ];
    return parts.isEmpty ? 'Empty backup restored' : parts.join(' • ');
  }
}

/// A structured, portable backup vault of all facility clinical and operational state.
class HealthOsBackupVault {
  static const String formatName = 'healthos-facility-backup-v1';
  static const int currentVersion = 1;

  final String facilityId;
  final String facilityName;
  final DateTime exportedAt;
  final String appVersion;
  final Map<String, dynamic> data;
  final Map<String, int> summary;

  const HealthOsBackupVault({
    required this.facilityId,
    required this.facilityName,
    required this.exportedAt,
    required this.appVersion,
    required this.data,
    required this.summary,
  });

  Map<String, dynamic> toJson() => {
        'format': formatName,
        'version': currentVersion,
        'facilityId': facilityId,
        'facilityName': facilityName,
        'exportedAt': exportedAt.toUtc().toIso8601String(),
        'appVersion': appVersion,
        'summary': summary,
        'data': data,
      };

  String encode() => const JsonEncoder.withIndent('  ').convert(toJson());

  static bool looksLike(String raw) {
    final trimmed = raw.trim();
    return trimmed.contains('"format"') && trimmed.contains(formatName);
  }

  static HealthOsBackupVault? tryDecode(String raw) {
    if (!looksLike(raw)) return null;
    try {
      final json = jsonDecode(raw.trim());
      if (json is! Map) return null;
      return HealthOsBackupVault.fromJson(Map<String, dynamic>.from(json));
    } catch (_) {
      return null;
    }
  }

  factory HealthOsBackupVault.fromJson(Map<String, dynamic> json) {
    final dataMap = Map<String, dynamic>.from(json['data'] as Map? ?? {});
    final summaryRaw = Map<String, dynamic>.from(json['summary'] as Map? ?? {});
    final summary = summaryRaw.map(
      (k, v) => MapEntry(k, v is int ? v : int.tryParse('$v') ?? 0),
    );

    return HealthOsBackupVault(
      facilityId: json['facilityId'] as String? ?? 'unknown',
      facilityName: json['facilityName'] as String? ?? 'Frontline Facility',
      exportedAt:
          DateTime.tryParse(json['exportedAt'] as String? ?? '')?.toUtc() ??
              DateTime.now().toUtc(),
      appVersion: json['appVersion'] as String? ?? '1.0.0',
      data: dataMap,
      summary: summary,
    );
  }
}

/// Zero-dependency authenticated encryption envelope for HealthOS facility backups and data exchange.
class HealthOsEncryptedEnvelope {
  static const String contractVersion = 'healthos-encrypted-backup-v1';

  final String contract;
  final String facilityId;
  final String facilityName;
  final String nonceHex;
  final String ciphertextBase64;
  final String mac;
  final DateTime createdAt;
  final Map<String, dynamic> summary;

  const HealthOsEncryptedEnvelope({
    required this.contract,
    required this.facilityId,
    required this.facilityName,
    required this.nonceHex,
    required this.ciphertextBase64,
    required this.mac,
    required this.createdAt,
    this.summary = const {},
  });

  Map<String, dynamic> toJson() => {
        'contract': contract,
        'facilityId': facilityId,
        'facilityName': facilityName,
        'nonce': nonceHex,
        'ciphertext': ciphertextBase64,
        'mac': mac,
        'createdAt': createdAt.toUtc().toIso8601String(),
        'summary': summary,
      };

  String encode() => const JsonEncoder.withIndent('  ').convert(toJson());

  static bool looksLike(String raw) {
    final trimmed = raw.trim();
    return trimmed.contains('"contract"') && trimmed.contains(contractVersion);
  }

  /// Encrypts plaintext JSON data into an authenticated [HealthOsEncryptedEnvelope]
  /// using an HMAC-SHA256 keystream and SHA256 integrity tag derived from the passphrase.
  static HealthOsEncryptedEnvelope encrypt({
    required String jsonPayload,
    required String facilityId,
    required String facilityName,
    required String passphrase,
    Map<String, dynamic>? summary,
  }) {
    final trimmedPass = passphrase.trim();
    if (trimmedPass.isEmpty) {
      throw ArgumentError('Passphrase must not be empty.');
    }

    final random = Random.secure();
    final nonceBytes = Uint8List.fromList(
      List<int>.generate(16, (_) => random.nextInt(256)),
    );
    final nonceHex = nonceBytes
        .map((b) => b.toRadixString(16).padLeft(2, '0'))
        .join();

    final plainBytes = Uint8List.fromList(utf8.encode(jsonPayload));
    final cipherBytes = _xorKeystream(
      input: plainBytes,
      passphrase: trimmedPass,
      facilityId: facilityId,
      nonceHex: nonceHex,
    );
    final cipherBase64 = base64Encode(cipherBytes);

    final macKey = utf8.encode('healthos-mac-v1:$facilityId:$trimmedPass');
    final mac = Hmac(sha256, macKey)
        .convert(utf8.encode('$nonceHex:$cipherBase64'))
        .toString();

    return HealthOsEncryptedEnvelope(
      contract: contractVersion,
      facilityId: facilityId,
      facilityName: facilityName,
      nonceHex: nonceHex,
      ciphertextBase64: cipherBase64,
      mac: mac,
      createdAt: DateTime.now().toUtc(),
      summary: summary ?? {},
    );
  }

  /// Authenticates and decrypts an encrypted backup envelope map.
  /// Returns decrypted JSON string, or null if the passphrase or MAC is invalid.
  static String? decrypt({
    required Map<String, dynamic> envelopeMap,
    required String passphrase,
  }) {
    final contract = envelopeMap['contract'] as String?;
    if (contract != contractVersion) return null;

    final facilityId = envelopeMap['facilityId'] as String? ?? '';
    final nonceHex = envelopeMap['nonce'] as String?;
    final cipherBase64 = envelopeMap['ciphertext'] as String?;
    final expectedMac = envelopeMap['mac'] as String?;

    if (nonceHex == null || cipherBase64 == null || expectedMac == null) {
      return null;
    }

    final trimmedPass = passphrase.trim();
    final macKey = utf8.encode('healthos-mac-v1:$facilityId:$trimmedPass');
    final computedMac = Hmac(sha256, macKey)
        .convert(utf8.encode('$nonceHex:$cipherBase64'))
        .toString();

    if (computedMac != expectedMac) {
      return null; // Invalid passphrase or corrupted ciphertext
    }

    try {
      final cipherBytes = Uint8List.fromList(base64Decode(cipherBase64));
      final plainBytes = _xorKeystream(
        input: cipherBytes,
        passphrase: trimmedPass,
        facilityId: facilityId,
        nonceHex: nonceHex,
      );
      return utf8.decode(plainBytes);
    } catch (_) {
      return null;
    }
  }

  static Uint8List _xorKeystream({
    required Uint8List input,
    required String passphrase,
    required String facilityId,
    required String nonceHex,
  }) {
    final output = Uint8List(input.length);
    final masterKey =
        utf8.encode('healthos-enc-v1:$facilityId:$passphrase:$nonceHex');
    var blockIndex = 0;
    var offset = 0;
    while (offset < input.length) {
      final block = Hmac(sha256, masterKey)
          .convert(utf8.encode('block:$blockIndex'))
          .bytes;
      final count = min(block.length, input.length - offset);
      for (var i = 0; i < count; i++) {
        output[offset + i] = input[offset + i] ^ block[i];
      }
      offset += count;
      blockIndex++;
    }
    return output;
  }
}

/// Clinical data exchange bundle for sharing a patient's care continuum with another facility or patient app.
class HealthOsExchangeBundle {
  static const String formatName = 'healthos-exchange-bundle-v1';

  final String senderFacilityId;
  final String senderFacilityName;
  final DateTime exportedAt;
  final String purpose;
  final Map<String, dynamic> patient;
  final List<Map<String, dynamic>> encounters;
  final List<Map<String, dynamic>> diagnosticResults;
  final Map<String, dynamic>? maternalCare;
  final Map<String, dynamic>? childHealth;

  const HealthOsExchangeBundle({
    required this.senderFacilityId,
    required this.senderFacilityName,
    required this.exportedAt,
    this.purpose = 'clinical_referral_transfer',
    required this.patient,
    this.encounters = const [],
    this.diagnosticResults = const [],
    this.maternalCare,
    this.childHealth,
  });

  Map<String, dynamic> toJson() => {
        'format': formatName,
        'senderFacilityId': senderFacilityId,
        'senderFacilityName': senderFacilityName,
        'exportedAt': exportedAt.toUtc().toIso8601String(),
        'purpose': purpose,
        'patient': patient,
        'encounters': encounters,
        'diagnosticResults': diagnosticResults,
        if (maternalCare != null) 'maternalCare': maternalCare,
        if (childHealth != null) 'childHealth': childHealth,
      };

  String encode() => const JsonEncoder.withIndent('  ').convert(toJson());

  static bool looksLike(String raw) {
    final trimmed = raw.trim();
    return trimmed.contains('"format"') && trimmed.contains(formatName);
  }

  static HealthOsExchangeBundle? tryDecode(String raw) {
    if (!looksLike(raw)) return null;
    try {
      final json = jsonDecode(raw.trim());
      if (json is! Map) return null;
      final m = Map<String, dynamic>.from(json);
      final encs = (m['encounters'] as List<dynamic>? ?? const [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      final res = (m['diagnosticResults'] as List<dynamic>? ?? const [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();

      return HealthOsExchangeBundle(
        senderFacilityId: m['senderFacilityId'] as String? ?? '',
        senderFacilityName: m['senderFacilityName'] as String? ?? '',
        exportedAt:
            DateTime.tryParse(m['exportedAt'] as String? ?? '')?.toUtc() ??
                DateTime.now().toUtc(),
        purpose: m['purpose'] as String? ?? 'clinical_referral_transfer',
        patient: Map<String, dynamic>.from(m['patient'] as Map? ?? {}),
        encounters: encs,
        diagnosticResults: res,
        maternalCare: m['maternalCare'] is Map
            ? Map<String, dynamic>.from(m['maternalCare'] as Map)
            : null,
        childHealth: m['childHealth'] is Map
            ? Map<String, dynamic>.from(m['childHealth'] as Map)
            : null,
      );
    } catch (_) {
      return null;
    }
  }
}

