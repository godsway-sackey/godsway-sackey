import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_centre_app/src/core/data/health_centre_local_store.dart';
import 'package:health_centre_app/src/core/domain/facility.dart';
import 'package:health_centre_app/src/features/nhis/presentation/nhis_workspace_screen.dart';
import 'package:health_centre_app/src/features/opd/domain/encounter.dart';
import 'package:health_centre_app/src/features/patients/domain/patient.dart';
import 'package:health_centre_app/gs_healthos_ui.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final testFacility = Facility(
    id: 'fac-hc-test',
    name: 'Atorkor Health Centre',
    district: 'Anloga District',
    community: 'Atorkor',
    facilityType: 'HEALTH_CENTRE',
    hefraLicenceNumber: 'HeFRA/HC/VR/042',
    nhiaProviderCode: 'NHIS-B1-88201',
    evaluationMode: true,
    licenceEvidence: 'HeFRA Accredited Health Centre',
    stationCount: 2,
    observationBedCount: 4,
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

  final insuredPatient = Patient(
    id: 'pt-insured-01',
    folderNumber: 'HC/26/101',
    fullName: 'Kofi Mensah',
    dateOfBirth: '1990-05-14',
    sex: 'Male',
    education: 'Primary',
    occupation: 'Fisherman',
    community: 'Atorkor',
    sponsorType: 'NHIS',
    nhisNumber: '99887766',
    createdAt: DateTime(2026, 10, 1),
    createdBy: 'nurse-1',
  );

  final testEncounter = Encounter(
    id: 'enc-insured-01',
    patientId: insuredPatient.id,
    startedAt: DateTime(2026, 10, 20, 10, 30),
    completedAt: DateTime(2026, 10, 20, 11, 00),
    workerId: 'nurse-1',
    chiefComplaint: 'Fever and chills for 2 days',
    observations: const Observations(temperatureC: 38.5, pulseBpm: 88),
    assessment: 'Uncomplicated Malaria',
    diagnosis: 'Malaria uncomplicated',
    treatment: 'Artemether-Lumefantrine course',
    icd10Code: 'B54',
    nhisCcc: 'CCC-9911',
    isDraft: false,
    prescribedMedicines: const [
      PrescribedMedicine(
        medicineName: 'Artemether-Lumefantrine 20/120mg Tabs',
        itemCode: 'MED-AL-01',
        dosage: '4 tabs stat then 4 tabs bd x 2 days',
        quantity: 24,
        isDispensed: true,
        nhisTariff: 14.50,
      ),
    ],
  );

  setUp(() async {
    final store = HealthCentreLocalStore.instance;
    await store.facility.saveFacility(testFacility);
    await store.patients.registerPatient(insuredPatient);
    await store.encounters.saveEncounter(testEncounter);
  });

  group('NHIS Claims Workspace Scan and Draft Generation', () {
    test('scanAndGenerateDraftsFromEncounters creates drafts from eligible encounters', () async {
      final store = HealthCentreLocalStore.instance;
      final initialDrafts = await store.nhisClaims.getClaimDrafts();

      final count = await store.nhisClaims.scanAndGenerateDraftsFromEncounters();
      expect(count, greaterThanOrEqualTo(1));

      final drafts = await store.nhisClaims.getClaimDrafts();
      expect(drafts.length, equals(initialDrafts.length + count));

      final match = drafts.firstWhere((d) => d.encounterId == testEncounter.id);
      expect(match.patientFullName, 'Kofi Mensah');
      expect(match.nhisNumber, '99887766');
      expect(match.cccNumber, 'CCC-9911');
      expect(match.primaryDiagnosisCode, 'B54');
      expect(match.items.any((i) => i.category == 'SERVICE'), isTrue);
      expect(match.items.any((i) => i.category == 'MEDICINE'), isTrue);
    });

    testWidgets('NhisWorkspaceScreen renders drafts and allows manual scan', (tester) async {
      tester.view.physicalSize = const Size(1280, 1024);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        MaterialApp(
          theme: HealthOSTheme.godsway(),
          home: NhisWorkspaceScreen(onNavigate: (_) {}),
        ),
      );
      await tester.pumpAndSettle();

      // Verify workspace screen rendered with drafts generated from encounter
      expect(find.text('NHIS Draft Claims'), findsOneWidget);
      expect(find.text('Kofi Mensah'), findsWidgets);
      expect(find.textContaining('99887766'), findsWidgets);

      // Verify Scan button exists
      expect(find.byKey(const Key('btn_scan_claim_drafts')), findsOneWidget);

      // Tap scan button
      await tester.tap(find.byKey(const Key('btn_scan_claim_drafts')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.textContaining('Scanned encounters'), findsOneWidget);
      await tester.pumpAndSettle();
    });
  });
}
