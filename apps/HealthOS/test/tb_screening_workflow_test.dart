import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_centre_app/src/core/data/health_centre_local_store.dart';
import 'package:health_centre_app/src/features/patients/domain/patient.dart';
import 'package:health_centre_app/src/features/screening/domain/screening.dart';
import 'package:health_centre_app/src/features/screening/presentation/screening_workspace_screen.dart';
import 'package:health_centre_app/src/theme/gs_brand.dart';

void main() {
  setUp(() async {
    await HealthCentreLocalStore.instance.init();
    await HealthCentreLocalStore.instance.seedEvaluationData();
  });

  group('Ghana NTP TB Screening Domain Logic Tests', () {
    test('Adult: Cough without duration or acute cough (< 2 weeks) alone does not trigger presumptive TB', () {
      expect(
        TbScreeningRecord.evaluatePresumptive(
          isChild: false,
          cough: true,
        ),
        isFalse,
      );
      expect(
        TbScreeningRecord.evaluatePresumptive(
          isChild: false,
          cough: true,
          coughDuration: '< 2 weeks',
        ),
        isFalse,
      );
      expect(
        TbScreeningRecord.evaluatePresumptive(
          isChild: false,
          cough: true,
          coughDuration: '5 days',
        ),
        isFalse,
      );
    });

    test('Adult: Cough of 2 weeks or more triggers presumptive TB', () {
      expect(
        TbScreeningRecord.evaluatePresumptive(
          isChild: false,
          cough: true,
          coughDuration: '≥ 2 weeks',
        ),
        isTrue,
      );
      expect(
        TbScreeningRecord.evaluatePresumptive(
          isChild: false,
          cough: true,
          coughDuration: '14 days',
        ),
        isTrue,
      );
      expect(
        TbScreeningRecord.evaluatePresumptive(
          isChild: false,
          cough: true,
          coughDuration: '3 weeks',
        ),
        isTrue,
      );
    });

    test('Adult: Acute cough (< 2 weeks) combined with other symptom triggers presumptive TB', () {
      expect(
        TbScreeningRecord.evaluatePresumptive(
          isChild: false,
          cough: true,
          coughDuration: '< 2 weeks',
          fever: true,
        ),
        isTrue,
      );
    });

    test('Adult: Cough in HIV-positive patient triggers presumptive TB regardless of duration', () {
      expect(
        TbScreeningRecord.evaluatePresumptive(
          isChild: false,
          cough: true,
          coughDuration: '3 days',
          riskPopulation: 'HIV',
        ),
        isTrue,
      );
    });

    test('Adult: Unexplained loss of weight triggers presumptive TB', () {
      expect(
        TbScreeningRecord.evaluatePresumptive(
          isChild: false,
          lossOfWeight: true,
        ),
        isTrue,
      );
    });

    test('Adult: Single non-cough/weight symptom does not trigger presumptive TB', () {
      expect(
        TbScreeningRecord.evaluatePresumptive(
          isChild: false,
          nightSweats: true,
        ),
        isFalse,
      );
    });

    test('Adult: More than one other symptom triggers presumptive TB', () {
      expect(
        TbScreeningRecord.evaluatePresumptive(
          isChild: false,
          nightSweats: true,
          fever: true,
        ),
        isTrue,
      );
    });

    test('Adult: Contact of active PTB patient triggers presumptive TB', () {
      expect(
        TbScreeningRecord.evaluatePresumptive(
          isChild: false,
          contactOfPtbPatient: true,
        ),
        isTrue,
      );
    });

    test('Adult: Abnormal chest X-ray triggers presumptive TB', () {
      expect(
        TbScreeningRecord.evaluatePresumptive(
          isChild: false,
          xrayResult: 'ABNORMAL',
        ),
        isTrue,
      );
    });

    test('Child: Any cardinal symptom triggers presumptive TB per GHS register', () {
      // Child cough
      expect(
        TbScreeningRecord.evaluatePresumptive(
          isChild: true,
          childCough: true,
        ),
        isTrue,
      );
      // Failure to thrive
      expect(
        TbScreeningRecord.evaluatePresumptive(
          isChild: true,
          failureToThrive: true,
        ),
        isTrue,
      );
      // Malnutrition
      expect(
        TbScreeningRecord.evaluatePresumptive(
          isChild: true,
          malnutrition: true,
        ),
        isTrue,
      );
      // Child fever
      expect(
        TbScreeningRecord.evaluatePresumptive(
          isChild: true,
          childFever: true,
        ),
        isTrue,
      );
      // Difficulty breathing
      expect(
        TbScreeningRecord.evaluatePresumptive(
          isChild: true,
          difficultyBreathing: true,
        ),
        isTrue,
      );
      // Child contact of PTB patient
      expect(
        TbScreeningRecord.evaluatePresumptive(
          isChild: true,
          childContactOfPtbPatient: true,
        ),
        isTrue,
      );
      // No symptoms
      expect(
        TbScreeningRecord.evaluatePresumptive(
          isChild: true,
        ),
        isFalse,
      );
    });

    test('Specimen Collection data serialization preserves dates and destinations', () {
      final sampleDate = DateTime(2026, 10, 15);
      final sentDate = DateTime(2026, 10, 16);
      final rec = TbScreeningRecord(
        id: 'tb-test-sample-01',
        patientId: 'p-004',
        screeningDate: sampleDate,
        workerId: 'w-cho-1',
        isChild: false,
        cough: true,
        coughDuration: '3 weeks',
        isPresumptiveTb: true,
        outcome: 'REFERRED_FOR_TESTING',
        sampleCollected: true,
        sampleCollectionDate: sampleDate,
        sampleSentToLabDestination: 'Nkwanta District Hospital (GeneXpert Lab)',
        sampleSentDate: sentDate,
        notes: '2 sputum cups given. Sputum specimen secured.',
      );

      final json = rec.toJson();
      expect(json['sampleCollected'], isTrue);
      expect(json['sampleCollectionDate'], contains('2026-10-15'));
      expect(json['sampleSentToLabDestination'], equals('Nkwanta District Hospital (GeneXpert Lab)'));
      expect(json['sampleSentDate'], contains('2026-10-16'));

      final fromJson = TbScreeningRecord.fromJson(json);
      expect(fromJson.sampleCollected, isTrue);
      expect(fromJson.sampleSentToLabDestination, equals('Nkwanta District Hospital (GeneXpert Lab)'));
      expect(fromJson.effectiveSampleSentDestination, equals('Nkwanta District Hospital (GeneXpert Lab)'));
      expect(fromJson.coughDuration, equals('3 weeks'));
    });
  });

  group('TB Screening Workspace UI & Universal Flow Tests (Health Centre)', () {
    Widget createScreen({
      Patient? initialPatient,
      GSBrandMode brandMode = GSBrandMode.godsway,
    }) {
      final theme = brandMode == GSBrandMode.godsway
          ? ThemeData.light().copyWith(
              extensions: [GSBrandExtension.godsway],
            )
          : ThemeData.light().copyWith(
              extensions: [GSBrandExtension.sackey],
            );
      return MaterialApp(
        theme: theme,
        home: ScreeningWorkspaceScreen(
          onNavigate: (_) {},
          initialPatient: initialPatient,
        ),
      );
    }

    testWidgets('TB Home screen renders FP-style metrics cards, search, and recent activity', (tester) async {
      tester.view.physicalSize = const Size(1200, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(createScreen());
      await tester.pumpAndSettle();

      // Top title
      expect(find.text('TB'), findsOneWidget);
      expect(find.text('TB Screening & Case Finding'), findsOneWidget);

      // FP-style 4 metric cards
      expect(find.text('Total Screened'), findsOneWidget);
      expect(find.text('Presumptive TB'), findsOneWidget);
      expect(find.text('Sputum Collected'), findsOneWidget);
      expect(find.text('Sent to Lab'), findsOneWidget);

      // Search & actions
      expect(find.text('Search Patient for TB Screening'), findsOneWidget);
      expect(find.text('New Patient Registration'), findsOneWidget);

      final scrollable = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(
        find.text('Recent Clients Worked With'),
        200,
        scrollable: scrollable,
      );
      expect(find.text('Recent Clients Worked With'), findsOneWidget);
    });

    testWidgets('Selecting a patient opens Patient Dossier with "Screen Patient for TB" button and history', (tester) async {
      tester.view.physicalSize = const Size(1200, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(createScreen());
      await tester.pumpAndSettle();

      // Search for a patient
      final searchField = find.byType(TextField).first;
      expect(searchField, findsOneWidget);
      await tester.enterText(searchField, 'Kofi Mensah');
      await tester.pumpAndSettle();

      // Tap on search result
      await tester.tap(find.textContaining('HC/101/26').first);
      await tester.pumpAndSettle();

      // Client Dossier / Summary is shown
      expect(find.text('Back to TB Home'), findsOneWidget);
      expect(find.text('Screen Patient for TB'), findsOneWidget);
      expect(find.text('TB Screening History & Encounters'), findsOneWidget);
    });

    testWidgets('Tapping "Screen Patient for TB" renders all 5 vertical sections', (tester) async {
      tester.view.physicalSize = const Size(1200, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(createScreen());
      await tester.pumpAndSettle();

      // Search and select Kofi Mensah
      final searchField = find.byType(TextField).first;
      await tester.enterText(searchField, 'Kofi Mensah');
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('HC/101/26').first);
      await tester.pumpAndSettle();

      // Tap "Screen Patient for TB" button on Dossier
      final screenBtn = find.text('Screen Patient for TB');
      expect(screenBtn, findsOneWidget);
      await tester.tap(screenBtn);
      await tester.pumpAndSettle();

      // Form header and breadcrumb
      expect(find.text('Back to Client Summary'), findsOneWidget);
      expect(find.text('Ghana NTP TB Screening & Case Finding'), findsOneWidget);

      final scrollable = find.byType(Scrollable).first;

      // Section 1: Context
      expect(find.text('1. FACILITY & REFERRAL CONTEXT'), findsOneWidget);
      expect(find.text('Screening Site / Service Point *'), findsOneWidget);
      expect(find.text('Referral Source (Referred By) *'), findsOneWidget);
      expect(find.text('Risk Population Category *'), findsOneWidget);

      // Section 2: Parameters (defaults to Adult)
      expect(find.text('2. ADULT TB SCREENING PARAMETERS (≥ 15 YEARS)'), findsOneWidget);
      expect(find.text('Cough (of any duration)'), findsOneWidget);
      expect(find.text('Unexplained Loss of Weight'), findsOneWidget);
      expect(find.text('Profuse / Drenching Night Sweats'), findsOneWidget);
      expect(find.text('Fever (persistent or recurrent)'), findsOneWidget);
      expect(find.text('Chest Pain'), findsOneWidget);
      expect(find.text('Close Contact with Active PTB Patient'), findsOneWidget);

      // Section 3: Chest X-ray
      await tester.scrollUntilVisible(find.text('3. CHEST X-RAY (IF CONDUCTED)'), 100, scrollable: scrollable);
      expect(find.text('3. CHEST X-RAY (IF CONDUCTED)'), findsOneWidget);

      // Section 4: Screening Evaluation
      await tester.scrollUntilVisible(find.text('4. SCREENING EVALUATION'), 100, scrollable: scrollable);
      expect(find.text('4. SCREENING EVALUATION'), findsOneWidget);

      // Section 5: Specimen / Sample Collection
      await tester.scrollUntilVisible(find.text('5. SPECIMEN / SAMPLE COLLECTION'), 100, scrollable: scrollable);
      expect(find.text('5. SPECIMEN / SAMPLE COLLECTION'), findsOneWidget);
      expect(find.text('Specimen / Sputum Sample Collected'), findsOneWidget);
    });

    testWidgets('Switching to Child parameter set presents Child TB screening parameters', (tester) async {
      tester.view.physicalSize = const Size(1200, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(createScreen());
      await tester.pumpAndSettle();

      // Search and select Kofi Mensah
      final searchField = find.byType(TextField).first;
      await tester.enterText(searchField, 'Kofi Mensah');
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('HC/101/26').first);
      await tester.pumpAndSettle();

      // Tap Screen Patient for TB
      await tester.tap(find.text('Screen Patient for TB'));
      await tester.pumpAndSettle();

      // Choice chip for Child (<15 yrs)
      final childChip = find.text('Child (<15 yrs)');
      expect(childChip, findsOneWidget);
      await tester.tap(childChip);
      await tester.pumpAndSettle();

      final scrollable = find.byType(Scrollable).first;

      // Header switches to Child
      final childHeader = find.text('2. CHILD TB SCREENING PARAMETERS (< 15 YEARS)');
      await tester.scrollUntilVisible(childHeader, 100, scrollable: scrollable);
      expect(childHeader, findsOneWidget);

      final coughItem = find.text('Cough (persistent / recurrent)');
      await tester.scrollUntilVisible(coughItem, 100, scrollable: scrollable);
      expect(coughItem, findsOneWidget);

      final breathItem = find.text('Difficulty Breathing (wheezing / tachypnea)');
      await tester.scrollUntilVisible(breathItem, 100, scrollable: scrollable);
      expect(breathItem, findsOneWidget);
    });

    testWidgets('Toggling Specimen Sample Collected displays sample date and where sample sent to', (tester) async {
      tester.view.physicalSize = const Size(1200, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(createScreen());
      await tester.pumpAndSettle();

      // Search and select Kofi Mensah
      final searchField = find.byType(TextField).first;
      await tester.enterText(searchField, 'Kofi Mensah');
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('HC/101/26').first);
      await tester.pumpAndSettle();

      // Tap Screen Patient for TB
      await tester.tap(find.text('Screen Patient for TB'));
      await tester.pumpAndSettle();

      final scrollable = find.byType(Scrollable).first;

      // Scroll to specimen collection section
      final saveBtn = find.text('Save TB Screening & Specimen Record');
      await tester.scrollUntilVisible(saveBtn, 100, scrollable: scrollable);
      final sampleSwitch = find.text('Specimen / Sputum Sample Collected');
      expect(sampleSwitch, findsOneWidget);

      // Toggle specimen collected switch
      await tester.tap(sampleSwitch);
      await tester.pumpAndSettle();

      // Required specimen fields appear vertically
      expect(find.text('Date of Sample Collection (Date sputum received) *'), findsOneWidget);
      expect(find.text('Where Sample Was Sent To (Laboratory Destination) *'), findsOneWidget);
      expect(find.text('Date Sputum Sent to Lab *'), findsOneWidget);
      expect(find.text('Specimen Details / Remarks'), findsOneWidget);
    });

    testWidgets('Saving TB screening record automatically moves back to TB Home screen', (tester) async {
      tester.view.physicalSize = const Size(1200, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(createScreen());
      await tester.pumpAndSettle();

      // Select Kofi Mensah
      final searchField = find.byType(TextField).first;
      await tester.enterText(searchField, 'Kofi Mensah');
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('HC/101/26').first);
      await tester.pumpAndSettle();

      // Tap Screen Patient for TB
      await tester.tap(find.text('Screen Patient for TB'));
      await tester.pumpAndSettle();

      final scrollable = find.byType(Scrollable).first;

      // Scroll to Save Button
      final saveBtn = find.text('Save TB Screening & Specimen Record');
      await tester.scrollUntilVisible(saveBtn, 100, scrollable: scrollable);
      await tester.tap(saveBtn);
      await tester.pumpAndSettle();

      // Auto move back to TB Home screen!
      expect(find.text('TB Screening & Case Finding'), findsOneWidget);
      expect(find.text('Search Patient for TB Screening'), findsOneWidget);
      expect(find.text('Total Screened'), findsOneWidget);
      expect(find.text('TB Screening recorded (Negative).'), findsOneWidget);

      final scrollableHome = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(
        find.text('Recent Clients Worked With'),
        200,
        scrollable: scrollableHome,
      );
      expect(find.text('Recent Clients Worked With'), findsOneWidget);
    });

    testWidgets('Toggling cough without duration does not trigger presumptive TB; selecting ≥ 2 weeks triggers presumptive and prompts sputum collection', (tester) async {
      tester.view.physicalSize = const Size(1200, 1800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(createScreen());
      await tester.pumpAndSettle();

      // Search and select Kofi Mensah
      final searchField = find.byType(TextField).first;
      await tester.enterText(searchField, 'Kofi Mensah');
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('HC/101/26').first);
      await tester.pumpAndSettle();

      // Tap Screen Patient for TB
      await tester.tap(find.text('Screen Patient for TB'));
      await tester.pumpAndSettle();

      final scrollable = find.byType(Scrollable).first;

      // Check Section 4 initially: TB SCREEN NEGATIVE
      await tester.scrollUntilVisible(find.text('4. SCREENING EVALUATION'), 100, scrollable: scrollable);
      expect(find.text('TB SCREEN NEGATIVE'), findsOneWidget);

      // Scroll back up to cough parameter
      final coughSwitch = find.text('Cough (of any duration)');
      await tester.scrollUntilVisible(coughSwitch, -100, scrollable: scrollable);
      expect(coughSwitch, findsOneWidget);

      // Toggle cough on WITHOUT entering duration
      await tester.tap(coughSwitch);
      await tester.pumpAndSettle();

      // Verify duration hint/warning text appears
      expect(find.text('• Specify duration (< 2 weeks vs ≥ 2 weeks) to determine presumptive TB criteria.'), findsOneWidget);

      // Check Section 4: must STILL be NEGATIVE because duration is not entered!
      await tester.scrollUntilVisible(find.text('4. SCREENING EVALUATION'), 100, scrollable: scrollable);
      expect(find.text('TB SCREEN NEGATIVE'), findsOneWidget);
      expect(find.text('PRESUMPTIVE TB IDENTIFIED'), findsNothing);

      // Scroll back to Cough and select '< 2 weeks'
      await tester.scrollUntilVisible(coughSwitch, -100, scrollable: scrollable);
      final lessThanTwoWeeksChip = find.text('< 2 weeks');
      await tester.tap(lessThanTwoWeeksChip);
      await tester.pumpAndSettle();

      // Section 4: still NEGATIVE because < 2 weeks alone is acute cough
      await tester.scrollUntilVisible(find.text('4. SCREENING EVALUATION'), 100, scrollable: scrollable);
      expect(find.text('TB SCREEN NEGATIVE'), findsOneWidget);
      expect(find.text('PRESUMPTIVE TB IDENTIFIED'), findsNothing);

      // Now scroll back to Cough and select '≥ 2 weeks'
      await tester.scrollUntilVisible(coughSwitch, -100, scrollable: scrollable);
      final twoWeeksOrMoreChip = find.text('≥ 2 weeks');
      await tester.tap(twoWeeksOrMoreChip);
      await tester.pumpAndSettle();

      // Section 4: NOW becomes PRESUMPTIVE TB IDENTIFIED!
      await tester.scrollUntilVisible(find.text('4. SCREENING EVALUATION'), 100, scrollable: scrollable);
      expect(find.text('PRESUMPTIVE TB IDENTIFIED'), findsOneWidget);
      expect(find.text('Collect Sputum Now'), findsOneWidget);

      // Tap 'Collect Sputum Now' button inside evaluation card
      await tester.tap(find.text('Collect Sputum Now'));
      await tester.pumpAndSettle();

      // Verify sputum specimen collection is automatically enabled & pre-filled
      await tester.scrollUntilVisible(find.text('5. SPECIMEN / SAMPLE COLLECTION'), 100, scrollable: scrollable);
      expect(find.text('Where Sample Was Sent To (Laboratory Destination) *'), findsOneWidget);
      final destField = find.widgetWithText(TextFormField, 'District Hospital (GeneXpert Lab)');
      expect(destField, findsOneWidget);
    });

    for (final width in [320.0, 360.0, 390.0]) {
      testWidgets('Renders cleanly at ${width.toInt()}px without overflow under Godsway & Sackey', (tester) async {
        for (final brand in [GSBrandMode.godsway, GSBrandMode.sackey]) {
          tester.view.physicalSize = Size(width, 750);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(() => tester.view.resetPhysicalSize());

          await tester.pumpWidget(createScreen(brandMode: brand));
          await tester.pumpAndSettle();

          expect(find.text('TB'), findsOneWidget);
          expect(tester.takeException(), isNull);
        }
      });
    }
  });
}
