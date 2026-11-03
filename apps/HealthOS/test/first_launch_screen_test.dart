import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_centre_app/src/app.dart';
import 'package:health_centre_app/src/core/data/health_centre_local_store.dart';
import 'package:health_centre_app/src/core/data/evaluation_fixtures.dart';
import 'package:health_centre_app/src/features/auth/presentation/login_screen.dart';
import 'package:health_centre_app/src/core/domain/worker.dart';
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

  testWidgets('New device offers local setup and join, not email-first login',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(() => tester.view.resetPhysicalSize());
    addTearDown(() => tester.view.resetDevicePixelRatio());
    await tester.pumpWidget(const HealthOsEmrApp());
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('healthos_first_launch')), findsOneWidget);
    expect(find.byKey(const Key('first_launch_setup_facility_button')),
        findsOneWidget);
    expect(find.byKey(const Key('first_launch_join_facility_button')),
        findsOneWidget);
    expect(find.text('Sign in to your HealthOS account'), findsNothing);
    expect(await HealthCentreLocalStore.instance.workers.getActiveWorker(), isNull);
  });

  testWidgets('Joining a site does not pretend that LAN pairing exists',
      (tester) async {
    tester.view.physicalSize = const Size(320, 850);
    tester.view.devicePixelRatio = 1;
    addTearDown(() => tester.view.resetPhysicalSize());
    addTearDown(() => tester.view.resetDevicePixelRatio());

    await tester.pumpWidget(const HealthOsEmrApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('first_launch_join_facility_button')));
    await tester.pumpAndSettle();
    expect(find.text('Join an authorised facility'), findsOneWidget);
    expect(find.textContaining('not available in this preview'),
        findsOneWidget);
    expect(find.text('Sign in to your HealthOS account'), findsNothing);
    expect(await HealthCentreLocalStore.instance.workers.getActiveWorker(),
        isNull);
    await tester.ensureVisible(
      find.byKey(const Key('healthos_verified_join_account')));
    await tester.tap(find.byKey(const Key('healthos_verified_join_account')));
    await tester.pumpAndSettle();
    expect(find.text('Sign in to your HealthOS account'), findsOneWidget);
  });

  testWidgets('Local facility setup saves only PBKDF2 credentials, then requires PIN',
      (tester) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(() => tester.view.resetPhysicalSize());
    addTearDown(() => tester.view.resetDevicePixelRatio());
    final store = HealthCentreLocalStore.instance;
    await tester.pumpWidget(const HealthOsEmrApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('first_launch_setup_facility_button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('healthos_local_facility_setup')), findsOneWidget);
    await tester.enterText(
        find.byKey(const Key('local_facility_name')), 'Synthetic CHPS');
    await tester.tap(find.byKey(const Key('local_facility_continue')));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.byKey(const Key('local_admin_name')), 'Test Administrator');
    await tester.enterText(
        find.byKey(const Key('local_admin_username')), 'site.admin');
    await tester.enterText(
        find.byKey(const Key('local_admin_pin')), '246810');
    await tester.enterText(
        find.byKey(const Key('local_admin_confirm_pin')), '123456');
    await tester.ensureVisible(find.byKey(const Key('local_setup_create')));
    await tester.tap(find.byKey(const Key('local_setup_create')));
    await tester.pumpAndSettle();
    expect(await store.facility.getFacility(), isNull);
    expect(find.text('PINs do not match.'), findsOneWidget);

    await tester.enterText(
        find.byKey(const Key('local_admin_confirm_pin')), '246810');
    await tester.ensureVisible(find.byKey(const Key('local_setup_create')));
    await tester.tap(find.byKey(const Key('local_setup_create')));
    await tester.pumpAndSettle();
    final facility = await store.facility.getFacility();
    final workers = await store.workers.getWorkers();
    expect(facility?.name, 'Synthetic CHPS');
    expect(workers, hasLength(1));
    expect(workers.single.username, 'site.admin');
    expect(workers.single.pinHash, startsWith('pbkdf2-sha256:'));
    expect(workers.single.pinHash, isNot(contains('246810')));
    expect(workers.single.verifyPin('246810'), isTrue);
    expect(workers.single.verifyPin('123456'), isFalse);
    expect(await store.workers.getActiveWorker(), isNull);
    expect(find.byKey(const Key('healthos_enrolled_station_login')),
        findsOneWidget);
    await tester.enterText(
        find.byKey(const Key('login_username_field')), 'site.admin');
    await tester.enterText(
        find.byKey(const Key('login_password_field')), '246810');
    await tester.tap(find.byKey(const Key('btn_sign_in_submit')));
    await tester.pumpAndSettle();
    expect((await store.workers.getActiveWorker())?.username, 'site.admin');
    expect(find.byKey(const Key('healthos_enrolled_station_login')), findsNothing);
  });

  test('PBKDF2 worker PIN uses independent random salts; old raw SHA is rejected',
      () {
    final one = Worker.hashPin('246810');
    final two = Worker.hashPin('246810');
    expect(one, startsWith('pbkdf2-sha256:'));
    expect(one, isNot(two));
    final worker = Worker(
      id: 'synthetic',
      displayName: 'Test',
      username: 'test',
      pinHash: one,
      permissions: const [WorkerPermission.patientRead],
    );
    expect(worker.verifyPin('246810'), isTrue);
    expect(worker.verifyPin('000000'), isFalse);
    final old = Worker(
      id: 'old',
      displayName: 'Legacy',
      username: 'old',
      pinHash: 'cbbc48750debb6e62de6fd000000000000000000000000000000000000000000',
      permissions: const [WorkerPermission.patientRead],
    );
    expect(old.verifyPin('246810'), isFalse);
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
    // Persisted users get the simple offline unlock first, without a portal
    // loop. A remembered active-worker ID is never treated as an active session.
    expect(find.text('Sign in to your HealthOS account'), findsNothing);
    expect(await store.workers.getActiveWorker(), isNull);
    expect(find.byKey(const Key('healthos_enrolled_station_login')),
        findsOneWidget);
    expect(find.byKey(const Key('login_username_field')), findsOneWidget);
    expect(find.byKey(const Key('login_password_field')), findsOneWidget);
    expect(find.text('Local offline PIN *'), findsOneWidget);

    await tester.enterText(
        find.byKey(const Key('login_username_field')), 'emmanuel.boateng');
    await tester.enterText(
        find.byKey(const Key('login_password_field')), 'incorrect');
    await tester.tap(find.byKey(const Key('btn_sign_in_submit')));
    await tester.pumpAndSettle();
    expect(await store.workers.getActiveWorker(), isNull);
    expect(find.text('Unlock Station'), findsOneWidget);

    await tester.enterText(
        find.byKey(const Key('login_password_field')), '123456');
    await tester.tap(find.byKey(const Key('btn_sign_in_submit')));
    await tester.pumpAndSettle();
    expect((await store.workers.getActiveWorker())?.username,
        'emmanuel.boateng');
    expect(find.byKey(const Key('healthos_enrolled_station_login')),
        findsNothing);
  });

  testWidgets('enrolled user can choose online account and return to local PIN',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(() => tester.view.resetPhysicalSize());
    addTearDown(() => tester.view.resetDevicePixelRatio());

    final store = HealthCentreLocalStore.instance;
    await store.facility.saveFacility(EvaluationFixtures.sampleFacility);
    await store.workers.saveWorker(EvaluationFixtures.sampleWorker);

    await tester.pumpWidget(const HealthOsEmrApp());
    await tester.pumpAndSettle();
    expect(find.text('Unlock Station'), findsOneWidget);
    await tester.tap(find.byKey(const Key('btn_back_to_first_launch')));
    await tester.pumpAndSettle();
    expect(find.text('Sign in to your HealthOS account'), findsOneWidget);
    expect(await store.workers.getActiveWorker(), isNull);

    final returnButton = find.text('Returning User — Offline PIN');
    await tester.ensureVisible(returnButton);
    await tester.tap(returnButton);
    await tester.pumpAndSettle();
    expect(find.text('Unlock Station'), findsOneWidget);
    expect(find.byKey(const Key('login_username_field')), findsOneWidget);
    expect(await store.workers.getActiveWorker(), isNull);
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

  testWidgets('unverified browser token and facility metadata never unlock local worker',
      (tester) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(() => tester.view.resetPhysicalSize());

    // A forged session stub and untrusted browser metadata are NOT a local
    // worker's PIN, a verified backend identity, or facility authorisation.
    resetBrowserStubStorage();
    browserSessionSet(
      'healthos_client_token',
      'eyJhbGciOiJSUzI1NiJ9.eyJzdWIiOiJ1c2VyMTIzIiwiZW1haWxfdmVyaWZpZWQiOnRydWUsImV4cCI6OTk5OTk5OTk5OX0.mock',
    );
    browserLocalSet('healthos_facilities', jsonEncode([
      {
        'id': 'fac_godsway_chps',
        'display_name': 'Synthetic CHPS',
        'facility_type': 'CHPS_COMPOUND',
      }
    ]));

    final store = HealthCentreLocalStore.instance;
    await tester.pumpWidget(const HealthOsEmrApp());
    await tester.pumpAndSettle();

    expect(await store.workers.getActiveWorker(), isNull);
    expect(find.byKey(const Key('healthos_enrolled_station_login')),
        findsNothing);
    expect(find.byKey(const Key('rail_switch_to_administration')),
        findsNothing);
  });

  testWidgets('Registering facility in HealthOS persists to local store and storage',
      (tester) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(() => tester.view.resetPhysicalSize());

    resetBrowserStubStorage();
    browserSessionSet(
      'healthos_client_token',
      'eyJhbGciOiJSUzI1NiJ9.eyJzdWIiOiJ1c2VyMTIzIiwiZW1haWxfdmVyaWZpZWQiOnRydWUsImV4cCI6OTk5OTk5OTk5OX0.mock',
    );

    await tester.pumpWidget(const HealthOsEmrApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('first_launch_sign_in_button')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('btn_add_facility_overview')), findsOneWidget);
    await tester.tap(find.byKey(const Key('btn_add_facility_overview')));
    await tester.pumpAndSettle();

    expect(find.text('Register a facility'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextFormField, 'Facility name'), 'New Test CHPS');
    await tester.enterText(find.widgetWithText(TextFormField, 'Unique facility identifier (official or assigned, optional)'), 'CHPS-001');
    await tester.enterText(find.widgetWithText(TextFormField, 'Subdistrict *'), 'Test Sub');
    await tester.enterText(find.widgetWithText(TextFormField, 'Facility Community/Town *'), 'Test Town');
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
  });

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

    // Existing workers open the PIN screen immediately. No portal loop.
    expect(find.byKey(const Key('healthos_enrolled_station_login')),
        findsOneWidget);
    await tester.enterText(find.byKey(const Key('login_username_field')),
        'emmanuel.boateng');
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
