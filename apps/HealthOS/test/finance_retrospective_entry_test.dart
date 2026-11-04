import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_centre_app/src/features/finance/domain/finance.dart';
import 'package:health_centre_app/src/features/finance/presentation/finance_transaction_entry_screen.dart';

void main() {
  test('DD-MM-YYYY rejects invalid and normalized dates', () {
    expect(FinanceTransactionEntryScreen.parseDate('29-02-2024'),
        DateTime(2024, 2, 29));
    expect(FinanceTransactionEntryScreen.parseDate('29-02-2025'), isNull);
    expect(FinanceTransactionEntryScreen.parseDate('31-04-2026'), isNull);
    expect(FinanceTransactionEntryScreen.parseDate('2026-04-30'), isNull);
    expect(FinanceTransactionEntryScreen.parseDate('01-13-2026'), isNull);
    expect(FinancePeriodFilter.formatDmy(DateTime(2026, 11, 4)),
        '04-11-2026');
  });

  Future<FinanceTransaction?> openAndSave(
    WidgetTester tester, {
    required FinanceType type,
    required DateTime transactionDate,
    double width = 390,
    bool largeText = false,
  }) async {
    FinanceTransaction? result;
    tester.view.physicalSize = Size(width, 850);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(largeText ? 2.0 : 1.0),
          ),
          child: child!,
        ),
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () async {
                  result = await Navigator.of(context).push<FinanceTransaction>(
                    MaterialPageRoute(
                      builder: (_) => FinanceTransactionEntryScreen(
                        type: type,
                        recordedBy: 'Synthetic Cashier',
                      ),
                    ),
                  );
                },
                child: const Text('Open form'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open form'));
    await tester.pumpAndSettle();

    final date = FinanceTransactionEntryScreen.formatDate(transactionDate);
    await tester.enterText(
        find.byKey(const Key('finance_transaction_date')), date);
    await tester.enterText(
        find.byKey(const Key('finance_transaction_amount')), '125.75');
    await tester.enterText(
        find.byKey(const Key('finance_transaction_party')), 'Training payer');
    await tester.enterText(
        find.byKey(const Key('finance_transaction_description')),
        'Synthetic past transaction');
    await tester.ensureVisible(find.byKey(const Key('finance_transaction_save')));
    await tester.tap(find.byKey(const Key('finance_transaction_save')));
    await tester.pumpAndSettle();
    return result;
  }

  testWidgets('backdated income saves event date and real recording time',
      (tester) async {
    final prior = DateTime.now().subtract(const Duration(days: 30));
    final date = DateTime(prior.year, prior.month, prior.day);
    final beforeSave = DateTime.now();
    final transaction = await openAndSave(
      tester,
      type: FinanceType.income,
      transactionDate: date,
    );
    expect(transaction, isNotNull);
    expect(transaction!.date, date);
    expect(transaction.type, FinanceType.income);
    expect(transaction.amountGhs, 125.75);
    expect(transaction.recordedBy, 'Synthetic Cashier');
    expect(transaction.recordedAt.isBefore(beforeSave), isFalse);
    expect(transaction.recordedAt.isAfter(date), isTrue);
  });

  testWidgets('backdated expenditure survives narrow 320px large text',
      (tester) async {
    final prior = DateTime.now().subtract(const Duration(days: 60));
    final date = DateTime(prior.year, prior.month, prior.day);
    final transaction = await openAndSave(
      tester,
      type: FinanceType.expenditure,
      transactionDate: date,
      width: 320,
      largeText: true,
    );
    expect(transaction, isNotNull);
    expect(transaction!.date, date);
    expect(transaction.type, FinanceType.expenditure);
    expect(transaction.category.type, FinanceType.expenditure);
    expect(tester.takeException(), isNull);
  });

  testWidgets('invalid transaction date cannot be saved', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: FinanceTransactionEntryScreen(
        type: FinanceType.income,
        recordedBy: 'Test Only',
      ),
    ));
    await tester.enterText(
        find.byKey(const Key('finance_transaction_date')), '31-02-2026');
    await tester.ensureVisible(find.byKey(const Key('finance_transaction_save')));
    await tester.tap(find.byKey(const Key('finance_transaction_save')));
    await tester.pumpAndSettle();
    expect(find.text('Enter a real date as DD-MM-YYYY'), findsOneWidget);
    expect(find.byType(FinanceTransactionEntryScreen), findsOneWidget);
  });

  testWidgets('cancel exits without creating a finance transaction',
      (tester) async {
    FinanceTransaction? transaction;
    await tester.pumpWidget(MaterialApp(
      home: Builder(builder: (context) {
        return Scaffold(
          body: TextButton(
            child: const Text('Open form'),
            onPressed: () async {
              transaction = await Navigator.of(context)
                  .push<FinanceTransaction>(MaterialPageRoute(
                builder: (_) => const FinanceTransactionEntryScreen(
                  type: FinanceType.expenditure,
                  recordedBy: 'Test Only',
                ),
              ));
            },
          ),
        );
      }),
    ));
    await tester.tap(find.text('Open form'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Cancel'));
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(transaction, isNull);
    expect(find.text('Open form'), findsOneWidget);
  });
}
