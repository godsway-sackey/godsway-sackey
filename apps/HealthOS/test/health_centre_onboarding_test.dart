import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_centre_app/src/app.dart';
import 'package:health_centre_app/src/config/starter_config.dart';
import 'package:health_centre_app/src/presentation/screens/more_screen.dart';
import 'package:health_centre_app/gs_healthos_onboarding.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await OnboardingService.instance.init();
  });

  testWidgets('Fresh EMR installation opens the production OIDC setup path',
      (tester) async {
    tester.view.physicalSize = const Size(1000, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(const HealthCentreApp(forceOnboarding: true));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('healthos_first_launch')), findsOneWidget);
    expect(find.byKey(const Key('first_launch_setup_facility_button')),
        findsOneWidget);
    expect(find.byKey(const Key('first_launch_join_facility_button')),
        findsOneWidget);
    // Local setup no longer requires a Firebase or OIDC account.
    expect(find.byKey(const Key('btn_firebase_sign_in')), findsNothing);
    expect(find.byKey(const Key('btn_oidc_sign_in')), findsNothing);
  });

  testWidgets(
      'More screen displays Facility Administration and can open workspace',
      (tester) async {
    tester.view.physicalSize = const Size(1024, 768);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      const MaterialApp(home: MoreScreen(facility: evaluationFacility)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Facility Administration & Governance'), findsOneWidget);
    expect(find.byKey(const Key('btn_open_hc_admin')), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('btn_open_hc_admin')));
    await tester.tap(find.byKey(const Key('btn_open_hc_admin')));
    await tester.pumpAndSettle();

    expect(find.byType(FacilityAdminWorkspace), findsOneWidget);
  });
}
