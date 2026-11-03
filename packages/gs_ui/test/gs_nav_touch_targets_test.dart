import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gs_ui/gs_ui.dart';

void main() {
  // The target is the full InkWell, not just its 26px decorative icon.
  // Check both the nominal and enlarged-text hit regions.
  for (final width in [320.0, 390.0, 768.0, 1280.0]) {
    for (final textScale in [1.0, 2.0]) {
      testWidgets(
          'GS navigation has >=48px targets at ${width.toInt()}px, ${textScale}x text',
          (tester) async {
        tester.view.physicalSize = Size(width, 850);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        int selected = -1;
        const tabs = [
          GsNavItem(icon: Icons.home_outlined, label: 'Home'),
          GsNavItem(icon: Icons.people_outline, label: 'People'),
          GsNavItem(icon: Icons.calendar_today_outlined, label: 'Attendance'),
          GsNavItem(icon: Icons.account_balance_wallet_outlined, label: 'Finance'),
        ];

        await tester.pumpWidget(MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(textScale),
            ),
            child: child!,
          ),
          home: Scaffold(
            bottomNavigationBar: GsBottomNav(
              items: tabs,
              selectedIndex: 0,
              onSelected: (index) => selected = index,
            ),
          ),
        ));
        await tester.pumpAndSettle();

        final targets = find.byType(InkWell);
        expect(targets, findsNWidgets(4));
        for (var i = 0; i < 4; i++) {
          final size = tester.getSize(targets.at(i));
          expect(size.width, greaterThanOrEqualTo(48),
              reason: 'Tab $i width at ${width.toInt()}px');
          expect(size.height, greaterThanOrEqualTo(48),
              reason: 'Tab $i height at ${textScale}x');
        }
        await tester.tap(targets.at(1));
        expect(selected, 1);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
