import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:soos_wealth/app.dart';
import 'package:soos_wealth/data/wealth_store.dart';
import 'package:soos_wealth/screens/save_goal_page.dart';

void main() {
  group('Save Wealth Goal Routed Page Tests (NO MODAL FORMS Enforcement)', () {
    testWidgets(
        'tapping "Save As My Goal" pushes dedicated SaveGoalPage and presents NO AlertDialog',
        (tester) async {
      tester.view.physicalSize = const Size(1200, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final store = WealthStore(initiallyUnlocked: true);
      await tester.pumpWidget(WealthApp(store: store));
      await tester.pumpAndSettle();

      // Ensure on Planner tab and scroll to Save As My Goal
      final saveBtnFinder = find.text('Save As My Goal');
      await tester.ensureVisible(saveBtnFinder);
      await tester.pumpAndSettle();
      expect(saveBtnFinder, findsOneWidget);

      // Tap Save As My Goal
      await tester.tap(saveBtnFinder);
      await tester.pumpAndSettle();

      // Verify dedicated routed page is presented
      expect(find.byType(SaveGoalPage), findsOneWidget);
      expect(find.text('Save Wealth Goal'), findsOneWidget);
      expect(find.byKey(const Key('save_goal_title_field')), findsOneWidget);
      expect(find.byKey(const Key('btn_save_goal_confirm')), findsOneWidget);
      expect(find.byKey(const Key('btn_save_goal_cancel')), findsOneWidget);

      // Verify STRICTLY NO MODAL DIALOGS OR SHEETS
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byType(SimpleDialog), findsNothing);
      expect(find.byType(BottomSheet), findsNothing);
    });

    testWidgets(
        'cancelling SaveGoalPage returns to planner without creating a goal',
        (tester) async {
      tester.view.physicalSize = const Size(1200, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final store = WealthStore(initiallyUnlocked: true);
      final initialCount = store.savedGoals.length;

      await tester.pumpWidget(WealthApp(store: store));
      await tester.pumpAndSettle();

      final saveBtnFinder = find.text('Save As My Goal');
      await tester.ensureVisible(saveBtnFinder);
      await tester.pumpAndSettle();

      await tester.tap(saveBtnFinder);
      await tester.pumpAndSettle();

      expect(find.byType(SaveGoalPage), findsOneWidget);

      // Tap Cancel button
      await tester.tap(find.byKey(const Key('btn_save_goal_cancel')));
      await tester.pumpAndSettle();

      // Returned to planner, no new goal saved
      expect(find.byType(SaveGoalPage), findsNothing);
      expect(store.savedGoals.length, initialCount);
    });

    testWidgets(
        'saving goal persists to store and navigates to Goals tab',
        (tester) async {
      tester.view.physicalSize = const Size(1200, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final store = WealthStore(initiallyUnlocked: true);
      final initialCount = store.savedGoals.length;

      await tester.pumpWidget(WealthApp(store: store));
      await tester.pumpAndSettle();

      final saveBtnFinder = find.text('Save As My Goal');
      await tester.ensureVisible(saveBtnFinder);
      await tester.pumpAndSettle();

      await tester.tap(saveBtnFinder);
      await tester.pumpAndSettle();

      // Clear and enter custom title
      await tester.enterText(
          find.byKey(const Key('save_goal_title_field')), 'Kumasi Central Market Shop');
      await tester.tap(find.byKey(const Key('btn_save_goal_confirm')));
      await tester.pumpAndSettle();

      // Verified goal persisted
      expect(store.savedGoals.length, initialCount + 1);
      expect(store.savedGoals.first.title, 'Kumasi Central Market Shop');

      // Verified snackbar and transitioned to Goals screen
      expect(find.text('Goal saved to offline targets!'), findsOneWidget);
      expect(find.text('Kumasi Central Market Shop'), findsOneWidget);
      expect(find.text('My Offline Goals'), findsOneWidget);
    });

    testWidgets('validation prevents saving empty title', (tester) async {
      tester.view.physicalSize = const Size(1200, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final store = WealthStore(initiallyUnlocked: true);
      final initialCount = store.savedGoals.length;

      await tester.pumpWidget(WealthApp(store: store));
      await tester.pumpAndSettle();

      final saveBtnFinder = find.text('Save As My Goal');
      await tester.ensureVisible(saveBtnFinder);
      await tester.pumpAndSettle();

      await tester.tap(saveBtnFinder);
      await tester.pumpAndSettle();

      // Enter empty whitespace
      await tester.enterText(
          find.byKey(const Key('save_goal_title_field')), '   ');
      await tester.tap(find.byKey(const Key('btn_save_goal_confirm')));
      await tester.pumpAndSettle();

      // Validation error shown
      expect(find.text('Please enter a goal title'), findsOneWidget);
      expect(store.savedGoals.length, initialCount);
    });

    testWidgets(
        'SaveGoalPage renders without overflow on narrow mobile screens (320px)',
        (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final store = WealthStore(initiallyUnlocked: true);
      await tester.pumpWidget(MaterialApp(
        home: SaveGoalPage(
          store: store,
          onSaved: () {},
        ),
      ));
      await tester.pumpAndSettle();

      expect(find.text('Save Wealth Goal'), findsOneWidget);
      expect(find.byKey(const Key('save_goal_title_field')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
