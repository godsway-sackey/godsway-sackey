import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_centre_app/src/core/data/health_centre_local_store.dart';
import 'package:health_centre_app/src/core/domain/facility.dart';
import 'package:health_centre_app/src/features/opd/domain/encounter.dart';
import 'package:health_centre_app/src/features/opd/presentation/opd_encounter_screen.dart';
import 'package:health_centre_app/src/features/patients/domain/patient.dart';
import 'package:health_centre_app/gs_healthos_ui.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final chpsFacility = Facility(
    id: 'fac-chps-atorkor',
    name: 'Atorkor CHPS Compound',
    district: 'Anloga District',
    community: 'Atorkor',
    facilityType: 'CHPS_COMPOUND',
    hefraLicenceNumber: 'HeFRA/CHPS/VR/042',
    nhiaProviderCode: 'NHIS-A-88201',
    evaluationMode: true,
    licenceEvidence: 'HeFRA Accredited CHPS Compound',
    stationCount: 1,
    observationBedCount: 1,
    capabilities: const FacilityCapabilities(
      opd: true,
      diagnostics: false,
      anc: true,
      pnc: true,
      cwc: true,
      immunisation: true,
      familyPlanning: true,
      authorisedDelivery: false,
      observationBeds: false,
      nhisClaims: true,
    ),
    createdAt: DateTime(2026, 1, 1),
  );

  final healthCentreFacility = Facility(
    id: 'fac-nkwanta-hc',
    name: 'Nkwanta Health Centre',
    district: 'Nkwanta South',
    community: 'Nkwanta Central',
    facilityType: 'HEALTH_CENTRE',
    hefraLicenceNumber: 'HeFRA/HC/VR/019',
    nhiaProviderCode: 'NHIS-B1-77402',
    evaluationMode: true,
    licenceEvidence: 'HeFRA Level B1 Licensed',
    stationCount: 3,
    observationBedCount: 6,
    capabilities: const FacilityCapabilities(
      opd: true,
      diagnostics: true,
      anc: true,
      pnc: true,
      cwc: true,
      immunisation: true,
      familyPlanning: true,
      authorisedDelivery: true,
      observationBeds: true,
      nhisClaims: true,
    ),
    createdAt: DateTime(2026, 1, 1),
  );

  final testPatient = Patient(
    id: 'pt-001',
    folderNumber: 'CHPS/26/001',
    fullName: 'Abla Dotse',
    dateOfBirth: '1995-03-12',
    sex: 'Female',
    education: 'Secondary / SHS',
    occupation: 'Trader',
    community: 'Atorkor',
    sponsorType: 'NHIS',
    nhisNumber: '77665544',
    createdAt: DateTime.now(),
    createdBy: 'cho-1',
  );

  group('CHPS vs Health Centre NHIS Claims Separation Tests', () {
    test('generateClaimDraft differentiates consultation tariff and level for CHPS', () async {
      final store = HealthCentreLocalStore.instance;
      await store.facility.saveFacility(chpsFacility);

      final enc = Encounter(
        id: 'enc-chps-1',
        patientId: testPatient.id,
        startedAt: DateTime(2026, 10, 18),
        completedAt: DateTime(2026, 10, 18),
        workerId: 'cho-1',
        chiefComplaint: 'Fever and chills',
        observations: const Observations(),
        assessment: 'Uncomplicated Malaria',
        diagnosis: 'Malaria uncomplicated',
        treatment: 'ACT oral regimen',
        icd10Code: 'B54',
        nhisCcc: '13333',
        prescribedMedicines: [
          const PrescribedMedicine(
            medicineName: 'Artemether-Lumefantrine 20/120mg Tabs',
            itemCode: 'MED-AL-01',
            dosage: '4 tabs stat then 4 tabs at 8h then 4 tabs bd x 2 days',
            quantity: 24,
            isDispensed: true,
            nhisTariff: 14.50,
          ),
        ],
      );

      final claim = await store.nhisClaims.generateClaimDraft(enc, testPatient);

      // Verify Level A CHPS parameters
      expect(claim.facilityLevel, 'Level A (CHPS)');
      expect(claim.facilityName, 'Atorkor CHPS Compound');
      expect(claim.gdrgCandidate, startsWith('OPD-A-'));
      expect(claim.items.first.itemCode, 'SRV-OPD-A');
      expect(claim.items.first.description, 'Level A Outpatient Consultation (CHPS)');
      expect(claim.items.first.unitPriceGhs, 12.0);
      expect(claim.validationStatus, 'VALIDATED');
    });

    test('generateClaimDraft blocks Level B1 restricted medicines on CHPS claims', () async {
      final store = HealthCentreLocalStore.instance;
      await store.facility.saveFacility(chpsFacility);

      final enc = Encounter(
        id: 'enc-chps-blocked',
        patientId: testPatient.id,
        startedAt: DateTime(2026, 10, 18),
        completedAt: DateTime(2026, 10, 18),
        workerId: 'cho-1',
        chiefComplaint: 'High blood pressure review',
        observations: const Observations(),
        assessment: 'Hypertension',
        diagnosis: 'Essential Hypertension',
        treatment: 'Antihypertensive therapy',
        icd10Code: 'I10',
        nhisCcc: '13333',
        prescribedMedicines: [
          const PrescribedMedicine(
            medicineName: 'Amlodipine 5mg Tabs',
            itemCode: 'MED-AML-01',
            dosage: '5mg daily in the morning',
            quantity: 30,
            isDispensed: true,
            nhisTariff: 12.00,
          ),
        ],
      );

      final claim = await store.nhisClaims.generateClaimDraft(enc, testPatient);

      // Must be BLOCKED to prevent claim rejection by NHIA
      expect(claim.validationStatus, 'BLOCKED');
      expect(
        claim.validationMessages.any((m) => m.contains('restricted to Level B1')),
        isTrue,
      );
      expect(claim.items.any((i) => i.description.contains('Amlodipine') && !i.isApprovedLevelA), isTrue);
    });

    test('generateClaimDraft generates Level B1 Health Centre claims for health centre facility', () async {
      final store = HealthCentreLocalStore.instance;
      await store.facility.saveFacility(healthCentreFacility);

      final enc = Encounter(
        id: 'enc-hc-1',
        patientId: testPatient.id,
        startedAt: DateTime(2026, 10, 18),
        completedAt: DateTime(2026, 10, 18),
        workerId: 'pa-1',
        chiefComplaint: 'Fever',
        observations: const Observations(),
        assessment: 'Malaria',
        diagnosis: 'Malaria',
        treatment: 'ACT oral regimen',
        icd10Code: 'B54',
        nhisCcc: '13333',
        prescribedMedicines: [
          const PrescribedMedicine(
            medicineName: 'Artemether-Lumefantrine 20/120mg Tabs',
            itemCode: 'MED-AL-01',
            dosage: '4 tabs stat then 4 tabs at 8h then 4 tabs bd x 2 days',
            quantity: 24,
            isDispensed: true,
            nhisTariff: 14.50,
          ),
        ],
      );

      final claim = await store.nhisClaims.generateClaimDraft(enc, testPatient);

      expect(claim.facilityLevel, 'Level B1 (Health Centre)');
      expect(claim.gdrgCandidate, startsWith('OPD-B1-'));
      expect(claim.items.first.itemCode, 'SRV-OPD-B1');
      expect(claim.items.first.unitPriceGhs, 18.0);
      expect(claim.validationStatus, 'VALIDATED');
    });

    testWidgets('OpdEncounterScreen displays "Dispensed at CHPS Compound" when facility is CHPS', (tester) async {
      tester.view.physicalSize = const Size(1280, 1024);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final store = HealthCentreLocalStore.instance;
      await store.facility.saveFacility(chpsFacility);

      final initialEncounter = Encounter(
        id: 'enc-test-chps',
        patientId: testPatient.id,
        startedAt: DateTime.now(),
        completedAt: DateTime.now(),
        workerId: 'cho-1',
        chiefComplaint: 'Fever',
        observations: const Observations(),
        assessment: 'Severe Malaria Pre-referral',
        diagnosis: 'Severe Malaria',
        treatment: 'Pre-referral Artesunate Stat',
        icd10Code: 'B54',
        nhisCcc: '13333',
        prescribedMedicines: [
          const PrescribedMedicine(
            medicineName: 'Artesunate Injection 60mg / Rectal 100mg',
            itemCode: 'MED-ACT-SEV-01',
            dosage: 'Stat loading dose prior to urgent referral',
            durationDays: 1,
            quantity: 1,
            unitPrice: 40.0,
            nhisTariff: 35.0,
            copaymentAmount: 5.0,
            isDispensed: false,
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: HealthOSTheme.godsway(),
          home: OpdEncounterScreen(
            onNavigate: (_) {},
            initialPatient: testPatient,
            initialEncounter: initialEncounter,
            onSaved: () {},
            onCancel: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Screen title should say CHPS Consultation
      expect(find.text('CHPS Consultation'), findsOneWidget);

      // Scroll to medicine section
      await tester.scrollUntilVisible(
        find.text('Artesunate Injection 60mg / Rectal 100mg'),
        200,
        scrollable: find.byType(Scrollable).first,
      );

      // Verify dispensing checkbox says "Dispensed at CHPS Compound", NOT "Dispensed at Health Centre"
      expect(find.text('Dispensed at CHPS Compound'), findsOneWidget);
      expect(find.text('Dispensed at Health Centre'), findsNothing);
    });
  });
}

