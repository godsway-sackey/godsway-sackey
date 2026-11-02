import 'package:flutter_test/flutter_test.dart';
import 'package:health_centre_app/src/features/opd/domain/encounter.dart';
import 'package:health_centre_app/src/features/registers_reports/domain/opd_dhims2.dart';

Encounter encounter({
  required String id,
  String principalStatus = 'NEW',
  String classification = 'NEW',
  String direction = 'NONE',
  String outcome = 'COMPLETED',
  List<AdditionalDiagnosis> additional = const [],
  DateTime? completedAt,
}) =>
    Encounter(
      id: id,
      patientId: 'patient-1',
      startedAt: completedAt ?? DateTime(2026, 10, 10, 9),
      completedAt: completedAt ?? DateTime(2026, 10, 10, 10),
      workerId: 'worker-1',
      chiefComplaint: 'Test complaint',
      assessment: 'Test assessment',
      diagnosis: 'Uncomplicated malaria',
      icd10Code: 'B54',
      principalDiagnosisStatus: principalStatus,
      caseClassification: classification,
      additionalDiagnoses: additional,
      treatment: 'Test plan',
      outcome: outcome,
      referralDirection: direction,
    );

void main() {
  group('OPD morbidity clinical counting', () {
    test('counts new principal and every distinct new additional diagnosis',
        () {
      final entry = encounter(
        id: 'mixed',
        additional: const [
          AdditionalDiagnosis(
            diagnosis: 'Hypertension',
            icd10Code: 'I10',
            status: 'NEW',
          ),
          AdditionalDiagnosis(
            diagnosis: 'Hypertension',
            icd10Code: 'I10',
            status: 'NEW',
          ),
          AdditionalDiagnosis(
            diagnosis: 'Diabetes',
            icd10Code: 'E11.9',
            status: 'PREVIOUSLY_KNOWN',
          ),
        ],
      );

      expect(
        OpdDhims2Reports.morbidityConditions(entry),
        unorderedEquals(['Uncomplicated Malaria suspected', 'Hypertension']),
      );
      expect(OpdDhims2Reports.isReattendance(entry), isTrue);
    });

    test('keeps old principal out of new morbidity but counts new additional',
        () {
      final entry = encounter(
        id: 'old-and-new',
        principalStatus: 'OLD',
        classification: 'RE_ATTENDANCE',
        direction: 'INBOUND',
        additional: const [
          AdditionalDiagnosis(
            diagnosis: 'Hypertension',
            icd10Code: 'I10',
            status: 'NEW',
          ),
        ],
      );

      expect(OpdDhims2Reports.morbidityConditions(entry), ['Hypertension']);
      expect(OpdDhims2Reports.isReattendance(entry), isTrue);
      expect(OpdDhims2Reports.isInboundReferral(entry), isTrue);
    });

    test('outbound referral never erases a new diagnosis or becomes received',
        () {
      final entry = encounter(
        id: 'referred-out',
        direction: 'OUTBOUND',
        outcome: 'REFERRED',
      );

      expect(
        OpdDhims2Reports.morbidityConditions(entry),
        ['Uncomplicated Malaria suspected'],
      );
      expect(OpdDhims2Reports.isInboundReferral(entry), isFalse);
    });

    test('uses one latest source event per encounter ID and reporting month',
        () {
      final october = DateTime(2026, 10, 31, 10);
      final entries = [
        encounter(id: 'same', completedAt: DateTime(2026, 10, 2, 10)),
        encounter(id: 'same', completedAt: october),
        encounter(id: 'next-month', completedAt: DateTime(2026, 11, 1, 10)),
      ];

      final result =
          OpdDhims2Reports.completedInMonth(entries, DateTime(2026, 10));
      expect(result, hasLength(1));
      expect(result.single.completedAt, october);
    });
  });
}
