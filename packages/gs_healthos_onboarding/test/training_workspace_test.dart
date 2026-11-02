import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gs_healthos_onboarding/gs_healthos_onboarding.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'training_store_test.dart' show trainingSession;

void main() {
  testWidgets('preview, cancel, load twice, coverage, reopen, reset and exit', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final session = await trainingSession(prefs);
    final store = TrainingStore(session: session, preferences: prefs, facilityId: 'facility');
    var exited = false;
    Future<void> show() async {
      await tester.pumpWidget(MaterialApp(home: Scaffold(body: TrainingWorkspace(store: store, onExit: () => exited = true))));
      await tester.pumpAndSettle();
    }
    Future<void> tap(String label) async {
      await tester.ensureVisible(find.text(label));
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }
    await show();
    await tap('Preview Training Dataset');
    expect(store.read(), isNull);
    expect(find.text('Preview only — no records written.'), findsOneWidget);
    await tap('Load Training Dataset');
    await tap('Cancel');
    expect(store.read(), isNull);
    for (var i = 0; i < 2; i++) {
      await tap('Load Training Dataset');
      await tap('Confirm Load');
    }
    expect(store.read()!.patients.length, buildTrainingCohort('facility').patients.length);
    await tester.pumpWidget(const SizedBox());
    await show();
    await tap('View Training Coverage');
    expect(find.text('Persisted training coverage'), findsOneWidget);
    await tap('Reset Training Dataset');
    await tap('Cancel');
    expect(store.read(), isNotNull);
    await tap('Reset Training Dataset');
    await tap('Confirm Reset');
    expect(store.read(), isNull);
    await tap('Exit Training to Facility Application');
    expect(exited, isTrue);
    expect(tester.takeException(), isNull);
  });
  testWidgets('non-admin cannot access the training workspace', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final session = await trainingSession(prefs);
    await session.authenticate('nurse', '123456');
    final store = TrainingStore(session: session, preferences: prefs, facilityId: 'facility');
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: TrainingWorkspace(store: store, onExit: () {}))));
    await tester.pumpAndSettle();
    expect(find.text('Load Training Dataset'), findsNothing);
    expect(find.text('Access restricted to an authenticated facility administrator.'), findsOneWidget);
  });
}
