import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_centre_app/src/modules/client_portal/main.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  setUp(resetBrowserStubStorage);
  group('PortalApi Firebase Authentication & Registration', () {
    test('successful registration calls signUp and dispatches email verification', () async {
      final endpointsSeen = <String>[];
      final client = MockClient((request) async {
        endpointsSeen.add(request.url.path);
        if (request.url.path.endsWith('accounts:signUp')) {
          expect(request.url.queryParameters['key'], 'test-api-key');
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          expect(body['email'], 'newuser@example.com');
          expect(body['password'], 'syntheticSecret123');
          expect(body['returnSecureToken'], isTrue);
          return http.Response(
            jsonEncode({
              'idToken': 'mock-reg-id-token',
              'localId': 'user-123',
              'email': 'newuser@example.com',
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        if (request.url.path.endsWith('accounts:sendOobCode')) {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          expect(body['requestType'], 'VERIFY_EMAIL');
          expect(body['idToken'], 'mock-reg-id-token');
          return http.Response(
            jsonEncode({'email': 'newuser@example.com'}),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        fail('Unexpected endpoint: ${request.url.path}');
      });

      final api = PortalApi(
        client: client,
        firebaseApiKey: 'test-api-key',
        firebaseProjectId: 'test-proj',
        origin: '',
      );

      final ready = await api.signInWithEmail(
        'newuser@example.com',
        'syntheticSecret123',
        register: true,
      );

      // Must be false because email verification is required before full entry
      expect(ready, isFalse);
      expect(endpointsSeen, [
        '/v1/accounts:signUp',
        '/v1/accounts:sendOobCode',
      ]);
      // Verify continueUrl is sent to route to custom action handler
      expect(api.ephemeralRefreshToken, isNull);
      // Verify token was cleared on sign-out pending verification
      expect(api.token, isNull);
    });

    test('verifyEmailWithOobCode applies action code and returns verified email', () async {
      final client = MockClient((request) async {
        if (request.url.path.endsWith('accounts:update') ||
            request.url.path.endsWith('accounts:setAccountInfo')) {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          expect(body['oobCode'], 'test-oob-code-123');
          return http.Response(
            jsonEncode({
              'email': 'verified-user@example.com',
              'localId': 'user-456',
              'emailVerified': true,
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        fail('Unexpected endpoint: ${request.url.path}');
      });

      final api = PortalApi(
        client: client,
        firebaseApiKey: 'test-api-key',
        firebaseProjectId: 'test-proj',
        origin: '',
      );

      final email = await api.verifyEmailWithOobCode('test-oob-code-123');
      expect(email, 'verified-user@example.com');
      expect(api.emailVerified, isTrue);
    });

    test('checkEmailVerifiedWithRefreshToken returns true when token is verified', () async {
      // Mock JWT with email_verified: true
      final header = base64Url.encode(utf8.encode(jsonEncode({'alg': 'RS256'})));
      final payload = base64Url.encode(utf8.encode(jsonEncode({
        'sub': 'user-123',
        'email_verified': true,
        'exp': (DateTime.now().millisecondsSinceEpoch ~/ 1000) + 3600,
      })));
      final mockIdToken = '$header.$payload.mockSignature';

      final client = MockClient((request) async {
        if (request.url.host == 'securetoken.googleapis.com') {
          expect(request.bodyFields['grant_type'], 'refresh_token');
          expect(request.bodyFields['refresh_token'], 'test-refresh-token');
          return http.Response(
            jsonEncode({
              'id_token': mockIdToken,
              'refresh_token': 'new-refresh-token',
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        fail('Unexpected endpoint: ${request.url.path}');
      });

      final api = PortalApi(
        client: client,
        firebaseApiKey: 'test-api-key',
        firebaseProjectId: 'test-proj',
        origin: '',
      );

      final isVerified = await api.checkEmailVerifiedWithRefreshToken('test-refresh-token');
      expect(isVerified, isTrue);
      expect(api.emailVerified, isTrue);
      expect(api.token, mockIdToken);
    });

    test('registration with existing email throws EMAIL_EXISTS', () async {
      final client = MockClient((request) async {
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
      });

      final api = PortalApi(
        client: client,
        firebaseApiKey: 'test-api-key',
        firebaseProjectId: 'test-proj',
        origin: '',
      );

      expect(
        () => api.signInWithEmail(
          'existing@example.com',
          'syntheticSecret123',
          register: true,
        ),
        throwsA(isA<PortalException>().having(
          (e) => e.message,
          'message',
          contains('EMAIL_EXISTS'),
        )),
      );
    });

    test('sign-in with unverified email dispatches verification and returns false', () async {
      // Build an idToken with email_verified: false in claims
      final header = base64Url.encode(utf8.encode('{"alg":"none"}')).replaceAll('=', '');
      final claims = base64Url.encode(utf8.encode(
        '{"sub":"user-456","email_verified":false,"exp":${(DateTime.now().add(const Duration(hours: 1)).millisecondsSinceEpoch / 1000).toInt()}}',
      )).replaceAll('=', '');
      final unverifiedToken = '$header.$claims.sig';

      final seen = <String>[];
      final client = MockClient((request) async {
        seen.add(request.url.path);
        if (request.url.path.endsWith('accounts:signInWithPassword')) {
          return http.Response(
            jsonEncode({
              'idToken': unverifiedToken,
              'localId': 'user-456',
              'email': 'unverified@example.com',
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        if (request.url.path.endsWith('accounts:sendOobCode')) {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          expect(body['requestType'], 'VERIFY_EMAIL');
          expect(body['idToken'], unverifiedToken);
          return http.Response(
            jsonEncode({'email': 'unverified@example.com'}),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        fail('Unexpected endpoint: ${request.url.path}');
      });

      final api = PortalApi(
        client: client,
        firebaseApiKey: 'test-api-key',
        firebaseProjectId: 'test-proj',
        origin: '',
      );

      final ready = await api.signInWithEmail('unverified@example.com', 'syntheticSecret123');
      expect(ready, isFalse);
      expect(seen, ['/v1/accounts:signInWithPassword', '/v1/accounts:sendOobCode']);
      expect(api.token, isNull);
    });

    test('sign-in with verified email returns true and sets session', () async {
      final header = base64Url.encode(utf8.encode('{"alg":"none"}')).replaceAll('=', '');
      final claims = base64Url.encode(utf8.encode(
        '{"sub":"user-789","email_verified":true,"exp":${(DateTime.now().add(const Duration(hours: 1)).millisecondsSinceEpoch / 1000).toInt()}}',
      )).replaceAll('=', '');
      final verifiedToken = '$header.$claims.sig';

      final client = MockClient((request) async {
        expect(request.url.path, endsWith('accounts:signInWithPassword'));
        return http.Response(
          jsonEncode({
            'idToken': verifiedToken,
            'localId': 'user-789',
            'email': 'verified@example.com',
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final api = PortalApi(
        client: client,
        firebaseApiKey: 'test-api-key',
        firebaseProjectId: 'test-proj',
        origin: '',
      );

      final ready = await api.signInWithEmail('verified@example.com', 'syntheticSecret123');
      expect(ready, isTrue);
      expect(api.token, verifiedToken);
      expect(api.emailVerified, isTrue);
      expect(api.uid, 'user-789');
    });

    test('sign-in with wrong password throws INVALID_LOGIN_CREDENTIALS', () async {
      final client = MockClient((request) async {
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
      });

      final api = PortalApi(
        client: client,
        firebaseApiKey: 'test-api-key',
        firebaseProjectId: 'test-proj',
        origin: '',
      );

      expect(
        () => api.signInWithEmail('user@example.com', 'wrongPassword123'),
        throwsA(isA<PortalException>().having(
          (e) => e.message,
          'message',
          contains('INVALID_LOGIN_CREDENTIALS'),
        )),
      );
    });

    test('password reset dispatches PASSWORD_RESET request', () async {
      String? requestType;
      String? resetEmail;
      final client = MockClient((request) async {
        expect(request.url.path, endsWith('accounts:sendOobCode'));
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        requestType = body['requestType'] as String?;
        resetEmail = body['email'] as String?;
        return http.Response(
          jsonEncode({'email': 'forgot@example.com'}),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final api = PortalApi(
        client: client,
        firebaseApiKey: 'test-api-key',
        firebaseProjectId: 'test-proj',
        origin: '',
      );

      await api.resetPassword('forgot@example.com');
      expect(requestType, 'PASSWORD_RESET');
      expect(resetEmail, 'forgot@example.com');
    });

    test('validates email and password length client-side', () async {
      final api = PortalApi(
        client: MockClient((_) async => http.Response('{}', 200)),
        firebaseApiKey: 'test-api-key',
        origin: '',
      );

      expect(
        () => api.signInWithEmail('notanemail', 'syntheticSecret123'),
        throwsA(isA<PortalException>().having((e) => e.message, 'message', 'INVALID_EMAIL')),
      );

      expect(
        () => api.signInWithEmail('valid@example.com', 'short'),
        throwsA(isA<PortalException>().having((e) => e.message, 'message', 'WEAK_PASSWORD')),
      );
    });

    test('handles missing API key as explicit build misconfiguration', () async {
      final api = PortalApi(
        client: MockClient((_) async => http.Response('{}', 200)),
        firebaseApiKey: '',
        origin: '',
      );

      expect(
        () => api.signInWithEmail('valid@example.com', 'syntheticSecret123'),
        throwsA(isA<PortalException>().having(
          (e) => e.message,
          'message',
          contains('Build misconfiguration: Firebase API key is not configured.'),
        )),
      );
    });
  });

  group('Diagnostic error message formatting in ClientPortalApp', () {
    testWidgets('formats duplicate email as helpful guidance', (tester) async {
      final client = MockClient((_) async => http.Response(
            jsonEncode({'error': {'code': 400, 'message': 'EMAIL_EXISTS'}}),
            400,
            headers: {'content-type': 'application/json'},
          ));

      await tester.pumpWidget(ClientPortalApp(
        api: PortalApi(client: client, firebaseApiKey: 'test-key', origin: ''),
      ));
      await tester.pumpAndSettle();

      await tester.tap(find.text('New here? Create a free account'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).at(0), 'duplicate@example.com');
      await tester.enterText(find.byType(TextField).at(1), 'password123');
      await tester.tap(find.text('Create Account & Verify Email'));
      await tester.pumpAndSettle();

      expect(
        find.text('An account with this email already exists. Please sign in or reset your password.'),
        findsOneWidget,
      );
    });

    testWidgets('formats invalid credentials correctly', (tester) async {
      final client = MockClient((_) async => http.Response(
            jsonEncode({'error': {'code': 400, 'message': 'INVALID_LOGIN_CREDENTIALS'}}),
            400,
            headers: {'content-type': 'application/json'},
          ));

      await tester.pumpWidget(ClientPortalApp(
        api: PortalApi(client: client, firebaseApiKey: 'test-key', origin: ''),
      ));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).at(0), 'user@example.com');
      await tester.enterText(find.byType(TextField).at(1), 'wrongPassword123');
      await tester.tap(find.text('Sign In'));
      await tester.pumpAndSettle();

      expect(find.text('Incorrect email or password.'), findsOneWidget);
    });

    testWidgets('formats weak password correctly', (tester) async {
      final client = MockClient((_) async => http.Response('{}', 200));

      await tester.pumpWidget(ClientPortalApp(
        api: PortalApi(client: client, firebaseApiKey: 'test-key', origin: ''),
      ));
      await tester.pumpAndSettle();

      await tester.tap(find.text('New here? Create a free account'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).at(0), 'user@example.com');
      await tester.enterText(find.byType(TextField).at(1), 'short');
      await tester.tap(find.text('Create Account & Verify Email'));
      await tester.pumpAndSettle();

      expect(find.text('Password must be at least 8 characters.'), findsOneWidget);
    });

    testWidgets('formats invalid email correctly', (tester) async {
      final client = MockClient((_) async => http.Response('{}', 200));

      await tester.pumpWidget(ClientPortalApp(
        api: PortalApi(client: client, firebaseApiKey: 'test-key', origin: ''),
      ));
      await tester.pumpAndSettle();

      await tester.tap(find.text('New here? Create a free account'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).at(0), 'notanemail');
      await tester.enterText(find.byType(TextField).at(1), 'password123');
      await tester.tap(find.text('Create Account & Verify Email'));
      await tester.pumpAndSettle();

      expect(find.text('Please enter a valid email address.'), findsOneWidget);
    });
  });
}
