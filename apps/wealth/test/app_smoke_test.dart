import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gs_ui/gs_ui.dart';
import 'package:soos_wealth/app.dart';
import 'package:soos_wealth/data/wealth_store.dart';

void main() {
  group('Wealth App Smoke & UI Contract Tests', () {
    testWidgets(
        'renders accessible 4-destination navigation and navigates cleanly',
        (tester) async {
      final store = WealthStore(initiallyUnlocked: true);
      await tester.pumpWidget(WealthApp(store: store));
      await tester.pumpAndSettle();

      // Exactly 4 bottom tabs
      expect(find.byType(GsBottomNav), findsOneWidget);
      expect(find.text('Planner'), findsOneWidget);
      expect(find.text('Growth'), findsOneWidget);
      expect(find.text('Goals'), findsOneWidget);
      expect(find.text('Advisors'), findsOneWidget);

      // App Header display exact title SmartSusu
      expect(find.text('SmartSusu'), findsOneWidget);
      expect(find.text('Settings'), findsOneWidget);
      expect(find.byIcon(Icons.settings_outlined), findsOneWidget);

      // Verify mode selector buttons on Planner tab
      expect(find.text('Daily / Weekly Susu'), findsOneWidget);
      expect(find.text('Salaried Tax Saver'), findsOneWidget);

      // Switch to Salaried Tax Saver
      await tester.tap(find.text('Salaried Tax Saver'));
      await tester.pumpAndSettle();
      expect(find.text('Basic Monthly Salary'), findsOneWidget);
      expect(find.text('16.5% Max'), findsOneWidget);

      // Navigate to Growth tab
      await tester.tap(find.text('Growth'));
      await tester.pumpAndSettle();
      expect(find.text('Year-by-Year Growth Schedule'), findsOneWidget);

      // Navigate to Goals tab
      await tester.tap(find.text('Goals'));
      await tester.pumpAndSettle();
      expect(find.text('My Offline Goals'), findsOneWidget);

      // Navigate to Advisors tab (now Seek Support)
      await tester.tap(find.text('Advisors'));
      await tester.pumpAndSettle();
      expect(find.text('Seek Support'), findsOneWidget);
      expect(find.byKey(const Key('whatsapp_share_button')), findsOneWidget);
      expect(find.byKey(const Key('support_name_field')), findsOneWidget);
      expect(find.byKey(const Key('support_phone_field')), findsOneWidget);
      expect(find.byKey(const Key('support_consent_checkbox')), findsOneWidget);
      expect(find.byKey(const Key('support_submit_button')), findsOneWidget);

      // Verify NO MoMo Quick Dial or *714*333#
      expect(find.text('MoMo Quick Dial Deposit'), findsNothing);
      expect(find.text('*714*333#'), findsNothing);

      // Open Settings
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      expect(find.text('Settings & Assumptions'), findsOneWidget);
      expect(find.text('Projected Annual Yield Rate'), findsOneWidget);
      expect(find.byKey(const Key('yield_decrement_button')), findsOneWidget);
      expect(find.byKey(const Key('yield_increment_button')), findsOneWidget);
      expect(find.byKey(const Key('yield_input_field')), findsOneWidget);

      // Verify Enrolled Trustee section is REMOVED
      expect(find.text('Enrolled Trustee / Scheme Provider'), findsNothing);
    });

    testWidgets(
        'adapts smoothly at 200% text scaling on narrow mobile screens without overflow',
        (tester) async {
      tester.view.physicalSize = const Size(720, 1480);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final store = WealthStore(initiallyUnlocked: true);
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            textScaler: TextScaler.linear(2.0),
            size: Size(360, 740),
          ),
          child: WealthApp(store: store),
        ),
      );
      await tester.pumpAndSettle();

      // Verify bottom nav preserves all 4 destinations without overflow
      expect(find.byType(GsBottomNav), findsOneWidget);
      expect(find.text('Planner'), findsOneWidget);
      expect(find.text('Growth'), findsOneWidget);
      expect(find.text('Goals'), findsOneWidget);
      expect(find.text('Advisors'), findsOneWidget);
      expect(find.text('Settings'), findsOneWidget);
      expect(find.text('SmartSusu'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'faithfully renders authentic Susu theme components with steppers, 3 frequencies, and Seek Support action',
        (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final store = WealthStore(initiallyUnlocked: true);
      await tester.pumpWidget(WealthApp(store: store));
      await tester.pumpAndSettle();

      // Susu Hero copy
      expect(find.textContaining('Turn small daily sales into'), findsOneWidget);
      expect(find.textContaining('sleeping under the mattress'), findsOneWidget);

      // Step 1: Your Savings Plan
      expect(find.text('Your Savings Plan'), findsOneWidget);
      expect(find.text('What are you saving for?'), findsOneWidget);
      expect(find.text('How many years to reach this goal?'), findsOneWidget);

      // Duration Stepper exists with initial 10 years
      expect(find.byKey(const Key('duration_decrement_button')), findsOneWidget);
      expect(find.byKey(const Key('duration_increment_button')), findsOneWidget);
      expect(find.byKey(const Key('duration_input_field')), findsOneWidget);
      expect(find.text('10 years'), findsOneWidget);

      // Stepping duration up and down
      await tester.tap(find.byKey(const Key('duration_increment_button')));
      await tester.pumpAndSettle();
      expect(store.susuYears, 11);
      expect(find.text('11 years'), findsOneWidget);

      await tester.tap(find.byKey(const Key('duration_decrement_button')));
      await tester.pumpAndSettle();
      expect(store.susuYears, 10);
      expect(find.text('10 years'), findsOneWidget);

      // 3 Frequency Options: Every Day, Every Week, Every Month
      expect(find.text('How often can you drop money?'), findsOneWidget);
      expect(find.text('Every Day'), findsOneWidget);
      expect(find.text('Every Week'), findsOneWidget);
      expect(find.text('Every Month'), findsOneWidget);

      // Default prompt is daily
      expect(find.text('How much will you save daily?'), findsOneWidget);

      // Select Every Month
      await tester.tap(find.text('Every Month'));
      await tester.pumpAndSettle();
      expect(find.text('How much will you save monthly?'), findsOneWidget);

      // Select Every Week
      await tester.tap(find.text('Every Week'));
      await tester.pumpAndSettle();
      expect(find.text('How much will you save weekly?'), findsOneWidget);

      // Step 2: See the Difference!
      expect(find.text('See the Difference!'), findsOneWidget);
      expect(find.text('NORMAL SUSU / MATTRESS'), findsOneWidget);
      expect(find.text('Money Sleeping in a Box'), findsOneWidget);

      expect(find.text('SMART CHOICE'), findsOneWidget);
      expect(find.text('Smart Digital Susu'), findsOneWidget);
      expect(find.text('FREE Interest Earned:'), findsOneWidget);

      // Action buttons
      expect(find.text('Save As My Goal'), findsOneWidget);
      expect(find.text('Seek Support'), findsOneWidget);
      expect(find.text('Dial MoMo Shortcode (*714*333#)'), findsNothing);
    });

    testWidgets(
        'authentically renders Pension Tax Planner with 3 numbered steps and tax cut banner',
        (tester) async {
      final store = WealthStore(initiallyUnlocked: true);
      await tester.pumpWidget(WealthApp(store: store));
      await tester.pumpAndSettle();

      // Switch to Salaried Tax Saver
      await tester.tap(find.text('Salaried Tax Saver'));
      await tester.pumpAndSettle();

      // Header switches to Pension Tax Planner
      expect(find.text('Pension Tax Planner'), findsOneWidget);

      // Step 1: Your Details
      expect(find.text('Your Details'), findsOneWidget);
      expect(find.text('Your Age'), findsOneWidget);
      expect(find.text('Target Retirement'), findsOneWidget);
      expect(find.text('Basic Monthly Salary'), findsOneWidget);
      expect(find.text('16.5% Max'), findsOneWidget);

      // Step 2: Your Monthly Breakdown
      expect(find.text('Your Monthly Breakdown'), findsOneWidget);
      expect(find.text('WITHOUT Tier 3 Savings'), findsOneWidget);
      expect(find.text('WITH Tier 3 Savings'), findsOneWidget);
      expect(find.text('YOUR PLAN'), findsOneWidget);
      expect(find.textContaining('Tax Cut / Monthly Take-Home Boost'), findsOneWidget);

      // Step 3: Estimated Amount at Retirement
      expect(find.text('Estimated Amount at Retirement'), findsOneWidget);
      expect(find.textContaining('Your Cash Deposits'), findsOneWidget);
      expect(find.text('Interest Earned'), findsOneWidget);
    });

    testWidgets(
        'Seek Support form requires name, contact, and consent before enabling submission',
        (tester) async {
      final store = WealthStore(initiallyUnlocked: true);
      await tester.pumpWidget(WealthApp(store: store));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Advisors'));
      await tester.pumpAndSettle();

      // Verify Seek Support card title and description
      expect(find.text('Seek Support'), findsOneWidget);
      expect(
          find.text(
              'Need help with SmartSusu? Leave your contact details and we will get in touch.'),
          findsOneWidget);

      // Form has ONLY: Full Name, Phone/WhatsApp, Consent checkbox, Submit Request, WhatsApp button
      expect(find.byKey(const Key('support_name_field')), findsOneWidget);
      expect(find.byKey(const Key('support_phone_field')), findsOneWidget);
      expect(find.byKey(const Key('support_consent_checkbox')), findsOneWidget);
      expect(find.byKey(const Key('support_submit_button')), findsOneWidget);
      expect(find.byKey(const Key('whatsapp_share_button')), findsOneWidget);

      // Verify recipient phone number 0269609634 is NOT visible in UI
      expect(find.textContaining('0269609634'), findsNothing);
      expect(find.textContaining('233269609634'), findsNothing);

      // Submit button is disabled initially
      FilledButton submitBtn =
          tester.widget(find.byKey(const Key('support_submit_button')));
      expect(submitBtn.onPressed, isNull);

      // Enter name only -> still disabled
      await tester.enterText(
          find.byKey(const Key('support_name_field')), 'Abena Osei');
      await tester.pump();
      submitBtn =
          tester.widget(find.byKey(const Key('support_submit_button')));
      expect(submitBtn.onPressed, isNull);

      // Enter phone only -> still disabled (no consent)
      await tester.enterText(
          find.byKey(const Key('support_phone_field')), '0244123456');
      await tester.pump();
      submitBtn =
          tester.widget(find.byKey(const Key('support_submit_button')));
      expect(submitBtn.onPressed, isNull);

      // Check consent checkbox -> now enabled!
      await tester.tap(find.byKey(const Key('support_consent_checkbox')));
      await tester.pump();
      submitBtn =
          tester.widget(find.byKey(const Key('support_submit_button')));
      expect(submitBtn.onPressed, isNotNull);
    });

    testWidgets(
        'Screen 2 initial PIN setup with Ghana terms consent gate and lock/unlock cycle',
        (tester) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final store = WealthStore(initiallyUnlocked: false);
      await tester.pumpWidget(WealthApp(store: store));
      await tester.pumpAndSettle();

      // Shows Screen 2 format setup
      expect(find.text('Setup SmartSusu PIN'), findsOneWidget);
      expect(find.text('Admin account with 6 digit pin'), findsOneWidget);

      // Accept terms & privacy checkbox
      await tester.tap(find.byKey(const Key('terms_agreement_checkbox')));
      await tester.pump();

      // Enter 6 digits: 1, 2, 3, 4, 5, 6
      for (final digit in ['1', '2', '3', '4', '5', '6']) {
        await tester.tap(find.widgetWithText(InkWell, digit));
        await tester.pump();
      }
      await tester.pumpAndSettle();

      expect(find.text('Confirm SmartSusu PIN'), findsOneWidget);

      // Confirm digits
      for (final digit in ['1', '2', '3', '4', '5', '6']) {
        await tester.tap(find.widgetWithText(InkWell, digit));
        await tester.pump();
      }
      await tester.pumpAndSettle();

      // Successfully unlocked
      expect(find.text('Planner'), findsOneWidget);
      expect(find.text('Growth'), findsOneWidget);
    });
  });
}
