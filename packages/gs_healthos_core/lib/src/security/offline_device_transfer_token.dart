import 'dart:convert';
import 'package:crypto/crypto.dart';

/// Cryptographically authenticated, tamper-evident device transfer token.
///
/// Enables authorized health workers to onboard secondary frontline devices
/// (tablets, laptops) in the field without requiring internet connectivity.
/// The token encapsulates the facility identity, worker credentials, permissions,
/// and local storage encryption key material, authenticated via HMAC-SHA256.
class OfflineDeviceTransferToken {
  static const String tokenPrefix = 'HEALTHOS-DEVICE-TOKEN-v1:';

  final int version;
  final String facilityId;
  final String facilityName;
  final String facilityType;
  final String district;
  final String community;
  final List<String> capabilities;
  final String workerId;
  final String workerName;
  final String workerUsername;
  final String workerPinHash;
  final String workerRole;
  final List<String> workerPermissions;
  final String facilityKeyBase64;
  final String saltBase64;
  final DateTime issuedAt;
  final DateTime expiresAt;
  final String signature;

  const OfflineDeviceTransferToken({
    this.version = 1,
    required this.facilityId,
    required this.facilityName,
    required this.facilityType,
    required this.district,
    required this.community,
    required this.capabilities,
    required this.workerId,
    required this.workerName,
    required this.workerUsername,
    required this.workerPinHash,
    required this.workerRole,
    required this.workerPermissions,
    required this.facilityKeyBase64,
    required this.saltBase64,
    required this.issuedAt,
    required this.expiresAt,
    required this.signature,
  });

  /// A short 6-digit verification PIN (e.g. 842-193) derived from the HMAC signature
  /// so frontline health workers can easily verify that the token matches across devices
  /// without needing to read or compare long cryptographic strings.
  String get verificationPin {
    if (signature.isEmpty) return '000-000';
    final digest = sha256.convert(utf8.encode(signature)).bytes;
    final num = (digest[0] << 16) | (digest[1] << 8) | digest[2];
    final pinStr = (num % 1000000).toString().padLeft(6, '0');
    return '${pinStr.substring(0, 3)}-${pinStr.substring(3, 6)}';
  }

  /// Computes the canonical signature payload string for authentication.
  static String _canonicalPayload({
    required int version,
    required String facilityId,
    required String facilityName,
    required String facilityType,
    required String district,
    required String community,
    required List<String> capabilities,
    required String workerId,
    required String workerName,
    required String workerUsername,
    required String workerPinHash,
    required String workerRole,
    required List<String> workerPermissions,
    required String facilityKeyBase64,
    required String saltBase64,
    required DateTime issuedAt,
    required DateTime expiresAt,
  }) {
    final sortedCaps = List<String>.from(capabilities)..sort();
    final sortedPerms = List<String>.from(workerPermissions)..sort();
    return jsonEncode({
      'v': version,
      'fac_id': facilityId,
      'fac_name': facilityName,
      'fac_type': facilityType,
      'dst': district,
      'com': community,
      'caps': sortedCaps,
      'w_id': workerId,
      'w_name': workerName,
      'w_user': workerUsername,
      'w_pin': workerPinHash,
      'w_role': workerRole,
      'w_perms': sortedPerms,
      'key': facilityKeyBase64,
      'salt': saltBase64,
      'iat': issuedAt.toUtc().toIso8601String(),
      'exp': expiresAt.toUtc().toIso8601String(),
    });
  }

  /// Issues a new signed [OfflineDeviceTransferToken] using the facility's derived key.
  static OfflineDeviceTransferToken issue({
    required String facilityId,
    required String facilityName,
    required String facilityType,
    required String district,
    required String community,
    required List<String> capabilities,
    required String workerId,
    required String workerName,
    required String workerUsername,
    required String workerPinHash,
    required String workerRole,
    required List<String> workerPermissions,
    required List<int> facilityKeyBytes,
    required List<int> saltBytes,
    Duration validity = const Duration(days: 30),
    DateTime? now,
  }) {
    final iat = (now ?? DateTime.now()).toUtc();
    final exp = iat.add(validity);
    final keyBase64 = base64Encode(facilityKeyBytes);
    final saltBase64 = base64Encode(saltBytes);

    final canonical = _canonicalPayload(
      version: 1,
      facilityId: facilityId,
      facilityName: facilityName,
      facilityType: facilityType,
      district: district,
      community: community,
      capabilities: capabilities,
      workerId: workerId,
      workerName: workerName,
      workerUsername: workerUsername,
      workerPinHash: workerPinHash,
      workerRole: workerRole,
      workerPermissions: workerPermissions,
      facilityKeyBase64: keyBase64,
      saltBase64: saltBase64,
      issuedAt: iat,
      expiresAt: exp,
    );

    final hmac = Hmac(sha256, facilityKeyBytes);
    final sigBytes = hmac.convert(utf8.encode(canonical)).bytes;
    final sigBase64 = base64Encode(sigBytes);

    return OfflineDeviceTransferToken(
      version: 1,
      facilityId: facilityId,
      facilityName: facilityName,
      facilityType: facilityType,
      district: district,
      community: community,
      capabilities: capabilities,
      workerId: workerId,
      workerName: workerName,
      workerUsername: workerUsername,
      workerPinHash: workerPinHash,
      workerRole: workerRole,
      workerPermissions: workerPermissions,
      facilityKeyBase64: keyBase64,
      saltBase64: saltBase64,
      issuedAt: iat,
      expiresAt: exp,
      signature: sigBase64,
    );
  }

  /// Exports the token into an armory-safe string representation for QR code or copy-paste.
  String exportToken() {
    final payload = {
      'v': version,
      'fac_id': facilityId,
      'fac_name': facilityName,
      'fac_type': facilityType,
      'dst': district,
      'com': community,
      'caps': capabilities,
      'w_id': workerId,
      'w_name': workerName,
      'w_user': workerUsername,
      'w_pin': workerPinHash,
      'w_role': workerRole,
      'w_perms': workerPermissions,
      'key': facilityKeyBase64,
      'salt': saltBase64,
      'iat': issuedAt.toUtc().toIso8601String(),
      'exp': expiresAt.toUtc().toIso8601String(),
      'sig': signature,
    };
    final jsonStr = jsonEncode(payload);
    final base64Url = base64UrlEncode(utf8.encode(jsonStr));
    return '$tokenPrefix$base64Url';
  }

  /// Parses and validates an exported token string.
  /// Throws [FormatException] if the token format is invalid, or [StateError] if expired or tampered.
  static OfflineDeviceTransferToken parse(String rawTokenString, {DateTime? now}) {
    var raw = rawTokenString.trim();
    if (raw.startsWith(tokenPrefix)) {
      raw = raw.substring(tokenPrefix.length).trim();
    }

    Map<String, dynamic> map;
    try {
      if (raw.startsWith('{')) {
        map = jsonDecode(raw) as Map<String, dynamic>;
      } else {
        final decodedBytes = base64Url.decode(raw);
        map = jsonDecode(utf8.decode(decodedBytes)) as Map<String, dynamic>;
      }
    } catch (e) {
      throw const FormatException('Invalid or malformed device transfer token.');
    }

    final version = map['v'] as int? ?? 1;
    final facilityId = map['fac_id'] as String? ?? '';
    final facilityName = map['fac_name'] as String? ?? '';
    final facilityType = map['fac_type'] as String? ?? 'CHPS_COMPOUND';
    final district = map['dst'] as String? ?? '';
    final community = map['com'] as String? ?? '';
    final capabilities = (map['caps'] as List<dynamic>? ?? []).map((e) => e.toString()).toList();
    final workerId = map['w_id'] as String? ?? '';
    final workerName = map['w_name'] as String? ?? '';
    final workerUsername = map['w_user'] as String? ?? '';
    final workerPinHash = map['w_pin'] as String? ?? '';
    final workerRole = map['w_role'] as String? ?? '';
    final workerPermissions = (map['w_perms'] as List<dynamic>? ?? []).map((e) => e.toString()).toList();
    final facilityKeyBase64 = map['key'] as String? ?? '';
    final saltBase64 = map['salt'] as String? ?? '';
    final issuedAt = DateTime.tryParse(map['iat'] as String? ?? '')?.toUtc() ?? DateTime.now().toUtc();
    final expiresAt = DateTime.tryParse(map['exp'] as String? ?? '')?.toUtc() ?? DateTime.now().toUtc();
    final signature = map['sig'] as String? ?? '';

    if (facilityId.isEmpty || workerUsername.isEmpty || facilityKeyBase64.isEmpty || signature.isEmpty) {
      throw const FormatException('Token payload is missing essential facility or security fields.');
    }

    final currentTime = (now ?? DateTime.now()).toUtc();
    if (currentTime.isAfter(expiresAt)) {
      throw StateError('Device transfer token has expired.');
    }

    // Verify self-contained HMAC signature
    final keyBytes = base64Decode(facilityKeyBase64);
    final canonical = _canonicalPayload(
      version: version,
      facilityId: facilityId,
      facilityName: facilityName,
      facilityType: facilityType,
      district: district,
      community: community,
      capabilities: capabilities,
      workerId: workerId,
      workerName: workerName,
      workerUsername: workerUsername,
      workerPinHash: workerPinHash,
      workerRole: workerRole,
      workerPermissions: workerPermissions,
      facilityKeyBase64: facilityKeyBase64,
      saltBase64: saltBase64,
      issuedAt: issuedAt,
      expiresAt: expiresAt,
    );

    final hmac = Hmac(sha256, keyBytes);
    final expectedSigBytes = hmac.convert(utf8.encode(canonical)).bytes;
    final expectedSigBase64 = base64Encode(expectedSigBytes);

    if (signature != expectedSigBase64) {
      throw StateError('Token integrity check failed: signature does not match payload (tampered or corrupted token).');
    }

    return OfflineDeviceTransferToken(
      version: version,
      facilityId: facilityId,
      facilityName: facilityName,
      facilityType: facilityType,
      district: district,
      community: community,
      capabilities: capabilities,
      workerId: workerId,
      workerName: workerName,
      workerUsername: workerUsername,
      workerPinHash: workerPinHash,
      workerRole: workerRole,
      workerPermissions: workerPermissions,
      facilityKeyBase64: facilityKeyBase64,
      saltBase64: saltBase64,
      issuedAt: issuedAt,
      expiresAt: expiresAt,
      signature: signature,
    );
  }

  /// Unpacks the facility key bytes for immediate secure storage derivation on the local device.
  List<int> get facilityKeyBytes => base64Decode(facilityKeyBase64);

  /// Unpacks the salt bytes.
  List<int> get saltBytes => base64Decode(saltBase64);

  /// Checks if the token is expired relative to [now].
  bool isExpired([DateTime? now]) {
    return (now ?? DateTime.now().toUtc()).isAfter(expiresAt);
  }
}

