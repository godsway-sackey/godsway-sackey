import 'package:meta/meta.dart';

enum ScreeningAnswer {
  yes('Yes'),
  no('No'),
  unknown('Unknown');

  final String label;
  const ScreeningAnswer(this.label);

  static ScreeningAnswer? fromString(String? val) {
    if (val == null) return null;
    for (final a in values) {
      if (a.label.toLowerCase() == val.trim().toLowerCase()) return a;
    }
    return null;
  }
}

@immutable
class Observations {
  final double? temperatureC;
  final int? pulseBpm;
  final int? systolic;
  final int? diastolic;
  final double? weightKg;
  final double? heightCm;
  final int? respiratoryRate;
  final int? spo2;
  final double? bloodGlucose;

  const Observations({
    this.temperatureC,
    this.pulseBpm,
    this.systolic,
    this.diastolic,
    this.weightKg,
    this.heightCm,
    this.respiratoryRate,
    this.spo2,
    this.bloodGlucose,
  });

  bool get hasAny =>
      temperatureC != null ||
      pulseBpm != null ||
      systolic != null ||
      diastolic != null ||
      weightKg != null ||
      heightCm != null ||
      respiratoryRate != null ||
      spo2 != null ||
      bloodGlucose != null;

  Map<String, dynamic> toJson() => {
        if (temperatureC != null) 'temperatureC': temperatureC,
        if (pulseBpm != null) 'pulseBpm': pulseBpm,
        if (systolic != null) 'systolic': systolic,
        if (diastolic != null) 'diastolic': diastolic,
        if (weightKg != null) 'weightKg': weightKg,
        if (heightCm != null) 'heightCm': heightCm,
        if (respiratoryRate != null) 'respiratoryRate': respiratoryRate,
        if (spo2 != null) 'spo2': spo2,
        if (bloodGlucose != null) 'bloodGlucose': bloodGlucose,
      };

  factory Observations.fromJson(Map<String, dynamic> json) => Observations(
        temperatureC: (json['temperatureC'] as num?)?.toDouble() ??
            (json['temp'] as num?)?.toDouble(),
        pulseBpm: (json['pulseBpm'] as num?)?.toInt() ??
            (json['hr'] as num?)?.toInt(),
        systolic: (json['systolic'] as num?)?.toInt() ??
            (json['bp_sys'] as num?)?.toInt(),
        diastolic: (json['diastolic'] as num?)?.toInt() ??
            (json['bp_dia'] as num?)?.toInt(),
        weightKg: (json['weightKg'] as num?)?.toDouble() ??
            (json['weight'] as num?)?.toDouble(),
        heightCm: (json['heightCm'] as num?)?.toDouble(),
        respiratoryRate: (json['respiratoryRate'] as num?)?.toInt() ??
            (json['rr'] as num?)?.toInt(),
        spo2: (json['spo2'] as num?)?.toInt(),
        bloodGlucose: (json['bloodGlucose'] as num?)?.toDouble(),
      );
}

@immutable
class SymptomsScreening {
  final ScreeningAnswer? fever;
  final ScreeningAnswer? coughTwoWeeks;
  final ScreeningAnswer? weightLoss;
  final ScreeningAnswer? dangerSigns;

  const SymptomsScreening({
    this.fever,
    this.coughTwoWeeks,
    this.weightLoss,
    this.dangerSigns,
  });

  Map<String, dynamic> toJson() => {
        if (fever != null) 'fever': fever!.label,
        if (coughTwoWeeks != null) 'coughTwoWeeks': coughTwoWeeks!.label,
        if (weightLoss != null) 'weightLoss': weightLoss!.label,
        if (dangerSigns != null) 'dangerSigns': dangerSigns!.label,
      };

  factory SymptomsScreening.fromJson(Map<String, dynamic> json) =>
      SymptomsScreening(
        fever: ScreeningAnswer.fromString(json['fever'] as String?),
        coughTwoWeeks: ScreeningAnswer.fromString(
          json['coughTwoWeeks'] as String?,
        ),
        weightLoss: ScreeningAnswer.fromString(json['weightLoss'] as String?),
        dangerSigns: ScreeningAnswer.fromString(json['dangerSigns'] as String?),
      );
}

@immutable
class PointOfCareTests {
  final String malariaRdt; // 'NOT_DONE' | 'NEGATIVE' | 'POSITIVE' | 'INVALID'
  final String
      urineProtein; // 'NOT_DONE' | 'NIL' | 'TRACE' | '1+' | '2+' | '3+'
  final String urineGlucose; // 'NOT_DONE' | 'NIL' | '1+' | '2+' | '3+'
  final String uptResult; // 'NOT_DONE' | 'NEGATIVE' | 'POSITIVE'
  final String? hbEstimation;

  const PointOfCareTests({
    this.malariaRdt = 'NOT_DONE',
    this.urineProtein = 'NOT_DONE',
    this.urineGlucose = 'NOT_DONE',
    this.uptResult = 'NOT_DONE',
    this.hbEstimation,
  });

  Map<String, dynamic> toJson() => {
        'malariaRdt': malariaRdt,
        'urineProtein': urineProtein,
        'urineGlucose': urineGlucose,
        'uptResult': uptResult,
        if (hbEstimation != null) 'hbEstimation': hbEstimation,
      };

  factory PointOfCareTests.fromJson(Map<String, dynamic> json) =>
      PointOfCareTests(
        malariaRdt: json['malariaRdt'] as String? ?? 'NOT_DONE',
        urineProtein: json['urineProtein'] as String? ?? 'NOT_DONE',
        urineGlucose: json['urineGlucose'] as String? ?? 'NOT_DONE',
        uptResult: json['uptResult'] as String? ?? 'NOT_DONE',
        hbEstimation: json['hbEstimation'] as String?,
      );
}

abstract final class CommonOpdPresets {
  static const List<String> complaints = [
    'Fever and chills',
    'Headache and generalized body pains',
    'Cough and chest tightness',
    'Diarrhoea and watery stools',
    'Vomiting and nausea',
    'Abdominal pain / cramps',
    'Skin rash and itching',
    'Physical injury / minor wound / cut',
    'Joint and muscular pains',
    'Difficulty breathing / wheezing',
  ];

  static const List<Map<String, String>> diagnoses = [
    {'code': 'B54', 'label': 'Uncomplicated Malaria', 'gdrg': 'MAL01'},
    {
      'code': 'J06.9',
      'label': 'Upper Respiratory Tract Infection (URTI)',
      'gdrg': 'RES01',
    },
    {
      'code': 'A09',
      'label': 'Acute Diarrhoeal Disease / Gastroenteritis',
      'gdrg': 'GIA01',
    },
    {
      'code': 'L30.9',
      'label': 'Dermatitis / Skin Sepsis / Fungal Infection',
      'gdrg': 'SKN01',
    },
    {
      'code': 'T14.1',
      'label': 'Minor Wound / Laceration / Soft Tissue Trauma',
      'gdrg': 'TRM01',
    },
    {'code': 'J18.9', 'label': 'Pneumonia (Non-severe)', 'gdrg': 'PNE01'},
    {
      'code': 'N39.0',
      'label': 'Urinary Tract Infection (Suspected UTI)',
      'gdrg': 'UTI01',
    },
    {
      'code': 'K29.7',
      'label': 'Gastritis / Dyspepsia / Peptic Ulcer Syndrome',
      'gdrg': 'GAS01',
    },
    {
      'code': 'M79.1',
      'label': 'Myalgia / Musculoskeletal Pain',
      'gdrg': 'MUS01',
    },
    {
      'code': 'R50.9',
      'label': 'Fever of Unknown Origin / Other Infection',
      'gdrg': 'FEV01',
    },
    {
      'code': 'I10',
      'label': 'Essential (primary) hypertension',
      'gdrg': 'HYP01',
    },
    {
      'code': 'E11.9',
      'label': 'Type 2 diabetes mellitus without complications',
      'gdrg': 'DIA01',
    },
    {'code': 'J45.9', 'label': 'Asthma, unspecified', 'gdrg': 'AST01'},
    {'code': 'A01.0', 'label': 'Typhoid fever', 'gdrg': 'TYP01'},
    {'code': 'A15.0', 'label': 'Tuberculosis of lung', 'gdrg': 'TBC01'},
    {'code': 'A53.9', 'label': 'Syphilis, unspecified', 'gdrg': 'SYP01'},
    {'code': 'B20', 'label': 'HIV disease clinical staging', 'gdrg': 'HIV01'},
    {
      'code': 'E46',
      'label': 'Unspecified protein-energy malnutrition',
      'gdrg': 'MAL02',
    },
    {
      'code': 'O13',
      'label': 'Gestational hypertension (pregnancy-induced)',
      'gdrg': 'OBS01',
    },
    {
      'code': 'Z34.9',
      'label': 'Antenatal care (ANC) normal routine visit',
      'gdrg': 'ANC01',
    },
    {
      'code': 'Z39.2',
      'label': 'Routine postpartum follow-up (PNC)',
      'gdrg': 'PNC01',
    },
    {'code': 'B05.9', 'label': 'Measles without complication', 'gdrg': 'MEA01'},
    {
      'code': 'T14.0',
      'label': 'Superficial injury / Abrasion / Contusion',
      'gdrg': 'TRM02',
    },
    {
      'code': 'H10.9',
      'label': 'Conjunctivitis (Pink eye), unspecified',
      'gdrg': 'EYE01',
    },
    {
      'code': 'H66.9',
      'label': 'Otitis media (Ear infection), unspecified',
      'gdrg': 'EAR01',
    },
  ];

  static const List<String> treatments = [
    'Artemether-Lumefantrine (20/120mg) stat + weight-banded course + Paracetamol',
    'Oral Rehydration Salts (ORS) 1 sachet in 1L water + Zinc Sulfate 20mg daily x 10 days',
    'Amoxicillin 500mg tds x 5 days + Paracetamol 1g tds x 3 days',
    'Paracetamol 500mg-1g tds as needed for fever and pain',
    'Wound cleaning with normal saline / antiseptic + povidone iodine dressing',
    'Promethazine / Cetirizine 10mg nocte for allergic pruritus',
    'Counselling, increased fluid intake, rest and danger signs warning',
    'Immediate pre-referral stabilisation and urgent transfer',
  ];

  static const List<String> referralDestinations = [
    'District Hospital',
    'Municipal Hospital',
    'Health Centre (Supervising)',
    'Specialist Regional Hospital',
    'Private Accredited Facility',
  ];

  static const List<String> referralReasons = [
    'Severe respiratory distress / Hypoxia requiring inpatient oxygen',
    'Severe malaria / Inability to retain oral medications / Altered sensorium',
    'Suspected acute surgical abdomen / Intestinal obstruction',
    'Complicated obstetric condition / Antepartum haemorrhage',
    'Severe dehydration unresponsive to oral rehydration',
    'Non-healing wound / Deep tissue infection requiring debridement',
    'Diagnostic workup unavailable at CHPS level',
  ];
}

@immutable
class PrescribedMedicine {
  final String medicineName;
  final String? itemCode;
  final String dosage;
  final int durationDays;
  final int quantity;
  final bool isDispensed;
  final String? batchNumber;
  final DateTime? dispensedAt;
  final double? unitPrice;
  final double? nhisTariff;
  final double? copaymentAmount;

  const PrescribedMedicine({
    required this.medicineName,
    this.itemCode,
    required this.dosage,
    this.durationDays = 3,
    this.quantity = 1,
    this.isDispensed = false,
    this.batchNumber,
    this.dispensedAt,
    this.unitPrice,
    this.nhisTariff,
    this.copaymentAmount,
  });

  double get calculatedCopayment {
    if (copaymentAmount != null) return copaymentAmount!;
    if (unitPrice != null && nhisTariff != null && unitPrice! > nhisTariff!) {
      return unitPrice! - nhisTariff!;
    }
    return 0.0;
  }

  double get totalLinePrice => (unitPrice ?? 0.0) * quantity;
  double get totalLineNhis => (nhisTariff ?? 0.0) * quantity;
  double get totalLineCopayment => calculatedCopayment * quantity;

  PrescribedMedicine copyWith({
    String? medicineName,
    String? itemCode,
    String? dosage,
    int? durationDays,
    int? quantity,
    bool? isDispensed,
    String? batchNumber,
    DateTime? dispensedAt,
    double? unitPrice,
    double? nhisTariff,
    double? copaymentAmount,
  }) =>
      PrescribedMedicine(
        medicineName: medicineName ?? this.medicineName,
        itemCode: itemCode ?? this.itemCode,
        dosage: dosage ?? this.dosage,
        durationDays: durationDays ?? this.durationDays,
        quantity: quantity ?? this.quantity,
        isDispensed: isDispensed ?? this.isDispensed,
        batchNumber: batchNumber ?? this.batchNumber,
        dispensedAt: dispensedAt ?? this.dispensedAt,
        unitPrice: unitPrice ?? this.unitPrice,
        nhisTariff: nhisTariff ?? this.nhisTariff,
        copaymentAmount: copaymentAmount ?? this.copaymentAmount,
      );

  Map<String, dynamic> toJson() => {
        'medicineName': medicineName,
        if (itemCode != null) 'itemCode': itemCode,
        'dosage': dosage,
        'durationDays': durationDays,
        'quantity': quantity,
        'isDispensed': isDispensed,
        if (batchNumber != null) 'batchNumber': batchNumber,
        if (dispensedAt != null) 'dispensedAt': dispensedAt!.toIso8601String(),
        if (unitPrice != null) 'unitPrice': unitPrice,
        if (nhisTariff != null) 'nhisTariff': nhisTariff,
        if (copaymentAmount != null) 'copaymentAmount': copaymentAmount,
      };

  factory PrescribedMedicine.fromJson(Map<String, dynamic> json) =>
      PrescribedMedicine(
        medicineName: json['medicineName'] as String,
        itemCode: json['itemCode'] as String?,
        dosage: json['dosage'] as String? ?? '1 tab po',
        durationDays: json['durationDays'] as int? ?? 3,
        quantity: json['quantity'] as int? ?? 1,
        isDispensed: json['isDispensed'] as bool? ?? false,
        batchNumber: json['batchNumber'] as String?,
        dispensedAt: json['dispensedAt'] != null
            ? DateTime.tryParse(json['dispensedAt'] as String)
            : null,
        unitPrice: (json['unitPrice'] as num?)?.toDouble(),
        nhisTariff: (json['nhisTariff'] as num?)?.toDouble(),
        copaymentAmount: (json['copaymentAmount'] as num?)?.toDouble(),
      );
}

@immutable
class AdditionalDiagnosis {
  final String diagnosis;
  final String? icd10Code;
  final String status; // NEW | PREVIOUSLY_KNOWN

  const AdditionalDiagnosis({
    required this.diagnosis,
    this.icd10Code,
    required this.status,
  });

  Map<String, dynamic> toJson() => {
        'diagnosis': diagnosis,
        if (icd10Code != null) 'icd10Code': icd10Code,
        'status': status,
      };

  factory AdditionalDiagnosis.fromJson(Map<String, dynamic> json) =>
      AdditionalDiagnosis(
        diagnosis: json['diagnosis'] as String,
        icd10Code: json['icd10Code'] as String?,
        status: json['status'] as String? ?? 'PREVIOUSLY_KNOWN',
      );
}

@immutable
class InvestigationResult {
  final String investigation;
  final String status; // REQUESTED | RESULTED | NOT_DONE
  final String? result;

  const InvestigationResult({
    required this.investigation,
    required this.status,
    this.result,
  });

  Map<String, dynamic> toJson() => {
        'investigation': investigation,
        'status': status,
        if (result != null) 'result': result,
      };

  factory InvestigationResult.fromJson(Map<String, dynamic> json) =>
      InvestigationResult(
        investigation: json['investigation'] as String,
        status: json['status'] as String? ?? 'REQUESTED',
        result: json['result'] as String?,
      );
}

@immutable
class Encounter {
  final String id;
  final String patientId;
  final DateTime startedAt;
  final DateTime completedAt;
  final String workerId;
  final String chiefComplaint;
  final Observations observations;
  final SymptomsScreening? symptomsScreening;
  final String assessment;
  final String? provisionalDiagnosis;
  final String diagnosis;
  final String? icd10Code;
  final String? principalDiagnosisStatus;
  final List<AdditionalDiagnosis> additionalDiagnoses;
  final List<InvestigationResult> investigations;
  final String? secondaryDiagnosis;
  final String? clinicalNotes;
  final String caseClassification; // 'NEW' | 'RE_ATTENDANCE'
  final String? nhisCcc;
  final PointOfCareTests pointOfCare;
  final String treatment;
  final List<PrescribedMedicine> prescribedMedicines;
  final bool isDraft;
  final String outcome; // 'COMPLETED' | 'REFERRED'
  final String? referralDestination;
  final String? referralReason;
  final String? referralPriority; // 'Routine' | 'Soon' | 'Urgent' | 'Emergency'
  /// NONE | INBOUND | OUTBOUND. OUTBOUND remains compatible with the legacy
  /// `outcome == REFERRED` representation.
  final String referralDirection;
  final String? transportRequired; // 'YES' | 'NO'
  final String? followUpDate;

  const Encounter({
    required this.id,
    required this.patientId,
    required this.startedAt,
    required this.completedAt,
    required this.workerId,
    required this.chiefComplaint,
    this.observations = const Observations(),
    this.symptomsScreening,
    required this.assessment,
    this.provisionalDiagnosis,
    required this.diagnosis,
    this.icd10Code,
    this.principalDiagnosisStatus,
    this.additionalDiagnoses = const [],
    this.investigations = const [],
    this.secondaryDiagnosis,
    this.clinicalNotes,
    this.caseClassification = 'NEW',
    this.nhisCcc,
    this.pointOfCare = const PointOfCareTests(),
    required this.treatment,
    this.prescribedMedicines = const [],
    this.isDraft = false,
    this.outcome = 'COMPLETED',
    this.referralDestination,
    this.referralReason,
    this.referralPriority,
    this.referralDirection = 'NONE',
    this.transportRequired,
    this.followUpDate,
  });

  List<PrescribedMedicine> get dispensedMedicines =>
      prescribedMedicines.where((m) => m.isDispensed).toList();

  List<PrescribedMedicine> get undispensedMedicines =>
      prescribedMedicines.where((m) => !m.isDispensed).toList();

  Encounter copyWith({
    String? id,
    String? patientId,
    DateTime? startedAt,
    DateTime? completedAt,
    String? workerId,
    String? chiefComplaint,
    Observations? observations,
    SymptomsScreening? symptomsScreening,
    String? assessment,
    String? provisionalDiagnosis,
    String? diagnosis,
    String? icd10Code,
    String? principalDiagnosisStatus,
    List<AdditionalDiagnosis>? additionalDiagnoses,
    List<InvestigationResult>? investigations,
    String? secondaryDiagnosis,
    String? clinicalNotes,
    String? caseClassification,
    String? nhisCcc,
    PointOfCareTests? pointOfCare,
    String? treatment,
    List<PrescribedMedicine>? prescribedMedicines,
    bool? isDraft,
    String? outcome,
    String? referralDestination,
    String? referralReason,
    String? referralPriority,
    String? referralDirection,
    String? transportRequired,
    String? followUpDate,
  }) {
    return Encounter(
      id: id ?? this.id,
      patientId: patientId ?? this.patientId,
      startedAt: startedAt ?? this.startedAt,
      completedAt: completedAt ?? this.completedAt,
      workerId: workerId ?? this.workerId,
      chiefComplaint: chiefComplaint ?? this.chiefComplaint,
      observations: observations ?? this.observations,
      symptomsScreening: symptomsScreening ?? this.symptomsScreening,
      assessment: assessment ?? this.assessment,
      provisionalDiagnosis: provisionalDiagnosis ?? this.provisionalDiagnosis,
      diagnosis: diagnosis ?? this.diagnosis,
      icd10Code: icd10Code ?? this.icd10Code,
      principalDiagnosisStatus:
          principalDiagnosisStatus ?? this.principalDiagnosisStatus,
      additionalDiagnoses: additionalDiagnoses ?? this.additionalDiagnoses,
      investigations: investigations ?? this.investigations,
      secondaryDiagnosis: secondaryDiagnosis ?? this.secondaryDiagnosis,
      clinicalNotes: clinicalNotes ?? this.clinicalNotes,
      caseClassification: caseClassification ?? this.caseClassification,
      nhisCcc: nhisCcc ?? this.nhisCcc,
      pointOfCare: pointOfCare ?? this.pointOfCare,
      treatment: treatment ?? this.treatment,
      prescribedMedicines: prescribedMedicines ?? this.prescribedMedicines,
      isDraft: isDraft ?? this.isDraft,
      outcome: outcome ?? this.outcome,
      referralDestination: referralDestination ?? this.referralDestination,
      referralReason: referralReason ?? this.referralReason,
      referralPriority: referralPriority ?? this.referralPriority,
      referralDirection: referralDirection ?? this.referralDirection,
      transportRequired: transportRequired ?? this.transportRequired,
      followUpDate: followUpDate ?? this.followUpDate,
    );
  }

  static List<String> validate({
    required String chiefComplaint,
    required String assessment,
    required String diagnosis,
    required String treatment,
    required String outcome,
    String? referralDestination,
    String? referralReason,
  }) {
    final errors = <String>[];
    if (chiefComplaint.trim().isEmpty) {
      errors.add('Chief complaint is required.');
    }
    if (assessment.trim().isEmpty) {
      errors.add('Clinical assessment is required.');
    }
    if (diagnosis.trim().isEmpty) {
      errors.add('Diagnosis is required.');
    }
    if (treatment.trim().isEmpty) {
      errors.add('Treatment or care plan is required.');
    }
    if (outcome != 'COMPLETED' && outcome != 'REFERRED') {
      errors.add('Encounter outcome must be recorded.');
    }
    if (outcome == 'REFERRED') {
      if (referralDestination == null || referralDestination.trim().isEmpty) {
        errors.add(
          'Referral destination is required for a referred encounter.',
        );
      }
      if (referralReason == null || referralReason.trim().isEmpty) {
        errors.add('Referral reason is required for a referred encounter.');
      }
    }
    return errors;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'patientId': patientId,
        'startedAt': startedAt.toIso8601String(),
        'completedAt': completedAt.toIso8601String(),
        'workerId': workerId,
        'chiefComplaint': chiefComplaint,
        'observations': observations.toJson(),
        if (symptomsScreening != null)
          'symptomsScreening': symptomsScreening!.toJson(),
        'assessment': assessment,
        if (provisionalDiagnosis != null)
          'provisionalDiagnosis': provisionalDiagnosis,
        'diagnosis': diagnosis,
        if (icd10Code != null) 'icd10Code': icd10Code,
        if (principalDiagnosisStatus != null)
          'principalDiagnosisStatus': principalDiagnosisStatus,
        'additionalDiagnoses':
            additionalDiagnoses.map((d) => d.toJson()).toList(),
        'investigations': investigations.map((i) => i.toJson()).toList(),
        if (secondaryDiagnosis != null)
          'secondaryDiagnosis': secondaryDiagnosis,
        if (clinicalNotes != null) 'clinicalNotes': clinicalNotes,
        'caseClassification': caseClassification,
        if (nhisCcc != null) 'nhisCcc': nhisCcc,
        'pointOfCare': pointOfCare.toJson(),
        'treatment': treatment,
        'prescribedMedicines':
            prescribedMedicines.map((m) => m.toJson()).toList(),
        'isDraft': isDraft,
        'outcome': outcome,
        if (referralDestination != null)
          'referralDestination': referralDestination,
        if (referralReason != null) 'referralReason': referralReason,
        if (referralPriority != null) 'referralPriority': referralPriority,
        if (referralDirection != 'NONE') 'referralDirection': referralDirection,
        if (transportRequired != null) 'transportRequired': transportRequired,
        if (followUpDate != null) 'followUpDate': followUpDate,
      };

  factory Encounter.fromJson(Map<String, dynamic> json) => Encounter(
        id: json['id'] as String,
        patientId: json['patientId'] as String,
        startedAt: DateTime.tryParse(
              json['startedAt'] as String? ??
                  json['visitDate'] as String? ??
                  '',
            ) ??
            DateTime.now(),
        completedAt: DateTime.tryParse(
              json['completedAt'] as String? ??
                  json['closedAt'] as String? ??
                  '',
            ) ??
            DateTime.now(),
        workerId: json['workerId'] as String? ??
            json['assignedTo'] as String? ??
            'system',
        chiefComplaint: json['chiefComplaint'] as String? ??
            json['complaint'] as String? ??
            '',
        observations: json['observations'] != null
            ? Observations.fromJson(
                Map<String, dynamic>.from(json['observations'] as Map),
              )
            : const Observations(),
        symptomsScreening: json['symptomsScreening'] != null
            ? SymptomsScreening.fromJson(
                Map<String, dynamic>.from(json['symptomsScreening'] as Map),
              )
            : null,
        assessment: json['assessment'] as String? ??
            (json['notes'] as String?)?.split(' | ').first ??
            '',
        provisionalDiagnosis: json['provisionalDiagnosis'] as String?,
        diagnosis: json['diagnosis'] as String? ?? 'Clinical condition',
        icd10Code: json['icd10Code'] as String?,
        principalDiagnosisStatus: json['principalDiagnosisStatus'] as String?,
        additionalDiagnoses:
            (json['additionalDiagnoses'] as List<dynamic>? ?? [])
                .map((d) => AdditionalDiagnosis.fromJson(
                    Map<String, dynamic>.from(d as Map)))
                .toList(),
        investigations: (json['investigations'] as List<dynamic>? ?? [])
            .map((i) => InvestigationResult.fromJson(
                Map<String, dynamic>.from(i as Map)))
            .toList(),
        secondaryDiagnosis: json['secondaryDiagnosis'] as String?,
        clinicalNotes: json['clinicalNotes'] as String? ??
            ((json['notes'] as String?)?.contains(' | ') == true
                ? (json['notes'] as String).split(' | ')[1]
                : null),
        caseClassification: json['caseClassification'] as String? ?? 'NEW',
        nhisCcc: json['nhisCcc'] as String?,
        pointOfCare: json['pointOfCare'] != null
            ? PointOfCareTests.fromJson(
                Map<String, dynamic>.from(json['pointOfCare'] as Map),
              )
            : const PointOfCareTests(),
        treatment:
            json['treatment'] as String? ?? json['plan'] as String? ?? '',
        prescribedMedicines:
            (json['prescribedMedicines'] as List<dynamic>? ?? [])
                .map(
                  (m) => PrescribedMedicine.fromJson(
                      Map<String, dynamic>.from(m as Map)),
                )
                .toList(),
        isDraft: json['isDraft'] as bool? ?? false,
        outcome: json['outcome'] as String? ??
            (json['status'] == 'REFERRED' ? 'REFERRED' : 'COMPLETED'),
        referralDestination: json['referralDestination'] as String?,
        referralReason: json['referralReason'] as String?,
        referralPriority: json['referralPriority'] as String?,
        referralDirection: json['referralDirection'] as String? ??
            (json['outcome'] == 'REFERRED' || json['status'] == 'REFERRED'
                ? 'OUTBOUND'
                : 'NONE'),
        transportRequired: json['transportRequired'] as String?,
        followUpDate: json['followUpDate'] as String?,
      );
}
