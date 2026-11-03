import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:soos_wealth/app.dart';
import 'package:soos_wealth/data/models.dart';
import 'package:soos_wealth/data/wealth_store.dart';

void main() {
  test('pension app mode cannot be switched to SmartSusu', () {
    final store = WealthStore(
      fixedMode: WealthMode.pension,
      storageNamespace: 'gs_wealth_pension',
      keyNamespace: 'wealth_pension',
      appId: 'gs-wealth',
    );
    expect(store.activeMode, WealthMode.pension);
    expect(store.savedGoals.every((goal) => goal.mode == WealthMode.pension),
        isTrue);
    store.setActiveMode(WealthMode.susu);
    expect(store.activeMode, WealthMode.pension);
  });

  testWidgets('Wealth presents blue pension planner without SmartSusu switch',
      (tester) async {
    final store = WealthStore(
      initiallyUnlocked: true,
      fixedMode: WealthMode.pension,
      storageNamespace: 'gs_wealth_pension',
      keyNamespace: 'wealth_pension',
      appId: 'gs-wealth',
    );
    await tester.pumpWidget(WealthApp(store: store));
    await tester.pumpAndSettle();
    expect(find.text('Wealth'), findsOneWidget);
    expect(find.text('Your pension overview'), findsOneWidget);
    expect(find.text('Daily / Weekly Susu'), findsNothing);
    expect(find.text('Salaried Tax Saver'), findsNothing);
    expect(find.byKey(const Key('wealth_separated_navigation')), findsOneWidget);
    expect(find.text('Basic Monthly Salary'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
