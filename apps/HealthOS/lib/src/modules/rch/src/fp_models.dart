/// GHS Form B Commodity Row Identifiers (20 standard rows)
class FpCommodityRow {
  static const String maleCondomLatex = 'male_condom_latex';
  static const String femaleCondom = 'female_condom';
  static const String jadelle = 'jadelle';
  static const String implanonNxt = 'implanon_nxt';
  static const String sinoImplantZarin = 'sino_implant_zarin';
  static const String naturalCycleBeads = 'natural_cycle_beads';
  static const String naturalOthers = 'natural_others';
  static const String dmpa150DepoProvera = 'dmpa_150_depo_provera';
  static const String dmpaScProviderAdmin = 'dmpa_sc_provider_admin';
  static const String dmpaScSelfInject = 'dmpa_sc_self_inject';
  static const String cicNorigynon = 'cic_norigynon';
  static const String copperTcu380aIud = 'copper_tcu380a_iud';
  static const String lngIus = 'lng_ius';
  static const String csBtl = 'cs_btl';
  static const String btl = 'btl';
  static const String vasectomy = 'vasectomy';
  static const String lam = 'lam';
  static const String microgynon = 'microgynon';
  static const String emergencyContraceptivePills =
      'emergency_contraceptive_pills';
  static const String microlut = 'microlut';

  static const List<String> allFormBRows = [
    maleCondomLatex,
    femaleCondom,
    jadelle,
    implanonNxt,
    sinoImplantZarin,
    naturalCycleBeads,
    naturalOthers,
    dmpa150DepoProvera,
    dmpaScProviderAdmin,
    dmpaScSelfInject,
    cicNorigynon,
    copperTcu380aIud,
    lngIus,
    csBtl,
    btl,
    vasectomy,
    lam,
    microgynon,
    emergencyContraceptivePills,
    microlut,
  ];

  /// These are clinical methods or procedures, not physical store items.
  /// Recording them must not manufacture a commodity dispense transaction.
  static bool requiresPhysicalCommodity(String rowId) => !const {
    naturalOthers,
    csBtl,
    btl,
    vasectomy,
    lam,
  }.contains(rowId);

  /// Methods which can be offered to a client by recorded biological sex.
  /// This is a UI and data-entry guard, not a substitute for a clinician's
  /// assessment. Unknown or non-binary records deliberately retain the full
  /// catalogue so they can be assessed individually rather than excluded.
  static List<String> availableForClientSex(String sex) {
    switch (sex.trim().toLowerCase()) {
      case 'male':
      case 'm':
        return const [maleCondomLatex, vasectomy];
      case 'female':
      case 'f':
        return allFormBRows
            .where((row) => row != maleCondomLatex && row != vasectomy)
            .toList(growable: false);
      default:
        return allFormBRows;
    }
  }

  static bool isAvailableForClientSex(String rowId, String sex) =>
      availableForClientSex(sex).contains(rowId);

  static String getLabel(String rowId) {
    switch (rowId) {
      case maleCondomLatex:
        return 'Male Condom (Latex)';
      case femaleCondom:
        return 'Female Condom';
      case jadelle:
        return 'Levonorgestrel 75 mg 2 rod (Jadelle)';
      case implanonNxt:
        return 'Etonogestrel 68 mg 1 rod (Implanon NXT)';
      case sinoImplantZarin:
        return 'Sino-implant (Zarin)';
      case naturalCycleBeads:
        return 'Natural — Cycle Beads';
      case naturalOthers:
        return 'Natural — Others';
      case dmpa150DepoProvera:
        return 'DMPA 150 mg (Depo Provera)';
      case dmpaScProviderAdmin:
        return 'DMPA-SC (Sayana Press) — Provider Admin';
      case dmpaScSelfInject:
        return 'DMPA-SC (Sayana Press) — Self-Inject';
      case cicNorigynon:
        return 'CIC (Norigynon)';
      case copperTcu380aIud:
        return 'Copper TCu380A Intrauterine Device';
      case lngIus:
        return 'Levonorgestrel Intra-uterine System (LNG-IUS)';
      case csBtl:
        return 'C/S BTL';
      case btl:
        return 'BTL';
      case vasectomy:
        return 'Vasectomy';
      case lam:
        return 'LAM';
      case microgynon:
        return 'Ethinylestradiol/Levonorgestrel 0.03/0.15 mg (Microgynon)';
      case emergencyContraceptivePills:
        return 'Levonorgestrel 0.75 mg (All Emergency Contraceptive Pills)';
      case microlut:
        return 'Levonorgestrel 30 mcg (Microlut)';
      default:
        return rowId;
    }
  }

  static String getUnit(String rowId) {
    switch (rowId) {
      case maleCondomLatex:
      case femaleCondom:
        return 'pieces';
      case jadelle:
      case implanonNxt:
      case sinoImplantZarin:
        return 'sets';
      case naturalCycleBeads:
        return 'pieces';
      case dmpa150DepoProvera:
      case dmpaScProviderAdmin:
      case dmpaScSelfInject:
      case cicNorigynon:
        return 'doses';
      case copperTcu380aIud:
      case lngIus:
        return 'devices';
      case microgynon:
      case emergencyContraceptivePills:
      case microlut:
        return 'cycles/blisters';
      default:
        return 'procedures/units';
    }
  }
}

/// GHS Form B2 Row Identifiers (Methods A-P + Other Statistics M-P)
class FpFormB2Row {
  static const String aCombinedOralPill = 'A';
  static const String bProgesteroneOnlyPill = 'B';
  static const String cFemaleCondom = 'C';
  static const String dFemaleCondom =
      'D'; // Photographed source duplicates Female Condom as both C and D
  static const String eIud = 'E';
  static const String fMicrogynon = 'F';
  static const String gMicrolut = 'G';
  static const String hEmergencyContraceptive = 'H';
  static const String iSpermicides = 'I';
  static const String jDepoProvera = 'J';
  static const String k1Btl = 'K1';
  static const String k2CsBtl = 'K2';
  static const String lVasectomy = 'L';
  static const String mLam = 'M';
  static const String nNaturalFp = 'N';
  static const String oNorigynon = 'O';
  static const String pImplants = 'P';

  // Other Statistics
  static const String otherIudRemovals = 'other_iud_removals';
  static const String otherImplantsRemovals = 'other_implants_removals';
  static const String otherIntervalBtl = 'other_interval_btl';
  static const String otherPostpartumBtl = 'other_postpartum_btl';

  static const List<String> allServiceMethods = [
    aCombinedOralPill,
    bProgesteroneOnlyPill,
    cFemaleCondom,
    dFemaleCondom,
    eIud,
    fMicrogynon,
    gMicrolut,
    hEmergencyContraceptive,
    iSpermicides,
    jDepoProvera,
    k1Btl,
    k2CsBtl,
    lVasectomy,
    mLam,
    nNaturalFp,
    oNorigynon,
    pImplants,
  ];

  static const List<String> allOtherStatistics = [
    otherIudRemovals,
    otherImplantsRemovals,
    otherIntervalBtl,
    otherPostpartumBtl,
  ];

  static String getLabel(String rowId) {
    switch (rowId) {
      case aCombinedOralPill:
        return 'A. Combined Oral Pill (Lo-Femenal)';
      case bProgesteroneOnlyPill:
        return 'B. Progesterone Only Pill (Ovrette)';
      case cFemaleCondom:
        return 'C. Female Condom';
      case dFemaleCondom:
        return 'D. Female Condom (Source duplicate label)';
      case eIud:
        return 'E. IUD';
      case fMicrogynon:
        return 'F. Microgynon';
      case gMicrolut:
        return 'G. Microlut';
      case hEmergencyContraceptive:
        return 'H. Emergency contraceptives (Postinor 2)';
      case iSpermicides:
        return 'I. Spermicides';
      case jDepoProvera:
        return 'J. Depo Provera';
      case k1Btl:
        return 'K1. Bilateral tubal Ligation';
      case k2CsBtl:
        return 'K2. Cesarean Section with BTL';
      case lVasectomy:
        return 'L. Vasectomy';
      case mLam:
        return 'M. Lactational Amenorrhea';
      case nNaturalFp:
        return 'N. Natural Family Planning';
      case oNorigynon:
        return 'O. Norigynon';
      case pImplants:
        return 'P. Implants';
      case otherIudRemovals:
        return 'Other Statistics — M. IUD Removals';
      case otherImplantsRemovals:
        return 'Other Statistics — N. Implants Removals';
      case otherIntervalBtl:
        return 'Other Statistics — O. Interval BTL';
      case otherPostpartumBtl:
        return 'Other Statistics — P. Postpartum BTL';
      default:
        return rowId;
    }
  }
}

/// GHS Defined Client Classification
enum FpClassificationType {
  counsellingOnly(
      'counselling_only', 'Counselled only (no modern method provided)'),
  newAcceptorFirstEver('new_acceptor_first_ever',
      'First-ever Acceptor (no prior lifetime modern FP use)'),
  continuingAcceptorWithCommodities('continuing_acceptor_with_commodities',
      'Continuing Acceptor with commodities (1st qualifying visit this year)'),
  continuingAcceptorWithoutCommodities(
      'continuing_acceptor_without_commodities',
      'Continuing Acceptor without commodities (1st qualifying visit this year)'),
  fpVisitWithCommodities('fp_visit_with_commodities',
      'FP Visit with commodities (subsequent visit this year)'),
  fpVisitWithoutCommodities('fp_visit_without_commodities',
      'FP Visit without commodities (subsequent visit this year)'),
  unresolved('unresolved', 'Unresolved history / requires review');

  const FpClassificationType(this.code, this.label);
  final String code;
  final String label;

  static FpClassificationType fromCode(String? code) {
    return FpClassificationType.values.firstWhere(
      (e) => e.code == code,
      orElse: () => FpClassificationType.unresolved,
    );
  }
}

/// GHS Form B Demographic Age Bands
enum FpAgeBand {
  age10To14('10_14', '10–14 yrs'),
  age15To19('15_19', '15–19 yrs'),
  age20To24('20_24', '20–24 yrs'),
  age25To29('25_29', '25–29 yrs'),
  age30To34('30_34', '30–34 yrs'),
  age35Plus('35_plus', '35 yrs & Above');

  const FpAgeBand(this.key, this.label);
  final String key;
  final String label;

  static FpAgeBand fromAge(int age) {
    if (age < 15) return FpAgeBand.age10To14;
    if (age <= 19) return FpAgeBand.age15To19;
    if (age <= 24) return FpAgeBand.age20To24;
    if (age <= 29) return FpAgeBand.age25To29;
    if (age <= 34) return FpAgeBand.age30To34;
    return FpAgeBand.age35Plus;
  }
}

/// Coded Concept (System, Code, Display)
class FpCodedConcept {
  final String system;
  final String? version;
  final String code;
  final String display;
  final String? sourceText;

  const FpCodedConcept({
    required this.system,
    this.version,
    required this.code,
    required this.display,
    this.sourceText,
  });

  Map<String, dynamic> toJson() => {
        'system': system,
        if (version != null) 'version': version,
        'code': code,
        'display': display,
        if (sourceText != null) 'sourceText': sourceText,
      };

  factory FpCodedConcept.fromJson(Map<String, dynamic> json) => FpCodedConcept(
        system: json['system'] as String? ?? 'urn:healthos:fp:ghana',
        version: json['version'] as String?,
        code: json['code'] as String? ?? '',
        display: json['display'] as String? ?? '',
        sourceText: json['sourceText'] as String?,
      );
}

/// Patient Demographic Snapshot at Enrollment
class FpPatientSnapshot {
  final String displayName;
  final String? nhisNumber;
  final String? address;
  final String? phoneE164;
  final String? phoneOriginal;
  final String sexAtRegistration;
  final String? dateOfBirth;
  final int? ageYearsAtRegistration;
  final FpCodedConcept? education;
  final String?
      maritalStatus; // never_married, married, cohabiting, divorced, widowed
  final int? parity;
  final String? sourceOfFpInformation;

  const FpPatientSnapshot({
    required this.displayName,
    this.nhisNumber,
    this.address,
    this.phoneE164,
    this.phoneOriginal,
    this.sexAtRegistration = 'female',
    this.dateOfBirth,
    this.ageYearsAtRegistration,
    this.education,
    this.maritalStatus,
    this.parity,
    this.sourceOfFpInformation,
  });

  Map<String, dynamic> toJson() => {
        'displayName': displayName,
        'nhisNumber': nhisNumber,
        'address': address,
        'phoneE164': phoneE164,
        'phoneOriginal': phoneOriginal,
        'sexAtRegistration': sexAtRegistration,
        'dateOfBirth': dateOfBirth,
        'ageYearsAtRegistration': ageYearsAtRegistration,
        if (education != null) 'education': education!.toJson(),
        'maritalStatus': maritalStatus,
        'parity': parity,
        'sourceOfFpInformation': sourceOfFpInformation,
      };

  factory FpPatientSnapshot.fromJson(Map<String, dynamic> json) =>
      FpPatientSnapshot(
        displayName: json['displayName'] as String? ?? '',
        nhisNumber: json['nhisNumber'] as String?,
        address: json['address'] as String?,
        phoneE164: json['phoneE164'] as String?,
        phoneOriginal: json['phoneOriginal'] as String?,
        sexAtRegistration: json['sexAtRegistration'] as String? ?? 'female',
        dateOfBirth: json['dateOfBirth'] as String?,
        ageYearsAtRegistration: json['ageYearsAtRegistration'] as int?,
        education: json['education'] != null
            ? FpCodedConcept.fromJson(json['education'] as Map<String, dynamic>)
            : null,
        maritalStatus: json['maritalStatus'] as String?,
        parity: json['parity'] as int?,
        sourceOfFpInformation: json['sourceOfFpInformation'] as String?,
      );
}

/// Client Contraceptive History
class FpHistory {
  final String priorModernMethodUse; // 'yes', 'no', 'unknown'
  final List<FpCodedConcept> previousMethods;
  final String
      firstEverAttestation; // 'confirmed_first_ever', 'not_first_ever', 'insufficient_history'
  final FpCodedConcept? lastMethodUsed;
  final FpCodedConcept? currentMethod;
  final bool? postpartumFpAtRegistration;
  final String? postpartumDeliveryDate;

  const FpHistory({
    required this.priorModernMethodUse,
    this.previousMethods = const [],
    required this.firstEverAttestation,
    this.lastMethodUsed,
    this.currentMethod,
    this.postpartumFpAtRegistration,
    this.postpartumDeliveryDate,
  });

  Map<String, dynamic> toJson() => {
        'priorModernMethodUse': priorModernMethodUse,
        'previousMethods': previousMethods.map((m) => m.toJson()).toList(),
        'firstEverAttestation': firstEverAttestation,
        if (lastMethodUsed != null) 'lastMethodUsed': lastMethodUsed!.toJson(),
        if (currentMethod != null) 'currentMethod': currentMethod!.toJson(),
        'postpartumFpAtRegistration': postpartumFpAtRegistration,
        'postpartumDeliveryDate': postpartumDeliveryDate,
      };

  factory FpHistory.fromJson(Map<String, dynamic> json) => FpHistory(
        priorModernMethodUse:
            json['priorModernMethodUse'] as String? ?? 'unknown',
        previousMethods: (json['previousMethods'] as List<dynamic>?)
                ?.map((e) => FpCodedConcept.fromJson(e as Map<String, dynamic>))
                .toList() ??
            const [],
        firstEverAttestation:
            json['firstEverAttestation'] as String? ?? 'insufficient_history',
        lastMethodUsed: json['lastMethodUsed'] != null
            ? FpCodedConcept.fromJson(
                json['lastMethodUsed'] as Map<String, dynamic>)
            : null,
        currentMethod: json['currentMethod'] != null
            ? FpCodedConcept.fromJson(
                json['currentMethod'] as Map<String, dynamic>)
            : null,
        postpartumFpAtRegistration: json['postpartumFpAtRegistration'] as bool?,
        postpartumDeliveryDate: json['postpartumDeliveryDate'] as String?,
      );
}

/// Stable FP Client Enrollment (One per patient, longitudinal across years)
class FpClientEnrollment {
  final String schemaVersion;
  final String enrollmentId;
  final String patientId;
  final String facilityId;
  final String fpRegistrationNumber;
  final String firstRegistrationDate;
  final int registerBookYear;
  final FpPatientSnapshot patientSnapshot;
  final FpHistory fpHistory;
  final String registeredByWorkerId;
  final String? dateOfMethodRemoval;
  final String sourceForm;
  final String remarks;
  final String? sourcePatientIdentifier;
  final String createdAt;
  final String recordStatus; // 'draft', 'active', 'closed', 'voided'

  const FpClientEnrollment({
    this.schemaVersion = '1.0.0',
    required this.enrollmentId,
    required this.patientId,
    required this.facilityId,
    required this.fpRegistrationNumber,
    required this.firstRegistrationDate,
    required this.registerBookYear,
    required this.patientSnapshot,
    required this.fpHistory,
    required this.registeredByWorkerId,
    this.dateOfMethodRemoval,
    this.sourceForm = 'ghs-fp-client-register',
    this.remarks = '',
    this.sourcePatientIdentifier,
    required this.createdAt,
    this.recordStatus = 'active',
  });

  Map<String, dynamic> toJson() => {
        'schemaVersion': schemaVersion,
        'enrollmentId': enrollmentId,
        'patientId': patientId,
        'facilityId': facilityId,
        'fpRegistrationNumber': fpRegistrationNumber,
        'firstRegistrationDate': firstRegistrationDate,
        'registerBookYear': registerBookYear,
        'patientSnapshot': patientSnapshot.toJson(),
        'fpHistory': fpHistory.toJson(),
        'registeredByWorkerId': registeredByWorkerId,
        if (dateOfMethodRemoval != null)
          'dateOfMethodRemoval': dateOfMethodRemoval,
        'sourceForm': sourceForm,
        'remarks': remarks,
        if (sourcePatientIdentifier != null)
          'sourcePatientIdentifier': sourcePatientIdentifier,
        'createdAt': createdAt,
        'recordStatus': recordStatus,
      };

  factory FpClientEnrollment.fromJson(Map<String, dynamic> json) =>
      FpClientEnrollment(
        schemaVersion: json['schemaVersion'] as String? ?? '1.0.0',
        enrollmentId: json['enrollmentId'] as String? ?? '',
        patientId: json['patientId'] as String? ?? '',
        facilityId: json['facilityId'] as String? ?? '',
        fpRegistrationNumber: json['fpRegistrationNumber'] as String? ?? '',
        firstRegistrationDate: json['firstRegistrationDate'] as String? ?? '',
        registerBookYear: json['registerBookYear'] as int? ?? 2026,
        patientSnapshot: FpPatientSnapshot.fromJson(
            json['patientSnapshot'] as Map<String, dynamic>),
        fpHistory:
            FpHistory.fromJson(json['fpHistory'] as Map<String, dynamic>),
        registeredByWorkerId: json['registeredByWorkerId'] as String? ?? '',
        dateOfMethodRemoval: json['dateOfMethodRemoval'] as String?,
        sourceForm: json['sourceForm'] as String? ?? 'ghs-fp-client-register',
        remarks: json['remarks'] as String? ?? '',
        sourcePatientIdentifier: json['sourcePatientIdentifier'] as String?,
        createdAt: json['createdAt'] as String? ?? '',
        recordStatus: json['recordStatus'] as String? ?? 'active',
      );
}

/// Method Event within an Encounter/Contact
class FpMethodEvent {
  final FpCodedConcept methodCode;
  final String
      action; // 'initiated', 'continued', 'resupplied', 'switched_to', 'removed', 'reviewed', 'counselled', 'referred', 'other'
  final bool performed;
  final String? performedByWorkerId;
  final String? performedAt;
  final String? sourceServiceName;
  final String detail;

  const FpMethodEvent({
    required this.methodCode,
    required this.action,
    required this.performed,
    this.performedByWorkerId,
    this.performedAt,
    this.sourceServiceName,
    this.detail = '',
  });

  Map<String, dynamic> toJson() => {
        'methodCode': methodCode.toJson(),
        'action': action,
        'performed': performed,
        if (performedByWorkerId != null)
          'performedByWorkerId': performedByWorkerId,
        if (performedAt != null) 'performedAt': performedAt,
        if (sourceServiceName != null) 'sourceServiceName': sourceServiceName,
        'detail': detail,
      };

  factory FpMethodEvent.fromJson(Map<String, dynamic> json) => FpMethodEvent(
        methodCode:
            FpCodedConcept.fromJson(json['methodCode'] as Map<String, dynamic>),
        action: json['action'] as String? ?? 'initiated',
        performed: json['performed'] as bool? ?? true,
        performedByWorkerId: json['performedByWorkerId'] as String?,
        performedAt: json['performedAt'] as String?,
        sourceServiceName: json['sourceServiceName'] as String?,
        detail: json['detail'] as String? ?? '',
      );
}

/// Actual Physical Commodity Issued via FEFO Stores
class FpCommodityIssue {
  final String catalogItemId;
  final double quantityActuallyIssued;
  final String unit;
  final String? stockTransactionId;
  final String? lotId;
  final String? issueSource; // 'ghs', 'other'
  final bool wasDispensed;

  const FpCommodityIssue({
    required this.catalogItemId,
    required this.quantityActuallyIssued,
    required this.unit,
    this.stockTransactionId,
    this.lotId,
    this.issueSource = 'ghs',
    this.wasDispensed = true,
  });

  Map<String, dynamic> toJson() => {
        'catalogItemId': catalogItemId,
        'quantityActuallyIssued': quantityActuallyIssued,
        'unit': unit,
        'stockTransactionId': stockTransactionId,
        'lotId': lotId,
        'issueSource': issueSource,
        'wasDispensed': wasDispensed,
      };

  factory FpCommodityIssue.fromJson(Map<String, dynamic> json) =>
      FpCommodityIssue(
        catalogItemId: json['catalogItemId'] as String? ?? '',
        quantityActuallyIssued:
            (json['quantityActuallyIssued'] as num?)?.toDouble() ?? 0.0,
        unit: json['unit'] as String? ?? 'unit',
        stockTransactionId: json['stockTransactionId'] as String?,
        lotId: json['lotId'] as String?,
        issueSource: json['issueSource'] as String? ?? 'ghs',
        wasDispensed: json['wasDispensed'] as bool? ?? true,
      );
}

/// Clinical Assessment (BP, weight, etc.)
class FpClinicalAssessment {
  final FpCodedConcept code;
  final dynamic value;
  final String? unit;
  final String observedAt;
  final String? sourceObservationId;

  const FpClinicalAssessment({
    required this.code,
    required this.value,
    this.unit,
    required this.observedAt,
    this.sourceObservationId,
  });

  Map<String, dynamic> toJson() => {
        'code': code.toJson(),
        'value': value,
        'unit': unit,
        'observedAt': observedAt,
        'sourceObservationId': sourceObservationId,
      };

  factory FpClinicalAssessment.fromJson(Map<String, dynamic> json) =>
      FpClinicalAssessment(
        code: FpCodedConcept.fromJson(json['code'] as Map<String, dynamic>),
        value: json['value'],
        unit: json['unit'] as String?,
        observedAt: json['observedAt'] as String? ?? '',
        sourceObservationId: json['sourceObservationId'] as String?,
      );
}

/// Client History Check at Contact Time
class FpHistoryAtContact {
  final String modernFpEverBeforeToday; // 'yes', 'no', 'unknown'
  final String priorQualifyingAcceptorContactThisYear; // 'yes', 'no', 'unknown'
  final FpCodedConcept? currentMethodBeforeContact;

  const FpHistoryAtContact({
    required this.modernFpEverBeforeToday,
    required this.priorQualifyingAcceptorContactThisYear,
    this.currentMethodBeforeContact,
  });

  Map<String, dynamic> toJson() => {
        'modernFpEverBeforeToday': modernFpEverBeforeToday,
        'priorQualifyingAcceptorContactThisYear':
            priorQualifyingAcceptorContactThisYear,
        if (currentMethodBeforeContact != null)
          'currentMethodBeforeContact': currentMethodBeforeContact!.toJson(),
      };

  factory FpHistoryAtContact.fromJson(Map<String, dynamic> json) =>
      FpHistoryAtContact(
        modernFpEverBeforeToday:
            json['modernFpEverBeforeToday'] as String? ?? 'unknown',
        priorQualifyingAcceptorContactThisYear:
            json['priorQualifyingAcceptorContactThisYear'] as String? ??
                'unknown',
        currentMethodBeforeContact: json['currentMethodBeforeContact'] != null
            ? FpCodedConcept.fromJson(
                json['currentMethodBeforeContact'] as Map<String, dynamic>)
            : null,
      );
}

/// Actual FP Service Contact (Drives Daily Logbook & Register Month Marks)
class FpServiceContact {
  final String schemaVersion;
  final String contactId;
  final String encounterId;
  final String? enrollmentId; // Null allowed for counselling-only contacts
  final String patientId;
  final String facilityId;
  final String occurredAt;
  final String localServiceDate;
  final String workerId;
  final List<String>
      visitReason; // 'method_initiation', 'resupply', 'followup', 'switch', 'review', 'removal', 'counselling_only', 'referral', 'other'
  final FpHistoryAtContact historyAtContact;
  final String sourceClassification; // FpClassificationType code
  final String classificationBasis;
  final List<FpMethodEvent> methodEvents;
  final List<FpCommodityIssue> actualCommodityIssues;
  final List<FpClinicalAssessment> clinicalAssessments;
  final bool counsellingProvided;
  final bool? maleInvolvement;
  final String? maritalStatusAtContact;
  final int ageYearsAtContact;
  final bool? postpartumFp;
  final List<String> providedServices;
  final String? providerInitials;
  final String remarks;
  final String? followUpDate;
  final String sourceForm;
  final String idempotencyKey;
  final String status; // 'draft', 'completed', 'corrected', 'voided'
  final String? completedAt;
  final String? auditReference;

  const FpServiceContact({
    this.schemaVersion = '1.0.0',
    required this.contactId,
    required this.encounterId,
    this.enrollmentId,
    required this.patientId,
    required this.facilityId,
    required this.occurredAt,
    required this.localServiceDate,
    required this.workerId,
    required this.visitReason,
    required this.historyAtContact,
    required this.sourceClassification,
    this.classificationBasis = '',
    this.methodEvents = const [],
    this.actualCommodityIssues = const [],
    this.clinicalAssessments = const [],
    required this.counsellingProvided,
    this.maleInvolvement,
    this.maritalStatusAtContact,
    required this.ageYearsAtContact,
    this.postpartumFp,
    this.providedServices = const [],
    this.providerInitials,
    this.remarks = '',
    this.followUpDate,
    this.sourceForm = 'ghs-fp-daily-logbook',
    required this.idempotencyKey,
    this.status = 'completed',
    this.completedAt,
    this.auditReference,
  });

  Map<String, dynamic> toJson() => {
        'schemaVersion': schemaVersion,
        'contactId': contactId,
        'encounterId': encounterId,
        'enrollmentId': enrollmentId,
        'patientId': patientId,
        'facilityId': facilityId,
        'occurredAt': occurredAt,
        'localServiceDate': localServiceDate,
        'workerId': workerId,
        'visitReason': visitReason,
        'historyAtContact': historyAtContact.toJson(),
        'sourceClassification': sourceClassification,
        'classificationBasis': classificationBasis,
        'methodEvents': methodEvents.map((m) => m.toJson()).toList(),
        'actualCommodityIssues':
            actualCommodityIssues.map((c) => c.toJson()).toList(),
        'clinicalAssessments':
            clinicalAssessments.map((a) => a.toJson()).toList(),
        'counsellingProvided': counsellingProvided,
        'maleInvolvement': maleInvolvement,
        'maritalStatusAtContact': maritalStatusAtContact,
        'ageYearsAtContact': ageYearsAtContact,
        'postpartumFp': postpartumFp,
        'providedServices': providedServices,
        'providerInitials': providerInitials,
        'remarks': remarks,
        'followUpDate': followUpDate,
        'sourceForm': sourceForm,
        'idempotencyKey': idempotencyKey,
        'status': status,
        'completedAt': completedAt,
        'auditReference': auditReference,
      };

  factory FpServiceContact.fromJson(Map<String, dynamic> json) =>
      FpServiceContact(
        schemaVersion: json['schemaVersion'] as String? ?? '1.0.0',
        contactId: json['contactId'] as String? ?? '',
        encounterId: json['encounterId'] as String? ?? '',
        enrollmentId: json['enrollmentId'] as String?,
        patientId: json['patientId'] as String? ?? '',
        facilityId: json['facilityId'] as String? ?? '',
        occurredAt: json['occurredAt'] as String? ?? '',
        localServiceDate: json['localServiceDate'] as String? ?? '',
        workerId: json['workerId'] as String? ?? '',
        visitReason: (json['visitReason'] as List<dynamic>?)
                ?.map((e) => e as String)
                .toList() ??
            const ['followup'],
        historyAtContact: FpHistoryAtContact.fromJson(
            json['historyAtContact'] as Map<String, dynamic>),
        sourceClassification:
            json['sourceClassification'] as String? ?? 'unresolved',
        classificationBasis: json['classificationBasis'] as String? ?? '',
        methodEvents: (json['methodEvents'] as List<dynamic>?)
                ?.map((e) => FpMethodEvent.fromJson(e as Map<String, dynamic>))
                .toList() ??
            const [],
        actualCommodityIssues: (json['actualCommodityIssues'] as List<dynamic>?)
                ?.map(
                    (e) => FpCommodityIssue.fromJson(e as Map<String, dynamic>))
                .toList() ??
            const [],
        clinicalAssessments: (json['clinicalAssessments'] as List<dynamic>?)
                ?.map((e) =>
                    FpClinicalAssessment.fromJson(e as Map<String, dynamic>))
                .toList() ??
            const [],
        counsellingProvided: json['counsellingProvided'] as bool? ?? false,
        maleInvolvement: json['maleInvolvement'] as bool?,
        maritalStatusAtContact: json['maritalStatusAtContact'] as String?,
        ageYearsAtContact: json['ageYearsAtContact'] as int? ?? 0,
        postpartumFp: json['postpartumFp'] as bool?,
        providedServices: (json['providedServices'] as List<dynamic>?)
                ?.map((e) => e as String)
                .toList() ??
            const [],
        providerInitials: json['providerInitials'] as String?,
        remarks: json['remarks'] as String? ?? '',
        followUpDate: json['followUpDate'] as String?,
        sourceForm: json['sourceForm'] as String? ?? 'ghs-fp-daily-logbook',
        idempotencyKey: json['idempotencyKey'] as String? ?? '',
        status: json['status'] as String? ?? 'completed',
        completedAt: json['completedAt'] as String?,
        auditReference: json['auditReference'] as String?,
      );
}

/// Month Mark Entry on Register
class FpMonthMark {
  final String date;
  final String contactId;
  final String? notation;

  const FpMonthMark({
    required this.date,
    required this.contactId,
    this.notation,
  });

  Map<String, dynamic> toJson() => {
        'date': date,
        'contactId': contactId,
        if (notation != null) 'notation': notation,
      };

  factory FpMonthMark.fromJson(Map<String, dynamic> json) => FpMonthMark(
        date: json['date'] as String? ?? '',
        contactId: json['contactId'] as String? ?? '',
        notation: json['notation'] as String?,
      );
}

/// Monthly Marks Dictionary for 12 months (Jan..Dec)
class FpMonthlyMarks {
  final List<FpMonthMark> jan;
  final List<FpMonthMark> feb;
  final List<FpMonthMark> mar;
  final List<FpMonthMark> apr;
  final List<FpMonthMark> may;
  final List<FpMonthMark> jun;
  final List<FpMonthMark> jul;
  final List<FpMonthMark> aug;
  final List<FpMonthMark> sep;
  final List<FpMonthMark> oct;
  final List<FpMonthMark> nov;
  final List<FpMonthMark> dec;

  const FpMonthlyMarks({
    this.jan = const [],
    this.feb = const [],
    this.mar = const [],
    this.apr = const [],
    this.may = const [],
    this.jun = const [],
    this.jul = const [],
    this.aug = const [],
    this.sep = const [],
    this.oct = const [],
    this.nov = const [],
    this.dec = const [],
  });

  List<FpMonthMark> getByMonthIndex(int monthIndex) {
    switch (monthIndex) {
      case 1:
        return jan;
      case 2:
        return feb;
      case 3:
        return mar;
      case 4:
        return apr;
      case 5:
        return may;
      case 6:
        return jun;
      case 7:
        return jul;
      case 8:
        return aug;
      case 9:
        return sep;
      case 10:
        return oct;
      case 11:
        return nov;
      case 12:
        return dec;
      default:
        return const [];
    }
  }

  Map<String, dynamic> toJson() => {
        'jan': jan.map((m) => m.toJson()).toList(),
        'feb': feb.map((m) => m.toJson()).toList(),
        'mar': mar.map((m) => m.toJson()).toList(),
        'apr': apr.map((m) => m.toJson()).toList(),
        'may': may.map((m) => m.toJson()).toList(),
        'jun': jun.map((m) => m.toJson()).toList(),
        'jul': jul.map((m) => m.toJson()).toList(),
        'aug': aug.map((m) => m.toJson()).toList(),
        'sep': sep.map((m) => m.toJson()).toList(),
        'oct': oct.map((m) => m.toJson()).toList(),
        'nov': nov.map((m) => m.toJson()).toList(),
        'dec': dec.map((m) => m.toJson()).toList(),
      };

  factory FpMonthlyMarks.fromJson(Map<String, dynamic> json) {
    List<FpMonthMark> parseList(dynamic raw) {
      if (raw is List) {
        return raw
            .map((e) => FpMonthMark.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      return const [];
    }

    return FpMonthlyMarks(
      jan: parseList(json['jan']),
      feb: parseList(json['feb']),
      mar: parseList(json['mar']),
      apr: parseList(json['apr']),
      may: parseList(json['may']),
      jun: parseList(json['jun']),
      jul: parseList(json['jul']),
      aug: parseList(json['aug']),
      sep: parseList(json['sep']),
      oct: parseList(json['oct']),
      nov: parseList(json['nov']),
      dec: parseList(json['dec']),
    );
  }
}

/// Row in FP Client Register Projection
class FpClientRegisterRow {
  final String? enrollmentId;
  final String patientId;
  final String? firstRegisteredAt;
  final String fpRegistrationNumber;
  final String nhisNumber;
  final String clientName;
  final String address;
  final String phone;
  final String newAcceptorYn; // 'Y' or 'N'
  final String lastMethodUsed;
  final String currentMethod;
  final String postpartumFp; // 'Y' or 'N'
  final String education;
  final String maritalStatus;
  final int ageYears;
  final int? parity;
  final String? dateOfRemoval;
  final String sourceOfFpInfo;
  final String remarks;
  final FpMonthlyMarks monthlyMarks;

  const FpClientRegisterRow({
    this.enrollmentId,
    required this.patientId,
    this.firstRegisteredAt,
    required this.fpRegistrationNumber,
    required this.nhisNumber,
    required this.clientName,
    required this.address,
    required this.phone,
    required this.newAcceptorYn,
    required this.lastMethodUsed,
    required this.currentMethod,
    required this.postpartumFp,
    required this.education,
    required this.maritalStatus,
    required this.ageYears,
    this.parity,
    this.dateOfRemoval,
    required this.sourceOfFpInfo,
    required this.remarks,
    required this.monthlyMarks,
  });

  Map<String, dynamic> toJson() => {
        'enrollmentId': enrollmentId,
        'patientId': patientId,
        'firstRegisteredAt': firstRegisteredAt,
        'displayFields': {
          'fpRegistrationNumber': fpRegistrationNumber,
          'nhisNumber': nhisNumber,
          'clientName': clientName,
          'address': address,
          'phone': phone,
          'newAcceptorYn': newAcceptorYn,
          'lastMethodUsed': lastMethodUsed,
          'currentMethod': currentMethod,
          'postpartumFp': postpartumFp,
          'education': education,
          'maritalStatus': maritalStatus,
          'ageYears': ageYears,
          'parity': parity,
          'dateOfRemoval': dateOfRemoval,
          'sourceOfFpInfo': sourceOfFpInfo,
          'remarks': remarks,
        },
        'monthlyMarks': monthlyMarks.toJson(),
      };
}

/// Row in FP Daily Logbook Projection
class FpDailyLogbookRow {
  final String contactId;
  final String date;
  final String clientRegNo;
  final String nhisNumber;
  final String? clientName;
  final bool maleInvolvement;
  final int age;
  final String
      statusClassification; // First Ever, Continuing, FP Visit, Counselling Only
  final Map<String, double> commodityQuantities; // commodityRowId -> quantity
  final List<String>
      servicesProvided; // Initiation, Resupply, Review, Removal, Counselling, Referral
  final String review;
  final String remarks;
  final String providerInitials;

  const FpDailyLogbookRow({
    required this.contactId,
    required this.date,
    required this.clientRegNo,
    required this.nhisNumber,
    this.clientName,
    required this.maleInvolvement,
    required this.age,
    required this.statusClassification,
    required this.commodityQuantities,
    required this.servicesProvided,
    required this.review,
    required this.remarks,
    required this.providerInitials,
  });

  Map<String, dynamic> toJson() => {
        'contactId': contactId,
        'date': date,
        'clientRegNo': clientRegNo,
        'nhisNumber': nhisNumber,
        'maleInvolvement': maleInvolvement,
        'age': age,
        'statusClassification': statusClassification,
        'commodityQuantities': commodityQuantities,
        'servicesProvided': servicesProvided,
        'review': review,
        'remarks': remarks,
        'providerInitials': providerInitials,
      };
}

/// Form B Page 1 Commodity Stock & Returns Row
class FormBPage1Row {
  final String commodityRowId;
  final String commodityLabel;
  final double beginningBalance;
  final double receivedGhs;
  final double receivedOtherSources;
  final double totalReceived;
  final double issuedGhs;
  final double issuedOtherSources;
  final double totalIssued;
  final double lostDemonstrationExpired;
  final double endingBalance;
  final double unitPriceCedis;
  final double cedisCollected;
  final double cedisRetained;

  const FormBPage1Row({
    required this.commodityRowId,
    required this.commodityLabel,
    this.beginningBalance = 0,
    this.receivedGhs = 0,
    this.receivedOtherSources = 0,
    this.totalReceived = 0,
    this.issuedGhs = 0,
    this.issuedOtherSources = 0,
    this.totalIssued = 0,
    this.lostDemonstrationExpired = 0,
    this.endingBalance = 0,
    this.unitPriceCedis = 0,
    this.cedisCollected = 0,
    this.cedisRetained = 0,
  });

  Map<String, dynamic> toJson() => {
        'commodityRowId': commodityRowId,
        'commodityLabel': commodityLabel,
        'beginningBalance': beginningBalance,
        'receivedGhs': receivedGhs,
        'receivedOtherSources': receivedOtherSources,
        'totalReceived': totalReceived,
        'issuedGhs': issuedGhs,
        'issuedOtherSources': issuedOtherSources,
        'totalIssued': totalIssued,
        'lostDemonstrationExpired': lostDemonstrationExpired,
        'endingBalance': endingBalance,
        'unitPriceCedis': unitPriceCedis,
        'cedisCollected': cedisCollected,
        'cedisRetained': cedisRetained,
      };
}

/// Form B Page 2 Age Stratification Counts (6 bands + Total)
class FpAgeCounts {
  final int age10To14;
  final int age15To19;
  final int age20To24;
  final int age25To29;
  final int age30To34;
  final int age35Plus;

  const FpAgeCounts({
    this.age10To14 = 0,
    this.age15To19 = 0,
    this.age20To24 = 0,
    this.age25To29 = 0,
    this.age30To34 = 0,
    this.age35Plus = 0,
  });

  int get total =>
      age10To14 + age15To19 + age20To24 + age25To29 + age30To34 + age35Plus;

  FpAgeCounts addAge(int age) {
    final band = FpAgeBand.fromAge(age);
    switch (band) {
      case FpAgeBand.age10To14:
        return FpAgeCounts(
          age10To14: age10To14 + 1,
          age15To19: age15To19,
          age20To24: age20To24,
          age25To29: age25To29,
          age30To34: age30To34,
          age35Plus: age35Plus,
        );
      case FpAgeBand.age15To19:
        return FpAgeCounts(
          age10To14: age10To14,
          age15To19: age15To19 + 1,
          age20To24: age20To24,
          age25To29: age25To29,
          age30To34: age30To34,
          age35Plus: age35Plus,
        );
      case FpAgeBand.age20To24:
        return FpAgeCounts(
          age10To14: age10To14,
          age15To19: age15To19,
          age20To24: age20To24 + 1,
          age25To29: age25To29,
          age30To34: age30To34,
          age35Plus: age35Plus,
        );
      case FpAgeBand.age25To29:
        return FpAgeCounts(
          age10To14: age10To14,
          age15To19: age15To19,
          age20To24: age20To24,
          age25To29: age25To29 + 1,
          age30To34: age30To34,
          age35Plus: age35Plus,
        );
      case FpAgeBand.age30To34:
        return FpAgeCounts(
          age10To14: age10To14,
          age15To19: age15To19,
          age20To24: age20To24,
          age25To29: age25To29,
          age30To34: age30To34 + 1,
          age35Plus: age35Plus,
        );
      case FpAgeBand.age35Plus:
        return FpAgeCounts(
          age10To14: age10To14,
          age15To19: age15To19,
          age20To24: age20To24,
          age25To29: age25To29,
          age30To34: age30To34,
          age35Plus: age35Plus + 1,
        );
    }
  }

  Map<String, dynamic> toJson() => {
        'age10_14': age10To14,
        'age15_19': age15To19,
        'age20_24': age20To24,
        'age25_29': age25To29,
        'age30_34': age30To34,
        'age35_plus': age35Plus,
        'total': total,
      };
}

/// Form B Page 2 Commodity Row (New Acceptors, Continuing Acceptors, Visits by Age)
class FormBPage2MethodRow {
  final String commodityRowId;
  final String commodityLabel;
  final FpAgeCounts newAcceptors;
  final FpAgeCounts continuingAcceptors;
  final FpAgeCounts visits;

  const FormBPage2MethodRow({
    required this.commodityRowId,
    required this.commodityLabel,
    this.newAcceptors = const FpAgeCounts(),
    this.continuingAcceptors = const FpAgeCounts(),
    this.visits = const FpAgeCounts(),
  });

  Map<String, dynamic> toJson() => {
        'commodityRowId': commodityRowId,
        'commodityLabel': commodityLabel,
        'newAcceptors': newAcceptors.toJson(),
        'continuingAcceptors': continuingAcceptors.toJson(),
        'visits': visits.toJson(),
      };
}

/// Form B Page 2 Marital Status Breakdown Row (Per Age Band)
class FormBPage2MaritalRow {
  final FpAgeBand ageBand;
  final int neverMarried;
  final int married;
  final int cohabiting;
  final int divorced;
  final int widowed;
  final int counselledOnly;

  const FormBPage2MaritalRow({
    required this.ageBand,
    this.neverMarried = 0,
    this.married = 0,
    this.cohabiting = 0,
    this.divorced = 0,
    this.widowed = 0,
    this.counselledOnly = 0,
  });

  int get total => neverMarried + married + cohabiting + divorced + widowed;

  Map<String, dynamic> toJson() => {
        'ageBand': ageBand.key,
        'neverMarried': neverMarried,
        'married': married,
        'cohabiting': cohabiting,
        'divorced': divorced,
        'widowed': widowed,
        'total': total,
        'counselledOnly': counselledOnly,
      };
}

/// Form B2 Row (1st Ever, Continuing)
class FormB2Row {
  final String rowId;
  final String label;
  final String category; // 'service_method' or 'other_statistics'
  final int firstEver;
  final int continuing;

  const FormB2Row({
    required this.rowId,
    required this.label,
    required this.category,
    this.firstEver = 0,
    this.continuing = 0,
  });

  Map<String, dynamic> toJson() => {
        'rowId': rowId,
        'label': label,
        'category': category,
        'firstEver': firstEver,
        'continuing': continuing,
      };
}
