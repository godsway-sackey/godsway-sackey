import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gs_brand/gs_brand.dart';
import 'package:soos_emr/data/emr_store.dart';
import 'package:soos_emr/screens/patients_page.dart';

void main() {
  // Synthetic seeded patients only. This test intentionally does not change
  // DOB/estimated-age behaviour or exercise real clinical records.
  for (final width in [320.0, 390.0, 768.0, 1280.0]) {
    for (final textScale in [1.0, 2.0]) {
      testWidgets('Patients header and search fit at ${width.toInt()} px and ${textScale}x',
          (tester) async {
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final store = EmrStore(initiallyUnlocked: true);
        await tester.pumpWidget(MaterialApp(
          theme: GsTheme.emr,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(textScale),
            ),
            child: child!,
          ),
          home: PatientsPage(store: store),
        ));
        await tester.pumpAndSettle();

        final search = tester.widget<TextField>(
          find.byKey(const Key('emr_patients_search')),
        );
        expect(search.decoration?.hintText, 'Search patients');
        expect(find.text('Master Patient Index (MPI)'), findsNothing);
        expect(find.text('Patients'), findsOneWidget);
        expect(find.textContaining('coverage number or area'), findsWidgets);

        final addPatient = find.byKey(const Key('emr_new_patient_action'));
        expect(addPatient, findsOneWidget);
        expect(tester.getSize(addPatient).height, greaterThanOrEqualTo(44));
        expect(tester.getSize(addPatient).width, greaterThanOrEqualTo(44));

        if (width < 380 || textScale == 2.0) {
          expect(find.byTooltip('New Patient'), findsOneWidget);
          expect(find.widgetWithText(ElevatedButton, 'New Patient'), findsNothing);
        } else {
          expect(find.widgetWithText(ElevatedButton, 'New Patient'), findsOneWidget);
        }
        expect(tester.takeException(), isNull,
            reason: 'Overflow or layout exception at ${width}px, ${textScale}x');
      });
    }
  }

  testWidgets('New Patient action remains usable and search can be cleared',
      (tester) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    final store = EmrStore(initiallyUnlocked: true);
    await tester.pumpWidget(MaterialApp(
      theme: GsTheme.emr,
      home: PatientsPage(store: store),
    ));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('emr_patients_search')), 'not-a-real-patient');
    await tester.pumpAndSettle();
    expect(find.text('No matching patient found'), findsOneWidget);
    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();
    expect(find.text('No matching patient found'), findsNothing);

    await tester.tap(find.byKey(const Key('emr_new_patient_action')));
    await tester.pumpAndSettle();
    expect(find.byType(Form), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
