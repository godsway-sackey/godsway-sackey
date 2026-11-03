import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:soos_emr/app.dart';
import 'package:soos_emr/data/emr_store.dart';
import 'package:soos_emr/data/models.dart';

void main() {
  group('EMR App Smoke & UI Contract Tests', () {
    testWidgets('renders accessible 4-destination navigation and navigates cleanly', (tester) async {
      final store = EmrStore(initiallyUnlocked: true);
      await tester.pumpWidget(EmrApp(store: store, startInFacility: true));
      await tester.pumpAndSettle();

      // Verify EMR pill navigation keeps exactly 4 destinations
      expect(find.byKey(const Key('emr_bottom_nav')), findsOneWidget);
      expect(find.text('Home'), findsWidgets);
      expect(find.text('Patients'), findsWidgets);
      expect(find.text('Registers'), findsWidgets);
      expect(find.text('Sync'), findsWidgets);
      // Header settings action is present in top bar
      expect(find.byTooltip('Settings'), findsOneWidget);

      // Verify Home content
      expect(find.text('Registered Patients'), findsOneWidget);
      expect(find.text('Encounters Today'), findsOneWidget);

      // Tap Patients tab
      await tester.tap(find.byKey(const Key('emr_tab_patients')));
      await tester.pumpAndSettle();
      expect(find.text('Master Patient Index (MPI)'), findsNothing);
      expect(find.text('Patients'), findsWidgets);
      expect(find.byKey(const Key('emr_new_patient_action')), findsOneWidget);

      // Tap Registers tab
      await tester.tap(find.byKey(const Key('emr_tab_registers')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('emr_register_hub')), findsOneWidget);
      expect(find.text('Available Registers'), findsOneWidget);

      // Tap Sync tab in bottom navigation
      await tester.tap(find.byKey(const Key('emr_tab_sync')));
      await tester.pumpAndSettle();
      expect(find.text('Offline Sync & P2P Transfer'), findsOneWidget);

      // Tap Header Settings Action
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      expect(find.text('Facility Settings & Roles'), findsOneWidget);
      expect(find.text('Active Staff Role'), findsOneWidget);
      expect(find.byKey(const Key('emr_bottom_nav')), findsOneWidget);
      await tester.tap(find.byKey(const Key('emr_tab_home')));
      await tester.pumpAndSettle();
      expect(find.text('Registered Patients'), findsOneWidget);
    });

    testWidgets('adapts smoothly at 200% text scaling on narrow mobile screens', (tester) async {
      tester.view.physicalSize = const Size(360 * 2, 740 * 2);
      tester.view.devicePixelRatio = 2.0;

      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final store = EmrStore(initiallyUnlocked: true);
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            textScaler: TextScaler.linear(2.0),
            size: Size(360, 740),
          ),
          child: EmrApp(store: store, startInFacility: true),
        ),
      );
      await tester.pumpAndSettle();

      // Verify pill nav preserves all 4 destinations without overflow
      expect(find.byKey(const Key('emr_bottom_nav')), findsOneWidget);
      expect(find.text('Home'), findsWidgets);
      expect(find.text('Patients'), findsWidgets);
      expect(find.text('Registers'), findsWidgets);
      expect(find.text('Sync'), findsWidgets);
      expect(find.byTooltip('Settings'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('home quick actions use circular shortcuts and open reports directly', (tester) async {
      final store = EmrStore(initiallyUnlocked: true);
      await tester.pumpWidget(EmrApp(store: store, startInFacility: true));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('emr_home_scroll')), findsOneWidget);
      expect(find.byKey(const Key('emr_quick_patients')), findsOneWidget);
      expect(find.byKey(const Key('emr_quick_registers')), findsOneWidget);
      expect(find.byKey(const Key('emr_quick_reports')), findsOneWidget);
      expect(find.byKey(const Key('emr_quick_sync')), findsOneWidget);

      await tester.ensureVisible(find.byKey(const Key('emr_quick_reports')));
      await tester.tap(find.byKey(const Key('emr_quick_reports')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('emr_summary_reports')), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Service Delivery by Program'), findsOneWidget);
    });

    testWidgets('register hub routes to three independent screens', (tester) async {
      final store = EmrStore(initialRole: UserRole.admin, initiallyUnlocked: true);
      await tester.pumpWidget(EmrApp(store: store, startInFacility: true));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('emr_tab_registers')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('emr_register_hub')), findsOneWidget);
      expect(find.byKey(const Key('emr_hub_available')), findsOneWidget);
      expect(find.byKey(const Key('emr_hub_studio')), findsOneWidget);
      expect(find.byKey(const Key('emr_hub_summary')), findsOneWidget);
      expect(tester.takeException(), isNull, reason: 'Hub layout');

      await tester.tap(find.byKey(const Key('emr_hub_available')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('emr_available_registers')), findsOneWidget);
      expect(find.byKey(const Key('emr_available_reg_opd_encounter')), findsOneWidget);
      expect(tester.takeException(), isNull, reason: 'Available register layout');
      await tester.tap(find.byKey(const Key('emr_available_reg_opd_encounter')));
      await tester.pumpAndSettle();
      expect(find.text('New Entry'), findsOneWidget);
      expect(tester.takeException(), isNull, reason: 'Register entry list layout');
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('emr_hub_studio')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('emr_register_studio')), findsOneWidget);
      expect(find.byKey(const Key('emr_studio_create_register')), findsOneWidget);
      expect(tester.takeException(), isNull, reason: 'Studio layout');
      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('emr_hub_summary')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('emr_summary_reports')), findsOneWidget);
      expect(find.byKey(const Key('emr_summary_period')), findsOneWidget);
      expect(find.byKey(const Key('emr_summary_csv')), findsOneWidget);
      expect(tester.takeException(), isNull, reason: 'Summary layout');
    });

    testWidgets('Studio editing requires administrator role', (tester) async {
      final store = EmrStore(initiallyUnlocked: true);
      await tester.pumpWidget(EmrApp(store: store, startInFacility: true));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('emr_tab_registers')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('emr_hub_studio')));
      await tester.pumpAndSettle();
      final create = tester.widget<FilledButton>(
        find.byKey(const Key('emr_studio_create_register')),
      );
      expect(create.onPressed, isNull);
    });

    testWidgets('transitions from landing hero to facility dashboard on button tap', (tester) async {
      final store = EmrStore(initiallyUnlocked: true);
      await tester.pumpWidget(EmrApp(store: store, startInFacility: false));
      await tester.pumpAndSettle();

      // Check landing hero
      expect(find.text('Reaching the Unreached.'), findsOneWidget);
      expect(find.text('Launch Facility EMR'), findsOneWidget);

      // Tap launch
      await tester.tap(find.text('Launch Facility EMR'));
      await tester.pumpAndSettle();

      // Dashboard is now active with bottom nav
      expect(find.byKey(const Key('emr_bottom_nav')), findsOneWidget);
      expect(find.text('Registered Patients'), findsOneWidget);
    });

    testWidgets('PIN setup requires consent without regional onboarding', (tester) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final store = EmrStore(hasAdminPin: false, initiallyUnlocked: false);
      await tester.pumpWidget(EmrApp(store: store));
      await tester.pumpAndSettle();

      // Shows Screen 2 format setup
      expect(find.text('Setup EMR PIN'), findsOneWidget);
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

      expect(find.text('Confirm EMR PIN'), findsOneWidget);

      // Confirm digits
      for (final digit in ['1', '2', '3', '4', '5', '6']) {
        await tester.tap(find.widgetWithText(InkWell, digit));
        await tester.pump();
      }
      await tester.pumpAndSettle();

      // Successfully unlocked
      expect(find.byKey(const Key('emr_bottom_nav')), findsOneWidget);
      expect(find.text('Registered Patients'), findsOneWidget);
    });
  });
}

