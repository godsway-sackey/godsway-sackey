import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gs_ui/gs_ui.dart';
import 'package:soos_wealth/app.dart';
import 'package:soos_wealth/data/wealth_store.dart';

void main() {
  group('Wealth App Smoke & UI Contract Tests', () {
    testWidgets('renders accessible 4-destination navigation and navigates cleanly', (tester) async {
      final store = WealthStore();
      await tester.pumpWidget(WealthApp(store: store));
      await tester.pumpAndSettle();

      // Exactly 4 bottom tabs
      expect(find.byType(GsBottomNav), findsOneWidget);
      expect(find.text('Planner'), findsOneWidget);
      expect(find.text('Growth'), findsOneWidget);
      expect(find.text('Goals'), findsOneWidget);
      expect(find.text('Advisors'), findsOneWidget);

      // Uniform header settings action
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

      // Navigate to Advisors tab
      await tester.tap(find.text('Advisors'));
      await tester.pumpAndSettle();
      expect(find.text('MoMo Quick Dial Deposit'), findsOneWidget);
      expect(find.text('*714*333#'), findsOneWidget);

      // Open Settings
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      expect(find.text('Settings & Assumptions'), findsOneWidget);
      expect(find.text('Projected Annual Yield Rate'), findsOneWidget);
    });

    testWidgets('adapts smoothly at 200% text scaling on narrow mobile screens without overflow', (tester) async {
      tester.view.physicalSize = const Size(720, 1480);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final store = WealthStore();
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
      expect(tester.takeException(), isNull);
    });

    testWidgets('faithfully renders authentic Susu theme components from informal_sector_wealth_builder.html', (tester) async {
      final store = WealthStore();
      await tester.pumpWidget(WealthApp(store: store));
      await tester.pumpAndSettle();

      // Susu Hero copy
      expect(find.textContaining('Turn small daily sales into'), findsOneWidget);
      expect(find.textContaining('sleeping under the mattress'), findsOneWidget);

      // Step 1: Your Savings Plan
      expect(find.text('Your Savings Plan'), findsOneWidget);
      expect(find.text('What are you saving for?'), findsOneWidget);
      expect(find.text('How many years to reach this goal?'), findsOneWidget);
      expect(find.text('How often can you drop money?'), findsOneWidget);
      expect(find.text('Every Day'), findsOneWidget);
      expect(find.text('Every Week'), findsOneWidget);

      // Step 2: See the Difference!
      expect(find.text('See the Difference!'), findsOneWidget);
      expect(find.text('NORMAL SUSU / MATTRESS'), findsOneWidget);
      expect(find.text('Money Sleeping in a Box'), findsOneWidget);
      expect(find.text('No interest earned. Money loses value to inflation.'), findsOneWidget);

      expect(find.text('SMART CHOICE'), findsOneWidget);
      expect(find.text('Smart Digital Susu'), findsOneWidget);
      expect(find.text('Money is invested safely by experts to earn compound interest.'), findsOneWidget);
      expect(find.text('FREE Interest Earned:'), findsOneWidget);

      // Action button
      expect(find.text('Save As My Goal'), findsOneWidget);
      expect(find.text('Dial MoMo Shortcode (*714*333#)'), findsOneWidget);
    });

    testWidgets('authentically renders Pension Tax Planner from personal_pension_tax_planner.html with 3 numbered steps and tax cut banner', (tester) async {
      final store = WealthStore();
      await tester.pumpWidget(WealthApp(store: store));
      await tester.pumpAndSettle();

      // Switch to Salaried Tax Saver
      await tester.tap(find.text('Salaried Tax Saver'));
      await tester.pumpAndSettle();

      // Step 1: Your Details
      expect(find.text('Your Details'), findsOneWidget);
      expect(find.text('Your Age'), findsOneWidget);
      expect(find.text('Target Retirement'), findsOneWidget);
      expect(find.text('Basic Monthly Salary'), findsOneWidget);
      expect(find.text('16.5% Max'), findsOneWidget);
      expect(find.textContaining('National Pensions Act, 2008 (Act 766)'), findsOneWidget);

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

    testWidgets('dynamically displays MoMo Quick Dial card only when enrolled with a trustee', (tester) async {
      // 1. Fresh store without trustee enrollment
      final store = WealthStore(enrolledCompany: null);
      await tester.pumpWidget(WealthApp(store: store));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Advisors'));
      await tester.pumpAndSettle();

      // MoMo quick dial card is NOT shown; pending banner is shown
      expect(find.text('*714*333#'), findsNothing);
      expect(find.text('Pending Trustee Enrollment'), findsOneWidget);
      expect(find.text('Refer Me'), findsWidgets);

      // 2. Enroll with trustee
      store.setEnrolledCompany('Axis Pension Trust');
      await tester.pumpAndSettle();

      // MoMo quick dial card is now dynamically revealed
      expect(find.text('MoMo Quick Dial Deposit'), findsOneWidget);
      expect(find.text('*714*333#'), findsOneWidget);
    });

    testWidgets('Screen 2 initial PIN setup with Ghana terms consent gate and lock/unlock cycle', (tester) async {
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
