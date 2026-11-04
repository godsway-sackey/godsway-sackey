import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_centre_app/src/app.dart';
import 'package:health_centre_app/src/core/data/health_centre_local_store.dart';
import 'package:health_centre_app/src/core/data/evaluation_fixtures.dart';
import 'package:health_centre_app/src/features/auth/presentation/login_screen.dart';
import 'package:health_centre_app/gs_healthos_onboarding.dart';
import 'package:health_centre_app/src/modules/client_portal/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    resetBrowserStubStorage();
    SharedPreferences.setMockInitialValues({});
    await HealthCentreLocalStore.instance.init();
    await HealthCentreLocalStore.instance.clearAll();
    await OnboardingService.instance.init();
    await OnboardingService.instance.logout();
  });

  testWidgets('New device opens unified HealthOS email onboarding rather than Staff Access',
      (tester) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(() => tester.view.resetPhysicalSize());
    await tester.pumpWidget(const HealthOsEmrApp());
    await tester.pumpAndSettle();
    expect(find.text('Sign in to your HealthOS account'), findsOneWidget);
    expect(find.text('Returning User — Offline PIN'), findsOneWidget);
    expect(find.text('HealthOS Staff Access'), findsNothing);
  });

  testWidgets('Enrolled station opens same HealthOS entry and offers local PIN on request',
      (tester) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(() => tester.view.resetPhysicalSize());

    final store = HealthCentreLocalStore.instance;
    await store.facility.saveFacility(EvaluationFixtures.sampleFacility);
    await store.workers.saveWorker(EvaluationFixtures.sampleWorker);
    await store.workers.setActiveWorker(EvaluationFixtures.sampleWorker);

    await tester.pumpWidget(const HealthOsEmrApp());
    await tester.pumpAndSettle();
    expect(find.text('Sign in to your HealthOS account'), findsOneWidget);
    expect(await store.workers.getActiveWorker(), isNull);
    await tester.tap(find.text('Returning User — Offline PIN'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('login_username_field')), findsOneWidget);
    expect(find.byKey(const Key('login_password_field')), findsOneWidget);
    expect(find.text('Local offline PIN *'), findsOneWidget);
  });

  testWidgets('Offline token import fails closed without device authorisation',
      (tester) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(MaterialApp(
      home: LoginScreen(
        initialOfflineTokenMode: true,
        onLoginSuccess: () {},
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Offline Device Access'), findsOneWidget);
    await tester.tap(find.byKey(const Key('btn_upload_encrypted_token_file')));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('verified, administrator-approved entitlement'),
      findsOneWidget,
    );
    expect(await HealthCentreLocalStore.instance.facility.getFacility(), isNull);
    expect(await HealthCentreLocalStore.instance.workers.getActiveWorker(), isNull);
  });

  testWidgets('ClientPortal with registered facility opens clinical dashboard directly without Screen 2',
      (tester) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(() => tester.view.resetPhysicalSize());

    resetBrowserStubStorage();
    browserSessionSet(
      'healthos_client_token',
      'eyJhbGciOiJSUzI1NiJ9.eyJzdWIiOiJ1c2VyMTIzIiwiZW1haWxfdmVyaWZpZWQiOnRydWUsImV4cCI6OTk5OTk5OTk5OX0.mock',
    );
    browserLocalSet(
      'healthos_facilities',
      jsonEncode([
        {
          'id': 'fac_godsway_chps',
          'display_name': 'Godsway CHPS',
          'facility_identifier': 'Godsway CHPS',
          'facility_type': 'CHPS_COMPOUND',
          'region': 'Eastern',
          'district': 'Birim South',
          'subdistrict': 'Swedru',
          'location': {'country': 'Ghana', 'community': 'Coppon'},
          'onboarding_state': 'configured',
        }
      ]),
    );

    await tester.pumpWidget(const HealthOsEmrApp());
    await tester.pumpAndSettle();

    expect(find.text('Recent activities'), findsOneWidget);

    await tester.tap(find.text('Facilities').first);
    await tester.pumpAndSettle();

    expect(find.textContaining('Godsway CHPS'), findsWidgets);
    expect(find.text('Add facility'), findsOneWidget);

    // Tap Open Clinical Workspace
    await tester.tap(find.text('Open Clinical Workspace').first);
    await tester.pumpAndSettle();

    // Verify it transitioned directly to the dashboard, NOT Screen 2
    expect(find.text('No facility access yet'), findsNothing);
    expect(find.text('One-time invitation token *'), findsNothing);
    expect(HealthCentreLocalStore.instance.currentFacility?.name, 'Godsway CHPS');
  });

  for (final viewport in [const Size(390, 844), const Size(1280, 900)]) {
    testWidgets('Facility setup returns to admin portal and management at ${viewport.width}px',
        (tester) async {
      tester.view.physicalSize = viewport;
      tester.view.devicePixelRatio = 1;
      addTearDown(() => tester.view.resetPhysicalSize());

      resetBrowserStubStorage();
      browserSessionSet(
        'healthos_client_token',
        'eyJhbGciOiJSUzI1NiJ9.eyJzdWIiOiJ1c2VyMTIzIiwiZW1haWxfdmVyaWZpZWQiOnRydWUsImV4cCI6OTk5OTk5OTk5OX0.mock',
      );

      await tester.pumpWidget(const HealthOsEmrApp());
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('btn_add_facility_overview')), findsOneWidget);
      await tester.tap(find.byKey(const Key('btn_add_facility_overview')));
      await tester.pumpAndSettle();

      expect(find.text('Register a facility'), findsOneWidget);
      await tester.enterText(find.widgetWithText(TextFormField, 'Facility name'), 'New Test CHPS');
      await tester.enterText(find.widgetWithText(TextFormField, 'Unique facility identifier (official or assigned, optional)'), 'CHPS-001');
      await tester.enterText(find.widgetWithText(TextFormField, 'Subdistrict *'), 'Test Sub');
      await tester.enterText(find.widgetWithText(TextFormField, 'Facility Community/Town *'), 'Test Town');
      await tester.ensureVisible(find.text('Register'));
      await tester.tap(find.text('Register'));
      await tester.pumpAndSettle();

      // Verify it saved to HealthCentreLocalStore
      final fac = await HealthCentreLocalStore.instance.facility.getFacility();
      expect(fac, isNotNull);
      expect(fac!.name, 'New Test CHPS');

      // Verify browser localStorage healthos_facilities
      final raw = browserLocalGet('healthos_facilities');
      expect(raw, isNotNull);
      expect(raw, contains('New Test CHPS'));

      // Setup ends inside the administrator portal, with management available.
      expect(find.text('Register a facility'), findsNothing);
      expect(find.text('Facilities and administration'), findsOneWidget);
      for (final destination in ['Overview', 'Facilities', 'Analytics', 'Settings']) {
        expect(find.text(destination), findsWidgets);
      }
      expect(await HealthCentreLocalStore.instance.workers.getActiveWorker(), isNull);
      await tester.ensureVisible(find.text('Manage'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Manage'));
      await tester.pumpAndSettle();
      expect(find.text('Manage New Test CHPS'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Facilities and administration'), findsOneWidget);
    });
  }

  testWidgets('Verified admin switches between Clinical Workspace and Administration without re-login',
      (tester) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(() => tester.view.resetPhysicalSize());

    final store = HealthCentreLocalStore.instance;
    await store.facility.saveFacility(EvaluationFixtures.sampleFacility);
    final adminWorker = EvaluationFixtures.sampleWorker;
    await store.workers.saveWorker(adminWorker);
    await store.workers.setActiveWorker(adminWorker);

    await tester.pumpWidget(const HealthOsEmrApp());
    await tester.pumpAndSettle();

    // Unlock the enrolled station with offline PIN
    await tester.tap(find.text('Returning User — Offline PIN'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('login_password_field')), '123456');
    await tester.tap(find.byKey(const Key('btn_sign_in_submit')));
    await tester.pumpAndSettle();

    // Verify clinical workspace is rendered and shows administration button
    expect(find.byKey(const Key('rail_switch_to_administration')), findsOneWidget);

    // Switch to HealthOS Administration
    await tester.tap(find.byKey(const Key('rail_switch_to_administration')));
    await tester.pumpAndSettle();

    // Now in ClientPortalApp administration
    expect(find.text('HealthOS Overview'), findsOneWidget);
    expect(find.text('Facilities'), findsWidgets);
    expect(find.text('Analytics'), findsWidgets);
    expect(find.text('Settings'), findsWidgets);

    // Return to Clinical Workspace
    expect(find.byKey(const Key('btn_open_clinical_overview')), findsOneWidget);
    await tester.tap(find.byKey(const Key('btn_open_clinical_overview')));
    await tester.pumpAndSettle();

    // Returned to Clinical Workspace dashboard
    expect(find.byKey(const Key('rail_switch_to_administration')), findsOneWidget);
  });
}
