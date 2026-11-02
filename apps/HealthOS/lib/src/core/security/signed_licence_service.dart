import 'dart:convert';

import 'package:http/http.dart' as http;

import '../data/local_storage_adapter.dart';
import 'facility_oidc_service.dart';
import 'signed_licence_verifier.dart';

/// In evaluation builds this is disabled to preserve the existing enrolled
/// station while the signed-licence migration and safe read-only recovery UI
/// are being field-tested. Customer release builds MUST enable it and supply
/// HEALTHOS_LICENCE_PUBLIC_JWK; the release pipeline must assert both.
const bool healthOsSignedLicenceEnforcement =
    bool.fromEnvironment('HEALTHOS_ENFORCE_SIGNED_LICENCES', defaultValue: false);

class HealthOsSignedLicenceService {
  HealthOsSignedLicenceService({
    FacilityOidcService? oidc,
    http.Client? httpClient,
    SignedHealthOsLicenceVerifier? verifier,
  })  : _oidc = oidc ?? FacilityOidcService.shared,
        _client = httpClient ?? http.Client(),
        _explicitVerifier = verifier;

  final FacilityOidcService _oidc;
  final http.Client _client;
  final SignedHealthOsLicenceVerifier? _explicitVerifier;

  SignedHealthOsLicenceVerifier get _verifier {
    if (_explicitVerifier != null) return _explicitVerifier;
    const raw = String.fromEnvironment('HEALTHOS_LICENCE_PUBLIC_JWK');
    if (raw.isEmpty) {
      throw const HealthOsLicenceException('licence_public_key_not_configured');
    }
    try {
      final jwk = jsonDecode(raw);
      if (jwk is! Map) throw const FormatException('not JWK');
      return SignedHealthOsLicenceVerifier(Map<String, dynamic>.from(jwk));
    } catch (_) {
      throw const HealthOsLicenceException('licence_public_key_invalid');
    }
  }

  String _storageKey(String facilityId) =>
      'healthos_signed_licence_v1_$facilityId';

  /// Called before a NEW device is enrolled when signed entitlement
  /// enforcement has been enabled for the shipped customer build.
  Future<VerifiedHealthOsLicence> activateForFacility({
    required FacilityOidcSession session,
    required String facilityId,
    String? organisationId,
    DateTime? at,
  }) async {
    if (!_oidc.isConfigured) {
      throw const HealthOsLicenceException('control_plane_not_configured');
    }
    final response = await _client.get(
      _oidc.configurationEndpoint('/v1/facilities/$facilityId/licence'),
      headers: {'authorization': 'Bearer ${session.accessToken}'},
    ).timeout(const Duration(seconds: 12));
    if (response.statusCode != 200) {
      throw HealthOsLicenceException(
        response.statusCode == 401 || response.statusCode == 403
            ? 'licence_access_denied'
            : 'licence_service_unavailable',
      );
    }
    final Map<String, dynamic> result;
    try {
      result = Map<String, dynamic>.from(jsonDecode(response.body) as Map);
    } catch (_) {
      throw const HealthOsLicenceException('licence_response_invalid');
    }
    final signed = result['signed_licence'];
    final verified = await _verifier.verify(
      signedLicence: signed,
      expectedFacilityId: facilityId,
      expectedOrganisationId: organisationId,
    );
    if (!verified.canWriteAt(at ?? DateTime.now())) {
      throw const HealthOsLicenceException('licence_expired_or_suspended');
    }
    // Save only after cryptographic validation; never persist unverified
    // status or bearer tokens. A new snapshot is installed atomically by
    // LocalStorageAdapter, re-checked at every future use.
    await LocalStorageAdapter.setString(
      _storageKey(facilityId),
      jsonEncode(signed),
    );
    return verified;
  }

  Future<VerifiedHealthOsLicence?> lastVerifiedForFacility({
    required String facilityId,
    String? organisationId,
  }) async {
    final raw = await LocalStorageAdapter.getString(_storageKey(facilityId));
    if (raw == null || raw.isEmpty) return null;
    try {
      return await _verifier.verify(
        signedLicence: jsonDecode(raw),
        expectedFacilityId: facilityId,
        expectedOrganisationId: organisationId,
      );
    } catch (_) {
      // No network is required to recognize an invalid or old local token.
      return null;
    }
  }

  /// Future native lockout policy must preserve safe read/export after expiry.
  /// Do not use this result to delete data or block recovery/export workflows.
}
