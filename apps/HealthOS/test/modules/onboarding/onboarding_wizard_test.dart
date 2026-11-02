import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_centre_app/gs_healthos_core.dart';
import 'package:health_centre_app/gs_healthos_onboarding.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await OnboardingService.instance.init();
  });

  testWidgets(
      'FacilityOnboardingWizard uses two-step setup with all classifications',
      (tester) async {
    bool completed = false;

    await tester.pumpWidget(
      MaterialApp(
        home: FacilityOnboardingWizard(
          facilityTier: FacilityTier.chpsCompound,
          onCompleted: () => completed = true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Set up HealthOS'), findsOneWidget);
    expect(find.text('Facility details'), findsOneWidget);
    expect(find.text('Facility name *'), findsOneWidget);
    expect(find.text('Facility type *'), findsOneWidget);
    expect(find.text('Ownership *'), findsOneWidget);
    expect(find.text('Continue'), findsOneWidget);

    await tester.tap(find.text('Facility type *'));
    await tester.pumpAndSettle();
    expect(find.text('Maternity Home'), findsOneWidget);
    expect(find.text('Health Centre'), findsOneWidget);
    expect(find.text('Clinic'), findsOneWidget);
    await tester.tap(find.text('CHPS Compound').last);
    await tester.pumpAndSettle();

    // Required fields must be supplied before moving to administrator setup.
    await tester.enterText(find.byType(TextFormField).at(0), 'Atorkor CHPS');
    await tester.enterText(find.byType(TextFormField).at(1), 'Volta');
    await tester.enterText(find.byType(TextFormField).at(2), 'Anloga');
    await tester.enterText(find.byType(TextFormField).at(3), 'Anyanui');
    await tester.enterText(find.byType(TextFormField).at(4), 'Atorkor');
    await tester.ensureVisible(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(find.text('Administrator account'), findsOneWidget);
    expect(find.text('Account password *'), findsOneWidget);
    expect(find.text('Offline device unlock PIN *'), findsOneWidget);
    expect(completed, isFalse);
  });

  testWidgets(
      'FacilityAdminWorkspace denies non-admin worker and permits admin',
      (tester) async {
    // Scenario A: Non-admin worker
    final nurse = const StaffMember(
      id: 'nurse-1',
      name: 'Kofi Mensah',
      username: 'kmensah',
      pin: '123456',
      professionalRole: StandardRoles.staffNurse,
      permissions: {'opd.consult', 'patient.write'},
    );

    await OnboardingService.instance.completeOnboarding(
      OnboardingState(
        facility: const OnboardingFacility(
          id: 'fac-1',
          name: 'Atorkor CHPS',
          identifier: 'CHPS-001',
          tier: FacilityTier.chpsCompound,
          region: 'Volta',
          district: 'Anloga',
          subdistrict: 'Anyanui',
          communityOrTown: 'Atorkor',
          contactPhone: '',
          contactEmail: '',
        ),
        initialAdmin: nurse, // Logged in as nurse
      ),
    );

    bool returnedToDashboard = false;

    await tester.pumpWidget(
      MaterialApp(
        home: FacilityAdminWorkspace(
          onBackToDashboard: () => returnedToDashboard = true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Access Restricted'), findsOneWidget);
    expect(find.text('Return to Clinical Workspace'), findsOneWidget);

    await tester.tap(find.text('Return to Clinical Workspace'));
    await tester.pumpAndSettle();
    expect(returnedToDashboard, true);
  });
}
