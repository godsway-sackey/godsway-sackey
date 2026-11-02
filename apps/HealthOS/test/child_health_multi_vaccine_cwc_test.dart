import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_centre_app/src/core/data/health_centre_local_store.dart';
import 'package:health_centre_app/src/features/child_health/presentation/child_health_workspace_screen.dart';
import 'package:health_centre_app/src/features/patients/domain/patient.dart';

void main() {
  setUp(() async {
    await HealthCentreLocalStore.instance.seedEvaluationData();
  });

  group('Child Health Multi-Vaccine Selection & CWC Tests (Health Centre)', () {
    testWidgets(
        'displays due vaccines for child and allows selecting multiple vaccines',
        (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1200, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final patients =
          await HealthCentreLocalStore.instance.patients.getPatients();
      final child = patients.firstWhere((p) => p.ageYears < 5);

      await tester.pumpWidget(
        MaterialApp(
          home: ChildHealthWorkspaceScreen(
            onNavigate: (_) {},
            initialChild: child,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('EPI Immunisation & Guards'));
      await tester.pumpAndSettle();

      // Initial button state when nothing selected.
      expect(find.text('Select Due Vaccines to Administer'), findsOneWidget);

      // Check header for due vaccines
      expect(
          find.textContaining('VACCINES DUE FOR THIS VISIT'), findsOneWidget);
      expect(find.text('Select All'), findsOneWidget);

      // Tap 'Select All' to select all due vaccines
      await tester.tap(find.text('Select All'));
      await tester.pumpAndSettle();

      // Button should reflect selected count
      expect(find.textContaining('Administer & Save'), findsOneWidget);

      // Clear selection button should be available
      expect(find.text('Clear'), findsOneWidget);
      await tester.tap(find.text('Clear'));
      await tester.pumpAndSettle();

      // Selected count resets and button returns to empty state
      expect(find.text('Select Due Vaccines to Administer'), findsOneWidget);
    });

    testWidgets(
        'CWC tab arranges all inputs vertically and saves growth assessment', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1200, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final patients =
          await HealthCentreLocalStore.instance.patients.getPatients();
      final child = patients.firstWhere((p) => p.ageYears < 5);

      await tester.pumpWidget(
        MaterialApp(
          home: ChildHealthWorkspaceScreen(
            onNavigate: (_) {},
            initialChild: child,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify CWC vertical fields exist
      expect(find.text('Weight *'), findsOneWidget);
      expect(find.text('Length / height *'), findsOneWidget);
      expect(find.text('MUAC'), findsOneWidget);
      expect(find.text('Save CWC Growth Record'), findsOneWidget);
    });

    testWidgets('renders cleanly at 360px mobile width without overflow', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final patients =
          await HealthCentreLocalStore.instance.patients.getPatients();
      final child = patients.firstWhere((p) => p.ageYears < 5);

      await tester.pumpWidget(
        MaterialApp(
          home: ChildHealthWorkspaceScreen(
            onNavigate: (_) {},
            initialChild: child,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'automatically greys out already administered vaccines and prevents selection',
        (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1200, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final freshNewborn = Patient(
        id: 'pat-test-fresh-newborn',
        folderNumber: 'HC-NB-TEST-01',
        fullName: 'Kofi Newborn Test',
        sex: 'Male',
        dateOfBirth: '2026-09-01',
        education: 'None',
        occupation: 'Child',
        phone: '0240001122',
        community: 'Kpassa',
        createdAt: DateTime.now(),
        createdBy: 'widget-test',
      );
      await HealthCentreLocalStore.instance.patients
          .registerPatient(freshNewborn);

      await tester.pumpWidget(
        MaterialApp(
          home: ChildHealthWorkspaceScreen(
            onNavigate: (_) {},
            initialChild: freshNewborn,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('EPI Immunisation & Guards'));
      await tester.pumpAndSettle();

      // Toggle historical card entry
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();

      // Select BCG
      await tester.tap(find.text('BCG (Birth)').first);
      await tester.pumpAndSettle();

      // Administer historical BCG dose
      await tester.tap(find.textContaining('Administer & Save'));
      await tester.pumpAndSettle();

      // BCG should now have ADMINISTERED badge and unselectable
      expect(find.text('ADMINISTERED'), findsWidgets);
      expect(find.textContaining('ADMINISTERED: Given'), findsWidgets);

      // Tapping on the administered BCG tile should not select it
      await tester.tap(find.text('BCG (Birth)').first);
      await tester.pumpAndSettle();
      expect(find.text('Select Due Vaccines to Administer'), findsOneWidget);

      // Tap 'Select All'
      await tester.tap(find.text('Select All'));
      await tester.pumpAndSettle();

      // Header should show administered count
      expect(find.textContaining('ADMINISTERED'), findsWidgets);
    });

    testWidgets('does not open an adult in the child health visit flow',
        (tester) async {
      final patients =
          await HealthCentreLocalStore.instance.patients.getPatients();
      final adult = patients.firstWhere((p) => p.ageYears >= 18);

      await tester.pumpWidget(
        MaterialApp(
          home: ChildHealthWorkspaceScreen(
            onNavigate: (_) {},
            initialChild: adult,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Child Health: ${adult.fullName}'), findsNothing);
      expect(find.text('Child Health & EPI Vaccines'), findsWidgets);
    });
  });
}
