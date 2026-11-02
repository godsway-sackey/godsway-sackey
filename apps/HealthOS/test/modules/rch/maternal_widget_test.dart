import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_centre_app/gs_healthos_rch.dart';

void main() {
  testWidgets(
      'MaternalWorkspace renders tabs, delivery status badge and Form A action',
      (tester) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final meta = const FacilityMetadataSnapshot(
      facilityName: 'Apedwa Health Centre',
      subDistrict: 'Apedwa South',
      district: 'East Akim',
      region: 'Eastern',
      facilityIdentifier: 'fac-apedwa',
      facilityType: 'HEALTH_CENTRE',
    );

    final cap = const FacilityCapabilitySnapshot(
      effectiveDate: '2026-10-01',
      sourceFacilityConfigurationId: 'cap-apedwa-01',
      conductDelivery: true,
      emoncService: 'basic',
    );

    final repo = MemoryRchRecordRepository();

    await tester.pumpWidget(MaterialApp(
      home: MaternalWorkspace(
        facilityMetadata: meta,
        capability: cap,
        currentWorkerId: 'midwife-gladys',
        repository: repo,
      ),
    ));

    // Check title and tabs
    expect(find.text('Maternal Health & Midwifery'), findsOneWidget);
    expect(find.text('Antenatal'), findsOneWidget);
    expect(find.text('Delivery'), findsOneWidget);
    expect(find.text('Postnatal (PNC)'), findsOneWidget);
    expect(find.text('Support & Referrals'), findsOneWidget);
    expect(find.text('Form A Returns'), findsOneWidget);

    // Switch to Delivery tab
    await tester.tap(find.text('Delivery'));
    await tester.pumpAndSettle();

    expect(find.text('Delivery Service Available'), findsOneWidget);
    expect(find.text('Record Maternal Delivery Episode'), findsOneWidget);

    // Switch to Form A Returns tab
    await tester.tap(find.text('Form A Returns'));
    await tester.pumpAndSettle();

    expect(find.text('Compile Form A from Clinical Records'), findsOneWidget);

    // Tap compile
    await tester.tap(find.text('Compile Form A from Clinical Records'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Form A Compiled'), findsOneWidget);
    expect(find.text('View / Print Official Layout'), findsOneWidget);
  });

  testWidgets('RchWorkspaceScreen opens MaternalWorkspace from delivery tile',
      (tester) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(const MaterialApp(
      home: RchWorkspaceScreen(
        authorisedAnc: true,
        authorisedDelivery: true,
      ),
    ));

    await tester.scrollUntilVisible(
      find.text('Delivery, Postnatal (PNC) & Form A'),
      200,
    );
    await tester.pumpAndSettle();

    expect(find.text('Delivery, Postnatal (PNC) & Form A'), findsOneWidget);
    await tester.tap(find.text('Delivery, Postnatal (PNC) & Form A'));
    await tester.pumpAndSettle();

    expect(find.text('Maternal Health & Midwifery'), findsOneWidget);
  });
}
