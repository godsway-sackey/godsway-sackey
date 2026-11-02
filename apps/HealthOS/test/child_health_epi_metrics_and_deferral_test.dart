import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_centre_app/src/core/data/health_centre_local_store.dart';
import 'package:health_centre_app/src/features/child_health/presentation/child_health_workspace_screen.dart';

void main() {
  setUp(() async => HealthCentreLocalStore.instance.seedEvaluationData());

  testWidgets('EPI Workspace displays Children Vaccinated and PENTA Dropout Rate metrics',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ChildHealthWorkspaceScreen(
          onNavigate: (_) {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Verify metrics focus on children vaccinated rather than doses
    expect(find.text('Children Vaccinated'), findsOneWidget);
    expect(find.text('Monthly Coverage'), findsOneWidget);
    expect(find.text('PENTA Dropout Rate'), findsOneWidget);
  });

  testWidgets('Child Health EPI tab displays non-vaccination reason when vaccines due but none selected',
      (tester) async {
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

    // Navigate to EPI tab
    await tester.tap(find.text('EPI Immunisation & Guards'));
    await tester.pumpAndSettle();

    // Verify the non-vaccination / deferral reason section is present
    expect(find.text('WEIGHING VISIT ONLY / DEFERRAL REASON'), findsOneWidget);
    expect(
        find.text('Reason due vaccination was not administered *'), findsOneWidget);
    expect(
        find.text('Record Non-Vaccination Reason / Deferral'), findsOneWidget);
  });
}

