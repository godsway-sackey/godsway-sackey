import 'package:meta/meta.dart';

/// Interoperable patient identity for HTS encounters, bridging
/// facility patient models (CHPS Patient and Health Centre PatientRecord).
@immutable
class HtsPatientIdentity {
  final String id;
  final String fullName;
  final String folderNumber;
  final DateTime? dateOfBirth;
  final int? ageYears;
  final String sex; // 'Male', 'Female', 'Unknown'
  final String? phone;
  final String? address;
  final String? nhisNumber;
  final String? ghanaCard;
  final String? mpiId;

  const HtsPatientIdentity({
    required this.id,
    required this.fullName,
    required this.folderNumber,
    this.dateOfBirth,
    this.ageYears,
    required this.sex,
    this.phone,
    this.address,
    this.nhisNumber,
    this.ghanaCard,
    this.mpiId,
  });

  int get computedAgeYears {
    if (ageYears != null) return ageYears!;
    if (dateOfBirth != null) {
      final now = DateTime.now();
      int age = now.year - dateOfBirth!.year;
      if (now.month < dateOfBirth!.month ||
          (now.month == dateOfBirth!.month && now.day < dateOfBirth!.day)) {
        age--;
      }
      return age >= 0 ? age : 0;
    }
    return 0;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'fullName': fullName,
        'folderNumber': folderNumber,
        if (dateOfBirth != null)
          'dateOfBirth': dateOfBirth!.toIso8601String().split('T').first,
        if (ageYears != null) 'ageYears': ageYears,
        'sex': sex,
        if (phone != null) 'phone': phone,
        if (address != null) 'address': address,
        if (nhisNumber != null) 'nhisNumber': nhisNumber,
        if (ghanaCard != null) 'ghanaCard': ghanaCard,
        if (mpiId != null) 'mpiId': mpiId,
      };

  factory HtsPatientIdentity.fromJson(Map<String, dynamic> json) =>
      HtsPatientIdentity(
        id: json['id'] as String,
        fullName: json['fullName'] as String,
        folderNumber: json['folderNumber'] as String,
        dateOfBirth: json['dateOfBirth'] == null
            ? null
            : DateTime.tryParse(json['dateOfBirth'] as String),
        ageYears: json['ageYears'] as int?,
        sex: json['sex'] as String? ?? 'Unknown',
        phone: json['phone'] as String?,
        address: json['address'] as String?,
        nhisNumber: json['nhisNumber'] as String?,
        ghanaCard: json['ghanaCard'] as String?,
        mpiId: json['mpiId'] as String?,
      );
}

/// Pre- and post-test counselling record with informed consent evidence.
@immutable
class CounsellingRecord {
  final bool informedConsent;
  final bool preTestInformationProvided;
  final bool postTestCounsellingProvided;
  final DateTime dateCounselled;
  final String? consentEvidenceId;
  final String providerId;

  const CounsellingRecord({
    required this.informedConsent,
    required this.preTestInformationProvided,
    this.postTestCounsellingProvided = false,
    required this.dateCounselled,
    this.consentEvidenceId,
    required this.providerId,
  });

  Map<String, dynamic> toJson() => {
        'informedConsent': informedConsent,
        'preTestInformationProvided': preTestInformationProvided,
        'postTestCounsellingProvided': postTestCounsellingProvided,
        'dateCounselled': dateCounselled.toIso8601String(),
        if (consentEvidenceId != null) 'consentEvidenceId': consentEvidenceId,
        'providerId': providerId,
      };

  factory CounsellingRecord.fromJson(Map<String, dynamic> json) =>
      CounsellingRecord(
        informedConsent: json['informedConsent'] as bool? ?? false,
        preTestInformationProvided:
            json['preTestInformationProvided'] as bool? ?? false,
        postTestCounsellingProvided:
            json['postTestCounsellingProvided'] as bool? ?? false,
        dateCounselled: DateTime.tryParse(json['dateCounselled'] as String? ?? '') ??
            DateTime.now(),
        consentEvidenceId: json['consentEvidenceId'] as String?,
        providerId: json['providerId'] as String? ?? 'unknown',
      );

  CounsellingRecord copyWith({
    bool? informedConsent,
    bool? preTestInformationProvided,
    bool? postTestCounsellingProvided,
    DateTime? dateCounselled,
    String? consentEvidenceId,
    String? providerId,
  }) {
    return CounsellingRecord(
      informedConsent: informedConsent ?? this.informedConsent,
      preTestInformationProvided:
          preTestInformationProvided ?? this.preTestInformationProvided,
      postTestCounsellingProvided:
          postTestCounsellingProvided ?? this.postTestCounsellingProvided,
      dateCounselled: dateCounselled ?? this.dateCounselled,
      consentEvidenceId: consentEvidenceId ?? this.consentEvidenceId,
      providerId: providerId ?? this.providerId,
    );
  }
}

/// An individual rapid assay attempt in the three-assay serial algorithm.
@immutable
class HtsAssayAttempt {
  final String id;
  final String episodeId;
  final String position; // 'A1' | 'A2' | 'A3'
  final String result; // 'REACTIVE' | 'NON_REACTIVE' | 'INVALID'
  final String kitName;
  final String kitManufacturer;
  final String lotId;
  final String specimenType;
  final String performedBy;
  final DateTime performedAt;

  const HtsAssayAttempt({
    required this.id,
    required this.episodeId,
    required this.position,
    required this.result,
    required this.kitName,
    required this.kitManufacturer,
    required this.lotId,
    required this.specimenType,
    required this.performedBy,
    required this.performedAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'episodeId': episodeId,
        'position': position,
        'result': result,
        'kitName': kitName,
        'kitManufacturer': kitManufacturer,
        'lotId': lotId,
        'specimenType': specimenType,
        'performedBy': performedBy,
        'performedAt': performedAt.toIso8601String(),
      };

  factory HtsAssayAttempt.fromJson(Map<String, dynamic> json) =>
      HtsAssayAttempt(
        id: json['id'] as String,
        episodeId: json['episodeId'] as String,
        position: json['position'] as String,
        result: json['result'] as String,
        kitName: json['kitName'] as String,
        kitManufacturer: json['kitManufacturer'] as String? ?? 'Standard Diagnostic',
        lotId: json['lotId'] as String,
        specimenType: json['specimenType'] as String? ?? 'Capillary whole blood',
        performedBy: json['performedBy'] as String? ?? 'provider',
        performedAt: DateTime.tryParse(json['performedAt'] as String? ?? '') ??
            DateTime.now(),
      );
}

/// Preserves all 28 authoritative source columns from the October 2025
/// HTC Register workbook (`REGISTER` sheet).
@immutable
class HtcRegisterRow2025 {
  final int? serialNo; // Col 1 (A): No
  final String dateOfVisit; // Col 2 (B): Date of Visit (dd/mm/yyyy)
  final String clientName; // Col 3 (C): Name of Client
  final String? phoneNumber; // Col 4 (D): Phone Number
  final String? traceableAddress; // Col 5 (E): Traceable Address
  final String registrationNumber; // Col 6 (F): Registration Number (OPD/Folder)
  final String? nhisNumber; // Col 7 (G): NHIS No
  final String? ecowasGhanaCardNumber; // Col 8 (H): ECOWAS ID Number(Ghana Card)
  final String sex; // Col 9 (I): Sex (M/F)
  final String dateOfBirthOrAge; // Col 10 (J): Date of Birth/ Age
  final String maritalStatus; // Col 11 (K): Marital Status
  final String entryPoint; // Col 12 (L): Entry Point
  final String serviceLocation; // Col 13 (M): Service Location (Health facility/Community)
  final String testingPoint; // Col 14 (N): Testing Point
  final String testingModality; // Col 15 (O): Testing Modality
  final String clientType; // Col 16 (P): Type of Client
  final String assay1StandardQ; // Col 17 (Q): Standard Q (Reactive/ Non Reactive)
  final String? assay2OraQuick; // Col 18 (R): Ora Quick (Reactive /Non Reactive)
  final String? assay3AbbottBioline; // Col 19 (S): Abbott Bioline (Reactive/ Non Reactive)
  final String finalTestResult; // Col 20 (T): Final Test Result (Positive/ Negative/ Indeterminate)
  final String? hivType; // Col 21 (U): HIV Type (HIV 1, HIV 2, HIV 1 & 2)
  final bool previouslyTestedPositive; // Col 22 (V): Previously Tested Positive (Y/N)
  final bool linkedToHivCare; // Col 23 (W): Linked to HIV Care (Y/N)
  final bool linkedToPrevention; // Col 24 (X): Linked to HIV Prevention Service (Y/N)
  final String? preventionServiceType; // Col 25 (Y): Type of HIV Prevention Service
  final String? comments; // Col 26 (Z): Comments
  final String serviceProviderName; // Col 27 (AA): Service Provider Name
  final String organisation; // Col 28 (AB): Organisation

  const HtcRegisterRow2025({
    this.serialNo,
    required this.dateOfVisit,
    required this.clientName,
    this.phoneNumber,
    this.traceableAddress,
    required this.registrationNumber,
    this.nhisNumber,
    this.ecowasGhanaCardNumber,
    required this.sex,
    required this.dateOfBirthOrAge,
    required this.maritalStatus,
    required this.entryPoint,
    required this.serviceLocation,
    required this.testingPoint,
    required this.testingModality,
    required this.clientType,
    required this.assay1StandardQ,
    this.assay2OraQuick,
    this.assay3AbbottBioline,
    required this.finalTestResult,
    this.hivType,
    this.previouslyTestedPositive = false,
    this.linkedToHivCare = false,
    this.linkedToPrevention = false,
    this.preventionServiceType,
    this.comments,
    required this.serviceProviderName,
    required this.organisation,
  });

  Map<String, dynamic> toJson() => {
        if (serialNo != null) 'serialNo': serialNo,
        'dateOfVisit': dateOfVisit,
        'clientName': clientName,
        if (phoneNumber != null) 'phoneNumber': phoneNumber,
        if (traceableAddress != null) 'traceableAddress': traceableAddress,
        'registrationNumber': registrationNumber,
        if (nhisNumber != null) 'nhisNumber': nhisNumber,
        if (ecowasGhanaCardNumber != null)
          'ecowasGhanaCardNumber': ecowasGhanaCardNumber,
        'sex': sex,
        'dateOfBirthOrAge': dateOfBirthOrAge,
        'maritalStatus': maritalStatus,
        'entryPoint': entryPoint,
        'serviceLocation': serviceLocation,
        'testingPoint': testingPoint,
        'testingModality': testingModality,
        'clientType': clientType,
        'assay1StandardQ': assay1StandardQ,
        if (assay2OraQuick != null) 'assay2OraQuick': assay2OraQuick,
        if (assay3AbbottBioline != null)
          'assay3AbbottBioline': assay3AbbottBioline,
        'finalTestResult': finalTestResult,
        if (hivType != null) 'hivType': hivType,
        'previouslyTestedPositive': previouslyTestedPositive,
        'linkedToHivCare': linkedToHivCare,
        'linkedToPrevention': linkedToPrevention,
        if (preventionServiceType != null)
          'preventionServiceType': preventionServiceType,
        if (comments != null) 'comments': comments,
        'serviceProviderName': serviceProviderName,
        'organisation': organisation,
      };

  factory HtcRegisterRow2025.fromJson(Map<String, dynamic> json) =>
      HtcRegisterRow2025(
        serialNo: json['serialNo'] as int?,
        dateOfVisit: json['dateOfVisit'] as String,
        clientName: json['clientName'] as String,
        phoneNumber: json['phoneNumber'] as String?,
        traceableAddress: json['traceableAddress'] as String?,
        registrationNumber: json['registrationNumber'] as String,
        nhisNumber: json['nhisNumber'] as String?,
        ecowasGhanaCardNumber: json['ecowasGhanaCardNumber'] as String?,
        sex: json['sex'] as String,
        dateOfBirthOrAge: json['dateOfBirthOrAge'] as String,
        maritalStatus: json['maritalStatus'] as String? ?? '2 Single',
        entryPoint: json['entryPoint'] as String? ?? '4 Provider Initiated',
        serviceLocation: json['serviceLocation'] as String? ?? '1 Health Facility',
        testingPoint: json['testingPoint'] as String? ?? '1  OPD',
        testingModality: json['testingModality'] as String? ?? '1  OPD',
        clientType: json['clientType'] as String? ?? '10 Other Population (Specify)',
        assay1StandardQ: json['assay1StandardQ'] as String? ?? 'Non Reactive',
        assay2OraQuick: json['assay2OraQuick'] as String?,
        assay3AbbottBioline: json['assay3AbbottBioline'] as String?,
        finalTestResult: json['finalTestResult'] as String? ?? 'Negative',
        hivType: json['hivType'] as String?,
        previouslyTestedPositive:
            json['previouslyTestedPositive'] as bool? ?? false,
        linkedToHivCare: json['linkedToHivCare'] as bool? ?? false,
        linkedToPrevention: json['linkedToPrevention'] as bool? ?? false,
        preventionServiceType: json['preventionServiceType'] as String?,
        comments: json['comments'] as String?,
        serviceProviderName:
            json['serviceProviderName'] as String? ?? 'Staff Midwife/CHO',
        organisation: json['organisation'] as String? ?? '1  Health Facility',
      );

  HtcRegisterRow2025 copyWith({
    int? serialNo,
    String? dateOfVisit,
    String? clientName,
    String? phoneNumber,
    String? traceableAddress,
    String? registrationNumber,
    String? nhisNumber,
    String? ecowasGhanaCardNumber,
    String? sex,
    String? dateOfBirthOrAge,
    String? maritalStatus,
    String? entryPoint,
    String? serviceLocation,
    String? testingPoint,
    String? testingModality,
    String? clientType,
    String? assay1StandardQ,
    String? assay2OraQuick,
    String? assay3AbbottBioline,
    String? finalTestResult,
    String? hivType,
    bool? previouslyTestedPositive,
    bool? linkedToHivCare,
    bool? linkedToPrevention,
    String? preventionServiceType,
    String? comments,
    String? serviceProviderName,
    String? organisation,
  }) {
    return HtcRegisterRow2025(
      serialNo: serialNo ?? this.serialNo,
      dateOfVisit: dateOfVisit ?? this.dateOfVisit,
      clientName: clientName ?? this.clientName,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      traceableAddress: traceableAddress ?? this.traceableAddress,
      registrationNumber: registrationNumber ?? this.registrationNumber,
      nhisNumber: nhisNumber ?? this.nhisNumber,
      ecowasGhanaCardNumber:
          ecowasGhanaCardNumber ?? this.ecowasGhanaCardNumber,
      sex: sex ?? this.sex,
      dateOfBirthOrAge: dateOfBirthOrAge ?? this.dateOfBirthOrAge,
      maritalStatus: maritalStatus ?? this.maritalStatus,
      entryPoint: entryPoint ?? this.entryPoint,
      serviceLocation: serviceLocation ?? this.serviceLocation,
      testingPoint: testingPoint ?? this.testingPoint,
      testingModality: testingModality ?? this.testingModality,
      clientType: clientType ?? this.clientType,
      assay1StandardQ: assay1StandardQ ?? this.assay1StandardQ,
      assay2OraQuick: assay2OraQuick ?? this.assay2OraQuick,
      assay3AbbottBioline: assay3AbbottBioline ?? this.assay3AbbottBioline,
      finalTestResult: finalTestResult ?? this.finalTestResult,
      hivType: hivType ?? this.hivType,
      previouslyTestedPositive:
          previouslyTestedPositive ?? this.previouslyTestedPositive,
      linkedToHivCare: linkedToHivCare ?? this.linkedToHivCare,
      linkedToPrevention: linkedToPrevention ?? this.linkedToPrevention,
      preventionServiceType:
          preventionServiceType ?? this.preventionServiceType,
      comments: comments ?? this.comments,
      serviceProviderName: serviceProviderName ?? this.serviceProviderName,
      organisation: organisation ?? this.organisation,
    );
  }
}

/// Confidential testing episode holding consent, assay attempts,
/// algorithm evaluation and register projection.
@immutable
class HtsEpisode {
  final String id;
  final String facilityId;
  final String patientId;
  final String? encounterId;
  final String protocolId;
  final DateTime visitDate;
  final String workflowState; // 'draft', 'counselling', 'testing', 'preliminary', 'requires_referral', 'pending_confirmation', 'closed'
  final String protocolStatus; // 'not_approved', 'approved_active', 'retired'
  final CounsellingRecord counselling;
  final List<HtsAssayAttempt> attempts;
  final HtcRegisterRow2025 registerRow;
  final String finalInterpretation; // 'PENDING' | 'HIV_NEGATIVE' | 'HIV_POSITIVE' | 'INCONCLUSIVE' | 'REFER_FOR_VIROLOGICAL_TESTING' | 'KNOWN_POSITIVE_NO_RETEST'
  final String createdBy;
  final DateTime createdAt;
  final DateTime? updatedAt;

  const HtsEpisode({
    required this.id,
    required this.facilityId,
    required this.patientId,
    this.encounterId,
    required this.protocolId,
    required this.visitDate,
    required this.workflowState,
    required this.protocolStatus,
    required this.counselling,
    required this.attempts,
    required this.registerRow,
    required this.finalInterpretation,
    required this.createdBy,
    required this.createdAt,
    this.updatedAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'facilityId': facilityId,
        'patientId': patientId,
        if (encounterId != null) 'encounterId': encounterId,
        'protocolId': protocolId,
        'visitDate': visitDate.toIso8601String(),
        'workflowState': workflowState,
        'protocolStatus': protocolStatus,
        'counselling': counselling.toJson(),
        'attempts': attempts.map((a) => a.toJson()).toList(),
        'registerRow': registerRow.toJson(),
        'finalInterpretation': finalInterpretation,
        'createdBy': createdBy,
        'createdAt': createdAt.toIso8601String(),
        if (updatedAt != null) 'updatedAt': updatedAt!.toIso8601String(),
      };

  factory HtsEpisode.fromJson(Map<String, dynamic> json) => HtsEpisode(
        id: json['id'] as String,
        facilityId: json['facilityId'] as String,
        patientId: json['patientId'] as String,
        encounterId: json['encounterId'] as String?,
        protocolId: json['protocolId'] as String? ?? 'ghana-hts-algorithm-2022',
        visitDate: DateTime.tryParse(json['visitDate'] as String? ?? '') ??
            DateTime.now(),
        workflowState: json['workflowState'] as String? ?? 'closed',
        protocolStatus: json['protocolStatus'] as String? ?? 'not_approved',
        counselling: CounsellingRecord.fromJson(
            json['counselling'] as Map<String, dynamic>? ?? {}),
        attempts: (json['attempts'] as List<dynamic>? ?? [])
            .map((a) => HtsAssayAttempt.fromJson(a as Map<String, dynamic>))
            .toList(),
        registerRow: HtcRegisterRow2025.fromJson(
            json['registerRow'] as Map<String, dynamic>? ??
                {'dateOfVisit': '2026-10-12', 'clientName': 'Unknown', 'registrationNumber': 'OPD-1', 'sex': 'Female', 'dateOfBirthOrAge': '25'}),
        finalInterpretation:
            json['finalInterpretation'] as String? ?? 'PENDING',
        createdBy: json['createdBy'] as String? ?? 'provider',
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
            DateTime.now(),
        updatedAt: json['updatedAt'] == null
            ? null
            : DateTime.tryParse(json['updatedAt'] as String),
      );

  HtsEpisode copyWith({
    String? id,
    String? facilityId,
    String? patientId,
    String? encounterId,
    String? protocolId,
    DateTime? visitDate,
    String? workflowState,
    String? protocolStatus,
    CounsellingRecord? counselling,
    List<HtsAssayAttempt>? attempts,
    HtcRegisterRow2025? registerRow,
    String? finalInterpretation,
    String? createdBy,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return HtsEpisode(
      id: id ?? this.id,
      facilityId: facilityId ?? this.facilityId,
      patientId: patientId ?? this.patientId,
      encounterId: encounterId ?? this.encounterId,
      protocolId: protocolId ?? this.protocolId,
      visitDate: visitDate ?? this.visitDate,
      workflowState: workflowState ?? this.workflowState,
      protocolStatus: protocolStatus ?? this.protocolStatus,
      counselling: counselling ?? this.counselling,
      attempts: attempts ?? this.attempts,
      registerRow: registerRow ?? this.registerRow,
      finalInterpretation: finalInterpretation ?? this.finalInterpretation,
      createdBy: createdBy ?? this.createdBy,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
