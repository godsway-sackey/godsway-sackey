import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_centre_app/gs_healthos_core.dart';
import 'package:health_centre_app/gs_healthos_onboarding.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late OnboardingService service;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    service = OnboardingService();
    await service.init();
  });

  test('Fresh installation starts in not-onboarded state', () {
    expect(service.isOnboarded, false);
    expect(service.facility, isNull);
    expect(service.activeWorker, isNull);
  });

  test('legacy online password is never persisted or exposed', () async {
    await service.setAdminCloudPassword('legacy-secret');
    expect(service.adminCloudPassword, isNull);

    final restarted = OnboardingService();
    await restarted.init();
    expect(restarted.adminCloudPassword, isNull);
  });

  test(
      'Complete onboarding provisions facility, admin, and persists configuration',
      () async {
    const facility = OnboardingFacility(
      id: 'chps-vr-ator-001',
      name: 'Atorkor CHPS Compound',
      identifier: 'CHPS-VR-ATOR-001',
      tier: FacilityTier.chpsCompound,
      region: 'Volta',
      district: 'Anloga',
      subdistrict: 'Anyanui',
      communityOrTown: 'Atorkor Central',
      contactPhone: '0244123456',
      contactEmail: 'atorkor@ghs.gov.gh',
      catchmentPopulation: 4850,
      catchmentCommunities: ['Atorkor Central', 'Dzita'],
    );

    final admin = StaffMember(
      id: 'admin-1',
      name: 'Victoria Mensah (In-charge)',
      username: 'vmensah',
      pin: '123456',
      professionalRole: StandardRoles.facilityAdmin,
      permissions:
          StandardRoles.defaultPermissionsFor(StandardRoles.facilityAdmin),
      isInitialAdmin: true,
    );

    final nurse = StaffMember(
      id: 'nurse-1',
      name: 'Kofi Mensah',
      username: 'kmensah',
      pin: '123456',
      professionalRole: StandardRoles.staffNurse,
      permissions:
          StandardRoles.defaultPermissionsFor(StandardRoles.staffNurse),
    );

    final state = OnboardingState(
      facility: facility,
      enabledServices: {
        ServiceCapability.opd,
        ServiceCapability.anc,
        ServiceCapability.familyPlanning,
        ServiceCapability.immunisation,
        ServiceCapability.communityOutreach,
      },
      initialAdmin: admin,
      staffMembers: [nurse],
      nhisConfig: const FacilityNhisConfig(
        hiCode: 'HI-VR-CHPS-081',
        accreditationStatus: 'verified',
        claimsClassification: 'Level A (CHPS)',
      ),
      hefraConfig: const FacilityHefraConfig(
        licenceNumber: 'HEFRA-VR-CHPS-902',
        isVerified: true,
        deliveryAuthorised: false, // Delivery not authorised
      ),
      softwareLicence: const SoftwareLicenceConfig(
        status: 'active',
        edition: 'HealthOS Frontline CHPS Edition',
      ),
    );

    await service.completeOnboarding(state);

    expect(service.isOnboarded, true);
    expect(service.facility?.name, 'Atorkor CHPS Compound');
    expect(service.facility?.identifier, 'CHPS-VR-ATOR-001');
    expect(service.staff.length, 2);
    expect(service.activeWorker?.username, 'vmensah');
    expect(service.activeWorker?.isAdmin, true);

    // Re-instantiate from storage to test restart persistence
    final newService = OnboardingService();
    await newService.init();

    expect(newService.isOnboarded, true);
    expect(newService.facility?.name, 'Atorkor CHPS Compound');
    expect(newService.staff.length, 2);
    expect(newService.nhisConfig.hiCode, 'HI-VR-CHPS-081');
    expect(newService.nhisConfig.accreditationStatus, 'verified');
    expect(newService.softwareLicence.status, 'active');
  });

  test(
      'Admin creates a nurse account, and nurse cannot access admin functions or elevate permissions',
      () async {
    final admin = StaffMember(
      id: 'admin-1',
      name: 'Victoria Mensah',
      username: 'vmensah',
      pin: '123456',
      professionalRole: StandardRoles.facilityAdmin,
      permissions:
          StandardRoles.defaultPermissionsFor(StandardRoles.facilityAdmin),
      isInitialAdmin: true,
    );

    final state = OnboardingState(
      facility: const OnboardingFacility(
        id: 'hc-vr-any-002',
        name: 'Anyanui Health Centre',
        identifier: 'HC-VR-ANY-002',
        tier: FacilityTier.healthCentre,
        region: 'Volta',
        district: 'Anloga',
        subdistrict: 'Anyanui',
        communityOrTown: 'Anyanui Town',
        contactPhone: '0244123456',
        contactEmail: 'anyanui@ghs.gov.gh',
      ),
      initialAdmin: admin,
      staffMembers: const [],
    );
    await service.completeOnboarding(state);

    // Admin creates nurse
    final newNurse = StaffMember(
      id: 'nurse-2',
      name: 'Akua Osei',
      username: 'aosei',
      pin: '654321',
      professionalRole: StandardRoles.staffNurse,
      permissions:
          StandardRoles.defaultPermissionsFor(StandardRoles.staffNurse),
    );

    final createdNurse =
        await service.addStaffMember(newNurse, requester: admin);
    expect(createdNurse.username, 'aosei');
    expect(service.staff.length, 2);

    // Nurse attempts to add another staff member -> FAILS
    final rogueMember = const StaffMember(
      id: 'rogue-1',
      name: 'Rogue Admin',
      username: 'rogue',
      pin: '111111',
      professionalRole: StandardRoles.facilityAdmin,
      permissions: {'*'},
    );

    expect(
      () => service.addStaffMember(rogueMember, requester: createdNurse),
      throwsA(isA<Exception>()),
    );

    // Nurse attempts to update services -> FAILS
    expect(
      () => service.updateFacilityServices({ServiceCapability.delivery},
          requester: createdNurse),
      throwsA(isA<Exception>()),
    );
  });

  test('Delivery is available to every active workstation user', () async {
    final midwife = StaffMember(
      id: 'midwife-1',
      name: 'Mercy Doku (Midwife)',
      username: 'mdoku',
      pin: '123456',
      professionalRole: StandardRoles.midwife,
      permissions: StandardRoles.defaultPermissionsFor(StandardRoles.midwife),
    );

    final nurse = StaffMember(
      id: 'nurse-1',
      name: 'Kofi Mensah',
      username: 'kmensah',
      pin: '123456',
      professionalRole: StandardRoles.staffNurse,
      permissions:
          StandardRoles.defaultPermissionsFor(StandardRoles.staffNurse),
    );

    final admin = StaffMember(
      id: 'admin-1',
      name: 'Admin',
      username: 'admin',
      pin: '123456',
      professionalRole: StandardRoles.facilityAdmin,
      permissions:
          StandardRoles.defaultPermissionsFor(StandardRoles.facilityAdmin),
      isInitialAdmin: true,
    );

    // Facility service metadata is not a runtime gate.
    final state1 = OnboardingState(
      facility: const OnboardingFacility(
        id: 'fac-1',
        name: 'CHPS 1',
        identifier: 'CHPS-1',
        tier: FacilityTier.chpsCompound,
        region: 'Volta',
        district: 'Anloga',
        subdistrict: 'Anyanui',
        communityOrTown: 'Town',
        contactPhone: '',
        contactEmail: '',
      ),
      initialAdmin: admin,
      enabledServices: {ServiceCapability.opd, ServiceCapability.anc},
      hefraConfig:
          const FacilityHefraConfig(isVerified: true, deliveryAuthorised: true),
    );
    await service.completeOnboarding(state1);

    expect(service.canRecordDelivery(midwife), true);

    // HeFRA metadata is not a runtime delivery gate.
    await service.updateFacilityServices(
      {ServiceCapability.opd, ServiceCapability.delivery},
      requester: admin,
    );
    await service.updateHefraConfig(
      const FacilityHefraConfig(isVerified: true, deliveryAuthorised: false),
      requester: admin,
    );
    expect(service.canRecordDelivery(midwife), true);

    // Active staff can document delivery while this rollout policy is active.
    await service.updateHefraConfig(
      const FacilityHefraConfig(isVerified: true, deliveryAuthorised: true),
      requester: admin,
    );
    expect(service.canRecordDelivery(nurse), true);

    // Midwife access remains available when facility metadata changes.
    expect(service.canRecordDelivery(midwife),
        true); // Midwife CAN record delivery
  });

  group('7-Day Field Testing & Remote Licence Renewal Tests', () {
    test('Onboarding defaults to 7 days operational testing window', () async {
      final admin = StaffMember(
        id: 'admin-1',
        name: 'Victoria Mensah',
        username: 'vmensah',
        pin: '123456',
        professionalRole: StandardRoles.facilityAdmin,
        permissions:
            StandardRoles.defaultPermissionsFor(StandardRoles.facilityAdmin),
        isInitialAdmin: true,
      );

      final state = OnboardingState(
        facility: const OnboardingFacility(
          id: 'hc-vr-testing-01',
          name: 'Nkwanta Health Centre',
          identifier: 'HC-VR-NKW-01',
          tier: FacilityTier.healthCentre,
          region: 'Oti',
          district: 'Nkwanta South',
          subdistrict: 'Nkwanta Central',
          communityOrTown: 'Nkwanta',
          contactPhone: '0244112233',
          contactEmail: 'nkwanta@healthos.gh',
        ),
        initialAdmin: admin,
        enabledServices: {ServiceCapability.opd},
        // softwareLicence not explicitly specified or default
        softwareLicence: const SoftwareLicenceConfig(),
      );

      await service.completeOnboarding(state);

      expect(service.softwareLicence.status, 'active');
      expect(service.softwareLicence.daysRemaining, 7);
      expect(service.softwareLicence.isExpired, false);
      expect(service.softwareLicence.edition,
          contains('7-Day Operational Window'));
    });

    test('Facility can renew licence remotely via valid key', () async {
      final admin = StaffMember(
        id: 'admin-1',
        name: 'Victoria Mensah',
        username: 'vmensah',
        pin: '123456',
        professionalRole: StandardRoles.facilityAdmin,
        permissions:
            StandardRoles.defaultPermissionsFor(StandardRoles.facilityAdmin),
        isInitialAdmin: true,
      );

      final state = OnboardingState(
        facility: const OnboardingFacility(
          id: 'hc-vr-testing-02',
          name: 'Kpassa Clinic',
          identifier: 'HC-VR-KPAS-02',
          tier: FacilityTier.healthCentre,
          region: 'Oti',
          district: 'Nkwanta North',
          subdistrict: 'Kpassa',
          communityOrTown: 'Kpassa',
          contactPhone: '0244112233',
          contactEmail: 'kpassa@healthos.gh',
        ),
        initialAdmin: admin,
        enabledServices: {ServiceCapability.opd},
      );
      await service.completeOnboarding(state);

      // Invalid key rejected
      final bad = await service.renewSoftwareLicence(renewalKey: 'INVALID-KEY');
      expect(bad, false);

      // Valid remote key accepted and sets seven days.
      final ok = await service.renewSoftwareLicence(
        renewalKey: 'HEALTHOS-LIC-OTI-2026-7D',
        days: 7,
      );
      expect(ok, true);
      expect(
          service.softwareLicence.activeRenewalKey, 'HEALTHOS-LIC-OTI-2026-7D');
      expect(service.softwareLicence.daysRemaining, 7);
      expect(service.softwareLicence.isExpired, false);
    });

    test('Facility can sync and renew licence remotely from central server',
        () async {
      final admin = StaffMember(
        id: 'admin-1',
        name: 'Victoria Mensah',
        username: 'vmensah',
        pin: '123456',
        professionalRole: StandardRoles.facilityAdmin,
        permissions:
            StandardRoles.defaultPermissionsFor(StandardRoles.facilityAdmin),
        isInitialAdmin: true,
      );

      final state = OnboardingState(
        facility: const OnboardingFacility(
          id: 'hc-vr-remote-01',
          name: 'Remote Health Centre',
          identifier: 'HC-VR-REM-01',
          tier: FacilityTier.healthCentre,
          region: 'Volta',
          district: 'Anloga',
          subdistrict: 'Anyanui',
          communityOrTown: 'Anyanui',
          contactPhone: '0244112233',
          contactEmail: 'remote@healthos.gh',
        ),
        initialAdmin: admin,
        enabledServices: {ServiceCapability.opd},
      );
      await service.completeOnboarding(state);

      // Create a mock client returning renewed license data from the cloud
      final mockClient = MockClient((request) async {
        if (request.url.path.contains('/v1/facilities/HC-VR-REM-01/licence')) {
          final extendedDate = DateTime.now().add(const Duration(days: 6));
          final expStr =
              '${extendedDate.year.toString().padLeft(4, '0')}-${extendedDate.month.toString().padLeft(2, '0')}-${extendedDate.day.toString().padLeft(2, '0')}';
          return http.Response(
            jsonEncode({
              'status': 'active',
              'expires_at': expStr,
              'edition': 'HealthOS Field Testing Edition (Remote Renewal)',
              'active_renewal_key': 'HEALTHOS-REMOTE-PUSH-7D',
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        return http.Response('Not found', 404);
      });

      final synced = await service.syncRemoteLicence(
        cloudUrl: 'https://test-cloud.healthos.gh',
        client: mockClient,
      );

      expect(synced, true);
      expect(service.softwareLicence.status, 'active');
      expect(
          service.softwareLicence.activeRenewalKey, 'HEALTHOS-REMOTE-PUSH-7D');
      expect(service.softwareLicence.edition, contains('Remote Renewal'));
      expect(service.softwareLicence.daysRemaining, 7);
      expect(service.softwareLicence.lastCloudSyncAt, isNotNull);
    });
  });
}
