import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_centre_app/src/app.dart';
import 'package:health_centre_app/src/config/starter_config.dart';
import 'package:health_centre_app/src/presentation/screens/more_screen.dart';
import 'package:gs_healthos_onboarding/gs_healthos_onboarding.dart';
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

    expect(find.text('Choose your facility type'), findsNothing);
    expect(find.text('Set Up a New Facility'), findsOneWidget);
    expect(find.textContaining('Register a New Facility'), findsOneWidget);
    expect(find.byKey(const Key('initial_join_invitation_field')), findsNothing);
    expect(
        find.byWidgetPredicate((w) =>
            w.key == const Key('btn_firebase_sign_in') ||
            w.key == const Key('btn_oidc_sign_in')),
        findsOneWidget);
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
