import 'dart:convert';
import 'package:gs_storage/gs_storage.dart';

class GsBackupInspectionResult {
  const GsBackupInspectionResult({
    required this.isValid,
    this.error,
    this.appId,
    this.schemaVersion = 1,
    this.createdAt,
    this.summaryCounts = const {},
    this.payload,
    this.isEncrypted = false,
    this.requiresPassphrase = false,
  });

  final bool isValid;
  final String? error;
  final String? appId;
  final int schemaVersion;
  final DateTime? createdAt;
  final Map<String, int> summaryCounts;
  final Map<String, dynamic>? payload;
  final bool isEncrypted;
  final bool requiresPassphrase;
}

class GsBackupService {
  const GsBackupService();

  static const Map<String, Set<String>> _appAliases = {
    'church': {'church', 'gs-church', 'openchurch'},
    'store': {'store', 'gs-store', 'openshop'},
    'extract': {'extract', 'gs-extract'},
    'wealth': {'wealth', 'gs-wealth'},
    'emr': {'emr', 'gs-emr'},
    'qualicode': {'qualicode', 'gs-qualicode'},
  };

  static bool isCompatibleAppId(String actual, String expected) {
    final a = actual.trim().toLowerCase();
    final e = expected.trim().toLowerCase();
    if (a == e) return true;
    for (final group in _appAliases.values) {
      if (group.contains(a) && group.contains(e)) return true;
    }
    return false;
  }

  /// Creates an AES-256-GCM passphrase-encrypted, SHA-256 authenticated backup archive (v2).
  static Future<String> createEncryptedBackupArchive({
    required String appId,
    required Map<String, dynamic> data,
    required String passphrase,
    int schemaVersion = 2,
    String appVersion = '1.1.0',
    Map<String, int> summaryCounts = const {},
    int pbkdf2Iterations = GsVaultCrypto.defaultIterations,
  }) async {
    final cleanPassphrase = passphrase.trim();
    if (cleanPassphrase.length < 8) {
      throw ArgumentError(
        'Backup encryption passphrase must be at least 8 characters.',
      );
    }
    final canonicalJson = jsonEncode(data);
    final sha256 = GsVaultCrypto.sha256Hex(canonicalJson);
    final aad = utf8.encode('$appId:v$schemaVersion');
    final envelope = await GsVaultCrypto.encryptJsonWithPassphrase(
      {
        'appId': appId,
        'schemaVersion': schemaVersion,
        'sha256': sha256,
        'data': data,
      },
      cleanPassphrase,
      iterations: pbkdf2Iterations,
      aad: aad,
    );

    final archive = {
      'gsBackupHeader': {
        'appId': appId,
        'schemaVersion': schemaVersion,
        'appVersion': appVersion,
        'createdAt': DateTime.now().toUtc().toIso8601String(),
        'encrypted': true,
        'cipher': 'AES-256-GCM',
        'kdf': 'PBKDF2-HMAC-SHA256',
        'checksumSha256': sha256,
        'summaryCounts': summaryCounts,
      },
      'encryptedData': envelope,
    };

    return const JsonEncoder.withIndent('  ').convert(archive);
  }

  /// Creates a schema-versioned JSON backup archive (v1 backward-compatible synchronous format).
  static String createBackupArchive({
    required String appId,
    required Map<String, dynamic> data,
    int schemaVersion = 1,
    String appVersion = '1.0.0',
    Map<String, int> summaryCounts = const {},
  }) {
    final payloadJson = jsonEncode(data);
    final checksum = _computeSimpleHash(payloadJson);
    final sha256 = GsVaultCrypto.sha256Hex(payloadJson);

    final archive = {
      'gsBackupHeader': {
        'appId': appId,
        'schemaVersion': schemaVersion,
        'appVersion': appVersion,
        'createdAt': DateTime.now().toIso8601String(),
        'encrypted': false,
        'checksum': checksum,
        'checksumSha256': sha256,
        'summaryCounts': summaryCounts,
      },
      'data': data,
    };

    return const JsonEncoder.withIndent('  ').convert(archive);
  }

  /// Asynchronously inspects and decrypts (when `encrypted: true`) a backup archive.
  static Future<GsBackupInspectionResult> preflightInspectAsync({
    required String backupJsonString,
    required String expectedAppId,
    String? passphrase,
  }) async {
    try {
      final decoded = jsonDecode(backupJsonString);
      if (decoded is! Map<String, dynamic>) {
        return const GsBackupInspectionResult(
          isValid: false,
          error: 'Backup file is not a valid Godsway Sackey archive structure.',
        );
      }
      final header = decoded['gsBackupHeader'];
      if (header is! Map<String, dynamic>) {
        return const GsBackupInspectionResult(
          isValid: false,
          error: 'Missing gsBackupHeader in archive.',
        );
      }
      final appId = header['appId'] as String?;
      if (appId == null || !isCompatibleAppId(appId, expectedAppId)) {
        return GsBackupInspectionResult(
          isValid: false,
          error:
              'Backup application mismatch: expected "$expectedAppId" but found "${appId ?? 'unknown'}".',
        );
      }

      final isEncrypted = (header['encrypted'] as bool?) ?? false;
      if (!isEncrypted) {
        return preflightInspect(
          backupJsonString: backupJsonString,
          expectedAppId: expectedAppId,
        );
      }

      final cleanPassphrase = passphrase?.trim() ?? '';
      if (cleanPassphrase.isEmpty) {
        return GsBackupInspectionResult(
          isValid: false,
          appId: appId,
          isEncrypted: true,
          requiresPassphrase: true,
          error:
              'This backup is AES-256-GCM encrypted. Enter the backup passphrase to unlock and validate.',
        );
      }

      final envelopeRaw = decoded['encryptedData'];
      if (envelopeRaw is! Map) {
        return const GsBackupInspectionResult(
          isValid: false,
          isEncrypted: true,
          error: 'Encrypted backup is missing its encryptedData envelope.',
        );
      }

      final schemaVersion = (header['schemaVersion'] as int?) ?? 2;
      final aad = utf8.encode('$appId:v$schemaVersion');
      final decrypted = await GsVaultCrypto.decryptJsonWithPassphrase(
        Map<String, dynamic>.from(envelopeRaw),
        cleanPassphrase,
        aad: aad,
      );

      final innerDataRaw = decrypted['data'];
      if (innerDataRaw is! Map) {
        return const GsBackupInspectionResult(
          isValid: false,
          isEncrypted: true,
          error: 'Decrypted archive payload is missing data records.',
        );
      }
      final innerData = Map<String, dynamic>.from(innerDataRaw);
      final expectedSha =
          (decrypted['sha256'] as String?) ?? (header['checksumSha256'] as String?);
      if (expectedSha != null &&
          expectedSha != GsVaultCrypto.sha256Hex(jsonEncode(innerData))) {
        return const GsBackupInspectionResult(
          isValid: false,
          isEncrypted: true,
          error: 'SHA-256 integrity check failed after decryption.',
        );
      }

      final createdAtStr = header['createdAt'] as String?;
      final createdAt =
          createdAtStr != null ? DateTime.tryParse(createdAtStr) : null;
      return GsBackupInspectionResult(
        isValid: true,
        isEncrypted: true,
        appId: appId,
        schemaVersion: schemaVersion,
        createdAt: createdAt,
        summaryCounts: _extractSummaryCounts(header['summaryCounts']),
        payload: innerData,
      );
    } on GsVaultDecryptionException {
      return const GsBackupInspectionResult(
        isValid: false,
        isEncrypted: true,
        requiresPassphrase: true,
        error:
            'Decryption failed. Check your backup passphrase or verify the file was not modified.',
      );
    } catch (e) {
      return GsBackupInspectionResult(
        isValid: false,
        error: 'Failed to parse backup: $e',
      );
    }
  }

  /// Synchronously inspects and validates an unencrypted v1 backup string before applying it.
  static GsBackupInspectionResult preflightInspect({
    required String backupJsonString,
    required String expectedAppId,
  }) {
    try {
      final decoded = jsonDecode(backupJsonString);
      if (decoded is! Map<String, dynamic>) {
        return const GsBackupInspectionResult(
          isValid: false,
          error: 'Backup file is not a valid archive structure',
        );
      }

      final header = decoded['gsBackupHeader'];
      if (header is! Map<String, dynamic>) {
        return const GsBackupInspectionResult(
          isValid: false,
          error: 'Missing backup header',
        );
      }

      final appId = header['appId'] as String?;
      if (appId == null || !isCompatibleAppId(appId, expectedAppId)) {
        return GsBackupInspectionResult(
          isValid: false,
          error:
              'Backup application identity mismatch: expected "$expectedAppId" but found "${appId ?? 'unknown'}"',
        );
      }

      if ((header['encrypted'] as bool?) == true) {
        return GsBackupInspectionResult(
          isValid: false,
          appId: appId,
          isEncrypted: true,
          requiresPassphrase: true,
          error:
              'Encrypted backup requires passphrase verification via preflightInspectAsync.',
        );
      }

      final schemaVersion = (header['schemaVersion'] as int?) ?? 1;
      final createdAtStr = header['createdAt'] as String?;
      final createdAt =
          createdAtStr != null ? DateTime.tryParse(createdAtStr) : null;

      final data = decoded['data'];
      if (data is! Map<String, dynamic>) {
        return const GsBackupInspectionResult(
          isValid: false,
          error: 'Missing or corrupt data section in backup',
        );
      }

      final canonical = jsonEncode(data);
      final expectedSha = header['checksumSha256'] as String?;
      if (expectedSha != null &&
          expectedSha != GsVaultCrypto.sha256Hex(canonical)) {
        return const GsBackupInspectionResult(
          isValid: false,
          error:
              'SHA-256 checksum integrity check failed. Archive may be damaged or tampered with.',
        );
      }

      final expectedChecksum = header['checksum'] as String?;
      final actualChecksum = _computeSimpleHash(canonical);
      if (expectedChecksum != null && expectedChecksum != actualChecksum) {
        return const GsBackupInspectionResult(
          isValid: false,
          error:
              'Checksum integrity check failed. Archive may be damaged or tampered with.',
        );
      }

      return GsBackupInspectionResult(
        isValid: true,
        appId: appId,
        schemaVersion: schemaVersion,
        createdAt: createdAt,
        summaryCounts: _extractSummaryCounts(header['summaryCounts']),
        payload: data,
      );
    } catch (e) {
      return GsBackupInspectionResult(
        isValid: false,
        error: 'Failed to parse backup: $e',
      );
    }
  }

  static Map<String, int> _extractSummaryCounts(Object? rawSummary) {
    final summaryMap = <String, int>{};
    if (rawSummary is Map) {
      for (final entry in rawSummary.entries) {
        final v = entry.value;
        if (v is num) {
          summaryMap[entry.key.toString()] = v.toInt();
        }
      }
    }
    return summaryMap;
  }

  static String _computeSimpleHash(String input) {
    var hash = 5381;
    for (int i = 0; i < input.length; i++) {
      hash = ((hash << 5) + hash + input.codeUnitAt(i)) & 0x7FFFFFFF;
    }
    return hash.toRadixString(16).padLeft(8, '0');
  }
}

// Backward compatibility aliases
typedef SoosBackupService = GsBackupService;
typedef SoosBackupInspectionResult = GsBackupInspectionResult;
typedef gsBackupService = GsBackupService;
typedef gsBackupInspectionResult = GsBackupInspectionResult;
