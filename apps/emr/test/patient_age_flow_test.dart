import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gs_brand/gs_brand.dart';
import 'package:gs_ui/gs_ui.dart';
import 'package:soos_emr/data/emr_store.dart';
import 'package:soos_emr/data/models.dart';
import 'package:soos_emr/screens/patients_page.dart';
import 'package:soos_emr/services/export_service.dart';
import 'package:soos_emr/services/patient_age.dart';

void main() {
  test('exact DOB overrides conflicting legacy estimated age on reads', () {
    final old = Patient(
      patientCode: 'TEST-LEGACY',
      fullName: 'Synthetic Legacy',
      sex: 'Female',
      dob: DateTime(2000, 11, 4),
      estimatedAge: 99,
    );
    final restored = Patient.fromMap(old.toMap());
    expect(restored.dob, old.dob);
    expect(restored.estimatedAge, 99); // Preserve legacy on disk.
    expect(PatientAge.years(restored, asOf: DateTime(2026, 11, 3)), 25);
    expect(PatientAge.display(restored, asOf: DateTime(2026, 11, 4)),
        '26 yrs');
    final estimated = Patient(
      patientCode: 'TEST-EST',
      fullName: 'Synthetic Estimate',
      sex: 'Male',
      estimatedAge: 0,
    );
    expect(PatientAge.display(estimated), 'Est. 0 yrs');
    expect(PatientAge.years(Patient(
        patientCode: 'TEST-FUTURE',
        fullName: 'Synthetic Future',
        sex: 'Male',
        dob: DateTime(2099, 1, 1))), isNull);
  });

  test('registration never persists a competing estimate with exact DOB', () {
    final store = EmrStore();
    final withDob = store.registerPatient(
      fullName: 'Synthetic DOB',
      sex: 'Male',
      dob: DateTime(2001, 12, 31),
      estimatedAge: 99,
    );
    expect(withDob.estimatedAge, isNull);
    expect(withDob.toMap()['dob'], startsWith('2001-12-31'));
    expect(withDob.toMap()['estimated_age'], isNull);
    final withoutDob = store.registerPatient(
      fullName: 'Synthetic Age',
      sex: 'Male',
      estimatedAge: 43,
    );
    expect(withoutDob.dob, isNull);
    expect(withoutDob.toMap()['estimated_age'], 43);
  });

  test('internal CSV retains ISO fields and appends DOB-derived age', () {
    final patient = Patient(
      patientCode: 'GS-TEST-001',
      fullName: 'Synthetic Export',
      sex: 'Female',
      dob: DateTime(2000, 11, 4),
      estimatedAge: 99,
    );
    final csv = ExportService.exportMpiCsv([patient]);
    expect(csv, contains('Age (years)'));
    expect(csv, contains('2000-11-04')); // Wire/export ISO unchanged.
    expect(csv, isNot(contains(',99,'))); // Legacy estimate ignored.
    expect(csv, contains(PatientAge.years(patient).toString()));
  });

  Future<EmrStore> openForm(WidgetTester tester,
      {double width = 390, double scale = 1}) async {
    tester.view.physicalSize = Size(width, 950);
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
          textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: PatientsPage(store: store),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('emr_new_patient_action')));
    await tester.pumpAndSettle();
    expect(find.text('New Patient'), findsOneWidget);
    expect(find.byKey(const Key('emr_patient_dob')), findsOneWidget);
    expect(find.byKey(const Key('emr_patient_age')), findsOneWidget);
    return store;
  }

  Future<void> fill(WidgetTester tester, Key key, String text) async {
    final finder = find.byKey(key);
    await tester.ensureVisible(finder);
    await tester.enterText(finder, text);
    await tester.pumpAndSettle();
  }

  Future<void> completeIdentity(WidgetTester tester) async {
    await fill(tester, const Key('emr_patient_name'), 'Synthetic User');
    await fill(tester, const Key('emr_patient_community'), 'Test Zone');
    await fill(tester, const Key('emr_patient_next_of_kin'), 'Test Contact');
  }

  testWidgets('DOB-first field calculates birthday-aware read-only age',
      (tester) async {
    await openForm(tester);
    final dob = find.descendant(
      of: find.byKey(const Key('emr_patient_dob')),
      matching: find.byType(TextFormField),
    );
    await tester.ensureVisible(dob);
    await tester.enterText(dob, '04-11-2000');
    await tester.pumpAndSettle();

    final age = find.byKey(const Key('emr_patient_age'));
    final editable = tester.widget<EditableText>(
      find.descendant(of: age, matching: find.byType(EditableText)));
    expect(editable.readOnly, isTrue);
    expect(editable.controller.text,
        GsDate.ageInYears(DateTime(2000, 11, 4)).toString());
    expect(find.byTooltip('Choose Date of birth from calendar'), findsOneWidget);

    // A second valid DOB must replace the computed value.
    await tester.enterText(dob, '01-01-2001');
    await tester.pumpAndSettle();
    final updated = tester.widget<EditableText>(
      find.descendant(of: age, matching: find.byType(EditableText)));
    expect(updated.controller.text,
        GsDate.ageInYears(DateTime(2001, 1, 1)).toString());
    expect(tester.takeException(), isNull);
  });

  testWidgets('changing and clearing DOB preserves the typed estimate',
      (tester) async {
    await openForm(tester);
    await fill(tester, const Key('emr_patient_age'), '41');
    final dob = find.descendant(
      of: find.byKey(const Key('emr_patient_dob')),
      matching: find.byType(TextFormField));
    await tester.ensureVisible(dob);
    await tester.enterText(dob, '02-05-1980');
    await tester.pumpAndSettle();
    final calculated = tester.widget<EditableText>(
      find.descendant(
        of: find.byKey(const Key('emr_patient_age')),
        matching: find.byType(EditableText)));
    expect(calculated.readOnly, isTrue);

    await tester.enterText(dob, '');
    await tester.pumpAndSettle();
    final restored = tester.widget<EditableText>(
      find.descendant(
        of: find.byKey(const Key('emr_patient_age')),
        matching: find.byType(EditableText)));
    expect(restored.readOnly, isFalse);
    expect(restored.controller.text, '41');
    expect(tester.takeException(), isNull);
  });

  testWidgets('rejects invalid, future and out-of-range DOB', (tester) async {
    await openForm(tester);
    final dob = find.descendant(
      of: find.byKey(const Key('emr_patient_dob')),
      matching: find.byType(TextFormField));
    for (final invalid in ['29-02-2025', '31-04-2000', '01-01-2099']) {
      await tester.ensureVisible(dob);
      await tester.enterText(dob, invalid);
      await tester.pumpAndSettle();
      expect(tester.state<FormState>(find.byType(Form)).validate(), isFalse);
    }
    await tester.enterText(dob, '');
    await tester.pumpAndSettle();
    expect(tester.state<FormState>(find.byType(Form)).validate(), isFalse);
    await tester.pumpAndSettle(); // Form validation renders on the next frame.
    expect(find.text('Enter a whole number between 0 and 120.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('stores exact DOB in ISO but never guessed DOB from age',
      (tester) async {
    final store = await openForm(tester);
    final before = store.patients.length;
    await completeIdentity(tester);
    final dob = find.descendant(
      of: find.byKey(const Key('emr_patient_dob')),
      matching: find.byType(TextFormField));
    await tester.ensureVisible(dob);
    await tester.enterText(dob, '04-11-2000');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('emr_save_patient')));
    await tester.tap(find.byKey(const Key('emr_save_patient')));
    await tester.pumpAndSettle();
    expect(store.patients.length, before + 1);
    final saved = store.patients.last;
    expect(saved.dob, DateTime(2000, 11, 4));
    expect(saved.estimatedAge, isNull);
    expect(saved.toMap()['dob'], startsWith('2000-11-04'));
  });

  testWidgets('estimated age saves without creating a false DOB',
      (tester) async {
    final store = await openForm(tester);
    final before = store.patients.length;
    await completeIdentity(tester);
    await fill(tester, const Key('emr_patient_age'), '0');
    await tester.ensureVisible(find.byKey(const Key('emr_save_patient')));
    await tester.tap(find.byKey(const Key('emr_save_patient')));
    await tester.pumpAndSettle();
    expect(store.patients.length, before + 1);
    final saved = store.patients.last;
    expect(saved.dob, isNull);
    expect(saved.estimatedAge, 0);
    expect(saved.toMap()['dob'], isNull);
  });

  for (final width in [320.0, 390.0]) {
    testWidgets('full-page registration layout at ${width.toInt()}px and 200% text',
        (tester) async {
      await openForm(tester, width: width, scale: 2);
      expect(find.byType(Form), findsOneWidget);
      expect(find.byKey(const Key('emr_patient_dob')), findsOneWidget);
      expect(find.byKey(const Key('emr_patient_age')), findsOneWidget);
      // Leave the layout exception unconsumed for full Flutter diagnostics.
    });
  }
}
