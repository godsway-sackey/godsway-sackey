import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_centre_app/src/shared/widgets/responsive_scaffold.dart';

void main() {
  Widget scaffoldUnderTest({required VoidCallback onLogout}) => MaterialApp(
        home: LogoutActionScope(
          onLogout: onLogout,
          child: ResponsiveScaffold(
            title: 'Workspace',
            activeWorkspace: HealthCentreWorkspace.opd,
            onWorkspaceSelected: (_) {},
            body: const SizedBox.expand(),
          ),
        ),
      );

  testWidgets('inherits Sign out on a wide workspace route', (tester) async {
    tester.view.physicalSize = const Size(1024, 768);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    var didLogout = false;

    await tester
        .pumpWidget(scaffoldUnderTest(onLogout: () => didLogout = true));

    expect(find.byType(NavigationRail), findsOneWidget);
    await tester.tap(find.byTooltip('Sign out'));
    expect(didLogout, isTrue);
  });

  testWidgets('shows Sign out in narrow mobile navigation', (tester) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    var didLogout = false;

    await tester
        .pumpWidget(scaffoldUnderTest(onLogout: () => didLogout = true));

    final navigationBar =
        tester.widget<NavigationBar>(find.byType(NavigationBar));
    expect(navigationBar.destinations.length, 5);
    expect(find.byKey(const Key('healthos_clinical_navigation')),
        findsOneWidget);
    expect(find.text('Sign out'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.logout_outlined));
    expect(didLogout, isTrue);
  });
}
