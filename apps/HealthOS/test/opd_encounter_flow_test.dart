import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_centre_app/src/features/opd/presentation/opd_encounter_screen.dart';
import 'package:health_centre_app/src/features/patients/domain/patient.dart';
import 'package:health_centre_app/gs_healthos_ui.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final samplePatient = Patient(
    id: 'pt-hc-001',
    folderNumber: 'HC-ADA-2026-001',
    fullName: 'Kofi Mensah',
    dateOfBirth: '1990-05-20',
    sex: 'MALE',
    phone: '0244111222',
    education: 'Tertiary',
    occupation: 'Teacher',
    community: 'Ada Foah',
    sponsorType: 'NHIS',
    nhisNumber: 'NHIS-8822001',
    createdAt: DateTime.now(),
    createdBy: 'u-doc-1',
  );

  group('Health Centre OPD Encounter Modernized Form & Clinical Flow Tests', () {
    testWidgets('Renders all 5 redesigned sections with unified architecture at 360px without overflow', (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        MaterialApp(
          theme: HealthOSTheme.godsway(),
          home: OpdEncounterScreen(
            onNavigate: (_) {},
            initialPatient: samplePatient,
            onSaved: () {},
            onCancel: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Screen 1: Searchable presenting complaints picker
      expect(find.text('2. CHIEF COMPLAINT & PRESENTING HISTORY'), findsOneWidget);
      expect(find.text('Presenting Complaints & Symptoms *'), findsOneWidget);
      expect(find.byType(HealthOsComplaintSearchPicker), findsOneWidget);

      // Screen 2: Regular input fields, equal width and full length for vitals
      await tester.scrollUntilVisible(find.text('3. CLINICAL OBSERVATIONS & VITAL SIGNS'), 100, scrollable: find.byType(Scrollable).first);
      expect(find.text('3. CLINICAL OBSERVATIONS & VITAL SIGNS'), findsOneWidget);
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -120));
      await tester.pumpAndSettle();
      expect(find.byType(HealthOsVitalField), findsWidgets);

      // Screen 3: Provisional diagnosis before lab, and definitive diagnosis after lab
      await tester.scrollUntilVisible(find.text('5. CLINICAL ASSESSMENT & PROVISIONAL DIAGNOSIS'), 200, scrollable: find.byType(Scrollable).first);
      expect(find.text('5. CLINICAL ASSESSMENT & PROVISIONAL DIAGNOSIS'), findsOneWidget);
      expect(find.text('Provisional Diagnosis (Working Impression)'), findsOneWidget);

      await tester.scrollUntilVisible(find.text('6. POINT-OF-CARE DIAGNOSTIC TESTS'), 200, scrollable: find.byType(Scrollable).first);
      expect(find.text('6. POINT-OF-CARE DIAGNOSTIC TESTS'), findsOneWidget);

      await tester.scrollUntilVisible(find.text('6B. LABORATORY INVESTIGATIONS (LEVEL B1 LAB)'), 200, scrollable: find.byType(Scrollable).first);
      expect(find.text('6B. LABORATORY INVESTIGATIONS (LEVEL B1 LAB)'), findsOneWidget);

      await tester.scrollUntilVisible(find.byType(HealthOsDefinitiveDiagnosisSection), 200, scrollable: find.byType(Scrollable).first);
      expect(find.text('7. DEFINITIVE ICD-10/11 DIAGNOSES & MORBIDITY'), findsOneWidget);
      expect(find.byType(HealthOsDefinitiveDiagnosisSection), findsOneWidget);

      // Screen 4: Formulary medicine picker with search & checkboxes (no popup dialog)
      await tester.scrollUntilVisible(find.byType(HealthOsMedicineSearchPicker), 200, scrollable: find.byType(Scrollable).first);
      expect(find.text('8. TREATMENT PLAN & PRESCRIBED MEDICINES'), findsOneWidget);
      expect(find.byType(HealthOsMedicineSearchPicker), findsOneWidget);

      // Screen 5: Unified Encounter Outcome & Action Card
      await tester.scrollUntilVisible(find.byType(HealthOsEncounterOutcomeCard), 200, scrollable: find.byType(Scrollable).first);
      expect(find.byType(HealthOsEncounterOutcomeCard), findsOneWidget);
      expect(find.text('Discharged / Completed at Health Centre'), findsOneWidget);
      expect(find.text('Referred to Higher Level Facility'), findsOneWidget);
      expect(find.text('Complete & Save Encounter'), findsOneWidget);
      expect(find.text('Save as Draft'), findsOneWidget);
      expect(find.text('Cancel Encounter'), findsOneWidget);

      expect(tester.takeException(), isNull);
    });

    testWidgets('Triggers required section red banner when saving without required chief complaint', (tester) async {
      tester.view.physicalSize = const Size(800, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        MaterialApp(
          theme: HealthOSTheme.godsway(),
          home: OpdEncounterScreen(
            onNavigate: (_) {},
            initialPatient: samplePatient,
            onSaved: () {},
            onCancel: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Scroll to encounter outcome card and tap Complete button
      final outcomeCard = find.byType(HealthOsEncounterOutcomeCard);
      await tester.scrollUntilVisible(outcomeCard, 200, scrollable: find.byType(Scrollable).first);
      await tester.pumpAndSettle();

      final saveBtn = find.text('Complete & Save Encounter');
      await tester.tap(saveBtn);
      await tester.pumpAndSettle();

      // Chief complaint section should display required alert banner with red marking
      expect(find.textContaining('Chief complaint is required'), findsWidgets);
    });
  });
}
