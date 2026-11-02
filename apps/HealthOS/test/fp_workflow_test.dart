import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_centre_app/src/core/data/evaluation_fixtures.dart';
import 'package:health_centre_app/src/core/data/health_centre_local_store.dart';
import 'package:health_centre_app/src/features/family_planning/presentation/fp_workspace_screen.dart';
import 'package:health_centre_app/gs_healthos_rch.dart' as rch;

void main() {
  late rch.MemoryFpRepository repo;

  setUp(() async {
    await HealthCentreLocalStore.instance.seedEvaluationData();
    repo = rch.MemoryFpRepository();
  });

  group('Family Planning Universal Architecture & Clinical Workflow Tests', () {
    testWidgets('FP Module Home renders metrics, search field, and New Patient button', (tester) async {
      tester.view.physicalSize = const Size(1200, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(useMaterial3: true),
          home: FpWorkspaceScreen(onNavigate: (_) {}, repository: repo),
        ),
      );
      await tester.pumpAndSettle();

      // Verify Module Home title & metrics
      expect(find.text('Family Planning Service'), findsWidgets);
      expect(find.text('Active FP Clients'), findsOneWidget);
      expect(find.text('New Acceptors'), findsOneWidget);
      expect(find.text('Continuing Visits'), findsOneWidget);
      expect(find.text('Upcoming Resupplies'), findsOneWidget);

      // Verify Search section and action
      expect(find.text('Search Family Planning Client'), findsOneWidget);
      expect(find.text('New Patient Registration'), findsOneWidget);
    });

    testWidgets('Selecting a patient opens SharedClientSummary first, not the encounter form', (tester) async {
      tester.view.physicalSize = const Size(1200, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(useMaterial3: true),
          home: FpWorkspaceScreen(onNavigate: (_) {}, repository: repo),
        ),
      );
      await tester.pumpAndSettle();

      // Search field
      final searchField = find.byType(TextField).first;
      expect(searchField, findsOneWidget);

      final patient = EvaluationFixtures.samplePatients.first;
      await tester.enterText(searchField, patient.fullName);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Summary').first);
      await tester.pumpAndSettle();

      // Verify Client Summary is displayed
      expect(find.text('New FP Enrollment & Service'), findsOneWidget);
      expect(find.text('Family Planning History & Encounters'), findsOneWidget);
      expect(find.text('Back to FP Home'), findsOneWidget);

      // Verify service form is NOT open yet
      expect(find.text('1. ONE-TIME GHS FP REGISTRATION ADMISSION'), findsNothing);
    });

    testWidgets('Opening service form for unenrolled client displays one-time admission fields', (tester) async {
      tester.view.physicalSize = const Size(1200, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(useMaterial3: true),
          home: FpWorkspaceScreen(onNavigate: (_) {}, repository: repo),
        ),
      );
      await tester.pumpAndSettle();

      final searchField = find.byType(TextField).first;
      final patient = EvaluationFixtures.samplePatients.first;
      await tester.enterText(searchField, patient.fullName);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Summary').first);
      await tester.pumpAndSettle();

      // Tap New FP Enrollment & Service
      await tester.tap(find.text('New FP Enrollment & Service'));
      await tester.pumpAndSettle();

      // Form header for unenrolled client
      expect(find.text('New FP Client Enrollment & Service'), findsOneWidget);

      // Verify one-time admission section is visible for new enrollee
      expect(find.text('1. ONE-TIME GHS FP REGISTRATION ADMISSION'), findsOneWidget);
      expect(find.widgetWithText(TextFormField, 'Parity (Live Births) *'), findsOneWidget);
      expect(find.text('Prior Modern Contraceptive Use'), findsOneWidget);
      expect(find.text('Acceptor Attestation'), findsOneWidget);
      expect(find.text('Information Source'), findsOneWidget);
      expect(find.text('2. CLINICAL SERVICE & COMMODITY DISPENSING'), findsOneWidget);
    });

    testWidgets('Continuing client with existing enrollment omits one-time admission fields', (tester) async {
      tester.view.physicalSize = const Size(1200, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final patient = EvaluationFixtures.samplePatients.first;

      // Pre-enroll client in memory repository
      await repo.saveEnrollment(
        rch.FpClientEnrollment(
          enrollmentId: 'fp-enr-preloaded',
          patientId: patient.id,
          facilityId: 'fac-hc-01',
          fpRegistrationNumber: 'FP-2026/001',
          firstRegistrationDate: '2026-01-10',
          registerBookYear: 2026,
          patientSnapshot: rch.FpPatientSnapshot(
            displayName: patient.fullName,
            parity: 2,
          ),
          fpHistory: const rch.FpHistory(
            priorModernMethodUse: 'yes',
            firstEverAttestation: 'first_time',
          ),
          registeredByWorkerId: 'worker-01',
          createdAt: '2026-01-10T08:00:00Z',
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(useMaterial3: true),
          home: FpWorkspaceScreen(onNavigate: (_) {}, repository: repo),
        ),
      );
      await tester.pumpAndSettle();

      final searchField = find.byType(TextField).first;
      await tester.enterText(searchField, patient.fullName);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Summary').first);
      await tester.pumpAndSettle();

      // Verify badges reflect existing registration
      expect(find.text('Reg #: FP-2026/001'), findsOneWidget);

      // Tap Record Service Visit
      await tester.tap(find.text('Record Service Visit'));
      await tester.pumpAndSettle();

      // For continuing client, one-time admission fields must be omitted
      expect(find.text('1. ONE-TIME GHS FP REGISTRATION ADMISSION'), findsNothing);
      expect(find.widgetWithText(TextFormField, 'Parity (Live Births) *'), findsNothing);
      expect(find.text('Prior Modern Contraceptive Use'), findsNothing);

      // But routine clinical encounter fields are present
      expect(find.text('SERVICE VISIT & COMMODITY DISPENSING'), findsOneWidget);
      expect(find.text('Visit Reason / Service Category *'), findsOneWidget);
      expect(find.text('Family Planning Method *'), findsOneWidget);
    });

    testWidgets('Recording service visit dual-persists and updates summary timeline', (tester) async {
      tester.view.physicalSize = const Size(1200, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final patient = EvaluationFixtures.samplePatients.first;

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(useMaterial3: true),
          home: FpWorkspaceScreen(onNavigate: (_) {}, repository: repo),
        ),
      );
      await tester.pumpAndSettle();

      final searchField = find.byType(TextField).first;
      await tester.enterText(searchField, patient.fullName);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Summary').first);
      await tester.pumpAndSettle();

      // Tap New FP Enrollment & Service
      await tester.tap(find.text('New FP Enrollment & Service'));
      await tester.pumpAndSettle();

      // Fill form fields
      final parityField = find.widgetWithText(TextFormField, 'Parity (Live Births) *');
      if (parityField.evaluate().isNotEmpty) {
        await tester.enterText(parityField, '3');
      }

      // Fill BP
      final sysBpField = find.widgetWithText(TextFormField, 'Systolic Blood Pressure (mmHg)');
      await tester.ensureVisible(sysBpField);
      await tester.enterText(sysBpField, '118');

      final diaBpField = find.widgetWithText(TextFormField, 'Diastolic Blood Pressure (mmHg)');
      await tester.ensureVisible(diaBpField);
      await tester.enterText(diaBpField, '76');

      final saveButton = find.text('Save Family Planning Record');
      await tester.ensureVisible(saveButton);
      await tester.tap(saveButton);
      await tester.pumpAndSettle();

      // Form should close, returning to client summary with continuing client button
      expect(find.text('1. ONE-TIME GHS FP REGISTRATION ADMISSION'), findsNothing);
      expect(find.text('Record Service Visit'), findsOneWidget);
      expect(find.text('Family Planning History & Encounters'), findsOneWidget);

      // Verify the recorded visit appears in timeline
      expect(find.textContaining('118/76 mmHg'), findsOneWidget);

      // Verify dual-persistence in local store
      final localRecords = await HealthCentreLocalStore.instance.familyPlanning.getFpRecords(patientId: patient.id);
      expect(localRecords, isNotEmpty);
      expect(localRecords.first.bloodPressureSys, 118);
      expect(localRecords.first.bloodPressureDia, 76);
    });
  });
}
