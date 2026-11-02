import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gs_mpi/gs_mpi.dart';
import 'package:myhealth/main.dart';
import 'package:myhealth/src/services/myhealth_local_store.dart';
import 'package:myhealth/src/services/myhealth_service.dart';
import 'package:gs_ui/gs_ui.dart';

void main() {
  group('myHealth App Smoke & UI Contract Tests', () {
    testWidgets(
      'renders accessible GsBottomNav with 4 destinations matching repo rules',
      (tester) async {
        final store = MyHealthLocalStore.inMemory();
        final service = MyHealthService(store: store);
        service.createMasterPatientProfile(
          givenName: 'Kofi',
          familyName: 'Mensah',
          phoneNumber: '0244123456',
        );

        await tester.pumpWidget(
          MyHealthApp(
            service: service,
            initialAuthenticated: true,
            checkForUpdates: false,
          ),
        );
        await tester.pumpAndSettle();

        // 1. Verify GsBottomNav is present with exactly 4 destinations
        expect(find.byType(GsBottomNav), findsOneWidget);
        expect(find.text('Home'), findsWidgets);
        expect(find.text('Records'), findsOneWidget);
        expect(find.text('Family'), findsOneWidget);
        expect(find.text('More'), findsOneWidget);

        // 2. Navigate across tabs
        await tester.tap(find.text('Records'));
        await tester.pumpAndSettle();
        expect(find.text('Health Records'), findsOneWidget);

        await tester.tap(find.text('Family'));
        await tester.pumpAndSettle();
        expect(find.text('My Family'), findsOneWidget);

        await tester.tap(find.text('More'));
        await tester.pumpAndSettle();
        expect(find.text('More & Settings'), findsOneWidget);

        store.close();
      },
    );

    testWidgets(
      'adapts smoothly at 200% text scaling on narrow mobile screens without overflow',
      (tester) async {
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final store = MyHealthLocalStore.inMemory();
        final service = MyHealthService(store: store);

        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(
              size: Size(360, 640),
              textScaler: TextScaler.linear(2.0),
            ),
            child: MyHealthApp(
              service: service,
              initialAuthenticated: true,
              checkForUpdates: false,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(GsBottomNav), findsOneWidget);
        expect(tester.takeException(), isNull);
        store.close();
      },
    );

    test(
      'PatientRegistrationFields contract aligns myHealth Profile with EMR Patient',
      () {
        const registration = PatientRegistrationFields(
          patientCode: 'ABGA261001AK2',
          fullName: 'Akosua Mensah',
          givenName: 'Akosua',
          familyName: 'Mensah',
          sex: 'Female',
          phoneNumber: '0244123456',
          nhisNumber: '99887766',
          community: 'Adabraka',
          bloodGroup: 'O+',
          allergies: 'Penicillin',
        );

        // Convert to myHealth profile map
        final myHealthMap = registration.toMyHealthMap();
        expect(myHealthMap['givenName'], equals('Akosua'));
        expect(myHealthMap['familyName'], equals('Mensah'));
        expect(myHealthMap['gender'], equals('female'));
        expect(myHealthMap['phoneNumber'], equals('0244123456'));
        expect(myHealthMap['bloodGroup'], equals('O+'));
        expect(myHealthMap['allergies'], equals('Penicillin'));
        expect(myHealthMap['emergencyContact'], isNull);

        // Roundtrip through EMR map
        final emrMap = registration.toEmrMap();
        expect(emrMap['patient_code'], equals('ABGA261001AK2'));
        expect(emrMap['full_name'], equals('Akosua Mensah'));
        expect(emrMap['sex'], equals('Female'));

        // Restore back to contract
        final restored = PatientRegistrationFields.fromEmrMap(emrMap);
        expect(restored.patientCode, equals('ABGA261001AK2'));
        expect(restored.fullName, equals('Akosua Mensah'));
        expect(restored.sex, equals('Female'));
      },
    );
  });
}
