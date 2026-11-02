import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:health_centre_app/src/core/data/local_storage_adapter.dart';
import 'package:health_centre_app/src/core/security/facility_oidc_service.dart';
import 'package:health_centre_app/src/core/security/signed_licence_service.dart';
import 'package:health_centre_app/src/core/security/signed_licence_verifier.dart';

// Cross-language test fixture: independently generated ECDSA P-256/SHA-256
// signature in WebCrypto-compatible raw P1363 (r || s) format. Test-only.
const _public = <String, dynamic>{
  'kty': 'EC',
  'crv': 'P-256',
  'x': 'zO281IRDlAvDHj9GgxnM6JhI-TcD_EI3qtbQ762OtZU',
  'y': '3i0z_z89wCx8lGqH0XOhiHz0j-2nHSqd0iVEREJ-bmg',
  'kid': 'test-key-1',
};

const _signed = <String, dynamic>{
  'alg': 'ES256',
  'kid': 'test-key-1',
  'payload':
      'eyJzY2hlbWFfdmVyc2lvbiI6MSwibGljZW5jZV9pZCI6InN5bnRoZXRpYy1saWNlbmNlLTEiLCJmYWNpbGl0eV9pZCI6ImZhY2lsaXR5LXN5bnRoZXRpYy0xIiwib3JnYW5pc2F0aW9uX2lkIjoib3JnYW5pc2F0aW9uLXN5bnRoZXRpYy0xIiwiYXBwbGljYXRpb25zIjpbImVtciJdLCJlbnRpdGxlbWVudHMiOnsicGxhbiI6InRyaWFsIiwiY2xpbmljYWxfc3luYyI6ZmFsc2V9LCJzdGF0dXMiOiJ0cmlhbCIsImlzc3VlZF9hdCI6IjIwMjYtMTAtMjlUMTI6MDA6MDAuMDAwWiIsImV4cGlyZXNfYXQiOiIyMDI2LTExLTA1VDEyOjAwOjAwLjAwMFoiLCJncmFjZV91bnRpbCI6bnVsbCwia2V5X2lkIjoidGVzdC1rZXktMSIsIm5vbmNlIjoidGVzdC1ub25jZSJ9',
  'signature':
      'kGOszIpjyWc_IJQ4tgsHH4zZ0qxxjT8BzxmLSMubJHAXiRTUJOAOQJNM1e7cz3sXsH_ft07VGeAAGkIv9J7joQ',
};

Future<VerifiedHealthOsLicence> verified() =>
    const SignedHealthOsLicenceVerifier(_public).verify(
      signedLicence: _signed,
      expectedFacilityId: 'facility-synthetic-1',
      expectedOrganisationId: 'organisation-synthetic-1',
    );

void main() {
  test('native verifier accepts an independently signed ES256 licence', () async {
    final licence = await verified();
    expect(licence.status, 'trial');
    expect(licence.facilityId, 'facility-synthetic-1');
    expect(licence.organisationId, 'organisation-synthetic-1');
    expect(licence.applications, contains('emr'));
    expect(licence.canWriteAt(DateTime.utc(2026, 11, 4)), isTrue);
    expect(licence.canWriteAt(DateTime.utc(2026, 11, 6)), isFalse);
  });

  test('Community core never expires while optional tools do after 30 days', () {
    final start = DateTime.utc(2026, 10, 1);
    final end = DateTime.utc(2026, 10, 31);
    final licence = VerifiedHealthOsLicence(
      facilityId: 'facility-synthetic-1',
      organisationId: 'org-synthetic',
      status: 'active',
      expiresAt: null,
      graceUntil: null,
      issuedAt: start,
      keyId: 'test-key',
      applications: const {'emr'},
      entitlements: {
        'plan': 'community',
        'premium_trial': {
          'started_at': start.toIso8601String(),
          'ends_at': end.toIso8601String(),
          'modules': ['advanced_analytics', 'advanced_inventory', 'custom_reporting']
        }
      },
    );
    expect(licence.canWriteAt(DateTime.utc(2030, 1, 1)), isTrue);
    expect(licence.canUsePremiumModuleAt('advanced_analytics', DateTime.utc(2026, 10, 20)), isTrue);
    expect(licence.canUsePremiumModuleAt('advanced_analytics', end), isFalse);
    expect(licence.canUsePremiumModuleAt('unknown_feature', start), isFalse);
    final paid = VerifiedHealthOsLicence(
      facilityId: 'facility-synthetic-1',
      organisationId: 'org-synthetic',
      status: 'active',
      expiresAt: null,
      graceUntil: null,
      issuedAt: start,
      keyId: 'test-key',
      applications: const {'emr'},
      entitlements: {
        'plan': 'community',
        'premium_modules': ['advanced_analytics'],
      },
    );
    expect(paid.canUsePremiumModuleAt('advanced_analytics', DateTime.utc(2030, 1, 1)), isTrue);
    final suspended = VerifiedHealthOsLicence(
      facilityId: 'facility-synthetic-1',
      organisationId: 'org-synthetic',
      status: 'suspended',
      expiresAt: null,
      graceUntil: null,
      issuedAt: start,
      keyId: 'test-key',
      applications: const {'emr'},
      entitlements: const {'plan': 'community', 'premium_modules': ['advanced_analytics']},
    );
    expect(suspended.canUsePremiumModuleAt('advanced_analytics', DateTime.utc(2026, 10, 20)), isFalse);
  });

  test('tampered signature fails and never grants authority', () async {
    await expectLater(
      const SignedHealthOsLicenceVerifier(_public).verify(
        signedLicence: {
          ..._signed,
          'signature':
              'AGOszIpjyWc_IJQ4tgsHH4zZ0qxxjT8BzxmLSMubJHAXiRTUJOAOQJNM1e7cz3sXsH_ft07VGeAAGkIv9J7joQ',
        },
        expectedFacilityId: 'facility-synthetic-1',
      ),
      throwsA(isA<HealthOsLicenceException>()),
    );
  });

  test('facility, organisation and application bindings are mandatory', () async {
    for (final mismatch in [
      const SignedHealthOsLicenceVerifier(_public).verify(
        signedLicence: _signed,
        expectedFacilityId: 'other-facility',
      ),
      const SignedHealthOsLicenceVerifier(_public).verify(
        signedLicence: _signed,
        expectedFacilityId: 'facility-synthetic-1',
        expectedOrganisationId: 'wrong-organisation',
      ),
      const SignedHealthOsLicenceVerifier(_public).verify(
        signedLicence: _signed,
        expectedFacilityId: 'facility-synthetic-1',
        expectedApplication: 'another-app',
      ),
    ]) {
      await expectLater(mismatch, throwsA(isA<HealthOsLicenceException>()));
    }
  });

  test('untrusted key ID and algorithm cannot be substituted', () async {
    for (final changed in [
      <String, dynamic>{..._signed, 'kid': 'attacker-key'},
      <String, dynamic>{..._signed, 'alg': 'none'},
      <String, dynamic>{..._signed, 'signature': 'AA'},
    ]) {
      await expectLater(
        const SignedHealthOsLicenceVerifier(_public).verify(
          signedLicence: changed,
          expectedFacilityId: 'facility-synthetic-1',
        ),
        throwsA(isA<HealthOsLicenceException>()),
      );
    }
  });

  test('native activation authenticates request and persists only verified licence', () async {
    var calls = 0;
    final client = MockClient((request) async {
      calls++;
      expect(request.method, 'GET');
      expect(request.url.toString(),
          'https://api.test/v1/facilities/facility-synthetic-1/licence');
      expect(request.headers['authorization'], 'Bearer session-token');
      return http.Response(jsonEncode({'signed_licence': _signed}), 200);
    });
    final oidc = FacilityOidcService(
      configuration:
          const FacilityOidcConfiguration(controlPlaneOrigin: 'https://api.test'),
      client: client,
    );
    final service = HealthOsSignedLicenceService(
      oidc: oidc,
      httpClient: client,
      verifier: const SignedHealthOsLicenceVerifier(_public),
    );
    final licence = await service.activateForFacility(
      session: FacilityOidcSession(
        accessToken: 'session-token',
        subject: 'synthetic-staff',
        expiresAt: DateTime.utc(2026, 10, 30),
      ),
      facilityId: 'facility-synthetic-1',
      organisationId: 'organisation-synthetic-1',
      at: DateTime.utc(2026, 10, 30),
    );
    expect(licence.status, 'trial');
    expect(calls, 1);
    final cached = await LocalStorageAdapter.getString(
      'healthos_signed_licence_v1_facility-synthetic-1',
    );
    expect(cached, isNotNull);
    expect(cached, isNot(contains('session-token')));
    final offline = await service.lastVerifiedForFacility(
      facilityId: 'facility-synthetic-1',
      organisationId: 'organisation-synthetic-1',
    );
    expect(offline?.status, 'trial');
  });

  test('unverified native licence is never written to offline storage', () async {
    final client = MockClient((request) async =>
        http.Response(jsonEncode({'signed_licence': _signed}), 200));
    final service = HealthOsSignedLicenceService(
      oidc: FacilityOidcService(
        configuration:
            const FacilityOidcConfiguration(controlPlaneOrigin: 'https://api.test'),
        client: client,
      ),
      httpClient: client,
      verifier: const SignedHealthOsLicenceVerifier(_public),
    );
    await expectLater(
      service.activateForFacility(
        session: FacilityOidcSession(
          accessToken: 'session-token',
          subject: 'synthetic-staff',
          expiresAt: DateTime.utc(2026, 10, 30),
        ),
        facilityId: 'facility-not-in-signed-licence',
        at: DateTime.utc(2026, 10, 30),
      ),
      throwsA(isA<HealthOsLicenceException>()),
    );
    expect(await LocalStorageAdapter.getString(
      'healthos_signed_licence_v1_facility-not-in-signed-licence',
    ), isNull);
  });

  test('editing the payload cannot change a signed trial into paid active', () async {
    final decoded = jsonDecode(utf8.decode(
      base64Url.decode(base64Url.normalize(_signed['payload']!)),
    )) as Map<String, dynamic>;
    decoded['status'] = 'active';
    final modified = base64Url.encode(utf8.encode(jsonEncode(decoded))).replaceAll('=', '');
    await expectLater(
      const SignedHealthOsLicenceVerifier(_public).verify(
        signedLicence: {..._signed, 'payload': modified},
        expectedFacilityId: 'facility-synthetic-1',
      ),
      throwsA(isA<HealthOsLicenceException>()),
    );
  });
}
