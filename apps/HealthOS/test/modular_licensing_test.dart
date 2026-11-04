import 'package:flutter_test/flutter_test.dart';
import 'package:health_centre_app/src/core/security/clinical_licence_access.dart';

void main() {
  final policy = ClinicalLicenceAccess.instance;

  setUp(() {
    policy.resetForTesting();
  });

  tearDown(() {
    policy.resetForTesting();
  });

  group('Modular Clinical Licensing & Free Registers/Reports Tests', () {
    test('Core Facility Suite is always free and active by default', () {
      policy.configureForTesting(enforce: true, facilityId: 'test-fac-01');
      expect(policy.isGroupActive('healthos_core_free'), isTrue);
      expect(policy.canAccessRegister('Master Patient Index Register'), isTrue);
      expect(policy.canAccessRegister('Appointments & Queue Register'), isTrue);
      expect(policy.canAccessRegister('Referrals Coordination Register'), isTrue);
      expect(policy.canAccessReport('Facility Attendance Summary'), isTrue);
    });

    test('Core clinical groups remain free while specialist groups require activation', () {
      policy.configureForTesting(enforce: true, facilityId: 'test-fac-01');
      // Current clinical policy keeps basic OPD, maternal care, child health,
      // community services and source reports freely available.
      expect(policy.isGroupActive('healthos_opd'), isTrue);
      expect(policy.isGroupActive('healthos_maternal'), isTrue);
      expect(policy.isGroupActive('healthos_child'), isTrue);
      expect(policy.isGroupActive('healthos_community'), isTrue);
      expect(policy.isGroupActive('healthos_analytics'), isTrue);
      expect(policy.canAccessRegister('Standard OPD Register'), isTrue);
      expect(policy.canAccessReport('DHIMS2 OPD Morbidity Report'), isTrue);

      // Test the actual paid module gates, not the obsolete all-paid policy.
      expect(policy.isGroupActive('healthos_hiv'), isFalse);
      expect(policy.isGroupActive('healthos_health_promotion'), isFalse);
      expect(policy.isGroupActive('healthos_tb'), isFalse);
      expect(policy.isGroupActive('healthos_nhis'), isFalse);
      expect(policy.canAccessRegister('Standard TB Screening Register'), isFalse);
      expect(policy.canAccessReport('Monthly HTS Statutory Returns'), isFalse);
    });

    test('Redeeming 16-digit NHIS code unlocks NHIS group, claims register and reports', () async {
      policy.configureForTesting(enforce: true, facilityId: 'test-fac-01');
      expect(policy.isGroupActive('healthos_nhis'), isFalse);

      final success = await policy.redeemActivationCode('HO8K-92M4-PL7Q-33WX');
      expect(success, isTrue);

      expect(policy.isGroupActive('healthos_nhis'), isTrue);
      expect(policy.canAccessRegister('NHIS Claims & Revenue Register'), isTrue);
      expect(policy.canAccessReport('Monthly Claims Reconciliation Report'), isTrue);
      expect(policy.canAccessReport('Co-payment Audit Statement'), isTrue);

      // Other unactivated groups remain locked
      expect(policy.isGroupActive('healthos_tb'), isFalse);
    });

    test('Redeeming full commercial suite code unlocks all 8 clinical groups', () async {
      policy.configureForTesting(enforce: true, facilityId: 'test-fac-01');

      final success = await policy.redeemActivationCode('HO4N-77B2-KC9T-51ZR');
      expect(success, isTrue);

      for (final group in healthOsModuleGroups) {
        expect(policy.isGroupActive(group.id), isTrue, reason: '${group.id} should be active');
      }

      expect(policy.canAccessRegister('Standard OPD Register'), isTrue);
      expect(policy.canAccessRegister('Maternal ANC Register'), isTrue);
      expect(policy.canAccessRegister('Child Health & Immunization Register'), isTrue);
      expect(policy.canAccessRegister('Standard HTS Register'), isTrue);
      expect(policy.canAccessRegister('Standard TB Screening Register'), isTrue);
      expect(policy.canAccessReport('Monthly Midwives Returns (Form A)'), isTrue);
      expect(policy.canAccessReport('Monthly CWC Returns'), isTrue);
      expect(policy.canAccessReport('Facility Executive Intelligence Dashboard'), isTrue);
    });

    test('Invalid activation code length throws FormatException', () async {
      policy.configureForTesting(enforce: true, facilityId: 'test-fac-01');
      expect(
        () => policy.redeemActivationCode('HO-SHORT'),
        throwsA(isA<FormatException>()),
      );
    });
  });
}
