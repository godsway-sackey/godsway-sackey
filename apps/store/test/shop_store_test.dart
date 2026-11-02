import 'package:flutter_test/flutter_test.dart';
import 'package:gs_admin/gs_admin.dart';
import 'package:gs_storage/gs_storage.dart';
import 'package:openshop/data/shop_demo_store.dart';
import 'package:openshop/data/shop_models.dart';

void main() {
  group('ShopDemoStore Unit Tests', () {
    late ShopDemoStore store;

    setUp(() {
      store = ShopDemoStore(initialAdminPin: '123456', initiallyUnlocked: true);
    });

    test('initializes with admin pin and default inventory items', () {
      expect(store.hasAdminPin, isTrue);
      expect(store.isUnlocked, isTrue);
      expect(store.items.isNotEmpty, isTrue);
      expect(store.shopName, 'My Shop');
      expect(store.currencyCode, 'GHS');
      expect(store.currencySymbol, 'GH₵');
    });

    test('PIN authentication setup, lock, and unlock cycle with custom admin username', () {
      final freshStore = ShopDemoStore();
      expect(freshStore.hasAdminPin, isFalse);
      expect(freshStore.isUnlocked, isFalse);

      freshStore.setupAdminPin('654321', name: 'Akosua Shop Owner');
      expect(freshStore.hasAdminPin, isTrue);
      expect(freshStore.isUnlocked, isTrue);
      final admin = freshStore.authService.users.firstWhere(
        (u) => u.verifyPin('654321'),
      );
      expect(admin.name, 'Akosua Shop Owner');
      expect(admin.pin, isEmpty);

      freshStore.lockApp();
      expect(freshStore.isUnlocked, isFalse);

      final wrongPin = freshStore.unlockWithPin('000000');
      expect(wrongPin, isFalse);
      expect(freshStore.isUnlocked, isFalse);

      final correctPin = freshStore.unlockWithPin('654321');
      expect(correctPin, isTrue);
      expect(freshStore.isUnlocked, isTrue);
    });

    test('currency settings and integer minor units formatting', () {
      expect(store.formatCurrency(1250), 'GH₵12.50');
      expect(store.formatCurrency(0), 'GH₵0.00');

      store.setCurrency(code: 'USD', symbol: r'$', name: 'US Dollars');
      expect(store.currencyCode, 'USD');
      expect(store.currencySymbol, r'$');
      expect(store.formatCurrency(9999), r'$99.99');
    });

    test('shop profile update and direct logo storage', () {
      store.updateShopProfile(
        name: 'Makola Grocery Hub',
        phone: '024 478 9900',
        location: 'Makola Market Stall #5',
      );
      expect(store.shopName, 'Makola Grocery Hub');
      expect(store.shopPhone, '024 478 9900');
      expect(store.shopLocation, 'Makola Market Stall #5');

      store.updateShopLogo(
        'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
      );
      expect(store.shopLogo, isNotNull);
      expect(store.shopLogo, contains('data:image'));
    });

    test('inventory management: add item, adjust stock, physical audit', () {
      final item = store.addItem(
        name: 'Nestle Milo 400g',
        sellingPriceMinor: 4500,
        costPriceMinor: 3500,
        onHand: 20,
        lowStockThreshold: 5,
        category: 'Provisions',
      );

      expect(item.name, 'Nestle Milo 400g');
      expect(item.onHand, 20);
      expect(item.ref, startsWith('OS-'));

      // Stock In
      store.adjustStock(
        itemId: item.id,
        changeQty: 10,
        reason: StockMovementReason.receiveStock,
        note: 'Supplier restock',
      );
      expect(item.onHand, 30);

      // Damage / Loss
      store.adjustStock(
        itemId: item.id,
        changeQty: 2,
        reason: StockMovementReason.damageLoss,
        note: 'Damaged can during storage',
      );
      expect(item.onHand, 28);

      // Physical Count Audit
      store.setStockCount(
        itemId: item.id,
        countedQty: 25,
        note: 'Month-end audit discrepancy',
      );
      expect(item.onHand, 25);

      // Audited stock movements logged
      final itemMovements = store.stockMovements
          .where((m) => m.itemId == item.id)
          .toList();
      expect(itemMovements.length, 4); // opening + receive + damage + audit
    });

    test('cart operations and calculation of subtotal', () {
      final item = store.items.first;
      store.clearCart();
      expect(store.cartCount, 0);

      store.addToCart(item, 2);
      expect(store.cartCount, 2);
      expect(store.cartSubtotalMinor, item.sellingPriceMinor * 2);

      store.addToCart(item, 1);
      expect(store.cartCount, 3);

      store.removeFromCart(item.id, 1);
      expect(store.cartCount, 2);

      store.clearCart();
      expect(store.cartCount, 0);
      expect(store.cartSubtotalMinor, 0);
    });

    test(
      'atomic sale checkout with Cash decrements stock and creates receipt',
      () {
        final item = store.items.first;
        final initialStock = item.onHand;
        store.clearCart();
        store.addToCart(item, 2);

        final sale = store.completeSale(method: PaymentMethod.cash);

        expect(sale.receiptNo, startsWith('RCP-'));
        expect(sale.totalMinor, item.sellingPriceMinor * 2);
        expect(sale.paymentMethod, PaymentMethod.cash);
        expect(item.onHand, initialStock - 2);
        expect(store.cartCount, 0);
      },
    );

    test('credit sale allocates customer debt and repayments do not double-count revenue', () {
      final customer = store.addCustomer(
        name: 'Auntie Mary',
        phone: '024 478 9900',
        address: 'Adabraka',
        initialBalanceMinor: 0,
      );

      final item = store.items.first;
      store.clearCart();
      store.addToCart(item, 1);
      final saleTotal = item.sellingPriceMinor;

      // Complete credit sale
      final sale = store.completeSale(
        method: PaymentMethod.credit,
        customerId: customer.id,
      );

      expect(sale.paymentMethod, PaymentMethod.credit);
      expect(sale.customerId, customer.id);
      expect(customer.balanceMinor, saleTotal);

      final todaySalesBeforeRepayment = store.todaySalesMinor;

      // Customer makes repayment of debt
      final repayment = store.recordCreditPayment(
        customerId: customer.id,
        amountMinor: saleTotal,
        method: PaymentMethod.momo,
        paymentRef: 'MOMO-PAY-789',
      );

      expect(repayment.amountMinor, saleTotal);
      expect(customer.balanceMinor, 0);

      // Repaying credit must not count as new sales revenue (per accounting contract)
      expect(store.todaySalesMinor, todaySalesBeforeRepayment);
    });

    test('DSS insights and summary metrics are computed', () {
      final metrics = store.todaySalesMinor;
      expect(metrics, isA<int>());
      expect(store.getSummaryCounts(), containsPair('products', isA<int>()));

      final insights = store.getInsights();
      expect(insights, isA<List>());
    });

    test('backup export and restore preserves data integrity', () {
      final payload = store.exportBackupPayload();
      expect(payload['shopName'], 'My Shop');
      expect(payload['currencyCode'], 'GHS');
      expect(payload['items'], isNotNull);

      final freshStore = ShopDemoStore(
        initialAdminPin: '111111',
        initiallyUnlocked: true,
      );
      freshStore.restoreBackupPayload(payload);

      expect(freshStore.items.length, store.items.length);
      expect(freshStore.shopName, store.shopName);
      expect(freshStore.currencyCode, store.currencyCode);
    });

    test('CSV export generates compliant spreadsheets', () {
      final productsCsv = store.exportProductsCsv();
      expect(productsCsv, contains('Item Ref,Name,Category,Unit,Price'));

      final salesCsv = store.exportSalesCsv();
      expect(salesCsv, contains('Receipt No,Date,Total'));

      final creditCsv = store.exportCreditCsv();
      expect(creditCsv, contains('Customer Name,Phone,Address,Balance'));

      final movementsCsv = store.exportMovementsCsv();
      expect(movementsCsv, contains('Movement ID,Item Ref,Change Qty,Reason'));
    });

    test('traditional cash tender computes change given correctly when amount tendered exceeds total', () {
      final item = store.items.first;
      store.clearCart();
      store.addToCart(item, 1);
      final total = item.sellingPriceMinor;

      final tendered = total + 500;
      final sale = store.completeSale(
        method: PaymentMethod.cash,
        amountTenderedMinor: tendered,
      );

      expect(sale.totalMinor, total);
      expect(sale.amountTenderedMinor, tendered);
      expect(sale.changeGivenMinor, 500);
    });

    test('credit sale with initial partial downpayment updates debt balance and logs repayment', () {
      final customer = store.addCustomer(
        name: 'Kwame Mensah',
        phone: '024 478 9900',
        address: 'Madina Market',
        initialBalanceMinor: 0,
      );

      final item = store.items.first;
      store.clearCart();
      store.addToCart(item, 2);
      final saleTotal = item.sellingPriceMinor * 2;
      final downpayment = (saleTotal / 2).round();
      final netDebt = saleTotal - downpayment;

      final sale = store.completeSale(
        method: PaymentMethod.credit,
        customerId: customer.id,
        initialPaidMinor: downpayment,
        initialPaidMethod: PaymentMethod.cash,
        initialPaidRef: 'Cash deposit at POS',
      );

      expect(sale.totalMinor, saleTotal);
      expect(sale.initialPaidMinor, downpayment);
      expect(customer.balanceMinor, netDebt);

      final depositRepayment = store.repayments.firstWhere(
        (r) => r.customerId == customer.id,
      );
      expect(depositRepayment.amountMinor, downpayment);
      expect(depositRepayment.method, PaymentMethod.cash);
      expect(depositRepayment.paymentRef, 'Cash deposit at POS');
    });

    test('add customer with opening debt and initial downpayment records net debt and logs repayment', () {
      final initialRepaymentsCount = store.repayments.length;
      final customer = store.addCustomer(
        name: 'Sister Akosua',
        phone: '020 123 4567',
        address: 'Osu Oxford Street',
        initialBalanceMinor: 10000,
        initialPaidMinor: 3000,
        initialPaidMethod: PaymentMethod.momo,
        initialPaidRef: 'MM-OPEN-001',
      );

      expect(customer.balanceMinor, 7000);
      expect(store.repayments.length, initialRepaymentsCount + 1);

      final rep = store.repayments.last;
      expect(rep.customerId, customer.id);
      expect(rep.amountMinor, 3000);
      expect(rep.method, PaymentMethod.momo);
      expect(rep.paymentRef, 'MM-OPEN-001');
    });

    test('shift lifecycle: opening float, cash transactions, cash drop, and closing reconciliation', () {
      // 1. Start shift with 200.00 float (20000 minor)
      store.startShift(openingFloatMinor: 20000, notes: 'Morning shift');
      expect(store.activeShift, isNotNull);
      expect(store.activeShift!.isOpen, isTrue);
      expect(store.activeShift!.openingFloatMinor, 20000);
      expect(store.activeShift!.expectedCashMinor, 20000);

      // 2. Perform a cash sale
      final item = store.items.first;
      store.clearCart();
      store.addToCart(item, 2);
      final saleTotal = item.sellingPriceMinor * 2;
      store.completeSale(
        method: PaymentMethod.cash,
        amountTenderedMinor: saleTotal,
      );

      expect(store.activeShift!.cashSalesMinor, saleTotal);
      expect(store.activeShift!.salesCount, 1);
      expect(store.activeShift!.expectedCashMinor, 20000 + saleTotal);

      // 3. Cash payout / drawer drop (e.g., 50.00 minor = 5000)
      store.recordShiftCashOut(amountMinor: 5000, reason: 'Generator fuel');
      expect(store.activeShift!.cashExpensesMinor, 5000);
      expect(store.activeShift!.expectedCashMinor, 20000 + saleTotal - 5000);

      // 4. Auxiliary cash income into drawer (e.g., 15.00 minor = 1500)
      store.addOtherIncome(
        category: OtherIncomeCategory.deliveryFee,
        amountMinor: 1500,
        description: 'Customer delivery fee',
        paymentMethod: PaymentMethod.cash,
        isDrawerCash: true,
      );
      expect(store.activeShift!.otherCashIncomeMinor, 1500);
      expect(
        store.activeShift!.expectedCashMinor,
        20000 + saleTotal - 5000 + 1500,
      );

      // 5. Close shift with actual cash count and verify over/short variance
      final expected = store.activeShift!.expectedCashMinor;
      final closed = store.closeShift(
        actualCashCountedMinor: expected - 500,
        notes: 'Short 5 GHS',
      );
      expect(store.activeShift, isNull);
      expect(closed.isOpen, isFalse);
      expect(closed.actualCashCountedMinor, expected - 500);
      expect(closed.varianceMinor, -500);
      expect(closed.isShort, isTrue);
      expect(closed.isOver, isFalse);
      expect(store.shiftHistory.contains(closed), isTrue);
    });

    test('finance module: expense ledger, auxiliary income, and net operating profit', () {
      final initialExpenses = store.totalExpensesMinor;
      final initialGrossIncome = store.totalGrossIncomeMinor;

      // Add operating expense
      final expense = store.addExpense(
        category: ExpenseCategory.utilities,
        amountMinor: 4500,
        description: 'Monthly electricity prepaid',
        paymentMethod: PaymentMethod.momo,
        isDrawerCash: false,
        payee: 'ECG Office',
      );
      expect(store.expenses.contains(expense), isTrue);
      expect(store.totalExpensesMinor, initialExpenses + 4500);

      // Add auxiliary other income
      final income = store.addOtherIncome(
        category: OtherIncomeCategory.posCommission,
        amountMinor: 3000,
        description: 'Mobile money agency commission',
        paymentMethod: PaymentMethod.momo,
        isDrawerCash: false,
      );
      expect(store.otherIncomes.contains(income), isTrue);
      expect(store.totalGrossIncomeMinor, initialGrossIncome + 3000);

      // Check category summaries
      final utilExpenses = store.expenses
          .where((e) => e.category == ExpenseCategory.utilities)
          .fold(0, (sum, e) => sum + e.amountMinor);
      expect(utilExpenses, greaterThanOrEqualTo(4500));

      final posIncomes = store.otherIncomes
          .where((i) => i.category == OtherIncomeCategory.posCommission)
          .fold(0, (sum, i) => sum + i.amountMinor);
      expect(posIncomes, greaterThanOrEqualTo(3000));

      // Delete expense
      store.deleteExpense(expense.id);
      expect(store.totalExpensesMinor, initialExpenses);

      // Delete income
      store.deleteOtherIncome(income.id);
      expect(store.totalGrossIncomeMinor, initialGrossIncome);
    });

    test('DSS decision support intelligence: inventory, dead stock, and credit risk scoring', () {
      // Add an item with low stock to trigger critical reorder
      store.addItem(
        name: 'Urgent Reorder Milk',
        category: 'Dairy',
        unit: ItemUnit.piece,
        costPriceMinor: 800,
        sellingPriceMinor: 1200,
        onHand: 2,
        lowStockThreshold: 10,
      );

      final dssItems = store.getDssActionItems();
      expect(dssItems.isNotEmpty, isTrue);

      // Must have reorder recommendation
      final reorderRecs = dssItems.where(
        (d) => d.category == DssCategory.reorder,
      );
      expect(reorderRecs.isNotEmpty, isTrue);

      // Credit risk recommendation if debtor exceeds threshold
      final debtorRecs = dssItems.where(
        (d) => d.category == DssCategory.creditRisk,
      );
      if (store.totalCreditDueMinor > 0) {
        expect(debtorRecs.isNotEmpty, isTrue);
      }
    });

    test('openPersistent starts clean without sample debt and persists encrypted IndexedDB snapshot', () async {
      final backend = createDefaultStorageBackend('gs_db_gs-store_test');
      final store1 = await ShopDemoStore.openPersistent(customBackend: backend);
      expect(store1.items, isEmpty);
      expect(store1.customers, isEmpty);

      store1.setupAdminPin('123456', name: 'Osu Market Admin');
      store1.updateShopProfile(name: 'Osu Provisions', phone: '024 412 3456');
      store1.addItem(name: 'Peak Milk 170g', sellingPriceMinor: 950, onHand: 30);
      await store1.flushPersistence();

      final store2 = await ShopDemoStore.openPersistent(customBackend: backend);
      expect(store2.shopName, 'Osu Provisions');
      expect(store2.hasAdminPin, isTrue);
      expect(store2.unlockWithPin('123456'), isTrue);
      expect(store2.items.length, 1);
      expect(store2.items.first.sellingPriceMinor, 950);
    });

    test('expense reversal preserves original record in audit trail and cashier RBAC restricts finance', () {
      store.authService.createUser(
        name: 'Cashier Ama',
        phone: '024 555 7777',
        roleId: GsRole.storeCashier.id,
        pin: '222222',
      );
      final exp = store.addExpense(
        category: ExpenseCategory.transport,
        amountMinor: 2500,
        description: 'Market cartage',
        paymentMethod: PaymentMethod.cash,
      );
      final countBefore = store.expenses.length;
      final rev = store.reverseExpense(id: exp.id, reason: 'Wrong receipt entered');
      expect(rev.amountMinor, -2500);
      expect(rev.reversalOfId, exp.id);
      expect(store.expenses.length, countBefore + 1);

      store.lockApp();
      expect(store.unlockWithPin('222222'), isTrue);
      expect(store.canAccessModule('sell'), isTrue);
      expect(store.canAccessModule('finance'), isFalse);
      expect(store.canAccessModule('settings'), isFalse);
      expect(() => store.updateShopProfile(name: 'Tamper'), throwsStateError);
    });
  });
}
