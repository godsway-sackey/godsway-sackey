import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:soos_wealth/app.dart';
import 'package:soos_wealth/data/models.dart';
import 'package:soos_wealth/data/wealth_store.dart';

void main() {
  test('SmartSusu has its own storage identity and cannot enter pension mode', () {
    final store = WealthStore(
      fixedMode: WealthMode.susu,
      storageNamespace: 'gs_wealth',
      keyNamespace: 'wealth',
      appId: 'gs-smartsusu',
    );
    expect(store.appId, 'gs-smartsusu');
    expect(store.activeMode, WealthMode.susu);
    expect(store.isModeLocked, isTrue);
    store.setActiveMode(WealthMode.pension);
    expect(store.activeMode, WealthMode.susu);
    store.setSusuFrequency(SusuFrequency.monthly);
    expect(store.susuResult.monthlyEquivalentPesewas, 50000);
  });

  testWidgets('green SmartSusu has no pension mode switch and retains actions',
      (tester) async {
    tester.view.physicalSize = const Size(390, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    final store = WealthStore(
      initiallyUnlocked: true,
      fixedMode: WealthMode.susu,
      storageNamespace: 'gs_wealth',
      keyNamespace: 'wealth',
      appId: 'gs-smartsusu',
    );
    await tester.pumpWidget(WealthApp(store: store));
    await tester.pumpAndSettle();
    expect(find.text('SmartSusu'), findsOneWidget);
    expect(find.byKey(const Key('wealth_separated_navigation')), findsOneWidget);
    expect(find.text('Daily / Weekly Susu'), findsNothing);
    expect(find.text('Salaried Tax Saver'), findsNothing);
    expect(find.text('Your savings overview'), findsOneWidget);
    expect(find.byKey(const Key('wealth_quick_save')), findsOneWidget);
    expect(find.text('Every Day'), findsOneWidget);
    expect(find.text('Every Week'), findsOneWidget);
    expect(find.text('Every Month'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('support consent workflow remains reachable', (tester) async {
    final store = WealthStore(
      initiallyUnlocked: true,
      fixedMode: WealthMode.susu,
      appId: 'gs-smartsusu',
    );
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
