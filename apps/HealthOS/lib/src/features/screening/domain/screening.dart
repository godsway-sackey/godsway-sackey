import 'package:gs_domain_common/gs_domain_common.dart';
import 'package:meta/meta.dart';
import 'package:gs_screening_domain/gs_screening_domain.dart';

@immutable
class TbScreeningRecord {
  final String id;
  final String patientId;
  final DateTime screeningDate;
  final String workerId;
  final String screeningSite;
  final String? referralBy;
  final String? riskPopulation;
  final bool isChild;

  // 5a. Adult TB Screening (Age >= 15)
  final bool cough;
  final String? coughDuration;
  final bool lossOfWeight;
  final String? weightLossDuration;
  final bool nightSweats;
  final String? nightSweatsDuration;
  final bool fever;
  final String? feverDuration;
  final bool chestPain;
  final String? chestPainDuration;
  final bool contactOfPtbPatient;
  final String? contactDuration;

  // 5b. Child TB Screening (Age < 15)
  final bool childCough;
  final String? childCoughDuration;
  final bool failureToThrive;
  final String? failureToThriveDuration;
  final bool malnutrition;
  final String? malnutritionDuration;
  final bool childFever;
  final String? childFeverDuration;
  final bool difficultyBreathing;
  final String? difficultyBreathingDuration;
  final bool childContactOfPtbPatient;
  final String? childContactDuration;

  // 5c. Chest X-Ray
  final String xrayResult; // 'NOT_DONE', 'NORMAL', 'ABNORMAL'

  // Presumptive evaluation
  final bool isPresumptiveTb;
  final String outcome; // 'NEGATIVE' | 'REFERRED_FOR_TESTING' | 'ON_DOTS_TREATMENT_SUPPORT'

  // 6. Specimen Collection (Stop at screening and sample collection)
  final bool sampleCollected;
  final DateTime? sampleCollectionDate; // Date sputum received / collected
  final String? sampleSentToLabDestination; // Where sample was sent to
  final DateTime? sampleSentDate; // Date sputum sent to lab

  // Preserved / legacy compatibility fields
  final String? referralDestination;
  final String? specimenCollected;
  final String? districtTbNumber;
  final String? dotsRegimen;
  final String? dotsAdherence;
  final String? notes;

  const TbScreeningRecord({
    required this.id,
    required this.patientId,
    required this.screeningDate,
    required this.workerId,
    this.screeningSite = 'GENERAL_OPD',
    this.referralBy,
    this.riskPopulation,
    this.isChild = false,
    // Adult parameters
    bool? cough,
    this.coughDuration,
    bool? lossOfWeight,
    this.weightLossDuration,
    this.nightSweats = false,
    this.nightSweatsDuration,
    bool? fever,
    this.feverDuration,
    bool? chestPain,
    this.chestPainDuration,
    bool? contactOfPtbPatient,
    this.contactDuration,
    // Child parameters
    this.childCough = false,
    this.childCoughDuration,
    this.failureToThrive = false,
    this.failureToThriveDuration,
    this.malnutrition = false,
    this.malnutritionDuration,
    this.childFever = false,
    this.childFeverDuration,
    this.difficultyBreathing = false,
    this.difficultyBreathingDuration,
    this.childContactOfPtbPatient = false,
    this.childContactDuration,
    // X-Ray
    this.xrayResult = 'NOT_DONE',
    // Presumptive & outcome
    required this.isPresumptiveTb,
    required this.outcome,
    // Specimen collection
    bool? sampleCollected,
    this.sampleCollectionDate,
    this.sampleSentToLabDestination,
    this.sampleSentDate,
    // Legacy support parameters
    bool? coughTwoWeeksOrMore,
    bool? persistentFever,
    bool? unexplainedWeightLoss,
    bool? hemoptysisOrChestPain,
    bool? hasTbContactHistory,
    this.referralDestination,
    this.specimenCollected,
    this.districtTbNumber,
    this.dotsRegimen,
    this.dotsAdherence,
    this.notes,
  })  : cough = cough ?? coughTwoWeeksOrMore ?? false,
        lossOfWeight = lossOfWeight ?? unexplainedWeightLoss ?? false,
        fever = fever ?? persistentFever ?? false,
        chestPain = chestPain ?? hemoptysisOrChestPain ?? false,
        contactOfPtbPatient =
            contactOfPtbPatient ?? hasTbContactHistory ?? false,
        sampleCollected =
            sampleCollected ?? (specimenCollected == 'SPUTUM_COLLECTED');

  // Backward compatibility getters
  bool get coughTwoWeeksOrMore => isChild ? childCough : cough;
  bool get persistentFever => isChild ? childFever : fever;
  bool get unexplainedWeightLoss =>
      isChild ? (failureToThrive || malnutrition) : lossOfWeight;
  bool get hemoptysisOrChestPain => isChild ? difficultyBreathing : chestPain;
  bool get hasTbContactHistory =>
      isChild ? childContactOfPtbPatient : contactOfPtbPatient;
  String? get effectiveSampleSentDestination =>
      sampleSentToLabDestination ?? referralDestination;

  /// Evaluates whether a duration string indicates 2 weeks or more (persistent / chronic).
  static bool isDurationTwoWeeksOrMore(String? duration) {
    if (duration == null) return false;
    final d = duration.trim().toLowerCase();
    if (d.isEmpty) return false;
    if (d.contains('≥') ||
        d.contains('>=') ||
        d.contains('2+') ||
        d.contains('persistent') ||
        d.contains('chronic')) {
      return true;
    }
    if (d.contains('< 2') ||
        d.contains('<2') ||
        d.contains('acute') ||
        d.contains('few days')) {
      return false;
    }
    final weekMatch = RegExp(r'(\d+)\s*(?:week|wk|w\b)').firstMatch(d);
    if (weekMatch != null) {
      final weeks = int.tryParse(weekMatch.group(1)!);
      if (weeks != null && weeks >= 2) return true;
      if (weeks != null && weeks < 2) return false;
    }
    final dayMatch = RegExp(r'(\d+)\s*(?:day|d\b)').firstMatch(d);
    if (dayMatch != null) {
      final days = int.tryParse(dayMatch.group(1)!);
      if (days != null && days >= 14) return true;
      if (days != null && days < 14) return false;
    }
    if (d.contains('month') ||
        d.contains('mth') ||
        d.contains('year') ||
        d.contains('yr')) {
      return true;
    }
    return false;
  }

  static bool evaluatePresumptive({
    bool isChild = false,
    bool cough = false,
    String? coughDuration,
    bool lossOfWeight = false,
    String? weightLossDuration,
    bool nightSweats = false,
    String? nightSweatsDuration,
    bool fever = false,
    String? feverDuration,
    bool chestPain = false,
    String? chestPainDuration,
    bool contactOfPtbPatient = false,
    String? riskPopulation,
    bool childCough = false,
    String? childCoughDuration,
    bool failureToThrive = false,
    bool malnutrition = false,
    bool childFever = false,
    String? childFeverDuration,
    bool difficultyBreathing = false,
    bool childContactOfPtbPatient = false,
    String xrayResult = 'NOT_DONE',
    bool? coughTwoWeeksOrMore,
    bool? persistentFever,
    bool? unexplainedWeightLoss,
    bool? hemoptysisOrChestPain,
    bool? hasTbContactHistory,
  }) {
    // 1. Abnormal Chest X-ray is an absolute presumptive criterion
    if (xrayResult == 'ABNORMAL') return true;

    final isHiv = riskPopulation == 'HIV';
    final isContact = contactOfPtbPatient ||
        childContactOfPtbPatient ||
        (hasTbContactHistory ?? false) ||
        riskPopulation == 'CIC';

    // 2. Close contact of an active PTB patient
    if (isContact) return true;

    // 3. Child TB Screening Evaluation (< 15 years)
    if (isChild) {
      if (isHiv &&
          (childCough ||
              childFever ||
              failureToThrive ||
              malnutrition ||
              difficultyBreathing)) {
        return true;
      }
      if (failureToThrive || malnutrition) return true;
      if (childContactOfPtbPatient || (hasTbContactHistory ?? false)) {
        return true;
      }
      if (childCough) {
        // In children, persistent cough is cardinal.
        // If explicitly indicated as < 2 weeks, check if there is fever or difficulty breathing
        if (childCoughDuration != null &&
            childCoughDuration.isNotEmpty &&
            !isDurationTwoWeeksOrMore(childCoughDuration) &&
            !(coughTwoWeeksOrMore ?? false)) {
          if (childFever || difficultyBreathing) return true;
          return false;
        }
        return true;
      }
      if (childFever) {
        if (childFeverDuration != null &&
            childFeverDuration.isNotEmpty &&
            !isDurationTwoWeeksOrMore(childFeverDuration) &&
            !(persistentFever ?? false)) {
          if (childCough || difficultyBreathing) return true;
          return false;
        }
        return true;
      }
      if (difficultyBreathing) return true;
      return false;
    }

    // 4. Adult TB Screening Evaluation (>= 15 years) per Ghana NTP Guidelines
    // In PLHIV (WHO 4-symptom screen): cough of any duration, fever, weight loss, night sweats
    if (isHiv) {
      if (cough ||
          lossOfWeight ||
          nightSweats ||
          fever ||
          (unexplainedWeightLoss ?? false) ||
          (persistentFever ?? false)) {
        return true;
      }
    }

    // Unexplained loss of weight
    final effectiveWeightLoss = lossOfWeight || (unexplainedWeightLoss ?? false);
    if (effectiveWeightLoss) return true;

    // Cough analysis:
    // Cough >= 2 weeks is the classical cardinal screening definition for Presumptive TB.
    final effectiveCough = cough || (coughTwoWeeksOrMore ?? false);
    final isChronicCough = (coughTwoWeeksOrMore == true) ||
        isDurationTwoWeeksOrMore(coughDuration);
    if (effectiveCough && isChronicCough) return true;

    // Constitutional symptoms:
    final effectiveFever = fever || (persistentFever ?? false);
    final effectiveChestPain = chestPain || (hemoptysisOrChestPain ?? false);
    int otherSymptoms = 0;
    if (nightSweats) otherSymptoms++;
    if (effectiveFever) otherSymptoms++;
    if (effectiveChestPain) otherSymptoms++;

    // Cough of any duration (< 2 weeks or unspecified) combined with at least 1 other symptom
    if (effectiveCough && otherSymptoms >= 1) return true;

    // Two or more constitutional symptoms without cough (e.g., night sweats + fever)
    if (otherSymptoms > 1) return true;

    return false;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'patientId': patientId,
        'screeningDate': screeningDate.toIso8601String(),
        'workerId': workerId,
        'screeningSite': screeningSite,
        if (referralBy != null) 'referralBy': referralBy,
        if (riskPopulation != null) 'riskPopulation': riskPopulation,
        'isChild': isChild,
        'cough': cough,
        if (coughDuration != null) 'coughDuration': coughDuration,
        'lossOfWeight': lossOfWeight,
        if (weightLossDuration != null) 'weightLossDuration': weightLossDuration,
        'nightSweats': nightSweats,
        if (nightSweatsDuration != null)
          'nightSweatsDuration': nightSweatsDuration,
        'fever': fever,
        if (feverDuration != null) 'feverDuration': feverDuration,
        'chestPain': chestPain,
        if (chestPainDuration != null) 'chestPainDuration': chestPainDuration,
        'contactOfPtbPatient': contactOfPtbPatient,
        if (contactDuration != null) 'contactDuration': contactDuration,
        'childCough': childCough,
        if (childCoughDuration != null) 'childCoughDuration': childCoughDuration,
        'failureToThrive': failureToThrive,
        if (failureToThriveDuration != null)
          'failureToThriveDuration': failureToThriveDuration,
        'malnutrition': malnutrition,
        if (malnutritionDuration != null)
          'malnutritionDuration': malnutritionDuration,
        'childFever': childFever,
        if (childFeverDuration != null) 'childFeverDuration': childFeverDuration,
        'difficultyBreathing': difficultyBreathing,
        if (difficultyBreathingDuration != null)
          'difficultyBreathingDuration': difficultyBreathingDuration,
        'childContactOfPtbPatient': childContactOfPtbPatient,
        if (childContactDuration != null)
          'childContactDuration': childContactDuration,
        'xrayResult': xrayResult,
        'isPresumptiveTb': isPresumptiveTb,
        'outcome': outcome,
        'sampleCollected': sampleCollected,
        if (sampleCollectionDate != null)
          'sampleCollectionDate': sampleCollectionDate!.toIso8601String(),
        if (sampleSentToLabDestination != null)
          'sampleSentToLabDestination': sampleSentToLabDestination,
        if (sampleSentDate != null)
          'sampleSentDate': sampleSentDate!.toIso8601String(),
        // Legacy fields for backward compatibility
        'coughTwoWeeksOrMore': coughTwoWeeksOrMore,
        'persistentFever': persistentFever,
        'unexplainedWeightLoss': unexplainedWeightLoss,
        'hemoptysisOrChestPain': hemoptysisOrChestPain,
        'hasTbContactHistory': hasTbContactHistory,
        if (referralDestination != null || sampleSentToLabDestination != null)
          'referralDestination':
              sampleSentToLabDestination ?? referralDestination,
        if (specimenCollected != null || sampleCollected)
          'specimenCollected': specimenCollected ??
              (sampleCollected ? 'SPUTUM_COLLECTED' : null),
        if (districtTbNumber != null) 'districtTbNumber': districtTbNumber,
        if (dotsRegimen != null) 'dotsRegimen': dotsRegimen,
        if (dotsAdherence != null) 'dotsAdherence': dotsAdherence,
        if (notes != null) 'notes': notes,
      };

  factory TbScreeningRecord.fromJson(Map<String, dynamic> json) =>
      TbScreeningRecord(
        id: json['id'] as String,
        patientId: json['patientId'] as String,
        screeningDate:
            DateTime.tryParse(json['screeningDate'] as String? ?? '') ??
                DateTime.now(),
        workerId: json['workerId'] as String,
        screeningSite: json['screeningSite'] as String? ?? 'GENERAL_OPD',
        referralBy: json['referralBy'] as String?,
        riskPopulation: json['riskPopulation'] as String?,
        isChild: json['isChild'] as bool? ?? false,
        cough: json['cough'] as bool? ??
            json['coughTwoWeeksOrMore'] as bool? ??
            false,
        coughDuration: json['coughDuration'] as String?,
        lossOfWeight: json['lossOfWeight'] as bool? ??
            json['unexplainedWeightLoss'] as bool? ??
            false,
        weightLossDuration: json['weightLossDuration'] as String?,
        nightSweats: json['nightSweats'] as bool? ?? false,
        nightSweatsDuration: json['nightSweatsDuration'] as String?,
        fever: json['fever'] as bool? ??
            json['persistentFever'] as bool? ??
            false,
        feverDuration: json['feverDuration'] as String?,
        chestPain: json['chestPain'] as bool? ??
            json['hemoptysisOrChestPain'] as bool? ??
            false,
        chestPainDuration: json['chestPainDuration'] as String?,
        contactOfPtbPatient: json['contactOfPtbPatient'] as bool? ??
            json['hasTbContactHistory'] as bool? ??
            false,
        contactDuration: json['contactDuration'] as String?,
        childCough: json['childCough'] as bool? ?? false,
        childCoughDuration: json['childCoughDuration'] as String?,
        failureToThrive: json['failureToThrive'] as bool? ?? false,
        failureToThriveDuration: json['failureToThriveDuration'] as String?,
        malnutrition: json['malnutrition'] as bool? ?? false,
        malnutritionDuration: json['malnutritionDuration'] as String?,
        childFever: json['childFever'] as bool? ?? false,
        childFeverDuration: json['childFeverDuration'] as String?,
        difficultyBreathing: json['difficultyBreathing'] as bool? ?? false,
        difficultyBreathingDuration:
            json['difficultyBreathingDuration'] as String?,
        childContactOfPtbPatient:
            json['childContactOfPtbPatient'] as bool? ?? false,
        childContactDuration: json['childContactDuration'] as String?,
        xrayResult: json['xrayResult'] as String? ?? 'NOT_DONE',
        isPresumptiveTb: json['isPresumptiveTb'] as bool? ?? false,
        outcome: json['outcome'] as String? ?? 'NEGATIVE',
        sampleCollected: json['sampleCollected'] as bool? ??
            (json['specimenCollected'] == 'SPUTUM_COLLECTED'),
        sampleCollectionDate: DateTime.tryParse(
          json['sampleCollectionDate'] as String? ?? '',
        ),
        sampleSentToLabDestination:
            json['sampleSentToLabDestination'] as String? ??
                json['referralDestination'] as String?,
        sampleSentDate: DateTime.tryParse(
          json['sampleSentDate'] as String? ?? '',
        ),
        referralDestination: json['referralDestination'] as String?,
        specimenCollected: json['specimenCollected'] as String?,
        districtTbNumber: json['districtTbNumber'] as String?,
        dotsRegimen: json['dotsRegimen'] as String?,
        dotsAdherence: json['dotsAdherence'] as String?,
        notes: json['notes'] as String?,
      );

  ScreeningDeliveryPackage toScreeningDeliveryPackage({
    required String facilityId,
    String? claimCode,
  }) {
    return ScreeningDeliveryPackage(
      eventId: EntityId(id),
      programmeId: const EntityId('prog-ghs-ntp-tb'),
      participantKey: EntityId(patientId),
      facilityId: EntityId(facilityId),
      eventDate: screeningDate,
      observations: [
        {'code': 'cough_2wks_or_more', 'value': coughTwoWeeksOrMore},
        {'code': 'persistent_fever', 'value': persistentFever},
        {'code': 'night_sweats', 'value': nightSweats},
        {'code': 'unexplained_weight_loss', 'value': unexplainedWeightLoss},
        {'code': 'hemoptysis_chest_pain', 'value': hemoptysisOrChestPain},
        {'code': 'is_presumptive_tb', 'value': isPresumptiveTb},
      ],
      outcome: {
        'assessment': isPresumptiveTb
            ? 'Presumptive TB (Investigate)'
            : 'TB Screen Negative',
        'outcome': outcome,
        if (effectiveSampleSentDestination != null)
          'referralDestination': effectiveSampleSentDestination,
      },
      provenance: ProvenanceMetadata(
        sourceFacilityId: facilityId,
        recordedByUserId: workerId,
        recordedAt: screeningDate,
        signature: 'GHS-TB-$id',
      ),
      claimCode:
          claimCode ?? 'CLAIM-TB-${id.length > 8 ? id.substring(0, 8) : id}',
    );
  }
}

@immutable
class HtcRecord {
  final String id;
  final String patientId;
  final DateTime testDate;
  final String workerId;
  final String
      testSetting; // 'OPD' | 'ANC' | 'COMMUNITY_OUTREACH' | 'VOLUNTARY'
  final bool preTestCounselled;
  final String testKitLotNumber;
  final String screeningResult; // 'NON_REACTIVE' | 'REACTIVE' | 'INVALID'
  final String?
      confirmatoryResult; // 'REACTIVE' | 'NON_REACTIVE' | 'INDETERMINATE'
  final String finalResult; // 'NEGATIVE' | 'POSITIVE' | 'INDETERMINATE'
  final bool postTestCounselled;
  final bool linkedToArtCare;
  final String? partnerTestingStatus;
  final String? notes;

  const HtcRecord({
    required this.id,
    required this.patientId,
    required this.testDate,
    required this.workerId,
    this.testSetting = 'OPD',
    this.preTestCounselled = true,
    required this.testKitLotNumber,
    required this.screeningResult,
    this.confirmatoryResult,
    required this.finalResult,
    this.postTestCounselled = true,
    this.linkedToArtCare = false,
    this.partnerTestingStatus,
    this.notes,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'patientId': patientId,
        'testDate': testDate.toIso8601String(),
        'workerId': workerId,
        'testSetting': testSetting,
        'preTestCounselled': preTestCounselled,
        'testKitLotNumber': testKitLotNumber,
        'screeningResult': screeningResult,
        if (confirmatoryResult != null)
          'confirmatoryResult': confirmatoryResult,
        'finalResult': finalResult,
        'postTestCounselled': postTestCounselled,
        'linkedToArtCare': linkedToArtCare,
        if (partnerTestingStatus != null)
          'partnerTestingStatus': partnerTestingStatus,
        if (notes != null) 'notes': notes,
      };

  factory HtcRecord.fromJson(Map<String, dynamic> json) => HtcRecord(
        id: json['id'] as String,
        patientId: json['patientId'] as String,
        testDate: DateTime.tryParse(json['testDate'] as String? ?? '') ??
            DateTime.now(),
        workerId: json['workerId'] as String,
        testSetting: json['testSetting'] as String? ?? 'OPD',
        preTestCounselled: json['preTestCounselled'] as bool? ?? true,
        testKitLotNumber: json['testKitLotNumber'] as String? ?? 'LOT-DEFAULT',
        screeningResult: json['screeningResult'] as String? ?? 'NON_REACTIVE',
        confirmatoryResult: json['confirmatoryResult'] as String?,
        finalResult: json['finalResult'] as String? ?? 'NEGATIVE',
        postTestCounselled: json['postTestCounselled'] as bool? ?? true,
        linkedToArtCare: json['linkedToArtCare'] as bool? ?? false,
        partnerTestingStatus: json['partnerTestingStatus'] as String?,
        notes: json['notes'] as String?,
      );

  ScreeningDeliveryPackage toScreeningDeliveryPackage({
    required String facilityId,
    String? claimCode,
  }) {
    return ScreeningDeliveryPackage(
      eventId: EntityId(id),
      programmeId: const EntityId('prog-ghs-nacc-hts'),
      participantKey: EntityId(patientId),
      facilityId: EntityId(facilityId),
      eventDate: testDate,
      observations: [
        {'code': 'pre_test_counselled', 'value': preTestCounselled},
        {'code': 'test_setting', 'value': testSetting},
        {'code': 'screening_result', 'value': screeningResult},
        if (confirmatoryResult != null)
          {'code': 'confirmatory_result', 'value': confirmatoryResult},
        {'code': 'final_result', 'value': finalResult},
        {'code': 'post_test_counselled', 'value': postTestCounselled},
        {'code': 'linked_to_art', 'value': linkedToArtCare},
      ],
      outcome: {
        'assessment': 'HIV Testing: $finalResult',
        'finalResult': finalResult,
        'screeningResult': screeningResult,
      },
      provenance: ProvenanceMetadata(
        sourceFacilityId: facilityId,
        recordedByUserId: workerId,
        recordedAt: testDate,
        signature: 'GHS-HTC-$id',
      ),
      claimCode:
          claimCode ?? 'CLAIM-HTC-${id.length > 8 ? id.substring(0, 8) : id}',
    );
  }
}

@immutable
class SyphilisTestRecord {
  final String id;
  final String patientId;
  final DateTime testDate;
  final String workerId;
  final String testKitLotNumber;
  final String result; // 'NON_REACTIVE' | 'REACTIVE' | 'INVALID'
  final bool treatmentInitiated; // Benzathine Penicillin
  final String? partnerTreated;
  final String? notes;

  const SyphilisTestRecord({
    required this.id,
    required this.patientId,
    required this.testDate,
    required this.workerId,
    required this.testKitLotNumber,
    required this.result,
    this.treatmentInitiated = false,
    this.partnerTreated,
    this.notes,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'patientId': patientId,
        'testDate': testDate.toIso8601String(),
        'workerId': workerId,
        'testKitLotNumber': testKitLotNumber,
        'result': result,
        'treatmentInitiated': treatmentInitiated,
        if (partnerTreated != null) 'partnerTreated': partnerTreated,
        if (notes != null) 'notes': notes,
      };

  factory SyphilisTestRecord.fromJson(Map<String, dynamic> json) =>
      SyphilisTestRecord(
        id: json['id'] as String,
        patientId: json['patientId'] as String,
        testDate: DateTime.tryParse(json['testDate'] as String? ?? '') ??
            DateTime.now(),
        workerId: json['workerId'] as String,
        testKitLotNumber: json['testKitLotNumber'] as String? ?? 'LOT-SYPH-01',
        result: json['result'] as String? ?? 'NON_REACTIVE',
        treatmentInitiated: json['treatmentInitiated'] as bool? ?? false,
        partnerTreated: json['partnerTreated'] as String?,
        notes: json['notes'] as String?,
      );

  ScreeningDeliveryPackage toScreeningDeliveryPackage({
    required String facilityId,
    String? claimCode,
  }) {
    return ScreeningDeliveryPackage(
      eventId: EntityId(id),
      programmeId: const EntityId('prog-ghs-syphilis'),
      participantKey: EntityId(patientId),
      facilityId: EntityId(facilityId),
      eventDate: testDate,
      observations: [
        {'code': 'syphilis_result', 'value': result},
        {'code': 'treatment_initiated', 'value': treatmentInitiated},
        if (partnerTreated != null)
          {'code': 'partner_treated', 'value': partnerTreated},
      ],
      outcome: {
        'assessment': 'Syphilis Test: $result',
        'result': result,
        'treatmentInitiated': treatmentInitiated,
      },
      provenance: ProvenanceMetadata(
        sourceFacilityId: facilityId,
        recordedByUserId: workerId,
        recordedAt: testDate,
        signature: 'GHS-SYPH-$id',
      ),
      claimCode:
          claimCode ?? 'CLAIM-SYPH-${id.length > 8 ? id.substring(0, 8) : id}',
    );
  }
}
