import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_centre_app/src/core/data/health_centre_local_store.dart';
import 'package:health_centre_app/src/features/patients/presentation/patient_dossier_screen.dart';
import 'package:health_centre_app/src/features/patients/presentation/patient_folder_pdf_generator.dart';
import 'package:health_centre_app/src/shared/utils/file_download_helper.dart';

void main() {
  setUp(() async => HealthCentreLocalStore.instance.seedEvaluationData());

  test('PatientFolderPdfGenerator generates valid longitudinal PDF bytes',
      () async {
    final store = HealthCentreLocalStore.instance;
    final patients = await store.patients.getPatients();
    final patient = patients.first;
    final facility = await store.facility.getFacility();
    final encounters =
        await store.encounters.getEncounters(patientId: patient.id);
    final ancVisits = (await store.maternal.getAncVisits())
        .where((a) => a.patientId == patient.id)
        .toList();
    final vaccines =
        await store.childHealth.getVaccineDoses(patientId: patient.id);
    final cwc = await store.childHealth.getChildRecords(patientId: patient.id);

    final pdfBytes = await PatientFolderPdfGenerator.generatePdfBytes(
      patient: patient,
      facility: facility!,
      encounters: encounters,
      ancVisits: ancVisits,
      vaccines: vaccines,
      cwcRecords: cwc,
      generatedBy: 'Dr. Test Examiner',
    );

    expect(pdfBytes.isNotEmpty, isTrue);
    // PDF Magic bytes: %PDF-
    final magicHeader = ascii.decode(pdfBytes.take(5).toList());
    expect(magicHeader, equals('%PDF-'));
    expect(pdfBytes.lengthInBytes, greaterThan(1000));
  });

  testWidgets('PatientDossierScreen renders Patient Folder (PDF) export button',
      (tester) async {
    fileExportOverrideForTest = ({
      required filename,
      required bytes,
      required mimeType,
    }) async =>
        const FileExportResult(
          FileExportStatus.saved,
          path: '/synthetic/Patient_Folder.pdf',
          message: 'Saved for test.',
        );
    addTearDown(() => fileExportOverrideForTest = null);
    final store = HealthCentreLocalStore.instance;
    final patients = await store.patients.getPatients();
    final patient = patients.first;

    await tester.pumpWidget(
      MaterialApp(
        home: PatientDossierScreen(
          patient: patient,
          onNavigate: (_) {},
          onBack: () {},
          onStartOpd: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Preview PDF'), findsOneWidget);
    expect(find.text('Save PDF'), findsOneWidget);
    expect(find.text('Print'), findsOneWidget);
    expect(find.text('Share'), findsOneWidget);
    expect(find.text('Pair myHealth'), findsOneWidget);

    // Tap Save PDF; the explicit test override represents a verified native path.
    await tester.tap(find.text('Save PDF'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Patient folder saved: /synthetic'),
        findsOneWidget);
  });

  testWidgets(
      'Edit Patient opens directly as full-screen registration form with Blood Group and without MPI Linkage Identifier',
      (tester) async {
    final store = HealthCentreLocalStore.instance;
    final patients = await store.patients.getPatients();
    final patient = patients.first;

    await tester.pumpWidget(
      MaterialApp(
        home: PatientDossierScreen(
          patient: patient,
          onNavigate: (_) {},
          onBack: () {},
          onStartOpd: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Edit Patient Information'));
    await tester.pumpAndSettle();

    // Must render full-screen Edit Patient Registration, not an AlertDialog
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('Edit Patient Registration'), findsWidgets);
    expect(find.text('MPI Linkage Identifier'), findsNothing);
    expect(find.text('Blood Group (ABO / RhD)'), findsOneWidget);
    expect(find.text('O+'), findsOneWidget);

    await tester.pump(const Duration(seconds: 5));
  });
}
