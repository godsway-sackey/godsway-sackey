import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:health_centre_app/src/core/security/facility_oidc_service.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('FacilityOidcService Direct Firebase Identity Toolkit', () {
    test('direct Firebase sign-in works without control-plane worker', () async {
      final seen = <String>[];
      final service = FacilityOidcService(
        configuration: const FacilityOidcConfiguration(
          controlPlaneOrigin: '',
          firebaseApiKey: 'direct-api-key',
          firebaseProjectId: 'test-proj',
        ),
        client: MockClient((request) async {
          seen.add(request.url.path);
          if (request.url.path.endsWith('accounts:signInWithPassword')) {
            expect(request.url.queryParameters['key'], 'direct-api-key');
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            expect(body['email'], 'clinical@chps.example.org');
            expect(body['password'], 'secretKey123');
            return http.Response(
              jsonEncode({
                'idToken': 'mock-direct-token',
                'localId': 'user-direct-uid',
                'expiresIn': '3600',
              }),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          fail('Unexpected endpoint: ${request.url.path}');
        }),
      );

      expect(service.isConfigured, isFalse);
      expect(service.isFirebaseConfigured, isTrue);
      expect(service.canAuthenticate, isTrue);

      final session = await service.authenticateWithEmail(
        email: 'clinical@chps.example.org',
        password: 'secretKey123',
      );

      expect(session.accessToken, 'mock-direct-token');
      expect(session.subject, 'firebase:user-direct-uid');
      expect(seen, ['/v1/accounts:signInWithPassword']);
      expect(service.activeSession, isNotNull);
    });

    test('direct Firebase registration calls signUp then sendOobCode', () async {
      final seen = <String>[];
      final service = FacilityOidcService(
        configuration: const FacilityOidcConfiguration(
          controlPlaneOrigin: '',
          firebaseApiKey: 'direct-api-key',
          firebaseProjectId: 'test-proj',
        ),
        client: MockClient((request) async {
          seen.add(request.url.path);
          if (request.url.path.endsWith('accounts:signUp')) {
            return http.Response(
              jsonEncode({
                'idToken': 'direct-unverified-id-token',
                'localId': 'direct-uid',
              }),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          if (request.url.path.endsWith('accounts:sendOobCode')) {
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            expect(body['requestType'], 'VERIFY_EMAIL');
            expect(body['idToken'], 'direct-unverified-id-token');
            return http.Response(
              jsonEncode({'email': 'newuser@chps.example.org'}),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          fail('Unexpected endpoint: ${request.url.path}');
        }),
      );

      await service.registerWithFirebaseEmail(
        email: 'newuser@chps.example.org',
        password: 'syntheticPassword123',
      );

      expect(seen, ['/v1/accounts:signUp', '/v1/accounts:sendOobCode']);
      expect(service.activeSession, isNull);
    });

    test('direct Firebase password reset sends PASSWORD_RESET request', () async {
      String? requestType;
      String? emailSent;
      final service = FacilityOidcService(
        configuration: const FacilityOidcConfiguration(
          controlPlaneOrigin: '',
          firebaseApiKey: 'direct-api-key',
          firebaseProjectId: 'test-proj',
        ),
        client: MockClient((request) async {
          expect(request.url.path, endsWith('accounts:sendOobCode'));
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          requestType = body['requestType'] as String?;
          emailSent = body['email'] as String?;
          return http.Response(
            jsonEncode({'email': 'forgot@chps.example.org'}),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      );

      await service.sendPasswordReset('forgot@chps.example.org');
      expect(requestType, 'PASSWORD_RESET');
      expect(emailSent, 'forgot@chps.example.org');
    });

    test('direct Firebase maps EMAIL_EXISTS to clear diagnostic message', () async {
      final service = FacilityOidcService(
        configuration: const FacilityOidcConfiguration(
          controlPlaneOrigin: '',
          firebaseApiKey: 'direct-api-key',
        ),
        client: MockClient((request) async {
          return http.Response(
            jsonEncode({
              'error': {
                'code': 400,
                'message': 'EMAIL_EXISTS',
              }
            }),
            400,
            headers: {'content-type': 'application/json'},
          );
        }),
      );

      expect(
        () => service.registerWithFirebaseEmail(
          email: 'existing@chps.example.org',
          password: 'syntheticPassword123',
        ),
        throwsA(isA<StateError>().having(
          (e) => e.message,
          'message',
          'An account with this email already exists. Please sign in or reset your password.',
        )),
      );
    });

    test('direct Firebase maps INVALID_LOGIN_CREDENTIALS to clear diagnostic message', () async {
      final service = FacilityOidcService(
        configuration: const FacilityOidcConfiguration(
          controlPlaneOrigin: '',
          firebaseApiKey: 'direct-api-key',
        ),
        client: MockClient((request) async {
          return http.Response(
            jsonEncode({
              'error': {
                'code': 400,
                'message': 'INVALID_LOGIN_CREDENTIALS',
              }
            }),
            400,
            headers: {'content-type': 'application/json'},
          );
        }),
      );

      expect(
        () => service.authenticateWithEmail(
          email: 'user@chps.example.org',
          password: 'wrongPassword123',
        ),
        throwsA(isA<StateError>().having(
          (e) => e.message,
          'message',
          'Incorrect email or password.',
        )),
      );
    });

    test('selfOnboardFacility returns local administrator membership when unconfigured', () async {
      final service = FacilityOidcService(
        configuration: const FacilityOidcConfiguration(controlPlaneOrigin: ''),
      );

      final session = FacilityOidcSession(
        accessToken: 'mock-token',
        subject: 'firebase:local-user',
        expiresAt: DateTime.now().add(const Duration(hours: 1)),
      );

      final memberships = await service.selfOnboardFacility(
        session: session,
        displayName: 'Atua CHPS Compound',
        facilityType: 'CHPS_COMPOUND',
        facilityIdentifier: 'CHPS-ATUA-01',
        region: 'Eastern',
        district: 'Lower Manya Krobo',
        subdistrict: 'Atua',
        community: 'Atua',
      );

      expect(memberships, hasLength(1));
      expect(memberships.single.displayName, 'Atua CHPS Compound');
      expect(memberships.single.facilityType, 'CHPS_COMPOUND');
      expect(memberships.single.roleCode, 'administrator');
      expect(memberships.single.permissions, contains('facility.write'));
    });
  });
}

