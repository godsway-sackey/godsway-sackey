import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:soos_emr/app.dart';
import 'package:soos_emr/data/emr_store.dart';
import 'package:soos_emr/data/models.dart';
import 'package:soos_emr/screens/sync_page.dart';
import 'package:soos_emr/services/export_service.dart';

void main() {
  testWidgets('mobile Patients label is short and DOB comes before calculated age',
      (tester) async {
    tester.view.physicalSize = const Size(390, 950);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final store = EmrStore(initiallyUnlocked: true);
    await tester.pumpWidget(EmrApp(store: store));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('emr_tab_patients')));
    await tester.pumpAndSettle();
    expect(find.text('Master Patient Index (MPI)'), findsNothing);
    expect(find.text('Patients'), findsWidgets);
    expect(find.text('Search patients'), findsOneWidget);

    await tester.tap(find.text('New Patient'));
    await tester.pumpAndSettle();
    expect(find.text('New Patient'), findsOneWidget);
    expect(find.byKey(const Key('emr_patient_dob')), findsOneWidget);
    expect(find.byKey(const Key('emr_patient_age')), findsOneWidget);
    final dob = find.descendant(
      of: find.byKey(const Key('emr_patient_dob')),
      matching: find.byType(TextFormField),
    );
    await tester.ensureVisible(dob);
    await tester.enterText(dob, '01-05-1990');
    await tester.pumpAndSettle();
    final age = tester.widget<TextFormField>(
      find.byKey(const Key('emr_patient_age')),
    );
    expect(age.readOnly, isTrue);
    expect(age.controller?.text, isNotEmpty);
    expect(find.byTooltip('Choose Date of birth from calendar'),
      findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('data actions render only after selection, not 214 record QR frames',
      (tester) async {
    final store = EmrStore(initiallyUnlocked: true);
    await tester.pumpWidget(MaterialApp(home: SyncPage(store: store)));
    await tester.pumpAndSettle();
    expect(find.text('Data management'), findsOneWidget);
    expect(find.byKey(const Key('emr_data_send')), findsOneWidget);
    expect(find.byKey(const Key('emr_data_receive')), findsOneWidget);
    expect(find.byKey(const Key('emr_data_backup')), findsOneWidget);
    expect(find.text('Push to Cloud'), findsNothing);
    expect(find.textContaining('Frame 21 of 214'), findsNothing);

    await tester.tap(find.byKey(const Key('emr_data_send')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('emr_share_all')), findsOneWidget);
    expect(find.byKey(const Key('emr_create_encrypted_file')), findsOneWidget);
    expect(find.text('Save or share encrypted file'), findsOneWidget);
  });

  test('de-identified external CSV includes no direct identifiers', () {
    final patients = List.generate(5, (i) => Patient(
      patientCode: 'PATIENT-IDENTIFIER-$i',
      fullName: 'IDENTITY Name $i',
      sex: i.isEven ? 'Female' : 'Male',
      dob: DateTime(1980 + i, 6, 20),
      phone: '555-PRIVATE-$i',
      community: 'SECRET-COMMUNITY-$i',
      nextOfKinName: 'PRIVATE-NOK-$i',
      nhisNumber: 'PRIVATE-COVERAGE-$i',
    ));
    final csv = ExportService.exportDeidentifiedLineList(
      patients, asOf: DateTime(2026, 11, 3));
    expect(csv, contains('Age band'));
    expect(csv, contains('Sex'));
    for (final secret in ['IDENTITY', 'PATIENT-IDENTIFIER', '555-PRIVATE',
        'SECRET-COMMUNITY', 'PRIVATE-NOK', 'PRIVATE-COVERAGE']) {
      expect(csv, isNot(contains(secret)));
    }
    expect(
      () => ExportService.exportDeidentifiedLineList(patients.take(4).toList()),
      throwsStateError,
    );
  });
}
