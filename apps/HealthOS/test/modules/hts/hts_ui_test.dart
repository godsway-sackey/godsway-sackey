import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_centre_app/gs_healthos_hts.dart';

void main() {
  group('HTS Mobile UI Responsiveness & Non-overflow Tests', () {
    const screenWidths = [320.0, 360.0, 375.0, 390.0];

    for (final width in screenWidths) {
      testWidgets('Renders HtsWorkspaceScreen cleanly at ${width}px without overflow',
          (WidgetTester tester) async {
        final repo = HtsEvaluationRepository(
          storageNamespace: 'test_ui_$width',
          enableDiskPersistence: false,
        );
        await repo.init('fac-test');

        tester.view.physicalSize = Size(width, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(useMaterial3: true),
            home: HtsWorkspaceScreen(
              facilityId: 'fac-test',
              facilityName: 'Test Clinic',
              isHealthCentre: false,
              canInitiateArt: false,
              repository: repo,
            ),
          ),
        );

        await tester.pumpAndSettle();

        // Verify key widgets are on screen
        expect(find.byType(HtsWorkspaceScreen), findsOneWidget);
        expect(find.text('HIV'), findsOneWidget);

        // Tap register tab
        final registerTab = find.text('Register');
        if (registerTab.evaluate().isNotEmpty) {
          await tester.tap(registerTab);
          await tester.pumpAndSettle();
        }

        // Tap logistics tab
        final logisticsTab = find.text('Logistics');
        if (logisticsTab.evaluate().isNotEmpty) {
          await tester.tap(logisticsTab);
          await tester.pumpAndSettle();
        }

        // Tap summary tab
        final summaryTab = find.text('Summary');
        if (summaryTab.evaluate().isNotEmpty) {
          await tester.tap(summaryTab);
          await tester.pumpAndSettle();
        }

        // Tap referrals tab
        final referralsTab = find.text('Referrals');
        if (referralsTab.evaluate().isNotEmpty) {
          await tester.tap(referralsTab);
          await tester.pumpAndSettle();
        }

        // No exceptions thrown and clean layout
      });
    }
  });
}

