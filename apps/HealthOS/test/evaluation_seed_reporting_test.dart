import 'package:flutter_test/flutter_test.dart';
import 'package:health_centre_app/src/core/data/health_centre_local_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group(
      'Health Centre 100-Patient All-Module Store Seeding & Reporting Verification',
      () {
    late HealthCentreLocalStore store;

    setUp(() async {
      store = HealthCentreLocalStore.instance;
      await store.seedEvaluationData();
    });

    test(
        '100-patient all-module seed populates operational store with non-zero counts',
        () async {
      final counts = store.getEvaluationCounts();

      expect(counts['patients'], 100);
      expect(counts['encounters'], greaterThanOrEqualTo(30));
      expect(counts['diagnosticOrders'], greaterThanOrEqualTo(4));
      expect(counts['diagnosticResults'], greaterThanOrEqualTo(4));
      expect(counts['pregnancies'], greaterThanOrEqualTo(20));
      expect(counts['ancVisits'], greaterThanOrEqualTo(24));
      expect(counts['deliveries'], greaterThanOrEqualTo(3));
      expect(counts['pncVisits'], greaterThanOrEqualTo(4));
      expect(counts['childRecords'], greaterThanOrEqualTo(20));
      expect(counts['vaccineDoses'], greaterThanOrEqualTo(32));
      expect(counts['fpRecords'], greaterThanOrEqualTo(15));
      expect(counts['tbScreenings'], greaterThanOrEqualTo(15));
      expect(counts['htcRecords'], greaterThanOrEqualTo(15));
      expect(counts['syphilisTests'], greaterThanOrEqualTo(8));
      expect(counts['referrals'], greaterThanOrEqualTo(10));
      expect(counts['appointments'], greaterThanOrEqualTo(10));
      expect(counts['stockItems'], greaterThanOrEqualTo(18));
      expect(counts['stockBatches'], greaterThanOrEqualTo(12));
      expect(counts['claimDrafts'], greaterThanOrEqualTo(15));

      // Patients list in store must have exactly 100 patients
      final patients = await store.patients.getPatients();
      expect(patients.length, 100);
      expect(patients.first.id, 'p-001');
      expect(patients.last.id, 'p-100');
    });

    test(
        'GHS OPD Morbidity & Attendance Monthly Report compiles non-zero metrics for 2026-10',
        () async {
      final opdReport =
          await store.reports.generateOpdReport('2026-10', 'w-pa-1');

      expect(opdReport.period, '2026-10');
      expect(opdReport.fields, isNotEmpty);

      final totalOpd = opdReport.fields
          .firstWhere((f) => f.key == 'OPD_TOTAL_ATTENDANCE')
          .value as int;
      final insured = opdReport.fields
          .firstWhere((f) => f.key == 'OPD_INSURED_ATTENDANCE')
          .value as int;
      final malaria = opdReport.fields
          .firstWhere((f) => f.key == 'MORB_MALARIA_UNCOMPLICATED')
          .value as int;
      final urti =
          opdReport.fields.firstWhere((f) => f.key == 'MORB_URTI').value as int;
      final diarrhoea = opdReport.fields
          .firstWhere((f) => f.key == 'MORB_DIARRHOEA')
          .value as int;
      final referrals = opdReport.fields
          .firstWhere((f) => f.key == 'OPD_TOTAL_REFERRALS_OUT')
          .value as int;

      expect(totalOpd, greaterThanOrEqualTo(30));
      expect(insured, greaterThan(0));
      expect(malaria, greaterThan(0));
      expect(urti, greaterThan(0));
      expect(diarrhoea, greaterThan(0));
      expect(referrals, greaterThan(0));
    });

    test(
        'Maternal Health Returns (Form A) compiles non-zero ANC and PNC metrics for 2026-10',
        () async {
      final maternalReport =
          await store.reports.generateMaternalReport('2026-10', 'w-pa-1');

      expect(maternalReport.period, '2026-10');
      expect(maternalReport.fields, isNotEmpty);

      final ancRegistrants = maternalReport.fields
          .firstWhere((f) => f.key == 'ANC_REGISTRANTS_TOTAL')
          .value as int;
      final pncVisits = maternalReport.fields
          .firstWhere((f) => f.key == 'PNC_EARLY_VISITS_48H')
          .value as int;

      expect(ancRegistrants, greaterThan(0));
      expect(pncVisits, greaterThan(0));
    });

    test(
        'EPI Immunisation Report compiles non-zero vaccine dose counts for 2026-10',
        () async {
      final epiReport =
          await store.reports.generateEpiReport('2026-10', 'w-pa-1');

      expect(epiReport.period, '2026-10');
      expect(epiReport.fields, isNotEmpty);

      final bcgDoses =
          epiReport.fields.firstWhere((f) => f.key == 'EPI_BCG').value as int;
      final penta1Doses = epiReport.fields
          .firstWhere((f) => f.key == 'EPI_PENTA1')
          .value as int;

      expect(bcgDoses, greaterThan(0));
      expect(penta1Doses, greaterThan(0));
    });

    test(
        'nutrition and child-health return keeps unsupported growth measures blank',
        () async {
      final report = await store.reports.generateNutritionReport(
        '2026-10',
        'w-pa-1',
      );

      expect(report.formCode, 'GHS-NCH-M01');
      expect(
        report.fields.any(
          (field) => field.key == 'NUT_ATTENDANCE_0_11_MALE',
        ),
        isTrue,
      );
      expect(report.unmappedGaps.single, contains('weight-for-length/height'));
    });

    test(
        'Family Planning Returns (Form B) compiles non-zero acceptor metrics for 2026-10',
        () async {
      final fpReport =
          await store.reports.generateFpReport('2026-10', 'w-pa-1');

      expect(fpReport.period, '2026-10');
      expect(fpReport.fields, isNotEmpty);

      final newAcceptors = fpReport.fields
          .firstWhere((f) => f.key == 'FP_NEW_ACCEPTORS')
          .value as int;
      final continuing = fpReport.fields
          .firstWhere((f) => f.key == 'FP_CONTINUING_USERS')
          .value as int;
      expect(newAcceptors, greaterThan(0));
      expect(continuing, greaterThan(0));
    });

    test(
        'NMCP malaria return uses completed OPD records and zero-fills unmapped stock',
        () async {
      final report =
          await store.reports.generateMalariaReport('2026-10', 'w-pa-1');

      int valueOf(String key) =>
          report.fields.firstWhere((field) => field.key == key).value as int;
      expect(report.formCode, 'GHS-NMCP-M01');
      expect(valueOf('NMCP_RDT_TESTED_FIVE_PLUS'), greaterThan(0));
      expect(valueOf('NMCP_RDT_POSITIVE_FIVE_PLUS'), greaterThan(0));
      expect(valueOf('NMCP_OPD_ACT_TREATED_FIVE_PLUS'), greaterThan(0));
      expect(
        report.fields
            .firstWhere((field) => field.key == 'NMCP_STOCK_AL_4_8_OPENING')
            .value,
        0,
      );
    });

    test('NTD monthly return populates every designed numeric field', () async {
      final report = await store.reports.generateNtdReport('2026-10', 'w-pa-1');

      expect(report.formCode, 'GHS-NTD-M01');
      expect(report.fields, isNotEmpty);
      expect(report.fields.every((field) => field.value is int), isTrue);
    });

    test(
        'Diagnostics order and result repository preserves Level B1 investigation records',
        () async {
      final orders = await store.diagnostics.getOrders();
      final results = await store.diagnostics.getResults();

      expect(orders.length, greaterThanOrEqualTo(4));
      expect(results.length, greaterThanOrEqualTo(4));

      // Verify hemoglobin and malaria order records exist
      expect(
          orders.any((o) => o.tests.any((t) =>
              t.shortLabel.contains('Hb') ||
              t.display.contains('Haemoglobin'))),
          isTrue);
      expect(
          results.any((r) =>
              r.isVerified ||
              (r.verifiedBy != null && r.verifiedBy!.isNotEmpty)),
          isTrue);
    });

    test('clearAll cleans all operational records without errors', () async {
      await store.clearAll();
      final counts = store.getEvaluationCounts();

      expect(counts['patients'], 0);
      expect(counts['encounters'], 0);
      expect(counts['diagnosticOrders'], 0);
      expect(counts['diagnosticResults'], 0);
      expect(counts['pregnancies'], 0);
      expect(counts['ancVisits'], 0);
      expect(counts['vaccineDoses'], 0);
      expect(counts['fpRecords'], 0);
    });
  });
}
