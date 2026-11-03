import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openshop/app.dart';
import 'package:openshop/data/shop_demo_store.dart';
import 'package:gs_ui/gs_ui.dart';

void main() {
  testWidgets(
      'openshop starts with initial 6-digit PIN setup, unlocks to four tabs, verifies features and locks',
      (tester) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final store = ShopDemoStore();
    await tester.pumpWidget(OpenshopApp(store: store));

    // 1. Initially shows setup screen
    expect(find.text('Setup Store PIN'), findsOneWidget);
    expect(find.text('Admin account with 6 digit pin'), findsOneWidget);

    // Accept terms & privacy checkbox
    await tester.tap(find.byKey(const Key('terms_agreement_checkbox')));
    await tester.pump();

    // Enter initial 6-digit PIN: 1, 2, 3, 4, 5, 6
    for (final digit in ['1', '2', '3', '4', '5', '6']) {
      await tester.tap(find.widgetWithText(InkWell, digit));
      await tester.pump();
    }
    await tester.pumpAndSettle();

    // Now asks for confirmation
    expect(find.text('Confirm Store PIN'), findsOneWidget);

    // Confirm 6-digit PIN: 1, 2, 3, 4, 5, 6
    for (final digit in ['1', '2', '3', '4', '5', '6']) {
      await tester.tap(find.widgetWithText(InkWell, digit));
      await tester.pump();
    }
    await tester.pumpAndSettle();

    // 2. Unlocked to ShopShell
    expect(find.text('Store'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Sell'), findsOneWidget);
    expect(find.text('Stock'), findsOneWidget);
    expect(find.text('Credit'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);

    // Footer is displayed on home page
    await tester.scrollUntilVisible(find.byType(GsFooter), 100);
    expect(find.byType(GsFooter), findsAtLeastNWidgets(1));
    expect(
        find.textContaining('Developed by Godsway Sackey'),
        findsAtLeastNWidgets(1));

    // 3. Sell Tab
    await tester.tap(find.text('Sell'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.search), findsOneWidget);
    expect(find.text('Add'), findsAtLeastNWidgets(1));

    // Tap Add to put an item in cart
    await tester.tap(find.text('Add').first);
    await tester.pumpAndSettle();
    expect(find.text('Checkout'), findsOneWidget);

    // 4. Stock Tab
    await tester.tap(find.text('Stock'));
    await tester.pumpAndSettle();
    expect(find.text('Add Item'), findsOneWidget);
    expect(find.text('Adjust'), findsAtLeastNWidgets(1));

    // 5. Credit Tab
    await tester.tap(find.text('Credit'));
    await tester.pumpAndSettle();
    expect(find.text('Total Credit Outstanding'), findsOneWidget);
    expect(find.text('Add Customer'), findsOneWidget);

    // 6. Settings Page
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Settings & Administration'), findsOneWidget);
    expect(find.byType(GsBottomNav), findsOneWidget);
    expect(find.text('Staff & Access Control'), findsOneWidget);
    expect(find.text('User Management'), findsOneWidget);
    expect(find.text('Role & Module Permissions'), findsOneWidget);
    expect(find.text('Data Protection & Recovery'), findsOneWidget);
    expect(find.text('Backup & Disaster Recovery'), findsOneWidget);
    expect(find.text('Data Import & Export (CSV)'), findsOneWidget);

    // Scroll down to view Shop Profile and Currency settings
    await tester.scrollUntilVisible(find.text('Upload'), 100);
    expect(find.text('Shop Profile'), findsOneWidget);
    expect(find.text('Shop Logo & Brand'), findsOneWidget);
    expect(find.text('Upload'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Custom Symbol'), 100);
    expect(find.text('Operating Currency & Cashbook'), findsOneWidget);
    expect(find.text('Select Operational Currency'), findsOneWidget);
    expect(find.text('Custom Symbol'), findsOneWidget);

    // 7. Lock Application (scroll back to top so Lock button is fully visible)
    await tester.drag(find.byType(ListView), const Offset(0, 600));
    await tester.pumpAndSettle();
    expect(find.text('Lock'), findsOneWidget);
    await tester.tap(find.text('Lock'), warnIfMissed: false);
    await tester.pumpAndSettle();

    // Returned to PIN lock screen
    expect(find.text('Enter Store PIN'), findsOneWidget);
  });
}
