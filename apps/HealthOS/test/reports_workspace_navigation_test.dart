import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:health_centre_app/src/core/data/health_centre_local_store.dart';
import 'package:health_centre_app/src/core/security/clinical_licence_access.dart';
import 'package:health_centre_app/src/features/registers_reports/presentation/reports_workspace_screen.dart';
import 'package:health_centre_app/src/theme/gs_brand_theme.dart';
import 'package:health_centre_app/src/theme/gs_brand.dart';

void main() {
  setUp(() async {
    ClinicalLicenceAccess.instance.resetForTesting();
    await HealthCentreLocalStore.instance.seedEvaluationData();
    // These specialist returns must not be visible without entitlement.
    await ClinicalLicenceAccess.instance.setGroupActive(
        'healthos_health_promotion', true);
    await ClinicalLicenceAccess.instance.setGroupActive('healthos_hiv', true);
  });

  tearDown(() => ClinicalLicenceAccess.instance.resetForTesting());

  testWidgets('ReportsWorkspaceScreen opens Health Promotion in StandardReportViewerScreen', (tester) async {
    tester.view.physicalSize = const Size(1200, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: GsBrandTheme.forMode(GSBrandMode.godsway),
        home: ReportsWorkspaceScreen(onNavigate: (_) {}),
      ),
    );
    await tester.pumpAndSettle();

    final hpFinder = find.text('Monthly Health Promotion Activities Return');
    await tester.scrollUntilVisible(
      hpFinder,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(hpFinder, findsOneWidget);

    await tester.tap(hpFinder);
    await tester.pumpAndSettle();

    // Verify StandardReportViewerScreen header with Print / Save A3 PDF action and month selector
    expect(find.byType(StandardReportViewerScreen), findsOneWidget);
    expect(find.text('Print / Save A3 PDF'), findsOneWidget);
    expect(find.byIcon(Icons.calendar_month), findsOneWidget);
    // Verify duplicate A3 card is removed
    expect(find.text('Page Size: A3 Landscape (420 × 297 mm)'), findsNothing);
    // Verify no legacy tabs (like "Summary Return" / "Source Reconciliation")
    expect(find.text('Source Reconciliation'), findsNothing);
    expect(find.text('Source Form Discrepancies'), findsNothing);
  });

  testWidgets('ReportsWorkspaceScreen opens HTC in StandardReportViewerScreen', (tester) async {
    tester.view.physicalSize = const Size(1200, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: GsBrandTheme.forMode(GSBrandMode.godsway),
        home: ReportsWorkspaceScreen(onNavigate: (_) {}),
      ),
    );
    await tester.pumpAndSettle();

    final htcFinder = find.text('HIV Testing and Counselling (HTC) Monthly Returns');
    await tester.scrollUntilVisible(
      htcFinder,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(htcFinder, findsOneWidget);

    await tester.tap(htcFinder);
    await tester.pumpAndSettle();

    expect(find.byType(StandardReportViewerScreen), findsOneWidget);
    expect(find.text('Print / Save A3 PDF'), findsOneWidget);
    expect(find.byIcon(Icons.calendar_month), findsOneWidget);
    expect(find.text('Page Size: A3 Landscape (420 × 297 mm)'), findsNothing);
    // Verify no legacy tabs
    expect(find.text('Source Breakdown'), findsNothing);
  });
}

