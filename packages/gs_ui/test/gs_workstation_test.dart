import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gs_ui/gs_ui.dart';

void main() {
  testWidgets('grouped rows show values and invoke their real actions',
      (tester) async {
    var opened = false;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: GsWorkstationGroup(children: [
          GsWorkstationRow(
            key: const Key('count_row'),
            icon: Icons.people_outline,
            label: 'Members',
            value: '42',
            onTap: () => opened = true,
          ),
          const GsWorkstationRow(
            key: Key('restricted_row'),
            icon: Icons.lock_outline,
            label: 'Finance',
            description: 'Restricted',
          ),
        ]),
      ),
    ));

    expect(find.text('42'), findsOneWidget);
    expect(find.text('Restricted'), findsOneWidget);
    await tester.tap(find.byKey(const Key('count_row')));
    expect(opened, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shortcuts remain usable on a 320px phone', (tester) async {
    tester.view.physicalSize = const Size(320, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    var selected = '';
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: GsWorkstationShortcuts(
          actions: [
            GsWorkstationAction(
              key: const Key('shortcut_one'),
              icon: Icons.point_of_sale_outlined,
              label: 'New Sale',
              onTap: () => selected = 'sale',
            ),
            const GsWorkstationAction(
              key: Key('shortcut_disabled'),
              icon: Icons.lock_outline,
              label: 'Restricted',
              onTap: null,
            ),
          ],
        ),
      ),
    ));

    await tester.tap(find.byKey(const Key('shortcut_one')));
    expect(selected, 'sale');
    expect(tester.takeException(), isNull);
  });
}
