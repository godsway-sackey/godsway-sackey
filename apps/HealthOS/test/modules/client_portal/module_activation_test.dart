import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_centre_app/src/modules/client_portal/main.dart';
import 'package:health_centre_app/src/core/security/clinical_licence_access.dart';

class _FakePortalApi extends PortalApi {
  _FakePortalApi() : super(origin: 'https://test.local') {
    token = 'test_token';
  }

  final List<Map<String, dynamic>> requestsMade = [];

  @override
  Future<Map<String, dynamic>> request(
    String path, {
    String method = 'GET',
    Map<String, dynamic>? body,
  }) async {
    requestsMade.add({'path': path, 'method': method, 'body': body});

    if (path == '/onboarding/status') {
      return {
        'facilities': [
          {
            'id': 'facility-test-101',
            'display_name': 'Achiase Health Centre',
            'facility_identifier': 'AHC-01',
            'facility_type': 'HEALTH_CENTRE',
            'region': 'Eastern',
            'district': 'Achiase',
          }
        ]
      };
    }
    if (path.contains('/staff') && method == 'GET') {
      return {'items': []};
    }
    if (path.contains('/devices') && method == 'GET') {
      return {'items': []};
    }
    if (path.contains('/licence') && method == 'GET') {
      return {'status': 'active', 'tier': 'community'};
    }
    if (path.contains('/backup-settings') && method == 'GET') {
      return {'enabled': true};
    }
    if (path.contains('/service-requests') && method == 'GET') {
      return {'items': []};
    }
    if (path.contains('/modules') && method == 'GET') {
      return {'modules': []};
    }
    if (path.contains('/activate-module') && method == 'POST') {
      return {
        'ok': true,
        'module_code': body?['module_code'],
        'enabled': true,
      };
    }
    return {};
  }
}

void main() {
  testWidgets('Clicking Activate opens inline 16-character code field and verifies online', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1400, 3500);
    addTearDown(tester.view.reset);

    final api = _FakePortalApi();

    // Ensure HIV is inactive initially
    await ClinicalLicenceAccess.instance.setGroupActive('hiv', false);

    await tester.pumpWidget(
      ClientPortalApp(
        api: api,
        initiallyAuthenticated: true,
      ),
    );
    await tester.pumpAndSettle();

    // Navigate to Facilities tab
    await tester.tap(find.text('Facilities').first);
    await tester.pumpAndSettle();

    // Tap Manage on the facility
    await tester.tap(find.text('Manage').first);
    await tester.pumpAndSettle();

    // Verify "Enter a 16-digit activation code" standalone button is NOT present
    expect(find.text('Enter a 16-digit activation code'), findsNothing);

    // Verify only ONE service request button is present
    expect(find.text('Request a custom feature'), findsNothing);
    expect(find.text('Request a professional service or customisation'), findsOneWidget);

    // Find the Activate button for HIV or an inactive module
    final activateButtons = find.widgetWithText(FilledButton, 'Activate');
    expect(activateButtons, findsWidgets);

    // Tap Activate on the first inactive module
    await tester.tap(activateButtons.first);
    await tester.pumpAndSettle();

    // Inline field is now open
    expect(find.textContaining('Enter 16-character activation code for'), findsOneWidget);
    final confirmBtn = find.text('Confirm Activation');
    expect(confirmBtn, findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);

    // Try submitting empty / invalid code
    await tester.tap(confirmBtn);
    await tester.pumpAndSettle();
    expect(find.text('Activation code must be 16 alphanumeric characters.'), findsOneWidget);

    // Enter a valid 16-character code
    final codeField = find.byType(TextField).last;
    await tester.enterText(codeField, 'HO8K-92M4-PL7Q-33WX');
    await tester.pumpAndSettle();

    // Tap Confirm Activation
    await tester.tap(confirmBtn);
    await tester.pumpAndSettle();

    // Verify request was sent to /facilities/:id/activate-module
    final actReq = api.requestsMade.firstWhere(
      (r) => r['path'] == '/facilities/facility-test-101/activate-module',
      orElse: () => {},
    );
    expect(actReq.isNotEmpty, isTrue);
    expect(actReq['body']['activation_code'], 'HO8K-92M4-PL7Q-33WX');

    // Inline field closed after successful activation
    expect(find.text('Confirm Activation'), findsNothing);
  });
}
