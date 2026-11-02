import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_centre_app/src/core/data/health_centre_local_store.dart';
import 'package:health_centre_app/src/core/data/local_storage_adapter.dart';
import 'package:health_centre_app/src/core/domain/facility.dart';
import 'package:health_centre_app/src/core/security/clinical_licence_access.dart';
import 'package:health_centre_app/src/core/security/signed_licence_verifier.dart';
import 'package:health_centre_app/src/features/auth/presentation/licence_recovery_screen.dart';

VerifiedHealthOsLicence licence({
  String status = 'trial',
  DateTime? expires,
  DateTime? grace,
  String facility = 'facility-test',
}) => VerifiedHealthOsLicence(
      facilityId: facility,
      organisationId: 'organisation-test',
      status: status,
      issuedAt: DateTime.utc(2026, 10, 1),
      expiresAt: expires ?? DateTime.utc(2026, 11, 1),
      graceUntil: grace,
      keyId: 'test-signing-key',
      applications: const {'emr'},
    );

void main() {
  final policy = ClinicalLicenceAccess.instance;
  setUp(() => policy.resetForTesting());
  tearDown(() => policy.resetForTesting());

  test('expired facility trial is read-only; stored patient records survive denied writes', () async {
    policy.configureForTesting(enforce: false);
    LocalStorageAdapter.setItem('health_centre_app_patients', 'original records');
    policy.configureForTesting(
      enforce: true,
      facilityId: 'facility-test',
      verified: licence(),
      now: () => DateTime.utc(2026, 11, 2),
    );
    expect(policy.mode, ClinicalLicenceMode.readOnly);
    expect(() => LocalStorageAdapter.setItem(
          'health_centre_app_patients', 'overwrite'),
        throwsA(isA<ClinicalWriteBlocked>()));
    expect(() => LocalStorageAdapter.removeItem('health_centre_app_patients'),
        throwsA(isA<ClinicalWriteBlocked>()));
    await expectLater(LocalStorageAdapter.clear(),
        throwsA(isA<ClinicalWriteBlocked>()));
    expect(LocalStorageAdapter.getItem('health_centre_app_patients'),
        'original records');
  });

  test('a repository write is rejected BEFORE changing in-memory facility state', () async {
    final store = HealthCentreLocalStore.instance;
    final original = await store.facility.getFacility();
    policy.configureForTesting(
      enforce: true,
      facilityId: 'facility-test',
      verified: licence(),
      now: () => DateTime.utc(2026, 11, 2),
    );
    await expectLater(
      store.facility.saveFacility(Facility(
        id: 'facility-new',
        name: 'Should Not Exist',
        district: 'Synthetic District',
        community: 'Synthetic Town',
        createdAt: DateTime.utc(2026, 11, 2),
      )),
      throwsA(isA<ClinicalWriteBlocked>()),
    );
    expect(await store.facility.getFacility(), same(original));
  });

  test('verified renewal restores write access without clearing previous records', () {
    policy.configureForTesting(
      enforce: true,
      facilityId: 'facility-test',
      verified: licence(),
      now: () => DateTime.utc(2026, 11, 2),
    );
    expect(policy.mode, ClinicalLicenceMode.readOnly);
    policy.acceptVerified(licence(
      status: 'active',
      expires: DateTime.utc(2027, 1, 1),
    ));
    expect(policy.mode, ClinicalLicenceMode.active);
    expect(() => LocalStorageAdapter.setItem(
          'health_centre_app_patients', 'original records'),
        returnsNormally);
  });

  test('clock transition, suspension, wrong facility and unsigned absence fail closed', () {
    var now = DateTime.utc(2026, 10, 30);
    policy.configureForTesting(
      enforce: true,
      facilityId: 'facility-test',
      verified: licence(),
      now: () => now,
    );
    expect(policy.mode, ClinicalLicenceMode.active);
    now = DateTime.utc(2026, 11, 2);
    expect(policy.mode, ClinicalLicenceMode.readOnly);
    policy.acceptVerified(licence(status: 'suspended', expires: DateTime.utc(2027)));
    expect(policy.mode, ClinicalLicenceMode.readOnly);
    expect(() => policy.acceptVerified(licence(facility: 'different-facility')),
        throwsA(isA<ClinicalWriteBlocked>()));
    policy.configureForTesting(
      enforce: true, facilityId: 'facility-test',
      now: () => now,
    );
    expect(policy.mode, ClinicalLicenceMode.readOnly);
  });

  test('only explicitly signed grace dates allow writes after expiry', () {
    policy.configureForTesting(
      enforce: true,
      facilityId: 'facility-test',
      verified: licence(expires: DateTime.utc(2026, 10, 29),
          grace: DateTime.utc(2026, 11, 3)),
      now: () => DateTime.utc(2026, 11, 2),
    );
    expect(policy.mode, ClinicalLicenceMode.active);
    policy.configureForTesting(
      enforce: true, facilityId: 'facility-test',
      verified: licence(expires: DateTime.utc(2026, 10, 29)),
      now: () => DateTime.utc(2026, 11, 2),
    );
    expect(policy.mode, ClinicalLicenceMode.readOnly);
  });

  test('local PIN session keys remain writable in read-only mode', () {
    policy.configureForTesting(enforce: true, facilityId: 'facility-test');
    expect(() => LocalStorageAdapter.setItem(
      'health_centre_app_active_worker', 'worker-1'), returnsNormally);
    expect(() => LocalStorageAdapter.setItem(
      'healthos_signed_licence_v1_facility-test', 'signed-envelope'),
      returnsNormally);
  });

  testWidgets('recovery provides read-only history and explicit renewal action',
      (tester) async {
    policy.configureForTesting(enforce: true, facilityId: 'facility-test');
    await tester.pumpWidget(MaterialApp(
      home: LicenceRecoveryScreen(
        facility: null,
        onActivated: () {},
        onLogout: () {},
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Clinical editing temporarily unavailable'), findsOneWidget);
    expect(find.text('Patient folder history (read-only)'), findsOneWidget);
    expect(find.byKey(const Key('verify_renewed_licence')), findsOneWidget);
    expect(find.text('New Patient'), findsNothing);
    expect(find.text('Save Encounter'), findsNothing);
  });
}
