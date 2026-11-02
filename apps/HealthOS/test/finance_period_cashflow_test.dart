import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_centre_app/src/core/data/health_centre_local_store.dart';
import 'package:health_centre_app/src/features/finance/domain/finance.dart';
import 'package:health_centre_app/src/features/finance/presentation/finance_workspace_screen.dart';
import 'package:health_centre_app/src/theme/gs_brand.dart';

void main() {
  setUp(() async {
    await HealthCentreLocalStore.instance.init();
    await HealthCentreLocalStore.instance.seedEvaluationData();
  });

  group('Finance Period & Date Filter Domain Tests', () {
    test('Weekly period computes correct Monday-to-Sunday date range and matches dates', () {
      // Thursday, 15 Oct 2026 -> Week runs from Monday 12 Oct to Sunday 18 Oct
      final filter = FinancePeriodFilter(
        period: FinancePeriod.weekly,
        referenceDate: DateTime(2026, 10, 15),
      );

      expect(filter.startDate.year, 2026);
      expect(filter.startDate.month, 10);
      expect(filter.startDate.day, 12);

      expect(filter.endDate.year, 2026);
      expect(filter.endDate.month, 10);
      expect(filter.endDate.day, 18);

      expect(filter.matches(DateTime(2026, 10, 12, 8, 0)), isTrue);
      expect(filter.matches(DateTime(2026, 10, 15, 12, 0)), isTrue);
      expect(filter.matches(DateTime(2026, 10, 18, 23, 0)), isTrue);
      expect(filter.matches(DateTime(2026, 10, 11, 23, 59)), isFalse);
      expect(filter.matches(DateTime(2026, 10, 19, 0, 1)), isFalse);
    });

    test('Monthly period computes start to end of month and matches dates', () {
      final filter = FinancePeriodFilter(
        period: FinancePeriod.monthly,
        referenceDate: DateTime(2026, 10, 15),
      );

      expect(filter.startDate, DateTime(2026, 10, 1, 0, 0, 0));
      expect(filter.endDate.day, 31);
      expect(filter.endDate.month, 10);
      expect(filter.label, contains('October 2026'));

      expect(filter.matches(DateTime(2026, 10, 1)), isTrue);
      expect(filter.matches(DateTime(2026, 10, 31, 23, 59)), isTrue);
      expect(filter.matches(DateTime(2026, 9, 30)), isFalse);
      expect(filter.matches(DateTime(2026, 11, 1)), isFalse);
    });

    test('Quarterly period computes Q4 (Oct-Dec) and matches dates', () {
      final filter = FinancePeriodFilter(
        period: FinancePeriod.quarterly,
        referenceDate: DateTime(2026, 10, 15),
      );

      expect(filter.startDate, DateTime(2026, 10, 1, 0, 0, 0));
      expect(filter.endDate.month, 12);
      expect(filter.endDate.day, 31);
      expect(filter.label, contains('Q4 2026'));

      expect(filter.matches(DateTime(2026, 10, 1)), isTrue);
      expect(filter.matches(DateTime(2026, 11, 15)), isTrue);
      expect(filter.matches(DateTime(2026, 12, 31)), isTrue);
      expect(filter.matches(DateTime(2026, 9, 30)), isFalse);
    });

    test('Half-Yearly period computes H2 (Jul-Dec) and matches dates', () {
      final filter = FinancePeriodFilter(
        period: FinancePeriod.halfYearly,
        referenceDate: DateTime(2026, 10, 15),
      );

      expect(filter.startDate, DateTime(2026, 7, 1, 0, 0, 0));
      expect(filter.endDate.month, 12);
      expect(filter.endDate.day, 31);
      expect(filter.label, contains('H2 2026'));

      expect(filter.matches(DateTime(2026, 7, 1)), isTrue);
      expect(filter.matches(DateTime(2026, 10, 15)), isTrue);
      expect(filter.matches(DateTime(2026, 6, 30)), isFalse);
    });

    test('Annual period computes whole calendar year', () {
      final filter = FinancePeriodFilter(
        period: FinancePeriod.annual,
        referenceDate: DateTime(2026, 10, 15),
      );

      expect(filter.startDate, DateTime(2026, 1, 1, 0, 0, 0));
      expect(filter.endDate.month, 12);
      expect(filter.endDate.day, 31);
      expect(filter.label, contains('FY 2026'));

      expect(filter.matches(DateTime(2026, 2, 1)), isTrue);
      expect(filter.matches(DateTime(2026, 10, 15)), isTrue);
      expect(filter.matches(DateTime(2025, 12, 31)), isFalse);
    });

    test('Custom date range period filters accurately', () {
      final filter = FinancePeriodFilter(
        period: FinancePeriod.custom,
        referenceDate: DateTime(2026, 10, 15),
        customStartDate: DateTime(2026, 10, 5),
        customEndDate: DateTime(2026, 10, 8),
      );

      expect(filter.matches(DateTime(2026, 10, 5, 8, 0)), isTrue);
      expect(filter.matches(DateTime(2026, 10, 8, 22, 0)), isTrue);
      expect(filter.matches(DateTime(2026, 10, 4)), isFalse);
      expect(filter.matches(DateTime(2026, 10, 9)), isFalse);
    });

    test('Previous and Next period navigation works across periods', () {
      final monthly = FinancePeriodFilter(
        period: FinancePeriod.monthly,
        referenceDate: DateTime(2026, 10, 15),
      );
      final prevMonth = monthly.previous();
      expect(prevMonth.referenceDate.month, 9);
      final nextMonth = monthly.next();
      expect(nextMonth.referenceDate.month, 11);

      final quarterly = FinancePeriodFilter(
        period: FinancePeriod.quarterly,
        referenceDate: DateTime(2026, 10, 15),
      );
      final prevQ = quarterly.previous();
      expect(prevQ.startDate.month, 7); // Q3 starts July
    });

    test('FinanceSummary.calculate populates income and expenditure category breakdowns', () {
      final txs = [
        FinanceTransaction(
          id: 't1',
          date: DateTime(2026, 10, 1),
          type: FinanceType.income,
          category: FinanceCategory.igfUserFees,
          amountGhs: 500,
          payerOrPayee: 'Clients',
          description: 'User fees',
          recordedBy: 'Admin',
          recordedAt: DateTime.now(),
        ),
        FinanceTransaction(
          id: 't2',
          date: DateTime(2026, 10, 2),
          type: FinanceType.expenditure,
          category: FinanceCategory.utilities,
          amountGhs: 150,
          payerOrPayee: 'ECG',
          description: 'Power',
          recordedBy: 'Admin',
          recordedAt: DateTime.now(),
        ),
      ];

      final summary = FinanceSummary.calculate(txs);
      expect(summary.totalIncomeGhs, 500);
      expect(summary.totalExpenditureGhs, 150);
      expect(summary.netBalanceGhs, 350);
      expect(summary.incomeByCategory[FinanceCategory.igfUserFees], 500);
      expect(summary.expenditureByCategory[FinanceCategory.utilities], 150);
    });

    test('FinanceLedger.toPeriodStatementCsv formats comprehensive financial report', () {
      final filter = FinancePeriodFilter(
        period: FinancePeriod.monthly,
        referenceDate: DateTime(2026, 10, 15),
      );
      final txs = [
        FinanceTransaction(
          id: 't1',
          date: DateTime(2026, 10, 1),
          type: FinanceType.income,
          category: FinanceCategory.nhisReimbursement,
          amountGhs: 2000,
          payerOrPayee: 'NHIA',
          description: 'Claims',
          recordedBy: 'Admin',
          recordedAt: DateTime.now(),
        ),
      ];
      final summary = FinanceSummary.calculate(txs);

      final csv = FinanceLedger.toPeriodStatementCsv(
        facilityName: 'Nkwanta Health Centre',
        periodFilter: filter,
        summary: summary,
        transactions: txs,
      );

      expect(csv, contains('FINANCIAL CASH FLOW STATEMENT REPORT'));
      expect(csv, contains('Nkwanta Health Centre'));
      expect(csv, contains('October 2026'));
      expect(csv, contains('REVENUE / INFLOW BREAKDOWN'));
      expect(csv, contains('EXPENDITURE / DISBURSEMENT BREAKDOWN'));
      expect(csv, contains('2000.00'));
    });
  });

  group('Finance Workspace Screen UI Period & Cash Flow Tests', () {
    Widget createScreen() {
      return MaterialApp(
        theme: ThemeData(
          extensions: const [GSBrandExtension.godsway],
        ),
        home: FinanceWorkspaceScreen(
          onNavigate: (_) {},
        ),
      );
    }

    testWidgets('Renders all period choices: All Time, Weekly, Monthly, Quarterly, Half-Yearly, Annual, Custom Range', (tester) async {
      tester.view.physicalSize = const Size(1280, 1024);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(createScreen());
      await tester.pumpAndSettle();

      expect(find.text('CASH FLOW REPORTING PERIOD'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, 'All Time'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, 'Weekly'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, 'Monthly'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, 'Quarterly'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, 'Half-Yearly'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, 'Annual'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, 'Custom Range'), findsOneWidget);

      expect(find.byKey(const Key('btn_view_financial_report')), findsOneWidget);
      expect(find.byKey(const Key('btn_download_finance_csv')), findsOneWidget);
    });

    testWidgets('Selecting Monthly displays period navigator and updates active cash flow period', (tester) async {
      tester.view.physicalSize = const Size(1280, 1024);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(createScreen());
      await tester.pumpAndSettle();

      // Tap Monthly
      await tester.tap(find.widgetWithText(ChoiceChip, 'Monthly'));
      await tester.pumpAndSettle();

      // Verify navigator appeared with chevron buttons
      expect(find.byTooltip('Previous Period'), findsOneWidget);
      expect(find.byTooltip('Next Period'), findsOneWidget);
      expect(find.text('Current'), findsOneWidget);

      // Verify active period indicator text
      expect(find.textContaining('Active Cash Flow Period: Monthly'), findsOneWidget);
    });

    testWidgets('Tapping View Financial Report opens Cash Flow Statement dialog with breakdowns', (tester) async {
      tester.view.physicalSize = const Size(1280, 1024);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(createScreen());
      await tester.pumpAndSettle();

      // Tap 'View Financial Report'
      final reportBtn = find.byKey(const Key('btn_view_financial_report'));
      await tester.tap(reportBtn);
      await tester.pumpAndSettle();

      // Verify dialog opened
      expect(find.text('Financial Cash Flow Report'), findsOneWidget);
      expect(find.text('REVENUE / INFLOW BREAKDOWN'), findsOneWidget);
      expect(find.text('EXPENDITURE / DISBURSEMENT BREAKDOWN'), findsOneWidget);
      expect(find.text('Download CSV Report'), findsOneWidget);

      // Close dialog
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();

      expect(find.text('Financial Cash Flow Report'), findsNothing);
    });

    testWidgets('Selecting Custom Range presents From, To date inputs and Pick Range button', (tester) async {
      tester.view.physicalSize = const Size(1280, 1024);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(createScreen());
      await tester.pumpAndSettle();

      // Tap Custom Range
      await tester.tap(find.widgetWithText(ChoiceChip, 'Custom Range'));
      await tester.pumpAndSettle();

      expect(find.textContaining('From:'), findsOneWidget);
      expect(find.textContaining('To:'), findsOneWidget);
      expect(find.text('Pick Range'), findsOneWidget);
    });

    for (final width in [360.0, 390.0]) {
      testWidgets('FinanceWorkspaceScreen renders cleanly without overflow at ${width.toInt()}px', (tester) async {
        tester.view.physicalSize = Size(width, 850);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(createScreen());
        await tester.pumpAndSettle();

        expect(find.text('Finance & Cash Flow'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  });
}
