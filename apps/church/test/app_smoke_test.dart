import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:soos_church/app.dart';
import 'package:soos_church/data/church_demo_store.dart';
import 'package:gs_ui/gs_ui.dart';

void main() {
  testWidgets(
      'openchurch starts with initial 6-digit PIN setup, unlocks to four tabs, and locks',
      (tester) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final store = ChurchDemoStore();
    await tester.pumpWidget(GsChurchApp(store: store));

    // 1. Initially shows setup screen
    expect(find.text('Setup Church PIN'), findsOneWidget);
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
    expect(find.text('Confirm Church PIN'), findsOneWidget);

    // Confirm 6-digit PIN: 1, 2, 3, 4, 5, 6
    for (final digit in ['1', '2', '3', '4', '5', '6']) {
      await tester.tap(find.widgetWithText(InkWell, digit));
      await tester.pump();
    }
    await tester.pumpAndSettle();

    // 2. Unlocked to ChurchShell
    expect(find.text('Church'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Attendance'), findsOneWidget);
    expect(find.text('People'), findsOneWidget);
    expect(find.text('Finance'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);

    // Footer is displayed on home page
    await tester.scrollUntilVisible(find.byType(GsFooter), 100);
    // Footer is persistently displayed in ChurchShell
    expect(find.byType(GsFooter), findsOneWidget);
    expect(
        find.textContaining('Developed by Godsway Sackey'),
        findsOneWidget);

    // 3. People Tab
    await tester.tap(find.text('People'));
    await tester.pumpAndSettle();
    expect(find.text('People'), findsAtLeastNWidgets(1));
    expect(find.text('Add member'), findsOneWidget);
    expect(find.textContaining('Members ('), findsAtLeastNWidgets(1));
    expect(find.textContaining('Visitors ('), findsAtLeastNWidgets(1));

    // 4. Attendance Tab & Meeting creation
    await tester.tap(find.text('Attendance'));
    await tester.pumpAndSettle();
    expect(find.text('Attendance'), findsAtLeastNWidgets(1));
    expect(find.text('Create Service / Retroactive Meeting'), findsOneWidget);

    // Create a meeting to verify metrics display
    await tester.tap(find.text('Create Service / Retroactive Meeting'));
    await tester.pumpAndSettle();
    expect(find.text('Create Meeting / Service'), findsOneWidget);
    await tester.tap(find.text('Start / Save Meeting'));
    await tester.pumpAndSettle();

    // Now Attendance Metrics are displayed
    expect(find.textContaining('Attendance Metrics'), findsOneWidget);
    expect(find.text('Total Present'), findsOneWidget);
    expect(find.text('Rate'), findsOneWidget);

    // 5. Finance Tab
    await tester.tap(find.text('Finance'));
    await tester.pumpAndSettle();
    expect(find.text('Finance & Ledger'), findsOneWidget);
    expect(find.text('Summary Reports'), findsOneWidget);
    expect(find.text('Monthly'), findsOneWidget);
    expect(find.text('Record Income or Expense (Retro Supported)'),
        findsOneWidget);

    // 6. Settings Page
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Settings & Administration'), findsOneWidget);
    expect(find.byType(GsBottomNav), findsOneWidget);
    expect(find.text('User Management'), findsOneWidget);
    expect(find.text('Role & Module Permissions'), findsOneWidget);
    expect(find.text('Backup & Disaster Recovery'), findsOneWidget);
    expect(find.text('Data Import & Export (CSV)'), findsOneWidget);

    // Church Profile with logo upload
    await tester.drag(find.byType(ListView).last, const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(find.text('Church Logo & Emblem'), findsOneWidget);
    expect(find.text('Upload'), findsOneWidget);

    // Tap Upload logo and verify direct device upload screen
    await tester.tap(find.text('Upload'));
    await tester.pumpAndSettle();
    expect(find.text('Upload Church Logo'), findsOneWidget);
    expect(find.text('Upload Directly from Device'), findsOneWidget);
    expect(find.text('Choose from Gallery / Photos'), findsOneWidget);
    expect(find.text('Take Photo with Camera'), findsOneWidget);
    expect(find.text('Choose a Sacred Emblem'), findsNothing);
    expect(find.text('Or Enter Custom Image URL'), findsNothing);

    // Pop back from Upload Church Logo
    Navigator.of(tester.element(find.text('Upload Church Logo'))).pop();
    await tester.pumpAndSettle();

    // Operating Currency & Cashbook card with 5 currencies + custom
    await tester.scrollUntilVisible(find.text('GH₵ GHS'), 150);
    expect(find.text('Operating Currency & Cashbook'), findsOneWidget);
    expect(find.text('GH₵ GHS'), findsOneWidget);
    expect(find.text(r'$ USD'), findsOneWidget);
    expect(find.text('€ EUR'), findsOneWidget);
    expect(find.text('£ GBP'), findsOneWidget);
    expect(find.text('₦ NGN'), findsOneWidget);
    expect(find.text('Custom Symbol'), findsOneWidget);

    // Verify About card was removed as requested
    expect(find.text('openchurch • Society of Open Systems'), findsNothing);

    // Settings lives within the shell; bottom navigation restores Home.
    await tester.tap(find.text('Home').last);
    await tester.pumpAndSettle();
    expect(find.byType(GsBottomNav), findsOneWidget);

    // 7. Lock openchurch via header lock button
    await tester.tap(find.byIcon(Icons.lock_outline));
    await tester.pumpAndSettle();

    // App is locked again
    expect(find.text('Enter Church PIN'), findsOneWidget);
  });
}
