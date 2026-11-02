import 'package:flutter_test/flutter_test.dart';
import 'package:health_centre_app/gs_healthos_hts.dart';

void main() {
  group('HTS Monthly Summary Compiler & Print Layout Tests', () {
    test('1. Compiles monthly report across disaggregations correctly', () {
      final now = DateTime.now();
      final episodes = [
        HtsEpisode(
          id: 'ep-01',
          facilityId: 'fac-1',
          patientId: 'pt-1',
          protocolId: 'ghana-hts-algorithm-2022',
          visitDate: now,
          workflowState: 'closed',
          protocolStatus: 'approved_active',
          finalInterpretation: 'HIV_POSITIVE',
          createdBy: 'staff-1',
          createdAt: now,
          counselling: CounsellingRecord(
            informedConsent: true,
            preTestInformationProvided: true,
            dateCounselled: now,
            providerId: 'staff-1',
          ),
          attempts: [
            HtsAssayAttempt(
              id: 'att-1',
              episodeId: 'ep-01',
              position: 'A1',
              result: 'REACTIVE',
              kitName: 'Standard Q',
              kitManufacturer: 'SD Biosensor',
              lotId: 'lot-1',
              specimenType: 'Fingerstick Whole Blood',
              performedBy: 'staff-1',
              performedAt: now,
            ),
          ],
          registerRow: const HtcRegisterRow2025(
            serialNo: 1,
            dateOfVisit: '2026-10-10',
            clientName: 'Patient One',
            registrationNumber: 'REG-001',
            sex: 'Female',
            dateOfBirthOrAge: '24',
            maritalStatus: 'Married',
            entryPoint: 'ANC',
            serviceLocation: 'Facility-based',
            testingPoint: 'ANC',
            testingModality: 'Facility-based',
            clientType: 'Pregnant',
            assay1StandardQ: 'Reactive',
            assay2OraQuick: 'Reactive',
            assay3AbbottBioline: 'Reactive',
            finalTestResult: 'Positive',
            linkedToHivCare: true,
            linkedToPrevention: false,
            serviceProviderName: 'Nurse Mensah',
            organisation: 'GHS',
          ),
        ),
        HtsEpisode(
          id: 'ep-02',
          facilityId: 'fac-1',
          patientId: 'pt-2',
          protocolId: 'ghana-hts-algorithm-2022',
          visitDate: now,
          workflowState: 'closed',
          protocolStatus: 'approved_active',
          finalInterpretation: 'HIV_NEGATIVE',
          createdBy: 'staff-1',
          createdAt: now,
          counselling: CounsellingRecord(
            informedConsent: true,
            preTestInformationProvided: true,
            dateCounselled: now,
            providerId: 'staff-1',
          ),
          attempts: [
            HtsAssayAttempt(
              id: 'att-2',
              episodeId: 'ep-02',
              position: 'A1',
              result: 'NON_REACTIVE',
              kitName: 'Standard Q',
              kitManufacturer: 'SD Biosensor',
              lotId: 'lot-1',
              specimenType: 'Fingerstick Whole Blood',
              performedBy: 'staff-1',
              performedAt: now,
            ),
          ],
          registerRow: const HtcRegisterRow2025(
            serialNo: 2,
            dateOfVisit: '2026-10-10',
            clientName: 'Patient Two',
            registrationNumber: 'REG-002',
            sex: 'Male',
            dateOfBirthOrAge: '22',
            maritalStatus: 'Single',
            entryPoint: 'OPD',
            serviceLocation: 'Facility-based',
            testingPoint: 'OPD',
            testingModality: 'Facility-based',
            clientType: 'General Population',
            assay1StandardQ: 'Non-Reactive',
            finalTestResult: 'Negative',
            linkedToHivCare: false,
            linkedToPrevention: true,
            serviceProviderName: 'Nurse Mensah',
            organisation: 'GHS',
          ),
        ),
      ];

      final report = HtsSummaryCompiler.compile(
        facilityName: 'Kpassa Health Centre',
        subdistrict: 'Kpassa',
        district: 'Nkwanta North',
        region: 'Oti',
        year: now.year,
        month: now.month,
        episodes: episodes,
      );

      expect(report.year, now.year);
      expect(report.month, now.month);
      expect(report.facilityName, 'Kpassa Health Centre');

      // Check age_sex breakdown for 20-24
      final m2024 = report.ageSexMetrics['20-24_Male'];
      expect(m2024, isNotNull);
      expect(m2024!.testedNegative, 1);
      expect(m2024.linkedPrevention, 1);

      final f2024 = report.ageSexMetrics['20-24_Female'];
      expect(f2024, isNotNull);
      expect(f2024!.testedPositive, 1);
      expect(f2024.newlyPositive, 1);
      expect(f2024.linkedHivCare, 1);
    });

    test('2. HTML print layouts generate valid strings', () {
      final registerHtml = HtsPrintTemplates.formatHtcRegisterHtml(
        facilityName: 'Kpassa CHPS Compound',
        period: 'October 2025',
        rows: [],
      );
      expect(registerHtml.contains('GHANA HEALTH SERVICE'), isTrue);
      expect(registerHtml.contains('(HTC) REGISTER'), isTrue);
      expect(registerHtml.contains('Kpassa CHPS Compound'), isTrue);

      final report = HtsMonthlyReport(
        facilityName: 'Kpassa CHPS',
        subdistrict: 'Kpassa',
        district: 'Nkwanta North',
        region: 'Oti',
        year: 2025,
        month: 10,
        ageSexMetrics: {},
        populationMetrics: {},
        testingPointMetrics: {},
        entryPointMetrics: {},
        organisationMetrics: {},
        totalTests: 0,
        totalClientsTested: 0,
        totalPositive: 0,
        totalPreviouslyPositive: 0,
        totalNewlyPositive: 0,
        totalNegative: 0,
        totalLinkedCare: 0,
        totalLinkedPrevention: 0,
        generatedAt: DateTime.now(),
      );
      final summaryHtml =
          HtsPrintTemplates.formatMonthlyReturnsHtml(report: report);
      expect(summaryHtml.contains('NASCP Monthly HIV Returns'), isTrue);
      expect(summaryHtml.contains('Nkwanta North'), isTrue);

      final consumption = const HtsMonthlyConsumption(
        id: 'cons-01',
        facilityId: 'fac-1',
        facilityName: 'Kpassa CHPS',
        year: 2025,
        month: 10,
        reportingWorker: 'Nurse Mensah',
        items: [],
      );
      final logisticsHtml = HtsPrintTemplates.formatMonthlyConsumptionHtml(
          consumption: consumption);
      expect(
          logisticsHtml
              .contains('MONTHLY HIV RAPID TEST KIT CONSUMPTION REGISTER'),
          isTrue);
      expect(logisticsHtml.contains('Nurse Mensah'), isTrue);
    });
  });
}
