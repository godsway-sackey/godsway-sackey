import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_centre_app/src/app.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:health_centre_app/src/core/data/health_centre_local_store.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  testWidgets('fresh HealthOS opens local-first facility choices on mobile',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(const HealthCentreApp());
    await tester.pumpAndSettle();
    expect(find.text('HealthOS'), findsWidgets);
    expect(find.byKey(const Key('first_launch_setup_facility_button')),
        findsOneWidget);
    expect(find.byKey(const Key('first_launch_join_facility_button')),
        findsOneWidget);
    expect(find.text('Sign in to your HealthOS account'), findsNothing);
    expect(
        await HealthCentreLocalStore.instance.patients.getPatients(), isEmpty);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.byType(NavigationRail), findsNothing);
  });

  testWidgets('fresh HealthOS opens local-first facility choices on wide screen',
      (tester) async {
    tester.view.physicalSize = const Size(1024, 768);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(const HealthCentreApp());
    await tester.pumpAndSettle();
    expect(find.text('HealthOS'), findsWidgets);
    expect(find.byKey(const Key('first_launch_setup_facility_button')),
        findsOneWidget);
    expect(find.byKey(const Key('first_launch_join_facility_button')),
        findsOneWidget);
    expect(find.text('Sign in to your HealthOS account'), findsNothing);
    expect(
        await HealthCentreLocalStore.instance.patients.getPatients(), isEmpty);
    expect(find.byType(NavigationRail), findsNothing);
    expect(find.byType(NavigationBar), findsNothing);
  });
}
