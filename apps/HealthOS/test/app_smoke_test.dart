import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_centre_app/src/app.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:health_centre_app/src/core/data/health_centre_local_store.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  testWidgets('fresh HealthOS opens local-first facility choices on narrow phones',
      (tester) async {
    tester.view.physicalSize = const Size(320, 740);
    tester.view.devicePixelRatio = 1;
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
  });
}
