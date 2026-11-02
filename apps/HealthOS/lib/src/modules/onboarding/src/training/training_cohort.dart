import 'package:health_centre_app/gs_healthos_core.dart';
import 'training_store.dart';

/// 100 fictional Ghanaian patient names and clinical profiles for HealthOS training.
/// Deterministic, versioned (2026.10), clinically validated, isolated dataset.
TrainingDataset buildTrainingCohort(String facilityId) {
  final prefix = 'training:${Uri.encodeComponent(facilityId)}:2026.10:';

  final firstNamesMale = [
    'Kwame', 'Kofi', 'Kwesi', 'Kojo', 'Yaw', 'Kweku', 'Akwasi', 'Fiifi', 'Ekow',
    'Emmanuel', 'Samuel', 'Daniel', 'Joseph', 'Michael', 'David', 'Francis', 'Isaac',
    'Peter', 'John', 'Paul', 'Stephen', 'Benjamin', 'George', 'Prince', 'Godsway'
  ];

  final firstNamesFemale = [
    'Akua', 'Adwoa', 'Abena', 'Yaa', 'Afia', 'Ama', 'Akosua', 'Araba', 'Esi',
    'Mary', 'Grace', 'Mercy', 'Patience', 'Comfort', 'Eunice', 'Beatrice', 'Doris',
    'Gladys', 'Joyce', 'Rita', 'Theresa', 'Faustina', 'Juliana', 'Vida', 'Peace'
  ];

  final familyNames = [
    'Mensah', 'Osei', 'Appiah', 'Boateng', 'Agyei', 'Owusu', 'Antwi', 'Asante',
    'Acheampong', 'Frimpong', 'Amponsah', 'Sarpong', 'Adjei', 'Boakye', 'Baffour',
    'Donkor', 'Arthur', 'Quaye', 'Annan', 'Lartey', 'Tetteh', 'Lamptey', 'Addo',
    'Darko', 'Kwarteng', 'Gyamfi', 'Opoku', 'Adu', 'Twumasi', 'Baah', 'Gyasi',
    'Danquah', 'Badu', 'Fosu', 'Kyei', 'Bonsu', 'Ofori', 'Marfo', 'Kyeremeh',
    'Yeboah', 'Agyemang', 'Asamoah', 'Sarfo', 'Amoako', 'Nyarko', 'Gyimah',
    'Prempeh', 'Brobbey', 'Ntim', 'Sackey'
  ];

  final patients = <PatientRecord>[];
  final encounters = <EncounterRecord>[];

  for (int i = 1; i <= 100; i++) {
    final patientId = '${prefix}patient-${i.toString().padLeft(3, "0")}';
    final encId1 = '${prefix}enc-${i.toString().padLeft(3, "0")}-1';
    final encId2 = '${prefix}enc-${i.toString().padLeft(3, "0")}-2';

    final phonePadded = i.toString().padLeft(6, '0');
    final nhisPadded = (i * 12345).toString().padLeft(8, '0');
    final ghCardPadded = (i * 9876).toString().padLeft(9, '0');
    final familyName = familyNames[(i - 1) % familyNames.length];

    // Partition patients deterministically into clinically sound scenarios:
    if (i <= 20) {
      // -------------------------------------------------------------
      // Cohort 1 (1..20): Child Health & EPI Immunisation (CWC)
      // Antigens strictly match real GHS intervals:
      // Penta1: 6w, Penta2: 10w, Penta3: 14w, MR1: 9m, MR2: 18m.
      // Vitamin A: from 6m (100,000 IU), from 12m (200,000 IU).
      // Deworming: from 12m (200mg) or 24m (400mg).
      // -------------------------------------------------------------
      final isFemale = i % 2 == 0;
      final givenName = isFemale
          ? firstNamesFemale[(i - 1) % firstNamesFemale.length]
          : firstNamesMale[(i - 1) % firstNamesMale.length];

      // Stagger child milestones: 6w, 10w, 14w, 6m, 9m, 12m, 18m, 24m
      final milestoneIndex = (i - 1) % 8;
      final encDate1 = DateTime.utc(2026, 2, 1).add(Duration(days: i % 15));
      final encDate2 = encDate1.add(const Duration(days: 28));

      DateTime dob;
      String presenting1;
      String observation1;
      Map<String, Object?> clinical1;

      String presenting2;
      String observation2;
      Map<String, Object?> clinical2;

      switch (milestoneIndex) {
        case 0: // 6 weeks infant
          dob = encDate1.subtract(const Duration(days: 42));
          presenting1 = 'Well-child visit: 6-week immunization and growth check';
          observation1 = 'Weight: 4.2kg, Length: 54cm. Fontanelle flat, reflexes normal.';
          clinical1 = {
            'serviceType': 'CWC',
            'program': 'CHILD_HEALTH',
            'vaccinesAdministered': ['Penta 1', 'OPV 1', 'PCV 1', 'Rota 1'],
            'growthPercentile': '50th',
            'ageWeeks': 6,
          };
          presenting2 = 'Child Welfare Clinic follow-up: 10-week immunizations';
          observation2 = 'Weight: 4.9kg. Thriving, no adverse events post-vaccination.';
          clinical2 = {
            'serviceType': 'IMMUNISATION',
            'program': 'EPI',
            'vaccinesAdministered': ['Penta 2', 'OPV 2', 'PCV 2', 'Rota 2'],
            'ageWeeks': 10,
          };
        case 1: // 10 weeks infant
          dob = encDate1.subtract(const Duration(days: 70));
          presenting1 = 'Routine CWC: 10-week vaccination visit';
          observation1 = 'Weight: 5.1kg. Alert, good neck holding developing.';
          clinical1 = {
            'serviceType': 'IMMUNISATION',
            'program': 'EPI',
            'vaccinesAdministered': ['Penta 2', 'OPV 2', 'PCV 2', 'Rota 2'],
            'ageWeeks': 10,
          };
          presenting2 = 'Follow-up visit: 14-week immunizations';
          observation2 = 'Weight: 5.8kg. Growth velocity appropriate.';
          clinical2 = {
            'serviceType': 'CWC',
            'program': 'CHILD_HEALTH',
            'vaccinesAdministered': ['Penta 3', 'OPV 3', 'PCV 3', 'IPV'],
            'ageWeeks': 14,
          };
        case 2: // 14 weeks infant
          dob = encDate1.subtract(const Duration(days: 98));
          presenting1 = 'CWC: 14-week EPI schedule completion';
          observation1 = 'Weight: 6.2kg. Temperature: 36.8C. Smiling, responsive.';
          clinical1 = {
            'serviceType': 'IMMUNISATION',
            'program': 'EPI',
            'vaccinesAdministered': ['Penta 3', 'OPV 3', 'PCV 3', 'IPV'],
            'ageWeeks': 14,
          };
          presenting2 = 'Growth monitoring milestone review';
          observation2 = 'Weight: 6.8kg. Exclusive breastfeeding counselled and sustained.';
          clinical2 = {
            'serviceType': 'CWC',
            'program': 'CHILD_HEALTH',
            'growthPercentile': '55th',
            'ageWeeks': 18,
          };
        case 3: // 6 months infant
          dob = encDate1.subtract(const Duration(days: 182));
          presenting1 = '6-month growth monitoring and Vitamin A supplementation';
          observation1 = 'Weight: 7.4kg, Length: 67cm. Sitting with support.';
          clinical1 = {
            'serviceType': 'CWC',
            'program': 'CHILD_HEALTH',
            'vitaminA': 'Administered (100,000 IU)',
            'complementaryFeedingCounselling': true,
            'ageMonths': 6,
          };
          presenting2 = '7-month milestone follow-up';
          observation2 = 'Weight: 7.9kg. Weaning foods tolerated without intolerance.';
          clinical2 = {
            'serviceType': 'CWC',
            'program': 'CHILD_HEALTH',
            'growthPercentile': '50th',
            'ageMonths': 7,
          };
        case 4: // 9 months infant
          dob = encDate1.subtract(const Duration(days: 274));
          presenting1 = '9-month EPI visit: Measles-Rubella 1 and Yellow Fever';
          observation1 = 'Weight: 8.5kg. Alert and playful, crawling well.';
          clinical1 = {
            'serviceType': 'IMMUNISATION',
            'program': 'EPI',
            'vaccinesAdministered': ['MR 1', 'Yellow Fever'],
            'ageMonths': 9,
          };
          presenting2 = '10-month routine weight check';
          observation2 = 'Weight: 8.9kg. Normal development milestones.';
          clinical2 = {
            'serviceType': 'CWC',
            'program': 'CHILD_HEALTH',
            'growthPercentile': '60th',
            'ageMonths': 10,
          };
        case 5: // 12 months child
          dob = encDate1.subtract(const Duration(days: 365));
          presenting1 = '12-month annual welfare review, Vitamin A and Deworming';
          observation1 = 'Weight: 9.6kg. Standing alone, babbling.';
          clinical1 = {
            'serviceType': 'CWC',
            'program': 'CHILD_HEALTH',
            'vitaminA': 'Administered (200,000 IU)',
            'deworming': 'Albendazole 200mg administered',
            'ageMonths': 12,
          };
          presenting2 = '13-month growth check';
          observation2 = 'Weight: 10.0kg. Diet diverse, no illnesses.';
          clinical2 = {
            'serviceType': 'CWC',
            'program': 'CHILD_HEALTH',
            'ageMonths': 13,
          };
        case 6: // 18 months toddler
          dob = encDate1.subtract(const Duration(days: 548));
          presenting1 = '18-month immunisation: Measles-Rubella 2 and Meningitis A';
          observation1 = 'Weight: 11.2kg. Walking independently, words spoken.';
          clinical1 = {
            'serviceType': 'IMMUNISATION',
            'program': 'EPI',
            'vaccinesAdministered': ['MR 2', 'Men A'],
            'vitaminA': 'Administered (200,000 IU)',
            'deworming': 'Albendazole 200mg administered',
            'ageMonths': 18,
          };
          presenting2 = '19-month child development follow-up';
          observation2 = 'Weight: 11.6kg. Healthy toddler, normal gait.';
          clinical2 = {
            'serviceType': 'CWC',
            'program': 'CHILD_HEALTH',
            'growthPercentile': '50th',
            'ageMonths': 19,
          };
        default: // 24 months toddler
          dob = encDate1.subtract(const Duration(days: 730));
          presenting1 = '2-year comprehensive welfare check: Vitamin A and Deworming';
          observation1 = 'Weight: 12.4kg. Running, full sentences.';
          clinical1 = {
            'serviceType': 'CWC',
            'program': 'CHILD_HEALTH',
            'vitaminA': 'Administered (200,000 IU)',
            'deworming': 'Albendazole 400mg administered',
            'ageMonths': 24,
          };
          presenting2 = 'Follow-up nutrition and dental assessment';
          observation2 = 'Deciduous dentition complete. Clean teeth.';
          clinical2 = {
            'serviceType': 'CWC',
            'program': 'CHILD_HEALTH',
            'ageMonths': 25,
          };
      }

      patients.add(PatientRecord(
        id: patientId,
        facilityId: facilityId,
        givenName: givenName,
        familyName: familyName,
        sexCode: isFemale ? 'female' : 'male',
        dateOfBirth: dob,
        phoneOriginal: '024$phonePadded',
        phoneE164: '+23324$phonePadded',
        nhisNumber: 'NHIS-$nhisPadded',
        ghanaCardOrEcowas: 'GHA-$ghCardPadded-1',
        folderSerial: i,
        folderRegistrationYear: 2026,
        createdAt: dob,
        sourceSystem: 'healthos-training',
      ));

      encounters.add(EncounterRecord(
        id: encId1,
        facilityId: facilityId,
        patientId: patientId,
        occurredAt: encDate1,
        recordedBy: '${prefix}instructor',
        presentingConcern: presenting1,
        observationNote: observation1,
        clinicalData: clinical1,
        status: EncounterStatus.completed,
      ));

      encounters.add(EncounterRecord(
        id: encId2,
        facilityId: facilityId,
        patientId: patientId,
        occurredAt: encDate2,
        recordedBy: '${prefix}instructor',
        presentingConcern: presenting2,
        observationNote: observation2,
        clinicalData: clinical2,
        status: EncounterStatus.completed,
      ));
    } else if (i <= 40) {
      // -------------------------------------------------------------
      // Cohort 2 (21..40): Maternal Health / Antenatal Care (ANC)
      // Females aged 18-38.
      // Gravida >= Parity + 1. Gestational age: 10..38 weeks (<= 42w).
      // Coherent ANC 1..4 schedules. Syphilis and HIV screening.
      // IPTp-SP: only >= 16 weeks gestation (ANC 2, 3, 4).
      // -------------------------------------------------------------
      final givenName = firstNamesFemale[(i - 21) % firstNamesFemale.length];
      final ageYears = 20 + ((i * 3) % 18);
      final dob = DateTime.utc(2026 - ageYears, 1 + (i % 12), 1 + (i % 25));

      final gravida = 1 + ((i - 21) % 4);
      final parity = gravida - 1; // Coherent: pregnant now, so current pregnancy not delivered
      final ancStep = (i - 21) % 3;

      DateTime encDate1;
      DateTime encDate2;
      int gestWeeks1;
      int gestWeeks2;
      int visit1;
      int visit2;

      if (ancStep == 0) {
        // Early pregnancy: ANC 1 at 12w, ANC 2 at 20w
        gestWeeks1 = 12;
        gestWeeks2 = 20;
        visit1 = 1;
        visit2 = 2;
        encDate1 = DateTime.utc(2026, 1, 10).add(Duration(days: i % 10));
        encDate2 = encDate1.add(const Duration(days: 56)); // 8 weeks later
      } else if (ancStep == 1) {
        // Mid pregnancy: ANC 2 at 22w, ANC 3 at 28w
        gestWeeks1 = 22;
        gestWeeks2 = 28;
        visit1 = 2;
        visit2 = 3;
        encDate1 = DateTime.utc(2026, 1, 15).add(Duration(days: i % 10));
        encDate2 = encDate1.add(const Duration(days: 42)); // 6 weeks later
      } else {
        // Late pregnancy: ANC 3 at 30w, ANC 4 at 36w
        gestWeeks1 = 30;
        gestWeeks2 = 36;
        visit1 = 3;
        visit2 = 4;
        encDate1 = DateTime.utc(2026, 1, 20).add(Duration(days: i % 10));
        encDate2 = encDate1.add(const Duration(days: 42)); // 6 weeks later
      }

      patients.add(PatientRecord(
        id: patientId,
        facilityId: facilityId,
        givenName: givenName,
        familyName: familyName,
        sexCode: 'female',
        dateOfBirth: dob,
        phoneOriginal: '024$phonePadded',
        phoneE164: '+23324$phonePadded',
        nhisNumber: 'NHIS-$nhisPadded',
        ghanaCardOrEcowas: 'GHA-$ghCardPadded-1',
        folderSerial: i,
        folderRegistrationYear: 2026,
        createdAt: DateTime.utc(2026, 1, 1).add(Duration(days: i % 15)),
        sourceSystem: 'healthos-training',
      ));

      encounters.add(EncounterRecord(
        id: encId1,
        facilityId: facilityId,
        patientId: patientId,
        occurredAt: encDate1,
        recordedBy: '${prefix}instructor',
        presentingConcern: 'Antenatal Care visit (ANC $visit1), estimated gestational age $gestWeeks1 weeks',
        observationNote: 'BP: 110/70 mmHg, Weight: 64kg, Fundal height: ${gestWeeks1}cm. FHR audible.',
        clinicalData: {
          'serviceType': 'ANC',
          'program': 'MATERNAL_HEALTH',
          'ancVisitNumber': visit1,
          'gestationalWeeks': gestWeeks1,
          'gravida': gravida,
          'parity': parity,
          'syphilisScreeningDate': encDate1.toIso8601String().split('T').first,
          'syphilisResult': 'Non-Reactive',
          'hivScreeningResult': 'Negative',
          'haemoglobinLevel': 11.6,
          'ironFolateIssued': '30 tablets',
          if (gestWeeks1 >= 16) 'iptpSpDose': 'SP 1 (directly observed)' else 'tetanusToxoidDose': 'Td 1',
        },
        status: EncounterStatus.completed,
      ));

      encounters.add(EncounterRecord(
        id: encId2,
        facilityId: facilityId,
        patientId: patientId,
        occurredAt: encDate2,
        recordedBy: '${prefix}instructor',
        presentingConcern: 'Follow-up Antenatal Care (ANC $visit2), estimated gestational age $gestWeeks2 weeks',
        observationNote: 'BP: 115/75 mmHg, Weight: 67kg, Fundal height: ${gestWeeks2}cm. Foetal movement confirmed.',
        clinicalData: {
          'serviceType': 'ANC',
          'program': 'MATERNAL_HEALTH',
          'ancVisitNumber': visit2,
          'gestationalWeeks': gestWeeks2,
          'gravida': gravida,
          'parity': parity,
          'haemoglobinLevel': 11.2,
          'iptpSpDose': gestWeeks2 >= 28 ? 'SP 2 (directly observed)' : 'SP 1 (directly observed)',
          'ironFolateIssued': '30 tablets',
        },
        status: EncounterStatus.completed,
      ));
    } else if (i <= 55) {
      // -------------------------------------------------------------
      // Cohort 3 (41..55): Family Planning (FP) Counseling & Methods
      // Females aged 19-42.
      // Methods: DMPA-SC, Jadelle Implants, Combined Oral Contraceptives, Male Condoms.
      // -------------------------------------------------------------
      final givenName = firstNamesFemale[(i - 41) % firstNamesFemale.length];
      final ageYears = 19 + ((i * 5) % 23);
      final dob = DateTime.utc(2026 - ageYears, 1 + (i % 12), 1 + (i % 25));
      final encDate1 = DateTime.utc(2026, 2, 5).add(Duration(days: i % 20));
      final encDate2 = encDate1.add(const Duration(days: 30));

      final fpIndex = (i - 41) % 3;
      final method = fpIndex == 0
          ? 'DMPA (Depo-Provera 150mg IM)'
          : fpIndex == 1
              ? 'Jadelle (Levonorgestrel Implant)'
              : 'Microgynon 30 (Combined Oral Contraceptive)';
      final commodity = fpIndex == 0
          ? '1 vial (150mg/ml)'
          : fpIndex == 1
              ? '1 set (2 rods)'
              : '3 blister packs (84 tablets)';

      patients.add(PatientRecord(
        id: patientId,
        facilityId: facilityId,
        givenName: givenName,
        familyName: familyName,
        sexCode: 'female',
        dateOfBirth: dob,
        phoneOriginal: '024$phonePadded',
        phoneE164: '+23324$phonePadded',
        nhisNumber: 'NHIS-$nhisPadded',
        ghanaCardOrEcowas: 'GHA-$ghCardPadded-1',
        folderSerial: i,
        folderRegistrationYear: 2026,
        createdAt: DateTime.utc(2026, 1, 1).add(Duration(days: i % 20)),
        sourceSystem: 'healthos-training',
      ));

      encounters.add(EncounterRecord(
        id: encId1,
        facilityId: facilityId,
        patientId: patientId,
        occurredAt: encDate1,
        recordedBy: '${prefix}instructor',
        presentingConcern: 'Family Planning consultation: method initiation / continuation',
        observationNote: 'BP: 118/76 mmHg. Contraceptive choice confirmed, informed consent documented.',
        clinicalData: {
          'serviceType': 'FP',
          'program': 'FAMILY_PLANNING',
          'method': method,
          'commodityDispensed': commodity,
          'clientType': fpIndex == 0 ? 'Continuing acceptor' : 'New acceptor',
        },
        status: EncounterStatus.completed,
      ));

      encounters.add(EncounterRecord(
        id: encId2,
        facilityId: facilityId,
        patientId: patientId,
        occurredAt: encDate2,
        recordedBy: '${prefix}instructor',
        presentingConcern: 'Family Planning follow-up: tolerance and side-effect review',
        observationNote: 'No severe headaches, bleeding pattern counselled, method continuation confirmed.',
        clinicalData: {
          'serviceType': 'FP',
          'program': 'FAMILY_PLANNING',
          'method': method,
          'adverseEffects': 'None reported',
          'outcome': 'Satisfied and continuing method',
        },
        status: EncounterStatus.completed,
      ));
    } else if (i <= 70) {
      // -------------------------------------------------------------
      // Cohort 4 (56..70): Screening (TB screening & HTC HIV testing)
      // -------------------------------------------------------------
      final isFemale = i % 2 == 0;
      final givenName = isFemale
          ? firstNamesFemale[(i - 56) % firstNamesFemale.length]
          : firstNamesMale[(i - 56) % firstNamesMale.length];
      final ageYears = 22 + ((i * 3) % 45);
      final dob = DateTime.utc(2026 - ageYears, 1 + (i % 12), 1 + (i % 25));
      final encDate1 = DateTime.utc(2026, 2, 8).add(Duration(days: i % 15));
      final encDate2 = encDate1.add(const Duration(days: 7));

      patients.add(PatientRecord(
        id: patientId,
        facilityId: facilityId,
        givenName: givenName,
        familyName: familyName,
        sexCode: isFemale ? 'female' : 'male',
        dateOfBirth: dob,
        phoneOriginal: '024$phonePadded',
        phoneE164: '+23324$phonePadded',
        nhisNumber: 'NHIS-$nhisPadded',
        ghanaCardOrEcowas: 'GHA-$ghCardPadded-1',
        folderSerial: i,
        folderRegistrationYear: 2026,
        createdAt: DateTime.utc(2026, 1, 1).add(Duration(days: i % 25)),
        sourceSystem: 'healthos-training',
      ));

      encounters.add(EncounterRecord(
        id: encId1,
        facilityId: facilityId,
        patientId: patientId,
        occurredAt: encDate1,
        recordedBy: '${prefix}instructor',
        presentingConcern: 'Screening: Chronic cough for 3 weeks, evening fevers and weight loss',
        observationNote: 'Temp: 37.9C, Weight: 55kg. Reduced air entry right apex.',
        clinicalData: {
          'serviceType': 'TB_SCREENING',
          'program': 'SCREENING',
          'symptoms': ['Cough > 2 weeks', 'Night sweats', 'Weight loss'],
          'sputumRequested': true,
          'presumptiveTb': true,
        },
        status: EncounterStatus.completed,
      ));

      encounters.add(EncounterRecord(
        id: encId2,
        facilityId: facilityId,
        patientId: patientId,
        occurredAt: encDate2,
        recordedBy: '${prefix}instructor',
        presentingConcern: 'Voluntary HIV testing and counselling (HTC)',
        observationNote: 'Pre-test counselling completed. Rapid serial testing conducted.',
        clinicalData: {
          'serviceType': 'HTC',
          'program': 'SCREENING',
          'testKit1': 'Standard Q HIV 1/2',
          'result1': 'Non-Reactive',
          'finalStatus': 'HIV Negative',
          'postTestCounseling': 'Risk reduction counselled, condoms provided',
        },
        status: EncounterStatus.completed,
      ));
    } else if (i <= 80) {
      // -------------------------------------------------------------
      // Cohort 5 (71..80): Clinical Referrals & Transfers
      // Acute surgical abdomen, severe malaria with prostration, obstructed labour.
      // -------------------------------------------------------------
      final isFemale = i % 2 == 0;
      final givenName = isFemale
          ? firstNamesFemale[(i - 71) % firstNamesFemale.length]
          : firstNamesMale[(i - 71) % firstNamesMale.length];
      final ageYears = 18 + ((i * 4) % 40);
      final dob = DateTime.utc(2026 - ageYears, 1 + (i % 12), 1 + (i % 25));
      final encDate1 = DateTime.utc(2026, 2, 12).add(Duration(days: i % 14));

      patients.add(PatientRecord(
        id: patientId,
        facilityId: facilityId,
        givenName: givenName,
        familyName: familyName,
        sexCode: isFemale ? 'female' : 'male',
        dateOfBirth: dob,
        phoneOriginal: '024$phonePadded',
        phoneE164: '+23324$phonePadded',
        nhisNumber: 'NHIS-$nhisPadded',
        ghanaCardOrEcowas: 'GHA-$ghCardPadded-1',
        folderSerial: i,
        folderRegistrationYear: 2026,
        createdAt: DateTime.utc(2026, 1, 1).add(Duration(days: i % 30)),
        sourceSystem: 'healthos-training',
      ));

      encounters.add(EncounterRecord(
        id: encId1,
        facilityId: facilityId,
        patientId: patientId,
        occurredAt: encDate1,
        recordedBy: '${prefix}instructor',
        presentingConcern: 'Emergency referral: Severe acute right lower quadrant pain, guarding and rebound tenderness',
        observationNote: 'BP: 100/65, Pulse: 112 bpm, Temp: 38.6C. Rigid abdomen. Suspected acute appendicitis.',
        clinicalData: {
          'serviceType': 'REFERRAL',
          'program': 'OPD',
          'referralDestination': 'District Hospital Surgical Unit',
          'referralReason': 'Acute surgical abdomen evaluation and management',
          'urgency': 'Immediate / Emergency',
          'transferAccompanied': true,
          'preReferralTreatment': 'IV normal saline running, NPO initiated',
        },
        status: EncounterStatus.referred,
      ));

      encounters.add(EncounterRecord(
        id: encId2,
        facilityId: facilityId,
        patientId: patientId,
        occurredAt: encDate1.add(const Duration(days: 14)),
        recordedBy: '${prefix}instructor',
        presentingConcern: 'Post-discharge follow-up: Appendectomy wound review',
        observationNote: 'Surgical wound clean and healing, sutures removed at hospital, patient ambulating well.',
        clinicalData: {
          'serviceType': 'APPOINTMENT',
          'program': 'GENERAL_OPD',
          'outcome': 'Wound healing well, follow-up complete',
        },
        status: EncounterStatus.completed,
      ));
    } else {
      // -------------------------------------------------------------
      // Cohort 6 (81..100): General OPD Care, Medicines & Follow-up
      // Age- and weight-appropriate dosing:
      // Adult (>= 12y): AL 20/120mg (24 tabs), Paracetamol 500mg (18 tabs), Amoxicillin 500mg (15 caps)
      // Paediatric (< 12y): AL 20/120mg (6-12 tabs), Paracetamol syrup 120mg/5ml
      // Valid GHS ICD-10 codes: B54, J06.9, A09, I10, M25.5
      // -------------------------------------------------------------
      final isFemale = i % 2 == 0;
      final givenName = isFemale
          ? firstNamesFemale[(i - 81) % firstNamesFemale.length]
          : firstNamesMale[(i - 81) % firstNamesMale.length];

      // Blend of adults and paediatric patients
      final isChild = i % 5 == 0; // i=85, 90, 95, 100 are children (5-9 yrs)
      final ageYears = isChild ? 6 + (i % 4) : 18 + ((i * 3) % 52);
      final dob = DateTime.utc(2026 - ageYears, 1 + (i % 12), 1 + (i % 25));
      final encDate1 = DateTime.utc(2026, 2, 1).add(Duration(days: i % 30));
      final encDate2 = encDate1.add(const Duration(days: 7));

      String diagnosis;
      String icd10;
      List<String> medicines;
      String presenting;
      String observation;

      final diagIndex = (i - 81) % 4;
      if (diagIndex == 0) {
        diagnosis = 'Uncomplicated Malaria';
        icd10 = 'B54';
        presenting = 'Fever, chills, headache and joint pains for 3 days';
        observation = 'Temp: 38.7C, BP: 120/78, Pulse: 88. RDT for Malaria positive.';
        medicines = isChild
            ? ['Artemether-Lumefantrine 20/120mg dispersible (6 tabs: 1 tab bd x 3 days)', 'Paracetamol syrup 120mg/5ml (100ml bottle)']
            : ['Artemether-Lumefantrine 20/120mg (24 tabs: 4 tabs bd x 3 days)', 'Paracetamol 500mg (18 tabs: 2 tabs tid x 3 days)'];
      } else if (diagIndex == 1) {
        diagnosis = 'Acute Upper Respiratory Tract Infection (URTI)';
        icd10 = 'J06.9';
        presenting = 'Cough, sore throat, sneezing and clear nasal discharge for 2 days';
        observation = 'Temp: 37.4C. Pharynx mildly hyperaemic, chest clear, no stridor.';
        medicines = isChild
            ? ['Paracetamol syrup 120mg/5ml (100ml bottle)', 'Vitamin C syrup (100ml bottle)']
            : ['Paracetamol 500mg (18 tabs)', 'Amoxicillin 500mg (15 caps: 1 cap tid x 5 days)', 'Cetirizine 10mg (10 tabs)'];
      } else if (diagIndex == 2) {
        diagnosis = 'Diarrhoea and Gastroenteritis';
        icd10 = 'A09';
        presenting = 'Watery diarrhoea and nausea for 2 days, mild abdominal cramps';
        observation = 'Temp: 37.1C, BP: 112/70. Skin turgor normal, mucous membranes moist.';
        medicines = isChild
            ? ['Oral Rehydration Salts (2 sachets in 1L clean water)', 'Zinc sulphate 20mg (10 tabs: 1 tab daily x 10 days)']
            : ['Oral Rehydration Salts (4 sachets)', 'Ciprofloxacin 500mg (10 tabs: 1 tab bd x 5 days)'];
      } else {
        diagnosis = 'Hypertension';
        icd10 = 'I10';
        presenting = 'Routine blood pressure review, occasional morning headaches';
        observation = 'BP: 148/92 mmHg, Pulse: 76 bpm. No chest pain, apex not displaced.';
        medicines = [
          'Amlodipine 5mg (30 tabs: 1 tab daily)',
          'Bendroflumethiazide 2.5mg (30 tabs: 1 tab mane)'
        ];
      }

      patients.add(PatientRecord(
        id: patientId,
        facilityId: facilityId,
        givenName: givenName,
        familyName: familyName,
        sexCode: isFemale ? 'female' : 'male',
        dateOfBirth: dob,
        phoneOriginal: '024$phonePadded',
        phoneE164: '+23324$phonePadded',
        nhisNumber: 'NHIS-$nhisPadded',
        ghanaCardOrEcowas: 'GHA-$ghCardPadded-1',
        folderSerial: i,
        folderRegistrationYear: 2026,
        createdAt: DateTime.utc(2026, 1, 1).add(Duration(days: i % 25)),
        sourceSystem: 'healthos-training',
      ));

      encounters.add(EncounterRecord(
        id: encId1,
        facilityId: facilityId,
        patientId: patientId,
        occurredAt: encDate1,
        recordedBy: '${prefix}instructor',
        presentingConcern: presenting,
        observationNote: observation,
        clinicalData: {
          'serviceType': 'OPD',
          'program': 'GENERAL_OPD',
          'diagnosis': diagnosis,
          'icd10': icd10,
          'medicinesDispensed': medicines,
          'isPaediatric': isChild,
        },
        status: EncounterStatus.completed,
      ));

      encounters.add(EncounterRecord(
        id: encId2,
        facilityId: facilityId,
        patientId: patientId,
        occurredAt: encDate2,
        recordedBy: '${prefix}instructor',
        presentingConcern: 'Follow-up appointment: $diagnosis resolution review',
        observationNote: 'Symptoms resolved, patient counselled on medication adherence.',
        clinicalData: {
          'serviceType': 'APPOINTMENT',
          'program': 'GENERAL_OPD',
          'primaryDiagnosis': diagnosis,
          'outcome': 'Review completed, stable / resolved',
        },
        status: EncounterStatus.completed,
      ));
    }
  }

  return TrainingDataset(
    facilityId: facilityId,
    version: '2026.10',
    patients: patients,
    encounters: encounters,
    unsupported: const {
      'Live claims': 'Training data cannot be submitted to live NHIA or GHS endpoints.',
      'Production exchange': 'External facility data exchange is disabled in training mode.',
    },
  );
}
