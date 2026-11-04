import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_centre_app/src/app.dart';
import 'package:health_centre_app/src/core/data/health_centre_local_store.dart';
import 'package:health_centre_app/src/core/data/local_storage_adapter.dart';
import 'package:health_centre_app/src/core/data/evaluation_fixtures.dart';
import 'package:health_centre_app/src/features/auth/presentation/login_screen.dart';
import 'package:health_centre_app/src/core/domain/worker.dart';
import 'package:health_centre_app/src/core/domain/facility.dart';
import 'package:health_centre_app/src/features/auth/presentation/local_admin_home.dart';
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


  testWidgets('First-time staff import is separate and fails closed',
      (tester) async {
    tester.view.physicalSize = const Size(320, 850);
    tester.view.devicePixelRatio = 1;
    addTearDown(() => tester.view.resetPhysicalSize());
    addTearDown(() => tester.view.resetDevicePixelRatio());
    await tester.pumpWidget(const HealthOsEmrApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('first_launch_join_facility_button')));
    await tester.pumpAndSettle();
    expect(find.text('Import staff access'), findsWidgets);
    final importButton = find.byKey(const Key('healthos_import_access_pending'));
    expect(importButton, findsOneWidget);
    expect(tester.widget<FilledButton>(importButton).onPressed, isNull);
    expect(await HealthCentreLocalStore.instance.workers.getActiveWorker(), isNull);
  });

  testWidgets('admin-first setup verifies PIN and opens administration without a site',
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
    expect(find.text('Create administrator'), findsWidgets);
    expect(find.byKey(const Key('local_facility_name')), findsNothing);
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
    expect(await store.workers.getWorkers(), isEmpty);
    expect(find.text('PINs do not match.'), findsOneWidget);
    await tester.enterText(
        find.byKey(const Key('local_admin_confirm_pin')), '246810');
    await tester.ensureVisible(find.byKey(const Key('local_setup_create')));
    await tester.tap(find.byKey(const Key('local_setup_create')));
    await tester.pumpAndSettle();
    final workers = await store.workers.getWorkers();
    expect(await store.facility.getFacility(), isNull);
    expect(workers, hasLength(1));
    expect(workers.single.username, 'site.admin');
    expect(workers.single.role, 'HealthOS Administrator');
    expect(workers.single.pinHash, startsWith('pbkdf2-sha256:'));
    expect(workers.single.pinHash, isNot(contains('246810')));
    expect(workers.single.verifyPin('246810'), isTrue);
    expect(workers.single.verifyPin('123456'), isFalse);
    expect((await store.workers.getActiveWorker())?.username, 'site.admin');
    expect(find.byKey(const Key('healthos_local_admin_home')), findsOneWidget);
    expect(find.text('HealthOS Overview'), findsOneWidget);
    expect(find.text('Registered Facilities'), findsOneWidget);
    expect(find.text('Staff & Access'), findsNothing);
    expect(find.text('Workstations'), findsNothing);
    expect(find.text('Administration Settings'), findsNothing);
    expect(find.byKey(const Key('healthos_admin_top_settings')),
        findsOneWidget);
    expect(find.text('Welcome, Test Administrator'), findsNothing);
    expect(find.text('How will you use HealthOS?'), findsNothing);
    expect(find.byKey(const Key('healthos_enrolled_station_login')),
        findsNothing);

    await tester.tap(find.byKey(const Key('healthos_admin_add_facility')));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.byKey(const Key('healthos_admin_facility_name')), 'Synthetic CHPS');
    // Required reporting hierarchy must be entered in administration, not
    // during the one-time administrator/PIN creation screen.
    await tester.ensureVisible(find.byKey(const Key('healthos_admin_save_facility')));
    await tester.tap(find.byKey(const Key('healthos_admin_save_facility')));
    await tester.pumpAndSettle();
    expect(await store.facility.getFacility(), isNull);
    expect(find.text('Enter the region.'), findsOneWidget);
    expect(find.text('Enter the district.'), findsOneWidget);
    expect(find.text('Enter the sub-district.'), findsOneWidget);
    expect(find.text('Enter the community.'), findsOneWidget);

    await tester.enterText(
        find.byKey(const Key('healthos_admin_region')), 'Eastern');
    await tester.enterText(
        find.byKey(const Key('healthos_admin_district')), 'Achiase');
    await tester.enterText(
        find.byKey(const Key('healthos_admin_subdistrict')), 'Achiase Central');
    await tester.enterText(
        find.byKey(const Key('healthos_admin_community')), 'Achiase');
    await tester.enterText(
        find.byKey(const Key('healthos_admin_location')), 'Near main market');
    await tester.ensureVisible(find.byKey(const Key('healthos_admin_ownership')));
    await tester.tap(find.byKey(const Key('healthos_admin_ownership')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Private').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('healthos_admin_save_facility')));
    await tester.tap(find.byKey(const Key('healthos_admin_save_facility')));
    await tester.pumpAndSettle();
    expect((await store.facility.getFacility())?.name, 'Synthetic CHPS');
    final primary = (await store.facility.getFacility())!;
    expect(primary.facilityType, 'CHPS_COMPOUND');
    expect(primary.ownership, 'Private');
    expect(primary.region, 'Eastern');
    expect(primary.district, 'Achiase');
    expect(primary.subdistrict, 'Achiase Central');
    expect(primary.community, 'Achiase');
    expect(primary.locationDescription, 'Near main market');
    // Editing an existing facility keeps the canonical clinical identity.
    await tester.ensureVisible(
        find.byKey(Key('healthos_edit_facility_${primary.id}')));
    await tester.tap(find.byKey(Key('healthos_edit_facility_${primary.id}')));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.byKey(const Key('healthos_admin_community')), 'Achiase Central');
    await tester.enterText(
        find.byKey(const Key('healthos_admin_location')), 'By the lorry park');
    await tester.ensureVisible(find.byKey(const Key('healthos_admin_save_facility')));
    await tester.tap(find.byKey(const Key('healthos_admin_save_facility')));
    await tester.pumpAndSettle();
    final edited = (await store.facility.getFacility())!;
    expect(edited.id, primary.id);
    expect(edited.community, 'Achiase Central');
    expect(edited.locationDescription, 'By the lorry park');
    expect((await store.workers.getWorkers()).single.id, workers.single.id);
    await tester.ensureVisible(find.byKey(const Key('healthos_facility_settings')));
    await tester.tap(find.byKey(const Key('healthos_facility_settings')));
    await tester.pumpAndSettle();
    for (final setting in const [
      'facility_epi_targets_card', 'facility_lab_charges_card',
      'facility_fp_tariffs_card', 'facility_seed_commodities_card',
    ]) {
      expect(find.byKey(Key(setting)), findsOneWidget);
    }
    await tester.pageBack();
    await tester.pumpAndSettle();
    // The canonical typed facility JSON is the reporting source for the
    // provisioned clinical station; no schema field may be dropped.
    final decodedPrimary = Facility.fromJson(primary.toJson());
    expect(decodedPrimary.name, 'Synthetic CHPS');
    expect(decodedPrimary.ownership, 'Private');
    expect(decodedPrimary.region, 'Eastern');
    expect(decodedPrimary.district, 'Achiase');
    expect(decodedPrimary.subdistrict, 'Achiase Central');
    expect(decodedPrimary.community, 'Achiase');
    expect(decodedPrimary.locationDescription, 'Near main market');
    expect(find.byKey(const Key('healthos_open_primary_clinical')),
        findsOneWidget);
    expect(find.byKey(const Key('healthos_admin_add_facility')), findsOneWidget);
    final button = tester.widget<FilledButton>(
        find.byKey(const Key('healthos_admin_add_facility')));
    expect(button.onPressed, isNotNull); // Additional site is directory-only.
    // A second registered facility remains a directory entry; it must not
    // overwrite the first facility's clinical store or staff accounts.
    await tester.ensureVisible(find.byKey(const Key('healthos_admin_add_facility')));
    await tester.tap(find.byKey(const Key('healthos_admin_add_facility')));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.byKey(const Key('healthos_admin_facility_name')), 'Second CHPS');
    await tester.enterText(
        find.byKey(const Key('healthos_admin_region')), 'Eastern');
    await tester.enterText(
        find.byKey(const Key('healthos_admin_district')), 'Birim South');
    await tester.enterText(
        find.byKey(const Key('healthos_admin_subdistrict')), 'Sub Two');
    await tester.enterText(
        find.byKey(const Key('healthos_admin_community')), 'Town Two');
    await tester.ensureVisible(find.byKey(const Key('healthos_admin_save_facility')));
    await tester.tap(find.byKey(const Key('healthos_admin_save_facility')));
    await tester.pumpAndSettle();
    expect((await store.facility.getFacility())?.id, primary.id);
    expect(find.text('Second CHPS'), findsOneWidget);
    expect(find.textContaining('Directory only'), findsOneWidget);
    expect(find.byKey(const Key('healthos_open_primary_clinical')),
        findsOneWidget);


    // On return, verified administrators open the clinical shell and can
    // switch to the Administration module without a second login.
    await tester.tap(find.byKey(const Key('healthos_admin_sign_out')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('healthos_local_facility_setup')), findsNothing);
    expect(find.byKey(const Key('healthos_first_launch')), findsNothing);
    expect(find.byKey(const Key('healthos_enrolled_station_login')),
        findsOneWidget);
    await tester.enterText(
        find.byKey(const Key('healthos_simple_username')), 'site.admin');
    await tester.enterText(
        find.byKey(const Key('healthos_simple_pin')), '246810');
    await tester.tap(find.byKey(const Key('healthos_simple_unlock')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('healthos_local_admin_home')), findsNothing);
    expect(find.byKey(const Key('btn_switch_to_administration')), findsOneWidget);
    await tester.tap(find.byKey(const Key('btn_switch_to_administration')));
    await tester.pumpAndSettle();
    expect(find.text('HealthOS Overview'), findsOneWidget);
    await tester.tap(find.byKey(const Key('admin_overview_facilities')));
    await tester.pumpAndSettle();
    expect(find.text('Synthetic CHPS'), findsOneWidget);
    expect(find.textContaining('Eastern / Achiase / Achiase Central'),
        findsOneWidget);
  });

  testWidgets('admin settings and local user management use shared access UI',
      (tester) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(() => tester.view.resetPhysicalSize());
    addTearDown(() => tester.view.resetDevicePixelRatio());

    final store = HealthCentreLocalStore.instance;
    await store.facility.saveFacility(EvaluationFixtures.sampleFacility);
    await store.workers.saveWorker(Worker(
      id: 'local-owner',
      displayName: 'Admin',
      username: 'owner',
      pinHash: Worker.hashPin('246810'),
      role: 'HealthOS Administrator',
      permissions: WorkerPermission.values,
    ));

    await tester.pumpWidget(const HealthOsEmrApp());
    await tester.pumpAndSettle();
    await tester.enterText(
        find.byKey(const Key('healthos_simple_username')), 'owner');
    await tester.enterText(
        find.byKey(const Key('healthos_simple_pin')), '246810');
    await tester.tap(find.byKey(const Key('healthos_simple_unlock')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('btn_switch_to_administration')), findsOneWidget);
    await tester.tap(find.byKey(const Key('btn_switch_to_administration')));
    await tester.pumpAndSettle();
    expect(find.text('HealthOS Overview'), findsOneWidget);
    expect(find.text('Staff & Access'), findsNothing);
    expect(find.text('Workstations'), findsNothing);
    expect(find.text('Recent Activity'), findsNothing);
    expect(find.text('Administration Settings'), findsNothing);
    expect(find.byKey(const Key('healthos_admin_top_settings')),
        findsOneWidget);
    expect(find.text('Analytics'), findsNothing);

    // The existing clinical facility is authoritative, and accounts are
    // managed through the shared settings UI, not a second auth service.
    await tester.tap(find.byKey(const Key('healthos_admin_top_settings')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('healthos_shared_account_settings')),
        findsOneWidget);
    expect(find.byKey(const Key('gs_access_profile_tile')), findsOneWidget);
    expect(find.byKey(const Key('gs_access_users_tile')), findsOneWidget);

    await tester.tap(find.byKey(const Key('gs_access_users_tile')));
    await tester.pumpAndSettle();
    expect(find.text('User Management'), findsWidgets);
    await tester.tap(find.byKey(const Key('healthos_add_user')));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.byKey(const Key('healthos_user_name')), 'Ada Nurse');
    await tester.enterText(
        find.byKey(const Key('healthos_user_username')), 'nurse.ada');
    await tester.enterText(
        find.byKey(const Key('healthos_user_pin')), '135790');
    await tester.enterText(
        find.byKey(const Key('healthos_user_confirm_pin')), '135790');
    // Routine non-admin account creation uses the existing verified session.
    expect(find.byKey(const Key('healthos_user_admin_pin')), findsNothing);
    await tester.ensureVisible(find.byKey(const Key('healthos_save_user')));
    await tester.tap(find.byKey(const Key('healthos_save_user')));
    await tester.pumpAndSettle();

    final users = await store.workers.getWorkers();
    final nurse = users.singleWhere((worker) =>
        worker.username == 'nurse.ada');
    expect(nurse.displayName, 'Ada Nurse');
    expect(nurse.verifyPin('135790'), isTrue);
    expect(nurse.verifyPin('246810'), isFalse);
    expect(nurse.permissions, contains(WorkerPermission.patientRead));
    expect(nurse.isAdmin, isFalse);
    expect((await store.facility.getFacility())?.id,
        EvaluationFixtures.sampleFacility.id);

    // A newly created clinical user signs in on this device and enters the
    // same EMR shell, without inheriting any administrator controls.
    await tester.pageBack(); // User Management → Settings
    await tester.pumpAndSettle();
    await tester.pageBack(); // Settings → Administration
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('healthos_admin_sign_out')));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.byKey(const Key('healthos_simple_username')), 'nurse.ada');
    await tester.enterText(
        find.byKey(const Key('healthos_simple_pin')), '135790');
    await tester.tap(find.byKey(const Key('healthos_simple_unlock')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('btn_switch_to_administration')), findsNothing);
    expect(find.byKey(const Key('rail_switch_to_administration')), findsNothing);
    expect(find.byKey(const Key('app_bar_settings_btn')), findsOneWidget);
    await tester.tap(find.byKey(const Key('app_bar_settings_btn')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('gs_access_profile_tile')), findsOneWidget);
    expect(find.byKey(const Key('gs_access_users_tile')), findsNothing);
  });

  testWidgets('legacy multi-site metadata remains viewable but cannot '
      'create another clinical facility', (tester) async {
    final admin = Worker(
      id: 'legacy-admin',
      displayName: 'Legacy Admin',
      username: 'legacy.admin',
      pinHash: Worker.hashPin('246810'),
      role: 'HealthOS Administrator',
      permissions: WorkerPermission.values,
    );
    final savedDirectory = jsonEncode({
      'schema': 1,
      'mode': 'multi',
      'organisation': 'Legacy Network',
      'sites': [
        {
          'id': 'site-one', 'name': 'Site One',
          'type': 'HEALTH_CENTRE', 'ownership': 'Government',
          'region': 'Eastern', 'district': 'Achiase',
          'subdistrict': 'Achiase Central',
        },
        {
          'id': 'site-two', 'name': 'Site Two',
          'type': 'CHPS_COMPOUND', 'ownership': 'Private',
          'region': 'Greater Accra', 'district': 'Accra',
          'subdistrict': 'Osu',
        },
      ],
    });
    await LocalStorageAdapter.setString(
        'healthos_admin_site_directory_v1', savedDirectory);
    await tester.pumpWidget(MaterialApp(
      home: HealthOsLocalAdminHome(
        administrator: admin,
        primaryFacility: null,
        onPrimaryFacilityAdded: (_) async {},
        onOpenClinical: () {},
        onSignOut: () async {},
      ),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('admin_overview_facilities')));
    await tester.pumpAndSettle();
    expect(find.text('Site One'), findsOneWidget);
    expect(find.text('Site Two'), findsOneWidget);
    expect(find.text('Multiple sites'), findsNothing);
    final add = tester.widget<FilledButton>(
        find.byKey(const Key('healthos_admin_add_facility')));
    expect(add.onPressed, isNotNull);
    expect(await LocalStorageAdapter.getString(
        'healthos_admin_site_directory_v1'), savedDirectory);
  });

  testWidgets('previously created facility administrator returns to administration',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(() => tester.view.resetPhysicalSize());
    addTearDown(() => tester.view.resetDevicePixelRatio());
    final store = HealthCentreLocalStore.instance;
    await store.facility.saveFacility(EvaluationFixtures.sampleFacility);
    await store.workers.saveWorker(Worker(
      id: 'previous-admin',
      displayName: 'Existing Test Admin',
      username: 'previous.admin',
      pinHash: Worker.hashPin('246810'),
      role: 'Facility Administrator',
      permissions: WorkerPermission.values,
    ));
    await tester.pumpWidget(const HealthOsEmrApp());
    await tester.pumpAndSettle();
    await tester.enterText(
        find.byKey(const Key('healthos_simple_username')), 'previous.admin');
    await tester.enterText(
        find.byKey(const Key('healthos_simple_pin')), '246810');
    await tester.tap(find.byKey(const Key('healthos_simple_unlock')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('healthos_local_admin_home')), findsNothing);
    expect(find.byKey(const Key('btn_switch_to_administration')), findsOneWidget);
    await tester.tap(find.byKey(const Key('btn_switch_to_administration')));
    await tester.pumpAndSettle();
    expect(find.text('HealthOS Overview'), findsOneWidget);
    await tester.tap(find.byKey(const Key('admin_overview_facilities')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('healthos_open_primary_clinical')),
        findsOneWidget);
    expect(find.text('Quick Actions'), findsNothing);
  });

  for (final width in [320.0, 390.0]) {
    testWidgets('compact admin settings fit ${width.toInt()}px at 2x text',
        (tester) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(() => tester.view.resetPhysicalSize());
      addTearDown(() => tester.view.resetDevicePixelRatio());

      final admin = Worker(
        id: 'synthetic-admin',
        displayName: 'Demo Admin',
        username: 'demo',
        pinHash: Worker.hashPin('246810'),
        role: 'HealthOS Administrator',
        permissions: WorkerPermission.values,
      );
      final store = HealthCentreLocalStore.instance;
      await store.workers.saveWorker(admin);
      await store.workers.setActiveWorker(admin);

      await tester.pumpWidget(MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: const TextScaler.linear(2)),
          child: child!,
        ),
        home: HealthOsLocalAdminHome(
          administrator: admin,
          primaryFacility: null,
          onPrimaryFacilityAdded: (_) async {},
          onOpenClinical: () {},
          onSignOut: () async {},
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.text('HealthOS Overview'), findsOneWidget);
      expect(find.text('How will you use HealthOS?'), findsNothing);
      expect(find.text('Workstations'), findsNothing);
      expect(find.text('Multiple sites'), findsNothing);

      await tester.tap(find.byKey(const Key('healthos_admin_top_settings')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('gs_access_profile_tile')), findsOneWidget);
      expect(find.byKey(const Key('gs_access_users_tile')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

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
    const old = Worker(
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
    expect(find.byKey(const Key('healthos_simple_username')), findsOneWidget);
    expect(find.byKey(const Key('healthos_simple_pin')), findsOneWidget);
    expect(find.text('Select your account and enter your offline PIN'),
        findsOneWidget);

    await tester.enterText(
        find.byKey(const Key('healthos_simple_username')), 'emmanuel.boateng');
    await tester.enterText(
        find.byKey(const Key('healthos_simple_pin')), 'incorrect');
    await tester.tap(find.byKey(const Key('healthos_simple_unlock')));
    await tester.pumpAndSettle();
    expect(await store.workers.getActiveWorker(), isNull);
    expect(find.text('Unlock'), findsOneWidget);

    await tester.enterText(
        find.byKey(const Key('healthos_simple_pin')), '123456');
    await tester.tap(find.byKey(const Key('healthos_simple_unlock')));
    await tester.pumpAndSettle();
    expect((await store.workers.getActiveWorker())?.username,
        'emmanuel.boateng');
    expect(find.byKey(const Key('healthos_enrolled_station_login')),
        findsNothing);
  });


  testWidgets('Returning user can inspect gated import and return to PIN',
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
    expect(find.byKey(const Key('healthos_login_keypad')), findsOneWidget);
    await tester.tap(find.byKey(const Key('healthos_simple_import_access')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('healthos_import_access_pending')),
        findsOneWidget);
    expect(await store.workers.getActiveWorker(), isNull);
    await tester.tap(find.byTooltip('Back to device access'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('healthos_simple_username')), findsOneWidget);
    expect(find.byKey(const Key('healthos_simple_pin')), findsOneWidget);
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


  testWidgets('Browser metadata does not replace offline facility setup',
      (tester) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(() => tester.view.resetPhysicalSize());
    resetBrowserStubStorage();
    browserSessionSet('healthos_client_token', 'forged-session');
    browserLocalSet('healthos_facilities', jsonEncode([
      {'id': 'fake-facility', 'display_name': 'Not Registered'}
    ]));
    await tester.pumpWidget(const HealthOsEmrApp());
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('healthos_first_launch')), findsOneWidget);
    expect(find.byKey(const Key('first_launch_sign_in_button')), findsNothing);
    expect(await HealthCentreLocalStore.instance.facility.getFacility(), isNull);
    expect(await HealthCentreLocalStore.instance.workers.getActiveWorker(),
        isNull);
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

    // Restart clears the stale active session; authenticate again locally.
    expect(find.byKey(const Key('healthos_enrolled_station_login')),
        findsOneWidget);
    await tester.enterText(
        find.byKey(const Key('healthos_simple_username')), 'emmanuel.boateng');
    await tester.enterText(
        find.byKey(const Key('healthos_simple_pin')), '123456');
    await tester.tap(find.byKey(const Key('healthos_simple_unlock')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('rail_switch_to_administration')), findsOneWidget);
    await tester.tap(find.byKey(const Key('rail_switch_to_administration')));
    await tester.pumpAndSettle();

    // The local admin console replaces duplicated ClientPortal Quick Actions.
    expect(find.byKey(const Key('healthos_local_admin_home')), findsOneWidget);
    expect(find.text('Administration'), findsOneWidget);
    expect(find.text('HealthOS Overview'), findsOneWidget);
    expect(find.text('Facilities'), findsOneWidget);
    expect(find.text('Quick Actions'), findsNothing);
    await tester.tap(find.byKey(const Key('admin_overview_facilities')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('healthos_open_primary_clinical')),
        findsOneWidget);

    await tester.tap(find.byKey(const Key('healthos_open_primary_clinical')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('rail_switch_to_administration')), findsOneWidget);
  });
}
