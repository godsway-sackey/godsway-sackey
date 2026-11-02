import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:myhealth/src/presentation/healthpath_journey_survey_screen.dart';
import 'package:myhealth/src/presentation/healthpath_screen.dart';
import 'package:myhealth/src/services/myhealth_local_store.dart';
import 'package:myhealth/src/services/myhealth_service.dart';

void main() {
  group('HealthPath N-of-1 Journey Mobile Survey Screen', () {
    late MyHealthLocalStore store;
    late MyHealthService service;

    setUp(() {
      store = MyHealthLocalStore.inMemory();
      service = MyHealthService(store: store);
      service.updatePreferences(healthPathEnabled: true);
      service.createMasterPatientProfile(
        givenName: 'Kofi',
        familyName: 'Boateng',
      );
      service.recordHealthPathResearchConsent(version: 'v1.0');
    });

    tearDown(() {
      store.close();
    });

    testWidgets(
      'Survey renders a focused first question with inspiration and validation',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          MaterialApp(home: HealthPathJourneySurveyScreen(service: service)),
        );
        await tester.pumpAndSettle();

        // Step 1 header and progress
        expect(find.textContaining('1 of 4'), findsOneWidget);
        expect(
          find.text('What health question or habit do you want to explore?'),
          findsOneWidget,
        );

        // Verify inspiration chips
        expect(find.text('Walking & Blood Pressure'), findsOneWidget);
        expect(find.text('Sleep Routine & Energy'), findsOneWidget);

        // Try tapping Continue with empty field -> shows error snackbar
        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();
        expect(
          find.text('Please enter your personal goal or question to continue.'),
          findsOneWidget,
        );

        ScaffoldMessenger.of(
          tester.element(find.byType(Scaffold).first),
        ).clearSnackBars();
        await tester.pumpAndSettle();

        // Tap an inspiration chip to populate
        await tester.tap(find.text('Walking & Blood Pressure'));
        await tester.pumpAndSettle();

        // Now continue to Step 2
        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();

        // Step 2 is active
        expect(find.textContaining('2 of 4'), findsOneWidget);
        expect(
          find.text('What primary outcome will you observe and measure?'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Complete survey flow advances through all 4 steps and starts N-of-1 journey',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        bool startedNotified = false;

        await tester.pumpWidget(
          MaterialApp(
            home: HealthPathJourneySurveyScreen(
              service: service,
              onStarted: () {
                startedNotified = true;
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Step 1: Hypothesis
        await tester.enterText(
          find.byType(TextField).first,
          'Does 20-min daily meditation reduce morning systolic BP?',
        );
        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();

        // Step 2: Metric / Outcome
        expect(find.textContaining('2 of 4'), findsOneWidget);

        // Tap metric suggestion chip
        await tester.tap(
          find.text('Blood Pressure (Systolic & Diastolic mmHg)'),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();

        // Step 3: N-of-1 Research Design
        expect(find.textContaining('3 of 4'), findsOneWidget);
        expect(find.text('Select your N-of-1 Research Design'), findsOneWidget);

        // Verify vertical design cards exist with equal full length
        for (final design in kAllNof1Designs) {
          expect(find.text(design.title), findsOneWidget);
        }

        // Tap on A-B-A-B repeated design
        final ababOption = kAllNof1Designs.firstWhere(
          (d) => d.title.contains('A–B–A–B'),
        );
        await tester.ensureVisible(find.text(ababOption.title));
        await tester.tap(find.text(ababOption.title));
        await tester.pumpAndSettle();

        // Step 4: Durations & Timeline
        expect(find.textContaining('4 of 4'), findsOneWidget);
        expect(find.text('Configure Phase Durations & Review'), findsOneWidget);
        expect(find.text('ESTIMATED RESEARCH TIMELINE'), findsOneWidget);

        // Select 14 days baseline
        await tester.ensureVisible(find.text('14 days').first);
        await tester.tap(find.text('14 days').first);
        await tester.pumpAndSettle();

        // Start the journey
        await tester.tap(find.text('Start Health Journey'));
        await tester.pumpAndSettle();

        expect(startedNotified, isTrue);

        // Verify journey was persisted in service
        final journeys = service.getHealthPathJourneys();
        expect(journeys.length, equals(1));
        expect(
          journeys.first.extraDetails['goal'],
          equals('Does 20-min daily meditation reduce morning systolic BP?'),
        );
        expect(
          journeys.first.extraDetails['measure'],
          equals('Blood Pressure (Systolic & Diastolic mmHg)'),
        );
        expect(journeys.first.extraDetails['baselineDays'], equals(14));
        expect(journeys.first.extraDetails['status'], equals('active'));
      },
    );

    testWidgets(
      'Pre-populates fields smoothly when initialTemplate is passed',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        const template = JourneyTemplate(
          title: 'Screen-off Sleep Study',
          goal: 'Does screen-off 1h before bed improve deep sleep?',
          measure: 'Deep sleep (minutes)',
          designId: 'A–B–A reversal design (Withdrawal)',
          baselineDays: 7,
          phaseDurationDays: 7,
          icon: Icons.bedtime_rounded,
          color: Colors.indigo,
        );

        await tester.pumpWidget(
          MaterialApp(
            home: HealthPathJourneySurveyScreen(
              service: service,
              initialTemplate: template,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Step 1 should have pre-populated goal
        expect(
          find.text('Does screen-off 1h before bed improve deep sleep?'),
          findsOneWidget,
        );

        // Continue to Step 2
        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();

        // Step 2 should have pre-populated measure
        expect(find.text('Deep sleep (minutes)'), findsOneWidget);
      },
    );

    testWidgets(
      'HealthPathScreen launches survey screen on Explore N-of-1 Trials tap',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          MaterialApp(home: HealthPathScreen(service: service)),
        );
        await tester.pumpAndSettle();

        // Find and tap the Explore N-of-1 Trials action button
        final exploreBtn = find.text('Explore N-of-1 Trials');
        expect(exploreBtn, findsOneWidget);

        await tester.tap(exploreBtn);
        await tester.pumpAndSettle();

        // Survey screen should now be pushed
        expect(find.textContaining('1 of 4'), findsOneWidget);
        expect(
          find.text('What health question or habit do you want to explore?'),
          findsOneWidget,
        );
      },
    );
  });
}
