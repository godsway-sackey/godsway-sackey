import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_centre_app/src/features/maternal/domain/maternal.dart';
import 'package:health_centre_app/src/features/maternal/presentation/maternal_record_book_screen.dart';
import 'package:health_centre_app/src/features/patients/domain/patient.dart';

void main() {
  const assets = <String, String>{
    'assets/maternal_record_book/gh.mch.anc.v1.form.json': 'gh.mch.anc',
    'assets/maternal_record_book/gh.mch.delivery.v1.form.json':
        'gh.mch.delivery',
    'assets/maternal_record_book/gh.mch.pnc_mother.v1.form.json':
        'gh.mch.pnc_mother',
    'assets/maternal_record_book/gh.mch.child_health.v1.form.json':
        'gh.mch.child_health',
  };

  test('bundles the complete supplied A–H record-book packs', () async {
    for (final asset in assets.entries) {
      final pack = Map<String, dynamic>.from(
        jsonDecode(await rootBundle.loadString(asset.key)) as Map,
      );
      final manifest = Map<String, dynamic>.from(pack['manifest'] as Map);
      final form = Map<String, dynamic>.from(pack['form'] as Map);
      expect(manifest['id'], asset.value);
      expect(form['pages'],
          isA<List>().having((pages) => pages, 'pages', isNotEmpty));
      expect(pack['data_schema'], isA<Map>());
    }
  });

  test('persists record-book answers without copying MPI identity', () {
    final pregnancy = _pregnancy(
      recordBookForms: {
        'gh.mch.anc.v1': {
          'version': '1.0.0',
          'data': {
            'page_04': {
              'obstetric_history': {'number_pregnancies': 2},
            },
          },
        },
      },
    );

    final restored = PregnancyRecord.fromJson(pregnancy.toJson());
    final stored = restored.recordBookForms['gh.mch.anc.v1'] as Map;
    final data = stored['data'] as Map;
    expect(
      ((data['page_04'] as Map)['obstetric_history']
          as Map)['number_pregnancies'],
      2,
    );
    expect(stored.toString(), isNot(contains('mother_name')));
    expect(stored.toString(), isNot(contains('nhis_no')));
  });

  testWidgets(
      'keeps MPI identity read-only and presents complete Block A entry',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MaternalRecordBookScreen(
          patient: _patient(),
          pregnancy: _pregnancy(),
          onSaved: (_) {},
        ),
      ),
    );
    await tester.pump();
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump();

    expect(find.text('MPI client identity — read only'), findsOneWidget);
    expect(find.text('Ama Mensah'), findsOneWidget);
    expect(find.text('NHIS-1234567890'), findsOneWidget);
    expect(find.text('Mother’s Name'), findsNothing);
    expect(find.text('NHIS No.'), findsNothing);
    expect(find.text('A. Mother and book registration'), findsOneWidget);
    expect(find.text('MCH record book issue'), findsOneWidget);
    expect(find.text('Spouse details'), findsOneWidget);
    expect(find.text('Emergency contact'), findsOneWidget);
    expect(
        find.text('Responsible midwife / doctor (optional)'), findsOneWidget);
    expect(find.textContaining('Date of Issue of this MCH Record Book'),
        findsOneWidget);
    expect(
        find.text('Continue to Stage 2 — Pregnancy History →'), findsOneWidget);
    expect(find.text('Forms A–D: Antenatal care record'), findsOneWidget);
  });

  testWidgets('renders the ANC Block A clinician entry screen', (tester) async {
    tester.view.physicalSize = const Size(430, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      MaterialApp(
        home: MaternalRecordBookScreen(
          patient: _patient(),
          pregnancy: _pregnancy(),
          onSaved: (_) {},
        ),
      ),
    );
    await tester.pump();
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/anc_block_a_mobile.png'),
    );
  }, tags: ['golden']);

  testWidgets(
      'renders Section B Pregnancy Records with tap options, full sex values, and vertical risk factors',
      (tester) async {
    tester.view.physicalSize = const Size(1000, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      MaterialApp(
        home: MaternalRecordBookScreen(
          patient: _patient(),
          pregnancy: _pregnancy(),
          onSaved: (_) {},
        ),
      ),
    );
    await tester.pump();
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();

    // Select Page 4 (Printed page 4: B. Pregnancy Records).
    final page4Chip = find.widgetWithText(FilterChip, 'Page 4');
    expect(page4Chip, findsOneWidget);
    await tester.tap(page4Chip);
    await tester.pumpAndSettle();

    // Verify Section B title and groups
    expect(find.text('B. Pregnancy Records'), findsOneWidget);
    expect(find.text('Pregnancy counts'), findsOneWidget);
    expect(find.text('Previous pregnancies (including miscarriages)'),
        findsOneWidget);
    expect(find.text('Major risk factors'), findsOneWidget);

    // Expand Card 1: Pregnancy counts fields
    await tester.tap(find.text('Pregnancy counts'));
    await tester.pumpAndSettle();
    expect(find.text('No. of Pregnancies'), findsOneWidget);
    expect(find.text('No. of Births'), findsOneWidget);
    expect(find.text('No. of Abortions (Spontaneous)'), findsOneWidget);
    expect(find.text('No. of Abortions (Induced)'), findsOneWidget);

    // Expand Card 2: Previous pregnancies table & tap options
    await tester
        .tap(find.text('Previous pregnancies (including miscarriages)'));
    await tester.pumpAndSettle();
    expect(find.text('Previous pregnancy 1'), findsOneWidget);
    expect(find.text('Date of Delivery / Pregnancy Loss'), findsOneWidget);
    expect(find.text('Place of Birth'), findsOneWidget);
    expect(find.text('Mode of Delivery'), findsOneWidget);
    expect(find.text('Outcome of Delivery'), findsOneWidget);
    expect(find.text('Child: Sex'), findsOneWidget);

    // Check full sex values "Male" and "Female" (NOT M and F)
    expect(find.text('Male'), findsOneWidget);
    expect(find.text('Female'), findsOneWidget);
    expect(find.widgetWithText(InkWell, 'M'), findsNothing);
    expect(find.widgetWithText(InkWell, 'F'), findsNothing);

    // Tap 'Female'
    await tester.tap(find.text('Female'));
    await tester.pumpAndSettle();

    // Tap Mode of Delivery 'SVD'
    expect(find.text('SVD'), findsOneWidget);
    await tester.tap(find.text('SVD'));
    await tester.pumpAndSettle();

    // Expand Card 3: Major risk factors
    final riskGroup = find.text('Major risk factors');
    await tester.tap(riskGroup);
    await tester.pumpAndSettle();

    // Verify vertical list of major risk factors
    expect(find.text('Previous CS'), findsOneWidget);
    expect(find.text('Grand multiparity'), findsOneWidget);
    expect(find.text('Previous Post-Partum Haemorrhage'), findsOneWidget);
    expect(
        find.text('Previous Pregnancy Induced Hypertension'), findsOneWidget);
    expect(find.text('Myomectomy'), findsOneWidget);
    expect(find.text('Sickle cell disease (SS, SC, CC)'), findsOneWidget);
    expect(find.text('Other (specify)'), findsWidgets);
    expect(
        find.text('Tick applicable major risk factors below:'), findsOneWidget);

    // Tap 'Previous CS'
    await tester.tap(find.text('Previous CS'));
    await tester.pumpAndSettle();

    // Test adding another pregnancy entry
    await tester.tap(find.text('Add another entry'));
    await tester.pumpAndSettle();
    expect(find.text('Previous pregnancy 2'), findsOneWidget);

    // Remove entry
    await tester.tap(find.text('Remove this entry').first);
    await tester.pumpAndSettle();
    expect(find.text('Previous pregnancy 2'), findsNothing);
  });
}

Patient _patient() => Patient(
      id: 'patient-record-book',
      folderNumber: 'HC-2026-0001',
      fullName: 'Ama Mensah',
      dateOfBirth: '1998-02-03',
      sex: 'Female',
      education: 'Secondary',
      occupation: 'Student',
      phone: '0240000000',
      community: 'Asokwa',
      nhisNumber: 'NHIS-1234567890',
      createdAt: DateTime(2026, 1, 1),
      createdBy: 'test',
    );

PregnancyRecord _pregnancy({Map<String, dynamic> recordBookForms = const {}}) =>
    PregnancyRecord(
      id: 'pregnancy-record-book',
      patientId: 'patient-record-book',
      registeredDate: DateTime(2026, 1, 1),
      lmpDate: '2025-10-01',
      eddDate: '2026-07-08',
      recordBookForms: recordBookForms,
    );
