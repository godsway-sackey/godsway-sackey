import 'package:flutter_test/flutter_test.dart';
import 'package:health_centre_app/src/core/security/facility_oidc_service.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  final session = FacilityOidcSession(
    accessToken: 'test-access-token',
    subject: 'oidc-subject',
    expiresAt: DateTime(2030),
  );

  test('requires an HTTPS control-plane origin', () {
    expect(
      const FacilityOidcConfiguration(
        controlPlaneOrigin: 'https://control.example',
      ).isConfigured,
      isTrue,
    );
    expect(
      const FacilityOidcConfiguration(
        controlPlaneOrigin: 'http://control.example',
      ).isConfigured,
      isFalse,
    );
    expect(
      const FacilityOidcConfiguration(controlPlaneOrigin: '').isConfigured,
      isFalse,
    );
  });

  test('Firebase email sign-in works on every platform without OIDC callbacks',
      () async {
    final seen = <String>[];
    final service = FacilityOidcService(
      configuration: const FacilityOidcConfiguration(
        controlPlaneOrigin: 'https://control.example'),
      client: MockClient((request) async {
        seen.add(request.url.path);
        if (request.url.path == '/v1/firebase/sign-in') {
          expect(request.method, 'POST');
          expect(request.body, contains('example.org'));
          return http.Response(
            '{"id_token":"firebase-signed-id-token",'
            '"uid":"test-uid","expires_in":"3600"}', 200);
        }
        if (request.url.path == '/v1/onboarding/status') {
          expect(request.headers['authorization'],
            'Bearer firebase-signed-id-token');
          return http.Response('{"facilities":[]}', 200);
        }
        fail('Unexpected endpoint: ${request.url.path}');
      }),
    );
    final verified = await service.authenticateWithEmail(
      email: 'tester@example.org', password: 'synthetic-secret');
    expect(verified.subject, 'firebase:test-uid');
    expect(seen, ['/v1/firebase/sign-in', '/v1/onboarding/status']);
  });

  test('new native account sends Firebase email verification, not demo OTP',
      () async {
    final seen = <String>[];
    final service = FacilityOidcService(
      configuration: const FacilityOidcConfiguration(
        controlPlaneOrigin: 'https://control.example'),
      client: MockClient((request) async {
        seen.add(request.url.path);
        if (request.url.path == '/v1/firebase/register') {
          return http.Response('{"id_token":"unverified-test-id-token"}', 200);
        }
        if (request.url.path == '/v1/firebase/send-verification') {
          expect(request.headers['authorization'],
            'Bearer unverified-test-id-token');
          return http.Response('{"ok":true}', 200);
        }
        fail('Unexpected Firebase endpoint');
      }),
    );
    await service.registerWithFirebaseEmail(
      email: 'tester@example.org', password: 'synthetic-password');
    expect(seen, ['/v1/firebase/register', '/v1/firebase/send-verification']);
    expect(service.activeSession, isNull);
  });

  test('loads only the memberships returned by the control plane', () async {
    final service = FacilityOidcService(
      configuration: const FacilityOidcConfiguration(
        controlPlaneOrigin: 'https://control.example',
      ),
      client: MockClient((request) async {
        expect(request.url.path, '/v1/onboarding/status');
        expect(request.headers['authorization'], 'Bearer test-access-token');
        return http.Response(
          '{"facilities":[{"id":"facility-1","display_name":"Pilot CHPS",'
          '"facility_type":"CHPS_COMPOUND","district":"Pilot District",'
          '"subdistrict":"Pilot Subdistrict","onboarding_state":"configured",'
          '"membership":{"role_code":"clinical_staff",'
          '"permissions":["patient.read"]}}]}',
          200,
        );
      }),
    );

    final memberships = await service.memberships(session);

    expect(memberships, hasLength(1));
    expect(memberships.single.id, 'facility-1');
    expect(memberships.single.permissions, {'patient.read'});
  });

  test('claims a bound staff invitation without selecting privileges',
      () async {
    final service = FacilityOidcService(
      configuration: const FacilityOidcConfiguration(
        controlPlaneOrigin: 'https://control.example',
      ),
      client: MockClient((request) async {
        expect(request.url.path, '/v1/onboarding/staff-claim');
        expect(request.headers['authorization'], 'Bearer test-access-token');
        expect(request.body, '{"invitation_token":"one-time-token"}');
        return http.Response('{}', 201);
      }),
    );

    await service.claimInvitation(session, 'one-time-token');
  });
}
