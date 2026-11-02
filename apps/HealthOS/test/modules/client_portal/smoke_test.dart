import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:health_centre_app/src/modules/client_portal/main.dart';

class PortalTestClient extends http.BaseClient {
  PortalTestClient({required this.organisations, required this.facilities});

  final List<Map<String, dynamic>> organisations;
  final List<Map<String, dynamic>> facilities;
  final List<http.Request> requests = [];
  final Map<String, String> renewalStatuses = {};

  Map<String, dynamic> _bodyFor(String path) {
    if (path == '/v1/organisations') return {'items': organisations};
    if (path == '/v1/onboarding/status') return {'facilities': facilities};
    final facilityId = path.split('/')[3];
    if (path.endsWith('/staff')) {
      return {
        'items': [
          {'id': '$facilityId-staff', 'professional_role': '$facilityId nurse'}
        ]
      };
    }
    if (path.endsWith('/devices')) {
      return {
        'items': [
          {
            'id': '$facilityId-device',
            'display_name': '$facilityId tablet',
            'public_key_fingerprint': 'fp-$facilityId'
          }
        ]
      };
    }
    if (path.endsWith('/licence-renewal')) {
      return {'status': renewalStatuses[facilityId] ?? 'none'};
    }
    if (path.endsWith('/licence')) return {'status': 'active-$facilityId'};
    if (path.endsWith('/backup-settings')) {
      return {'enabled': facilityId == 'facility-b', 'retention_days': 31};
    }
    return {};
  }

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final copied = http.Request(request.method, request.url)
      ..headers.addAll(request.headers);
    if (request is http.Request) copied.body = request.body;
    requests.add(copied);
    if (request.method == 'POST' &&
        request.url.path.endsWith('/licence-renewal')) {
      final facility = request.url.path.split('/')[3];
      renewalStatuses[facility] = 'requested';
    }
    final body = _bodyFor(request.url.path);
    return http.StreamedResponse(
      Stream.value(utf8.encode(jsonEncode(body))),
      200,
      headers: {'content-type': 'application/json'},
    );
  }
}

void main() {
  testWidgets('client portal presents identity sign in', (tester) async {
    await tester.pumpWidget(const ClientPortalApp());
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Sign in to your HealthOS account'), findsOneWidget);
    expect(find.text('New here? Create a free account'), findsOneWidget);
  });

  testWidgets(
      'switching facilities clears and reloads staff, devices, licence and backup',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1400, 1000);
    addTearDown(tester.view.reset);
    final client = PortalTestClient(
      organisations: const [
        {'id': 'org-a', 'display_name': 'Organisation A'}
      ],
      facilities: const [
        {
          'id': 'facility-a',
          'display_name': 'Facility A',
          'facility_identifier': 'A'
        },
        {
          'id': 'facility-b',
          'display_name': 'Facility B',
          'facility_identifier': 'B'
        },
      ],
    );
    final api = PortalApi(client: client, origin: 'https://api.test')
      ..token = 'test';
    await tester
        .pumpWidget(ClientPortalApp(api: api, initiallyAuthenticated: true));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Facilities').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Manage').first);
    await tester.pumpAndSettle();

    expect(find.text('facility-a nurse'), findsOneWidget);
    expect(find.text('facility-a tablet'), findsOneWidget);
    expect(find.text('Authorisation: active-facility-a'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Manage').last);
    await tester.pumpAndSettle();

    expect(find.text('facility-a nurse'), findsNothing);
    expect(find.text('facility-b nurse'), findsOneWidget);
    expect(find.text('facility-b tablet'), findsOneWidget);
    expect(find.text('Authorisation: active-facility-b'), findsOneWidget);
    expect(find.textContaining('Backup policy: cloud configured'), findsOneWidget);
    final facilityBRequests = client.requests
        .where(
            (request) => request.url.path.contains('/facilities/facility-b/'))
        .map((request) => request.url.path)
        .toSet();
    expect(
        facilityBRequests,
        containsAll(<String>{
          '/v1/facilities/facility-b/staff',
          '/v1/facilities/facility-b/devices',
          '/v1/facilities/facility-b/licence',
          '/v1/facilities/facility-b/backup-settings',
        }));
  });

  testWidgets(
      'existing organisation registration uses its authorised facilities API',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1400, 1000);
    addTearDown(tester.view.reset);
    final client = PortalTestClient(
      organisations: const [
        {'id': 'org-a', 'display_name': 'Organisation A'}
      ],
      facilities: const [
        {'id': 'facility-a', 'display_name': 'Facility A'}
      ],
    );
    final api = PortalApi(client: client, origin: 'https://api.test')
      ..token = 'test';
    await tester
        .pumpWidget(ClientPortalApp(api: api, initiallyAuthenticated: true));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Facilities').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add facility'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'Facility B');
    await tester.enterText(find.byType(TextFormField).at(1), 'B-001');
    await tester.enterText(find.byType(TextFormField).at(2), 'Ghana');
    await tester.enterText(find.byType(TextFormField).at(3), 'Volta');
    await tester.enterText(find.byType(TextFormField).at(4), 'Anloga');
    await tester.enterText(find.byType(TextFormField).at(5), 'Keta Subdistrict');
    await tester.enterText(find.byType(TextFormField).at(6), 'Anloga Town');
    await tester.tap(find.text('Register'));
    await tester.pumpAndSettle();
    expect(
        client.requests
            .where((request) => request.method == 'POST')
            .map((request) => request.url.path),
        contains('/v1/organisations/org-a/facilities'));
    final posted = client.requests.lastWhere(
      (request) => request.method == 'POST',
    );
    final payload = jsonDecode(posted.body) as Map<String, dynamic>;
    expect(payload['subdistrict'], 'Keta Subdistrict');
    expect((payload['location'] as Map)['community'], 'Anloga Town');
    expect((payload['location'] as Map)['country'], 'Ghana');
    expect(payload['facility_type'], 'CHPS_COMPOUND');
  });
  testWidgets('free Community access is displayed without renewal or payment',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1400, 1000);
    addTearDown(tester.view.reset);
    final client = PortalTestClient(
      organisations: const [{'id': 'org-a', 'display_name': 'Organisation A'}],
      facilities: const [{'id': 'facility-a', 'display_name': 'Facility A'}],
    );
    final api = PortalApi(client: client, origin: 'https://api.test')..token = 'test';
    await tester.pumpWidget(ClientPortalApp(api: api, initiallyAuthenticated: true));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Facilities').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Manage').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('Standard Community access does not require payment'), findsOneWidget);
    expect(find.byKey(const Key('client_request_renewal')), findsNothing);
    expect(find.textContaining('Patient registration, OPD'), findsOneWidget);
  });

}
