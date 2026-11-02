import '../../features/patients/domain/patient.dart';
import '../../features/opd/domain/encounter.dart';
import '../../features/maternal/domain/maternal.dart';
import '../../features/child_health/domain/child_health.dart';
import '../../features/family_planning/domain/family_planning.dart';
import '../../features/screening/domain/screening.dart';
import '../../features/stores/domain/inventory.dart';
import '../../features/referrals/domain/referral.dart';
import '../../features/appointments/domain/appointment.dart';
import '../../features/nhis/domain/claims.dart';
import '../../features/diagnostics/domain/diagnostics.dart';
import '../../features/finance/domain/finance.dart';

/// 100-Patient All-Module Canonical Evaluation Dataset for HealthOS Health Centre (Level B1).
/// Deterministic, clinically coherent, versioned (2026.10), GHS-standard compliant.
abstract final class ComprehensiveEvaluationData {
  static const List<String> firstNamesMale = [
    'Kwame', 'Kofi', 'Kwesi', 'Kojo', 'Yaw', 'Kweku', 'Akwasi', 'Fiifi', 'Ekow',
    'Emmanuel', 'Samuel', 'Daniel', 'Joseph', 'Michael', 'David', 'Francis', 'Isaac',
    'Peter', 'John', 'Paul', 'Stephen', 'Benjamin', 'George', 'Prince', 'Godsway'
  ];

  static const List<String> firstNamesFemale = [
    'Akua', 'Adwoa', 'Abena', 'Yaa', 'Afia', 'Ama', 'Akosua', 'Araba', 'Esi',
    'Mary', 'Grace', 'Mercy', 'Patience', 'Comfort', 'Eunice', 'Beatrice', 'Doris',
    'Gladys', 'Joyce', 'Rita', 'Theresa', 'Faustina', 'Juliana', 'Vida', 'Peace'
  ];

  static const List<String> familyNames = [
    'Mensah', 'Osei', 'Appiah', 'Boateng', 'Agyei', 'Owusu', 'Antwi', 'Asante',
    'Acheampong', 'Frimpong', 'Amponsah', 'Sarpong', 'Adjei', 'Boakye', 'Baffour',
    'Donkor', 'Arthur', 'Quaye', 'Annan', 'Lartey', 'Tetteh', 'Lamptey', 'Addo',
    'Darko', 'Kwarteng', 'Gyamfi', 'Opoku', 'Adu', 'Twumasi', 'Baah', 'Gyasi',
    'Danquah', 'Badu', 'Fosu', 'Kyei', 'Bonsu', 'Ofori', 'Marfo', 'Kyeremeh',
    'Yeboah', 'Agyemang', 'Asamoah', 'Sarfo', 'Amoako', 'Nyarko', 'Gyimah',
    'Prempeh', 'Brobbey', 'Ntim', 'Sackey'
  ];

  static const List<String> communities = [
    'Nkwanta Central', 'Nkwanta South', 'Asempa Township', 'Kpassa Zongo',
    'Achiase', 'Zongo Zone 1', 'Zongo Zone 2', 'Riverside Compound'
  ];

  // ---------------------------------------------------------------------------
  // 1. PATIENTS (100 Deterministic Ghanaian Records)
  // ---------------------------------------------------------------------------
  static List<Patient> get patients {
    final list = <Patient>[
      // p-001 (Preserved)
      Patient(
        id: 'p-001',
        folderNumber: 'HC/101/26',
        fullName: 'Kofi Mensah',
        dateOfBirth: '1988-04-12',
        sex: 'Male',
        maritalStatus: 'Married',
        education: 'JHS / Middle School',
        occupation: 'Farmer',
        phone: '0244112233',
        community: 'Nkwanta Central',
        sponsorType: 'NHIS',
        nhisNumber: '987654321',
        bloodGroup: 'O+',
        mpiId: 'MPI-HC-001',
        ghanaCard: 'GHA-712345678-1',
        nextOfKinName: 'Ama Mensah',
        nextOfKinPhone: '0244998877',
        nextOfKinRelationship: 'Spouse',
        folderSerial: 101,
        folderYear: 2026,
        createdAt: DateTime(2026, 2, 10),
        createdBy: 'w-pa-1',
      ),
      // p-002 (Preserved - Abena Osei)
      Patient(
        id: 'p-002',
        folderNumber: 'HC/102/26',
        fullName: 'Abena Osei',
        dateOfBirth: '1996-09-24',
        sex: 'Female',
        maritalStatus: 'Married',
        education: 'SHS / Secondary',
        occupation: 'Trader',
        phone: '0555223344',
        community: 'Zongo Ward',
        sponsorType: 'NHIS',
        nhisNumber: '112233445',
        bloodGroup: 'A+',
        mpiId: 'MPI-HC-002',
        ghanaCard: 'GHA-823456789-2',
        nextOfKinName: 'Kwame Osei',
        nextOfKinPhone: '0555776655',
        nextOfKinRelationship: 'Spouse',
        folderSerial: 102,
        folderYear: 2026,
        createdAt: DateTime(2026, 3, 5),
        createdBy: 'w-midwife-1',
      ),
      // p-003 (Preserved - Kwame Antwi)
      Patient(
        id: 'p-003',
        folderNumber: 'HC/103/26',
        fullName: 'Kwame Antwi',
        dateOfBirth: '1962-11-15',
        sex: 'Male',
        maritalStatus: 'Married',
        education: 'Primary',
        occupation: 'Tailor',
        phone: '0200334455',
        community: 'Amanfrom',
        sponsorType: 'NHIS',
        nhisNumber: '556677889',
        bloodGroup: 'B+',
        mpiId: 'MPI-HC-003',
        ghanaCard: 'GHA-934567890-3',
        folderSerial: 103,
        folderYear: 2026,
        createdAt: DateTime(2026, 1, 15),
        createdBy: 'w-pa-1',
      ),
      // p-004 (Preserved - Yaa Asantewaa)
      Patient(
        id: 'p-004',
        folderNumber: 'HC/104/26',
        fullName: 'Yaa Asantewaa',
        dateOfBirth: '2024-06-20',
        sex: 'Female',
        maritalStatus: 'Single',
        education: 'None',
        occupation: 'Child / Dependent',
        phone: '0244887766',
        community: 'Nkwanta Central',
        sponsorType: 'NHIS',
        nhisNumber: '334455667',
        bloodGroup: 'O+',
        mpiId: 'MPI-HC-004',
        nextOfKinName: 'Akosua Asantewaa',
        nextOfKinPhone: '0244887766',
        nextOfKinRelationship: 'Mother',
        folderSerial: 104,
        folderYear: 2026,
        createdAt: DateTime(2026, 6, 21),
        createdBy: 'w-nurse-1',
      ),
    ];

    for (int i = 5; i <= 100; i++) {
      final id = 'p-${i.toString().padLeft(3, '0')}';
      final isFemale = (i % 2 == 1 && i <= 70) || (i >= 85 && i % 2 == 0);
      final firstName = isFemale
          ? firstNamesFemale[(i - 1) % firstNamesFemale.length]
          : firstNamesMale[(i - 1) % firstNamesMale.length];
      final lastName = familyNames[(i * 3 + 7) % familyNames.length];
      final fullName = '$firstName $lastName';
      final community = communities[(i * 2 + 3) % communities.length];

      int birthYear;
      if (i >= 5 && i <= 24) {
        birthYear = 2026 - (i % 4); // under 5
      } else if (i >= 25 && i <= 44) {
        birthYear = 1992 + (i % 12); // maternal childbearing age (20-34)
      } else if (i >= 45 && i <= 60) {
        birthYear = 1988 + (i % 14); // FP reproductive age (24-38)
      } else if (i >= 61 && i <= 75) {
        birthYear = 1970 + (i % 25); // adolescents / adults for TB & HTC (31-56)
      } else {
        birthYear = 1955 + (i % 45); // general OPD / elderly (26-71)
      }

      final month = ((i * 7) % 12 + 1).toString().padLeft(2, '0');
      final day = ((i * 11) % 27 + 1).toString().padLeft(2, '0');
      final dob = '$birthYear-$month-$day';

      final hasNhis = i % 5 != 0;
      final nhis = hasNhis ? 'NHIS-${80000000 + i * 19283}' : null;

      list.add(
        Patient(
          id: id,
          folderNumber: 'HC-${i.toString().padLeft(5, '0')}',
          fullName: fullName,
          dateOfBirth: dob,
          sex: isFemale ? 'Female' : 'Male',
          maritalStatus: birthYear > 2018 ? 'Single' : (i % 3 == 0 ? 'Single' : 'Married'),
          education: birthYear > 2021
              ? 'None / Never attended'
              : (birthYear > 2005 ? 'Junior High School (JHS 1–3 / Middle School)' : 'Senior High School (SHS / SSS / Vocational)'),
          educationCode: birthYear > 2021 ? 'GHA-EDU-00' : 'GHA-EDU-02',
          educationStatus: 'COMPLETED',
          occupation: birthYear > 2021
              ? 'Not applicable (Infant / Child under 5)'
              : (i % 2 == 0 ? 'Subsistence / Smallholder Farmer (Crops)' : 'Market / Stall / Street Food Vendor'),
          occupationCode: birthYear > 2021 ? 'ISCO-0000-INFANT' : 'ISCO-6111-GH',
          phone: birthYear > 2018 ? null : '024${(1000000 + i * 31415) % 9000000}',
          community: community,
          sponsorType: hasNhis ? 'NHIS' : 'NONE',
          nhisNumber: nhis,
          bloodGroup: i % 4 == 0 ? 'O+' : (i % 4 == 1 ? 'A+' : (i % 4 == 2 ? 'B+' : 'AB+')),
          allergies: i % 15 == 0 ? 'Penicillin' : null,
          createdAt: DateTime(2026, 1, 15).add(Duration(days: i)),
          createdBy: 'w-pa-1',
        ),
      );
    }
    return list;
  }

  // ---------------------------------------------------------------------------
  // 2. OPD ENCOUNTERS (October 2026 - GHS Reporting Alignment)
  // ---------------------------------------------------------------------------
  static List<Encounter> get encounters {
    final list = <Encounter>[
      // enc-001 (Preserved)
      Encounter(
        id: 'enc-001',
        patientId: 'p-001',
        startedAt: DateTime(2026, 10, 9, 8, 30),
        completedAt: DateTime(2026, 10, 9, 8, 50),
        workerId: 'w-pa-1',
        chiefComplaint: 'Fever with chills and headache for 3 days',
        observations: const Observations(
          temperatureC: 38.6,
          pulseBpm: 92,
          systolic: 120,
          diastolic: 80,
          respiratoryRate: 20,
          weightKg: 68.5,
        ),
        symptomsScreening: const SymptomsScreening(
          fever: ScreeningAnswer.yes,
          coughTwoWeeks: ScreeningAnswer.no,
          weightLoss: ScreeningAnswer.unknown,
          dangerSigns: ScreeningAnswer.no,
        ),
        assessment: 'Febrile adult with rigors, mild dehydration, no altered consciousness',
        diagnosis: 'Uncomplicated Malaria',
        icd10Code: 'B54',
        clinicalNotes: 'Positive RDT on site. Counseled on ACT compliance and ITN usage.',
        caseClassification: 'NEW',
        nhisCcc: 'CCC-2026-001',
        pointOfCare: const PointOfCareTests(
          malariaRdt: 'POSITIVE',
          urineProtein: 'NIL',
          urineGlucose: 'NIL',
        ),
        treatment: 'Artemether-Lumefantrine 20/120mg 4 tabs stat then 4 tabs at 8h, 24h, 36h, 48h, 60h + Paracetamol 1g tds x 3 days',
        outcome: 'COMPLETED',
      ),
      // enc-002 (Preserved)
      Encounter(
        id: 'enc-002',
        patientId: 'p-001',
        startedAt: DateTime(2026, 10, 9, 9, 0),
        completedAt: DateTime(2026, 10, 9, 9, 20),
        workerId: 'w-pa-1',
        chiefComplaint: 'Severe breathlessness and chest pain',
        observations: const Observations(
          temperatureC: 37.2,
          pulseBpm: 110,
          systolic: 85,
          diastolic: 55,
          respiratoryRate: 34,
          spo2: 89,
        ),
        symptomsScreening: const SymptomsScreening(
          fever: ScreeningAnswer.no,
          coughTwoWeeks: ScreeningAnswer.yes,
          weightLoss: ScreeningAnswer.no,
          dangerSigns: ScreeningAnswer.yes,
        ),
        assessment: 'Severe respiratory distress with hypoxia, suspected severe pneumonia or acute pulmonary complication',
        diagnosis: 'Severe Pneumonia / Suspected Sepsis',
        icd10Code: 'J18.9',
        caseClassification: 'RE_ATTENDANCE',
        pointOfCare: const PointOfCareTests(malariaRdt: 'NEGATIVE'),
        treatment: 'Oxygen via nasal prongs at 4L/min, IV Normal Saline 500ml stat, urgent referral',
        outcome: 'REFERRED',
        referralDestination: 'Nkwanta District Hospital',
        referralReason: 'Hypoxia (SpO2 89%), respiratory rate 34/min requiring inpatient oxygen and medical officer evaluation',
        referralPriority: 'Emergency',
        transportRequired: 'YES',
      ),
    ];

    // 15 Uncomplicated Malaria Encounters (B54)
    for (int k = 1; k <= 15; k++) {
      final pid = 'p-${(80 + k).toString().padLeft(3, '0')}';
      list.add(
        Encounter(
          id: 'enc-mal-${k.toString().padLeft(2, '0')}',
          patientId: pid,
          startedAt: DateTime(2026, 10, 2 + k, 8, 15 + k),
          completedAt: DateTime(2026, 10, 2 + k, 8, 35 + k),
          workerId: 'w-pa-1',
          chiefComplaint: 'Fever, generalized body aches and bitter taste in mouth',
          observations: Observations(
            temperatureC: 38.2 + (k % 6) * 0.2,
            pulseBpm: 84 + (k % 12),
            systolic: 116 + (k % 10),
            diastolic: 74 + (k % 8),
            respiratoryRate: 18 + (k % 4),
            weightKg: 55.0 + (k % 25),
          ),
          symptomsScreening: const SymptomsScreening(
            fever: ScreeningAnswer.yes,
            coughTwoWeeks: ScreeningAnswer.no,
            dangerSigns: ScreeningAnswer.no,
          ),
          assessment: 'Clinical malaria confirmed with RDT',
          diagnosis: 'Uncomplicated Malaria',
          icd10Code: 'B54',
          caseClassification: k <= 10 ? 'NEW' : 'RE_ATTENDANCE',
          nhisCcc: 'CCC-2026-${(100 + k)}',
          pointOfCare: const PointOfCareTests(malariaRdt: 'POSITIVE'),
          treatment: 'Artemether-Lumefantrine + Paracetamol',
          outcome: 'COMPLETED',
        ),
      );
    }

    // 5 Acute Respiratory Infection Encounters (J06.9)
    for (int k = 1; k <= 5; k++) {
      final pid = 'p-${(70 + k).toString().padLeft(3, '0')}';
      list.add(
        Encounter(
          id: 'enc-ari-${k.toString().padLeft(2, '0')}',
          patientId: pid,
          startedAt: DateTime(2026, 10, 3 + k, 10, 10),
          completedAt: DateTime(2026, 10, 3 + k, 10, 30),
          workerId: 'w-pa-1',
          chiefComplaint: 'Runny nose, sore throat and dry cough for 2 days',
          observations: Observations(
            temperatureC: 37.4 + (k % 3) * 0.2,
            pulseBpm: 78 + k,
            systolic: 120,
            diastolic: 80,
            respiratoryRate: 20,
            weightKg: 62.0,
          ),
          symptomsScreening: const SymptomsScreening(
            fever: ScreeningAnswer.no,
            coughTwoWeeks: ScreeningAnswer.no,
            dangerSigns: ScreeningAnswer.no,
          ),
          assessment: 'Upper respiratory tract infection without respiratory distress',
          diagnosis: 'Acute Upper Respiratory Tract Infection',
          icd10Code: 'J06.9',
          caseClassification: 'NEW',
          nhisCcc: 'CCC-2026-${(120 + k)}',
          pointOfCare: const PointOfCareTests(malariaRdt: 'NEGATIVE'),
          treatment: 'Warm fluids, Paracetamol 1g PRN, Vitamin C',
          outcome: 'COMPLETED',
        ),
      );
    }

    // 4 Diarrhoea Encounters (A09)
    for (int k = 1; k <= 4; k++) {
      final pid = 'p-${(10 + k).toString().padLeft(3, '0')}';
      list.add(
        Encounter(
          id: 'enc-dia-${k.toString().padLeft(2, '0')}',
          patientId: pid,
          startedAt: DateTime(2026, 10, 5 + k, 11, 0),
          completedAt: DateTime(2026, 10, 5 + k, 11, 25),
          workerId: 'w-pa-1',
          chiefComplaint: 'Frequent watery stooling (4 episodes today), mild vomiting',
          observations: Observations(
            temperatureC: 37.6,
            pulseBpm: 96,
            respiratoryRate: 24,
            weightKg: 12.0 + k,
          ),
          symptomsScreening: const SymptomsScreening(
            fever: ScreeningAnswer.yes,
            coughTwoWeeks: ScreeningAnswer.no,
            dangerSigns: ScreeningAnswer.no,
          ),
          assessment: 'Gastroenteritis with some dehydration in child',
          diagnosis: 'Diarrhoeal Diseases',
          icd10Code: 'A09',
          caseClassification: 'NEW',
          nhisCcc: 'CCC-2026-${(130 + k)}',
          pointOfCare: const PointOfCareTests(malariaRdt: 'NEGATIVE'),
          treatment: 'Low-osmolarity ORS + Zinc Sulfate 20mg daily x 14 days',
          outcome: 'COMPLETED',
        ),
      );
    }

    // 3 Hypertension Encounters (I10)
    for (int k = 1; k <= 3; k++) {
      final pid = 'p-${(65 + k).toString().padLeft(3, '0')}';
      list.add(
        Encounter(
          id: 'enc-hyp-${k.toString().padLeft(2, '0')}',
          patientId: pid,
          startedAt: DateTime(2026, 10, 8 + k, 9, 30),
          completedAt: DateTime(2026, 10, 8 + k, 9, 50),
          workerId: 'w-pa-1',
          chiefComplaint: 'Occipital headache and dizziness on exertion',
          observations: Observations(
            temperatureC: 36.6,
            pulseBpm: 76,
            systolic: 154 + k * 4,
            diastolic: 96 + k * 2,
            weightKg: 78.0,
          ),
          symptomsScreening: const SymptomsScreening(
            fever: ScreeningAnswer.no,
            coughTwoWeeks: ScreeningAnswer.no,
            dangerSigns: ScreeningAnswer.no,
          ),
          assessment: 'Stage 2 Essential Hypertension',
          diagnosis: 'Hypertension',
          icd10Code: 'I10',
          caseClassification: 'RE_ATTENDANCE',
          nhisCcc: 'CCC-2026-${(140 + k)}',
          treatment: 'Amlodipine 5mg daily + Dietary sodium restriction counseling',
          outcome: 'COMPLETED',
        ),
      );
    }

    // 3 Diabetes Encounters (E11.9)
    for (int k = 1; k <= 3; k++) {
      final pid = 'p-${(60 + k).toString().padLeft(3, '0')}';
      list.add(
        Encounter(
          id: 'enc-dm-${k.toString().padLeft(2, '0')}',
          patientId: pid,
          startedAt: DateTime(2026, 10, 10 + k, 10, 45),
          completedAt: DateTime(2026, 10, 10 + k, 11, 10),
          workerId: 'w-pa-1',
          chiefComplaint: 'Routine diabetes check, excessive thirst and polyuria',
          observations: const Observations(
            temperatureC: 36.7,
            pulseBpm: 74,
            systolic: 130,
            diastolic: 82,
            weightKg: 72.0,
            bloodGlucose: 11.4,
          ),
          symptomsScreening: const SymptomsScreening(
            fever: ScreeningAnswer.no,
            dangerSigns: ScreeningAnswer.no,
          ),
          assessment: 'Type 2 Diabetes Mellitus - sub-optimal glycaemic control',
          diagnosis: 'Diabetes Mellitus',
          icd10Code: 'E11.9',
          caseClassification: 'RE_ATTENDANCE',
          nhisCcc: 'CCC-2026-${(150 + k)}',
          treatment: 'Metformin 500mg bd with meals, lifestyle & foot care counseling',
          outcome: 'COMPLETED',
        ),
      );
    }

    // 2 Emergency Referrals (Hypoxia / Sepsis)
    for (int k = 1; k <= 2; k++) {
      final pid = 'p-${(95 + k).toString().padLeft(3, '0')}';
      list.add(
        Encounter(
          id: 'enc-ref-${k.toString().padLeft(2, '0')}',
          patientId: pid,
          startedAt: DateTime(2026, 10, 12 + k, 14, 0),
          completedAt: DateTime(2026, 10, 12 + k, 14, 30),
          workerId: 'w-pa-1',
          chiefComplaint: 'Acute confusion, high fever and tachypnoea',
          observations: const Observations(
            temperatureC: 39.4,
            pulseBpm: 122,
            systolic: 80,
            diastolic: 50,
            respiratoryRate: 36,
            spo2: 88,
          ),
          symptomsScreening: const SymptomsScreening(
            fever: ScreeningAnswer.yes,
            dangerSigns: ScreeningAnswer.yes,
          ),
          assessment: 'Suspected severe pneumonia with septic shock',
          diagnosis: 'Severe Pneumonia / Suspected Sepsis',
          icd10Code: 'J18.9',
          caseClassification: 'NEW',
          treatment: 'Oxygen at 5L/min, IV Normal Saline, IV Ceftriaxone 1g stat, urgent transfer',
          outcome: 'REFERRED',
          referralDestination: 'Nkwanta District Hospital',
          referralReason: 'Septic shock with hypoxia SpO2 88% requiring ICU/HDU admission',
          referralPriority: 'Emergency',
          transportRequired: 'YES',
        ),
      );
    }

    return list;
  }

  // ---------------------------------------------------------------------------
  // 3. DIAGNOSTICS (Level B1 Laboratory Orders & Verified Results)
  // ---------------------------------------------------------------------------
  static List<DiagnosticOrder> get diagnosticOrders {
    return [
      DiagnosticOrder(
        id: 'diag-ord-001',
        encounterId: 'enc-001',
        patientId: 'p-001',
        patientName: 'Kofi Mensah',
        patientFolderNumber: 'HC-00001',
        patientAge: 34,
        patientGender: 'Male',
        tests: [
          hcLabTestCatalog.firstWhere((t) => t.code == '32710-6'), // Malaria RDT
          hcLabTestCatalog.firstWhere((t) => t.code == '718-7'), // Hemoglobin
        ],
        priority: 'URGENT',
        status: LabOrderStatus.verified,
        orderedBy: 'Emmanuel Boateng (PA In-Charge)',
        orderedAt: DateTime(2026, 10, 9, 8, 35),
        sampleCollectedAt: DateTime(2026, 10, 9, 8, 40),
        accessionNumber: 'ACC-26-1001',
        clinicalIndication: 'Febrile adult, rule out severe malaria & anaemia',
      ),
      DiagnosticOrder(
        id: 'diag-ord-002',
        encounterId: 'enc-dm-01',
        patientId: 'p-061',
        patientName: 'Patient p-061',
        patientFolderNumber: 'HC-00061',
        patientAge: 55,
        patientGender: 'Female',
        tests: [
          hcLabTestCatalog.firstWhere((t) => t.code == '1558-6'), // Fasting Blood Sugar
          hcLabTestCatalog.firstWhere((t) => t.code == '24357-6'), // Urinalysis Dipstick
        ],
        priority: 'ROUTINE',
        status: LabOrderStatus.completed,
        orderedBy: 'Emmanuel Boateng (PA In-Charge)',
        orderedAt: DateTime(2026, 10, 11, 10, 50),
        sampleCollectedAt: DateTime(2026, 10, 11, 10, 55),
        accessionNumber: 'ACC-26-1002',
        clinicalIndication: 'Chronic diabetes monitoring',
      ),
      DiagnosticOrder(
        id: 'diag-ord-003',
        encounterId: null,
        patientId: 'p-025',
        patientName: 'Patient p-025',
        patientFolderNumber: 'HC-00025',
        patientAge: 26,
        patientGender: 'Female',
        tests: [
          hcLabTestCatalog.firstWhere((t) => t.code == '2106-3'), // UPT
          hcLabTestCatalog.firstWhere((t) => t.code == '5195-3'), // HBsAg Screen
          hcLabTestCatalog.firstWhere((t) => t.code == '20507-0'), // Syphilis Screen
          hcLabTestCatalog.firstWhere((t) => t.code == '718-7'), // Hemoglobin
        ],
        priority: 'ROUTINE',
        status: LabOrderStatus.verified,
        orderedBy: 'Grace Afriyie (Senior Midwife)',
        orderedAt: DateTime(2026, 10, 2, 9, 0),
        sampleCollectedAt: DateTime(2026, 10, 2, 9, 15),
        accessionNumber: 'ACC-26-1003',
        clinicalIndication: 'First trimester ANC booking profile',
      ),
      DiagnosticOrder(
        id: 'diag-ord-004',
        encounterId: 'enc-mal-01',
        patientId: 'p-081',
        patientName: 'Patient p-081',
        patientFolderNumber: 'HC-00081',
        patientAge: 31,
        patientGender: 'Male',
        tests: [
          hcLabTestCatalog.firstWhere((t) => t.code == '32710-6'), // Malaria RDT
        ],
        priority: 'URGENT',
        status: LabOrderStatus.verified,
        orderedBy: 'Emmanuel Boateng (PA In-Charge)',
        orderedAt: DateTime(2026, 10, 3, 8, 20),
        sampleCollectedAt: DateTime(2026, 10, 3, 8, 25),
        accessionNumber: 'ACC-26-1004',
        clinicalIndication: 'Fever with chills',
      ),
    ];
  }

  static List<DiagnosticResult> get diagnosticResults {
    return [
      DiagnosticResult(
        id: 'diag-res-001',
        orderId: 'diag-ord-001',
        encounterId: 'enc-001',
        patientId: 'p-001',
        patientName: 'Kofi Mensah',
        patientFolderNumber: 'HC-00001',
        items: const [
          LabResultItem(
            testCode: '32710-6',
            testName: 'Malaria RDT',
            loincCode: '32710-6',
            resultValue: 'Positive (P. falciparum)',
            flag: LabFlag.reactive,
            refRange: 'Negative',
            technicianNotes: 'Distinct dual bands visible within 15 mins.',
          ),
          LabResultItem(
            testCode: '718-7',
            testName: 'Hemoglobin (Hb)',
            loincCode: '718-7',
            resultValue: '13.2 g/dL',
            numericValue: 13.2,
            unit: 'g/dL',
            flag: LabFlag.normal,
            refRange: '11.5 - 16.5 g/dL',
            technicianNotes: 'Hemocue capillary blood determination.',
          ),
        ],
        technicianName: 'Daniel Addo (MLS)',
        processedAt: DateTime(2026, 10, 9, 8, 45),
        verifiedBy: 'Emmanuel Boateng (PA In-Charge)',
        verifiedAt: DateTime(2026, 10, 9, 8, 48),
        clinicalSummary: 'Positive P. falciparum malaria; adequate Hb level.',
        isVerified: true,
      ),
      DiagnosticResult(
        id: 'diag-res-002',
        orderId: 'diag-ord-002',
        encounterId: 'enc-dm-01',
        patientId: 'p-061',
        patientName: 'Patient p-061',
        patientFolderNumber: 'HC-00061',
        items: const [
          LabResultItem(
            testCode: '1558-6',
            testName: 'Fasting Blood Sugar (FBS)',
            loincCode: '1558-6',
            resultValue: '11.4 mmol/L',
            numericValue: 11.4,
            unit: 'mmol/L',
            flag: LabFlag.abnormalHigh,
            refRange: '3.9 - 5.6 mmol/L',
            technicianNotes: 'Fluoride plasma sample, fasting 10 hours confirmed.',
          ),
          LabResultItem(
            testCode: '24357-6',
            testName: 'Urinalysis (Dipstick)',
            loincCode: '24357-6',
            resultValue: 'Glucose ++, Protein Nil, Leuko Neg',
            flag: LabFlag.normal,
            refRange: 'Negative for Protein & Nitrite',
            technicianNotes: 'Glucosuria consistent with elevated FBS.',
          ),
        ],
        technicianName: 'Daniel Addo (MLS)',
        processedAt: DateTime(2026, 10, 11, 11, 0),
        clinicalSummary: 'Hyperglycaemia confirmed (11.4 mmol/L) with glucosuria.',
        isVerified: true,
      ),
      DiagnosticResult(
        id: 'diag-res-003',
        orderId: 'diag-ord-003',
        patientId: 'p-025',
        patientName: 'Patient p-025',
        patientFolderNumber: 'HC-00025',
        items: const [
          LabResultItem(
            testCode: '2106-3',
            testName: 'Urine Pregnancy Test',
            loincCode: '2106-3',
            resultValue: 'Positive',
            flag: LabFlag.reactive,
            refRange: 'Negative',
          ),
          LabResultItem(
            testCode: '5195-3',
            testName: 'HBsAg Screening',
            loincCode: '5195-3',
            resultValue: 'Non-Reactive',
            flag: LabFlag.nonReactive,
            refRange: 'Non-Reactive',
          ),
          LabResultItem(
            testCode: '20507-0',
            testName: 'Syphilis Rapid Screen',
            loincCode: '20507-0',
            resultValue: 'Non-Reactive',
            flag: LabFlag.nonReactive,
            refRange: 'Non-Reactive',
          ),
          LabResultItem(
            testCode: '718-7',
            testName: 'Hemoglobin (Hb)',
            loincCode: '718-7',
            resultValue: '11.8 g/dL',
            numericValue: 11.8,
            unit: 'g/dL',
            flag: LabFlag.normal,
            refRange: '11.0 - 15.0 g/dL',
          ),
        ],
        technicianName: 'Daniel Addo (MLS)',
        processedAt: DateTime(2026, 10, 2, 9, 30),
        verifiedBy: 'Emmanuel Boateng (PA In-Charge)',
        verifiedAt: DateTime(2026, 10, 2, 9, 35),
        clinicalSummary: 'Normal booking profile: UPT positive, HBsAg negative, Syphilis non-reactive, Hb 11.8 g/dL.',
        isVerified: true,
      ),
      DiagnosticResult(
        id: 'diag-res-004',
        orderId: 'diag-ord-004',
        encounterId: 'enc-mal-01',
        patientId: 'p-081',
        patientName: 'Patient p-081',
        patientFolderNumber: 'HC-00081',
        items: const [
          LabResultItem(
            testCode: '32710-6',
            testName: 'Malaria RDT',
            loincCode: '32710-6',
            resultValue: 'Positive (P. falciparum)',
            flag: LabFlag.reactive,
            refRange: 'Negative',
          ),
        ],
        technicianName: 'Daniel Addo (MLS)',
        processedAt: DateTime(2026, 10, 3, 8, 30),
        verifiedBy: 'Emmanuel Boateng (PA In-Charge)',
        verifiedAt: DateTime(2026, 10, 3, 8, 32),
        clinicalSummary: 'RDT Positive for P. falciparum.',
        isVerified: true,
      ),
    ];
  }

  // ---------------------------------------------------------------------------
  // 4. MATERNAL HEALTH (20 Pregnancies, 24+ ANC Visits, 3 Deliveries, 4 PNC)
  // ---------------------------------------------------------------------------
  static List<PregnancyRecord> get pregnancies {
    final list = <PregnancyRecord>[
      // preg-001
      PregnancyRecord(
        id: 'preg-001',
        patientId: 'p-025',
        registeredDate: DateTime(2026, 8, 15),
        lmpDate: '2026-06-01',
        eddDate: '2027-03-08',
        gravida: 1,
        parity: 0,
        status: 'ACTIVE',
        g6pd: const G6pdInvestigation(
          status: 'COMPLETED',
          method: 'RDT',
          result: 'Normal',
          interpretation: 'Full G6PD enzymatic activity. Safe for oxidative antimalarials.',
          testDate: '2026-08-15',
          performingFacility: 'Nkwanta Health Centre',
        ),
      ),
    ];

    for (int k = 2; k <= 20; k++) {
      final pid = 'p-${(24 + k).toString().padLeft(3, '0')}';
      final isDelivered = k <= 3;
      list.add(
        PregnancyRecord(
          id: 'preg-${k.toString().padLeft(3, '0')}',
          patientId: pid,
          registeredDate: DateTime(2026, 2 + (k % 6), 5 + (k % 20)),
          lmpDate: '2026-0${1 + (k % 4)}-10',
          eddDate: '2026-1${(k % 3)}-17',
          gravida: 1 + (k % 4),
          parity: k % 3,
          status: isDelivered ? 'DELIVERED' : 'ACTIVE',
          g6pd: G6pdInvestigation(
            status: 'COMPLETED',
            method: 'RDT',
            result: k == 7 ? 'Deficient' : 'Normal',
            interpretation: k == 7
                ? 'G6PD Deficient. Contraindication to Primaquine; monitor haemolysis.'
                : 'Normal enzymatic activity.',
            testDate: '2026-05-10',
            performingFacility: 'Nkwanta Health Centre',
          ),
        ),
      );
    }
    return list;
  }

  static List<AncVisit> get ancVisits {
    final list = <AncVisit>[
      // anc-001
      AncVisit(
        id: 'anc-001',
        patientId: 'p-025',
        pregnancyId: 'preg-001',
        visitNumber: 1,
        visitDate: DateTime(2026, 8, 15),
        workerId: 'w-midwife-1',
        gestationalAgeWeeks: 11,
        weightKg: 58.0,
        systolic: 110,
        diastolic: 70,
        fundalHeightCm: 12.0,
        fetalHeartRateBpm: '144',
        tetanusDose: 'TT1',
        ironFolateGiven: true,
        llinGiven: true,
        syphilisTestResult: 'NON_REACTIVE',
        urineProtein: 'NIL',
        notes: 'First trimester ANC booking. Normal baseline.',
        nextVisitDate: '2026-09-15',
      ),
    ];

    for (int k = 1; k <= 23; k++) {
      final pregIdx = (k % 18) + 2;
      final pregId = 'preg-${pregIdx.toString().padLeft(3, '0')}';
      final pid = 'p-${(24 + pregIdx).toString().padLeft(3, '0')}';
      final isFirstTrimester = k <= 8;
      final ga = isFirstTrimester ? 10 + (k % 3) : 16 + (k * 2) % 22;
      final visitNum = isFirstTrimester ? 1 : ((k % 4) + 1);

      list.add(
        AncVisit(
          id: 'anc-${(k + 1).toString().padLeft(3, '0')}',
          patientId: pid,
          pregnancyId: pregId,
          visitNumber: visitNum,
          visitDate: DateTime(2026, 10, (k % 24) + 1),
          workerId: 'w-midwife-1',
          gestationalAgeWeeks: ga,
          weightKg: 54.0 + (k % 20),
          systolic: 110 + (k % 15),
          diastolic: 70 + (k % 10),
          fundalHeightCm: ga > 12 ? ga.toDouble() : 12.0,
          fetalHeartRateBpm: ga >= 16 ? '${136 + (k % 16)}' : null,
          iptpDose: ga >= 16 ? (k % 3) + 1 : null,
          tetanusDose: ga <= 14 ? 'TT1' : 'TT2',
          ironFolateGiven: true,
          llinGiven: isFirstTrimester,
          syphilisTestResult: 'NON_REACTIVE',
          urineProtein: 'NIL',
          notes: 'Routine ANC visit $visitNum. Mother and fetus in good condition.',
          nextVisitDate: '2026-11-${(k % 20) + 1}',
        ),
      );
    }
    return list;
  }

  static List<DeliveryRecord> get deliveries {
    return [
      DeliveryRecord(
        id: 'del-001',
        patientId: 'p-026',
        pregnancyId: 'preg-002',
        deliveryDate: DateTime(2026, 10, 4, 14, 20),
        workerId: 'w-midwife-1',
        outcome: 'LIVE_BIRTH',
        babySex: 'Male',
        birthWeightKg: 3.25,
        apgarScore1Min: 8,
        apgarScore5Min: 10,
        placentaDelivered: 'COMPLETE',
        bloodLossMl: 150,
        oxytocinGiven: true,
        complications: 'None. SVD in Health Centre Labour Ward with active management of third stage (AMTSL).',
      ),
      DeliveryRecord(
        id: 'del-002',
        patientId: 'p-027',
        pregnancyId: 'preg-003',
        deliveryDate: DateTime(2026, 10, 11, 3, 45),
        workerId: 'w-midwife-1',
        outcome: 'LIVE_BIRTH',
        babySex: 'Female',
        birthWeightKg: 3.1,
        apgarScore1Min: 9,
        apgarScore5Min: 10,
        placentaDelivered: 'COMPLETE',
        bloodLossMl: 120,
        oxytocinGiven: true,
        complications: 'Normal spontaneous vaginal delivery. Oxytocin 10 IU IM administered.',
      ),
      DeliveryRecord(
        id: 'del-003',
        patientId: 'p-028',
        pregnancyId: 'preg-004',
        deliveryDate: DateTime(2026, 10, 18, 22, 10),
        workerId: 'w-midwife-1',
        outcome: 'LIVE_BIRTH',
        babySex: 'Male',
        birthWeightKg: 3.4,
        apgarScore1Min: 8,
        apgarScore5Min: 9,
        placentaDelivered: 'COMPLETE',
        bloodLossMl: 180,
        oxytocinGiven: true,
        complications: 'Uneventful delivery. Immediate skin-to-skin and breastfeeding initiated within 30 min.',
      ),
    ];
  }

  static List<PncVisit> get pncVisits {
    return [
      PncVisit(
        id: 'pnc-001',
        patientId: 'p-026',
        pregnancyId: 'preg-002',
        target: 'MOTHER',
        timing: 'Contact 1: First 24 Hours Postpartum',
        visitDate: DateTime(2026, 10, 4, 20, 30),
        workerId: 'w-midwife-1',
        maternalSys: 114,
        maternalDia: 72,
        maternalTemp: 36.8,
        fundalInvolution: 'Well contracted, 2fb below umbilicus',
        lochia: 'NORMAL',
        breastLactation: 'Normal colostrum present',
        perineumStatus: 'Intact',
        familyPlanningCounseling: 'Lactational Amenorrhea Method (LAM) introduced',
        notes: '6-hour post-delivery evaluation in ward. Normal recovery.',
      ),
      PncVisit(
        id: 'pnc-002',
        patientId: 'p-026',
        pregnancyId: 'preg-002',
        target: 'MOTHER',
        timing: 'Contact 2: Day 6 Postpartum',
        visitDate: DateTime(2026, 10, 10, 10, 0),
        workerId: 'w-midwife-1',
        maternalSys: 110,
        maternalDia: 70,
        maternalTemp: 36.6,
        fundalInvolution: 'Normal pelvic involution',
        lochia: 'NORMAL',
        breastLactation: 'Active lactation',
        perineumStatus: 'Healed',
        notes: 'Day 6 routine PNC check. Exclusive breastfeeding reinforced.',
      ),
      PncVisit(
        id: 'pnc-003',
        patientId: 'p-027',
        pregnancyId: 'preg-003',
        target: 'MOTHER',
        timing: 'Contact 1: First 24 Hours Postpartum',
        visitDate: DateTime(2026, 10, 11, 9, 50),
        workerId: 'w-midwife-1',
        maternalSys: 118,
        maternalDia: 76,
        maternalTemp: 36.9,
        fundalInvolution: 'Hard and contracted',
        lochia: 'NORMAL',
        breastLactation: 'Colostrum flowing',
        perineumStatus: 'Intact',
        notes: 'Immediate post-partum care satisfactory.',
      ),
      PncVisit(
        id: 'pnc-004',
        patientId: 'p-028',
        pregnancyId: 'preg-004',
        target: 'MOTHER',
        timing: 'Contact 1: First 24 Hours Postpartum',
        visitDate: DateTime(2026, 10, 19, 4, 30),
        workerId: 'w-midwife-1',
        maternalSys: 120,
        maternalDia: 78,
        maternalTemp: 36.7,
        fundalInvolution: 'Contracted, minimal lochia rubra',
        lochia: 'NORMAL',
        breastLactation: 'Good breast latch',
        perineumStatus: 'Intact',
        notes: 'Baby and mother stable in post-delivery ward.',
      ),
    ];
  }

  // ---------------------------------------------------------------------------
  // 5. CHILD HEALTH & IMMUNISATION (20 Children, 32+ Vaccine Doses)
  // ---------------------------------------------------------------------------
  static List<ChildHealthRecord> get childRecords {
    final list = <ChildHealthRecord>[];
    for (int k = 1; k <= 20; k++) {
      final pid = 'p-${(4 + k).toString().padLeft(3, '0')}';
      list.add(
        ChildHealthRecord(
          id: 'ch-${k.toString().padLeft(3, '0')}',
          patientId: pid,
          visitDate: DateTime(2026, 10, 5 + (k % 15)),
          workerId: 'w-midwife-1',
          weightKg: 4.0 + (k * 0.4),
          heightCm: 52.0 + (k * 1.5),
          muacCm: k == 3 ? 12.0 : 13.8,
          growthStatus: k == 3 ? 'MAM' : 'NORMAL',
          vitaminAGiven: k >= 6,
          dewormingGiven: k >= 12,
          llinVerified: true,
          developmentalNotes: 'Active child. Growth and milestones consistent with age.',
        ),
      );
    }
    return list;
  }

  static List<VaccineDose> get vaccineDoses {
    final list = <VaccineDose>[
      // vd-001 (Preserved)
      const VaccineDose(
        id: 'vd-001',
        patientId: 'p-004',
        vaccineCode: 'BCG',
        doseNumber: 1,
        batchId: 'b-bcg-01',
        batchNumber: 'BCG-2026-09',
        givenDate: '2026-07-21',
        workerId: 'w-midwife-1',
        eligibilityPassed: true,
      ),
      // vd-002 (Preserved)
      const VaccineDose(
        id: 'vd-002',
        patientId: 'p-004',
        vaccineCode: 'OPV_0',
        doseNumber: 1,
        batchId: 'b-opv-01',
        batchNumber: 'OPV-2026-04',
        givenDate: '2026-07-21',
        workerId: 'w-midwife-1',
        eligibilityPassed: true,
      ),
      // vd-003 (Preserved)
      const VaccineDose(
        id: 'vd-003',
        patientId: 'p-004',
        vaccineCode: 'PENTA_1',
        doseNumber: 1,
        batchId: 'b-penta-01',
        batchNumber: 'PEN-2026-11',
        givenDate: '2026-09-02',
        workerId: 'w-midwife-1',
        eligibilityPassed: true,
      ),
    ];

    // Doses administered during October 2026 for GHS EPI Monthly Return
    final vaccines = [
      'BCG', 'OPV_0', 'OPV_1', 'PENTA_1', 'ROTA_1', 'PCV_1',
      'OPV_2', 'PENTA_2', 'ROTA_2', 'PCV_2',
      'OPV_3', 'PENTA_3', 'PCV_3', 'MEASLES_1', 'YELLOW_FEVER'
    ];

    for (int k = 1; k <= 30; k++) {
      final pid = 'p-${(5 + (k % 18)).toString().padLeft(3, '0')}';
      final vCode = vaccines[(k - 1) % vaccines.length];
      final doseNum = vCode.endsWith('_2') ? 2 : (vCode.endsWith('_3') ? 3 : 1);

      list.add(
        VaccineDose(
          id: 'vd-${(k + 3).toString().padLeft(3, '0')}',
          patientId: pid,
          vaccineCode: vCode,
          doseNumber: doseNum,
          batchId: 'b-vac-01',
          batchNumber: 'EPI-2026-${100 + k}',
          givenDate: '2026-10-${((k % 23) + 1).toString().padLeft(2, '0')}',
          workerId: 'w-midwife-1',
          eligibilityPassed: true,
        ),
      );
    }
    return list;
  }

  // ---------------------------------------------------------------------------
  // 6. FAMILY PLANNING, TB & HTC (15 FP, 15 TB, 15 HTC, 8 Syphilis)
  // ---------------------------------------------------------------------------
  static List<FpClientRecord> get fpRecords {
    final list = <FpClientRecord>[];
    final methods = [
      FpMethod.sayanaPress, FpMethod.depoProvera,
      FpMethod.combinedOralPills, FpMethod.progestinOnlyPills,
      FpMethod.implantsJadelle, FpMethod.maleCondoms, FpMethod.femaleCondoms, FpMethod.iud
    ];

    for (int k = 1; k <= 15; k++) {
      final pid = 'p-${(44 + k).toString().padLeft(3, '0')}';
      final isNew = k <= 8; // 8 new acceptors, 7 continuing
      final method = methods[(k - 1) % methods.length];

      list.add(
        FpClientRecord(
          id: 'fp-${k.toString().padLeft(3, '0')}',
          patientId: pid,
          registeredDate: DateTime(2026, 10, (k % 20) + 1),
          workerId: 'w-midwife-1',
          primaryMethod: method,
          acceptorType: isNew ? AcceptorType.newAcceptor : AcceptorType.continuingUser,
          quantityDispensed: method == FpMethod.maleCondoms || method == FpMethod.femaleCondoms ? 30 : (method == FpMethod.combinedOralPills ? 3 : 1),
          batchNumber: 'FP-2026-B$k',
          bloodPressureSys: 114.0 + (k % 12),
          bloodPressureDia: 74.0 + (k % 8),
          weightKg: 56.0 + (k % 15),
          nextAppointmentDate: '2026-12-15',
          notes: 'Counseled on dual protection and side effects. Routine follow-up scheduled.',
        ),
      );
    }
    return list;
  }

  static List<TbScreeningRecord> get tbScreenings {
    final list = <TbScreeningRecord>[];
    for (int k = 1; k <= 15; k++) {
      final pid = 'p-${(60 + k).toString().padLeft(3, '0')}';
      final isPresumptive = k % 2 == 1; // 8 presumptive, 7 negative
      list.add(
        TbScreeningRecord(
          id: 'tb-${k.toString().padLeft(3, '0')}',
          patientId: pid,
          screeningDate: DateTime(2026, 10, (k % 22) + 1),
          workerId: 'w-pa-1',
          coughTwoWeeksOrMore: isPresumptive,
          persistentFever: isPresumptive && k % 3 == 0,
          nightSweats: isPresumptive && k % 4 == 0,
          unexplainedWeightLoss: isPresumptive,
          hemoptysisOrChestPain: isPresumptive && k == 1,
          hasTbContactHistory: k == 1 || k == 5,
          isPresumptiveTb: isPresumptive,
          outcome: isPresumptive ? 'REFERRED_FOR_TESTING' : 'NEGATIVE',
          referralDestination: isPresumptive ? 'Nkwanta District Hospital (GeneXpert Lab)' : null,
          specimenCollected: isPresumptive ? 'SPUTUM_COLLECTED' : null,
          notes: isPresumptive
              ? 'Presumptive pulmonary TB. Sputum specimen collected and referred for GeneXpert.'
              : 'Routine screening negative. General health education provided.',
        ),
      );
    }
    return list;
  }

  static List<HtcRecord> get htcRecords {
    final list = <HtcRecord>[];
    for (int k = 1; k <= 15; k++) {
      final pid = 'p-${(70 + k).toString().padLeft(3, '0')}';
      final isPositive = k == 3 || k == 11; // 2 positives, 13 negatives
      list.add(
        HtcRecord(
          id: 'htc-${k.toString().padLeft(3, '0')}',
          patientId: pid,
          testDate: DateTime(2026, 10, (k % 22) + 1),
          workerId: 'w-pa-1',
          testSetting: 'OPD',
          preTestCounselled: true,
          testKitLotNumber: 'LOT-HIV-2026-${10 + k}',
          screeningResult: isPositive ? 'REACTIVE' : 'NON_REACTIVE',
          confirmatoryResult: isPositive ? 'REACTIVE' : null,
          finalResult: isPositive ? 'POSITIVE' : 'NEGATIVE',
          postTestCounselled: true,
          linkedToArtCare: isPositive,
          partnerTestingStatus: isPositive ? 'PARTNER_INVITED' : null,
          notes: isPositive
              ? 'Confirmed HIV positive. Initiated on same-day ART linkage counseling.'
              : 'Post-test risk reduction counseling completed.',
        ),
      );
    }
    return list;
  }

  static List<SyphilisTestRecord> get syphilisTests {
    final list = <SyphilisTestRecord>[];
    for (int k = 1; k <= 8; k++) {
      final pid = 'p-${(25 + k).toString().padLeft(3, '0')}';
      final isReactive = k == 4;
      list.add(
        SyphilisTestRecord(
          id: 'syp-${k.toString().padLeft(3, '0')}',
          patientId: pid,
          testDate: DateTime(2026, 10, (k % 20) + 1),
          workerId: 'w-midwife-1',
          testKitLotNumber: 'LOT-SYP-2026-0$k',
          result: isReactive ? 'REACTIVE' : 'NON_REACTIVE',
          treatmentInitiated: isReactive,
          partnerTreated: isReactive ? 'PARTNER_TREATED' : null,
          notes: isReactive ? 'Benzathine Penicillin 2.4 MU IM administered stat.' : null,
        ),
      );
    }
    return list;
  }

  // ---------------------------------------------------------------------------
  // 7. REFERRALS & APPOINTMENTS (10 Inbound/Outbound Referrals, 10 Appointments)
  // ---------------------------------------------------------------------------
  static List<ClinicalReferral> get referrals {
    return [
      ClinicalReferral(
        id: 'ref-001',
        encounterId: 'enc-002',
        patientId: 'p-001',
        destination: 'Nkwanta District Hospital',
        reason: 'Severe Pneumonia with Hypoxia (SpO2 89%)',
        clinicalSummary: 'Adult male presenting with respiratory distress, tachypnoea (RR 34/min), bilateral crepitations. Requires admission, chest X-ray and parenteral antibiotic therapy.',
        urgency: 'Emergency',
        referringWorkerId: 'w-pa-1',
        createdAt: DateTime(2026, 10, 9, 9, 20),
        status: 'OPEN',
      ),
      ClinicalReferral(
        id: 'ref-002',
        encounterId: 'enc-ref-01',
        patientId: 'p-096',
        destination: 'Nkwanta District Hospital',
        reason: 'Septic shock with acute respiratory distress',
        clinicalSummary: 'Hypotension BP 80/50, SpO2 88%, severe tachypnoea. Resuscitation with oxygen and crystalloids underway.',
        urgency: 'Emergency',
        referringWorkerId: 'w-pa-1',
        createdAt: DateTime(2026, 10, 13, 14, 30),
        status: 'OPEN',
      ),
      ClinicalReferral(
        id: 'ref-003',
        encounterId: 'enc-ref-02',
        patientId: 'p-097',
        destination: 'Nkwanta District Hospital',
        reason: 'Severe Anaemia in Pregnancy (Hb 6.4 g/dL)',
        clinicalSummary: 'Gravida 3 Para 2 at 32 weeks with severe pallor and ankle oedema. Requires packed cell transfusion.',
        urgency: 'Urgent',
        referringWorkerId: 'w-midwife-1',
        createdAt: DateTime(2026, 10, 14, 11, 0),
        status: 'OPEN',
      ),
      ClinicalReferral(
        id: 'ref-004',
        encounterId: 'enc-tb-01',
        patientId: 'p-061',
        destination: 'Nkwanta District Hospital Chest Clinic',
        reason: 'Presumptive Drug-Resistant TB evaluation',
        clinicalSummary: 'Chronic cough >4 weeks with haemoptysis and night sweats. Sputum GeneXpert requested.',
        urgency: 'Routine',
        referringWorkerId: 'w-pa-1',
        createdAt: DateTime(2026, 10, 5, 10, 30),
        status: 'OPEN',
      ),
      ClinicalReferral(
        id: 'ref-005',
        encounterId: 'enc-opt-01',
        patientId: 'p-075',
        destination: 'Worawora Government Hospital Eye Clinic',
        reason: 'Mature senile cataract with bilateral visual impairment',
        clinicalSummary: 'Visual acuity 6/60 left eye, counting fingers right eye. For surgical cataract extraction.',
        urgency: 'Routine',
        referringWorkerId: 'w-pa-1',
        createdAt: DateTime(2026, 10, 7, 15, 0),
        status: 'OPEN',
      ),
      ClinicalReferral(
        id: 'ref-006',
        encounterId: 'enc-ped-01',
        patientId: 'p-007',
        destination: 'Nkwanta District Hospital Paediatric Ward',
        reason: 'Severe Acute Malnutrition with bilateral pitting oedema',
        clinicalSummary: '2-year-old child with kwashiorkor, lethargy, poor appetite. For nutritional rehabilitation.',
        urgency: 'Emergency',
        referringWorkerId: 'w-pa-1',
        createdAt: DateTime(2026, 10, 12, 11, 45),
        status: 'OPEN',
      ),
      ClinicalReferral(
        id: 'ref-007',
        encounterId: 'enc-surg-01',
        patientId: 'p-082',
        destination: 'Nkwanta District Hospital Surgical Outpatients',
        reason: 'Irreducible right inguinal hernia',
        clinicalSummary: 'Tender right groin swelling for 6 hours. Rule out strangulated hernia.',
        urgency: 'Urgent',
        referringWorkerId: 'w-pa-1',
        createdAt: DateTime(2026, 10, 15, 16, 20),
        status: 'OPEN',
      ),
      ClinicalReferral(
        id: 'ref-008',
        encounterId: 'enc-ob-01',
        patientId: 'p-030',
        destination: 'Nkwanta District Hospital Maternity Unit',
        reason: 'Previous 2 Caesarean Sections in early labour',
        clinicalSummary: 'Gravida 3 Para 2 at 38 weeks with mild uterine contractions. Ineligible for trial of scar at Level B1.',
        urgency: 'Emergency',
        referringWorkerId: 'w-midwife-1',
        createdAt: DateTime(2026, 10, 16, 20, 15),
        status: 'OPEN',
      ),
      ClinicalReferral(
        id: 'ref-009',
        encounterId: 'enc-card-01',
        patientId: 'p-067',
        destination: 'Ho Teaching Hospital Cardiology Unit',
        reason: 'Suspected heart failure with severe bilateral pedal oedema',
        clinicalSummary: 'Hypertensive patient with orthopnoea, raised JVP, S3 gallop. For echocardiography and specialist care.',
        urgency: 'Routine',
        referringWorkerId: 'w-pa-1',
        createdAt: DateTime(2026, 10, 17, 11, 30),
        status: 'OPEN',
      ),
      ClinicalReferral(
        id: 'ref-010',
        encounterId: 'enc-dent-01',
        patientId: 'p-088',
        destination: 'Nkwanta District Hospital Dental Unit',
        reason: 'Severe dental abscess with facial swelling',
        clinicalSummary: 'Lower left molar pericoronitis and cellulitis. Prescribed amoxicillin/metronidazole, urgent dental drainage required.',
        urgency: 'Urgent',
        referringWorkerId: 'w-pa-1',
        createdAt: DateTime(2026, 10, 20, 9, 15),
        status: 'OPEN',
      ),
    ];
  }

  static List<ClinicalAppointment> get appointments {
    final list = <ClinicalAppointment>[];
    for (int k = 1; k <= 10; k++) {
      final pid = 'p-${(70 + k).toString().padLeft(3, '0')}';
      list.add(ClinicalAppointment(
        id: 'app-${k.toString().padLeft(3, '0')}',
        patientId: pid,
        patientName: 'Patient $pid',
        scheduledAt: DateTime(2026, 10, 23 + (k % 6), 9, 0),
        service: k % 3 == 0 ? 'DIABETIC_CLINIC' : (k % 2 == 0 ? 'ANC_CHECK' : 'OPD_FOLLOW_UP'),
        status: 'SCHEDULED',
        notes: 'Routine clinic follow-up',
      ));
    }
    return list;
  }

  // ---------------------------------------------------------------------------
  // 8. INVENTORY & STORES (Level B1 Medicines, Programme Commodities & Lab Supplies)
  // ---------------------------------------------------------------------------
  static List<StockItem> get stockItems {
    return const [
      // Level B1 Essential Medicines
      StockItem(id: 'm-act', name: 'Artemether-Lumefantrine 20/120mg Tabs', category: StockCategory.medicine, nhisEligible: true, unit: 'blisters', reorderLevel: 50),
      StockItem(id: 'm-para', name: 'Paracetamol 500mg Tabs', category: StockCategory.medicine, nhisEligible: true, unit: 'tabs', reorderLevel: 200),
      StockItem(id: 'm-amox', name: 'Amoxicillin 500mg Capsules', category: StockCategory.medicine, nhisEligible: true, unit: 'capsules', reorderLevel: 100),
      StockItem(id: 'm-cipro', name: 'Ciprofloxacin 500mg Tabs', category: StockCategory.medicine, nhisEligible: true, unit: 'tabs', reorderLevel: 50),
      StockItem(id: 'm-amlo', name: 'Amlodipine 5mg Tabs', category: StockCategory.medicine, nhisEligible: true, unit: 'tabs', reorderLevel: 50),
      StockItem(id: 'm-metf', name: 'Metformin 500mg Tabs', category: StockCategory.medicine, nhisEligible: true, unit: 'tabs', reorderLevel: 50),
      StockItem(id: 'm-ors', name: 'Oral Rehydration Salts (Low Osmolarity)', category: StockCategory.medicine, nhisEligible: true, unit: 'sachets', reorderLevel: 100),
      StockItem(id: 'm-zinc', name: 'Zinc Sulfate 20mg Dispersible Tabs', category: StockCategory.medicine, nhisEligible: true, unit: 'tabs', reorderLevel: 100),
      StockItem(id: 'm-metro', name: 'Metronidazole 400mg Tabs', category: StockCategory.medicine, nhisEligible: true, unit: 'tabs', reorderLevel: 50),
      StockItem(id: 'm-cotrim', name: 'Cotrimoxazole 480mg Tabs', category: StockCategory.medicine, nhisEligible: true, unit: 'tabs', reorderLevel: 50),
      StockItem(id: 'm-ibup', name: 'Ibuprofen 400mg Tabs', category: StockCategory.medicine, nhisEligible: true, unit: 'tabs', reorderLevel: 50),
      StockItem(id: 'm-albend', name: 'Albendazole 400mg Chewable Tabs', category: StockCategory.medicine, nhisEligible: true, unit: 'tabs', reorderLevel: 30),
      StockItem(id: 'm-prometh', name: 'Promethazine 25mg Injection / Tabs', category: StockCategory.medicine, nhisEligible: true, unit: 'ampoules', reorderLevel: 20),
      StockItem(id: 'm-multivit', name: 'Multivitamin Syrup 100ml', category: StockCategory.medicine, nhisEligible: true, unit: 'bottles', reorderLevel: 25),
      StockItem(id: 'm-oxyt', name: 'Oxytocin Injection 10 IU/ml', category: StockCategory.medicine, nhisEligible: true, unit: 'ampoules', reorderLevel: 30),
      StockItem(id: 'm-lignocaine', name: 'Lignocaine 2% Injection Vials', category: StockCategory.medicine, nhisEligible: true, unit: 'vials', reorderLevel: 15),

      // Clinical Consumables & Supplies
      StockItem(id: 'c-cotton', name: 'Absorbent Cotton Wool 500g Roll', category: StockCategory.consumable, nhisEligible: false, unit: 'rolls', reorderLevel: 10),
      StockItem(id: 'c-gauze-roll', name: 'Gauze Bandage 7.5cm x 4m Pack', category: StockCategory.consumable, nhisEligible: false, unit: 'packs', reorderLevel: 20),
      StockItem(id: 'c-gauze-swab', name: 'Sterile Gauze Swabs 10x10cm (Pouch of 5)', category: StockCategory.consumable, nhisEligible: false, unit: 'pouches', reorderLevel: 50),
      StockItem(id: 'c-gloves-exam', name: 'Disposable Examination Gloves (Medium, Box of 100)', category: StockCategory.consumable, nhisEligible: false, unit: 'boxes', reorderLevel: 10),
      StockItem(id: 'c-gloves-surg', name: 'Sterile Surgical Gloves (Size 7.5, Pair)', category: StockCategory.consumable, nhisEligible: false, unit: 'pairs', reorderLevel: 30),
      StockItem(id: 'c-syr-2ml', name: 'Disposable Syringes 2ml with 23G Needle', category: StockCategory.consumable, nhisEligible: false, unit: 'pieces', reorderLevel: 100),
      StockItem(id: 'c-syr-5ml', name: 'Disposable Syringes 5ml with 21G Needle', category: StockCategory.consumable, nhisEligible: false, unit: 'pieces', reorderLevel: 100),
      StockItem(id: 'c-syr-10ml', name: 'Disposable Syringes 10ml', category: StockCategory.consumable, nhisEligible: false, unit: 'pieces', reorderLevel: 50),
      StockItem(id: 'c-syr-ad-05', name: 'Auto-Disable (AD) Immunization Syringes 0.5ml', category: StockCategory.consumable, nhisEligible: false, unit: 'pieces', reorderLevel: 100),
      StockItem(id: 'c-syr-ad-005', name: 'Auto-Disable (AD) BCG Syringes 0.05ml', category: StockCategory.consumable, nhisEligible: false, unit: 'pieces', reorderLevel: 50),
      StockItem(id: 'c-cannula-20g', name: 'IV Cannula 20G (Pink)', category: StockCategory.consumable, nhisEligible: false, unit: 'pieces', reorderLevel: 25),
      StockItem(id: 'c-cannula-22g', name: 'IV Cannula 22G (Blue)', category: StockCategory.consumable, nhisEligible: false, unit: 'pieces', reorderLevel: 25),
      StockItem(id: 'c-cannula-24g', name: 'IV Cannula 24G (Yellow - Paediatric)', category: StockCategory.consumable, nhisEligible: false, unit: 'pieces', reorderLevel: 30),
      StockItem(id: 'c-giving-set-adult', name: 'IV Infusion Giving Set (Adult)', category: StockCategory.consumable, nhisEligible: false, unit: 'sets', reorderLevel: 30),
      StockItem(id: 'c-giving-set-paed', name: 'IV Infusion Giving Set (Paediatric / Burette)', category: StockCategory.consumable, nhisEligible: false, unit: 'sets', reorderLevel: 15),
      StockItem(id: 'c-saline-500', name: 'Normal Saline 0.9% 500ml IV Infusion Bottle', category: StockCategory.consumable, nhisEligible: true, unit: 'bottles', reorderLevel: 30),
      StockItem(id: 'c-ringers-500', name: 'Ringer\'s Lactate 500ml IV Infusion Bottle', category: StockCategory.consumable, nhisEligible: true, unit: 'bottles', reorderLevel: 25),
      StockItem(id: 'c-dextrose-500', name: 'Dextrose 5% 500ml IV Infusion Bottle', category: StockCategory.consumable, nhisEligible: true, unit: 'bottles', reorderLevel: 20),
      StockItem(id: 'c-plaster', name: 'Adhesive Plaster Zinc Oxide Roll (7.5cm x 5m)', category: StockCategory.consumable, nhisEligible: false, unit: 'rolls', reorderLevel: 15),
      StockItem(id: 'c-surgical-blades', name: 'Sterile Surgical Blades (Size 21, Box of 100)', category: StockCategory.consumable, nhisEligible: false, unit: 'boxes', reorderLevel: 5),
      StockItem(id: 'c-cord-clamps', name: 'Umbilical Cord Clamps (Pack of 50)', category: StockCategory.consumable, nhisEligible: false, unit: 'packs', reorderLevel: 10),
      StockItem(id: 'c-spirit', name: 'Methylated Spirit 70% 2L Bottle', category: StockCategory.consumable, nhisEligible: false, unit: 'bottles', reorderLevel: 5),
      StockItem(id: 'c-povidone', name: 'Povidone Iodine 10% Antiseptic Solution 500ml', category: StockCategory.consumable, nhisEligible: false, unit: 'bottles', reorderLevel: 8),
      StockItem(id: 'c-chlorhexidine', name: 'Chlorhexidine Digluconate 7.1% (Cord Gel)', category: StockCategory.consumable, nhisEligible: false, unit: 'tubes', reorderLevel: 30),
      StockItem(id: 'c-sharps-box', name: 'Safety Sharps Disposal Box 5L', category: StockCategory.consumable, nhisEligible: false, unit: 'boxes', reorderLevel: 10),
      StockItem(id: 'c-face-masks', name: 'Medical Face Masks (Box of 50)', category: StockCategory.consumable, nhisEligible: false, unit: 'boxes', reorderLevel: 10),

      // Programme Commodities & Vaccines
      StockItem(id: 'm-sp', name: 'Sulfadoxine-Pyrimethamine 500/25mg (IPTp)', category: StockCategory.programmeCommodity, nhisEligible: true, unit: 'blisters', reorderLevel: 60),
      StockItem(id: 'm-ifa', name: 'Iron-Folic Acid (Ferrous Sulfate 200mg + FA 0.4mg)', category: StockCategory.programmeCommodity, nhisEligible: true, unit: 'tabs', reorderLevel: 500),
      StockItem(id: 'm-sayana', name: 'Sayana Press (DMPA-SC 104mg/0.65ml)', category: StockCategory.programmeCommodity, nhisEligible: true, unit: 'prefilled-syringes', reorderLevel: 40),
      StockItem(id: 'm-micro', name: 'Microgynon (Levonorgestrel 0.15mg + Ethinylestradiol 0.03mg)', category: StockCategory.programmeCommodity, nhisEligible: true, unit: 'cycles', reorderLevel: 50),
      StockItem(id: 'm-jadelle', name: 'Jadelle Subdermal Implants (2 rods)', category: StockCategory.programmeCommodity, nhisEligible: true, unit: 'sets', reorderLevel: 15),
      StockItem(id: 'm-condom', name: 'Male Condoms (Gold Circle)', category: StockCategory.programmeCommodity, nhisEligible: true, unit: 'pieces', reorderLevel: 500),
      StockItem(id: 'm-penta', name: 'Pentavalent Vaccine (DTP-HepB-Hib)', category: StockCategory.programmeCommodity, nhisEligible: true, unit: 'vials', reorderLevel: 25),
      StockItem(id: 'm-llin', name: 'Long-Lasting Insecticidal Nets (LLIN)', category: StockCategory.programmeCommodity, nhisEligible: false, unit: 'nets', reorderLevel: 30),

      // Lab Supplies for Level B1 Health Centre
      StockItem(id: 'lab-mal-rdt', name: 'Malaria Pf/Pan Rapid Diagnostic Test Kits', category: StockCategory.labSupply, nhisEligible: true, unit: 'kits', reorderLevel: 100),
      StockItem(id: 'lab-hb-microcuvette', name: 'Hemocue Hb Microcuvettes', category: StockCategory.labSupply, nhisEligible: true, unit: 'cuvettes', reorderLevel: 150),
      StockItem(id: 'lab-urine-strip', name: 'Urinalysis 10-Parameter Dipstick Strips', category: StockCategory.labSupply, nhisEligible: true, unit: 'strips', reorderLevel: 100),
      StockItem(id: 'lab-glucometer-strip', name: 'Blood Glucose Test Strips', category: StockCategory.labSupply, nhisEligible: true, unit: 'strips', reorderLevel: 100),
      StockItem(id: 'lab-hiv-test', name: 'HIV 1/2 Determine Rapid Test Strips', category: StockCategory.labSupply, nhisEligible: true, unit: 'tests', reorderLevel: 80),
      StockItem(id: 'lab-hbsag-test', name: 'Hepatitis B Surface Antigen (HBsAg) Rapid Strips', category: StockCategory.labSupply, nhisEligible: true, unit: 'tests', reorderLevel: 60),
    ];
  }

  static List<StockBatch> get stockBatches {
    return const [
      StockBatch(id: 'b-act-01', itemId: 'm-act', batchNumber: 'ACT-2026-88', expiryDate: '2027-12-31', quantityReceived: 200, quantityRemaining: 165),
      StockBatch(id: 'b-para-01', itemId: 'm-para', batchNumber: 'PAR-2026-02', expiryDate: '2028-06-30', quantityReceived: 1000, quantityRemaining: 840),
      StockBatch(id: 'b-amox-01', itemId: 'm-amox', batchNumber: 'AMX-2026-10', expiryDate: '2027-11-30', quantityReceived: 400, quantityRemaining: 320),
      StockBatch(id: 'b-cipro-01', itemId: 'm-cipro', batchNumber: 'CIP-2026-04', expiryDate: '2028-01-31', quantityReceived: 200, quantityRemaining: 175),
      StockBatch(id: 'b-amlo-01', itemId: 'm-amlo', batchNumber: 'AML-2026-01', expiryDate: '2028-08-31', quantityReceived: 300, quantityRemaining: 240),
      StockBatch(id: 'b-metf-01', itemId: 'm-metf', batchNumber: 'MET-2026-03', expiryDate: '2028-07-31', quantityReceived: 300, quantityRemaining: 210),
      StockBatch(id: 'b-ors-01', itemId: 'm-ors', batchNumber: 'ORS-2026-05', expiryDate: '2028-03-31', quantityReceived: 200, quantityRemaining: 180),
      StockBatch(id: 'b-sp-01', itemId: 'm-sp', batchNumber: 'SP-2026-01', expiryDate: '2027-10-31', quantityReceived: 200, quantityRemaining: 160),
      StockBatch(id: 'b-ifa-01', itemId: 'm-ifa', batchNumber: 'IFA-2026-03', expiryDate: '2027-12-31', quantityReceived: 2000, quantityRemaining: 1540),
      StockBatch(id: 'b-sayana-01', itemId: 'm-sayana', batchNumber: 'SAY-2026-11', expiryDate: '2027-09-30', quantityReceived: 100, quantityRemaining: 82),
      StockBatch(id: 'b-micro-01', itemId: 'm-micro', batchNumber: 'MIC-2026-04', expiryDate: '2028-05-31', quantityReceived: 200, quantityRemaining: 170),
      StockBatch(id: 'b-jadelle-01', itemId: 'm-jadelle', batchNumber: 'JAD-2026-01', expiryDate: '2029-08-31', quantityReceived: 40, quantityRemaining: 35),
      StockBatch(id: 'b-penta-01', itemId: 'm-penta', batchNumber: 'PEN-9941', expiryDate: '2027-06-30', quantityReceived: 100, quantityRemaining: 68),
      StockBatch(id: 'b-oxyt-01', itemId: 'm-oxyt', batchNumber: 'OXY-9902', expiryDate: '2026-11-30', quantityReceived: 100, quantityRemaining: 74),
      // Consumables Batches
      StockBatch(id: 'b-cotton-01', itemId: 'c-cotton', batchNumber: 'COT-2026-01', expiryDate: '2029-12-31', quantityReceived: 25, quantityRemaining: 18),
      StockBatch(id: 'b-gauze-01', itemId: 'c-gauze-roll', batchNumber: 'GAU-2026-05', expiryDate: '2029-06-30', quantityReceived: 50, quantityRemaining: 38),
      StockBatch(id: 'b-gloves-01', itemId: 'c-gloves-exam', batchNumber: 'GLV-2026-12', expiryDate: '2028-10-31', quantityReceived: 40, quantityRemaining: 28),
      StockBatch(id: 'b-syr2-01', itemId: 'c-syr-2ml', batchNumber: 'SYR2-2026-03', expiryDate: '2029-03-31', quantityReceived: 400, quantityRemaining: 320),
      StockBatch(id: 'b-syr5-01', itemId: 'c-syr-5ml', batchNumber: 'SYR5-2026-07', expiryDate: '2029-07-31', quantityReceived: 400, quantityRemaining: 290),
      StockBatch(id: 'b-ad05-01', itemId: 'c-syr-ad-05', batchNumber: 'AD-2026-02', expiryDate: '2029-05-31', quantityReceived: 500, quantityRemaining: 410),
      StockBatch(id: 'b-can22-01', itemId: 'c-cannula-22g', batchNumber: 'CAN-2026-08', expiryDate: '2028-11-30', quantityReceived: 80, quantityRemaining: 60),
      StockBatch(id: 'b-give-01', itemId: 'c-giving-set-adult', batchNumber: 'GIV-2026-04', expiryDate: '2029-01-31', quantityReceived: 60, quantityRemaining: 44),
      StockBatch(id: 'b-saline-01', itemId: 'c-saline-500', batchNumber: 'SAL-2026-10', expiryDate: '2028-09-30', quantityReceived: 100, quantityRemaining: 75),
      StockBatch(id: 'b-ringers-01', itemId: 'c-ringers-500', batchNumber: 'RNG-2026-09', expiryDate: '2028-08-31', quantityReceived: 80, quantityRemaining: 55),
      StockBatch(id: 'b-spirit-01', itemId: 'c-spirit', batchNumber: 'SPT-2026-01', expiryDate: '2029-12-31', quantityReceived: 15, quantityRemaining: 12),
      StockBatch(id: 'b-povidone-01', itemId: 'c-povidone', batchNumber: 'POV-2026-06', expiryDate: '2028-12-31', quantityReceived: 20, quantityRemaining: 14),
      StockBatch(id: 'b-cord-01', itemId: 'c-cord-clamps', batchNumber: 'CRD-2026-02', expiryDate: '2030-01-31', quantityReceived: 25, quantityRemaining: 20),
      StockBatch(id: 'b-sharps-01', itemId: 'c-sharps-box', batchNumber: 'SHP-2026-01', expiryDate: '2031-12-31', quantityReceived: 25, quantityRemaining: 18),
      // Diagnostics
      StockBatch(id: 'b-rdt-01', itemId: 'lab-mal-rdt', batchNumber: 'RDT-4421', expiryDate: '2027-04-30', quantityReceived: 300, quantityRemaining: 240),
      StockBatch(id: 'b-cuv-01', itemId: 'lab-hb-microcuvette', batchNumber: 'CUV-1092', expiryDate: '2027-08-31', quantityReceived: 400, quantityRemaining: 310),
      StockBatch(id: 'b-strip-01', itemId: 'lab-urine-strip', batchNumber: 'URI-8812', expiryDate: '2027-05-31', quantityReceived: 200, quantityRemaining: 160),
    ];
  }

  // ---------------------------------------------------------------------------
  // 8B. STOCK TRANSACTIONS (October 2026 GHS Service Delivery)
  // ---------------------------------------------------------------------------
  static List<StockTransaction> get stockTransactions {
    return [
      // Malaria ACTs & RDTs
      StockTransaction(
        id: 'stx-mal-01',
        type: StockTransactionType.receipt,
        itemId: 'm-act',
        batchId: 'b-act-01',
        quantity: 100,
        at: DateTime(2026, 10, 2, 8, 0),
        workerId: 'w-pa-1',
        idempotencyKey: 'rcv-act-20261002',
      ),
      StockTransaction(
        id: 'stx-mal-02',
        type: StockTransactionType.dispense,
        itemId: 'm-act',
        batchId: 'b-act-01',
        quantity: 42,
        at: DateTime(2026, 10, 15, 14, 0),
        workerId: 'w-pa-1',
        idempotencyKey: 'disp-act-20261015',
      ),
      StockTransaction(
        id: 'stx-sp-01',
        type: StockTransactionType.receipt,
        itemId: 'm-sp',
        batchId: 'b-sp-01',
        quantity: 150,
        at: DateTime(2026, 10, 1, 9, 0),
        workerId: 'w-midwife-1',
        idempotencyKey: 'rcv-sp-20261001',
      ),
      StockTransaction(
        id: 'stx-sp-02',
        type: StockTransactionType.dispense,
        itemId: 'm-sp',
        batchId: 'b-sp-01',
        quantity: 28,
        at: DateTime(2026, 10, 20, 11, 0),
        workerId: 'w-midwife-1',
        idempotencyKey: 'disp-sp-20261020',
      ),
      StockTransaction(
        id: 'stx-rdt-01',
        type: StockTransactionType.dispense,
        itemId: 'lab-mal-rdt',
        batchId: 'b-rdt-01',
        quantity: 60,
        at: DateTime(2026, 10, 18, 12, 0),
        workerId: 'w-pa-1',
        idempotencyKey: 'disp-rdt-20261018',
      ),

      // Family Planning Commodities
      StockTransaction(
        id: 'stx-fp-depo-01',
        type: StockTransactionType.receipt,
        itemId: 'm-sayana',
        batchId: 'b-sayana-01',
        quantity: 50,
        at: DateTime(2026, 10, 3, 10, 0),
        workerId: 'w-cho-1',
        idempotencyKey: 'rcv-depo-20261003',
      ),
      StockTransaction(
        id: 'stx-fp-depo-02',
        type: StockTransactionType.dispense,
        itemId: 'm-sayana',
        batchId: 'b-sayana-01',
        quantity: 42,
        at: DateTime(2026, 10, 22, 15, 0),
        workerId: 'w-cho-1',
        idempotencyKey: 'disp-depo-20261022',
      ),
      StockTransaction(
        id: 'stx-fp-micro-01',
        type: StockTransactionType.receipt,
        itemId: 'm-micro',
        batchId: 'b-micro-01',
        quantity: 60,
        at: DateTime(2026, 10, 3, 10, 0),
        workerId: 'w-cho-1',
        idempotencyKey: 'rcv-micro-20261003',
      ),
      StockTransaction(
        id: 'stx-fp-micro-02',
        type: StockTransactionType.dispense,
        itemId: 'm-micro',
        batchId: 'b-micro-01',
        quantity: 55,
        at: DateTime(2026, 10, 24, 16, 0),
        workerId: 'w-cho-1',
        idempotencyKey: 'disp-micro-20261024',
      ),
      StockTransaction(
        id: 'stx-fp-jadelle-01',
        type: StockTransactionType.dispense,
        itemId: 'm-jadelle',
        batchId: 'b-jadelle-01',
        quantity: 8,
        at: DateTime(2026, 10, 16, 11, 30),
        workerId: 'w-midwife-1',
        idempotencyKey: 'disp-jadelle-20261016',
      ),
      StockTransaction(
        id: 'stx-fp-condom-01',
        type: StockTransactionType.dispense,
        itemId: 'm-condom',
        batchId: 'b-condom-01',
        quantity: 280,
        at: DateTime(2026, 10, 25, 9, 0),
        workerId: 'w-cho-1',
        idempotencyKey: 'disp-condom-20261025',
      ),
    ];
  }

  // ---------------------------------------------------------------------------
  // 9. FINANCE & CASH FLOW TRANSACTIONS
  // ---------------------------------------------------------------------------
  static List<FinanceTransaction> get financeTransactions {
    return [
      FinanceTransaction(
        id: 'ft-hc-inc-01',
        date: DateTime(2026, 10, 1),
        type: FinanceType.income,
        category: FinanceCategory.nhisReimbursement,
        amountGhs: 8450.00,
        paymentMethod: PaymentMethod.bankTransfer,
        referenceNumber: 'NHIA-HC-2026-08',
        payerOrPayee: 'National Health Insurance Authority (NHIA)',
        description: 'August 2026 Health Centre Level B1 Approved Claims Reimbursement',
        recordedBy: 'Emmanuel Boateng',
        recordedAt: DateTime(2026, 10, 1, 15, 0),
      ),
      FinanceTransaction(
        id: 'ft-hc-inc-02',
        date: DateTime(2026, 10, 3),
        type: FinanceType.income,
        category: FinanceCategory.igfUserFees,
        amountGhs: 640.00,
        paymentMethod: PaymentMethod.cash,
        referenceNumber: 'IGF-HC-4410',
        payerOrPayee: 'OPD Walk-in Clients',
        description: 'Level B1 Outpatient registration and consultation cash user fees',
        recordedBy: 'Emmanuel Boateng',
        recordedAt: DateTime(2026, 10, 3, 16, 30),
      ),
      FinanceTransaction(
        id: 'ft-hc-inc-03',
        date: DateTime(2026, 10, 5),
        type: FinanceType.income,
        category: FinanceCategory.igfUserFees,
        amountGhs: 420.00,
        paymentMethod: PaymentMethod.cash,
        referenceNumber: 'LAB-HC-1002',
        payerOrPayee: 'Laboratory Clients',
        description: 'Non-NHIS laboratory user fees (Widal, hCG, HCV tests)',
        recordedBy: 'Emmanuel Boateng',
        recordedAt: DateTime(2026, 10, 5, 14, 0),
      ),
      FinanceTransaction(
        id: 'ft-hc-inc-04',
        date: DateTime(2026, 10, 7),
        type: FinanceType.income,
        category: FinanceCategory.donations,
        amountGhs: 2500.00,
        paymentMethod: PaymentMethod.bankTransfer,
        referenceNumber: 'DON-ROTARY-2026',
        payerOrPayee: 'Rotary Club of Hohoe',
        description: 'Maternal health donation towards maternity ward oxygen concentrator',
        recordedBy: 'Emmanuel Boateng',
        recordedAt: DateTime(2026, 10, 7, 11, 0),
      ),
      FinanceTransaction(
        id: 'ft-hc-inc-05',
        date: DateTime(2026, 10, 9),
        type: FinanceType.income,
        category: FinanceCategory.subventionGovt,
        amountGhs: 1200.00,
        paymentMethod: PaymentMethod.bankTransfer,
        referenceNumber: 'DHD-HC-2026-Q4',
        payerOrPayee: 'District Health Directorate (DHD)',
        description: 'Government administrative subvention grant allocation',
        recordedBy: 'Emmanuel Boateng',
        recordedAt: DateTime(2026, 10, 9, 10, 15),
      ),
      // Disbursements
      FinanceTransaction(
        id: 'ft-hc-exp-01',
        date: DateTime(2026, 10, 2),
        type: FinanceType.expenditure,
        category: FinanceCategory.referralTransportFuel,
        amountGhs: 350.00,
        paymentMethod: PaymentMethod.cash,
        referenceNumber: 'FUEL-HC-201',
        payerOrPayee: 'TotalEnergies Service Station',
        description: 'Fuel for facility pick-up and emergency referrals to District Hospital',
        recordedBy: 'Emmanuel Boateng',
        recordedAt: DateTime(2026, 10, 2, 18, 0),
      ),
      FinanceTransaction(
        id: 'ft-hc-exp-02',
        date: DateTime(2026, 10, 4),
        type: FinanceType.expenditure,
        category: FinanceCategory.medicinesProcurement,
        amountGhs: 3200.00,
        paymentMethod: PaymentMethod.cheque,
        referenceNumber: 'CHQ-HC-0089',
        payerOrPayee: 'Regional Medical Store (RMS) Ho',
        description: 'Essential medicines Level B1 monthly procurement',
        recordedBy: 'Emmanuel Boateng',
        recordedAt: DateTime(2026, 10, 4, 12, 30),
      ),
      FinanceTransaction(
        id: 'ft-hc-exp-03',
        date: DateTime(2026, 10, 6),
        type: FinanceType.expenditure,
        category: FinanceCategory.consumablesProcurement,
        amountGhs: 780.00,
        paymentMethod: PaymentMethod.momo,
        referenceNumber: 'MM-HC-8812',
        payerOrPayee: 'Ghana Medix Supplies',
        description: 'Restocking cannula, IV giving sets, sterile gloves and surgical blades',
        recordedBy: 'Emmanuel Boateng',
        recordedAt: DateTime(2026, 10, 6, 15, 0),
      ),
      FinanceTransaction(
        id: 'ft-hc-exp-04',
        date: DateTime(2026, 10, 8),
        type: FinanceType.expenditure,
        category: FinanceCategory.utilities,
        amountGhs: 450.00,
        paymentMethod: PaymentMethod.momo,
        referenceNumber: 'ECG-HC-9921',
        payerOrPayee: 'Electricity Company of Ghana (ECG)',
        description: 'Monthly electricity prepaid tariff for clinical wards and vaccine fridge',
        recordedBy: 'Emmanuel Boateng',
        recordedAt: DateTime(2026, 10, 8, 9, 30),
      ),
      FinanceTransaction(
        id: 'ft-hc-exp-05',
        date: DateTime(2026, 10, 10),
        type: FinanceType.expenditure,
        category: FinanceCategory.maintenanceRepairs,
        amountGhs: 550.00,
        paymentMethod: PaymentMethod.cash,
        referenceNumber: 'REP-HC-12',
        payerOrPayee: 'Volta Water Solutions',
        description: 'Plumbing repairs and water pumping machine maintenance',
        recordedBy: 'Emmanuel Boateng',
        recordedAt: DateTime(2026, 10, 10, 14, 45),
      ),
    ];
  }

  // ---------------------------------------------------------------------------
  // 9. NHIS CLAIMS (15 Level B1 Health Centre Claims)
  // ---------------------------------------------------------------------------
  static List<NhisClaimDraft> get claimDrafts {
    final list = <NhisClaimDraft>[];
    for (int k = 1; k <= 15; k++) {
      final pid = 'p-${(80 + k).toString().padLeft(3, '0')}';
      list.add(NhisClaimDraft(
        id: 'clm-${k.toString().padLeft(3, '0')}',
        encounterId: 'enc-mal-${k.toString().padLeft(2, '0')}',
        patientId: pid,
        patientFullName: 'Patient $pid',
        nhisNumber: 'NHIS-${(88000000 + k * 1111)}',
        cccNumber: 'CCC-2026-${(100 + k)}',
        visitDate: DateTime(2026, 10, 2 + k),
        primaryDiagnosisCode: 'B54',
        primaryDiagnosisName: 'Uncomplicated Malaria',
        gdrgCandidate: 'OPD-B1-MAL-01',
        folderNumber: 'HC-${(80 + k).toString().padLeft(5, '0')}',
        dateOfBirth: '1995-04-12',
        gender: k % 2 == 0 ? 'Female' : 'Male',
        facilityName: 'Nkwanta Health Centre',
        facilityCode: 'HC-NKW-01',
        facilityLevel: 'Level B1 (Health Centre)',
        items: const [
          NhisClaimItem(itemCode: 'SRV-OPD-B1', description: 'Level B1 Consultation (Health Centre)', category: 'SERVICE', quantity: 1, unitPriceGhs: 18.0, totalAmountGhs: 18.0),
          NhisClaimItem(itemCode: '32710-6', description: 'Malaria Rapid Diagnostic Test (RDT)', category: 'INVESTIGATION', quantity: 1, unitPriceGhs: 8.0, totalAmountGhs: 8.0),
          NhisClaimItem(itemCode: 'm-act', description: 'Artemether-Lumefantrine 20/120mg Tabs', category: 'MEDICINE', quantity: 24, unitPriceGhs: 0.90, totalAmountGhs: 21.6),
          NhisClaimItem(itemCode: 'm-para', description: 'Paracetamol 500mg Tabs', category: 'MEDICINE', quantity: 18, unitPriceGhs: 0.15, totalAmountGhs: 2.7),
        ],
        totalClaimGhs: 50.3,
        validationStatus: 'VALIDATED',
        validationMessages: const ['Level B1 tariffs, CCC code, and medicine quantities verified.'],
      ));
    }
    return list;
  }
}
