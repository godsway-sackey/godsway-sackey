import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gs_brand/gs_brand.dart';
import 'package:soos_openqual/app/openqual_app.dart';
import 'package:soos_openqual/domain/session_setup.dart';
import 'package:soos_openqual/features/home/openqual_home.dart';

void main() {
  testWidgets('first run leads to an accessible four-tab workspace', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(const GsOpenQualApp());
    await tester.pumpAndSettle();

    expect(find.text('Setup QualiCode PIN'), findsOneWidget);
    expect(find.text('Admin account with 6 digit pin'), findsOneWidget);

    // Accept terms & privacy checkbox
    await tester.tap(find.byKey(const Key('terms_agreement_checkbox')));
    await tester.pump();

    // Enter initial 6-digit PIN: 1, 2, 3, 4, 5, 6
    for (final digit in ['1', '2', '3', '4', '5', '6']) {
      await tester.tap(find.widgetWithText(InkWell, digit));
      await tester.pump();
    }
    await tester.pumpAndSettle();

    // Now asks for confirmation
    expect(find.text('Confirm QualiCode PIN'), findsOneWidget);

    // Confirm 6-digit PIN: 1, 2, 3, 4, 5, 6
    for (final digit in ['1', '2', '3', '4', '5', '6']) {
      await tester.tap(find.widgetWithText(InkWell, digit));
      await tester.pump();
    }
    await tester.pumpAndSettle();

    for (final label in ['Projects', 'Data', 'Coding', 'Analysis']) {
      expect(find.text(label), findsWidgets);
    }
    expect(find.text('Settings'), findsOneWidget);
    expect(find.byKey(const Key('qualicode_themed_navigation')), findsOneWidget);
    expect(find.byKey(const Key('qualicode_quick_project')), findsOneWidget);
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('qualicode_themed_navigation')), findsOneWidget);
    expect(find.text('Session administrator'), findsOneWidget);
    await tester.tap(find.text('Projects').last);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('qualicode_quick_project')), findsOneWidget);

    await tester.tap(find.text('Data'));
    await tester.pumpAndSettle();
    expect(
      find.text('Protected data workspace is not enabled'),
      findsOneWidget,
    );
  });

  testWidgets(
    'four navigation destinations remain available at 200 percent text scale',
    (tester) async {
      tester.view.physicalSize = const Size(320, 1000);
      tester.view.devicePixelRatio = 1;
      tester.binding.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(
        tester.binding.platformDispatcher.clearTextScaleFactorTestValue,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: GsTheme.light,
          home: OpenQualHome(
            administrator: const SessionAdministrator(
              displayName: 'Research Admin',
            ),
            onEndSession: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      for (final label in ['Projects', 'Data', 'Coding', 'Analysis']) {
        expect(find.text(label), findsWidgets);
      }
      expect(find.byKey(const Key('qualicode_themed_navigation')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
