import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_centre_app/gs_healthos_core.dart';
import 'package:health_centre_app/gs_healthos_onboarding.dart';
import 'package:health_centre_app/src/modules/onboarding/src/presentation/wizard/step5_nhis_licensing_step.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await OnboardingService.instance.init();
  });

  testWidgets(
      'Step5NhisLicensingStep splits NHIS classification and facility ownership into two distinct dropdowns',
      (tester) async {
    FacilityNhisConfig? savedNhis;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Step5NhisLicensingStep(
            tier: FacilityTier.healthCentre,
            initialNhis: const FacilityNhisConfig(
              hiCode: 'HI-VR-HC-042',
              claimsClassification: NhisClassification.healthCentre,
              ownership: FacilityOwnership.government,
              accreditationStatus: 'verified',
            ),
            initialHefra: const FacilityHefraConfig(
              licenceNumber: 'HEFRA-VR-HC-411',
              isVerified: true,
              deliveryAuthorised: true,
            ),
            initialLicence: const SoftwareLicenceConfig(
              status: 'active',
              edition: 'HealthOS Health Centre Edition',
            ),
            onSave: (nhis, hefra, licence) {
              savedNhis = nhis;
            },
            onBack: () {},
            onNext: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Verify presence of the two separate dropdown fields
    expect(
        find.byKey(const Key('dropdown_nhis_classification')), findsOneWidget);
    expect(
        find.byKey(const Key('dropdown_facility_ownership')), findsOneWidget);
    expect(find.text('NHIS Classification'), findsOneWidget);
    expect(find.text('Ownership'), findsOneWidget);

    // Initial values
    expect(find.text('Health Centre'), findsOneWidget);
    expect(find.text('Government'), findsOneWidget);

    // Open NHIS dropdown and verify all 4 required options
    await tester.tap(find.byKey(const Key('dropdown_nhis_classification')));
    await tester.pumpAndSettle();

    expect(find.text('CHPS').last, findsOneWidget);
    expect(find.text('Health Centre').last, findsOneWidget);
    expect(find.text('Clinic'), findsOneWidget);
    expect(find.text('Maternity Home'), findsOneWidget);

    // Select Maternity Home
    await tester.tap(find.text('Maternity Home').last);
    await tester.pumpAndSettle();

    // Open Ownership dropdown and verify all 3 required options
    await tester.tap(find.byKey(const Key('dropdown_facility_ownership')));
    await tester.pumpAndSettle();

    expect(find.text('Government').last, findsOneWidget);
    expect(find.text('CHAG'), findsOneWidget);
    expect(find.text('Private'), findsOneWidget);

    // Select CHAG
    await tester.tap(find.text('CHAG').last);
    await tester.pumpAndSettle();

    // Submit form by tapping Continue
    await tester.ensureVisible(find.text('Continue to Summary'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue to Summary'));
    await tester.pumpAndSettle();

    expect(savedNhis, isNotNull);
    expect(savedNhis!.claimsClassification, 'Maternity Home');
    expect(savedNhis!.ownership, 'CHAG');
  });

  testWidgets(
      'FacilityAdminWorkspace NHIS tab displays both classification and ownership, and allows inline editing',
      (tester) async {
    final admin = const StaffMember(
      id: 'admin-1',
      name: 'Victoria Mensah',
      username: 'vmensah',
      pin: '123456',
      professionalRole: StandardRoles.facilityAdmin,
      permissions: {'*'},
      isInitialAdmin: true,
    );

    await OnboardingService.instance.completeOnboarding(
      OnboardingState(
        facility: const OnboardingFacility(
          id: 'fac-1',
          name: 'Atorkor Health Centre',
          identifier: 'HC-001',
          tier: FacilityTier.healthCentre,
          region: 'Volta',
          district: 'Anloga',
          subdistrict: 'Anyanui',
          communityOrTown: 'Atorkor',
          contactPhone: '0240000000',
          contactEmail: 'admin@atorkor.gov.gh',
          isOnboarded: true,
        ),
        initialAdmin: admin,
        nhisConfig: const FacilityNhisConfig(
          hiCode: 'HI-VR-HC-042',
          claimsClassification: NhisClassification.clinic,
          ownership: FacilityOwnership.private,
          accreditationStatus: 'verified',
        ),
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: FacilityAdminWorkspace(
          initialTab: 4, // NHIS tab
          currentWorker: admin,
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Verify NHIS tab displays both separate fields
    expect(find.text('NHIS Classification'), findsOneWidget);
    expect(find.text('Clinic'), findsOneWidget);
    expect(find.text('Facility Ownership'), findsOneWidget);
    expect(find.text('Private'), findsOneWidget);

    // Tap Edit Profile
    await tester.tap(find.byKey(const Key('btn_edit_nhis_config')));
    await tester.pumpAndSettle();

    // Verify modal dialog opened
    expect(find.text('Edit NHIS Profile'), findsOneWidget);
    expect(find.byKey(const Key('edit_nhis_classification')), findsOneWidget);
    expect(find.byKey(const Key('edit_nhis_ownership')), findsOneWidget);

    // Change classification to Health Centre
    await tester.tap(find.byKey(const Key('edit_nhis_classification')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Health Centre').last);
    await tester.pumpAndSettle();

    // Change ownership to Government
    await tester.tap(find.byKey(const Key('edit_nhis_ownership')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Government').last);
    await tester.pumpAndSettle();

    // Save changes
    await tester.tap(find.byKey(const Key('btn_save_nhis_config')));
    await tester.pumpAndSettle();

    // Dialog closed and view updated
    expect(find.text('Edit NHIS Profile'), findsNothing);
    expect(find.text('Health Centre'), findsOneWidget);
    expect(find.text('Government'), findsOneWidget);

    // Verify persisted in service
    expect(OnboardingService.instance.nhisConfig.claimsClassification,
        'Health Centre');
    expect(OnboardingService.instance.nhisConfig.ownership, 'Government');
  });
}
