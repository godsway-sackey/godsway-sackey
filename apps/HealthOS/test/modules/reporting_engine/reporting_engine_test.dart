import 'package:health_centre_app/gs_domain_common.dart';
import 'package:health_centre_app/gs_reporting_engine.dart';
import 'package:test/test.dart';

void main() {
  final now = DateTime.utc(2026, 9, 5, 12, 0, 0);
  final netId = const EntityId('NET-DISTRICT-1');
  final fac1 = const EntityId('FAC-HC-1');
  final fac2 = const EntityId('FAC-CHP-2');
  final user = const EntityId('USER-OFFICER-1');

  final provenance = ProvenanceMetadata(
    sourceFacilityId: fac1.value,
    recordedByUserId: user.value,
    recordedAt: now,
    sourceAppName: 'ClinicOS',
  );

  group('ReportingPackage & IndicatorEngine', () {
    test('calculates completeness and sum metrics accurately', () {
      final pkg1 = ReportingPackage(
        id: const EntityId('PKG-1'),
        facilityId: fac1,
        networkId: netId,
        reportType: 'SCREENING_MONTHLY',
        periodStart: DateTime.utc(2026, 8, 1),
        periodEnd: DateTime.utc(2026, 8, 31),
        values: {'screened_count': 100, 'referred_count': 15},
        submittedAt: now,
        submittedByUserId: user,
        provenance: provenance,
      );

      final pkg2 = ReportingPackage(
        id: const EntityId('PKG-2'),
        facilityId: fac2,
        networkId: netId,
        reportType: 'SCREENING_MONTHLY',
        periodStart: DateTime.utc(2026, 8, 1),
        periodEnd: DateTime.utc(2026, 8, 31),
        values: {'screened_count': 50, 'referred_count': 5},
        submittedAt: now,
        submittedByUserId: user,
        provenance: provenance,
      );

      final submissions = [pkg1, pkg2];

      // Completeness with 2 out of 2 facilities submitted = 100%
      final completenessFull = IndicatorEngine.calculateCompletenessPercentage(
        totalFacilitiesInNetwork: 2,
        submissions: submissions,
      );
      expect(completenessFull, equals(100.0));

      // Completeness with 1 out of 2 submitted = 50%
      final completenessHalf = IndicatorEngine.calculateCompletenessPercentage(
        totalFacilitiesInNetwork: 2,
        submissions: [pkg1],
      );
      expect(completenessHalf, equals(50.0));

      // Sum metrics
      final totalScreened = IndicatorEngine.sumMetric(
        submissions: submissions,
        metricKey: 'screened_count',
      );
      expect(totalScreened, equals(150));

      // Referral rate: (20 / 150) * 100 = 13.333%
      final rate = IndicatorEngine.calculateReferralRate(
        submissions: submissions,
      );
      expect(rate, closeTo(13.33, 0.01));
    });
  });

  group('ClinicOsReportAdapter', () {
    test('successfully parses dg-clinicos-orgsuite-data format', () {
      final clinicosJson = {
        'format': 'dg-clinicos-orgsuite-data',
        'version': '1.0',
        'exportedAt': '2026-09-06T10:15:00.000Z',
        'reportingPeriod': '2026-09',
        'facility': {
          'id': 'FAC-HOHOE-HC',
          'code': 'HHC001',
          'name': 'Hohoe Health Centre',
        },
        'metrics': {
          'registeredPatients': 142,
          'opdAttendance': 98,
          'admissions': 12,
          'malariaCases': 24,
          'ancBookings': 16,
          'stockoutItems': 1,
          'clinicalRecords': 292,
        },
      };

      final result = ClinicOsReportAdapter.parse(
        input: clinicosJson,
        networkId: netId,
      );

      expect(result.isSuccess, isTrue);
      final package = result.valueOrNull!;
      expect(package.facilityId.value, equals('HHC001'));
      expect(package.networkId, equals(netId));
      expect(package.reportType, equals('OPD_MONTHLY'));
      expect(package.values['opd_attendance'], equals(98));
      expect(package.values['malaria_cases'], equals(24));
      expect(package.values['admissions_count'], equals(12));
      expect(package.values['anc_bookings'], equals(16));
      expect(package.values['stockout_items'], equals(1));
      expect(package.values['registered_patients'], equals(142));
      expect(package.values['clinical_records'], equals(292));
      expect(package.provenance.sourceAppName, equals('ClinicOS'));
      expect(package.provenance.sourceFacilityId, equals('HHC001'));
    });

    test('rejects payload with invalid format', () {
      final invalidJson = {'format': 'unknown-format', 'metrics': {}};

      final result = ClinicOsReportAdapter.parse(
        input: invalidJson,
        networkId: netId,
      );

      expect(result.isFailure, isTrue);
      expect(result.errorOrNull, contains('Unsupported report format'));
    });
  });

  test(
    'governed quality and versioned indicator calculations are deterministic',
    () {
      final submission = AggregateReportingSubmission(
        submissionId: 'SUB-QUALITY',
        schemaVersion: 'healthos_manager.reporting/v1',
        organisationId: const EntityId('ORG'),
        networkId: netId,
        facilityId: fac1,
        reportType: 'OPD_MONTHLY',
        facilityPackage: 'health_centre',
        periodStart: DateTime.utc(2026, 8, 1),
        periodEnd: DateTime.utc(2026, 8, 31),
        generatedAt: now,
        sourceRevision: 1,
        domains: const {
          'activity': {'opd_attendance': 100, 'admissions': 12},
        },
        provenance: provenance,
        integrityChecksum: 'sha256:test',
      );
      expect(GovernedReportingEngine.evaluate(submission), isEmpty);
      final definition = const VersionedIndicatorDefinition(
        code: 'OPD',
        version: '1.0.0',
        numeratorVariable: 'opd_attendance',
        period: 'monthly',
        aggregationMethod: 'sum',
      );
      expect(GovernedReportingEngine.calculate(definition, [submission]), 100);
    },
  );
}
