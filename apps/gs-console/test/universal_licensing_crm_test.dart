import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthos_owner_console/main.dart';

void main() {
  testWidgets(
      'GS Console renders 4-tab universal CRM & licensing workspace with Profile theme',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const OwnerConsoleApp(initiallyAuthenticated: true));
    await tester.pumpAndSettle();

    // Verify 4 bottom navigation destinations
    expect(find.text('Overview'), findsOneWidget);
    expect(find.text('Clients'), findsOneWidget);
    expect(find.text('Licenses'), findsOneWidget);
    expect(find.text('Requests'), findsOneWidget);

    // Verify HealthOS Commercial spotlight on Overview
    await tester.scrollUntilVisible(
      find.text('HealthOS Commercial Edition'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('HealthOS Commercial Edition'), findsOneWidget);
    expect(find.text('FOR SALE'), findsWidgets);

    // Navigate to Clients (Tab 2)
    await tester.tap(find.text('Clients'));
    await tester.pumpAndSettle();
    expect(find.text('Clients, Leads & App Deployments'), findsOneWidget);
    expect(
      find.textContaining('St. Raphael Specialist Hospital'),
      findsWidgets,
    );

    // Navigate to Licenses (Tab 3) and generate a 16-digit activation code
    await tester.tap(find.text('Licenses'));
    await tester.pumpAndSettle();
    expect(
      find.text('Instant On-The-Go Activation Code Generator'),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('quick_issue_code_button')));
    await tester.pumpAndSettle();
    expect(find.text('Copy Code'), findsOneWidget);

    // Navigate to Requests (Tab 4)
    await tester.tap(find.text('Requests'));
    await tester.pumpAndSettle();
    expect(
      find.text('License Purchase, Module Activation & Customisation Requests'),
      findsOneWidget,
    );

    // Open Settings from header action
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(
      find.text('GS Console — Settings & Profile Theme'),
      findsOneWidget,
    );
    expect(
      find.text('Profile Studio (Graphite & Silver)'),
      findsOneWidget,
    );
    expect(find.text('Overview'), findsOneWidget);
    expect(find.text('Clients'), findsOneWidget);
    await tester.tap(find.text('Overview').last);
    await tester.pumpAndSettle();
    expect(find.text('GS Console — Settings & Profile Theme'), findsNothing);
  });
}
