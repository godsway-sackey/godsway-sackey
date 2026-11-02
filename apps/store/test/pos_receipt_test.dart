import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openshop/data/shop_demo_store.dart';
import 'package:openshop/data/shop_models.dart';
import 'package:openshop/widgets/pos_receipt.dart';

void main() {
  testWidgets('PosReceiptCard displays complete receipt information and security hash', (tester) async {
    final store = ShopDemoStore(initialAdminPin: '123456', initiallyUnlocked: true);
    final sale = SaleRecord(
      id: 'sale-test-1',
      receiptNo: 'RCP-00042',
      totalMinor: 2500, // GH₵ 25.00
      paymentMethod: PaymentMethod.cash,
      amountTenderedMinor: 3000, // GH₵ 30.00
      changeGivenMinor: 500, // GH₵ 5.00
      date: DateTime(2026, 10, 15, 11, 45),
      lines: const [
        SaleLine(
          itemId: 'item-1',
          itemRef: 'REF-01',
          itemName: 'Milo 400g Tin',
          unitPriceMinor: 2500,
          quantity: 1,
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: PosReceiptCard(sale: sale, store: store),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Verify Shop header details
    expect(find.text(store.shopName.toUpperCase()), findsOneWidget);
    expect(find.text('OFFICIAL SALES RECEIPT'), findsOneWidget);

    // Verify Receipt metadata
    expect(find.text('RCP-00042'), findsOneWidget);
    expect(find.text('Milo 400g Tin'), findsOneWidget);
    expect(find.text('GH₵25.00'), findsWidgets);

    // Verify Tender details
    expect(find.text('Amount Given'), findsOneWidget);
    expect(find.text('GH₵30.00'), findsOneWidget);
    expect(find.text('Change Given'), findsOneWidget);
    expect(find.text('GH₵5.00'), findsOneWidget);

    // Verify Digital Verification Hash & Tamper-Proof Stamp
    expect(find.text('SECURITY VERIFICATION HASH'), findsOneWidget);
    expect(find.textContaining('SOOS-'), findsOneWidget);
    expect(find.textContaining('Non-alterable record'), findsOneWidget);
  });

  testWidgets('PosReceiptDialog provides Print and Share PNG options', (tester) async {
    final store = ShopDemoStore(initialAdminPin: '123456', initiallyUnlocked: true);
    final sale = SaleRecord(
      id: 'sale-test-2',
      receiptNo: 'RCP-00043',
      totalMinor: 1500,
      paymentMethod: PaymentMethod.momo,
      paymentRef: '024 478 9900',
      date: DateTime(2026, 10, 15, 12, 0),
      lines: const [
        SaleLine(
          itemId: 'item-2',
          itemRef: 'REF-02',
          itemName: 'Sugar Loaf Bread',
          unitPriceMinor: 1500,
          quantity: 1,
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (ctx) => ElevatedButton(
              onPressed: () => showDialog<void>(
                context: ctx,
                builder: (_) => PosReceiptDialog(sale: sale, store: store),
              ),
              child: const Text('Open Dialog'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Open receipt dialog
    await tester.tap(find.text('Open Dialog'));
    await tester.pumpAndSettle();

    expect(find.text('Sale Complete!'), findsOneWidget);
    expect(find.text('Share .PNG'), findsOneWidget);
    expect(find.text('Print Slip'), findsOneWidget);
    expect(find.text('Copy Text'), findsOneWidget);
    expect(find.text('New Sale'), findsOneWidget);

    // Test Print Slip preview dialog
    await tester.tap(find.text('Print Slip'));
    await tester.pumpAndSettle();

    expect(find.text('Thermal Print Preview'), findsOneWidget);
    expect(find.text('Dispatch Print'), findsOneWidget);

    // Dispatch print
    await tester.tap(find.text('Dispatch Print'));
    await tester.pumpAndSettle();

    // Close receipt
    await tester.tap(find.text('New Sale'));
    await tester.pumpAndSettle();
    expect(find.text('Sale Complete!'), findsNothing);
  });
}

