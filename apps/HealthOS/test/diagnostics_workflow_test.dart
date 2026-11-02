import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_centre_app/src/core/data/evaluation_fixtures.dart';
import 'package:health_centre_app/src/core/data/health_centre_local_store.dart';
import 'package:health_centre_app/src/features/diagnostics/presentation/diagnostics_workspace_screen.dart';

void main() {
  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await HealthCentreLocalStore.instance.seedEvaluationData();
  });

  group('Diagnostics / Laboratory Universal Architecture & Clinical Workflow Tests', () {
    testWidgets('Diagnostics Home renders metrics, search field, and work queues', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1200, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(useMaterial3: true),
          home: const DiagnosticsWorkspaceScreen(),
        ),
      );
      await tester.pumpAndSettle();

      // Verify Module Home title & metrics
      expect(find.text('Diagnostics & Laboratory Services'), findsWidgets);
      expect(find.text('Orders Received'), findsOneWidget);
      expect(find.text('Pending Specimen'), findsOneWidget);
      expect(find.text('Tests in Progress'), findsOneWidget);
      expect(find.text('Completed / Referrals'), findsOneWidget);

      // Verify Search section
      expect(find.text('Search Diagnostics Client'), findsOneWidget);
    });

    testWidgets('Selecting a patient opens SharedClientSummary first, not the encounter form', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1200, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(useMaterial3: true),
          home: const DiagnosticsWorkspaceScreen(),
        ),
      );
      await tester.pumpAndSettle();

      final searchField = find.byType(TextField).first;
      final patient = EvaluationFixtures.samplePatients.first;
      await tester.enterText(searchField, patient.fullName);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Summary').first);
      await tester.pumpAndSettle();

      // Verify Client Summary is displayed
      expect(find.text('Add Laboratory Order'), findsOneWidget);
      expect(find.text('Back to Diagnostics Home'), findsOneWidget);

      // Verify order form is NOT open yet
      expect(find.text('1. Ordering Context & Requesting Service'), findsNothing);
    });

    testWidgets('Tapping Add Laboratory Order opens investigation request form', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1200, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(useMaterial3: true),
          home: const DiagnosticsWorkspaceScreen(),
        ),
      );
      await tester.pumpAndSettle();

      final searchField = find.byType(TextField).first;
      final patient = EvaluationFixtures.samplePatients.first;
      await tester.enterText(searchField, patient.fullName);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Summary').first);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Add Laboratory Order'));
      await tester.pumpAndSettle();

      // Form header & step 1
      expect(find.text('1. Ordering Context & Requesting Service'), findsOneWidget);
      expect(find.text('Clinical Indication / Provisional Diagnosis *'), findsOneWidget);
    });
  });
}

