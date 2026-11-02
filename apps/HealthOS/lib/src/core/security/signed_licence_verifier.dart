import 'dart:convert';

import 'dart:typed_data';

import 'package:pointycastle/export.dart' as pc;

/// A verified software entitlement. Only ES256 signature validation and
/// facility/app binding may construct an accepted entitlement.
class VerifiedHealthOsLicence {
  const VerifiedHealthOsLicence({
    required this.facilityId,
    required this.organisationId,
    required this.status,
    required this.expiresAt,
    required this.graceUntil,
    required this.issuedAt,
    required this.keyId,
    required this.applications,
    this.entitlements = const {},
  });

  final String facilityId;
  final String organisationId;
  final String status;
  final DateTime? expiresAt;
  final DateTime? graceUntil;
  final DateTime issuedAt;
  final String keyId;
  final Set<String> applications;
  final Map<String, dynamic> entitlements;

  /// Permanent Community clinical access is independent of optional
  /// 30-day module trials. Legacy time-limited licences remain compatible.
  bool canWriteAt(DateTime when) {
    final now = when.toUtc();
    if (status == 'suspended' || status == 'expired') return false;
    if (entitlements['plan'] == 'community' && status == 'active' &&
        expiresAt == null) return true;
    final expires = expiresAt;
    if (expires == null) return false;
    if (now.isBefore(expires)) {
      return status == 'trial' || status == 'active' || status == 'grace';
    }
    return graceUntil != null &&
        now.isBefore(graceUntil!) &&
        (status == 'trial' || status == 'active' || status == 'grace');
  }

  /// Only optional modules require a paid grant or unexpired evaluation.
  /// The module names and dates are bound by the server signature.
  bool canUsePremiumModuleAt(String module, DateTime when) {
    if (!canWriteAt(when)) return false;
    const premium = {
      'hts', 'tb_screening', 'health_promotion', 'standard_registers',
      'standard_reports', 'nhis_billing', 'advanced_finance',
      'cloud_backup', 'advanced_analytics', 'advanced_inventory',
      'custom_reporting',
    };
    if (!premium.contains(module)) return false;
    final paid = entitlements['premium_modules'];
    if (paid is List && paid.contains(module)) return true;
    final trial = entitlements['premium_trial'];
    if (trial is! Map) return false;
    const legacyTrialModules = {
      'advanced_analytics', 'advanced_inventory', 'custom_reporting',
    };
    if (!legacyTrialModules.contains(module) ||
        trial['modules'] is! List ||
        !(trial['modules'] as List).contains(module)) return false;
    final start = DateTime.tryParse(trial['started_at']?.toString() ?? '');
    final end = DateTime.tryParse(trial['ends_at']?.toString() ?? '');
    if (start == null || end == null) return false;
    const maxDuration = Duration(days: 30);
    final span = end.toUtc().difference(start.toUtc());
    if (span <= Duration.zero || span > maxDuration) return false;
    final utc = when.toUtc();
    return !utc.isBefore(start.toUtc()) && utc.isBefore(end.toUtc());
  }

  bool get isSuspended => status == 'suspended';
}

class HealthOsLicenceException implements Exception {
  const HealthOsLicenceException(this.code);
  final String code;
  @override
  String toString() => code;
}

/// Verifies the EXACT Cloudflare-issued ES256 signed licence. The Worker
/// signs the ASCII base64url payload using WebCrypto ECDSA P-256/SHA-256;
/// WebCrypto encodes the signature as 64 raw P1363 bytes (r || s).
///
/// The trusted verification public key must be provisioned with the signed
/// native application, NEVER accepted from the downloaded licence itself.
class SignedHealthOsLicenceVerifier {
  const SignedHealthOsLicenceVerifier(this.trustedJwk);

  final Map<String, dynamic> trustedJwk;

  static List<int> _base64UrlBytes(String value) {
    if (value.isEmpty || !RegExp(r'^[A-Za-z0-9_-]+$').hasMatch(value)) {
      throw const HealthOsLicenceException('invalid_licence_encoding');
    }
    try {
      return base64Url.decode(base64Url.normalize(value));
    } catch (_) {
      throw const HealthOsLicenceException('invalid_licence_encoding');
    }
  }

  static BigInt _bigEndianInt(List<int> bytes) {
    var result = BigInt.zero;
    for (final b in bytes) {
      result = (result << 8) | BigInt.from(b);
    }
    return result;
  }

  static DateTime _date(Object? value, String field) {
    if (value is! String) {
      throw HealthOsLicenceException('invalid_licence_$field');
    }
    final d = DateTime.tryParse(value);
    if (d == null || !value.endsWith('Z')) {
      throw HealthOsLicenceException('invalid_licence_$field');
    }
    return d.toUtc();
  }

  Future<VerifiedHealthOsLicence> verify({
    required Object? signedLicence,
    required String expectedFacilityId,
    String? expectedOrganisationId,
    String expectedApplication = 'emr',
  }) async {
    if (signedLicence is! Map) {
      throw const HealthOsLicenceException('missing_signed_licence');
    }
    final signed = Map<String, dynamic>.from(signedLicence);
    if (signed['alg'] != 'ES256' ||
        signed['kid'] is! String ||
        signed['payload'] is! String ||
        signed['signature'] is! String) {
      throw const HealthOsLicenceException('invalid_licence_envelope');
    }
    if (trustedJwk['kty'] != 'EC' || trustedJwk['crv'] != 'P-256' ||
        trustedJwk['x'] is! String || trustedJwk['y'] is! String ||
        trustedJwk['kid'] != signed['kid']) {
      throw const HealthOsLicenceException('unknown_licence_signing_key');
    }
    final x = _base64UrlBytes(trustedJwk['x'] as String);
    final y = _base64UrlBytes(trustedJwk['y'] as String);
    final signatureBytes = _base64UrlBytes(signed['signature'] as String);
    if (x.length != 32 || y.length != 32 || signatureBytes.length != 64) {
      throw const HealthOsLicenceException('invalid_licence_key_or_signature');
    }

    final payload = signed['payload'] as String;
    final bool valid;
    try {
      // Decode the strict P-256 uncompressed public key. Verification uses a
      // SHA-256 ECDSA digest over the ASCII base64url payload exactly as the
      // Cloudflare Worker signs it. WebCrypto emits IEEE P1363 r||s (64 bytes).
      final parameters = pc.ECDomainParameters('secp256r1');
      final rawPoint = Uint8List.fromList([4, ...x, ...y]);
      final point = parameters.curve.decodePoint(rawPoint);
      if (point == null) {
        throw const HealthOsLicenceException('invalid_licence_key');
      }
      final publicKey = pc.ECPublicKey(point, parameters);
      final signer = pc.ECDSASigner(pc.SHA256Digest())
        ..init(false, pc.PublicKeyParameter<pc.ECPublicKey>(publicKey));
      final r = _bigEndianInt(signatureBytes.sublist(0, 32));
      final s = _bigEndianInt(signatureBytes.sublist(32));
      valid = signer.verifySignature(
        Uint8List.fromList(utf8.encode(payload)),
        pc.ECSignature(r, s),
      );
    } catch (_) {
      throw const HealthOsLicenceException('invalid_licence_signature');
    }
    if (!valid) {
      throw const HealthOsLicenceException('invalid_licence_signature');
    }
    final Object? rawClaims;
    try {
      rawClaims = jsonDecode(utf8.decode(_base64UrlBytes(payload)));
    } catch (_) {
      throw const HealthOsLicenceException('invalid_licence_payload');
    }
    if (rawClaims is! Map) {
      throw const HealthOsLicenceException('invalid_licence_payload');
    }
    final claims = Map<String, dynamic>.from(rawClaims);
    if (claims['schema_version'] != 1 ||
        claims['key_id'] != signed['kid'] ||
        claims['facility_id'] != expectedFacilityId ||
        (expectedOrganisationId != null &&
            claims['organisation_id'] != expectedOrganisationId)) {
      throw const HealthOsLicenceException('licence_binding_mismatch');
    }
    final organisationId = claims['organisation_id'];
    if (organisationId is! String || organisationId.isEmpty) {
      throw const HealthOsLicenceException('invalid_licence_organisation');
    }
    final rawApps = claims['applications'];
    if (rawApps is! List ||
        rawApps.any((a) => a is! String) ||
        !rawApps.contains(expectedApplication)) {
      throw const HealthOsLicenceException('application_not_licensed');
    }
    const statuses = {'trial', 'active', 'grace', 'expired', 'suspended'};
    if (!statuses.contains(claims['status'])) {
      throw const HealthOsLicenceException('invalid_licence_status');
    }
    final issued = _date(claims['issued_at'], 'issued_at');
    final entitlements = claims['entitlements'] is Map
        ? Map<String, dynamic>.from(claims['entitlements'] as Map)
        : <String, dynamic>{};
    final bool community = claims['status'] == 'active' &&
        entitlements['plan'] == 'community';
    final DateTime? expires;
    if (community && claims['expires_at'] == null) {
      expires = null;
    } else {
      expires = _date(claims['expires_at'], 'expires_at');
    }
    final grace = claims['grace_until'] == null
        ? null
        : _date(claims['grace_until'], 'grace_until');
    if ((expires != null && !expires.isAfter(issued)) ||
        (expires == null && !community) ||
        (expires != null && grace != null && grace.isBefore(expires))) {
      throw const HealthOsLicenceException('invalid_licence_dates');
    }
    return VerifiedHealthOsLicence(
      facilityId: expectedFacilityId,
      organisationId: organisationId,
      status: claims['status'] as String,
      expiresAt: expires,
      graceUntil: grace,
      issuedAt: issued,
      keyId: signed['kid'] as String,
      applications: rawApps.cast<String>().toSet(),
      entitlements: entitlements,
    );
  }
}
