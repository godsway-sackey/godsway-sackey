import 'dart:convert';
import 'package:health_centre_app/gs_healthos_core.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('FacilityCloudAuthService Tests', () {
    test('Logs in successfully against facility cloud backend', () async {
      final mockClient = MockClient((request) async {
        expect(request.url.path, '/v1/auth/login');
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['username'], 'akosua.owusu');
        expect(body['pin'], '123456');

        return http.Response(
          jsonEncode({
            'user': {
              'id': 'pr-01',
              'facility_id': 'fac-nkwanta',
              'username': 'akosua.owusu',
              'display_name': 'Akosua Owusu',
              'role': 'Community Health Officer (CHO)',
              'permissions': ['patient.read', 'patient.write'],
            },
            'facility': {
              'id': 'fac-nkwanta',
              'name': 'Nkwanta North CHPS',
              'type': 'CHPS_COMPOUND',
              'district': 'Nkwanta North',
              'community': 'Kpassa',
              'capabilities': ['opd', 'family_planning'],
            },
            'facility_key_material': {
              'facility_id': 'fac-nkwanta',
              'salt': 'salt123',
              'key_cipher': 'cipher456',
            },
            'token': 'dev.pr-01',
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final authService = FacilityCloudAuthService(client: mockClient);
      final result = await authService.login(
        serverUrl: 'https://api.healthos.gh',
        username: 'akosua.owusu',
        pin: '123456',
      );

      expect(result.userId, 'pr-01');
      expect(result.facilityId, 'fac-nkwanta');
      expect(result.username, 'akosua.owusu');
      expect(result.displayName, 'Akosua Owusu');
      expect(result.facilityName, 'Nkwanta North CHPS');
      expect(result.capabilities, contains('family_planning'));
      expect(result.token, 'dev.pr-01');
      expect(result.salt, 'salt123');
      expect(result.keyCipher, 'cipher456');
    });

    test('Registers new account against facility cloud backend', () async {
      final mockClient = MockClient((request) async {
        expect(request.url.path, '/v1/auth/register');
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['facility_id'], 'fac-nkwanta');
        expect(body['username'], 'new.cho');

        return http.Response(
          jsonEncode({
            'user': {
              'id': 'pr-02',
              'facility_id': 'fac-nkwanta',
              'username': 'new.cho',
              'display_name': 'New CHO',
              'role': 'Community Health Officer (CHO)',
              'permissions': ['patient.read', 'patient.write'],
            },
            'facility': {
              'id': 'fac-nkwanta',
              'name': 'Nkwanta North CHPS',
              'type': 'CHPS_COMPOUND',
            },
            'facility_key_material': {
              'facility_id': 'fac-nkwanta',
              'salt': 'salt789',
              'key_cipher': 'cipher012',
            },
            'token': 'dev.pr-02',
          }),
          201,
          headers: {'content-type': 'application/json'},
        );
      });

      final authService = FacilityCloudAuthService(client: mockClient);
      final result = await authService.register(
        serverUrl: 'https://api.healthos.gh',
        facilityId: 'fac-nkwanta',
        username: 'new.cho',
        pin: '654321',
        displayName: 'New CHO',
        role: 'Community Health Officer (CHO)',
      );

      expect(result.userId, 'pr-02');
      expect(result.username, 'new.cho');
      expect(result.token, 'dev.pr-02');
    });

    test('Handles authentication error cleanly', () async {
      final mockClient = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'error': {'code': 'invalid_credentials', 'message': 'Invalid username or PIN.'},
          }),
          401,
          headers: {'content-type': 'application/json'},
        );
      });

      final authService = FacilityCloudAuthService(client: mockClient);
      expect(
        () => authService.login(
          serverUrl: 'https://api.healthos.gh',
          username: 'wrong.user',
          pin: '000000',
        ),
        throwsA(isA<StateError>().having((e) => e.message, 'message', contains('Invalid username or PIN.'))),
      );
    });
  });
}

