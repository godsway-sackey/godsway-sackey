import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gs_healthos_core/gs_healthos_core.dart';
import 'package:gs_healthos_onboarding/gs_healthos_onboarding.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late StaffMember adminWorker;
  late OnboardingFacility facility;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await OnboardingService.instance.init();

    facility = const OnboardingFacility(
      id: 'fac-8k42-m7',
      name: 'Example Health Centre',
      identifier: 'HC-8K42-M7',
      tier: FacilityTier.healthCentre,
      region: 'Greater Accra',
      district: 'Accra Metro',
      subdistrict: 'Osu',
      communityOrTown: 'Osu',
      contactPhone: '0302000000',
      contactEmail: 'facility@healthos.org',
      facilityCode: 'HC-8K42-M7',
      isOnboarded: true,
    );

    adminWorker = const StaffMember(
      id: 'admin-001',
      name: 'Godsway Sackey',
      username: 'godsway',
      pin: '123456',
      professionalRole: 'Facility Administrator',
      permissions: {'*'},
      isActive: true,
      isInitialAdmin: true,
    );

    await OnboardingService.instance.completeOnboarding(OnboardingState(
      facility: facility,
      initialAdmin: adminWorker,
      enabledServices: ServiceCapabilityCatalog.defaultCapabilitiesFor(
          FacilityTier.healthCentre),
    ));
  });

  test('Facility code and share URL are deterministically formatted', () {
    expect(facility.displayFacilityCode, equals('HC-8K42-M7'));
    expect(facility.displayShareUrl,
        contains('https://healthos-api.geesackey.workers.dev/f/fac-8k42-m7'));

    const chpsFac = OnboardingFacility(
      id: 'fac-chps-99',
      name: 'Atorkor CHPS',
      identifier: 'CHPS-9900',
      tier: FacilityTier.chpsCompound,
      region: 'Volta',
      district: 'Anloga',
      subdistrict: 'Atorkor',
      communityOrTown: 'Atorkor',
      contactPhone: '0302000000',
      contactEmail: 'atorkor@healthos.org',
    );
    expect(chpsFac.displayFacilityCode, startsWith('CHPS-'));
  });

  test(
      'Enrolled devices do not seed hardcoded demo devices and support enrolment/revocation',
      () async {
    final devices = OnboardingService.instance.enrolledDevices;
    expect(devices.length, equals(1));
    expect(devices.any((d) => d.displayName == 'Nurse'), isFalse);
    expect(devices.any((d) => d.displayName == 'Midwife'), isFalse);
    expect(devices.first.displayName, contains('Godsway Sackey'));

    await OnboardingService.instance.enrollDevice(
      EnrolledDevice(
        id: 'dev-test-nurse',
        facilityId: facility.id,
        principalId: 'staff-nurse-01',
        displayName: 'Grace Workstation',
        platform: 'Android Tablet',
        roleName: 'Staff Nurse',
        deviceFingerprint: 'FP-GRACE-01',
        enrolledAt: DateTime.now(),
        lastSeenAt: DateTime.now(),
      ),
    );

    final nurseDev = OnboardingService.instance.enrolledDevices
        .firstWhere((d) => d.id == 'dev-test-nurse');
    expect(nurseDev.isRevoked, isFalse);

    await OnboardingService.instance
        .revokeDevice(nurseDev.id, requester: adminWorker);
    final updated = OnboardingService.instance.enrolledDevices
        .firstWhere((d) => d.id == nurseDev.id);
    expect(updated.isRevoked, isTrue);
  });

  test(
      'Admin can create staff accounts offline, generate staff-specific encrypted token bundle, and remove staff',
      () async {
    const newStaff = StaffMember(
      id: 'staff-offline-01',
      name: 'Grace Cudjoe',
      username: 'gcudjoe',
      pin: '654321',
      professionalRole: 'Staff Nurse',
      permissions: {'patient.read', 'patient.write'},
    );

    await OnboardingService.instance
        .addStaffMember(newStaff, requester: adminWorker);
    expect(
      OnboardingService.instance.staff.any((s) => s.username == 'gcudjoe'),
      isTrue,
    );

    final bundle = await OnboardingService.instance.buildOfflineTokenBundle(
      worker: newStaff,
      recipientDeviceSecret: 'synthetic-recipient-secret',
      forceNew: true,
    );
    expect(bundle, isNotNull);
    expect(bundle!.parsedToken.workerUsername, equals('gcudjoe'));
    expect(bundle.parsedToken.workerName, equals('Grace Cudjoe'));
    expect(bundle.parsedToken.workerRole, equals('Staff Nurse'));
    expect(bundle.suggestedFilename, contains('gcudjoe'));

    await OnboardingService.instance
        .removeStaffMember(newStaff.id, requester: adminWorker);
    expect(
      OnboardingService.instance.staff.any((s) => s.username == 'gcudjoe'),
      isFalse,
    );
  });

  test('Staff membership request lifecycle: submit, approve, and reject',
      () async {
    final req = StaffMembershipRequest(
      id: 'req-test-01',
      facilityId: facility.id,
      applicantName: 'Esi Doe',
      username: 'edoe',
      pin: '654321',
      requestedRole: 'Staff Midwife',
      deviceFingerprint: 'FP-ESI-001',
      deviceDisplayName: 'Esi Galaxy Tab',
      requestedAt: DateTime.now(),
    );

    await OnboardingService.instance.submitMembershipRequest(req);
    expect(
        OnboardingService.instance.membershipRequests
            .any((r) => r.id == 'req-test-01'),
        isTrue);

    // Approve request
    final newMember = await OnboardingService.instance
        .approveMembershipRequest('req-test-01', reviewer: adminWorker);
    expect(newMember.name, equals('Esi Doe'));
    expect(newMember.username, equals('edoe'));
    expect(OnboardingService.instance.staff.any((s) => s.username == 'edoe'),
        isTrue);

    // Verifies device was also enrolled
    expect(
        OnboardingService.instance.enrolledDevices
            .any((d) => d.deviceFingerprint == 'FP-ESI-001'),
        isTrue);

    // Submit second request and reject
    final req2 = StaffMembershipRequest(
      id: 'req-test-02',
      facilityId: facility.id,
      applicantName: 'Kofi Bad',
      username: 'kbad',
      pin: '111222',
      requestedRole: 'Pharmacist',
      deviceFingerprint: 'FP-BAD-99',
      deviceDisplayName: 'Unknown Device',
      requestedAt: DateTime.now(),
    );

    await OnboardingService.instance.submitMembershipRequest(req2);
    await OnboardingService.instance
        .rejectMembershipRequest('req-test-02', reviewer: adminWorker);

    final rejected = OnboardingService.instance.membershipRequests
        .firstWhere((r) => r.id == 'req-test-02');
    expect(rejected.isRejected, isTrue);
    expect(OnboardingService.instance.staff.any((s) => s.username == 'kbad'),
        isFalse);
  });

  test('Staff invitation generation and validation', () async {
    final invite = await OnboardingService.instance.createStaffInvitation(
      requester: adminWorker,
      targetRole: 'Community Health Nurse',
    );

    expect(invite.invitationToken, isNotEmpty);
    expect(invite.targetRole, equals('Community Health Nurse'));
    expect(invite.isValid, isTrue);

    final validated =
        OnboardingService.instance.validateInvitation(invite.invitationToken);
    expect(validated, isNotNull);
    expect(validated!.id, equals(invite.id));

    final invalid =
        OnboardingService.instance.validateInvitation('non-existent-token');
    expect(invalid, isNull);
  });

  test('Hybrid online facility registration preserves identity and records',
      () async {
    final initialId = OnboardingService.instance.facility!.id;
    final ok = await OnboardingService.instance
        .registerFacilityOnline(requester: adminWorker);
    expect(ok, isTrue);

    final updatedFac = OnboardingService.instance.facility!;
    expect(updatedFac.id, equals(initialId));
    expect(updatedFac.isCloudRegistered, isTrue);
    expect(updatedFac.cloudUrl,
        contains('https://healthos-api.geesackey.workers.dev'));
  });

  testWidgets(
      'FacilityAdminWorkspace shows profile without simulated hub and creates OIDC invitation',
      (tester) async {
    tester.view.physicalSize = const Size(1200, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FacilityAdminWorkspace(
            currentWorker: adminWorker,
            onCreateOidcStaffInvitation:
                ({required facilityId, required role}) async => {
              'id': 'oidc-invite-1',
              'invitation_token': 'opaque-token-1',
              'invitation_url':
                  'https://healthos.test/pwa/?invitation_token=opaque-token-1',
              'expires_at':
                  DateTime.now().add(const Duration(days: 7)).toIso8601String(),
              'permissions': ['facility.read', 'patient.read'],
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Facility Master Profile'), findsOneWidget);
    expect(find.text('Example Health Centre'), findsWidgets);
    expect(find.text('HC-8K42-M7'), findsWidgets);
    expect(find.text('Facility registered online'), findsNothing);
    expect(find.text('Facility Hub'), findsNothing);
    expect(find.text('Godsway Sackey Hub'), findsNothing);
    expect(find.text('Nurse'), findsNothing);
    expect(find.text('Midwife'), findsNothing);

    await tester.tap(find.textContaining('Staff & Accounts').first);
    await tester.pumpAndSettle();
    // Verify the staff workspace creates a real OIDC invitation through its callback.
    await tester.tap(find.byKey(const Key('btn_invite_staff_tab')));
    await tester.pumpAndSettle();
    expect(find.text('Invite Staff Member'), findsOneWidget);

    await tester.tap(find.byKey(const Key('btn_submit_invite_staff')));
    await tester.pumpAndSettle();
    expect(find.text('Staff Invitation Created'), findsOneWidget);
  });
}
