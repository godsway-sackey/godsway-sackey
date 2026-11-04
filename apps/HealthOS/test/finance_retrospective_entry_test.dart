import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_centre_app/src/features/finance/domain/finance.dart';
import 'package:health_centre_app/src/features/finance/presentation/finance_entry_form_page.dart';

void main() {
  test('DD-MM-YYYY parser rejects invalid dates and preserves leap years', () {
    expect(FinanceEntryDate.parse('29-02-2024'), DateTime(2024, 2, 29));
    expect(FinanceEntryDate.format(DateTime(2024, 2, 29)), '29-02-2024');
    expect(FinanceEntryDate.parse('29-02-2025'), isNull);
    expect(FinanceEntryDate.parse('31-04-2024'), isNull);
    expect(FinanceEntryDate.parse('2024-02-29'), isNull);
    expect(FinanceEntryDate.parse('01-13-2024'), isNull);
    expect(FinanceEntryDate.parse('12-12-1899'), isNull);
  });

  Future<void> openForm(
    WidgetTester tester,
    FinanceType type, {
    required void Function(FinanceTransaction) onValidEntry,
    double width = 390,
    double textScale = 1,
  }) async {
    tester.view.physicalSize = Size(width, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    await tester.pumpWidget(MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: Builder(builder: (context) => Scaffold(
        body: Center(child: FilledButton(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<FinanceTransaction>(builder: (_) => FinanceEntryFormPage(
              type: type,
              recordedBy: 'Synthetic Administrator',
              onValidEntry: onValidEntry,
            )),
          ),
          child: const Text('Open form'),
        )),
      )),
    ));
    await tester.tap(find.text('Open form'));
    await tester.pumpAndSettle();
  }

  Future<void> fillEntry(WidgetTester tester, String date) async {
    await tester.enterText(
      find.byKey(const Key('finance_transaction_date')), date);
    await tester.enterText(
      find.byKey(const Key('finance_entry_amount')), '125.50');
    await tester.enterText(
      find.byKey(const Key('finance_entry_payer_payee')), 'Synthetic Agency');
    await tester.enterText(
      find.byKey(const Key('finance_entry_description')), 'Training ledger entry');
    await tester.ensureVisible(find.byKey(const Key('finance_entry_save')));
    await tester.pumpAndSettle();
  }

  for (final type in [FinanceType.income, FinanceType.expenditure]) {
    testWidgets('retrospective ${type.name} saves distinct date and audit time',
        (tester) async {
      FinanceTransaction? saved;
      await openForm(tester, type, onValidEntry: (value) => saved = value);
      await fillEntry(tester, '29-02-2024');
      final before = DateTime.now();
      await tester.tap(find.byKey(const Key('finance_entry_save')));
      await tester.pumpAndSettle();
      final after = DateTime.now();
      expect(saved, isNotNull);
      expect(saved!.type, type);
      expect(saved!.date, DateTime(2024, 2, 29));
      expect(saved!.recordedAt.isBefore(before), isFalse);
      expect(saved!.recordedAt.isAfter(after), isFalse);
      expect(saved!.recordedAt, isNot(saved!.date));
      expect(saved!.amountGhs, 125.50);
      expect(saved!.recordedBy, 'Synthetic Administrator');
      expect(find.text('Open form'), findsOneWidget);

      final month = FinancePeriodFilter(
        period: FinancePeriod.monthly,
        referenceDate: DateTime(2024, 2, 15),
      );
      expect(month.matches(saved!.date), isTrue);
      expect(month.matches(saved!.recordedAt), isFalse);
    });
  }

  testWidgets('invalid and future dates fail closed; cancellation saves nothing',
      (tester) async {
    FinanceTransaction? saved;
    await openForm(tester, FinanceType.income,
      onValidEntry: (value) => saved = value);
    await fillEntry(tester, '31-02-2024');
    await tester.tap(find.byKey(const Key('finance_entry_save')));
    await tester.pumpAndSettle();
    expect(saved, isNull);
    expect(find.text('Enter a valid DD-MM-YYYY date.'), findsOneWidget);

    final future = DateTime.now().add(const Duration(days: 30));
    await tester.enterText(
      find.byKey(const Key('finance_transaction_date')),
      FinanceEntryDate.format(future),
    );
    await tester.ensureVisible(find.byKey(const Key('finance_entry_save')));
    await tester.tap(find.byKey(const Key('finance_entry_save')));
    await tester.pumpAndSettle();
    expect(saved, isNull);
    expect(find.text('Future dates are not permitted.'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('finance_entry_cancel')));
    await tester.tap(find.byKey(const Key('finance_entry_cancel')));
    await tester.pumpAndSettle();
    expect(saved, isNull);
    expect(find.text('Open form'), findsOneWidget);
  });

  testWidgets('date picker is accessible and selects a calendar date',
      (tester) async {
    await openForm(tester, FinanceType.income,
      onValidEntry: (_) {});
    expect(find.byTooltip('Choose transaction date'), findsOneWidget);
    await tester.tap(find.byKey(const Key('finance_pick_transaction_date')));
    await tester.pumpAndSettle();
    expect(find.byType(DatePickerDialog), findsOneWidget);
    Navigator.of(tester.element(find.byType(DatePickerDialog))).pop();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  for (final width in [320.0, 390.0]) {
    testWidgets('full-page finance form fits ${width.toInt()}px at 2x text',
        (tester) async {
      await openForm(tester, FinanceType.expenditure,
        width: width, textScale: 2, onValidEntry: (_) {});
      expect(find.byKey(const Key('finance_transaction_date')), findsOneWidget);
      expect(find.byKey(const Key('finance_entry_amount')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
