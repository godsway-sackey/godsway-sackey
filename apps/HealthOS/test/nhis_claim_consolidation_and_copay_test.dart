import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_centre_app/src/core/data/health_centre_local_store.dart';
import 'package:health_centre_app/src/core/domain/facility.dart';
import 'package:health_centre_app/src/core/domain/worker.dart';
import 'package:health_centre_app/src/features/finance/domain/finance.dart';
import 'package:health_centre_app/src/features/finance/presentation/finance_workspace_screen.dart';
import 'package:health_centre_app/src/features/nhis/domain/claims.dart';
import 'package:health_centre_app/src/features/nhis/presentation/nhis_claim_form_screen.dart';
import 'package:health_centre_app/src/features/nhis/presentation/nhis_claim_print_layout.dart';
import 'package:health_centre_app/src/features/opd/domain/encounter.dart';
import 'package:health_centre_app/src/features/opd/presentation/opd_encounter_screen.dart';
import 'package:health_centre_app/src/features/patients/domain/patient.dart';
import 'package:health_centre_app/gs_healthos_ui.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final testPatient = Patient(
    id: 'pat-consolidation-01',
    folderNumber: '13/26',
    fullName: 'Kwame Mensah',
    dateOfBirth: '1988-06-12',
    sex: 'Male',
    education: 'Secondary',
    occupation: 'Farmer',
    sponsorType: 'NHIS',
    nhisNumber: '98765432',
    createdAt: DateTime(2026, 10, 1),
    createdBy: 'cho-mary',
  );

  final testWorker = Worker(
    id: 'cho-mary-1',
    displayName: 'Mary Afriyie',
    username: 'mary',
    pinHash: Worker.hashPin('1234'),
    role: 'Community Health Officer',
    active: true,
    permissions: const [
      WorkerPermission.encounterWrite,
      WorkerPermission.patientWrite,
      WorkerPermission.patientRead,
      WorkerPermission.facilityManage,
    ],
  );

  final chpsFacility = Facility(
    id: 'fac-chps-consolidation',
    name: 'Awisa CHPS Compound',
    district: 'Birim South',
    community: 'Awisa',
    facilityType: 'CHPS_COMPOUND',
    hefraLicenceNumber: 'HeFRA/CHPS/ER/088',
    nhiaProviderCode: 'NHIS-A-88102',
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

  setUp(() async {
    final store = HealthCentreLocalStore.instance;
    await store.facility.saveFacility(chpsFacility);
    await store.workers.saveWorker(testWorker);
    await store.workers.setActiveWorker(testWorker);
    await store.patients.registerPatient(testPatient);
  });

  group('NHIS Claims Follow-up Consolidation Tests', () {
    test('generateClaimDraft consolidates follow-up visits within episode into same claim draft', () async {
      final store = HealthCentreLocalStore.instance;

      // 1. Initial Visit (Day 1)
      final initialVisitDate = DateTime(2026, 10, 10, 9, 30);
      final enc1 = Encounter(
        id: 'enc-visit-1',
        patientId: testPatient.id,
        startedAt: initialVisitDate,
        completedAt: initialVisitDate.add(const Duration(minutes: 20)),
        workerId: testWorker.id,
        chiefComplaint: 'Headache and fever',
        observations: const Observations(),
        assessment: 'Suspected Malaria',
        diagnosis: 'Uncomplicated Malaria',
        treatment: 'Oral AL',
        icd10Code: 'B54',
        nhisCcc: '99201',
        caseClassification: 'NEW',
        prescribedMedicines: const [
          PrescribedMedicine(
            medicineName: 'Artemether-Lumefantrine 20/120mg Tabs',
            itemCode: 'MED-AL-01',
            dosage: '4 tabs stat then 4 tabs at 8h then 4 tabs bd x 2 days',
            quantity: 1,
            isDispensed: true,
            nhisTariff: 14.50,
          ),
        ],
      );

      final claim1 = await store.nhisClaims.generateClaimDraft(enc1, testPatient);

      expect(claim1.patientId, testPatient.id);
      expect(claim1.allVisitDates.length, 1);
      expect(claim1.allVisitDates.first, initialVisitDate);
      expect(claim1.attendanceType, 'NEW');
      expect(claim1.items.any((i) => i.itemCode == 'SRV-OPD-A'), isTrue);
      expect(claim1.totalClaimGhs, 12.0 + 14.50);

      // 2. Follow-Up Visit (Day 5)
      final followUpVisitDate = DateTime(2026, 10, 15, 10, 15);
      final enc2 = Encounter(
        id: 'enc-visit-2',
        patientId: testPatient.id,
        startedAt: followUpVisitDate,
        completedAt: followUpVisitDate.add(const Duration(minutes: 15)),
        workerId: testWorker.id,
        chiefComplaint: 'Follow-up for malaria review',
        observations: const Observations(),
        assessment: 'Improving, minor cough',
        diagnosis: 'Uncomplicated Malaria - Follow Up',
        treatment: 'Supportive cough mixture',
        icd10Code: 'B54',
        nhisCcc: '99201',
        caseClassification: 'FOLLOW_UP',
        prescribedMedicines: const [
          PrescribedMedicine(
            medicineName: 'Paracetamol 500mg Tabs',
            itemCode: 'MED-PCM-01',
            dosage: '2 tabs tds x 3 days',
            quantity: 1,
            isDispensed: true,
            nhisTariff: 3.50,
          ),
        ],
      );

      final consolidatedClaim = await store.nhisClaims.generateClaimDraft(enc2, testPatient);

      // Verify consolidation into single claim
      expect(consolidatedClaim.id, claim1.id);
      expect(consolidatedClaim.allVisitDates.length, 2);
      expect(consolidatedClaim.allVisitDates[0], initialVisitDate);
      expect(consolidatedClaim.allVisitDates[1], followUpVisitDate);
      expect(consolidatedClaim.attendanceType, 'REPEAT');
      expect(consolidatedClaim.allEncounterIds.contains('enc-visit-1'), isTrue);
      expect(consolidatedClaim.allEncounterIds.contains('enc-visit-2'), isTrue);

      // Verify repeat attendance fee added
      expect(consolidatedClaim.items.any((i) => i.itemCode == 'SRV-OPD-A-REP'), isTrue);
      // Verify total claim includes initial visit consultation (12.0) + AL (14.50) + repeat consultation (12.0) + PCM (3.50) = 42.0
      expect(consolidatedClaim.totalClaimGhs, 12.0 + 14.50 + 12.0 + 3.50);

      // Verify HTML print layout renders both visit dates and duration of spell (6 days: Oct 10 to Oct 15)
      final html = NhisClaimPrintLayout.generateA4Html(consolidatedClaim);
      expect(html, contains('10')); // Day of 1st visit
      expect(html, contains('15')); // Day of 2nd visit
      expect(html, contains('Duration of Spell (days)'));
      expect(html, contains('6')); // Spell duration is 6 days
      expect(html, contains('Chronic/Follow-up'));
    });
  });

  group('CHPS Co-Payment Recording & Audit Attribution in Finance Tests', () {
    testWidgets('OpdEncounterScreen displays co-payment checkbox and records transaction with worker attribution', (tester) async {
      tester.view.physicalSize = const Size(1280, 1024);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final store = HealthCentreLocalStore.instance;

      final encounterWithCopay = Encounter(
        id: 'enc-copay-test',
        patientId: testPatient.id,
        startedAt: DateTime(2026, 10, 18, 10, 0),
        completedAt: DateTime(2026, 10, 18, 10, 20),
        workerId: testWorker.id,
        chiefComplaint: 'General body pains',
        observations: const Observations(),
        assessment: 'Musculoskeletal pain',
        diagnosis: 'Musculoskeletal Pain',
        treatment: 'Analgesics',
        prescribedMedicines: const [
          PrescribedMedicine(
            medicineName: 'Ibuprofen 400mg Tabs',
            dosage: '1 tab tds x 3 days',
            quantity: 9,
            isDispensed: true,
            unitPrice: 5.00,
            nhisTariff: 3.00, // Co-pay = 2.00 per unit * 9 = 18.00 GH₵
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: OpdEncounterScreen(
            initialPatient: testPatient,
            initialEncounter: encounterWithCopay,
            onNavigate: (_) {},
            onSaved: () {},
            onCancel: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify the receipt print/WhatsApp buttons are NOT inside the clinical encounter form
      expect(find.text('Print Receipt'), findsNothing);
      expect(find.text('WhatsApp Receipt'), findsNothing);

      // Verify co-payment checkbox is displayed for CHPS
      final copayCheckbox = find.byKey(const Key('chk_confirm_copay_collected'));
      await tester.scrollUntilVisible(copayCheckbox, 500, scrollable: find.byType(Scrollable).first);
      expect(copayCheckbox, findsOneWidget);
      expect(find.textContaining('Confirm co-payment collected at table (GH₵ 18.00)'), findsOneWidget);

      // Check the box
      await tester.tap(copayCheckbox);
      await tester.pumpAndSettle();

      // Scroll to encounter outcome card and tap Complete button
      final outcomeCard = find.byType(HealthOsEncounterOutcomeCard);
      await tester.scrollUntilVisible(outcomeCard, 200, scrollable: find.byType(Scrollable).first);
      await tester.pumpAndSettle();

      final completeButton = find.text('Complete & Save Encounter');
      await tester.tap(completeButton);
      await tester.pumpAndSettle();

      // Verify authoritative Finance transaction was recorded with staff attribution
      final transactions = await store.finance.getTransactions();
      final copayTx = transactions.firstWhere(
        (t) => t.patientId == testPatient.id,
        orElse: () => throw StateError('Expected co-payment transaction not found'),
      );

      expect(copayTx.amountGhs, 18.00);
      expect(copayTx.type, FinanceType.income);
      expect(copayTx.category, FinanceCategory.igfUserFees);
      expect(copayTx.workerId, testWorker.id);
      expect(copayTx.collectedBy, contains(testWorker.displayName));
      expect(copayTx.recordedBy, contains(testWorker.displayName));
      expect(copayTx.encounterId, 'enc-copay-test');
    });

    testWidgets('FinanceWorkspaceScreen displays staff attribution and allows receipt viewing', (tester) async {
      tester.view.physicalSize = const Size(1280, 1024);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final store = HealthCentreLocalStore.instance;

      await store.finance.recordTransaction(
        FinanceTransaction(
          id: 'tx-test-staff-attribution',
          date: DateTime(2026, 10, 18, 11, 0),
          category: FinanceCategory.igfUserFees,
          type: FinanceType.income,
          amountGhs: 25.00,
          description: 'Medication Co-Payment',
          payerOrPayee: testPatient.fullName,
          referenceNumber: 'RCT-2026-99',
          recordedBy: testWorker.displayName,
          recordedAt: DateTime(2026, 10, 18, 11, 0),
          workerId: testWorker.id,
          collectedBy: testWorker.displayName,
          patientId: testPatient.id,
          encounterId: 'enc-test-99',
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: FinanceWorkspaceScreen(
            onNavigate: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify the transaction appears with collected by attribution
      expect(find.textContaining('Collected by: Mary Afriyie'), findsWidgets);
      expect(find.textContaining('Staff ID: cho-mary-1'), findsWidgets);

      // Verify receipt button is present
      expect(find.widgetWithText(OutlinedButton, 'Receipt'), findsWidgets);
    });
  });

  group('NHIS Claim Form Inline Diagnostics Layout Tests', () {
    testWidgets('NhisClaimFormScreen renders Diagnostic checkbox inline with Out-Patient, In-Patient, Pharmacy', (tester) async {
      tester.view.physicalSize = const Size(1280, 1024);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final dummyClaim = NhisClaimDraft(
        id: 'CLM-TEST-INLINE-01',
        encounterId: 'enc-test-inline',
        patientId: testPatient.id,
        patientFullName: testPatient.fullName,
        nhisNumber: '98765432',
        visitDate: DateTime(2026, 10, 18),
        primaryDiagnosisCode: 'B54',
        primaryDiagnosisName: 'Uncomplicated Malaria',
        gdrgCandidate: 'OPD-A-MAL',
        items: const [],
        totalClaimGhs: 12.0,
        validationStatus: 'VALIDATED',
        validationMessages: const [],
        externalSubmissionLocked: false,
        facilityLevel: 'Level A (CHPS)',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: NhisClaimFormScreen(
            initialClaim: dummyClaim,
            onNavigate: (_) {},
            onBack: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify Diagnostic checkbox exists in the form
      expect(find.text('Diagnostic'), findsOneWidget);
      expect(find.text('Out-Patient'), findsOneWidget);
      expect(find.text('In-Patient'), findsOneWidget);
      expect(find.text('Pharmacy'), findsOneWidget);
    });
  });
}
