import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:myhealth/src/services/myhealth_firebase_identity_service.dart';

void main() {
  test('myHealth registration uses its own Firebase app configuration', () {
    expect(MyHealthFirebaseConfig.projectId, 'geesackey-2');
    expect(MyHealthFirebaseConfig.appName, 'myhealth');
    expect(MyHealthFirebaseConfig.appId,
        '1:645992045384:web:96a09c800778cdaf78f17d');
  });

  test('an optional verified Firebase identity does not create a patient vault',
      () async {
    final paths = <String>[];
    final client = MockClient((request) async {
      paths.add(request.url.path);
      if (request.url.path == '/v1/firebase/sign-in') {
        expect(jsonDecode(request.body)['email'], 'person@example.org');
        return http.Response(jsonEncode({
          'id_token': 'synthetic-token',
          'expires_in': '3600',
        }), 200);
      }
      if (request.url.path == '/v1/firebase/identity') {
        expect(request.headers['authorization'], 'Bearer synthetic-token');
        return http.Response(jsonEncode({
          'uid': 'sample-firebase-uid',
          'email': 'person@example.org',
          'email_verified': true,
          'project_id': 'geesackey-2',
        }), 200);
      }
      fail('Unexpected request to ${request.url.path}');
    });
    final service = MyHealthFirebaseIdentityService(
      apiOrigin: 'https://healthos-api-next.example.test',
      client: client,
    );
    final identity = await service.signIn(
      email: 'person@example.org', password: 'test-password',
    );
    expect(identity.uid, 'sample-firebase-uid');
    expect(service.verifiedIdentity?.email, 'person@example.org');
    expect(paths, ['/v1/firebase/sign-in', '/v1/firebase/identity']);
    service.disconnect();
    expect(service.verifiedIdentity, isNull);
    service.dispose();
    client.close();
  });

  test('invalid Firebase project response is never accepted', () async {
    final client = MockClient((request) async {
      if (request.url.path == '/v1/firebase/sign-in') {
        return http.Response(
            '{"id_token":"synthetic-token","expires_in":"3600"}', 200);
      }
      return http.Response(jsonEncode({
        'uid': 'someone', 'email_verified': true, 'project_id': 'wrong-project',
      }), 200);
    });
    final service = MyHealthFirebaseIdentityService(
      apiOrigin: 'https://healthos-api-next.example.test', client: client);
    await expectLater(
      service.signIn(email: 'p@example.org', password: 'test-password'),
      throwsStateError,
    );
    expect(service.verifiedIdentity, isNull);
    service.dispose();
    client.close();
  });

  test('offline myHealth identity remains optional', () {
    final service = MyHealthFirebaseIdentityService(apiOrigin: '');
    expect(service.isConfigured, false);
    expect(service.verifiedIdentity, isNull);
    service.dispose();
  });
}
