import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_centre_app/gs_healthos_core.dart';
import 'package:health_centre_app/gs_healthos_onboarding.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const admin = StaffMember(
    id: 'a1',
    name: 'Ama Admin',
    username: 'ama',
    pin: '123456',
    professionalRole: 'Facility Administrator',
    permissions: {'facility.admin'},
    isInitialAdmin: true,
  );

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await OnboardingService.instance.init();
    await OnboardingService.instance.completeOnboarding(OnboardingState(
      facility: const OnboardingFacility(
        id: 'fac-ready-1',
        name: 'Ready HC',
        identifier: 'RDY001',
        tier: FacilityTier.healthCentre,
        region: 'Volta',
        district: 'Anloga',
        subdistrict: 'A',
        communityOrTown: 'Anloga',
        contactPhone: '',
        contactEmail: '',
      ),
      initialAdmin: admin,
      enabledServices: ServiceCapabilityCatalog.defaultCapabilitiesFor(
          FacilityTier.healthCentre),
    ));
  });

  test('offline token is issued, persisted and verifiable', () async {
    final token = await OnboardingService.instance.ensureOfflineToken();
    expect(token, isNotNull);
    final parsed = OfflineDeviceTransferToken.parse(token!);
    expect(parsed.facilityId, 'fac-ready-1');
    expect(OnboardingService.instance.offlineToken, token);
    expect(await OnboardingService.instance.ensureOfflineToken(), token);
  });

  test('cloud sync succeeds, then is idempotent', () async {
    final client = MockClient((req) async {
      expect(req.url.path, '/v1/facilities/setup');
      return http.Response(
          jsonEncode({
            'user': {
              'id': 'a1',
              'username': 'ama',
              'facility_id': 'fac-ready-1'
            },
            'facility': {'id': 'fac-ready-1'},
          }),
          201);
    });
    final r =
        await OnboardingService.instance.syncFacilityToCloud(client: client);
    expect(r.status, FacilitySyncStatus.synced);
    expect(OnboardingService.instance.facility!.isCloudRegistered, isTrue);
    final again =
        await OnboardingService.instance.syncFacilityToCloud(client: client);
    expect(again.status, FacilitySyncStatus.alreadyRegistered);
  });

  test('offline sync stays pending without blocking', () async {
    final client =
        MockClient((_) async => throw http.ClientException('no network'));
    final r =
        await OnboardingService.instance.syncFacilityToCloud(client: client);
    expect(r.status, FacilitySyncStatus.pendingOffline);
    expect(OnboardingService.instance.facility!.isCloudRegistered, isFalse);
  });

  testWidgets(
      'wizard creates a usable local facility without cloud or fabricated LAN node',
      (tester) async {
    String? writtenContent;
    tokenFileWriteOverrideForTest =
        ({required filename, required content}) async {
      writtenContent = content;
      return const TokenFileWriteResult(
        TokenFileWriteStatus.saved,
        path: '/synthetic/token.healthos',
        message: 'Saved for test.',
      );
    };
    addTearDown(() => tokenFileWriteOverrideForTest = null);
    tester.view.physicalSize = const Size(900, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);

    bool completed = false;
    await tester.pumpWidget(MaterialApp(
      home: FacilityOnboardingWizard(
        facilityTier: FacilityTier.healthCentre,
        onCompleted: () => completed = true,
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Create a facility'), findsOneWidget);
    expect(find.text('Facility name *'), findsOneWidget);
    expect(find.text('Facility type *'), findsOneWidget);
    expect(find.text('Account password *'), findsNothing);
    expect(find.text('Region *'), findsNothing);

    await tester.enterText(find.byType(TextFormField).first, 'Test Clinic');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(find.text('Local administrator'), findsOneWidget);
    final adminFields = find.byType(TextFormField);
    expect(adminFields, findsNWidgets(3));
    await tester.enterText(adminFields.at(0), 'Demo Admin');
    await tester.enterText(adminFields.at(1), 'demo.admin');
    await tester.enterText(adminFields.at(2), '654321');
    await tester.tap(find.text('Create facility'));
    await tester.pumpAndSettle();

    expect(find.text('Facility ready on this device'), findsOneWidget);
    expect(find.byKey(const Key('facility_code_value')), findsOneWidget);
    expect(find.text('Local setup complete'), findsOneWidget);
    expect(find.text('Local network sharing not connected'), findsOneWidget);
    expect(find.text('Cloud services optional'), findsOneWidget);
    expect(find.byKey(const Key('copy_local_hub_url')), findsNothing);
    expect(find.byKey(const Key('download_offline_token')), findsNothing);
    expect(writtenContent, isNull);
    expect(OnboardingService.instance.facility?.name, 'Test Clinic');
    expect(OnboardingService.instance.facility?.isCloudRegistered, isFalse);
    expect(completed, isFalse);

    await tester.tap(find.text('Open dashboard'));
    await tester.pumpAndSettle();
    expect(completed, isTrue);
  });
}
