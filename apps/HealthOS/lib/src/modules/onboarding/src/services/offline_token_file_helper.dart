import 'dart:convert';
import 'package:health_centre_app/gs_healthos_core.dart';

import 'offline_token_file_helper_stub.dart'
    if (dart.library.js_interop) 'offline_token_file_helper_web.dart'
    as platform;

export 'offline_token_file_helper_stub.dart'
    show
        PickedTokenFile,
        TokenFileWriteResult,
        TokenFileWriteStatus,
        TokenFileWriteOverride,
        tokenFileWriteOverrideForTest;

/// Represents an encrypted offline access token bundle generated for a user
/// after facility setup or first access on a device.
///
/// The user keeps this encrypted `.healthos` file safe and uploads it on a new
/// device when offline to restore their credentials, facility configuration,
/// and local workstation data.
class OfflineTokenFileBundle {
  static const String contractVersion = 'healthos-device-entitlement-v2';

  final String deviceToken;
  final String facilityId;
  final String facilityCode;
  final String facilityName;
  final String username;

  /// Given out-of-band to the receiving device. It is never written into the
  /// entitlement file or embedded in the application.
  final String recipientDeviceSecret;
  final String? passwordHash;
  final Map<String, dynamic>? facilityJson;
  final Map<String, dynamic>? staffJson;
  final Map<String, dynamic>? storeSnapshot;
  final DateTime createdAt;

  const OfflineTokenFileBundle({
    required this.deviceToken,
    required this.facilityId,
    required this.facilityCode,
    required this.facilityName,
    required this.username,
    required this.recipientDeviceSecret,
    this.passwordHash,
    this.facilityJson,
    this.staffJson,
    this.storeSnapshot,
    required this.createdAt,
  });

  /// Parses the inner cryptographically signed [OfflineDeviceTransferToken].
  OfflineDeviceTransferToken get parsedToken =>
      OfflineDeviceTransferToken.parse(deviceToken);

  /// Clean filename for saving the encrypted token to the user's device.
  String get suggestedFilename {
    final cleanCode = facilityCode
        .trim()
        .replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '-')
        .toLowerCase();
    final cleanUser = username
        .trim()
        .replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '-')
        .toLowerCase();
    return 'healthos-offline-token-$cleanCode-$cleanUser.healthos';
  }

  Map<String, dynamic> _toInnerPayload() => {
        'deviceToken': deviceToken,
        'facilityId': facilityId,
        'facilityCode': facilityCode,
        'facilityName': facilityName,
        'username': username,
        if (passwordHash != null) 'passwordHash': passwordHash,
        if (facilityJson != null) 'facility': facilityJson,
        if (staffJson != null) 'staff': staffJson,
        'createdAt': createdAt.toUtc().toIso8601String(),
      };

  /// Encrypts one recipient's entitlement. A staff invitation is never a
  /// transferable clinical-store snapshot.
  String encryptToFileContent() {
    if (recipientDeviceSecret.trim().length < 12) {
      throw StateError(
        'A recipient device secret of at least 12 characters is required before exporting an entitlement.',
      );
    }
    final innerJson = jsonEncode(_toInnerPayload());
    final envelope = HealthOsEncryptedEnvelope.encrypt(
      jsonPayload: innerJson,
      facilityId: facilityId,
      facilityName: facilityName,
      passphrase: recipientDeviceSecret,
      summary: {
        'facilityCode': facilityCode,
        'username': username,
      },
    );
    final map = envelope.toJson();
    map['contract'] = contractVersion;
    map['facilityCode'] = facilityCode;
    map['username'] = username;
    return const JsonEncoder.withIndent('  ').convert(map);
  }

  /// Decrypts and validates an uploaded `.healthos` encrypted token file.
  static OfflineTokenFileBundle decryptFromFileContent(
    String rawContent, {
    required String recipientDeviceSecret,
  }) {
    final trimmed = rawContent.trim();
    if (trimmed.isEmpty) {
      throw const FormatException('The selected token file is empty.');
    }

    Map<String, dynamic> outer;
    try {
      outer = Map<String, dynamic>.from(jsonDecode(trimmed) as Map);
    } catch (_) {
      throw const FormatException(
        'Invalid file format. Please upload a valid encrypted HealthOS token file (.healthos).',
      );
    }

    final contract = outer['contract'] as String? ?? '';
    if (contract != contractVersion) {
      throw const FormatException(
        'Unrecognized token file contract. Please upload an encrypted HealthOS token file (.healthos).',
      );
    }

    final normalizedEnvelope = Map<String, dynamic>.from(outer)
      ..['contract'] = HealthOsEncryptedEnvelope.contractVersion;
    final decryptedJson = HealthOsEncryptedEnvelope.decrypt(
      envelopeMap: normalizedEnvelope,
      passphrase: recipientDeviceSecret,
    );
    if (decryptedJson == null) {
      throw StateError(
        'Encrypted token file integrity check failed. The file may be corrupted or tampered with.',
      );
    }

    final inner = Map<String, dynamic>.from(jsonDecode(decryptedJson) as Map);
    final deviceToken = inner['deviceToken'] as String? ?? '';
    // Validate inner cryptographic device token
    final parsed = OfflineDeviceTransferToken.parse(deviceToken);

    return OfflineTokenFileBundle(
      deviceToken: deviceToken,
      facilityId: inner['facilityId'] as String? ?? parsed.facilityId,
      facilityCode: inner['facilityCode'] as String? ?? parsed.facilityId,
      facilityName: inner['facilityName'] as String? ?? parsed.facilityName,
      username: inner['username'] as String? ?? parsed.workerUsername,
      recipientDeviceSecret: recipientDeviceSecret,
      passwordHash: inner['passwordHash'] as String?,
      facilityJson: inner['facility'] is Map
          ? Map<String, dynamic>.from(inner['facility'] as Map)
          : null,
      staffJson: inner['staff'] is Map
          ? Map<String, dynamic>.from(inner['staff'] as Map)
          : null,
      createdAt:
          DateTime.tryParse(inner['createdAt'] as String? ?? '')?.toUtc() ??
              parsed.issuedAt,
    );
  }
}

/// Cross-platform helper for automatically downloading and uploading encrypted
/// `.healthos` offline access token files.
abstract final class OfflineTokenFileHelper {
  static platform.PickedTokenFile? get mockPickedFileForTest =>
      platform.mockPickedTokenFileForTest;

  static set mockPickedFileForTest(platform.PickedTokenFile? value) {
    platform.mockPickedTokenFileForTest = value;
  }

  /// Writes [bundle] only after the native platform has accepted a destination.
  /// Callers must distinguish cancellation, a verified path, and a share-sheet handoff.
  static Future<platform.TokenFileWriteResult> downloadBundle(
      OfflineTokenFileBundle bundle) async {
    final encryptedContent = bundle.encryptToFileContent();
    return platform.platformDownloadTokenFile(
      filename: bundle.suggestedFilename,
      content: encryptedContent,
    );
  }

  /// Raw transport for the new independently signed staff-only access file.
  /// Encryption and issuer verification happen in OfflineStaffAccessService,
  /// never in the legacy self-contained HMAC token parser.
  static Future<platform.TokenFileWriteResult> downloadEncryptedText({
    required String filename,
    required String content,
  }) => platform.platformDownloadTokenFile(
    filename: filename,
    content: content,
  );

  static Future<platform.PickedTokenFile?> pickEncryptedText() =>
      platform.platformPickTokenFile();

  /// Opens the system file picker for the user to upload an encrypted `.healthos` token file,
  /// then decrypts and verifies it. Returns `null` if the user cancels the file dialog.
  static Future<OfflineTokenFileBundle?> pickAndDecryptBundle({
    required String recipientDeviceSecret,
  }) async {
    final picked = await platform.platformPickTokenFile();
    if (picked == null) return null;
    return OfflineTokenFileBundle.decryptFromFileContent(
      picked.content,
      recipientDeviceSecret: recipientDeviceSecret,
    );
  }
}
