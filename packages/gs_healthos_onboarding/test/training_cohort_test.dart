import 'package:flutter_test/flutter_test.dart';
import 'package:gs_healthos_onboarding/gs_healthos_onboarding.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'training_store_test.dart' show trainingSession;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('deterministic 100-patient training cohort validation and coverage', () async {
    const facilityId = 'fac-chps-001';
    final cohort = buildTrainingCohort(facilityId);

    // Exactly 100 distinct patients
    expect(cohort.patients.length, 100);
    final patientIds = cohort.patients.map((p) => p.id).toSet();
    expect(patientIds.length, 100);

    // Validation passes without error
    expect(() => cohort.validate(), returnsNormally);

    // Correct patient-to-encounter links
    expect(cohort.encounters.isNotEmpty, isTrue);
    final encounterIds = cohort.encounters.map((e) => e.id).toSet();
    expect(encounterIds.length, cohort.encounters.length);
    for (final encounter in cohort.encounters) {
      expect(patientIds.contains(encounter.patientId), isTrue,
          reason: 'Encounter ${encounter.id} links to unknown patient ${encounter.patientId}');
      expect(encounter.facilityId, facilityId);
    }

    // Coverage contains required service types
    final coverage = cohort.coverage;
    expect(coverage['Patients'], 100);
    expect(coverage['Total encounters']! >= 100, isTrue);
    expect(coverage['OPD encounters']! > 0, isTrue);
    expect(coverage['ANC encounters']! > 0, isTrue);
    expect(coverage['Family Planning encounters']! > 0, isTrue);
    expect(coverage['Child Health & Immunisation']! > 0, isTrue);
    expect(coverage['Referrals']! > 0, isTrue);
    expect(coverage['Screening (TB/HTC)']! > 0, isTrue);
    expect(coverage['Appointments']! > 0, isTrue);
  });

  test('persistence, repeated loading idempotency and safe reset preserving real records', () async {
    const facilityId = 'fac-chps-001';
    final initialRealRecords = {
      'production.patients': '[{"id":"real-patient-1","name":"Real Person"}]',
      'production.claims': '[{"claimId":"CLM-999"}]',
      'facility.settings': '{"licensed":true}'
    };
    SharedPreferences.setMockInitialValues(initialRealRecords);
    final prefs = await SharedPreferences.getInstance();
    final session = await trainingSession(prefs, facilityId: facilityId);
    final store = TrainingStore(session: session, preferences: prefs, facilityId: facilityId);

    final cohort = buildTrainingCohort(facilityId);

    // 1. Load dataset
    await store.load(cohort, confirmed: true);
    final loaded1 = store.read();
    expect(loaded1, isNotNull);
    expect(loaded1!.patients.length, 100);

    // 2. Repeat load is idempotent
    await store.load(cohort, confirmed: true);
    final loaded2 = store.read();
    expect(loaded2!.patients.length, 100);
    expect(loaded2.encounters.length, loaded1.encounters.length);

    // 3. Application restart preserves dataset
    final restartedSession = OnboardingService();
    await restartedSession.init(prefs: prefs);
    final reopenedStore = TrainingStore(session: restartedSession, preferences: prefs, facilityId: facilityId);
    final reopenedData = reopenedStore.read();
    expect(reopenedData, isNotNull);
    expect(reopenedData!.patients.length, 100);
    expect(reopenedData.encounters.length, loaded1.encounters.length);

    // 4. Safe reset removes ONLY training data
    await reopenedStore.reset(confirmed: true);
    expect(reopenedStore.read(), isNull);

    // 5. Unrelated production records are preserved untouched
    for (final entry in initialRealRecords.entries) {
      expect(prefs.getString(entry.key), entry.value,
          reason: 'Production key ${entry.key} was modified or deleted!');
    }
  });

  group('Clinical Rules & Scenario Integrity Enforcements', () {
    const facilityId = 'fac-chps-001';
    final cohort = buildTrainingCohort(facilityId);
    final patientMap = {for (final p in cohort.patients) p.id: p};

    test('Vaccine schedule integrity: real GHS intervals, no negative ages, no future dates', () {
      for (final encounter in cohort.encounters) {
        final p = patientMap[encounter.patientId]!;
        expect(p.dateOfBirth, isNotNull);
        final dob = p.dateOfBirth!;

        // No negative ages
        expect(dob.isBefore(encounter.occurredAt) || dob.isAtSameMomentAs(encounter.occurredAt), isTrue,
            reason: 'Patient ${p.id} has negative age at encounter ${encounter.id}');

        // No future dates beyond training year 2026
        expect(encounter.occurredAt.year, 2026);
        expect(encounter.occurredAt.isBefore(DateTime.utc(2027, 1, 1)), isTrue);

        final vaccines = encounter.clinicalData['vaccinesAdministered'] as List?;
        if (vaccines != null && vaccines.isNotEmpty) {
          final ageDays = encounter.occurredAt.difference(dob).inDays;
          final ageWeeks = ageDays ~/ 7;

          for (final v in vaccines) {
            if (v == 'Penta 1' || v == 'OPV 1' || v == 'PCV 1' || v == 'Rota 1') {
              expect(ageWeeks >= 6, isTrue, reason: '$v given before 6 weeks ($ageWeeks weeks)');
            } else if (v == 'Penta 2' || v == 'OPV 2' || v == 'PCV 2' || v == 'Rota 2') {
              expect(ageWeeks >= 10, isTrue, reason: '$v given before 10 weeks ($ageWeeks weeks)');
            } else if (v == 'Penta 3' || v == 'OPV 3' || v == 'PCV 3' || v == 'IPV') {
              expect(ageWeeks >= 14, isTrue, reason: '$v given before 14 weeks ($ageWeeks weeks)');
            } else if (v == 'MR 1' || v == 'Yellow Fever') {
              expect(ageDays >= 270, isTrue, reason: '$v given before 9 months ($ageDays days)');
            } else if (v == 'MR 2' || v == 'Men A') {
              expect(ageDays >= 540, isTrue, reason: '$v given before 18 months ($ageDays days)');
            }
          }
        }
      }
    });

    test('Vitamin A and Deworming timing: age-appropriate start and dosing', () {
      for (final encounter in cohort.encounters) {
        final p = patientMap[encounter.patientId]!;
        final dob = p.dateOfBirth!;
        final ageDays = encounter.occurredAt.difference(dob).inDays;

        final vitA = encounter.clinicalData['vitaminA'] as String?;
        if (vitA != null) {
          // Vitamin A should only be given from 6 months (>= 180 days)
          expect(ageDays >= 180, isTrue, reason: 'Vitamin A given before 6 months ($ageDays days)');
          if (ageDays < 365) {
            expect(vitA.contains('100,000 IU'), isTrue,
                reason: 'Infants 6-11m must receive 100,000 IU blue capsule');
          } else {
            expect(vitA.contains('200,000 IU'), isTrue,
                reason: 'Children 12m+ must receive 200,000 IU red capsule');
          }
        }

        final deworming = encounter.clinicalData['deworming'] as String?;
        if (deworming != null) {
          // Deworming should only be given from 12 months (>= 365 days)
          expect(ageDays >= 365, isTrue, reason: 'Deworming given before 12 months ($ageDays days)');
          if (ageDays < 730) {
            expect(deworming.contains('200mg'), isTrue,
                reason: 'Children 12-23m must receive 200mg albendazole');
          } else {
            expect(deworming.contains('400mg'), isTrue,
                reason: 'Children 24m+ must receive 400mg albendazole');
          }
        }
      }
    });

    test('Gestational age, parity, and gravida coherence: valid bounds and schedule', () {
      for (final encounter in cohort.encounters) {
        if (encounter.clinicalData['serviceType'] == 'ANC') {
          final gestWeeks = encounter.clinicalData['gestationalWeeks'] as int?;
          expect(gestWeeks, isNotNull);
          // Gestational age must never exceed 42 weeks
          expect(gestWeeks! <= 42 && gestWeeks >= 6, isTrue,
              reason: 'Impossible gestational age: $gestWeeks weeks');

          final visit = encounter.clinicalData['ancVisitNumber'] as int?;
          expect(visit, isNotNull);
          expect(visit! >= 1 && visit <= 8, isTrue,
              reason: 'Invalid ANC visit number: $visit');

          final gravida = encounter.clinicalData['gravida'] as int?;
          final parity = encounter.clinicalData['parity'] as int?;
          if (gravida != null && parity != null) {
            expect(gravida >= parity + 1, isTrue,
                reason: 'Gravida ($gravida) must be greater than parity ($parity) during pregnancy');
          }

          final iptpSp = encounter.clinicalData['iptpSpDose'] as String?;
          if (iptpSp != null) {
            expect(gestWeeks >= 16, isTrue,
                reason: 'IPTp-SP must only be administered at or after 16 weeks gestation');
          }
        }
      }
    });

    test('Medication dosage coherence: paediatric vs adult dosing', () {
      for (final encounter in cohort.encounters) {
        if (encounter.clinicalData['serviceType'] == 'OPD') {
          final medicines = encounter.clinicalData['medicinesDispensed'] as List?;
          final isPaediatric = encounter.clinicalData['isPaediatric'] as bool? ?? false;

          if (medicines != null) {
            final medStr = medicines.join(' ');
            if (medStr.contains('Artemether-Lumefantrine')) {
              if (isPaediatric) {
                expect(medStr.contains('6 tabs') || medStr.contains('dispersible'), isTrue,
                    reason: 'Paediatric malaria must use paediatric/dispersible dosing');
              } else {
                expect(medStr.contains('24 tabs'), isTrue,
                    reason: 'Adult malaria must use standard 24-tablet Artemether-Lumefantrine course');
              }
            }
            if (medStr.contains('Paracetamol')) {
              if (isPaediatric) {
                expect(medStr.contains('syrup'), isTrue,
                    reason: 'Young paediatric patient must receive paracetamol syrup');
              } else {
                expect(medStr.contains('500mg'), isTrue,
                    reason: 'Adult patient must receive paracetamol 500mg tablets');
              }
            }
          }
        }
      }
    });

    test('Diagnosis coding: aligned with valid GHS ICD-10 OPD categories', () {
      const validGhsIcd10 = {'B54', 'J06.9', 'A09', 'I10', 'M25.5', 'D64.9', 'L98.9'};
      for (final encounter in cohort.encounters) {
        if (encounter.clinicalData['serviceType'] == 'OPD') {
          final icd10 = encounter.clinicalData['icd10'] as String?;
          if (icd10 != null) {
            expect(validGhsIcd10.contains(icd10), isTrue,
                reason: 'Unknown or non-standard ICD-10 code: $icd10');
          }
        }
      }
    });
  });
}
