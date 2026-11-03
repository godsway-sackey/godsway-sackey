import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gs_ui/gs_ui.dart';
import 'package:soos_emr/data/emr_store.dart';
import 'package:soos_emr/data/models.dart';
import 'package:soos_emr/screens/register_entry_form_page.dart';
import 'package:soos_emr/services/register_date_codec.dart';

void main() {
  test('date-only codec preserves ISO and accepts DD-MM-YYYY as display', () {
    expect(RegisterDateCodec.display('2024-02-29'), '29-02-2024');
    expect(RegisterDateCodec.toStored('29-02-2024'), '2024-02-29');
    expect(RegisterDateCodec.normalizeDefault('29-02-2024'), '2024-02-29');
    expect(RegisterDateCodec.normalizeDefault('2024-02-29'), '2024-02-29');
    expect(RegisterDateCodec.display(null), '');
    expect(RegisterDateCodec.toStored(''), '');
    expect(RegisterDateCodec.iso(DateTime(2026, 11, 3)), '2026-11-03');
  });

  test('strictly rejects rollover, ambiguous or datetime defaults', () {
    expect(RegisterDateCodec.parseIso('2025-02-29'), isNull);
    expect(RegisterDateCodec.parseIso('2026-04-31'), isNull);
    expect(RegisterDateCodec.parseIso('2026-11-03T11:05:00Z'), isNull);
    expect(RegisterDateCodec.parseIso('03/11/2026'), isNull);
    expect(RegisterDateCodec.toStored('31-11-2026'), '31-11-2026');
    expect(RegisterDateCodec.display('2025-02-29'), '2025-02-29');
    expect(RegisterDateCodec.normalizeDefault('2025-02-29'), '2025-02-29');
    expect(GsDate.parse('31-11-2026'), isNull);
  });

  Future<EmrStore> openRegister(
    WidgetTester tester, {
    String? defaultDate,
    bool requiredDate = true,
    double width = 390,
    double textScale = 1,
  }) async {
    tester.view.physicalSize = Size(width, 950);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    final store = EmrStore(
      initiallyUnlocked: true,
      initialRole: UserRole.admin,
    );
    final register = RegisterDef(
      name: 'Synthetic date register',
      patientLinked: false,
      programTag: 'TEST',
      fields: [
        RegisterField(
          registerId: 'reg_dates_test',
          fieldKey: 'visit_date',
          label: 'Visit date',
          type: FieldType.date,
          required: requiredDate,
          defaultValue: defaultDate,
        ),
      ],
    );
    // Entries remain in a synthetic in-memory store; no clinical upload.
    store.addRegister(register);
    await tester.pumpWidget(MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: RegisterEntryFormPage(store: store, register: register),
    ));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('emr_register_date_visit_date')),
        findsOneWidget);
    return store;
  }

  Finder dateInput() => find.descendant(
        of: find.byKey(const Key('emr_register_date_visit_date')),
        matching: find.byType(TextFormField),
      );

  testWidgets('manual date saves ISO, not a UI-formatted value',
      (tester) async {
    final store = await openRegister(tester);
    final before = store.entries.length;
    await tester.enterText(dateInput(), '29-02-2024');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Add Entry (Preview)'));
    await tester.tap(find.text('Add Entry (Preview)'));
    await tester.pumpAndSettle();
    expect(store.entries.length, before + 1);
    expect(store.entries.last.values['visit_date'], '2024-02-29');
    expect(store.entries.last.timestamp.toIso8601String(),
        contains('T'));
  });

  testWidgets('required blank or invalid leap date cannot save',
      (tester) async {
    final store = await openRegister(tester);
    final before = store.entries.length;
    final save = find.text('Add Entry (Preview)');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(store.entries.length, before);
    expect(find.text('Enter Visit date (DD-MM-YYYY).'), findsOneWidget);

    await tester.ensureVisible(dateInput());
    await tester.enterText(dateInput(), '29-02-2025');
    await tester.pumpAndSettle();
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(store.entries.length, before);
    expect(find.text('Use a valid DD-MM-YYYY date.'), findsOneWidget);
  });

  testWidgets('existing ISO default displays DD-MM-YYYY and saves unchanged',
      (tester) async {
    final store = await openRegister(tester, defaultDate: '2024-02-29');
    expect(tester.widget<TextFormField>(dateInput()).controller!.text,
        '29-02-2024');
    final before = store.entries.length;
    await tester.ensureVisible(find.text('Add Entry (Preview)'));
    await tester.tap(find.text('Add Entry (Preview)'));
    await tester.pumpAndSettle();
    expect(store.entries.length, before + 1);
    expect(store.entries.last.values['visit_date'], '2024-02-29');
  });

  testWidgets('legacy UI-formatted default normalizes to ISO on save',
      (tester) async {
    final store = await openRegister(tester, defaultDate: '03-11-2026');
    expect(tester.widget<TextFormField>(dateInput()).controller!.text,
        '03-11-2026');
    await tester.ensureVisible(find.text('Add Entry (Preview)'));
    await tester.tap(find.text('Add Entry (Preview)'));
    await tester.pumpAndSettle();
    expect(store.entries.last.values['visit_date'], '2026-11-03');
  });

  testWidgets('invalid ISO default is visible, not silently corrected',
      (tester) async {
    final store = await openRegister(tester, defaultDate: '2025-02-29');
    expect(tester.widget<TextFormField>(dateInput()).controller!.text,
        '2025-02-29');
    final before = store.entries.length;
    await tester.ensureVisible(find.text('Add Entry (Preview)'));
    await tester.tap(find.text('Add Entry (Preview)'));
    await tester.pumpAndSettle();
    expect(store.entries.length, before);
    expect(find.text('Use a valid DD-MM-YYYY date.'), findsOneWidget);
  });

  testWidgets('optional blank date does not fabricate a value',
      (tester) async {
    final store = await openRegister(tester, requiredDate: false);
    await tester.ensureVisible(find.text('Add Entry (Preview)'));
    await tester.tap(find.text('Add Entry (Preview)'));
    await tester.pumpAndSettle();
    expect(store.entries.last.values.containsKey('visit_date'), isFalse);
  });

  testWidgets('date field opens accessible calendar', (tester) async {
    await openRegister(tester);
    expect(find.byTooltip('Choose Visit date from calendar'),
        findsOneWidget);
    await tester.tap(find.byTooltip('Choose Visit date from calendar'));
    await tester.pumpAndSettle();
    expect(find.byType(DatePickerDialog), findsOneWidget);
    Navigator.of(tester.element(find.byType(DatePickerDialog))).pop();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  for (final width in [320.0, 390.0, 768.0, 1280.0]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('date input at ${width.toInt()}px and ${scale}x text',
          (tester) async {
        await openRegister(tester, width: width, textScale: scale);
        expect(find.byKey(const Key('emr_register_date_visit_date')),
            findsOneWidget);
        expect(find.byTooltip('Choose Visit date from calendar'),
            findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
