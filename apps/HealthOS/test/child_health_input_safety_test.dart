import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_centre_app/src/core/data/health_centre_local_store.dart';
import 'package:health_centre_app/src/features/child_health/presentation/child_health_workspace_screen.dart';

void main() {
  setUp(() async => HealthCentreLocalStore.instance.seedEvaluationData());

  testWidgets('starts child health entry without invented clinical values',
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
    await tester.tap(find.text('EPI Immunisation & Guards'));
    await tester.pumpAndSettle();

    expect(find.text('PEN-9941'), findsNothing);
    expect(find.text('2026-10-09'), findsNothing);
    expect(find.text('Vaccine Batch Number *'), findsNothing);
    expect(find.text('Programme stock item actually used *'), findsOneWidget);
  });
}
