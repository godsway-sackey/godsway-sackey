import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gs_ui/gs_ui.dart';

void main() {
  test('never permits a fifth tab', () {
    const item = GsNavItem(icon: Icons.home, label: 'Home');
    expect(() => GsBottomNav(items: List.filled(5, item), selectedIndex: 0, onSelected: (_) {}),
        throwsArgumentError);
  });

  testWidgets('large text on narrow phones keeps four destinations', (tester) async {
    tester.view.physicalSize = const Size(320, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    final tabs = [
      const GsNavItem(icon: Icons.home, label: 'Home'),
      const GsNavItem(icon: Icons.fact_check, label: 'Attendance'),
      const GsNavItem(icon: Icons.people, label: 'People'),
      const GsNavItem(icon: Icons.wallet, label: 'Finance'),
    ];
    await tester.pumpWidget(MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(2)),
        child: child!,
      ),
      home: Scaffold(bottomNavigationBar: GsBottomNav(
        items: tabs, selectedIndex: 1, onSelected: (_) {},
      )),
    ));
    expect(find.text('Attendance'), findsOneWidget);
    expect(find.text('Finance'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('four labeled large destinations respond to taps', (tester) async {
    int selected = -1;
    final items = [
      const GsNavItem(icon: Icons.home, label: 'Home'),
      const GsNavItem(icon: Icons.how_to_reg, label: 'Attendance'),
      const GsNavItem(icon: Icons.people, label: 'People'),
      const GsNavItem(icon: Icons.account_balance_wallet, label: 'Finance'),
    ];
    await tester.pumpWidget(MaterialApp(home: Scaffold(
      bottomNavigationBar: GsBottomNav(items: items, selectedIndex: 0, onSelected: (i) => selected = i),
    )));
    expect(find.text('Finance'), findsOneWidget);
    expect(find.text('People'), findsOneWidget);
    final homeIcon = tester.widget<Icon>(find.byIcon(Icons.home));
    expect(homeIcon.size, greaterThanOrEqualTo(24));
    await tester.tap(find.text('People'));
    expect(selected, 2);
  });

  testWidgets('GsFooter displays mandatory ownership and as is text', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: GsFooter())));
    expect(
      find.text('Developed by Godsway Sackey. Apps are public, free to use, and provided "as is."'),
      findsOneWidget,
    );
  });
}
