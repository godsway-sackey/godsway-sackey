import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_centre_app/src/app.dart';
import 'package:health_centre_app/src/features/auth/presentation/login_screen.dart';
import 'package:health_centre_app/src/core/data/health_centre_local_store.dart';
import 'package:health_centre_app/src/core/security/clinical_licence_access.dart';

Future<void> _unlockSeededStation(WidgetTester tester) async {
  final returningPin = find.text('Returning User — Offline PIN');
  final fallbackPin = find.textContaining('Returning User');
  if (returningPin.evaluate().isNotEmpty) {
    await tester.ensureVisible(returningPin);
    await tester.pumpAndSettle();
    await tester.tap(returningPin);
    await tester.pumpAndSettle();
  } else if (fallbackPin.evaluate().isNotEmpty) {
    await tester.ensureVisible(fallbackPin.first);
    await tester.pumpAndSettle();
    await tester.tap(fallbackPin.first);
    await tester.pumpAndSettle();
  }
  final username = find.byKey(const Key('login_username_field'));
  if (username.evaluate().isEmpty) return;
  await tester.enterText(username, 'emmanuel.boateng');
  await tester.enterText(
    find.byKey(const Key('login_password_field')),
    '123456',
  );
  final submit = find.byKey(const Key('btn_sign_in_submit'));
  final button = tester.widget<ElevatedButton>(submit);
  button.onPressed?.call();
  await tester.pumpAndSettle();
}

void main() {
  setUp(() async {
    await HealthCentreLocalStore.instance.seedEvaluationData();
  });

  group('Phase 4B — Health Centre Navigation Simplification Tests', () {
    testWidgets(
      'Mobile viewports (320px and 390px) render navigation with a visible sign-out action and no drawer',
      (tester) async {
        for (final width in [320.0, 390.0]) {
          tester.view.physicalSize = Size(width, 700);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(() => tester.view.resetPhysicalSize());

          await tester.pumpWidget(const HealthCentreApp());
          await tester.pumpAndSettle();
          await _unlockSeededStation(tester);

          // Drawer MUST be null/absent
          expect(find.byType(Drawer), findsNothing);

          // Desktop rail MUST be absent
          expect(find.byType(NavigationRail), findsNothing);

          // Fixed bottom NavigationBar MUST be present
          final navBarFinder = find.byType(NavigationBar);
          expect(navBarFinder, findsOneWidget);

          final navBar = tester.widget<NavigationBar>(navBarFinder);
          expect(navBar.destinations.length, 5);

          // Verify destination labels
          expect(find.text('Home'), findsOneWidget);
          // Patient title and bottom-nav destination may both be visible.
          // Assert the actual navigation destination rather than global text.
          expect(
            find.descendant(
              of: navBarFinder,
              matching: find.text('Patients'),
            ),
            findsOneWidget,
          );
          expect(find.text('Services'), findsOneWidget);
          expect(find.text('Settings'), findsOneWidget);
          expect(find.text('Sign out'), findsOneWidget);
          expect(find.text('More'), findsNothing);
          expect(find.text('Referrals'), findsNothing);
        }
      },
    );

    testWidgets(
      'Tablet & Desktop viewports (768px, 1024px, 1440px) render compact NavigationRail with tooltips and trailing actions',
      (tester) async {
        for (final width in [768.0, 1024.0, 1440.0]) {
          tester.view.physicalSize = Size(width, 900);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(() => tester.view.resetPhysicalSize());

          await tester.pumpWidget(const HealthCentreApp());
          await tester.pumpAndSettle();
          await _unlockSeededStation(tester);

          // Drawer and Mobile NavigationBar MUST be absent
          expect(find.byType(Drawer), findsNothing);
          expect(find.byType(NavigationBar), findsNothing);

          // NavigationRail MUST be present and compact
          final railFinder = find.byType(NavigationRail);
          expect(railFinder, findsOneWidget);

          final rail = tester.widget<NavigationRail>(railFinder);
          expect(rail.destinations.length, 3);
          expect(rail.minWidth, 72.0);
          expect(rail.labelType, NavigationRailLabelType.none);

          // Tooltips for accessibility
          expect(find.byTooltip('Home'), findsOneWidget);
          expect(find.byTooltip('Patients'), findsOneWidget);
          expect(find.byTooltip('Services'), findsOneWidget);
          expect(find.byTooltip('More'), findsNothing);
          expect(find.byTooltip('Referrals'), findsNothing);

          // Trailing Settings and Sign out
          expect(find.byTooltip('Facility Settings'), findsOneWidget);
          expect(find.byTooltip('Sign out'), findsOneWidget);
        }
      },
    );

    testWidgets(
      'Services screen provides access to clinical workspaces without obsolete combined entries',
      (tester) async {
        tester.view.physicalSize = const Size(1024, 768);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(const HealthCentreApp());
        await tester.pumpAndSettle();
        await _unlockSeededStation(tester);

        // Activate TB & HIV to verify their display in Services
        await ClinicalLicenceAccess.instance.setGroupActive('healthos_tb', true);
        await ClinicalLicenceAccess.instance.setGroupActive('healthos_hiv', true);

        // Tap Services on rail
        await tester.tap(find.byTooltip('Services'));
        await tester.pumpAndSettle();

        expect(find.text('Services'), findsWidgets);
        expect(find.text('OPD'), findsOneWidget);
        expect(find.text('Maternal Care'), findsOneWidget);
        expect(find.text('TB'), findsOneWidget);
        expect(find.text('HIV'), findsOneWidget);
        expect(find.text('Diagnostics'), findsOneWidget);

        // Obsolete combined entries must NOT exist
        expect(find.text('TB, HTC HIV, Syphilis'), findsNothing);
        expect(find.text('TB & Syphilis Screening'), findsNothing);
      },
    );

    testWidgets(
      'Referrals remains accessible through Services with back navigation returning to Services',
      (tester) async {
        tester.view.physicalSize = const Size(1024, 768);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(const HealthCentreApp());
        await tester.pumpAndSettle();
        await _unlockSeededStation(tester);

        // Tap Services on rail
        await tester.tap(find.byTooltip('Services'));
        await tester.pumpAndSettle();

        // Tap Referrals card under Services
        expect(find.text('Referrals'), findsOneWidget);
        await tester.ensureVisible(find.text('Referrals'));
        await tester.tap(find.text('Referrals'));
        await tester.pumpAndSettle();

        // Verify Referrals screen opened
        expect(find.text('Incoming referrals'), findsOneWidget);
        expect(find.text('CHPS → Health Centre referral coordination'),
            findsOneWidget);

        // Pop/navigate back to Services
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();

        expect(find.text('Services'), findsWidgets);
        final rail = tester.widget<NavigationRail>(find.byType(NavigationRail));
        expect(rail.selectedIndex, 2,
            reason:
                'Services destination must remain highlighted when returning from Referrals');
      },
    );

    testWidgets(
      'Settings screen exposes facility profile, configuration hubs, sandbox, and sign out',
      (tester) async {
        tester.view.physicalSize = const Size(1024, 768);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(const HealthCentreApp());
        await tester.pumpAndSettle();
        await _unlockSeededStation(tester);

        // Tap Facility Settings on rail
        await tester.tap(find.byTooltip('Facility Settings'));
        await tester.pumpAndSettle();

        expect(find.text('Settings & Profile'), findsWidgets);
        expect(find.text('Facility Governance & Tariffs Provisioning'),
            findsOneWidget);
        expect(find.text('User Profile & Workstation Security'),
            findsOneWidget);
        expect(find.text('Data Management'), findsOneWidget);
        expect(find.text('Training & Evaluation Sandbox'), findsOneWidget);

        // Scroll down to reveal Data & Training navigation cards
        for (int i = 0; i < 3; i++) {
          await tester.drag(find.byKey(const ValueKey('hc_settings_list')),
              const Offset(0, -300));
          await tester.pumpAndSettle();
        }
        expect(
            find.byKey(const Key('settings_data_management')), findsOneWidget);
        expect(find.byKey(const Key('settings_training_data')), findsOneWidget);

        // Open Training & Evaluation Sandbox screen
        await tester.tap(find.byKey(const Key('settings_training_data')));
        await tester.pumpAndSettle();

        expect(find.text('TRAINING & EVALUATION SANDBOX'), findsOneWidget);
        expect(find.byKey(const Key('btn_seed_training_data')), findsOneWidget);
        expect(
            find.byKey(const Key('btn_clear_training_data')), findsOneWidget);

        // Return to Settings home
        await tester.pageBack();
        await tester.pumpAndSettle();

        // Sign out via rail
        expect(find.byTooltip('Sign out'), findsOneWidget);
        await tester.tap(find.byTooltip('Sign out'));
        await tester.pumpAndSettle();

        // Session terminated, LoginScreen displayed
        expect(find.byType(LoginScreen), findsOneWidget);
      },
    );
  });
}
