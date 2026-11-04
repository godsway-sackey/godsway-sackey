import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:health_centre_app/src/core/data/health_centre_local_store.dart';
import 'package:health_centre_app/src/core/security/clinical_licence_access.dart';
import 'package:health_centre_app/src/features/registers_reports/presentation/standard_registers_screen.dart';
import 'package:health_centre_app/src/theme/gs_brand_theme.dart';
import 'package:health_centre_app/src/theme/gs_brand.dart';

void main() {
  setUp(() async {
    // The TB and HIV registers are deliberately access-controlled. This test
    // checks the complete catalogue as an explicitly entitled staff session.
    ClinicalLicenceAccess.instance.resetForTesting();
    await HealthCentreLocalStore.instance.seedEvaluationData();
    await ClinicalLicenceAccess.instance.setGroupActive('healthos_tb', true);
    await ClinicalLicenceAccess.instance.setGroupActive('healthos_hiv', true);
  });

  tearDown(() => ClinicalLicenceAccess.instance.resetForTesting());

  testWidgets('StandardRegistersScreen in Health Centre renders all 10 continuous GHS source registers', (tester) async {
    tester.view.physicalSize = const Size(1200, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: GsBrandTheme.forMode(GSBrandMode.godsway),
        home: StandardRegistersScreen(onNavigate: (_) {}),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('GHS Continuous Source Registers'), findsOneWidget);
    expect(find.text('OPD Attendance Register'), findsOneWidget);
    expect(find.text('Consulting Room Register'), findsOneWidget);
    expect(find.text('Antenatal Care (ANC) Register'), findsOneWidget);
    expect(find.text('Labor & Delivery Register'), findsOneWidget);
    expect(find.text('Postnatal Care (PNC) Register'), findsOneWidget);
    expect(find.text('Child Health (CWC) Register'), findsOneWidget);
    expect(find.text('FP Daily Log Book (Attendance)'), findsOneWidget);
    expect(find.text('FP Client Register (New Acceptors)'), findsOneWidget);
    expect(find.text('TB Screening & Presumptive Register'), findsOneWidget);
    expect(find.text('HIV Testing & Counselling (HTC) Register'), findsOneWidget);
    expect(find.text('GHS Laboratory Register'), findsOneWidget);
  });

  testWidgets('Can navigate into OPD Attendance Register and view columns after showing all dates', (tester) async {
    tester.view.physicalSize = const Size(1200, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: GsBrandTheme.forMode(GSBrandMode.godsway),
        home: StandardRegistersScreen(onNavigate: (_) {}),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('OPD Attendance Register'));
    await tester.pumpAndSettle();

    if (find.text('Show all dates').evaluate().isNotEmpty) {
      await tester.tap(find.text('Show all dates'));
      await tester.pumpAndSettle();
    } else if (find.text('Show All').evaluate().isNotEmpty) {
      await tester.tap(find.text('Show All'));
      await tester.pumpAndSettle();
    }

    expect(find.text('FOLDER NO'), findsOneWidget);
    expect(find.text('NAME'), findsOneWidget);
    expect(find.text('ADDRESS'), findsOneWidget);
  });

  testWidgets('Can navigate into Antenatal Care Register and see columns', (tester) async {
    tester.view.physicalSize = const Size(1200, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: GsBrandTheme.forMode(GSBrandMode.godsway),
        home: StandardRegistersScreen(onNavigate: (_) {}),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Antenatal Care (ANC) Register'));
    await tester.pumpAndSettle();

    if (find.text('Show all dates').evaluate().isNotEmpty) {
      await tester.tap(find.text('Show all dates'));
      await tester.pumpAndSettle();
    } else if (find.text('Show All').evaluate().isNotEmpty) {
      await tester.tap(find.text('Show All'));
      await tester.pumpAndSettle();
    }

    expect(find.text('GRAV/PAR'), findsOneWidget);
    expect(find.text('GA (WKS)'), findsOneWidget);
  });

  testWidgets('FP Daily Log Book separates BP from WT and has no checkboxes', (tester) async {
    tester.view.physicalSize = const Size(1200, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: GsBrandTheme.forMode(GSBrandMode.godsway),
        home: StandardRegistersScreen(onNavigate: (_) {}),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('FP Daily Log Book (Attendance)'));
    await tester.pumpAndSettle();

    if (find.text('Show all dates').evaluate().isNotEmpty) {
      await tester.tap(find.text('Show all dates'));
      await tester.pumpAndSettle();
    } else if (find.text('Show All').evaluate().isNotEmpty) {
      await tester.tap(find.text('Show All'));
      await tester.pumpAndSettle();
    }

    // Verify separate BP and WT (KG) columns exist, and BP / WT combined column does not exist
    expect(find.text('BP'), findsOneWidget);
    expect(find.text('WT (KG)'), findsOneWidget);
    expect(find.text('BP / WT'), findsNothing);

    // Verify no checkbox column in DataTable
    expect(find.byType(Checkbox), findsNothing);

    // Verify tapping client row opens summary modal directly
    final newCell = find.text('New');
    if (newCell.evaluate().isNotEmpty) {
      await tester.tap(newCell.first);
      await tester.pumpAndSettle();
      expect(find.text('FP Daily Log Book Entry'), findsOneWidget);
      expect(find.text('Blood Pressure'), findsOneWidget);
      expect(find.text('Weight'), findsOneWidget);
    }
  });

  testWidgets('Can navigate into GHS Laboratory Register and view columns after showing all dates', (tester) async {
    tester.view.physicalSize = const Size(1200, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: GsBrandTheme.forMode(GSBrandMode.godsway),
        home: StandardRegistersScreen(onNavigate: (_) {}),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('GHS Laboratory Register'));
    await tester.pumpAndSettle();

    if (find.text('Show all dates').evaluate().isNotEmpty) {
      await tester.tap(find.text('Show all dates'));
      await tester.pumpAndSettle();
    } else if (find.text('Show All').evaluate().isNotEmpty) {
      await tester.tap(find.text('Show All'));
      await tester.pumpAndSettle();
    }

    expect(find.text('ACCESSION / ID'), findsOneWidget);
    expect(find.text('REQUESTING SERVICE'), findsOneWidget);
    expect(find.text('INVESTIGATION(S)'), findsOneWidget);
    expect(find.text('RESULTS'), findsOneWidget);
  });
}

