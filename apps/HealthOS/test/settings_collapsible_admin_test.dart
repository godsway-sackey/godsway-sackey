import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:health_centre_app/src/features/settings/presentation/settings_screen.dart';
import 'package:health_centre_app/src/core/data/health_centre_local_store.dart';
import 'package:health_centre_app/src/core/domain/facility.dart';
import 'package:health_centre_app/src/core/domain/worker.dart';
import 'package:health_centre_app/gs_healthos_core.dart';
import 'package:health_centre_app/gs_healthos_onboarding.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await HealthCentreLocalStore.instance.clearAll();

    final facility = Facility(
      id: 'fac-001',
      name: 'Amansie Central Health Centre',
      district: 'Amansie Central',
      community: 'Jacobu',
      createdAt: DateTime(2026, 1, 1),
    );
    await HealthCentreLocalStore.instance.facility.saveFacility(facility);

    final adminWorker = Worker(
      id: 'w-admin-1',
      displayName: 'Emmanuel Boateng',
      username: 'eboateng',
      pinHash: Worker.hashPin('123456'),
      role: 'Facility Administrator',
      permissions: const [
        WorkerPermission.facilityManage,
        WorkerPermission.patientRead,
      ],
      active: true,
    );
    await HealthCentreLocalStore.instance.workers.saveWorker(adminWorker);
    await HealthCentreLocalStore.instance.workers.setActiveWorker(adminWorker);

    // Initialize OnboardingService with facility & staff
    const onboardingFacility = OnboardingFacility(
      id: 'fac-001',
      name: 'Amansie Central Health Centre',
      identifier: 'HC-AC-001',
      tier: FacilityTier.healthCentre,
      region: 'Ashanti',
      district: 'Amansie Central',
      subdistrict: 'Jacobu',
      communityOrTown: 'Jacobu',
      contactPhone: '0240000000',
      contactEmail: 'info@amansiehc.gov.gh',
      isOnboarded: true,
    );

    const staff = StaffMember(
      id: 'staff-1',
      name: 'Emmanuel Boateng',
      username: 'eboateng',
      pin: '123456',
      professionalRole: 'Facility Administrator',
      permissions: {'facility.manage', 'facility.admin', 'facility.write', '*'},
      isInitialAdmin: true,
      isActive: true,
    );

    await OnboardingService.instance.completeOnboarding(
      const OnboardingState(
        facility: onboardingFacility,
        initialAdmin: staff,
        staffMembers: [staff],
        isCompleted: true,
      ),
    );
  });

  testWidgets('Clinical Settings retains profile and data tools, with governance in administration',
      (tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      MaterialApp(
        home: SettingsScreen(
          onNavigate: (_) {},
          onResetData: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Settings & Profile'), findsOneWidget);
    expect(
      find.text('Facility Governance & Tariffs Provisioning'),
      findsOneWidget,
    );
    expect(find.text('SYSTEM & DATA TOOLS'), findsOneWidget);
    expect(
      find.text('User Profile & Workstation Security'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('settings_user_profile')), findsOneWidget);
    expect(find.byKey(const Key('settings_data_management')), findsOneWidget);
    expect(find.byKey(const Key('settings_training_data')), findsOneWidget);

    // Facility governance is administered from the dedicated portal rather
    // than repeated as a set of direct clinical Settings tabs.
    expect(find.byKey(const Key('settings_governance_0')), findsNothing);

    await tester.tap(find.byKey(const Key('settings_training_data')));
    await tester.pumpAndSettle();
    expect(find.text('TRAINING & EVALUATION SANDBOX'), findsOneWidget);
    expect(find.byKey(const Key('btn_seed_training_data')), findsOneWidget);
    expect(find.byKey(const Key('btn_clear_training_data')), findsOneWidget);
  });

  testWidgets('Facility administration opens grouped phone sections and returns to menu',
      (tester) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      MaterialApp(
        home: FacilityAdminWorkspace(
          currentWorker: OnboardingService.instance.activeWorker,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('admin_workstation_menu')), findsOneWidget);
    expect(find.byKey(const Key('admin_section_0')), findsOneWidget);
    expect(find.byKey(const Key('admin_section_2')), findsOneWidget);

    await tester.tap(find.byKey(const Key('admin_section_2')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('admin_workstation_detail')), findsOneWidget);
    expect(find.text('Roles & Access'), findsWidgets);

    await tester.tap(find.byKey(const Key('admin_back_to_sections')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('admin_workstation_menu')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

}
