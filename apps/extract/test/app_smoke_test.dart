import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openextract/app.dart';
import 'package:openextract/core/extract_store.dart';

void main() {
  testWidgets(
      'openextract starts with initial 6-digit PIN setup, unlocks to 3 tabs, runs sample capture, reviews and exports, and locks',
      (tester) async {
    // Increase surface size so long lists and keypads render without overflow
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final store = ExtractStore();
    await tester.pumpWidget(OpenextractApp(store: store));
    await tester.pumpAndSettle();

    // 1. Initial Setup Screen
    expect(find.text('Setup Extract PIN'), findsOneWidget);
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

    // Confirmation Screen
    expect(find.text('Confirm Extract PIN'), findsOneWidget);

    // Confirm 6-digit PIN: 1, 2, 3, 4, 5, 6
    for (final digit in ['1', '2', '3', '4', '5', '6']) {
      await tester.tap(find.widgetWithText(InkWell, digit));
      await tester.pump();
    }
    await tester.pumpAndSettle();

    // 2. Unlocked into ExtractShell
    expect(find.text('Extract'), findsWidgets);
    expect(find.text('Capture'), findsOneWidget);
    expect(find.text('Records'), findsOneWidget);
    expect(find.text('Exports'), findsOneWidget);

    // Confirm Settings is in the header, NOT a bottom navigation destination
    expect(find.widgetWithText(TextButton, 'Settings'), findsOneWidget);
    final bottomNavFinder = find.byKey(const Key('extract_themed_navigation'));
    expect(bottomNavFinder, findsOneWidget);
    final navigation = tester.widget<NavigationBar>(bottomNavFinder);
    expect(navigation.destinations.length, 3);
    expect(navigation.destinations.cast<NavigationDestination>()
        .map((destination) => destination.label).toList(),
        ['Capture', 'Records', 'Exports']);
    expect(find.byKey(const Key('extract_quick_camera')), findsOneWidget);
    expect(find.byKey(const Key('extract_quick_gallery')), findsOneWidget);
    expect(find.byKey(const Key('extract_quick_text')), findsOneWidget);

    // 3. Bottom nav tab switching
    // Switch to Records tab
    await tester.tap(find.text('Records'));
    await tester.pumpAndSettle();
    expect(find.text('Extracted Records'), findsWidgets);

    // Switch to Exports tab
    await tester.tap(find.text('Exports'));
    await tester.pumpAndSettle();
    expect(find.text('Data Exports'), findsOneWidget);

    // Switch back to Capture tab
    await tester.tap(find.text('Capture'));
    await tester.pumpAndSettle();
    expect(find.text('Capture Document'), findsOneWidget);

    // 4. Capture workflow using Quick Test Sample "Sample Register"
    final sampleRegisterChip = find.text('Sample Register');
    expect(sampleRegisterChip, findsOneWidget);
    await tester.tap(sampleRegisterChip);
    await tester.pumpAndSettle();

    // Now in ReviewPage
    expect(find.textContaining('Review:'), findsOneWidget);
    expect(find.text('Ama Mensah'), findsOneWidget);
    expect(find.text('Kofi Boateng'), findsOneWidget);

    // Accept row 1
    final acceptButtons = find.widgetWithText(FilledButton, 'Accept');
    expect(acceptButtons, findsAtLeastNWidgets(2));
    await tester.tap(acceptButtons.first);
    await tester.pumpAndSettle();

    // Accept row 2
    await tester.tap(find.widgetWithText(FilledButton, 'Accept').first);
    await tester.pumpAndSettle();

    // Reject row 3
    final rejectButtons = find.widgetWithText(OutlinedButton, 'Reject');
    expect(rejectButtons, findsAtLeastNWidgets(1));
    await tester.tap(rejectButtons.first);
    await tester.pumpAndSettle();

    // Fully reviewed banner appears
    expect(find.text('All Records Reviewed'), findsOneWidget);
    final exportNowBtn = find.text('Export Verified Records Now');
    expect(exportNowBtn, findsOneWidget);

    // Navigate to Exports via the banner button
    await tester.tap(exportNowBtn);
    await tester.pumpAndSettle();

    // In ExportsPage: CSV preview should contain accepted names
    expect(find.text('Data Exports'), findsOneWidget);
    expect(find.text('CSV spreadsheet'), findsOneWidget);
    expect(find.textContaining('Ama Mensah'), findsOneWidget);
    expect(find.textContaining('Kofi Boateng'), findsOneWidget);
    // Rejected name Akosua Owusu should NOT be in the verified export preview
    expect(find.textContaining('Akosua Owusu'), findsNothing);

    // Copy to clipboard
    final copyBtn = find.byIcon(Icons.copy_outlined);
    expect(copyBtn, findsOneWidget);
    await tester.tap(copyBtn);
    await tester.pumpAndSettle();

    // Verify snackbar feedback
    expect(find.textContaining('Copied 2 records'), findsOneWidget);

    // Pop ExportsPage back to ReviewPage, and then back to Shell
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();

    // 5. Settings Page verification
    await tester.tap(find.widgetWithText(TextButton, 'Settings'));
    await tester.pumpAndSettle();

    expect(find.text('Extract Settings'), findsOneWidget);
    expect(find.byKey(const Key('extract_themed_navigation')), findsOneWidget);
    expect(find.text('Privacy & Security'), findsOneWidget);
    expect(find.text('AI Providers & Remote Agents'), findsOneWidget);
    expect(find.text('Extraction Templates'), findsOneWidget);
    expect(find.text('User Management'), findsOneWidget);
    expect(find.text('Role & Module Permissions'), findsOneWidget);

    // Bottom navigation remains active while Settings is visible.
    await tester.tap(find.text('Capture').last);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('extract_themed_navigation')), findsOneWidget);

    // 6. Lock and Unlock Flow
    final lockBtn = find.byTooltip('Lock Extract');
    expect(lockBtn, findsOneWidget);
    await tester.tap(lockBtn);
    await tester.pumpAndSettle();

    // Now locked: shows PIN keypad
    expect(find.text('Enter Extract PIN'), findsOneWidget);

    // Enter wrong PIN: 9, 9, 9, 9, 9, 9
    for (final digit in ['9', '9', '9', '9', '9', '9']) {
      await tester.tap(find.widgetWithText(InkWell, digit));
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(find.text('Wrong PIN. Please try again.'), findsOneWidget);

    // Enter correct PIN: 1, 2, 3, 4, 5, 6
    for (final digit in ['1', '2', '3', '4', '5', '6']) {
      await tester.tap(find.widgetWithText(InkWell, digit));
      await tester.pump();
    }
    await tester.pumpAndSettle();

    // App is unlocked again!
    expect(find.text('Capture Document'), findsOneWidget);
  });
}
