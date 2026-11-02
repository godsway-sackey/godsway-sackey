import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openshop/app.dart';
import 'package:openshop/data/shop_demo_store.dart';

void main() {
  testWidgets('POS Checkout Cash tender shows change calculation and receipt details', (tester) async {
    final store = ShopDemoStore(initialAdminPin: '123456', initiallyUnlocked: true);
    await tester.pumpWidget(OpenshopApp(store: store));
    await tester.pumpAndSettle();

    // 1. Go to Sell tab
    await tester.tap(find.text('Sell'));
    await tester.pumpAndSettle();

    // 2. Add an item to cart
    await tester.tap(find.text('Add').first);
    await tester.pumpAndSettle();

    // 3. Tap Checkout to open Complete Sale dialog
    await tester.tap(find.text('Checkout'));
    await tester.pumpAndSettle();

    // 4. Checkout dialog is displayed with Total Payable and Cash tender selected
    expect(find.text('Complete Sale'), findsOneWidget);
    expect(find.text('Cash Tendered & Balance'), findsOneWidget);
    expect(find.text('CHANGE TO CUSTOMER'), findsOneWidget);

    // Enter a higher tender amount to test change calculation
    final tenderField = find.widgetWithText(TextFormField, 'Amount Handed by Customer (GH₵) *');
    expect(tenderField, findsOneWidget);
    await tester.enterText(tenderField, '100.00');
    await tester.pumpAndSettle();

    expect(find.text('CHANGE TO CUSTOMER'), findsOneWidget);

    // 5. Record the sale
    await tester.tap(find.text('Record Sale'));
    await tester.pumpAndSettle();

    // 6. Receipt dialog is displayed with Amount Given and Change Given
    expect(find.text('Sale Complete!'), findsOneWidget);
    expect(find.text('Amount Given'), findsOneWidget);
    expect(find.text('Change Given'), findsOneWidget);

    // Dismiss receipt
    await tester.tap(find.text('New Sale'));
    await tester.pumpAndSettle();
    expect(find.text('Sale Complete!'), findsNothing);
  });

  testWidgets('POS Checkout Credit tender records initial downpayment and net debt', (tester) async {
    final store = ShopDemoStore(initialAdminPin: '123456', initiallyUnlocked: true);
    await tester.pumpWidget(OpenshopApp(store: store));
    await tester.pumpAndSettle();

    // 1. Go to Sell tab
    await tester.tap(find.text('Sell'));
    await tester.pumpAndSettle();

    // 2. Add an item to cart
    await tester.tap(find.text('Add').first);
    await tester.pumpAndSettle();

    // 3. Tap Checkout to open Complete Sale dialog
    await tester.tap(find.text('Checkout'));
    await tester.pumpAndSettle();

    // 4. Select Credit Tender inside the dialog
    final creditTender = find.descendant(of: find.byType(AlertDialog), matching: find.text('Credit'));
    await tester.tap(creditTender);
    await tester.pumpAndSettle();

    expect(find.text('Customer Full Name *'), findsOneWidget);
    expect(find.text('Initial Part-Payment / Deposit (Optional)'), findsOneWidget);

    // Enter customer details
    await tester.enterText(find.widgetWithText(TextFormField, 'Customer Full Name *'), 'Kofi Boahen');
    await tester.enterText(find.widgetWithText(TextFormField, 'Ghana Phone (10 digits) *'), '024 478 9900');

    // Enter initial downpayment
    final depositField = find.widgetWithText(TextFormField, 'Initial Amount Paid (GH₵)');
    await tester.enterText(depositField, '5.00');
    await tester.pumpAndSettle();

    expect(find.text('Debt Added to Credit Book:'), findsOneWidget);

    // 5. Record the sale
    await tester.tap(find.text('Record Sale'));
    await tester.pumpAndSettle();

    // 6. Receipt dialog is displayed with Initial Deposit Paid & Debt Added
    expect(find.text('Sale Complete!'), findsOneWidget);
    expect(find.text('Initial Deposit Paid'), findsOneWidget);
    expect(find.text('Debt Added to Credit Book'), findsOneWidget);

    await tester.tap(find.text('New Sale'));
    await tester.pumpAndSettle();
  });
}

