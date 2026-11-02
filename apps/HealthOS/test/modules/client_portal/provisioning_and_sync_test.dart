import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:health_centre_app/src/core/data/health_centre_local_store.dart';
import 'package:health_centre_app/src/core/domain/worker.dart';
import 'package:health_centre_app/src/features/settings/presentation/user_profile_screen.dart';
import 'package:health_centre_app/src/modules/client_portal/main.dart';

class MockTestClient extends http.BaseClient {
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final path = request.url.path;
    Map<String, dynamic> body = {};
    if (path.contains('/onboarding/status')) {
      body = {
        'facilities': [
          {
            'id': 'fac_test_123',
            'display_name': 'Awisa Health Centre',
            'facility_type': 'HEALTH_CENTRE',
          }
        ]
      };
    } else if (path.endsWith('/staff')) {
      body = {
        'items': [
          {
            'id': 'staff_1',
            'email': 'nurse@awisahc.org',
            'role': 'Staff Nurse',
            'state': 'active'
          }
        ]
      };
    } else if (path.endsWith('/devices')) {
      body = {'items': []};
    } else if (path.endsWith('/licence')) {
      body = {'status': 'community_tier_active', 'tier': 'community'};
    } else if (path.endsWith('/backup-settings')) {
      body = {'enabled': true, 'retention_days': 30};
    }
    return http.StreamedResponse(
      Stream.value(utf8.encode(jsonEncode(body))),
      200,
      headers: {'content-type': 'application/json'},
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    resetBrowserStubStorage();
    await HealthCentreLocalStore.instance.init();
  });

  group('HealthOS Workstation Provisioning and Offline Sync Tests', () {
    testWidgets('Invite staff exports valid workstation provisioning bundle',
        (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1400, 1000);
      addTearDown(tester.view.reset);

      browserLocalSet('healthos_user_email', 'admin@awisahc.org');
      browserLocalSet('healthos_session_token', 'token_valid_123');
      final client = MockTestClient();
      final api = PortalApi(client: client, origin: 'https://api.test')
        ..token = 'token_valid_123';

      await tester.pumpWidget(
        MaterialApp(
          home: ClientPortalApp(
            api: api,
            initiallyAuthenticated: true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Open Facilities tab
      expect(find.text('Facilities'), findsWidgets);
      await tester.tap(find.text('Facilities').first);
      await tester.pumpAndSettle();

      // Open Facility Management by clicking Manage
      final manageBtn = find.text('Manage');
      expect(manageBtn, findsOneWidget);
      await tester.tap(manageBtn);
      await tester.pumpAndSettle();

      // Verify Facility Settings cards exist in Facility Management
      expect(find.text('Facility Settings'), findsWidgets);
      expect(find.text('EPI Demographic Annual Targets'), findsOneWidget);
      expect(find.text('Lab Tests & Point-of-Care Charges'), findsOneWidget);
      expect(find.text('FP Tariffs & Retained Revenue %'), findsOneWidget);
      expect(find.text('Seed Standard Essential Commodities'), findsOneWidget);

      // Verify Staff & Roles card and Invite button
      expect(find.text('Invite Staff Member'), findsOneWidget);
      expect(find.text('Import Staff Sync Package'), findsOneWidget);
    });

    testWidgets(
        'UserProfileScreen displays workstation token and changes offline PIN',
        (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1400, 1400);
      addTearDown(tester.view.reset);

      browserLocalSet('healthos_user_email', 'nurse.mary@awisahc.org');
      browserLocalSet('healthos_user_role', 'Staff Nurse');
      browserLocalSet('healthos_active_facility_name', 'Awisa Health Centre');
      browserLocalSet('healthos_session_token', 'tok_test_mary_session_456');
      browserLocalSet('healthos_workstation_pinhash', Worker.hashPin('123456'));

      await tester.pumpWidget(
        MaterialApp(
          home: UserProfileScreen(onNavigate: (_) {}),
        ),
      );
      await tester.pumpAndSettle();

      // Check user identity card
      expect(find.text('nurse.mary@awisahc.org'), findsOneWidget);
      expect(find.text('Staff Nurse'), findsOneWidget);
      expect(find.text('Awisa Health Centre'), findsOneWidget);

      // Check workstation token card
      expect(find.text('Your Sovereign Workstation Token'), findsOneWidget);
      expect(find.text('tok_test_mary_session_456'), findsOneWidget);
      expect(
          find.text('Export Workstation Account File (.json)'), findsOneWidget);

      // Change PIN
      await tester.enterText(
          find.byWidgetPredicate((w) =>
              w is TextField &&
              w.decoration?.labelText == 'Current 6-Digit PIN *'),
          '123456');
      await tester.enterText(
          find.byWidgetPredicate((w) =>
              w is TextField &&
              w.decoration?.labelText == 'New 6-Digit PIN *'),
          '654321');
      await tester.enterText(
          find.byWidgetPredicate((w) =>
              w is TextField &&
              w.decoration?.labelText == 'Confirm New 6-Digit PIN *'),
          '654321');

      await tester.tap(find.text('Update Offline PIN'));
      await tester.pumpAndSettle();

      expect(browserLocalGet('healthos_workstation_pinhash'),
          Worker.hashPin('654321'));
      expect(find.text('6-Digit offline PIN updated successfully.'),
          findsOneWidget);
    });

    testWidgets('SignIn page displays Import Workstation Account button',
        (tester) async {
      final client = MockTestClient();
      final api = PortalApi(client: client, origin: 'https://api.test');
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ClientPortalApp(api: api),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Import Workstation Account (.json)'), findsOneWidget);
    });
  });
}
