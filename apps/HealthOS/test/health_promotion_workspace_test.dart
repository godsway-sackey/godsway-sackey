import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_centre_app/src/features/health_promotion/presentation/health_promotion_workspace_screen.dart';
import 'package:health_centre_app/src/features/registers_reports/presentation/reports_workspace_screen.dart';
import 'package:health_centre_app/src/theme/gs_brand.dart';
import 'package:health_centre_app/src/theme/gs_brand_theme.dart';
import 'package:gs_healthos_health_promotion/gs_healthos_health_promotion.dart';

import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await HealthPromotionStore.instance.initialize();
  });

  testWidgets('Health Promotion dashboard removes Top Topic Code and shows 3 metrics', (tester) async {
    tester.view.physicalSize = const Size(1200, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: GsBrandTheme.forMode(GSBrandMode.godsway),
        home: HealthPromotionWorkspaceScreen(onNavigate: (_) {}),
      ),
    );
    await tester.pumpAndSettle();

    // Verify 3 metrics are present
    expect(find.text('Total Sessions'), findsOneWidget);
    expect(find.text('People Reached'), findsOneWidget);
    expect(find.text('Male / Female'), findsOneWidget);

    // Verify Top Topic Code is completely removed
    expect(find.text('Top Topic Code'), findsNothing);
  });

  testWidgets('Clicking Health Promotion Register opens register direct', (tester) async {
    tester.view.physicalSize = const Size(1200, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: GsBrandTheme.forMode(GSBrandMode.godsway),
        home: HealthPromotionWorkspaceScreen(onNavigate: (_) {}),
      ),
    );
    await tester.pumpAndSettle();

    final registerCardFinder = find.widgetWithText(
      InkWell,
      'Health Promotion Register',
    );
    expect(registerCardFinder, findsOneWidget);

    await tester.tap(registerCardFinder);
    await tester.pumpAndSettle();

    // Directly renders HealthPromotionRegisterView in its Scaffold
    expect(find.byType(HealthPromotionRegisterView), findsOneWidget);
    expect(find.text('Health Promotion Register'), findsWidgets);

    // Back button returns cleanly
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byType(HealthPromotionWorkspaceScreen), findsOneWidget);
  });

  testWidgets('Clicking Monthly Statutory Return opens StandardReportViewerScreen direct', (tester) async {
    tester.view.physicalSize = const Size(1200, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    bool navigatedToWorkspace = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: GsBrandTheme.forMode(GSBrandMode.godsway),
        home: HealthPromotionWorkspaceScreen(
          onNavigate: (_) {
            navigatedToWorkspace = true;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    final returnCardFinder = find.widgetWithText(
      InkWell,
      'Monthly Statutory Return (GHS-HP-M01)',
    );
    expect(returnCardFinder, findsOneWidget);

    await tester.tap(returnCardFinder);
    await tester.pumpAndSettle();

    // Must NOT have navigated to workspace (Reports Home)
    expect(navigatedToWorkspace, isFalse);

    // Directly opens StandardReportViewerScreen with Print / Save PDF
    expect(find.byType(StandardReportViewerScreen), findsOneWidget);
    expect(find.text('Print / Save PDF'), findsOneWidget);

    // Back button returns to HealthPromotionWorkspaceScreen
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byType(HealthPromotionWorkspaceScreen), findsOneWidget);
  });
}
