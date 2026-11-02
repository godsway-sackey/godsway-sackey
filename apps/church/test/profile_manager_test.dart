import 'package:soos_church/app.dart';
import 'package:soos_church/data/church_demo_store.dart';
import 'package:soos_church/data/church_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Church Profile Manager updates name, telephone, and changes 6-digit PIN', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final store = ChurchDemoStore(
      storage: ChurchLocalStorage.inMemory(),
      autoLoad: false,
      initialAdminPin: '123456',
      initiallyUnlocked: true,
    );
    store.authService.initializeAdmin(
      pin: '123456',
      name: 'Pastor Mensah',
      phone: '024 111 2222',
    );

    await tester.pumpWidget(GsChurchApp(store: store));
    await tester.pumpAndSettle();

    // Verify main screen is reached and navigate to Settings
    expect(find.text('Settings'), findsOneWidget);
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();

    expect(find.text('Settings & Administration'), findsOneWidget);
    expect(find.text('Pastor Mensah'), findsOneWidget);
    expect(find.text('Administrator • 024 111 2222'), findsOneWidget);

    // Tap Profile button on active session card
    expect(find.byKey(const Key('church_profile_button')), findsOneWidget);
    await tester.tap(find.byKey(const Key('church_profile_button')));
    await tester.pumpAndSettle();

    // Verify Profile Manager Screen is presented
    expect(find.text('Church Profile Manager'), findsOneWidget);
    expect(find.text('Personal & Contact Details'), findsOneWidget);
    expect(find.text('Security 6-Digit PIN'), findsOneWidget);

    // Update Name and Telephone
    await tester.enterText(find.widgetWithText(TextFormField, 'Full Name *'), 'Senior Pastor Mensah');
    await tester.enterText(find.widgetWithText(TextFormField, 'Telephone / WhatsApp *'), '024 333 4444');

    // Toggle Change PIN Switch
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(TextFormField, 'Current 6-Digit PIN *'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'New 6-Digit PIN *'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Confirm New 6-Digit PIN *'), findsOneWidget);

    // Fill PIN fields
    await tester.enterText(find.widgetWithText(TextFormField, 'Current 6-Digit PIN *'), '123456');
    await tester.enterText(find.widgetWithText(TextFormField, 'New 6-Digit PIN *'), '654321');
    await tester.enterText(find.widgetWithText(TextFormField, 'Confirm New 6-Digit PIN *'), '654321');

    // Tap Save Profile Changes
    await tester.tap(find.text('Save Profile Changes'));
    await tester.pumpAndSettle();

    // Verify returning to Settings with updated details
    expect(find.text('Settings & Administration'), findsOneWidget);
    expect(find.text('Senior Pastor Mensah'), findsOneWidget);
    expect(find.text('Administrator • 024 333 4444'), findsOneWidget);

    // Lock the app
    await tester.tap(find.text('Lock'));
    await tester.pumpAndSettle();

    expect(find.text('Enter Church PIN'), findsOneWidget);

    // Try unlocking with OLD PIN 123456 -> fails
    expect(store.unlockWithPin('123456'), isFalse);

    // Try unlocking with NEW PIN 654321 -> succeeds
    expect(store.unlockWithPin('654321'), isTrue);
    expect(store.adminName, 'Senior Pastor Mensah');
  });
}
