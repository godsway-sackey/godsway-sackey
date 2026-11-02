import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gs_healthos_core/gs_healthos_core.dart';
import 'package:gs_healthos_onboarding/gs_healthos_onboarding.dart';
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
      'wizard completion shows code, sync and auto-downloads encrypted token file in order',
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
    await tester.pumpWidget(MaterialApp(
        home: FacilityOnboardingWizard(
            facilityTier: FacilityTier.healthCentre, onCompleted: () {})));
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Anloga HC');
    await tester.enterText(fields.at(1), 'Volta');
    await tester.enterText(fields.at(2), 'Anloga');
    await tester.enterText(fields.at(3), 'Anloga Sub-District');
    await tester.enterText(fields.at(4), 'Anloga');
    await tester.ensureVisible(find.text('Continue'));
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    final a = find.byType(TextFormField);
    await tester.enterText(a.at(0), 'Kofi Admin');
    await tester.enterText(a.at(1), 'kofi');
    await tester.enterText(a.at(2), 'a-very-long-password');
    await tester.enterText(a.at(3), 'a-very-long-password');
    await tester.enterText(a.at(4), '654321');
    await tester.ensureVisible(find.text('Create facility'));
    await tester.tap(find.text('Create facility'));
    await tester.pumpAndSettle();
    expect(find.text('Facility ready'), findsOneWidget);
    expect(find.byKey(const Key('facility_code_value')), findsOneWidget);
    expect(find.text('2. Sync details to cloud'), findsOneWidget);
    expect(find.text('3. Encrypted offline token file'), findsOneWidget);
    expect(find.byKey(const Key('download_offline_token')), findsOneWidget);
    expect(writtenContent, isNotNull);
    final decrypted = OfflineTokenFileBundle.decryptFromFileContent(
      writtenContent!,
      recipientDeviceSecret: 'a-very-long-password',
    );
    expect(decrypted.facilityName, 'Anloga HC');
    expect(decrypted.username, 'kofi');
  });
}
