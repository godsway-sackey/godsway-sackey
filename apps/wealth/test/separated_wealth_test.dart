import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:soos_wealth/app.dart';
import 'package:soos_wealth/data/models.dart';
import 'package:soos_wealth/data/wealth_store.dart';

void main() {
  WealthStore makeStore() => WealthStore(
    initiallyUnlocked: true,
    fixedMode: WealthMode.pension,
    storageNamespace: 'gs_wealth_pension',
    keyNamespace: 'wealth_pension',
    appId: 'gs-wealth',
  );

  test('pension app cannot switch to SmartSusu or show seeded goals', () {
    final store = makeStore();
    expect(store.activeMode, WealthMode.pension);
    expect(store.hasSavedPlan, false);
    expect(store.savedGoals, isEmpty);
    store.setActiveMode(WealthMode.susu);
    expect(store.activeMode, WealthMode.pension);
  });

  test('complete pension plan commits once, preserving contributions above tax limit', () {
    final store = makeStore();
    var notifications = 0;
    store.addListener(() => notifications++);
    expect(
      () => store.savePensionPlan(
        age: 16, basicSalaryPesewas: 500000, tier3Pesewas: 60000),
      throwsArgumentError,
    );
    expect(store.hasSavedPlan, isFalse);
    expect(notifications, 0);

    store.savePensionPlan(
      age: 35,
      basicSalaryPesewas: 500000, // GH₵ 5000
      tier3Pesewas: 100000, // GH₵ 1000, above tax-free allowance
    );
    expect(notifications, 1);
    expect(store.hasSavedPlan, isTrue);
    expect(store.pensionAge, 35);
    expect(store.pensionResult.basicSalaryPesewas, 500000);
    expect(store.pensionResult.tier3ContributionPesewas, 100000);
    expect(store.pensionResult.maxTaxFreeAllowancePesewas, 82500);
    expect(store.pensionResult.allowableTier3DeductionPesewas, 82500);
    store.resetAll();
    expect(store.hasSavedPlan, isFalse);
  });

  testWidgets('Wealth starts on Home and Planner is a distinct form',
      (tester) async {
    tester.view.physicalSize = const Size(390, 950);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final store = makeStore();
    await tester.pumpWidget(WealthApp(store: store));
    await tester.pumpAndSettle();
    expect(find.text('Wealth'), findsOneWidget);
    expect(find.text('My pension plan'), findsOneWidget);
    expect(find.byKey(const Key('finance_start_planner')), findsOneWidget);
    expect(find.text('Projected retirement value'), findsNothing);
    expect(find.byKey(const Key('wealth_quick_save')), findsNothing);
    final nav = tester.widget<NavigationBar>(
      find.byKey(const Key('wealth_separated_navigation')),
    );
    expect(nav.destinations
        .cast<NavigationDestination>()
        .map((d) => d.label)
        .toList(), ['Home', 'Planner', 'Growth', 'Support']);

    await tester.tap(find.byKey(const Key('finance_start_planner')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('finance_input_form')), findsOneWidget);
    expect(find.text('Basic monthly salary (GH₵)'), findsOneWidget);
    expect(find.text('Projected retirement value'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('salary field stays focused while entering multiple digits, results save once',
      (tester) async {
    tester.view.physicalSize = const Size(390, 950);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final store = makeStore();
    await tester.pumpWidget(WealthApp(store: store));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('finance_start_planner')));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('wealth_age_input')), '35');
    final salary = find.byKey(const Key('wealth_salary_input'));
    await tester.ensureVisible(salary);
    await tester.tap(salary);
    await tester.enterText(salary, '1');
    await tester.pump();
    expect(store.pensionBasicSalaryPesewas, 300000);
    final editable = find.descendant(
      of: salary, matching: find.byType(EditableText),
    );
    expect(tester.widget<EditableText>(editable).focusNode.hasFocus, isTrue);
    tester.testTextInput.updateEditingValue(const TextEditingValue(
      text: '12345', selection: TextSelection.collapsed(offset: 5),
    ));
    await tester.pump();
    expect(tester.widget<EditableText>(editable).focusNode.hasFocus, isTrue);
    expect(tester.widget<TextFormField>(salary).controller!.text, '12345');

    final tier3 = find.byKey(const Key('wealth_tier3_input'));
    await tester.ensureVisible(tier3);
    await tester.enterText(tier3, '1000');
    expect(store.hasSavedPlan, isFalse);
    await tester.tap(find.byKey(const Key('finance_save_calculate')));
    await tester.pumpAndSettle();
    expect(store.hasSavedPlan, isTrue);
    expect(store.pensionBasicSalaryPesewas, 1234500);
    expect(store.pensionTier3Pesewas, 100000);
    expect(find.text('My pension plan'), findsOneWidget);
    expect(find.text('Projected retirement value'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('growth is gated until saved, and goals move under Settings',
      (tester) async {
    final store = makeStore();
    await tester.pumpWidget(WealthApp(store: store));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Growth').last);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('finance_growth_empty')), findsOneWidget);
    await tester.tap(find.byKey(const Key('finance_growth_open_planner')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('finance_input_form')), findsOneWidget);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('finance_settings_save_goal')), findsOneWidget);
    expect(find.byKey(const Key('finance_settings_manage_goals')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
