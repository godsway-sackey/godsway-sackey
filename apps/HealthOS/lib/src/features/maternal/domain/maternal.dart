import 'package:meta/meta.dart';

@immutable
class G6pdInvestigation {
  final String
      status; // 'NOT_PERFORMED' | 'ORDERED_PENDING' | 'COMPLETED' | 'DEFERRED' | 'NOT_AVAILABLE' | 'NOT_APPLICABLE' | 'UNKNOWN'
  final String?
      method; // 'RDT' | 'FST (Fluorescent Spot Test)' | 'Quantitative Assay' | 'Other'
  final String? result; // 'Normal' | 'Deficient' | 'Intermediate' | 'Pending'
  final String? interpretation;
  final String? testDate; // YYYY-MM-DD
  final String? performingFacility;
  final String? linkedEncounterId;
  final String? remarks;

  const G6pdInvestigation({
    this.status = 'NOT_PERFORMED',
    this.method,
    this.result,
    this.interpretation,
    this.testDate,
    this.performingFacility,
    this.linkedEncounterId,
    this.remarks,
  });

  Map<String, dynamic> toJson() => {
        'status': status,
        if (method != null) 'method': method,
        if (result != null) 'result': result,
        if (interpretation != null) 'interpretation': interpretation,
        if (testDate != null) 'testDate': testDate,
        if (performingFacility != null)
          'performingFacility': performingFacility,
        if (linkedEncounterId != null) 'linkedEncounterId': linkedEncounterId,
        if (remarks != null) 'remarks': remarks,
      };

  factory G6pdInvestigation.fromJson(Map<String, dynamic> json) =>
      G6pdInvestigation(
        status: json['status'] as String? ?? 'NOT_PERFORMED',
        method: json['method'] as String?,
        result: json['result'] as String?,
        interpretation: json['interpretation'] as String?,
        testDate: json['testDate'] as String?,
        performingFacility: json['performingFacility'] as String?,
        linkedEncounterId: json['linkedEncounterId'] as String?,
        remarks: json['remarks'] as String?,
      );
}

@immutable
class InvestigationCheckpoint {
  final String checkpointKey; // 'HB_BOOKING' | 'HB_28W' | 'HIV_34W' | 'HB_36W'
  final String label;
  final String
      targetGestation; // 'Booking' | '28 weeks' | '34 weeks' | '36 weeks'
  final String? actualTestDate;
  final int? gestationalAgeWhenTested;
  final String? testResult;
  final String
      completionStatus; // 'COMPLETED' | 'PENDING' | 'DEFERRED' | 'MISSED' | 'NOT_APPLICABLE'
  final bool isOutstanding;
  final String? reasonDelayedOrMissed;

  const InvestigationCheckpoint({
    required this.checkpointKey,
    required this.label,
    required this.targetGestation,
    this.actualTestDate,
    this.gestationalAgeWhenTested,
    this.testResult,
    this.completionStatus = 'PENDING',
    this.isOutstanding = true,
    this.reasonDelayedOrMissed,
  });

  Map<String, dynamic> toJson() => {
        'checkpointKey': checkpointKey,
        'label': label,
        'targetGestation': targetGestation,
        if (actualTestDate != null) 'actualTestDate': actualTestDate,
        if (gestationalAgeWhenTested != null)
          'gestationalAgeWhenTested': gestationalAgeWhenTested,
        if (testResult != null) 'testResult': testResult,
        'completionStatus': completionStatus,
        'isOutstanding': isOutstanding,
        if (reasonDelayedOrMissed != null)
          'reasonDelayedOrMissed': reasonDelayedOrMissed,
      };

  factory InvestigationCheckpoint.fromJson(Map<String, dynamic> json) =>
      InvestigationCheckpoint(
        checkpointKey: json['checkpointKey'] as String? ?? 'UNKNOWN',
        label: json['label'] as String? ?? 'Checkpoint',
        targetGestation: json['targetGestation'] as String? ?? '',
        actualTestDate: json['actualTestDate'] as String?,
        gestationalAgeWhenTested:
            (json['gestationalAgeWhenTested'] as num?)?.toInt(),
        testResult: json['testResult'] as String?,
        completionStatus: json['completionStatus'] as String? ?? 'PENDING',
        isOutstanding: json['isOutstanding'] as bool? ?? true,
        reasonDelayedOrMissed: json['reasonDelayedOrMissed'] as String?,
      );
}

List<InvestigationCheckpoint> createDefaultInvestigationCheckpoints() => const [
      InvestigationCheckpoint(
        checkpointKey: 'HB_BOOKING',
        label: 'Haemoglobin (Booking)',
        targetGestation: 'Booking',
        completionStatus: 'PENDING',
        isOutstanding: true,
      ),
      InvestigationCheckpoint(
        checkpointKey: 'HB_28W',
        label: 'Haemoglobin Follow-up (28 weeks)',
        targetGestation: '28 weeks',
        completionStatus: 'PENDING',
        isOutstanding: true,
      ),
      InvestigationCheckpoint(
        checkpointKey: 'HIV_34W',
        label: 'HIV Retesting (at 34 weeks / before 34 weeks)',
        targetGestation: '34 weeks',
        completionStatus: 'PENDING',
        isOutstanding: true,
      ),
      InvestigationCheckpoint(
        checkpointKey: 'HB_36W',
        label: 'Haemoglobin Follow-up (36 weeks)',
        targetGestation: '36 weeks',
        completionStatus: 'PENDING',
        isOutstanding: true,
      ),
    ];

/// Past pregnancy history table row (Booklet p. 4)
@immutable
class PastPregnancyEntry {
  final String? year;
  final String? gestationalAge;
  final String? ancReceived; // 'Yes' | 'No' | facility name
  final String? deliveryPlace; // 'Facility' | 'Home' | 'Other'
  final String? deliveryType; // 'SVD' | 'Vacuum' | 'CS' | 'Other'
  final String?
      deliveryAttendant; // 'Doctor' | 'Midwife' | 'Nurse' | 'TBA' | 'Other'
  final String?
      outcome; // 'Live Birth' | 'Stillbirth (FSB)' | 'Stillbirth (MSB)' | 'Abortion'
  final double? birthWeightKg;
  final String? babySex; // 'Male' | 'Female'
  final String?
      babyCondition; // 'Healthy' | 'Jaundice' | 'Asphyxia' | 'Neonatal Death'
  final String?
      puerperiumComplications; // 'None' | 'PPH' | 'Sepsis' | 'Depression' | 'Other'

  const PastPregnancyEntry({
    this.year,
    this.gestationalAge,
    this.ancReceived,
    this.deliveryPlace,
    this.deliveryType,
    this.deliveryAttendant,
    this.outcome,
    this.birthWeightKg,
    this.babySex,
    this.babyCondition,
    this.puerperiumComplications,
  });

  Map<String, dynamic> toJson() => {
        if (year != null) 'year': year,
        if (gestationalAge != null) 'gestationalAge': gestationalAge,
        if (ancReceived != null) 'ancReceived': ancReceived,
        if (deliveryPlace != null) 'deliveryPlace': deliveryPlace,
        if (deliveryType != null) 'deliveryType': deliveryType,
        if (deliveryAttendant != null) 'deliveryAttendant': deliveryAttendant,
        if (outcome != null) 'outcome': outcome,
        if (birthWeightKg != null) 'birthWeightKg': birthWeightKg,
        if (babySex != null) 'babySex': babySex,
        if (babyCondition != null) 'babyCondition': babyCondition,
        if (puerperiumComplications != null)
          'puerperiumComplications': puerperiumComplications,
      };

  factory PastPregnancyEntry.fromJson(Map<String, dynamic> json) =>
      PastPregnancyEntry(
        year: json['year'] as String?,
        gestationalAge: json['gestationalAge'] as String?,
        ancReceived: json['ancReceived'] as String?,
        deliveryPlace: json['deliveryPlace'] as String?,
        deliveryType: json['deliveryType'] as String?,
        deliveryAttendant: json['deliveryAttendant'] as String?,
        outcome: json['outcome'] as String?,
        birthWeightKg: (json['birthWeightKg'] as num?)?.toDouble(),
        babySex: json['babySex'] as String?,
        babyCondition: json['babyCondition'] as String?,
        puerperiumComplications: json['puerperiumComplications'] as String?,
      );
}

@immutable
class PregnancyRecord {
  final String id;
  final String patientId;
  final DateTime registeredDate;
  final String lmpDate; // YYYY-MM-DD
  final String eddDate; // YYYY-MM-DD
  final String? calculatedEdd;
  final bool eddOverridden;
  final String? gestationWeeks;
  final int gravida;
  final int parity;
  final int livingChildren;
  final int abortions;
  final int? spontaneousAbortions;
  final int? inducedAbortions;
  final String
      datingMethod; // 'LMP (Naegele Rule)' | 'Ultrasound Scan' | 'Fundal Height / Clinical Exam' | 'Client Recall'
  final int? registrationGestationalAgeWeeks;
  final bool isReferred;
  final String? referringFacility;
  final int? previousFacilityVisitCount;
  final String? previousVisitDates;
  final String? referralDate;
  final String?
      referralSourceDocument; // 'Referral document' | 'ANC record book / Maternal Health Record' | 'Client report' | 'Other'
  final String? referralRemarks;
  final G6pdInvestigation? g6pd;
  final List<InvestigationCheckpoint> checkpoints;
  final String status; // 'ACTIVE' | 'DELIVERED' | 'TRANSFERRED' | 'TERMINATED'
  final bool isHighRisk;
  final String? highRiskFactors;

  // Anthropometry & Contraception at Booking (Booklet p. 6)
  final double? heightCm;
  final double? bookingWeightKg;
  final double? bookingBmi;
  final String? priorContraceptionMethod;
  final String? contraceptionStoppedDate;

  // Spouse & Emergency contacts (Booklet p. 3)
  final String? spouseName;
  final String? spousePhone;
  final String? emergencyContactName;
  final String? emergencyContactPhone;
  final String? emergencyContactRelationship;
  final String? emergencyTransportPlan;

  // Medical, Surgical, Family & Feeding history (Booklet p. 5)
  final String? medicalHistory;
  final String? surgicalHistory;
  final String? familyHistory;
  final String? allergies;
  final int? lastChildBreastfeedingMonths;
  final int? lastChildExclusiveMonths;

  // Baseline Physical Exam (Booklet p. 5)
  final String? baselineGeneralCondition;
  final String? baselineBreasts;
  final String? baselineCvsResp;
  final String? baselineAbdomen;
  final String? baselinePedalOedema;

  // Full Laboratory Battery & Register Screening (Booklet p. 6 & Register R1/R2)
  final String? bloodGroup;
  final String? rhFactor;
  final String? sickling;
  final String? genotype;
  final String? hbsAg;
  final String? syphilisBooking;
  final String? syphilisTreatment;
  final String? hivBooking;
  final String? arvTreatment;
  final String? hivRetest;
  final String? hivRetestDate;
  final String? tbScreening;
  final String? tbDiagnosed;
  final String? tbTreatmentStarted;
  final double? bookingHb;
  final String? bookingUrineProtein;
  final String? bookingUrineSugar;
  final String? bookingStoolRe;
  final String? malariaBf;

  // Ultrasound Scans (Booklet p. 6)
  final String? scanBefore20w;
  final String? scanAfter32w;
  final String? scanOther;

  // Preventive Schedules & History (Booklet p. 8)
  final String? llinIssuedDate;
  final String? dewormingDate;
  final String? dewormingMedication;
  final Map<String, String>? tdDoses;
  final bool td5PlusHistory;
  final Map<String, String>? iptpDoses;
  final Map<String, String>? counsellingTopics;

  // Structured Past Pregnancies & Risks (Booklet p. 4)
  final List<PastPregnancyEntry> pastPregnancies;
  final List<String> riskFactorsList;

  /// Versioned A–H record-book answers which do not duplicate MPI identity.
  /// Keys are the bundled form-pack identifiers and values retain the source
  /// page/section/field hierarchy for safe offline persistence.
  final Map<String, dynamic> recordBookForms;

  const PregnancyRecord({
    required this.id,
    required this.patientId,
    required this.registeredDate,
    required this.lmpDate,
    required this.eddDate,
    this.calculatedEdd,
    this.eddOverridden = false,
    this.gestationWeeks,
    this.gravida = 1,
    this.parity = 0,
    this.livingChildren = 0,
    this.abortions = 0,
    this.spontaneousAbortions,
    this.inducedAbortions,
    this.datingMethod = 'LMP (Naegele Rule)',
    this.registrationGestationalAgeWeeks,
    this.isReferred = false,
    this.referringFacility,
    this.previousFacilityVisitCount,
    this.previousVisitDates,
    this.referralDate,
    this.referralSourceDocument,
    this.referralRemarks,
    this.g6pd,
    this.checkpoints = const [],
    this.status = 'ACTIVE',
    this.isHighRisk = false,
    this.highRiskFactors,
    this.heightCm,
    this.bookingWeightKg,
    this.bookingBmi,
    this.priorContraceptionMethod,
    this.contraceptionStoppedDate,
    this.spouseName,
    this.spousePhone,
    this.emergencyContactName,
    this.emergencyContactPhone,
    this.emergencyContactRelationship,
    this.emergencyTransportPlan,
    this.medicalHistory,
    this.surgicalHistory,
    this.familyHistory,
    this.allergies,
    this.lastChildBreastfeedingMonths,
    this.lastChildExclusiveMonths,
    this.baselineGeneralCondition,
    this.baselineBreasts,
    this.baselineCvsResp,
    this.baselineAbdomen,
    this.baselinePedalOedema,
    this.bloodGroup,
    this.rhFactor,
    this.sickling,
    this.genotype,
    this.hbsAg,
    this.syphilisBooking,
    this.syphilisTreatment,
    this.hivBooking,
    this.arvTreatment,
    this.hivRetest,
    this.hivRetestDate,
    this.tbScreening,
    this.tbDiagnosed,
    this.tbTreatmentStarted,
    this.bookingHb,
    this.bookingUrineProtein,
    this.bookingUrineSugar,
    this.bookingStoolRe,
    this.malariaBf,
    this.scanBefore20w,
    this.scanAfter32w,
    this.scanOther,
    this.llinIssuedDate,
    this.dewormingDate,
    this.dewormingMedication,
    this.tdDoses,
    this.td5PlusHistory = false,
    this.iptpDoses,
    this.counsellingTopics,
    this.pastPregnancies = const [],
    this.riskFactorsList = const [],
    this.recordBookForms = const {},
  });

  String get obstetricScore {
    final living = livingChildren > 0 ? ' ($livingChildren living)' : '';
    return 'G$gravida P$parity+$abortions$living';
  }

  PregnancyRecord copyWith({
    String? id,
    String? patientId,
    DateTime? registeredDate,
    String? lmpDate,
    String? eddDate,
    String? calculatedEdd,
    bool? eddOverridden,
    String? gestationWeeks,
    int? gravida,
    int? parity,
    int? livingChildren,
    int? abortions,
    int? spontaneousAbortions,
    int? inducedAbortions,
    String? datingMethod,
    int? registrationGestationalAgeWeeks,
    bool? isReferred,
    String? referringFacility,
    int? previousFacilityVisitCount,
    String? previousVisitDates,
    String? referralDate,
    String? referralSourceDocument,
    String? referralRemarks,
    G6pdInvestigation? g6pd,
    List<InvestigationCheckpoint>? checkpoints,
    String? status,
    bool? isHighRisk,
    String? highRiskFactors,
    double? heightCm,
    double? bookingWeightKg,
    double? bookingBmi,
    String? priorContraceptionMethod,
    String? contraceptionStoppedDate,
    String? spouseName,
    String? spousePhone,
    String? emergencyContactName,
    String? emergencyContactPhone,
    String? emergencyContactRelationship,
    String? emergencyTransportPlan,
    String? medicalHistory,
    String? surgicalHistory,
    String? familyHistory,
    String? allergies,
    int? lastChildBreastfeedingMonths,
    int? lastChildExclusiveMonths,
    String? baselineGeneralCondition,
    String? baselineBreasts,
    String? baselineCvsResp,
    String? baselineAbdomen,
    String? baselinePedalOedema,
    String? bloodGroup,
    String? rhFactor,
    String? sickling,
    String? genotype,
    String? hbsAg,
    String? syphilisBooking,
    String? syphilisTreatment,
    String? hivBooking,
    String? arvTreatment,
    String? hivRetest,
    String? hivRetestDate,
    String? tbScreening,
    String? tbDiagnosed,
    String? tbTreatmentStarted,
    double? bookingHb,
    String? bookingUrineProtein,
    String? bookingUrineSugar,
    String? bookingStoolRe,
    String? malariaBf,
    String? scanBefore20w,
    String? scanAfter32w,
    String? scanOther,
    String? llinIssuedDate,
    String? dewormingDate,
    String? dewormingMedication,
    Map<String, String>? tdDoses,
    bool? td5PlusHistory,
    Map<String, String>? iptpDoses,
    Map<String, String>? counsellingTopics,
    List<PastPregnancyEntry>? pastPregnancies,
    List<String>? riskFactorsList,
    Map<String, dynamic>? recordBookForms,
  }) {
    return PregnancyRecord(
      id: id ?? this.id,
      patientId: patientId ?? this.patientId,
      registeredDate: registeredDate ?? this.registeredDate,
      lmpDate: lmpDate ?? this.lmpDate,
      eddDate: eddDate ?? this.eddDate,
      calculatedEdd: calculatedEdd ?? this.calculatedEdd,
      eddOverridden: eddOverridden ?? this.eddOverridden,
      gestationWeeks: gestationWeeks ?? this.gestationWeeks,
      gravida: gravida ?? this.gravida,
      parity: parity ?? this.parity,
      livingChildren: livingChildren ?? this.livingChildren,
      abortions: abortions ?? this.abortions,
      spontaneousAbortions: spontaneousAbortions ?? this.spontaneousAbortions,
      inducedAbortions: inducedAbortions ?? this.inducedAbortions,
      datingMethod: datingMethod ?? this.datingMethod,
      registrationGestationalAgeWeeks: registrationGestationalAgeWeeks ??
          this.registrationGestationalAgeWeeks,
      isReferred: isReferred ?? this.isReferred,
      referringFacility: referringFacility ?? this.referringFacility,
      previousFacilityVisitCount:
          previousFacilityVisitCount ?? this.previousFacilityVisitCount,
      previousVisitDates: previousVisitDates ?? this.previousVisitDates,
      referralDate: referralDate ?? this.referralDate,
      referralSourceDocument:
          referralSourceDocument ?? this.referralSourceDocument,
      referralRemarks: referralRemarks ?? this.referralRemarks,
      g6pd: g6pd ?? this.g6pd,
      checkpoints: checkpoints ?? this.checkpoints,
      status: status ?? this.status,
      isHighRisk: isHighRisk ?? this.isHighRisk,
      highRiskFactors: highRiskFactors ?? this.highRiskFactors,
      heightCm: heightCm ?? this.heightCm,
      bookingWeightKg: bookingWeightKg ?? this.bookingWeightKg,
      bookingBmi: bookingBmi ?? this.bookingBmi,
      priorContraceptionMethod:
          priorContraceptionMethod ?? this.priorContraceptionMethod,
      contraceptionStoppedDate:
          contraceptionStoppedDate ?? this.contraceptionStoppedDate,
      spouseName: spouseName ?? this.spouseName,
      spousePhone: spousePhone ?? this.spousePhone,
      emergencyContactName: emergencyContactName ?? this.emergencyContactName,
      emergencyContactPhone:
          emergencyContactPhone ?? this.emergencyContactPhone,
      emergencyContactRelationship:
          emergencyContactRelationship ?? this.emergencyContactRelationship,
      emergencyTransportPlan:
          emergencyTransportPlan ?? this.emergencyTransportPlan,
      medicalHistory: medicalHistory ?? this.medicalHistory,
      surgicalHistory: surgicalHistory ?? this.surgicalHistory,
      familyHistory: familyHistory ?? this.familyHistory,
      allergies: allergies ?? this.allergies,
      lastChildBreastfeedingMonths:
          lastChildBreastfeedingMonths ?? this.lastChildBreastfeedingMonths,
      lastChildExclusiveMonths:
          lastChildExclusiveMonths ?? this.lastChildExclusiveMonths,
      baselineGeneralCondition:
          baselineGeneralCondition ?? this.baselineGeneralCondition,
      baselineBreasts: baselineBreasts ?? this.baselineBreasts,
      baselineCvsResp: baselineCvsResp ?? this.baselineCvsResp,
      baselineAbdomen: baselineAbdomen ?? this.baselineAbdomen,
      baselinePedalOedema: baselinePedalOedema ?? this.baselinePedalOedema,
      bloodGroup: bloodGroup ?? this.bloodGroup,
      rhFactor: rhFactor ?? this.rhFactor,
      sickling: sickling ?? this.sickling,
      genotype: genotype ?? this.genotype,
      hbsAg: hbsAg ?? this.hbsAg,
      syphilisBooking: syphilisBooking ?? this.syphilisBooking,
      syphilisTreatment: syphilisTreatment ?? this.syphilisTreatment,
      hivBooking: hivBooking ?? this.hivBooking,
      arvTreatment: arvTreatment ?? this.arvTreatment,
      hivRetest: hivRetest ?? this.hivRetest,
      hivRetestDate: hivRetestDate ?? this.hivRetestDate,
      tbScreening: tbScreening ?? this.tbScreening,
      tbDiagnosed: tbDiagnosed ?? this.tbDiagnosed,
      tbTreatmentStarted: tbTreatmentStarted ?? this.tbTreatmentStarted,
      bookingHb: bookingHb ?? this.bookingHb,
      bookingUrineProtein: bookingUrineProtein ?? this.bookingUrineProtein,
      bookingUrineSugar: bookingUrineSugar ?? this.bookingUrineSugar,
      bookingStoolRe: bookingStoolRe ?? this.bookingStoolRe,
      malariaBf: malariaBf ?? this.malariaBf,
      scanBefore20w: scanBefore20w ?? this.scanBefore20w,
      scanAfter32w: scanAfter32w ?? this.scanAfter32w,
      scanOther: scanOther ?? this.scanOther,
      llinIssuedDate: llinIssuedDate ?? this.llinIssuedDate,
      dewormingDate: dewormingDate ?? this.dewormingDate,
      dewormingMedication: dewormingMedication ?? this.dewormingMedication,
      tdDoses: tdDoses ?? this.tdDoses,
      td5PlusHistory: td5PlusHistory ?? this.td5PlusHistory,
      iptpDoses: iptpDoses ?? this.iptpDoses,
      counsellingTopics: counsellingTopics ?? this.counsellingTopics,
      pastPregnancies: pastPregnancies ?? this.pastPregnancies,
      riskFactorsList: riskFactorsList ?? this.riskFactorsList,
      recordBookForms: recordBookForms ?? this.recordBookForms,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'patientId': patientId,
        'registeredDate': registeredDate.toIso8601String(),
        'lmpDate': lmpDate,
        'eddDate': eddDate,
        if (calculatedEdd != null) 'calculatedEdd': calculatedEdd,
        'eddOverridden': eddOverridden,
        if (gestationWeeks != null) 'gestationWeeks': gestationWeeks,
        'gravida': gravida,
        'parity': parity,
        'livingChildren': livingChildren,
        'abortions': abortions,
        if (spontaneousAbortions != null)
          'spontaneousAbortions': spontaneousAbortions,
        if (inducedAbortions != null) 'inducedAbortions': inducedAbortions,
        'datingMethod': datingMethod,
        if (registrationGestationalAgeWeeks != null)
          'registrationGestationalAgeWeeks': registrationGestationalAgeWeeks,
        'isReferred': isReferred,
        if (referringFacility != null) 'referringFacility': referringFacility,
        if (previousFacilityVisitCount != null)
          'previousFacilityVisitCount': previousFacilityVisitCount,
        if (previousVisitDates != null)
          'previousVisitDates': previousVisitDates,
        if (referralDate != null) 'referralDate': referralDate,
        if (referralSourceDocument != null)
          'referralSourceDocument': referralSourceDocument,
        if (referralRemarks != null) 'referralRemarks': referralRemarks,
        if (g6pd != null) 'g6pd': g6pd!.toJson(),
        'checkpoints': checkpoints.map((c) => c.toJson()).toList(),
        'status': status,
        'isHighRisk': isHighRisk,
        if (highRiskFactors != null) 'highRiskFactors': highRiskFactors,
        if (heightCm != null) 'heightCm': heightCm,
        if (bookingWeightKg != null) 'bookingWeightKg': bookingWeightKg,
        if (bookingBmi != null) 'bookingBmi': bookingBmi,
        if (priorContraceptionMethod != null)
          'priorContraceptionMethod': priorContraceptionMethod,
        if (contraceptionStoppedDate != null)
          'contraceptionStoppedDate': contraceptionStoppedDate,
        if (spouseName != null) 'spouseName': spouseName,
        if (spousePhone != null) 'spousePhone': spousePhone,
        if (emergencyContactName != null)
          'emergencyContactName': emergencyContactName,
        if (emergencyContactPhone != null)
          'emergencyContactPhone': emergencyContactPhone,
        if (emergencyContactRelationship != null)
          'emergencyContactRelationship': emergencyContactRelationship,
        if (emergencyTransportPlan != null)
          'emergencyTransportPlan': emergencyTransportPlan,
        if (medicalHistory != null) 'medicalHistory': medicalHistory,
        if (surgicalHistory != null) 'surgicalHistory': surgicalHistory,
        if (familyHistory != null) 'familyHistory': familyHistory,
        if (allergies != null) 'allergies': allergies,
        if (lastChildBreastfeedingMonths != null)
          'lastChildBreastfeedingMonths': lastChildBreastfeedingMonths,
        if (lastChildExclusiveMonths != null)
          'lastChildExclusiveMonths': lastChildExclusiveMonths,
        if (baselineGeneralCondition != null)
          'baselineGeneralCondition': baselineGeneralCondition,
        if (baselineBreasts != null) 'baselineBreasts': baselineBreasts,
        if (baselineCvsResp != null) 'baselineCvsResp': baselineCvsResp,
        if (baselineAbdomen != null) 'baselineAbdomen': baselineAbdomen,
        if (baselinePedalOedema != null)
          'baselinePedalOedema': baselinePedalOedema,
        if (bloodGroup != null) 'bloodGroup': bloodGroup,
        if (rhFactor != null) 'rhFactor': rhFactor,
        if (sickling != null) 'sickling': sickling,
        if (genotype != null) 'genotype': genotype,
        if (hbsAg != null) 'hbsAg': hbsAg,
        if (syphilisBooking != null) 'syphilisBooking': syphilisBooking,
        if (syphilisTreatment != null) 'syphilisTreatment': syphilisTreatment,
        if (hivBooking != null) 'hivBooking': hivBooking,
        if (arvTreatment != null) 'arvTreatment': arvTreatment,
        if (hivRetest != null) 'hivRetest': hivRetest,
        if (hivRetestDate != null) 'hivRetestDate': hivRetestDate,
        if (tbScreening != null) 'tbScreening': tbScreening,
        if (tbDiagnosed != null) 'tbDiagnosed': tbDiagnosed,
        if (tbTreatmentStarted != null)
          'tbTreatmentStarted': tbTreatmentStarted,
        if (bookingHb != null) 'bookingHb': bookingHb,
        if (bookingUrineProtein != null)
          'bookingUrineProtein': bookingUrineProtein,
        if (bookingUrineSugar != null) 'bookingUrineSugar': bookingUrineSugar,
        if (bookingStoolRe != null) 'bookingStoolRe': bookingStoolRe,
        if (malariaBf != null) 'malariaBf': malariaBf,
        if (scanBefore20w != null) 'scanBefore20w': scanBefore20w,
        if (scanAfter32w != null) 'scanAfter32w': scanAfter32w,
        if (scanOther != null) 'scanOther': scanOther,
        if (llinIssuedDate != null) 'llinIssuedDate': llinIssuedDate,
        if (dewormingDate != null) 'dewormingDate': dewormingDate,
        if (dewormingMedication != null)
          'dewormingMedication': dewormingMedication,
        if (tdDoses != null) 'tdDoses': tdDoses,
        'td5PlusHistory': td5PlusHistory,
        if (iptpDoses != null) 'iptpDoses': iptpDoses,
        if (counsellingTopics != null) 'counsellingTopics': counsellingTopics,
        'pastPregnancies': pastPregnancies.map((p) => p.toJson()).toList(),
        'riskFactorsList': riskFactorsList,
        if (recordBookForms.isNotEmpty) 'recordBookForms': recordBookForms,
      };

  factory PregnancyRecord.fromJson(Map<String, dynamic> json) =>
      PregnancyRecord(
        id: json['id'] as String,
        patientId: json['patientId'] as String,
        registeredDate:
            DateTime.tryParse(json['registeredDate'] as String? ?? '') ??
                DateTime.now(),
        lmpDate: json['lmpDate'] as String? ?? '2026-01-01',
        eddDate: json['eddDate'] as String? ?? '2026-10-08',
        calculatedEdd: json['calculatedEdd'] as String?,
        eddOverridden: json['eddOverridden'] as bool? ?? false,
        gestationWeeks: json['gestationWeeks'] as String?,
        gravida: json['gravida'] as int? ?? 1,
        parity: json['parity'] as int? ?? 0,
        livingChildren: json['livingChildren'] as int? ?? 0,
        abortions: json['abortions'] as int? ?? 0,
        spontaneousAbortions: (json['spontaneousAbortions'] as num?)?.toInt(),
        inducedAbortions: (json['inducedAbortions'] as num?)?.toInt(),
        datingMethod: json['datingMethod'] as String? ?? 'LMP (Naegele Rule)',
        registrationGestationalAgeWeeks:
            (json['registrationGestationalAgeWeeks'] as num?)?.toInt(),
        isReferred: json['isReferred'] as bool? ?? false,
        referringFacility: json['referringFacility'] as String?,
        previousFacilityVisitCount:
            (json['previousFacilityVisitCount'] as num?)?.toInt(),
        previousVisitDates: json['previousVisitDates'] as String?,
        referralDate: json['referralDate'] as String?,
        referralSourceDocument: json['referralSourceDocument'] as String?,
        referralRemarks: json['referralRemarks'] as String?,
        g6pd: json['g6pd'] != null
            ? G6pdInvestigation.fromJson(json['g6pd'] as Map<String, dynamic>)
            : null,
        checkpoints: (json['checkpoints'] as List<dynamic>?)
                ?.map((e) =>
                    InvestigationCheckpoint.fromJson(e as Map<String, dynamic>))
                .toList() ??
            const [],
        status: json['status'] as String? ?? 'ACTIVE',
        isHighRisk: json['isHighRisk'] as bool? ?? false,
        highRiskFactors: json['highRiskFactors'] as String?,
        heightCm: (json['heightCm'] as num?)?.toDouble(),
        bookingWeightKg: (json['bookingWeightKg'] as num?)?.toDouble(),
        bookingBmi: (json['bookingBmi'] as num?)?.toDouble(),
        priorContraceptionMethod: json['priorContraceptionMethod'] as String?,
        contraceptionStoppedDate: json['contraceptionStoppedDate'] as String?,
        spouseName: json['spouseName'] as String?,
        spousePhone: json['spousePhone'] as String?,
        emergencyContactName: json['emergencyContactName'] as String?,
        emergencyContactPhone: json['emergencyContactPhone'] as String?,
        emergencyContactRelationship:
            json['emergencyContactRelationship'] as String?,
        emergencyTransportPlan: json['emergencyTransportPlan'] as String?,
        medicalHistory: json['medicalHistory'] as String?,
        surgicalHistory: json['surgicalHistory'] as String?,
        familyHistory: json['familyHistory'] as String?,
        allergies: json['allergies'] as String?,
        lastChildBreastfeedingMonths:
            (json['lastChildBreastfeedingMonths'] as num?)?.toInt(),
        lastChildExclusiveMonths:
            (json['lastChildExclusiveMonths'] as num?)?.toInt(),
        baselineGeneralCondition: json['baselineGeneralCondition'] as String?,
        baselineBreasts: json['baselineBreasts'] as String?,
        baselineCvsResp: json['baselineCvsResp'] as String?,
        baselineAbdomen: json['baselineAbdomen'] as String?,
        baselinePedalOedema: json['baselinePedalOedema'] as String?,
        bloodGroup: json['bloodGroup'] as String?,
        rhFactor: json['rhFactor'] as String?,
        sickling: json['sickling'] as String?,
        genotype: json['genotype'] as String?,
        hbsAg: json['hbsAg'] as String?,
        syphilisBooking: json['syphilisBooking'] as String?,
        syphilisTreatment: json['syphilisTreatment'] as String?,
        hivBooking: json['hivBooking'] as String?,
        arvTreatment: json['arvTreatment'] as String?,
        hivRetest: json['hivRetest'] as String?,
        hivRetestDate: json['hivRetestDate'] as String?,
        tbScreening: json['tbScreening'] as String?,
        tbDiagnosed: json['tbDiagnosed'] as String?,
        tbTreatmentStarted: json['tbTreatmentStarted'] as String?,
        bookingHb: (json['bookingHb'] as num?)?.toDouble(),
        bookingUrineProtein: json['bookingUrineProtein'] as String?,
        bookingUrineSugar: json['bookingUrineSugar'] as String?,
        bookingStoolRe: json['bookingStoolRe'] as String?,
        malariaBf: json['malariaBf'] as String?,
        scanBefore20w: json['scanBefore20w'] as String?,
        scanAfter32w: json['scanAfter32w'] as String?,
        scanOther: json['scanOther'] as String?,
        llinIssuedDate: json['llinIssuedDate'] as String?,
        dewormingDate: json['dewormingDate'] as String?,
        dewormingMedication: json['dewormingMedication'] as String?,
        tdDoses: (json['tdDoses'] as Map<String, dynamic>?)
            ?.map((k, v) => MapEntry(k, v.toString())),
        td5PlusHistory: json['td5PlusHistory'] as bool? ?? false,
        iptpDoses: (json['iptpDoses'] as Map<String, dynamic>?)
            ?.map((k, v) => MapEntry(k, v.toString())),
        counsellingTopics: (json['counsellingTopics'] as Map<String, dynamic>?)
            ?.map((k, v) => MapEntry(k, v.toString())),
        pastPregnancies: (json['pastPregnancies'] as List<dynamic>?)
                ?.map((e) =>
                    PastPregnancyEntry.fromJson(e as Map<String, dynamic>))
                .toList() ??
            const [],
        riskFactorsList: (json['riskFactorsList'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
        recordBookForms: json['recordBookForms'] is Map
            ? Map<String, dynamic>.from(json['recordBookForms'] as Map)
            : const {},
      );
}

@immutable
class AncVisit {
  final String id;
  final String patientId;
  final String pregnancyId;
  final String? encounterId; // Unique encounter ID for audit and interop
  final int
      visitNumber; // Overall pregnancy sequence (prior + local, no maximum limit)
  final int? localVisitNumber; // Local facility visit number
  final DateTime visitDate;
  final String workerId;
  final int gestationalAgeWeeks;
  final double? weightKg;
  final int? systolic;
  final int? diastolic;
  final double? fundalHeightCm;
  final String? fetalHeartRateBpm;
  final String?
      fetalLie; // 'Longitudinal (Cephalic)' | 'Longitudinal (Breech)' | 'Transverse' | 'Oblique' | 'Unknown'
  final String?
      fetalPresentation; // 'Cephalic' | 'Breech' | 'Shoulder' | 'Transverse' | 'Face/Brow' | 'Undetermined'
  final String?
      fetalDescent; // 'Above brim' | '5/5' | '4/5' | '3/5' | '2/5' | '1/5' | 'Engaged (0/5)'
  final bool isHighRisk;
  final String? riskReason;

  // Complaints / Routine Checks (Booklet p. 7 note)
  final bool complaintBleeding;
  final bool complaintContractions;
  final String? oedema; // 'Nil' | 'Mild (+)' | 'Moderate (++)' | 'Severe (+++)'

  // TT/Td intervention (Booklet p. 8 & Register R3)
  final String?
      tetanusDose; // 'TT1' | 'TT2' | 'TT3' | 'TT4' | 'TT5' | 'PROTECTED'
  final String? tetanusDate;
  final String? tetanusRemarks;

  // IPTp intervention (Booklet p. 8 & Register R3)
  final int? iptpDose; // 1 to 5+
  final String? iptpDate;
  final String?
      iptpStatus; // 'DOT (Directly Observed Therapy)' | 'Deferred' | 'Contraindicated' | 'Dispensed'
  final String? iptpRemarks;

  // Iron & Folic Acid detailed supplementation (Booklet p. 7 & Register R1/R2)
  final bool ironFolateGiven;
  final String? ironSupplied; // 'YES' | 'NO' | 'UNKNOWN'
  final String? folicAcidSupplied; // 'YES' | 'NO' | 'UNKNOWN'
  final String?
      supplementFormulation; // 'Combined IFA' | 'Separate Iron & Folic Acid' | 'Iron only' | 'Folic acid only' | 'Other'
  final int? tabletsSupplied;
  final int?
      daysSupplied; // Printed MCH Book column: "Number of days IFA supplied"
  final String? dateSupplied;
  final String? supplementRemarks;

  // Preventive, labs & checks
  final bool llinGiven;
  final String? syphilisTestResult; // 'NOT_DONE' | 'NON_REACTIVE' | 'REACTIVE'
  final String? syphilisTreatmentGiven; // 'YES' | 'NO' | 'NOT_APPLICABLE'
  final String? urineProtein; // '-' | '+' | '++' | '+++'
  final String? urineSugar; // '-' | '+' | '++' | '+++'
  final double? visitHb; // g/dL
  final String? repeatHivResult; // 'NON_REACTIVE' | 'REACTIVE' | 'NOT_DONE'
  final String? arvTreatmentStarted; // 'YES' | 'NO' | 'NOT_APPLICABLE'
  final bool
      isFirstTestAt34Plus; // If true, first ever test done late at >=34w, not a retest
  final String? tbScreeningResult; // 'Yes' | 'No'
  final String? dewormingGivenDate;
  final G6pdInvestigation? g6pd;
  final List<InvestigationCheckpoint> checkpoints;
  final String diagnosis; // ICD-10 default Z34.90
  final String? notes;
  final String? nextVisitDate;
  final String? providerAttestation;
  final bool isExternalHistory;
  final String? sourceFacility;
  final String? provenanceSource;

  const AncVisit({
    required this.id,
    required this.patientId,
    required this.pregnancyId,
    this.encounterId,
    required this.visitNumber,
    this.localVisitNumber,
    required this.visitDate,
    required this.workerId,
    required this.gestationalAgeWeeks,
    this.weightKg,
    this.systolic,
    this.diastolic,
    this.fundalHeightCm,
    this.fetalHeartRateBpm,
    this.fetalLie,
    this.fetalPresentation,
    this.fetalDescent,
    this.isHighRisk = false,
    this.riskReason,
    this.complaintBleeding = false,
    this.complaintContractions = false,
    this.oedema,
    this.tetanusDose,
    this.tetanusDate,
    this.tetanusRemarks,
    this.iptpDose,
    this.iptpDate,
    this.iptpStatus,
    this.iptpRemarks,
    this.ironFolateGiven = true,
    this.ironSupplied,
    this.folicAcidSupplied,
    this.supplementFormulation,
    this.tabletsSupplied,
    this.daysSupplied,
    this.dateSupplied,
    this.supplementRemarks,
    this.llinGiven = false,
    this.syphilisTestResult,
    this.syphilisTreatmentGiven,
    this.urineProtein,
    this.urineSugar,
    this.visitHb,
    this.repeatHivResult,
    this.arvTreatmentStarted,
    this.isFirstTestAt34Plus = false,
    this.tbScreeningResult,
    this.dewormingGivenDate,
    this.g6pd,
    this.checkpoints = const [],
    this.diagnosis = 'Z34.90',
    this.notes,
    this.nextVisitDate,
    this.providerAttestation,
    this.isExternalHistory = false,
    this.sourceFacility,
    this.provenanceSource,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'patientId': patientId,
        'pregnancyId': pregnancyId,
        if (encounterId != null) 'encounterId': encounterId,
        'visitNumber': visitNumber,
        if (localVisitNumber != null) 'localVisitNumber': localVisitNumber,
        'visitDate': visitDate.toIso8601String(),
        'workerId': workerId,
        'gestationalAgeWeeks': gestationalAgeWeeks,
        if (weightKg != null) 'weightKg': weightKg,
        if (systolic != null) 'systolic': systolic,
        if (diastolic != null) 'diastolic': diastolic,
        if (fundalHeightCm != null) 'fundalHeightCm': fundalHeightCm,
        if (fetalHeartRateBpm != null) 'fetalHeartRateBpm': fetalHeartRateBpm,
        if (fetalLie != null) 'fetalLie': fetalLie,
        if (fetalPresentation != null) 'fetalPresentation': fetalPresentation,
        if (fetalDescent != null) 'fetalDescent': fetalDescent,
        'isHighRisk': isHighRisk,
        if (riskReason != null) 'riskReason': riskReason,
        'complaintBleeding': complaintBleeding,
        'complaintContractions': complaintContractions,
        if (oedema != null) 'oedema': oedema,
        if (tetanusDose != null) 'tetanusDose': tetanusDose,
        if (tetanusDate != null) 'tetanusDate': tetanusDate,
        if (tetanusRemarks != null) 'tetanusRemarks': tetanusRemarks,
        if (iptpDose != null) 'iptpDose': iptpDose,
        if (iptpDate != null) 'iptpDate': iptpDate,
        if (iptpStatus != null) 'iptpStatus': iptpStatus,
        if (iptpRemarks != null) 'iptpRemarks': iptpRemarks,
        'ironFolateGiven': ironFolateGiven,
        if (ironSupplied != null) 'ironSupplied': ironSupplied,
        if (folicAcidSupplied != null) 'folicAcidSupplied': folicAcidSupplied,
        if (supplementFormulation != null)
          'supplementFormulation': supplementFormulation,
        if (tabletsSupplied != null) 'tabletsSupplied': tabletsSupplied,
        if (daysSupplied != null) 'daysSupplied': daysSupplied,
        if (dateSupplied != null) 'dateSupplied': dateSupplied,
        if (supplementRemarks != null) 'supplementRemarks': supplementRemarks,
        'llinGiven': llinGiven,
        if (syphilisTestResult != null)
          'syphilisTestResult': syphilisTestResult,
        if (syphilisTreatmentGiven != null)
          'syphilisTreatmentGiven': syphilisTreatmentGiven,
        if (urineProtein != null) 'urineProtein': urineProtein,
        if (urineSugar != null) 'urineSugar': urineSugar,
        if (visitHb != null) 'visitHb': visitHb,
        if (repeatHivResult != null) 'repeatHivResult': repeatHivResult,
        if (arvTreatmentStarted != null)
          'arvTreatmentStarted': arvTreatmentStarted,
        'isFirstTestAt34Plus': isFirstTestAt34Plus,
        if (tbScreeningResult != null) 'tbScreeningResult': tbScreeningResult,
        if (dewormingGivenDate != null)
          'dewormingGivenDate': dewormingGivenDate,
        if (g6pd != null) 'g6pd': g6pd!.toJson(),
        'checkpoints': checkpoints.map((c) => c.toJson()).toList(),
        'diagnosis': diagnosis,
        if (notes != null) 'notes': notes,
        if (nextVisitDate != null) 'nextVisitDate': nextVisitDate,
        if (providerAttestation != null)
          'providerAttestation': providerAttestation,
        'isExternalHistory': isExternalHistory,
        if (sourceFacility != null) 'sourceFacility': sourceFacility,
        if (provenanceSource != null) 'provenanceSource': provenanceSource,
      };

  factory AncVisit.fromJson(Map<String, dynamic> json) => AncVisit(
        id: json['id'] as String,
        patientId: json['patientId'] as String,
        pregnancyId: json['pregnancyId'] as String,
        encounterId: json['encounterId'] as String?,
        visitNumber: json['visitNumber'] as int? ?? 1,
        localVisitNumber: (json['localVisitNumber'] as num?)?.toInt(),
        visitDate: DateTime.tryParse(json['visitDate'] as String? ?? '') ??
            DateTime.now(),
        workerId: json['workerId'] as String,
        gestationalAgeWeeks: json['gestationalAgeWeeks'] as int? ?? 12,
        weightKg: (json['weightKg'] as num?)?.toDouble(),
        systolic: (json['systolic'] as num?)?.toInt(),
        diastolic: (json['diastolic'] as num?)?.toInt(),
        fundalHeightCm: (json['fundalHeightCm'] as num?)?.toDouble(),
        fetalHeartRateBpm: json['fetalHeartRateBpm'] as String?,
        fetalLie: json['fetalLie'] as String?,
        fetalPresentation: json['fetalPresentation'] as String?,
        fetalDescent: json['fetalDescent'] as String?,
        isHighRisk: json['isHighRisk'] as bool? ?? false,
        riskReason: json['riskReason'] as String?,
        complaintBleeding: json['complaintBleeding'] as bool? ?? false,
        complaintContractions: json['complaintContractions'] as bool? ?? false,
        oedema: json['oedema'] as String?,
        tetanusDose: json['tetanusDose'] as String?,
        tetanusDate: json['tetanusDate'] as String?,
        tetanusRemarks: json['tetanusRemarks'] as String?,
        iptpDose: (json['iptpDose'] as num?)?.toInt(),
        iptpDate: json['iptpDate'] as String?,
        iptpStatus: json['iptpStatus'] as String?,
        iptpRemarks: json['iptpRemarks'] as String?,
        ironFolateGiven: json['ironFolateGiven'] as bool? ?? true,
        ironSupplied: json['ironSupplied'] as String?,
        folicAcidSupplied: json['folicAcidSupplied'] as String?,
        supplementFormulation: json['supplementFormulation'] as String?,
        tabletsSupplied: (json['tabletsSupplied'] as num?)?.toInt(),
        daysSupplied: (json['daysSupplied'] as num?)?.toInt(),
        dateSupplied: json['dateSupplied'] as String?,
        supplementRemarks: json['supplementRemarks'] as String?,
        llinGiven: json['llinGiven'] as bool? ?? false,
        syphilisTestResult: json['syphilisTestResult'] as String?,
        syphilisTreatmentGiven: json['syphilisTreatmentGiven'] as String?,
        urineProtein: json['urineProtein'] as String?,
        urineSugar: json['urineSugar'] as String?,
        visitHb: (json['visitHb'] as num?)?.toDouble(),
        repeatHivResult: json['repeatHivResult'] as String?,
        arvTreatmentStarted: json['arvTreatmentStarted'] as String?,
        isFirstTestAt34Plus: json['isFirstTestAt34Plus'] as bool? ?? false,
        tbScreeningResult: json['tbScreeningResult'] as String?,
        dewormingGivenDate: json['dewormingGivenDate'] as String?,
        g6pd: json['g6pd'] != null
            ? G6pdInvestigation.fromJson(json['g6pd'] as Map<String, dynamic>)
            : null,
        checkpoints: (json['checkpoints'] as List<dynamic>?)
                ?.map((e) =>
                    InvestigationCheckpoint.fromJson(e as Map<String, dynamic>))
                .toList() ??
            const [],
        diagnosis: json['diagnosis'] as String? ?? 'Z34.90',
        notes: json['notes'] as String?,
        nextVisitDate: json['nextVisitDate'] as String?,
        providerAttestation: json['providerAttestation'] as String?,
        isExternalHistory: json['isExternalHistory'] as bool? ?? false,
        sourceFacility: json['sourceFacility'] as String?,
        provenanceSource: json['provenanceSource'] as String?,
      );
}

@immutable
class DeliveryRecord {
  final String id;
  final String patientId;
  final String pregnancyId;
  final DateTime deliveryDate;
  final String deliveryTime; // e.g. '14:30'
  final String workerId;
  final String
      deliveryMode; // 'Spontaneous Vertex Delivery (SVD)', 'Assisted Breech', etc.
  final String
      outcome; // 'Live Birth (Singleton)', 'Fresh Stillbirth (FSB)', etc.
  final String babySex; // 'Female' | 'Male' | 'Unidentified'
  final double birthWeightKg;
  final int apgarScore1Min;
  final int apgarScore5Min;
  final String
      perinealStatus; // 'Intact (No tear)', '1st Degree Tear', '2nd Degree Tear', etc.
  final String placentaDelivered; // 'COMPLETE' | 'INCOMPLETE'
  final int bloodLossMl;
  final bool oxytocinGiven; // AMTSL 10IU
  final String diagnosis; // ICD-10 default O80
  final String? complications;
  final String? notes;

  // External delivery & provenance (Booklet p. 23 & Spec Rule)
  final bool isExternalDelivery;
  final String?
      placeOfDelivery; // 'CHPS' | 'Health Centre' | 'Hospital' | 'Home' | 'Other'
  final String? facilityName;
  final String?
      birthAttendantType; // 'Doctor' | 'Midwife' | 'Nurse' | 'TBA' | 'Relative' | 'Other'
  final String? attendantName;

  // ANC History prior to Delivery (GHS MCH-D Delivery Register)
  final String? firstAncVisitDate;
  final String? lastAncVisitDate;
  final int? totalAncVisits;

  // Labour & birth clinical specifics (Booklet p. 23)
  final int? gestationalAgeWeeks;
  final String? placentaDeliveryTime;
  final int? durationOfLabourHours;
  final int? durationOfLabourMinutes;
  final String? indicationForVacuumOrCs;
  final String? anaesthesia; // 'No' | 'Epidural' | 'Spinal' | 'General'
  final bool bloodTransfusion;
  final int? bloodTransfusionUnits;
  final bool manualRemovalOfPlacenta;
  final bool earlyBreastfeedingInitiated; // within 30 min
  final bool skinToSkinContact;
  final String? skinToSkinNotDoneReason;

  // Mother's condition at discharge (Booklet p. 23)
  final String? maternalDischargeDate;
  final int? maternalDischargeSys;
  final int? maternalDischargeDia;
  final int? maternalDischargePulse;
  final double? maternalDischargeTemp;
  final String? uterusCondition; // 'Contracted' | 'Not Contracted'
  final double? dischargeFundalHeightCm;
  final String? lochiaColour; // 'Rubra' | 'Serosa' | 'Alba'
  final String? lochiaOdour; // 'Normal' | 'Foul'
  final String? incisionPerineumStatus; // 'Clean' | 'Infected' | 'Other'
  final String? breastCondition; // 'Lactating' | 'Not Lactating' | 'Engorged'
  final int? dischargeIfaDaysSupplied;
  final String? dischargeNextVisitDate;
  final String? plannedPnc1Date; // 24-48 hrs
  final String? plannedPnc2Date; // 6th/7th day
  final String? plannedPnc3Date; // at 6 weeks

  // Baby details & multiple births (Booklet p. 24)
  final String
      numberOfBabies; // 'Single' | 'Multiple - Twin' | 'Multiple - Triplet' | 'Other'
  final double? birthLengthCm;
  final double? headCircumferenceCm;
  final bool babyResuscitation;
  final String? babyResuscitationDetails;
  final bool congenitalMalformation;
  final String? congenitalMalformationDetails;
  final String? linkedChildId;

  // Baby discharge summary (Booklet p. 24)
  final String? babyDischargeDate;
  final double? babyDischargeWeightKg;
  final int? babyDischargeHeartRate;
  final int? babyDischargeRespRate;
  final double? babyDischargeTemp;
  final bool babyBreastfeedingInitiated;
  final bool babySucklingEstablished;
  final bool babyMeconiumPassed;
  final bool babyUrinePassed;
  final bool babyEyeCareGiven;
  final bool babyCordCareGiven;
  final String? babyVitaminKDate;
  final String? babyBcgDate;
  final String? babyOpv0Date;
  final String? babyHepatitisBDate;
  final String? babyDischargeCondition;

  const DeliveryRecord({
    required this.id,
    required this.patientId,
    required this.pregnancyId,
    required this.deliveryDate,
    this.deliveryTime = '12:00',
    required this.workerId,
    this.deliveryMode = 'Spontaneous Vertex Delivery (SVD)',
    this.outcome = 'Live Birth (Singleton)',
    required this.babySex,
    required this.birthWeightKg,
    this.apgarScore1Min = 8,
    this.apgarScore5Min = 10,
    this.perinealStatus = 'Intact (No tear)',
    this.placentaDelivered = 'COMPLETE',
    this.bloodLossMl = 250,
    this.oxytocinGiven = true,
    this.diagnosis = 'O80',
    this.complications,
    this.notes,
    this.isExternalDelivery = false,
    this.placeOfDelivery,
    this.facilityName,
    this.birthAttendantType,
    this.attendantName,
    this.firstAncVisitDate,
    this.lastAncVisitDate,
    this.totalAncVisits,
    this.gestationalAgeWeeks,
    this.placentaDeliveryTime,
    this.durationOfLabourHours,
    this.durationOfLabourMinutes,
    this.indicationForVacuumOrCs,
    this.anaesthesia,
    this.bloodTransfusion = false,
    this.bloodTransfusionUnits,
    this.manualRemovalOfPlacenta = false,
    this.earlyBreastfeedingInitiated = true,
    this.skinToSkinContact = true,
    this.skinToSkinNotDoneReason,
    this.maternalDischargeDate,
    this.maternalDischargeSys,
    this.maternalDischargeDia,
    this.maternalDischargePulse,
    this.maternalDischargeTemp,
    this.uterusCondition,
    this.dischargeFundalHeightCm,
    this.lochiaColour,
    this.lochiaOdour,
    this.incisionPerineumStatus,
    this.breastCondition,
    this.dischargeIfaDaysSupplied,
    this.dischargeNextVisitDate,
    this.plannedPnc1Date,
    this.plannedPnc2Date,
    this.plannedPnc3Date,
    this.numberOfBabies = 'Single',
    this.birthLengthCm,
    this.headCircumferenceCm,
    this.babyResuscitation = false,
    this.babyResuscitationDetails,
    this.congenitalMalformation = false,
    this.congenitalMalformationDetails,
    this.linkedChildId,
    this.babyDischargeDate,
    this.babyDischargeWeightKg,
    this.babyDischargeHeartRate,
    this.babyDischargeRespRate,
    this.babyDischargeTemp,
    this.babyBreastfeedingInitiated = true,
    this.babySucklingEstablished = true,
    this.babyMeconiumPassed = true,
    this.babyUrinePassed = true,
    this.babyEyeCareGiven = true,
    this.babyCordCareGiven = true,
    this.babyVitaminKDate,
    this.babyBcgDate,
    this.babyOpv0Date,
    this.babyHepatitisBDate,
    this.babyDischargeCondition,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'patientId': patientId,
        'pregnancyId': pregnancyId,
        'deliveryDate': deliveryDate.toIso8601String(),
        'deliveryTime': deliveryTime,
        'workerId': workerId,
        'deliveryMode': deliveryMode,
        'outcome': outcome,
        'babySex': babySex,
        'birthWeightKg': birthWeightKg,
        'apgarScore1Min': apgarScore1Min,
        'apgarScore5Min': apgarScore5Min,
        'perinealStatus': perinealStatus,
        'placentaDelivered': placentaDelivered,
        'bloodLossMl': bloodLossMl,
        'oxytocinGiven': oxytocinGiven,
        'diagnosis': diagnosis,
        if (complications != null) 'complications': complications,
        if (notes != null) 'notes': notes,
        'isExternalDelivery': isExternalDelivery,
        if (placeOfDelivery != null) 'placeOfDelivery': placeOfDelivery,
        if (facilityName != null) 'facilityName': facilityName,
        if (birthAttendantType != null)
          'birthAttendantType': birthAttendantType,
        if (attendantName != null) 'attendantName': attendantName,
        if (firstAncVisitDate != null) 'firstAncVisitDate': firstAncVisitDate,
        if (lastAncVisitDate != null) 'lastAncVisitDate': lastAncVisitDate,
        if (totalAncVisits != null) 'totalAncVisits': totalAncVisits,
        if (gestationalAgeWeeks != null)
          'gestationalAgeWeeks': gestationalAgeWeeks,
        if (placentaDeliveryTime != null)
          'placentaDeliveryTime': placentaDeliveryTime,
        if (durationOfLabourHours != null)
          'durationOfLabourHours': durationOfLabourHours,
        if (durationOfLabourMinutes != null)
          'durationOfLabourMinutes': durationOfLabourMinutes,
        if (indicationForVacuumOrCs != null)
          'indicationForVacuumOrCs': indicationForVacuumOrCs,
        if (anaesthesia != null) 'anaesthesia': anaesthesia,
        'bloodTransfusion': bloodTransfusion,
        if (bloodTransfusionUnits != null)
          'bloodTransfusionUnits': bloodTransfusionUnits,
        'manualRemovalOfPlacenta': manualRemovalOfPlacenta,
        'earlyBreastfeedingInitiated': earlyBreastfeedingInitiated,
        'skinToSkinContact': skinToSkinContact,
        if (skinToSkinNotDoneReason != null)
          'skinToSkinNotDoneReason': skinToSkinNotDoneReason,
        if (maternalDischargeDate != null)
          'maternalDischargeDate': maternalDischargeDate,
        if (maternalDischargeSys != null)
          'maternalDischargeSys': maternalDischargeSys,
        if (maternalDischargeDia != null)
          'maternalDischargeDia': maternalDischargeDia,
        if (maternalDischargePulse != null)
          'maternalDischargePulse': maternalDischargePulse,
        if (maternalDischargeTemp != null)
          'maternalDischargeTemp': maternalDischargeTemp,
        if (uterusCondition != null) 'uterusCondition': uterusCondition,
        if (dischargeFundalHeightCm != null)
          'dischargeFundalHeightCm': dischargeFundalHeightCm,
        if (lochiaColour != null) 'lochiaColour': lochiaColour,
        if (lochiaOdour != null) 'lochiaOdour': lochiaOdour,
        if (incisionPerineumStatus != null)
          'incisionPerineumStatus': incisionPerineumStatus,
        if (breastCondition != null) 'breastCondition': breastCondition,
        if (dischargeIfaDaysSupplied != null)
          'dischargeIfaDaysSupplied': dischargeIfaDaysSupplied,
        if (dischargeNextVisitDate != null)
          'dischargeNextVisitDate': dischargeNextVisitDate,
        if (plannedPnc1Date != null) 'plannedPnc1Date': plannedPnc1Date,
        if (plannedPnc2Date != null) 'plannedPnc2Date': plannedPnc2Date,
        if (plannedPnc3Date != null) 'plannedPnc3Date': plannedPnc3Date,
        'numberOfBabies': numberOfBabies,
        if (birthLengthCm != null) 'birthLengthCm': birthLengthCm,
        if (headCircumferenceCm != null)
          'headCircumferenceCm': headCircumferenceCm,
        'babyResuscitation': babyResuscitation,
        if (babyResuscitationDetails != null)
          'babyResuscitationDetails': babyResuscitationDetails,
        'congenitalMalformation': congenitalMalformation,
        if (congenitalMalformationDetails != null)
          'congenitalMalformationDetails': congenitalMalformationDetails,
        if (linkedChildId != null) 'linkedChildId': linkedChildId,
        if (babyDischargeDate != null) 'babyDischargeDate': babyDischargeDate,
        if (babyDischargeWeightKg != null)
          'babyDischargeWeightKg': babyDischargeWeightKg,
        if (babyDischargeHeartRate != null)
          'babyDischargeHeartRate': babyDischargeHeartRate,
        if (babyDischargeRespRate != null)
          'babyDischargeRespRate': babyDischargeRespRate,
        if (babyDischargeTemp != null) 'babyDischargeTemp': babyDischargeTemp,
        'babyBreastfeedingInitiated': babyBreastfeedingInitiated,
        'babySucklingEstablished': babySucklingEstablished,
        'babyMeconiumPassed': babyMeconiumPassed,
        'babyUrinePassed': babyUrinePassed,
        'babyEyeCareGiven': babyEyeCareGiven,
        'babyCordCareGiven': babyCordCareGiven,
        if (babyVitaminKDate != null) 'babyVitaminKDate': babyVitaminKDate,
        if (babyBcgDate != null) 'babyBcgDate': babyBcgDate,
        if (babyOpv0Date != null) 'babyOpv0Date': babyOpv0Date,
        if (babyHepatitisBDate != null)
          'babyHepatitisBDate': babyHepatitisBDate,
        if (babyDischargeCondition != null)
          'babyDischargeCondition': babyDischargeCondition,
      };

  factory DeliveryRecord.fromJson(Map<String, dynamic> json) => DeliveryRecord(
        id: json['id'] as String,
        patientId: json['patientId'] as String,
        pregnancyId: json['pregnancyId'] as String,
        deliveryDate:
            DateTime.tryParse(json['deliveryDate'] as String? ?? '') ??
                DateTime.now(),
        deliveryTime: json['deliveryTime'] as String? ?? '12:00',
        workerId: json['workerId'] as String,
        deliveryMode: json['deliveryMode'] as String? ??
            'Spontaneous Vertex Delivery (SVD)',
        outcome: json['outcome'] as String? ?? 'Live Birth (Singleton)',
        babySex: json['babySex'] as String? ?? 'Female',
        birthWeightKg: (json['birthWeightKg'] as num?)?.toDouble() ?? 3.2,
        apgarScore1Min: json['apgarScore1Min'] as int? ?? 8,
        apgarScore5Min: json['apgarScore5Min'] as int? ?? 10,
        perinealStatus: json['perinealStatus'] as String? ?? 'Intact (No tear)',
        placentaDelivered: json['placentaDelivered'] as String? ?? 'COMPLETE',
        bloodLossMl: json['bloodLossMl'] as int? ?? 250,
        oxytocinGiven: json['oxytocinGiven'] as bool? ?? true,
        diagnosis: json['diagnosis'] as String? ?? 'O80',
        complications: json['complications'] as String?,
        notes: json['notes'] as String?,
        isExternalDelivery: json['isExternalDelivery'] as bool? ?? false,
        placeOfDelivery: json['placeOfDelivery'] as String?,
        facilityName: json['facilityName'] as String?,
        birthAttendantType: json['birthAttendantType'] as String?,
        attendantName: json['attendantName'] as String?,
        firstAncVisitDate: json['firstAncVisitDate'] as String?,
        lastAncVisitDate: json['lastAncVisitDate'] as String?,
        totalAncVisits: (json['totalAncVisits'] as num?)?.toInt(),
        gestationalAgeWeeks: (json['gestationalAgeWeeks'] as num?)?.toInt(),
        placentaDeliveryTime: json['placentaDeliveryTime'] as String?,
        durationOfLabourHours: (json['durationOfLabourHours'] as num?)?.toInt(),
        durationOfLabourMinutes:
            (json['durationOfLabourMinutes'] as num?)?.toInt(),
        indicationForVacuumOrCs: json['indicationForVacuumOrCs'] as String?,
        anaesthesia: json['anaesthesia'] as String?,
        bloodTransfusion: json['bloodTransfusion'] as bool? ?? false,
        bloodTransfusionUnits: (json['bloodTransfusionUnits'] as num?)?.toInt(),
        manualRemovalOfPlacenta:
            json['manualRemovalOfPlacenta'] as bool? ?? false,
        earlyBreastfeedingInitiated:
            json['earlyBreastfeedingInitiated'] as bool? ?? true,
        skinToSkinContact: json['skinToSkinContact'] as bool? ?? true,
        skinToSkinNotDoneReason: json['skinToSkinNotDoneReason'] as String?,
        maternalDischargeDate: json['maternalDischargeDate'] as String?,
        maternalDischargeSys: (json['maternalDischargeSys'] as num?)?.toInt(),
        maternalDischargeDia: (json['maternalDischargeDia'] as num?)?.toInt(),
        maternalDischargePulse:
            (json['maternalDischargePulse'] as num?)?.toInt(),
        maternalDischargeTemp:
            (json['maternalDischargeTemp'] as num?)?.toDouble(),
        uterusCondition: json['uterusCondition'] as String?,
        dischargeFundalHeightCm:
            (json['dischargeFundalHeightCm'] as num?)?.toDouble(),
        lochiaColour: json['lochiaColour'] as String?,
        lochiaOdour: json['lochiaOdour'] as String?,
        incisionPerineumStatus: json['incisionPerineumStatus'] as String?,
        breastCondition: json['breastCondition'] as String?,
        dischargeIfaDaysSupplied:
            (json['dischargeIfaDaysSupplied'] as num?)?.toInt(),
        dischargeNextVisitDate: json['dischargeNextVisitDate'] as String?,
        plannedPnc1Date: json['plannedPnc1Date'] as String?,
        plannedPnc2Date: json['plannedPnc2Date'] as String?,
        plannedPnc3Date: json['plannedPnc3Date'] as String?,
        numberOfBabies: json['numberOfBabies'] as String? ?? 'Single',
        birthLengthCm: (json['birthLengthCm'] as num?)?.toDouble(),
        headCircumferenceCm: (json['headCircumferenceCm'] as num?)?.toDouble(),
        babyResuscitation: json['babyResuscitation'] as bool? ?? false,
        babyResuscitationDetails: json['babyResuscitationDetails'] as String?,
        congenitalMalformation:
            json['congenitalMalformation'] as bool? ?? false,
        congenitalMalformationDetails:
            json['congenitalMalformationDetails'] as String?,
        linkedChildId: json['linkedChildId'] as String?,
        babyDischargeDate: json['babyDischargeDate'] as String?,
        babyDischargeWeightKg:
            (json['babyDischargeWeightKg'] as num?)?.toDouble(),
        babyDischargeHeartRate:
            (json['babyDischargeHeartRate'] as num?)?.toInt(),
        babyDischargeRespRate: (json['babyDischargeRespRate'] as num?)?.toInt(),
        babyDischargeTemp: (json['babyDischargeTemp'] as num?)?.toDouble(),
        babyBreastfeedingInitiated:
            json['babyBreastfeedingInitiated'] as bool? ?? true,
        babySucklingEstablished:
            json['babySucklingEstablished'] as bool? ?? true,
        babyMeconiumPassed: json['babyMeconiumPassed'] as bool? ?? true,
        babyUrinePassed: json['babyUrinePassed'] as bool? ?? true,
        babyEyeCareGiven: json['babyEyeCareGiven'] as bool? ?? true,
        babyCordCareGiven: json['babyCordCareGiven'] as bool? ?? true,
        babyVitaminKDate: json['babyVitaminKDate'] as String?,
        babyBcgDate: json['babyBcgDate'] as String?,
        babyOpv0Date: json['babyOpv0Date'] as String?,
        babyHepatitisBDate: json['babyHepatitisBDate'] as String?,
        babyDischargeCondition: json['babyDischargeCondition'] as String?,
      );
}

@immutable
class PncVisit {
  final String id;
  final String patientId;
  final String pregnancyId;
  final String? encounterId;
  final String target; // 'MOTHER' | 'CHILD'
  final String timing; // 'Contact 1: First 24 Hours Postpartum', etc.
  final DateTime visitDate;
  final String workerId;

  // Mother parameters (Booklet p. 25)
  final int? maternalSys;
  final int? maternalDia;
  final double? maternalTemp;
  final double? maternalWeightKg;
  final int? maternalPulseBpm;
  final String? urineProtein; // '-' | '+' | '++' | '+++'
  final String? urineSugar; // '-' | '+' | '++' | '+++'
  final double? fundalHeightCm;
  final String? fundalInvolution;
  final String? lochia; // 'NORMAL' | 'EXCESSIVE' | 'FOUL' or detailed
  final String? lochiaColour; // 'Rubra' | 'Serosa' | 'Alba'
  final String? lochiaOdour; // 'Normal' | 'Foul'
  final String? lochiaVolume; // 'Normal' | 'Excessive'
  final String? breastLactation;
  final String?
      breastCondition; // 'Soft' | 'Engorged' | 'Mastitis' | 'Cracked Nipple'
  final String? perineumStatus;
  final String?
      incisionPerineumStatus; // 'Clean' | 'Infected' | 'Healing' | 'Intact'

  // Maternal Mental Health Screening (Booklet p. 25 note)
  final bool
      moodChangesObserved; // Prompt: "Have you observed any unusual change in your mood or feelings?"
  final String? moodChangesNotes;

  // Dispensing & Plan (Booklet p. 25)
  final int? ifaDaysSupplied;
  final String? nextVisitDate;
  final String? providerAttestation;

  // Postpartum Investigations (Booklet p. 25)
  final double? postpartumHb;
  final bool hivRetestOffered;
  final String?
      hivRetestResult; // 'Pending' | 'Non-reactive' | 'Reactive' | 'Declined' | 'Not Done'
  final String? otherInvestigations;

  // Family Planning Service (Booklet p. 25)
  final String? familyPlanningCounseling; // 'Yes' | 'No' | method text
  final String?
      fpMethodOfChoice; // 'LAM' | 'Implants' | 'Depo-Provera' | 'IUD' | 'POP' | 'Condoms' | 'Tubal Ligation' | 'None'
  final String? fpRemarks;

  // Child parameters
  final String? linkedChildPatientId;
  final double? newbornWeightKg;
  final double? newbornTemp;
  final String? feedingStatus;
  final String? cordStatus; // 'CLEAN' | 'MOIST' | 'INFECTED' or detailed
  final String? jaundiceStatus;
  final bool? birthImmunizationsGiven;
  final String diagnosis; // Z39.2 for mother, Z76.2 for child
  final String? notes;

  const PncVisit({
    required this.id,
    required this.patientId,
    required this.pregnancyId,
    this.encounterId,
    this.target = 'MOTHER',
    required this.timing,
    required this.visitDate,
    required this.workerId,
    this.maternalSys,
    this.maternalDia,
    this.maternalTemp,
    this.maternalWeightKg,
    this.maternalPulseBpm,
    this.urineProtein,
    this.urineSugar,
    this.fundalHeightCm,
    this.fundalInvolution,
    this.lochia,
    this.lochiaColour,
    this.lochiaOdour,
    this.lochiaVolume,
    this.breastLactation,
    this.breastCondition,
    this.perineumStatus,
    this.incisionPerineumStatus,
    this.moodChangesObserved = false,
    this.moodChangesNotes,
    this.ifaDaysSupplied,
    this.nextVisitDate,
    this.providerAttestation,
    this.postpartumHb,
    this.hivRetestOffered = false,
    this.hivRetestResult,
    this.otherInvestigations,
    this.familyPlanningCounseling,
    this.fpMethodOfChoice,
    this.fpRemarks,
    this.linkedChildPatientId,
    this.newbornWeightKg,
    this.newbornTemp,
    this.feedingStatus,
    this.cordStatus,
    this.jaundiceStatus,
    this.birthImmunizationsGiven,
    this.diagnosis = 'Z39.2',
    this.notes,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'patientId': patientId,
        'pregnancyId': pregnancyId,
        if (encounterId != null) 'encounterId': encounterId,
        'target': target,
        'timing': timing,
        'visitDate': visitDate.toIso8601String(),
        'workerId': workerId,
        if (maternalSys != null) 'maternalSys': maternalSys,
        if (maternalDia != null) 'maternalDia': maternalDia,
        if (maternalTemp != null) 'maternalTemp': maternalTemp,
        if (maternalWeightKg != null) 'maternalWeightKg': maternalWeightKg,
        if (maternalPulseBpm != null) 'maternalPulseBpm': maternalPulseBpm,
        if (urineProtein != null) 'urineProtein': urineProtein,
        if (urineSugar != null) 'urineSugar': urineSugar,
        if (fundalHeightCm != null) 'fundalHeightCm': fundalHeightCm,
        if (fundalInvolution != null) 'fundalInvolution': fundalInvolution,
        if (lochia != null) 'lochia': lochia,
        if (lochiaColour != null) 'lochiaColour': lochiaColour,
        if (lochiaOdour != null) 'lochiaOdour': lochiaOdour,
        if (lochiaVolume != null) 'lochiaVolume': lochiaVolume,
        if (breastLactation != null) 'breastLactation': breastLactation,
        if (breastCondition != null) 'breastCondition': breastCondition,
        if (perineumStatus != null) 'perineumStatus': perineumStatus,
        if (incisionPerineumStatus != null)
          'incisionPerineumStatus': incisionPerineumStatus,
        'moodChangesObserved': moodChangesObserved,
        if (moodChangesNotes != null) 'moodChangesNotes': moodChangesNotes,
        if (ifaDaysSupplied != null) 'ifaDaysSupplied': ifaDaysSupplied,
        if (nextVisitDate != null) 'nextVisitDate': nextVisitDate,
        if (providerAttestation != null)
          'providerAttestation': providerAttestation,
        if (postpartumHb != null) 'postpartumHb': postpartumHb,
        'hivRetestOffered': hivRetestOffered,
        if (hivRetestResult != null) 'hivRetestResult': hivRetestResult,
        if (otherInvestigations != null)
          'otherInvestigations': otherInvestigations,
        if (familyPlanningCounseling != null)
          'familyPlanningCounseling': familyPlanningCounseling,
        if (fpMethodOfChoice != null) 'fpMethodOfChoice': fpMethodOfChoice,
        if (fpRemarks != null) 'fpRemarks': fpRemarks,
        if (linkedChildPatientId != null)
          'linkedChildPatientId': linkedChildPatientId,
        if (newbornWeightKg != null) 'newbornWeightKg': newbornWeightKg,
        if (newbornTemp != null) 'newbornTemp': newbornTemp,
        if (feedingStatus != null) 'feedingStatus': feedingStatus,
        if (cordStatus != null) 'cordStatus': cordStatus,
        if (jaundiceStatus != null) 'jaundiceStatus': jaundiceStatus,
        if (birthImmunizationsGiven != null)
          'birthImmunizationsGiven': birthImmunizationsGiven,
        'diagnosis': diagnosis,
        if (notes != null) 'notes': notes,
      };

  factory PncVisit.fromJson(Map<String, dynamic> json) => PncVisit(
        id: json['id'] as String,
        patientId: json['patientId'] as String,
        pregnancyId: json['pregnancyId'] as String,
        encounterId: json['encounterId'] as String?,
        target: json['target'] as String? ?? 'MOTHER',
        timing:
            json['timing'] as String? ?? 'Contact 1: First 24 Hours Postpartum',
        visitDate: DateTime.tryParse(json['visitDate'] as String? ?? '') ??
            DateTime.now(),
        workerId: json['workerId'] as String,
        maternalSys: (json['maternalSys'] as num?)?.toInt(),
        maternalDia: (json['maternalDia'] as num?)?.toInt(),
        maternalTemp: (json['maternalTemp'] as num?)?.toDouble(),
        maternalWeightKg: (json['maternalWeightKg'] as num?)?.toDouble(),
        maternalPulseBpm: (json['maternalPulseBpm'] as num?)?.toInt(),
        urineProtein: json['urineProtein'] as String?,
        urineSugar: json['urineSugar'] as String?,
        fundalHeightCm: (json['fundalHeightCm'] as num?)?.toDouble(),
        fundalInvolution: json['fundalInvolution'] as String?,
        lochia: json['lochia'] as String?,
        lochiaColour: json['lochiaColour'] as String?,
        lochiaOdour: json['lochiaOdour'] as String?,
        lochiaVolume: json['lochiaVolume'] as String?,
        breastLactation: json['breastLactation'] as String?,
        breastCondition: json['breastCondition'] as String?,
        perineumStatus: json['perineumStatus'] as String?,
        incisionPerineumStatus: json['incisionPerineumStatus'] as String?,
        moodChangesObserved: json['moodChangesObserved'] as bool? ?? false,
        moodChangesNotes: json['moodChangesNotes'] as String?,
        ifaDaysSupplied: (json['ifaDaysSupplied'] as num?)?.toInt(),
        nextVisitDate: json['nextVisitDate'] as String?,
        providerAttestation: json['providerAttestation'] as String?,
        postpartumHb: (json['postpartumHb'] as num?)?.toDouble(),
        hivRetestOffered: json['hivRetestOffered'] as bool? ?? false,
        hivRetestResult: json['hivRetestResult'] as String?,
        otherInvestigations: json['otherInvestigations'] as String?,
        familyPlanningCounseling: json['familyPlanningCounseling'] as String?,
        fpMethodOfChoice: json['fpMethodOfChoice'] as String?,
        fpRemarks: json['fpRemarks'] as String?,
        linkedChildPatientId: json['linkedChildPatientId'] as String?,
        newbornWeightKg: (json['newbornWeightKg'] as num?)?.toDouble(),
        newbornTemp: (json['newbornTemp'] as num?)?.toDouble(),
        feedingStatus: json['feedingStatus'] as String?,
        cordStatus: json['cordStatus'] as String?,
        jaundiceStatus: json['jaundiceStatus'] as String?,
        birthImmunizationsGiven: json['birthImmunizationsGiven'] as bool?,
        diagnosis: json['diagnosis'] as String? ?? 'Z39.2',
        notes: json['notes'] as String?,
      );
}
