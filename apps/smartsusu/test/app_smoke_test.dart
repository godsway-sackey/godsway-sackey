import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:soos_wealth/app.dart';
import 'package:soos_wealth/data/models.dart';
import 'package:soos_wealth/data/wealth_store.dart';

void main() {
  WealthStore makeStore() => WealthStore(
    initiallyUnlocked: true,
    fixedMode: WealthMode.susu,
    storageNamespace: 'gs_wealth',
    keyNamespace: 'wealth',
    appId: 'gs-smartsusu',
  );

  test('SmartSusu has independent identity, stays in susu mode, and saves atomically', () {
    final store = makeStore();
    expect(store.appId, 'gs-smartsusu');
    expect(store.activeMode, WealthMode.susu);
    expect(store.isModeLocked, isTrue);
    expect(store.savedGoals, isEmpty);
    expect(store.hasSavedPlan, isFalse);
    store.setActiveMode(WealthMode.pension);
    expect(store.activeMode, WealthMode.susu);
    store.saveSusuPlan(
      frequency: SusuFrequency.monthly,
      dropPesewas: 50000,
      years: 2,
    );
    expect(store.hasSavedPlan, isTrue);
    expect(store.susuResult.monthlyEquivalentPesewas, 50000);
    expect(store.susuResult.totalCashDepositedPesewas, 1200000);
    store.resetAll();
    expect(store.hasSavedPlan, isFalse);
  });

  testWidgets('SmartSusu has simple Home and a separate three-step Planner',
      (tester) async {
    tester.view.physicalSize = const Size(390, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    final store = makeStore();
    await tester.pumpWidget(WealthApp(store: store));
    await tester.pumpAndSettle();

    expect(find.text('SmartSusu'), findsOneWidget);
    expect(find.text('My savings plan'), findsOneWidget);
    expect(find.text('Salaried Tax Saver'), findsNothing);
    expect(find.text('Your savings overview'), findsNothing);
    expect(find.byKey(const Key('wealth_quick_save')), findsNothing);
    expect(find.byKey(const Key('finance_start_planner')), findsOneWidget);
    final nav = tester.widget<NavigationBar>(
      find.byKey(const Key('wealth_separated_navigation')),
    );
    expect(nav.destinations.cast<NavigationDestination>()
      .map((destination) => destination.label).toList(),
      ['Home', 'Planner', 'Growth', 'Support']);

    await tester.tap(find.byKey(const Key('finance_start_planner')));
    await tester.pumpAndSettle();
    expect(find.text('Make your savings plan'), findsOneWidget);
    expect(find.text('1. When will you save?'), findsOneWidget);
    expect(find.text('2. How much will you save?'), findsOneWidget);
    expect(find.text('3. For how many years?'), findsOneWidget);
    expect(find.byKey(const Key('smartsusu_frequency_daily')), findsOneWidget);
    expect(find.byKey(const Key('smartsusu_frequency_weekly')), findsOneWidget);
    expect(find.byKey(const Key('smartsusu_frequency_monthly')), findsOneWidget);
    expect(find.byKey(const Key('smartsusu_years_plus')), findsOneWidget);
    expect(find.byKey(const Key('smartsusu_years_input')), findsOneWidget);
    expect(find.byKey(const Key('finance_save_calculate')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('SmartSusu amount accepts multiple digits and only updates on Save',
      (tester) async {
    tester.view.physicalSize = const Size(390, 1000);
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

    await tester.tap(find.byKey(const Key('smartsusu_frequency_weekly')));
    final amount = find.byKey(const Key('smartsusu_amount_input'));
    await tester.ensureVisible(amount);
    await tester.enterText(amount, '250');
    expect(store.susuFrequency, SusuFrequency.daily);
    expect(store.susuDropPesewas, 2000);
    final years = find.byKey(const Key('smartsusu_years_input'));
    await tester.ensureVisible(years);
    await tester.enterText(years, '3');
    await tester.tap(find.byKey(const Key('finance_save_calculate')));
    await tester.pumpAndSettle();
    expect(store.hasSavedPlan, isTrue);
    expect(store.susuFrequency, SusuFrequency.weekly);
    expect(store.susuDropPesewas, 25000);
    expect(store.susuYears, 3);
    expect(find.text('My savings plan'), findsOneWidget);
    expect(find.text('Possible total'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('support consent workflow remains reachable',
      (tester) async {
    final store = makeStore();
    await tester.pumpWidget(WealthApp(store: store));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Support').last);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('support_name_field')), findsOneWidget);
    expect(find.byKey(const Key('support_phone_field')), findsOneWidget);
    expect(find.byKey(const Key('support_consent_checkbox')), findsOneWidget);
    final submit = tester.widget<FilledButton>(
      find.byKey(const Key('support_submit_button')));
    expect(submit.onPressed, isNull);
    expect(find.byKey(const Key('whatsapp_share_button')), findsOneWidget);
  });
}
