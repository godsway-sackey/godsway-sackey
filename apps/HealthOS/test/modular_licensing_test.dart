import 'package:flutter_test/flutter_test.dart';
import 'package:health_centre_app/src/core/security/clinical_licence_access.dart';
import 'package:health_centre_app/src/core/security/signed_licence_verifier.dart';

VerifiedHealthOsLicence signedFacilityGrant({
  String facilityId = 'test-fac-01',
  List<String> premium = const ['healthos_nhis'],
}) => VerifiedHealthOsLicence(
  facilityId: facilityId,
  organisationId: 'test-org',
  status: 'active',
  issuedAt: DateTime.utc(2026, 10, 1),
  expiresAt: DateTime.utc(2027, 1, 1),
  graceUntil: null,
  keyId: 'test-trusted-signing-key',
  applications: const {'emr'},
  entitlements: {'premium_modules': premium},
);

void main() {
  final policy = ClinicalLicenceAccess.instance;
  setUp(policy.resetForTesting);
  tearDown(policy.resetForTesting);

  group('Commercial licence security regression', () {
    test('free core works without any commercial grant; unknown and paid modules fail closed', () {
      policy.configureForTesting(enforce: true, facilityId: 'test-fac-01');
      expect(policy.isGroupActive('healthos_core_free'), isTrue);
      for (final module in healthOsModuleGroups.where((group) => !group.isCoreFree)) {
        expect(policy.isGroupActive(module.id), isFalse, reason: module.id);
      }
      expect(policy.isGroupActive('future_feature_not_in_catalog'), isFalse);
      expect(policy.canAccessRegister('Master Patient Index Register'), isTrue);
      expect(policy.canAccessReport('Facility Attendance Summary'), isTrue);
    });

    test('a correctly formatted but unissued activation code cannot mint rights', () async {
      policy.configureForTesting(enforce: true, facilityId: 'test-fac-01');
      await expectLater(
        policy.redeemActivationCode('ABCD-EFGH-IJKL-MNOP', targetGroupId: 'healthos_nhis'),
        throwsStateError,
      );
      await expectLater(
        policy.redeemActivationCode('HO8K-92M4-PL7Q-33WX'),
        throwsStateError,
      );
      expect(policy.isGroupActive('healthos_nhis'), isFalse);
      expect(policy.activationHistory, isEmpty);
      await expectLater(
        policy.redeemActivationCode('TOO-SHORT'),
        throwsFormatException,
      );
    });

    test('local writeable group flags cannot grant a commercial module', () async {
      policy.configureForTesting(enforce: true, facilityId: 'test-fac-01');
      await expectLater(
        policy.setGroupActive('healthos_nhis', true),
        throwsStateError,
      );
      expect(policy.isGroupActive('healthos_nhis'), isFalse);
      await policy.setGroupActive('healthos_nhis', false);
      expect(policy.isGroupActive('healthos_nhis'), isFalse);
    });

    test('verified, unexpired matching-facility grant unlocks only signed module', () {
      policy.configureForTesting(
        enforce: true,
        facilityId: 'test-fac-01',
        verified: signedFacilityGrant(),
        now: () => DateTime.utc(2026, 11, 3),
      );
      expect(policy.isGroupActive('healthos_nhis'), isTrue);
      expect(policy.isGroupActive('healthos_tb'), isFalse);
      expect(policy.isGroupActive('healthos_analytics'), isFalse);
      expect(policy.isGroupActive('future_feature_not_in_catalog'), isFalse);
    });

    test('wrong facility, expired or suspended grant cannot unlock a module', () {
      policy.configureForTesting(
        enforce: true,
        facilityId: 'test-fac-01',
        verified: signedFacilityGrant(facilityId: 'another-facility'),
        now: () => DateTime.utc(2026, 11, 3),
      );
      expect(policy.isGroupActive('healthos_nhis'), isFalse);

      policy.configureForTesting(
        enforce: true,
        facilityId: 'test-fac-01',
        verified: signedFacilityGrant(),
        now: () => DateTime.utc(2028, 1, 1),
      );
      expect(policy.isGroupActive('healthos_nhis'), isFalse);
    });

    test('commercial modules stay locked even in unenforced evaluation builds', () {
      policy.configureForTesting(
        enforce: false, facilityId: 'test-fac-01',
      );
      expect(policy.mode, ClinicalLicenceMode.pilot);
      expect(policy.isGroupActive('healthos_core_free'), isTrue);
      expect(policy.isGroupActive('healthos_nhis'), isFalse);
      expect(policy.isGroupActive('healthos_analytics'), isFalse);
    });
  });
}
