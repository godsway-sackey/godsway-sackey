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

  testWidgets(
      'SettingsScreen opens Facility Administration as a focused home screen',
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

    expect(find.text('Settings'), findsOneWidget);
    expect(
        find.text('Facility configuration and system tools'), findsOneWidget);
    expect(find.text('FACILITY GOVERNANCE'), findsOneWidget);
    expect(find.text('Facility Profile'), findsOneWidget);
    expect(find.text('Services & Capabilities'), findsOneWidget);
    expect(
        find.byKey(const Key('facility_admin_collapsible_card')), findsNothing);

    await tester.tap(find.byKey(const Key('settings_governance_0')));
    await tester.pumpAndSettle();

    expect(find.text('Facility Administration & Governance'), findsOneWidget);
    expect(find.text('Facility Master Profile'), findsOneWidget);
    expect(find.text('Roles & Access'), findsNothing);
    expect(find.text('Services & Capabilities'), findsNothing);

    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('settings_governance_1')));
    await tester.pumpAndSettle();

    expect(find.text('Staff & User Accounts (1)'), findsWidgets);
    expect(find.byKey(const Key('btn_add_worker')), findsOneWidget);
    expect(find.text('Emmanuel Boateng'), findsWidgets);
    expect(find.text('Facility Administrator • @eboateng'), findsOneWidget);

    // Verify tapping Add Worker opens dialog right from settings
    await tester.tap(find.byKey(const Key('btn_add_worker')));
    await tester.pumpAndSettle();
    expect(find.text('Add Clinical Worker'), findsOneWidget);
    expect(find.text('6-digit Access PIN *'), findsOneWidget);

    // Dismiss dialog
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Add Clinical Worker'), findsNothing);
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
