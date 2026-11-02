import '../../opd/domain/encounter.dart';

/// OPD-only calculation rules ported from the existing ClinicOS GHS reporting
/// implementation. This prepares reviewable outputs; it does not send data to
/// DHIMS2 or claim an approved DHIMS2 API mapping.
abstract final class OpdDhims2Reports {
  static const ageBands = <String>[
    '<28 days',
    '1-11 months',
    '1-4 years',
    '5-9 years',
    '10-14 years',
    '15-17 years',
    '18-19 years',
    '20-34 years',
    '35-49 years',
    '50-59 years',
    '60-69 years',
    '70+ years',
  ];

  /// Kept in the same order and wording as ClinicOS's monthly morbidity form.
  static const morbidityGroups = <MorbidityGroup>[
    MorbidityGroup('Communicable immunizable', [
      'AFP (Polio)',
      'Meningitis',
      'Neo-Natal Tetanus',
      'Pertussis (Whooping Cough)',
      'Diphteria',
      'Measles',
      'Yellow Fever (YF)',
      'Tetanus',
      'Tuberculosis',
    ]),
    MorbidityGroup('Communicable non-immunizable', [
      'Uncomplicated Malaria suspected',
      'Uncomplicated Malaria Suspected Tested',
      'Uncomplicated Malaria Tested Positive',
      'Uncomplicated Malaria not tested but treated as malaria',
      'Uncomplicated Malaria Cases Tested Negative but Treated as Malaria',
      'Uncomplicated Malaria in Pregnancy suspected',
      'Uncomplicated Malaria in Pregnancy Suspected Tested',
      'Uncomplicated Malaria in Pregnancy tested positive',
      'Uncomplicated Malaria in Pregnacy not tested but treated as malaria',
      'Uncomplicated Malaria in Pregnancy Tested Negative but Treated as Malaria',
      'Severe Malaria (Lab-Confirmed)',
      'Severe Malaria (Non-Lab-Confirmed)',
      'Typhoid Fever',
      'Suspected Cholera',
      'Diarrhoea Diseases',
      'Viral Hepatitis',
      'Schistosomiasis (Bilhazia)',
      'Suspected Guinea Worm',
      'Onchocerciasis',
      'Buruli Ulcer',
      'Leprosy',
      'HIV/AIDS Related conditions',
      'Mumps',
      'Intestinal Worms',
      'Chicken Pox',
      'Upper Respiratory Tract Infections',
      'Pneumonia',
      'Septiceamia',
    ]),
    MorbidityGroup('Non-Communicable Diseases', [
      'Malnutrition',
      'Obesity',
      'Anaemia',
      'Other Nutritional Diseases',
      'Hypertension',
      'Cardiac Diseases',
      'Stroke',
      'Diabetes Mellitus',
      'Rheumatism / Other Joint Pains/ Arthritis',
      'Sickle Cell Disease',
      'Asthma',
      'Chronic Obstructed Pulmonary Disease (COPD)',
      'Breast Cancer',
      'Cervical Cancer',
      'Lymphoma',
      'Prostate Cancer',
      'Hepatocellular Carcinoma',
      'All Other Cancers',
    ]),
    MorbidityGroup('Mental Health Conditions', [
      'Schizophrenia',
      'Acute Psychotic Disorder',
      'Mono Symptoms Delusion',
      'Depression',
      'Substance Abuse',
      'Epilepsy',
      'Autism',
      'Mental Retardation',
      'Attention Deficit Hyperactivity Disorder',
      'Conversion Disorders',
      'Post Traumatic Stress Syndrome',
      'Generalized Anxiety',
      'Other Anxiety Disorders',
      'Neurosis',
    ]),
    MorbidityGroup('Specialized Conditions', [
      'Acute Eye Infection',
      'Cataract',
      'Trachoma',
      'Otitis Media',
      'Other Acute Ear infection',
      'Dental Caries',
      'Dental Swellings',
      'Traumtic Conditions (Oral and Maxillofacial Region)',
      'Peridontal diseases',
      'Cerebral Palsy',
      'liver diseases',
      'Acute Urinary Tract Infection',
      'Skin Diseases',
      'Ulcer',
      'Kidney Related Diseases',
      'Other Oral Conditions',
    ]),
    MorbidityGroup('Obstetrics & Gynaecological Conditions', [
      'Gynaecological conditions',
      'Pregnancy Related Complications',
      'Anaemia in Pregnancy',
    ]),
    MorbidityGroup('Reproductive Tract Diseases', [
      'Gonorrhoea',
      'Genital Ulcer',
      'Vaginal Discharge',
      'Urethral Discharge',
      'Other diseases of the Male reproductive system',
      'Other diseases of the Female reproductive system',
    ]),
    MorbidityGroup('Injuries and Others', [
      'Transport injuries (Road Traffic Accidents)',
      'Home Injuries (Home Accidents and Injuries)',
      'Occupational/Industrial Injuries Burns',
      'Poisoning (Occupational Poisoning)',
      'Dog bite',
      'Human bites',
      'Snake Bite',
      'Sexual Abuse',
      'Domestic Violence',
      'Pyrexia of unknown origin PUO (not Malaria)',
      'Brought in Dead',
      'Other Animal Bites',
      'All other Diseases',
    ]),
    MorbidityGroup('Re-Attendances and Referrals', [
      'Re-Attendances',
      'Referrals',
    ]),
  ];

  static const _icd10ToCondition = <String, String>{
    'A80.9': 'AFP (Polio)',
    'A39.9': 'Meningitis',
    'A33': 'Neo-Natal Tetanus',
    'A37.9': 'Pertussis (Whooping Cough)',
    'A36.9': 'Diphteria',
    'B05.9': 'Measles',
    'A95.9': 'Yellow Fever (YF)',
    'A35': 'Tetanus',
    'B54': 'Uncomplicated Malaria suspected',
    'B54.0': 'Uncomplicated Malaria Tested Positive',
    'A09.0': 'Diarrhoea Diseases',
    'J18.9': 'Pneumonia',
    'A41.9': 'Septiceamia',
    'I10.0': 'Hypertension',
    'E11.9': 'Diabetes Mellitus',
    'G40.9': 'Epilepsy',
    'F32.9': 'Depression',
    'A54.9': 'Gonorrhoea',
    'N76.0': 'Vaginal Discharge',
    'N34.1': 'Urethral Discharge',
    'A63.0': 'Genital Ulcer',
    'Z35.9': 'Pregnancy Related Complications',
    'B65.9': 'Schistosomiasis (Bilhazia)',
    'B73': 'Onchocerciasis',
    'A46.1': 'Buruli Ulcer',
    'J44.9': 'Chronic Obstructed Pulmonary Disease (COPD)',
    'D57.1': 'Sickle Cell Disease',
    'H66.9': 'Otitis Media',
    'H10.0': 'Acute Eye Infection',
    'H26.9': 'Cataract',
    'K02.9': 'Dental Caries',
    'N28.9': 'Kidney Related Diseases',
  };

  static int ageOn(String dob, DateTime on) {
    final birth = DateTime.tryParse(dob);
    if (birth == null) {
      return -1;
    }
    var years = on.year - birth.year;
    if (on.month < birth.month ||
        (on.month == birth.month && on.day < birth.day)) {
      years--;
    }
    return years;
  }

  static int ageBandFor(String dob, DateTime on) {
    final birth = DateTime.tryParse(dob);
    final years = ageOn(dob, on);
    if (birth == null || years < 0) {
      return -1;
    }
    final days = on.difference(birth).inDays;
    if (days < 28) {
      return 0;
    }
    if (years == 0) {
      return 1;
    }
    if (years <= 4) {
      return 2;
    }
    if (years <= 9) {
      return 3;
    }
    if (years <= 14) {
      return 4;
    }
    if (years <= 17) {
      return 5;
    }
    if (years <= 19) {
      return 6;
    }
    if (years <= 34) {
      return 7;
    }
    if (years <= 49) {
      return 8;
    }
    if (years <= 59) {
      return 9;
    }
    if (years <= 69) {
      return 10;
    }
    return 11;
  }

  static List<Encounter> completedInMonth(
    List<Encounter> all,
    DateTime month,
  ) {
    // An amended encounter retains its ID. Report only its latest saved form,
    // never both an older and newer representation.
    final byId = <String, Encounter>{};
    for (final encounter in all) {
      if (encounter.isDraft ||
          encounter.completedAt.year != month.year ||
          encounter.completedAt.month != month.month) {
        continue;
      }
      final prior = byId[encounter.id];
      if (prior == null || encounter.completedAt.isAfter(prior.completedAt)) {
        byId[encounter.id] = encounter;
      }
    }
    return byId.values.toList();
  }

  /// One patient is counted once each calendar day in the attendance statement.
  static List<Encounter> uniqueDailyAttendance(List<Encounter> entries) {
    final seen = <String>{};
    return entries
        .where(
          (e) => seen.add(
            '${e.patientId}:${e.completedAt.year}-${e.completedAt.month}-${e.completedAt.day}',
          ),
        )
        .toList();
  }

  /// New morbidity is independent of attendance and referral direction. One
  /// encounter can report a new principal diagnosis and new additional
  /// diagnoses, while also being a re-attendance or an inbound referral.
  static Iterable<String> morbidityConditions(Encounter encounter) sync* {
    final reported = <String>{};
    if (_principalIsNew(encounter)) {
      reported.add(_conditionFor(
        icd10Code: encounter.icd10Code,
        diagnosis: encounter.diagnosis,
      ));
    }
    for (final diagnosis in encounter.additionalDiagnoses) {
      if (diagnosis.status != 'NEW') continue;
      reported.add(_conditionFor(
        icd10Code: diagnosis.icd10Code,
        diagnosis: diagnosis.diagnosis,
      ));
    }
    yield* reported;
  }

  static bool isReattendance(Encounter encounter) =>
      encounter.caseClassification == 'RE_ATTENDANCE' ||
      !_principalIsNew(encounter) ||
      encounter.additionalDiagnoses
          .any((diagnosis) => diagnosis.status != 'NEW');

  static bool isInboundReferral(Encounter encounter) =>
      encounter.referralDirection == 'INBOUND';

  static bool isUnmappedNewDiagnosis(
          {String? icd10Code, required String diagnosis}) =>
      _conditionFor(icd10Code: icd10Code, diagnosis: diagnosis) ==
      'All other Diseases';

  static bool _principalIsNew(Encounter encounter) =>
      encounter.principalDiagnosisStatus == null
          ? encounter.caseClassification == 'NEW'
          : encounter.principalDiagnosisStatus == 'NEW';

  static String _conditionFor({String? icd10Code, required String diagnosis}) {
    final code = icd10Code?.trim().toUpperCase();
    if (code != null && _icd10ToCondition.containsKey(code)) {
      return _icd10ToCondition[code]!;
    }
    final diagnosisText = diagnosis.toLowerCase();
    const terms = <String, String>{
      'malaria': 'Uncomplicated Malaria suspected',
      'pneumonia': 'Pneumonia',
      'hypertension': 'Hypertension',
      'diabetes': 'Diabetes Mellitus',
      'diarrh': 'Diarrhoea Diseases',
      'respiratory': 'Upper Respiratory Tract Infections',
      'typhoid': 'Typhoid Fever',
      'anaemia': 'Anaemia',
      'anemia': 'Anaemia',
      'asthma': 'Asthma',
      'urinary tract': 'Acute Urinary Tract Infection',
    };
    for (final entry in terms.entries) {
      if (diagnosisText.contains(entry.key)) return entry.value;
    }
    return 'All other Diseases';
  }

  static String? nhisClassFor(
    Encounter encounter,
    Map<String, String> gdrgByEncounter,
  ) =>
      gdrgByEncounter[encounter.id];
}

class MorbidityGroup {
  final String name;
  final List<String> conditions;
  const MorbidityGroup(this.name, this.conditions);
}

class AttendanceCell {
  final int ageBand;
  final bool insured;
  final bool isNew;
  final String sex;
  const AttendanceCell(this.ageBand, this.insured, this.isNew, this.sex);
  String get key =>
      '${insured ? 'ins' : 'non'}_${isNew ? 'new' : 'old'}_${sex == 'Male' ? 'm' : 'f'}';
}
