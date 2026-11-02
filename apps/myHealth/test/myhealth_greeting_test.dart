import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:myhealth/src/presentation/myhealth_home_dashboard.dart';
import 'package:myhealth/src/services/myhealth_local_store.dart';
import 'package:myhealth/src/services/myhealth_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('myHealth Dynamic Personalized Greeting', () {
    testWidgets('Displays dynamic personalized greeting for patient (e.g. Akua)', (tester) async {
      final store = MyHealthLocalStore.inMemory();
      final service = MyHealthService(store: store);

      // Create profile for Akua Mansa
      service.createMasterPatientProfile(
        givenName: 'Akua',
        familyName: 'Mansa',
        phoneNumber: '0244123456',
        pin: '123456',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MyHealthHomeDashboard(
              service: service,
              onOpenRecords: () {},
              onOpenFamily: () {},
              onOpenFacilities: () {},
              onOpenNhis: () {},
              onOpenTracking: () {},
              onOpenProfile: () {},
              onOpenShare: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Check personalized greeting containing Akua
      expect(find.textContaining('Akua'), findsOneWidget);
      // Ensure "Welcome to myHealth" is NOT displayed when patient profile exists
      expect(find.text('Welcome to myHealth'), findsNothing);
      // Ensure avatar displays initial "A"
      expect(find.text('A'), findsOneWidget);
    });

    testWidgets('Displays dynamic personalized greeting for active dependant (e.g. Kofi)', (tester) async {
      final store = MyHealthLocalStore.inMemory();
      final service = MyHealthService(store: store);

      // Create primary profile
      service.createMasterPatientProfile(
        givenName: 'Akua',
        familyName: 'Mansa',
        phoneNumber: '0244123456',
        pin: '123456',
      );

      // Add dependant Kofi
      final result = service.addDependant(
        givenName: 'Kofi',
        familyName: 'Mansa',
        relationship: 'Child',
      );
      expect(result.isSuccess, isTrue);
      service.setActiveSubject(result.valueOrNull!.dependantId.value);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MyHealthHomeDashboard(
              service: service,
              onOpenRecords: () {},
              onOpenFamily: () {},
              onOpenFacilities: () {},
              onOpenNhis: () {},
              onOpenTracking: () {},
              onOpenProfile: () {},
              onOpenShare: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Check greeting displays Kofi in the headline
      expect(
        find.byWidgetPredicate(
          (w) => w is Text && (w.data?.contains('Kofi') ?? false) && (w.style?.fontSize == 24),
        ),
        findsOneWidget,
      );
      // Ensure avatar displays initial "K"
      expect(find.text('K'), findsOneWidget);
    });

    testWidgets('Gracefully falls back to time greeting when profile has no name', (tester) async {
      final store = MyHealthLocalStore.inMemory();
      final service = MyHealthService(store: store);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MyHealthHomeDashboard(
              service: service,
              onOpenRecords: () {},
              onOpenFamily: () {},
              onOpenFacilities: () {},
              onOpenNhis: () {},
              onOpenTracking: () {},
              onOpenProfile: () {},
              onOpenShare: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Person icon shown in avatar
      expect(find.byIcon(Icons.person_outline), findsOneWidget);
      // Ensure "Welcome to myHealth" is not duplicated
      expect(find.text('Welcome to myHealth'), findsNothing);
    });
  });
}
