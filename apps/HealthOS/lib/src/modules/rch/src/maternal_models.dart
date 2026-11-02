import 'package:health_centre_app/gs_healthos_core.dart';
import 'rch_records.dart';

/// Facility metadata snapshot for Form A reporting header.
class FacilityMetadataSnapshot {
  const FacilityMetadataSnapshot({
    required this.facilityName,
    required this.subDistrict,
    required this.district,
    required this.region,
    this.facilityIdentifier,
    this.facilityType = 'HEALTH_CENTRE',
  });

  final String facilityName;
  final String subDistrict;
  final String district;
  final String region;
  final String? facilityIdentifier;
  final String facilityType;

  Map<String, dynamic> toJson() => {
        'facilityName': facilityName,
        'subDistrict': subDistrict,
        'district': district,
        'region': region,
        'facilityIdentifier': facilityIdentifier,
        'facilityType': facilityType,
      };

  factory FacilityMetadataSnapshot.fromJson(Map<String, dynamic> json) =>
      FacilityMetadataSnapshot(
        facilityName: json['facilityName'] as String? ?? '',
        subDistrict: json['subDistrict'] as String? ?? '',
        district: json['district'] as String? ?? '',
        region: json['region'] as String? ?? '',
        facilityIdentifier: json['facilityIdentifier'] as String?,
        facilityType: json['facilityType'] as String? ?? 'HEALTH_CENTRE',
      );
}

/// Facility capability snapshot from effective-dated configuration.
class FacilityCapabilitySnapshot {
  const FacilityCapabilitySnapshot({
    required this.effectiveDate,
    required this.sourceFacilityConfigurationId,
    this.emoncService = 'none',
    this.bloodTransfusionServices,
    this.pmtct = true,
    this.eidServices = false,
    this.conductDelivery = true,
    this.babyFriendlyServices = false,
  });

  final String effectiveDate;
  final String sourceFacilityConfigurationId;
  final String emoncService; // none, basic, comprehensive, unverified
  final bool? bloodTransfusionServices;
  final bool? pmtct;
  final bool? eidServices;
  final bool? conductDelivery;
  final bool? babyFriendlyServices;

  /// Retained for report metadata only; it must not block clinical capture.
  bool get canConductDelivery => true;

  Map<String, dynamic> toJson() => {
        'effectiveDate': effectiveDate,
        'sourceFacilityConfigurationId': sourceFacilityConfigurationId,
        'emoncService': emoncService,
        'bloodTransfusionServices': bloodTransfusionServices,
        'pmtct': pmtct,
        'eidServices': eidServices,
        'conductDelivery': conductDelivery,
        'babyFriendlyServices': babyFriendlyServices,
      };

  factory FacilityCapabilitySnapshot.fromJson(Map<String, dynamic> json) =>
      FacilityCapabilitySnapshot(
        effectiveDate: json['effectiveDate'] as String? ?? '',
        sourceFacilityConfigurationId:
            json['sourceFacilityConfigurationId'] as String? ??
                'config-default',
        emoncService: json['emoncService'] as String? ?? 'none',
        bloodTransfusionServices: json['bloodTransfusionServices'] as bool?,
        pmtct: json['pmtct'] as bool?,
        eidServices: json['eidServices'] as bool?,
        conductDelivery: json['conductDelivery'] as bool? ?? true,
        babyFriendlyServices: json['babyFriendlyServices'] as bool?,
      );

  factory FacilityCapabilitySnapshot.fromFacilityProfile(
    FacilityProfile profile, {
    String? effectiveDate,
  }) {
    final hasDelivery = profile.canRecordFacilityDelivery;
    return FacilityCapabilitySnapshot(
      effectiveDate:
          effectiveDate ?? DateTime.now().toIso8601String().substring(0, 10),
      sourceFacilityConfigurationId: 'profile-${profile.id}',
      emoncService: profile.tier == FacilityTier.healthCentre && hasDelivery
          ? 'basic'
          : 'none',
      bloodTransfusionServices: false,
      pmtct: profile.hasService(ServiceCapability.anc),
      eidServices: false,
      conductDelivery: hasDelivery,
      babyFriendlyServices: true,
    );
  }
}

/// ANC Registration & Visit 1 (Preserved v1.1 unchanged schema projection)
class AncBookingRecord {
  const AncBookingRecord({
    required this.id,
    required this.facilityId,
    required this.patientId,
    required this.pregnancyId,
    required this.workerId,
    required this.registrationDate,
    required this.recordedAt,
    this.clientName,
    this.ageYears,
    this.parity,
    this.gravida,
    this.gestationalAgeWeeks,
    this.trimesterAtRegistration,
    this.edd,
    this.heightCm,
    this.weightKg,
    this.bpSystolic,
    this.bpDiastolic,
    this.hbGdl,
    this.sicklingStatus,
    this.vdrlStatus,
    this.hivTestResult,
    this.pmtctArvStarted,
    this.itnGiven,
    this.ttDose,
    this.iptDose,
    this.ifaGiven,
    this.syphilisScreened,
    this.syphilisPositive,
    this.syphilisTreated,
    this.tbScreened,
    this.tbPresumptive,
    this.tbDiagnosed,
    this.maleInvolvement,
    this.status = 'completed',
  });

  final String id;
  final String facilityId;
  final String patientId;
  final String pregnancyId;
  final String workerId;
  final String registrationDate;
  final String recordedAt;
  final String? clientName;
  final int? ageYears;
  final int? parity;
  final int? gravida;
  final int? gestationalAgeWeeks;
  final int? trimesterAtRegistration; // 1, 2, or 3
  final String? edd;
  final double? heightCm;
  final double? weightKg;
  final int? bpSystolic;
  final int? bpDiastolic;
  final double? hbGdl;
  final String? sicklingStatus;
  final String? vdrlStatus;
  final String? hivTestResult; // positive, negative, unknown
  final bool? pmtctArvStarted;
  final bool? itnGiven;
  final int? ttDose;
  final int? iptDose;
  final bool? ifaGiven;
  final bool? syphilisScreened;
  final bool? syphilisPositive;
  final bool? syphilisTreated;
  final bool? tbScreened;
  final bool? tbPresumptive;
  final bool? tbDiagnosed;

  /// `null` means not documented; it must not be silently reported as no.
  final bool? maleInvolvement;
  final String status;

  int get derivedTrimester {
    if (trimesterAtRegistration != null) return trimesterAtRegistration!;
    if (gestationalAgeWeeks == null) return 1;
    if (gestationalAgeWeeks! <= 12) return 1;
    if (gestationalAgeWeeks! <= 27) return 2;
    return 3;
  }

  RchRecord toRchRecord() => RchRecord(
        id: id,
        facilityId: facilityId,
        workerId: workerId,
        kind: 'anc_registration',
        patientId: patientId,
        parentId: pregnancyId,
        occurredOn: registrationDate,
        recordedAt: recordedAt,
        sourceFormId: 'ghs_anc_registration_visit1',
        values: {
          'pregnancyId': pregnancyId,
          'visitNo': 1,
          'clientName': clientName,
          'age': ageYears,
          'parity': parity,
          'gravida': gravida,
          'gestationalAgeWeeks': gestationalAgeWeeks,
          'trimester': derivedTrimester,
          'edd': edd,
          'heightCm': heightCm,
          'weightKg': weightKg,
          'bpSystolic': bpSystolic,
          'bpDiastolic': bpDiastolic,
          'hbGdl': hbGdl,
          'sicklingStatus': sicklingStatus,
          'vdrlStatus': vdrlStatus,
          'hivTestResult': hivTestResult,
          'pmtctArvStarted': pmtctArvStarted,
          'itnGiven': itnGiven,
          'ttDose': ttDose,
          'iptDose': iptDose,
          'ifaGiven': ifaGiven,
          'syphilisScreened': syphilisScreened,
          'syphilisPositive': syphilisPositive,
          'syphilisTreated': syphilisTreated,
          'tbScreened': tbScreened,
          'tbPresumptive': tbPresumptive,
          'tbDiagnosed': tbDiagnosed,
          'maleInvolvement': maleInvolvement,
          'status': status,
        },
      );

  factory AncBookingRecord.fromRchRecord(RchRecord record) {
    final v = record.values;
    return AncBookingRecord(
      id: record.id,
      facilityId: record.facilityId,
      patientId: record.patientId,
      pregnancyId:
          record.parentId ?? (v['pregnancyId'] as String? ?? record.id),
      workerId: record.workerId,
      registrationDate: record.occurredOn,
      recordedAt: record.recordedAt,
      clientName: v['clientName'] as String?,
      ageYears: v['age'] as int?,
      parity: v['parity'] as int?,
      gravida: v['gravida'] as int?,
      gestationalAgeWeeks: v['gestationalAgeWeeks'] as int?,
      trimesterAtRegistration: v['trimester'] as int?,
      edd: v['edd'] as String?,
      heightCm: (v['heightCm'] as num?)?.toDouble(),
      weightKg: (v['weightKg'] as num?)?.toDouble(),
      bpSystolic: v['bpSystolic'] as int?,
      bpDiastolic: v['bpDiastolic'] as int?,
      hbGdl: (v['hbGdl'] as num?)?.toDouble(),
      sicklingStatus: v['sicklingStatus'] as String?,
      vdrlStatus: v['vdrlStatus'] as String?,
      hivTestResult: v['hivTestResult'] as String?,
      pmtctArvStarted: v['pmtctArvStarted'] as bool?,
      itnGiven: v['itnGiven'] as bool?,
      ttDose: v['ttDose'] as int?,
      iptDose: v['iptDose'] as int?,
      ifaGiven: v['ifaGiven'] as bool?,
      syphilisScreened: v['syphilisScreened'] as bool?,
      syphilisPositive: v['syphilisPositive'] as bool?,
      syphilisTreated: v['syphilisTreated'] as bool?,
      tbScreened: v['tbScreened'] as bool?,
      tbPresumptive: v['tbPresumptive'] as bool?,
      tbDiagnosed: v['tbDiagnosed'] as bool?,
      maleInvolvement: v['maleInvolvement'] as bool?,
      status: v['status'] as String? ?? 'completed',
    );
  }
}

/// ANC Subsequent Visit (Preserved v1.1 unchanged schema projection)
class AncSubsequentVisitRecord {
  const AncSubsequentVisitRecord({
    required this.id,
    required this.facilityId,
    required this.patientId,
    required this.pregnancyId,
    required this.workerId,
    required this.visitNumber,
    required this.visitDate,
    required this.recordedAt,
    this.gestationalAgeWeeks,
    this.weightKg,
    this.bpSystolic,
    this.bpDiastolic,
    this.hbGdl,
    this.iptDose,
    this.iptReaction,
    this.ttDose,
    this.ifaGiven,
    this.maleInvolvement,
    this.status = 'completed',
  });

  final String id;
  final String facilityId;
  final String patientId;
  final String pregnancyId;
  final String workerId;
  final int visitNumber; // 2+
  final String visitDate;
  final String recordedAt;
  final int? gestationalAgeWeeks;
  final double? weightKg;
  final int? bpSystolic;
  final int? bpDiastolic;
  final double? hbGdl; // Hb at 36 weeks
  final int? iptDose;

  /// `null` means no IPT reaction assessment was documented.
  final bool? iptReaction;
  final int? ttDose;
  final bool? ifaGiven;

  /// `null` means not documented; it must not be silently reported as no.
  final bool? maleInvolvement;
  final String status;

  RchRecord toRchRecord() => RchRecord(
        id: id,
        facilityId: facilityId,
        workerId: workerId,
        kind: 'anc_visit',
        patientId: patientId,
        parentId: pregnancyId,
        occurredOn: visitDate,
        recordedAt: recordedAt,
        sourceFormId: 'ghs_anc_subsequent_visit',
        values: {
          'pregnancyId': pregnancyId,
          'visitNo': visitNumber,
          'gestationalAgeWeeks': gestationalAgeWeeks,
          'weightKg': weightKg,
          'bpSystolic': bpSystolic,
          'bpDiastolic': bpDiastolic,
          'hbGdl': hbGdl,
          'iptDose': iptDose,
          'iptReaction': iptReaction,
          'ttDose': ttDose,
          'ifaGiven': ifaGiven,
          'maleInvolvement': maleInvolvement,
          'status': status,
        },
      );

  factory AncSubsequentVisitRecord.fromRchRecord(RchRecord record) {
    final v = record.values;
    return AncSubsequentVisitRecord(
      id: record.id,
      facilityId: record.facilityId,
      patientId: record.patientId,
      pregnancyId: record.parentId ?? (v['pregnancyId'] as String? ?? ''),
      workerId: record.workerId,
      visitNumber: v['visitNo'] as int? ?? 2,
      visitDate: record.occurredOn,
      recordedAt: record.recordedAt,
      gestationalAgeWeeks: v['gestationalAgeWeeks'] as int?,
      weightKg: (v['weightKg'] as num?)?.toDouble(),
      bpSystolic: v['bpSystolic'] as int?,
      bpDiastolic: v['bpDiastolic'] as int?,
      hbGdl: (v['hbGdl'] as num?)?.toDouble(),
      iptDose: v['iptDose'] as int?,
      iptReaction: v['iptReaction'] as bool?,
      ttDose: v['ttDose'] as int?,
      ifaGiven: v['ifaGiven'] as bool?,
      maleInvolvement: v['maleInvolvement'] as bool?,
      status: v['status'] as String? ?? 'completed',
    );
  }
}

/// Newborn outcome linked to maternal delivery episode.
class NewbornOutcome {
  const NewbornOutcome({
    required this.birthEventId,
    required this.birthOrder,
    required this.sex,
    required this.outcome,
    required this.birthWeightGrams,
    this.breastfeedingWithin30Minutes = 'unknown',
    this.apgar1Min,
    this.apgar5Min,
    this.resuscitationAttempted = 'unknown',
    this.resuscitationSuccessful = 'unknown',
    this.abnormalities = const [],
    this.eyeProphylaxisGiven = 'unknown',
    this.cordCareAgent = 'unknown',
    this.exclusiveBreastfeedingAtDischarge = 'unknown',
  });

  final String birthEventId;
  final int birthOrder;
  final String sex; // 'male', 'female', 'ambiguous'
  final String
      outcome; // 'live_birth', 'fresh_stillbirth', 'macerated_stillbirth'
  final int birthWeightGrams;
  final String breastfeedingWithin30Minutes; // 'yes', 'no', 'unknown'
  final int? apgar1Min;
  final int? apgar5Min;
  final String resuscitationAttempted; // 'yes', 'no', 'unknown'
  final String resuscitationSuccessful; // 'yes', 'no', 'unknown'
  final List<String>
      abnormalities; // e.g. neural_tube_defect, cleft_lip_palate, clubfoot
  final String eyeProphylaxisGiven;
  final String cordCareAgent;
  final String exclusiveBreastfeedingAtDischarge;

  bool get isLiveBirth => outcome == 'live_birth';
  bool get isStillbirth =>
      outcome == 'fresh_stillbirth' || outcome == 'macerated_stillbirth';
  bool get isFreshStillbirth => outcome == 'fresh_stillbirth';
  bool get isMaceratedStillbirth => outcome == 'macerated_stillbirth';

  Map<String, dynamic> toJson() => {
        'birthEventId': birthEventId,
        'birthOrder': birthOrder,
        'sex': sex,
        'outcome': outcome,
        'birthWeightGrams': birthWeightGrams,
        'breastfeedingWithin30Minutes': breastfeedingWithin30Minutes,
        'apgar1Min': apgar1Min,
        'apgar5Min': apgar5Min,
        'resuscitationAttempted': resuscitationAttempted,
        'resuscitationSuccessful': resuscitationSuccessful,
        'abnormalities': abnormalities,
        'eyeProphylaxisGiven': eyeProphylaxisGiven,
        'cordCareAgent': cordCareAgent,
        'exclusiveBreastfeedingAtDischarge': exclusiveBreastfeedingAtDischarge,
      };

  factory NewbornOutcome.fromJson(Map<String, dynamic> json) => NewbornOutcome(
        birthEventId: json['birthEventId'] as String,
        birthOrder: json['birthOrder'] as int,
        sex: json['sex'] as String,
        outcome: json['outcome'] as String,
        birthWeightGrams: json['birthWeightGrams'] as int,
        breastfeedingWithin30Minutes:
            json['breastfeedingWithin30Minutes'] as String? ?? 'unknown',
        apgar1Min: json['apgar1Min'] as int?,
        apgar5Min: json['apgar5Min'] as int?,
        resuscitationAttempted:
            json['resuscitationAttempted'] as String? ?? 'unknown',
        resuscitationSuccessful:
            json['resuscitationSuccessful'] as String? ?? 'unknown',
        abnormalities: (json['abnormalities'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
        eyeProphylaxisGiven:
            json['eyeProphylaxisGiven'] as String? ?? 'unknown',
        cordCareAgent: json['cordCareAgent'] as String? ?? 'unknown',
        exclusiveBreastfeedingAtDischarge:
            json['exclusiveBreastfeedingAtDischarge'] as String? ?? 'unknown',
      );
}

/// Delivery Record (Derived Form A delivery event schema)
class DeliveryRecord {
  const DeliveryRecord({
    required this.deliveryEventId,
    required this.facilityId,
    required this.patientId,
    required this.pregnancyId,
    required this.recordedByWorkerId,
    required this.status,
    required this.recordedAt,
    required this.birthDate,
    required this.deliveryServiceSource,
    required this.siteOfDelivery,
    required this.deliveryMethod,
    required this.newborns,
    this.deliveryDateTime,
    this.facilityCapabilityAuthorisationId,
    this.clinicalStaffAuthorisationId,
    this.parityBeforeDelivery = 0,
    this.gravidaAtDelivery = 1,
    this.gestationalAgeWeeks,
    this.maternalAgeYears,
    this.maternalOutcome = 'alive',
    this.complications = const [],
    this.maleInvolvement,
  });

  final String deliveryEventId;
  final String facilityId;
  final String patientId;
  final String pregnancyId;
  final String recordedByWorkerId;
  final String status; // 'completed', 'draft', 'voided'
  final String recordedAt;
  final String birthDate; // YYYY-MM-DD
  final String? deliveryDateTime;
  final String
      deliveryServiceSource; // 'at_reporting_facility', 'outside_or_bba', 'en_route'
  final String
      siteOfDelivery; // 'government_hc_hp', 'government_hospital', 'private_facility', 'home', 'other'
  final String
      deliveryMethod; // 'normal_vaginal', 'assisted_breech', 'vacuum_extraction', 'forceps', 'caesarean_section', 'other'
  final String? facilityCapabilityAuthorisationId;
  final String? clinicalStaffAuthorisationId;
  final int parityBeforeDelivery;
  final int gravidaAtDelivery;
  final int? gestationalAgeWeeks;
  final int? maternalAgeYears;
  final String maternalOutcome; // 'alive', 'deceased', 'referred'
  final List<String> complications; // haemorrhage, eclampsia, sepsis, etc.
  /// `null` means not documented; it must not be silently reported as no.
  final bool? maleInvolvement;
  final List<NewbornOutcome> newborns;

  bool get isFacilityDelivery =>
      deliveryServiceSource == 'at_reporting_facility';
  bool get isMultipleBirth => newborns.length > 1;

  RchRecord toRchRecord() => RchRecord(
        id: deliveryEventId,
        facilityId: facilityId,
        workerId: recordedByWorkerId,
        kind: 'maternal_delivery_event',
        patientId: patientId,
        parentId: pregnancyId,
        occurredOn: birthDate,
        recordedAt: recordedAt,
        sourceFormId: 'ghs_delivery_event',
        values: {
          'deliveryEventId': deliveryEventId,
          'pregnancyId': pregnancyId,
          'birthDate': birthDate,
          'deliveryDateTime': deliveryDateTime,
          'deliveryServiceSource': deliveryServiceSource,
          'siteOfDelivery': siteOfDelivery,
          'deliveryMethod': deliveryMethod,
          'facilityCapabilityAuthorisationId':
              facilityCapabilityAuthorisationId,
          'clinicalStaffAuthorisationId': clinicalStaffAuthorisationId,
          'parityBeforeDelivery': parityBeforeDelivery,
          'gravidaAtDelivery': gravidaAtDelivery,
          'gestationalAgeWeeks': gestationalAgeWeeks,
          'maternalAgeYears': maternalAgeYears,
          'maternalOutcome': maternalOutcome,
          'complications': complications,
          'maleInvolvement': maleInvolvement,
          'status': status,
          'newborns': newborns.map((n) => n.toJson()).toList(),
        },
      );

  factory DeliveryRecord.fromRchRecord(RchRecord record) {
    final v = record.values;
    final rawNewborns = v['newborns'] as List<dynamic>? ?? [];
    return DeliveryRecord(
      deliveryEventId: record.id,
      facilityId: record.facilityId,
      patientId: record.patientId,
      pregnancyId: record.parentId ?? (v['pregnancyId'] as String? ?? ''),
      recordedByWorkerId: record.workerId,
      status: v['status'] as String? ?? 'completed',
      recordedAt: record.recordedAt,
      birthDate: record.occurredOn,
      deliveryDateTime: v['deliveryDateTime'] as String?,
      deliveryServiceSource:
          v['deliveryServiceSource'] as String? ?? 'at_reporting_facility',
      siteOfDelivery: v['siteOfDelivery'] as String? ?? 'government_hc_hp',
      deliveryMethod: v['deliveryMethod'] as String? ?? 'normal_vaginal',
      facilityCapabilityAuthorisationId:
          v['facilityCapabilityAuthorisationId'] as String?,
      clinicalStaffAuthorisationId:
          v['clinicalStaffAuthorisationId'] as String?,
      parityBeforeDelivery: v['parityBeforeDelivery'] as int? ?? 0,
      gravidaAtDelivery: v['gravidaAtDelivery'] as int? ?? 1,
      gestationalAgeWeeks: v['gestationalAgeWeeks'] as int?,
      maternalAgeYears: v['maternalAgeYears'] as int?,
      maternalOutcome: v['maternalOutcome'] as String? ?? 'alive',
      complications: (v['complications'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      maleInvolvement: v['maleInvolvement'] as bool?,
      newborns: rawNewborns
          .map((n) =>
              NewbornOutcome.fromJson(Map<String, dynamic>.from(n as Map)))
          .toList(),
    );
  }
}

/// PNC Visit Record (Derived Form A postnatal care schema)
class PncVisitRecord {
  const PncVisitRecord({
    required this.pncVisitId,
    required this.facilityId,
    required this.patientId,
    required this.pregnancyId,
    required this.recordedByWorkerId,
    required this.status,
    required this.recordedAt,
    required this.visitDate,
    required this.visitNumber,
    this.pncRegistrationDate,
    this.deliveryDate,
    this.deliveryEventId,
    this.postpartumDaysAtVisit,
    this.maternalAgeAtFirstPncYears,
    this.bpSystolic,
    this.bpDiastolic,
    this.temperatureC,
    this.weightKg,
    this.ifaGivenEventId,
    this.postpartumFpServiceEventId,
    this.postpartumFpAccepted,
    this.maleInvolvementDocumented = 'unknown',
    this.motherInfantExclusiveBreastfeedingAtDischarge = 'unknown',
    this.linkedNewbornPatientIds = const [],
    this.referralEventIds = const [],
    this.remarks,
  });

  final String pncVisitId;
  final String facilityId;
  final String patientId;
  final String pregnancyId;
  final String recordedByWorkerId;
  final String status;
  final String recordedAt;
  final String visitDate; // YYYY-MM-DD
  final int visitNumber; // 1 for first PNC, 2+ for follow-up
  final String? pncRegistrationDate;
  final String? deliveryDate;
  final String? deliveryEventId;
  final int? postpartumDaysAtVisit;
  final int? maternalAgeAtFirstPncYears;
  final int? bpSystolic;
  final int? bpDiastolic;
  final double? temperatureC;
  final double? weightKg;
  final String? ifaGivenEventId;
  final String? postpartumFpServiceEventId;

  /// `null` means acceptance was not documented for this visit.
  final bool? postpartumFpAccepted;
  final String maleInvolvementDocumented; // 'yes', 'no', 'unknown'
  final String motherInfantExclusiveBreastfeedingAtDischarge;
  final List<String> linkedNewbornPatientIds;
  final List<String> referralEventIds;
  final String? remarks;

  bool get isFirstPncVisit => visitNumber == 1;

  int get derivedPostpartumDays {
    if (postpartumDaysAtVisit != null) return postpartumDaysAtVisit!;
    if (deliveryDate == null) return 1;
    final del = DateTime.tryParse(deliveryDate!);
    final vis = DateTime.tryParse(visitDate);
    if (del != null && vis != null) {
      return vis.difference(del).inDays;
    }
    return 1;
  }

  RchRecord toRchRecord() => RchRecord(
        id: pncVisitId,
        facilityId: facilityId,
        workerId: recordedByWorkerId,
        kind: 'maternal_pnc_visit',
        patientId: patientId,
        parentId: pregnancyId,
        occurredOn: visitDate,
        recordedAt: recordedAt,
        sourceFormId: 'ghs_pnc_visit',
        values: {
          'pncVisitId': pncVisitId,
          'pregnancyId': pregnancyId,
          'visitNumber': visitNumber,
          'visitDate': visitDate,
          'pncRegistrationDate':
              pncRegistrationDate ?? (isFirstPncVisit ? visitDate : null),
          'deliveryDate': deliveryDate,
          'deliveryEventId': deliveryEventId,
          'postpartumDaysAtVisit': derivedPostpartumDays,
          'maternalAgeAtFirstPncYears': maternalAgeAtFirstPncYears,
          'bpSystolic': bpSystolic,
          'bpDiastolic': bpDiastolic,
          'temperatureC': temperatureC,
          'weightKg': weightKg,
          'ifaGivenEventId': ifaGivenEventId,
          'postpartumFpServiceEventId': postpartumFpServiceEventId,
          'postpartumFpAccepted': postpartumFpAccepted,
          'maleInvolvementDocumented': maleInvolvementDocumented,
          'motherInfantExclusiveBreastfeedingAtDischarge':
              motherInfantExclusiveBreastfeedingAtDischarge,
          'linkedNewbornPatientIds': linkedNewbornPatientIds,
          'referralEventIds': referralEventIds,
          'remarks': remarks,
          'status': status,
        },
      );

  factory PncVisitRecord.fromRchRecord(RchRecord record) {
    final v = record.values;
    return PncVisitRecord(
      pncVisitId: record.id,
      facilityId: record.facilityId,
      patientId: record.patientId,
      pregnancyId: record.parentId ?? (v['pregnancyId'] as String? ?? ''),
      recordedByWorkerId: record.workerId,
      status: v['status'] as String? ?? 'completed',
      recordedAt: record.recordedAt,
      visitDate: record.occurredOn,
      visitNumber: v['visitNumber'] as int? ?? 1,
      pncRegistrationDate: v['pncRegistrationDate'] as String?,
      deliveryDate: v['deliveryDate'] as String?,
      deliveryEventId: v['deliveryEventId'] as String?,
      postpartumDaysAtVisit: v['postpartumDaysAtVisit'] as int?,
      maternalAgeAtFirstPncYears: v['maternalAgeAtFirstPncYears'] as int?,
      bpSystolic: v['bpSystolic'] as int?,
      bpDiastolic: v['bpDiastolic'] as int?,
      temperatureC: (v['temperatureC'] as num?)?.toDouble(),
      weightKg: (v['weightKg'] as num?)?.toDouble(),
      ifaGivenEventId: v['ifaGivenEventId'] as String?,
      postpartumFpServiceEventId: v['postpartumFpServiceEventId'] as String?,
      postpartumFpAccepted: v['postpartumFpAccepted'] as bool?,
      maleInvolvementDocumented:
          v['maleInvolvementDocumented'] as String? ?? 'unknown',
      motherInfantExclusiveBreastfeedingAtDischarge:
          v['motherInfantExclusiveBreastfeedingAtDischarge'] as String? ??
              'unknown',
      linkedNewbornPatientIds: (v['linkedNewbornPatientIds'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      referralEventIds: (v['referralEventIds'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      remarks: v['remarks'] as String?,
    );
  }
}

/// Newborn follow-up event (6-10 day weight, neonatal death, complications)
class NewbornFollowupRecord {
  const NewbornFollowupRecord({
    required this.newbornEventId,
    required this.facilityId,
    required this.newbornPatientId,
    required this.motherPatientId,
    required this.pregnancyId,
    required this.eventDate,
    required this.recordedByWorkerId,
    required this.eventKind,
    this.birthEventId,
    this.status = 'completed',
    this.recordedAt = '',
    this.ageInDaysAtEvent,
    this.weightGrams,
    this.exclusiveBreastfeedingStatus = 'unknown',
    this.complicationCodes = const [],
    this.deathDate,
  });

  final String newbornEventId;
  final String facilityId;
  final String newbornPatientId;
  final String motherPatientId;
  final String pregnancyId;
  final String? birthEventId;
  final String eventDate;
  final String status;
  final String recordedAt;
  final String recordedByWorkerId;
  final String
      eventKind; // 'newborn_check', 'six_to_ten_day_weight_check', 'early_neonatal_death', 'late_neonatal_death', 'post_neonatal_death'
  final int? ageInDaysAtEvent;
  final int? weightGrams;
  final String exclusiveBreastfeedingStatus;
  final List<String>
      complicationCodes; // asphyxia, jaundice, cord_sepsis, ophthalmia_neonatorum
  final String? deathDate;

  RchRecord toRchRecord() => RchRecord(
        id: newbornEventId,
        facilityId: facilityId,
        workerId: recordedByWorkerId,
        kind: 'newborn_followup_event',
        patientId: newbornPatientId,
        parentId: pregnancyId,
        occurredOn: eventDate,
        recordedAt:
            recordedAt.isEmpty ? DateTime.now().toIso8601String() : recordedAt,
        sourceFormId: 'ghs_newborn_followup_event',
        values: {
          'newbornEventId': newbornEventId,
          'motherPatientId': motherPatientId,
          'pregnancyId': pregnancyId,
          'birthEventId': birthEventId,
          'eventKind': eventKind,
          'ageInDaysAtEvent': ageInDaysAtEvent,
          'weightGrams': weightGrams,
          'exclusiveBreastfeedingStatus': exclusiveBreastfeedingStatus,
          'complicationCodes': complicationCodes,
          'deathDate': deathDate,
          'status': status,
        },
      );

  factory NewbornFollowupRecord.fromRchRecord(RchRecord record) {
    final v = record.values;
    return NewbornFollowupRecord(
      newbornEventId: record.id,
      facilityId: record.facilityId,
      newbornPatientId: record.patientId,
      motherPatientId: v['motherPatientId'] as String? ?? '',
      pregnancyId: record.parentId ?? (v['pregnancyId'] as String? ?? ''),
      birthEventId: v['birthEventId'] as String?,
      eventDate: record.occurredOn,
      status: v['status'] as String? ?? 'completed',
      recordedAt: record.recordedAt,
      recordedByWorkerId: record.workerId,
      eventKind: v['eventKind'] as String? ?? 'newborn_check',
      ageInDaysAtEvent: v['ageInDaysAtEvent'] as int?,
      weightGrams: v['weightGrams'] as int?,
      exclusiveBreastfeedingStatus:
          v['exclusiveBreastfeedingStatus'] as String? ?? 'unknown',
      complicationCodes: (v['complicationCodes'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      deathDate: v['deathDate'] as String?,
    );
  }
}

/// Maternal Outcome & Morbidity Event (Maternal death, VVF, psychosis)
class MaternalOutcomeRecord {
  const MaternalOutcomeRecord({
    required this.outcomeEventId,
    required this.facilityId,
    required this.patientId,
    required this.pregnancyId,
    required this.eventDate,
    required this.eventKind,
    required this.recordedByWorkerId,
    this.sourceClinicalEventId,
    this.patientAgeAtEventYears,
    this.causeOfDeathCategory,
    this.status = 'completed',
    this.recordedAt = '',
  });

  final String outcomeEventId;
  final String facilityId;
  final String patientId;
  final String pregnancyId;
  final String eventDate;
  final String
      eventKind; // 'maternal_death', 'maternal_death_audit', 'vesicovaginal_fistula_seen', 'vesicovaginal_fistula_repaired', 'drop_foot', 'puerperal_psychosis'
  final String? sourceClinicalEventId;
  final int? patientAgeAtEventYears;
  final String? causeOfDeathCategory;
  final String recordedByWorkerId;
  final String status;
  final String recordedAt;

  RchRecord toRchRecord() => RchRecord(
        id: outcomeEventId,
        facilityId: facilityId,
        workerId: recordedByWorkerId,
        kind: 'maternal_outcome_event',
        patientId: patientId,
        parentId: pregnancyId,
        occurredOn: eventDate,
        recordedAt:
            recordedAt.isEmpty ? DateTime.now().toIso8601String() : recordedAt,
        sourceFormId: 'ghs_maternal_outcome_event',
        values: {
          'outcomeEventId': outcomeEventId,
          'pregnancyId': pregnancyId,
          'eventKind': eventKind,
          'sourceClinicalEventId': sourceClinicalEventId,
          'patientAgeAtEventYears': patientAgeAtEventYears,
          'causeOfDeathCategory': causeOfDeathCategory,
          'status': status,
        },
      );

  factory MaternalOutcomeRecord.fromRchRecord(RchRecord record) {
    final v = record.values;
    return MaternalOutcomeRecord(
      outcomeEventId: record.id,
      facilityId: record.facilityId,
      patientId: record.patientId,
      pregnancyId: record.parentId ?? (v['pregnancyId'] as String? ?? ''),
      eventDate: record.occurredOn,
      eventKind: v['eventKind'] as String? ?? 'other',
      recordedByWorkerId: record.workerId,
      sourceClinicalEventId: v['sourceClinicalEventId'] as String?,
      patientAgeAtEventYears: v['patientAgeAtEventYears'] as int?,
      causeOfDeathCategory: v['causeOfDeathCategory'] as String?,
      status: v['status'] as String? ?? 'completed',
      recordedAt: record.recordedAt,
    );
  }
}

/// Pregnancy Loss Care Event (Abortion / Post-abortion Care)
class PregnancyLossRecord {
  const PregnancyLossRecord({
    required this.episodeId,
    required this.facilityId,
    required this.patientId,
    required this.pregnancyId,
    required this.careDate,
    required this.recordedByWorkerId,
    this.lossType = 'spontaneous', // elective, spontaneous, induced, unknown
    this.procedureMethod, // electric_or_manual_vacuum_aspiration, d_and_c, medical, none
    this.procedurePerformed,
    this.complications = const [],
    this.outcome = 'alive',
    this.postAbortionFpCounseled,
    this.postAbortionFpAccepted,
    this.patientAgeYears,
    this.status = 'completed',
    this.recordedAt = '',
  });

  final String episodeId;
  final String facilityId;
  final String patientId;
  final String pregnancyId;
  final String careDate;
  final String recordedByWorkerId;
  final String lossType;
  final String? procedureMethod;
  final String? procedurePerformed;
  final List<String> complications;
  final String outcome;
  final bool? postAbortionFpCounseled;
  final bool? postAbortionFpAccepted;
  final int? patientAgeYears;
  final String status;
  final String recordedAt;

  RchRecord toRchRecord() => RchRecord(
        id: episodeId,
        facilityId: facilityId,
        workerId: recordedByWorkerId,
        kind: 'pregnancy_loss_care_event',
        patientId: patientId,
        parentId: pregnancyId,
        occurredOn: careDate,
        recordedAt:
            recordedAt.isEmpty ? DateTime.now().toIso8601String() : recordedAt,
        sourceFormId: 'ghs_pregnancy_loss_care_event',
        values: {
          'episodeId': episodeId,
          'pregnancyId': pregnancyId,
          'lossType': lossType,
          'procedureMethod': procedureMethod,
          'procedurePerformed': procedurePerformed,
          'complications': complications,
          'outcome': outcome,
          'postAbortionFpCounseled': postAbortionFpCounseled,
          'postAbortionFpAccepted': postAbortionFpAccepted,
          'patientAgeYears': patientAgeYears,
          'status': status,
        },
      );

  factory PregnancyLossRecord.fromRchRecord(RchRecord record) {
    final v = record.values;
    return PregnancyLossRecord(
      episodeId: record.id,
      facilityId: record.facilityId,
      patientId: record.patientId,
      pregnancyId: record.parentId ?? (v['pregnancyId'] as String? ?? ''),
      careDate: record.occurredOn,
      recordedByWorkerId: record.workerId,
      lossType: v['lossType'] as String? ?? 'spontaneous',
      procedureMethod: v['procedureMethod'] as String?,
      procedurePerformed: v['procedurePerformed'] as String?,
      complications: (v['complications'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      outcome: v['outcome'] as String? ?? 'alive',
      postAbortionFpCounseled: v['postAbortionFpCounseled'] as bool?,
      postAbortionFpAccepted: v['postAbortionFpAccepted'] as bool?,
      patientAgeYears: v['patientAgeYears'] as int?,
      status: v['status'] as String? ?? 'completed',
      recordedAt: record.recordedAt,
    );
  }
}

/// Maternal Referral Projection Event
class MaternalReferralRecord {
  const MaternalReferralRecord({
    required this.referralId,
    required this.facilityId,
    required this.patientId,
    required this.pregnancyId,
    required this.phase, // antenatal, labour, postnatal
    required this.direction, // in, out
    required this.referralDate,
    this.patientAgeAtReferralYears,
    this.indication,
    this.status = 'completed',
    this.recordedAt = '',
  });

  final String referralId;
  final String facilityId;
  final String patientId;
  final String pregnancyId;
  final String phase;
  final String direction;
  final String referralDate;
  final int? patientAgeAtReferralYears;
  final String? indication;
  final String status;
  final String recordedAt;

  RchRecord toRchRecord() => RchRecord(
        id: referralId,
        facilityId: facilityId,
        workerId: 'referral-officer',
        kind: 'maternal_referral_projection',
        patientId: patientId,
        parentId: pregnancyId,
        occurredOn: referralDate,
        recordedAt:
            recordedAt.isEmpty ? DateTime.now().toIso8601String() : recordedAt,
        sourceFormId: 'ghs_maternal_referral_projection',
        values: {
          'referralId': referralId,
          'pregnancyId': pregnancyId,
          'phase': phase,
          'direction': direction,
          'patientAgeAtReferralYears': patientAgeAtReferralYears,
          'indication': indication,
          'status': status,
        },
      );

  factory MaternalReferralRecord.fromRchRecord(RchRecord record) {
    final v = record.values;
    return MaternalReferralRecord(
      referralId: record.id,
      facilityId: record.facilityId,
      patientId: record.patientId,
      pregnancyId: record.parentId ?? (v['pregnancyId'] as String? ?? ''),
      phase: v['phase'] as String? ?? 'antenatal',
      direction: v['direction'] as String? ?? 'out',
      referralDate: record.occurredOn,
      patientAgeAtReferralYears: v['patientAgeAtReferralYears'] as int?,
      indication: v['indication'] as String?,
      status: v['status'] as String? ?? 'completed',
      recordedAt: record.recordedAt,
    );
  }
}

/// Form A Indicator value and state representation.
class FormAIndicatorValue {
  const FormAIndicatorValue({
    required this.state,
    this.value,
    this.sourceEventIds = const [],
    this.calculationVersion = 'ghs-form-a-v1.0',
    this.reviewNote,
  });

  final String
      state; // 'not_applicable', 'missing', 'confirmed_zero', 'calculated'
  final int?
      value; // Non-negative integer when calculated or confirmed_zero (0), null otherwise
  final List<String> sourceEventIds;
  final String? calculationVersion;
  final String? reviewNote;

  bool get isCalculated => state == 'calculated';
  bool get isConfirmedZero => state == 'confirmed_zero';
  bool get isNotApplicable => state == 'not_applicable';
  bool get isMissing => state == 'missing';

  Map<String, dynamic> toJson() => {
        'state': state,
        'value': value,
        'sourceEventIds': sourceEventIds,
        'calculationVersion': calculationVersion,
        'reviewNote': reviewNote,
      };

  factory FormAIndicatorValue.fromJson(Map<String, dynamic> json) =>
      FormAIndicatorValue(
        state: json['state'] as String? ?? 'missing',
        value: json['value'] as int?,
        sourceEventIds: (json['sourceEventIds'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
        calculationVersion: json['calculationVersion'] as String?,
        reviewNote: json['reviewNote'] as String?,
      );

  factory FormAIndicatorValue.calculated(int val, List<String> eventIds,
          {String? note}) =>
      FormAIndicatorValue(
        state: val == 0 ? 'confirmed_zero' : 'calculated',
        value: val,
        sourceEventIds: eventIds,
        reviewNote: note,
      );

  factory FormAIndicatorValue.confirmedZero({String? note}) =>
      FormAIndicatorValue(
        state: 'confirmed_zero',
        value: 0,
        sourceEventIds: const [],
        reviewNote: note,
      );

  factory FormAIndicatorValue.notApplicable({String? note}) =>
      FormAIndicatorValue(
        state: 'not_applicable',
        value: null,
        sourceEventIds: const [],
        reviewNote: note,
      );

  factory FormAIndicatorValue.missing({String? note}) => FormAIndicatorValue(
        state: 'missing',
        value: null,
        sourceEventIds: const [],
        reviewNote: note,
      );
}

/// GHS Form A Complete Monthly Midwives Report Snapshot
class FormASnapshot {
  const FormASnapshot({
    required this.reportId,
    required this.facilityId,
    required this.period,
    required this.facilityMetadataSnapshot,
    required this.capabilitySnapshot,
    required this.indicatorValues,
    this.schemaVersion = '1.0.0',
    this.formId = 'ghs-monthly-midwives-returns-form-a',
    this.workflowStatus = 'draft',
    this.createdAt = '',
    this.sourceConfigVersion = '1.0.0',
  });

  final String schemaVersion;
  final String formId;
  final String reportId;
  final String facilityId;
  final Map<String, int> period; // {'month': 1..12, 'year': 2026}
  final FacilityMetadataSnapshot facilityMetadataSnapshot;
  final FacilityCapabilitySnapshot capabilitySnapshot;
  final String workflowStatus; // 'draft', 'validated', 'approved'
  final Map<String, FormAIndicatorValue> indicatorValues;
  final String createdAt;
  final String sourceConfigVersion;

  int get month => period['month'] ?? 1;
  int get year => period['year'] ?? 2026;

  Map<String, dynamic> toJson() => {
        'schemaVersion': schemaVersion,
        'formId': formId,
        'reportId': reportId,
        'facilityId': facilityId,
        'period': period,
        'facilityMetadataSnapshot': facilityMetadataSnapshot.toJson(),
        'capabilitySnapshot': capabilitySnapshot.toJson(),
        'workflowStatus': workflowStatus,
        'indicatorValues':
            indicatorValues.map((k, v) => MapEntry(k, v.toJson())),
        'createdAt':
            createdAt.isEmpty ? DateTime.now().toIso8601String() : createdAt,
        'sourceConfigVersion': sourceConfigVersion,
      };

  factory FormASnapshot.fromJson(Map<String, dynamic> json) => FormASnapshot(
        schemaVersion: json['schemaVersion'] as String? ?? '1.0.0',
        formId:
            json['formId'] as String? ?? 'ghs-monthly-midwives-returns-form-a',
        reportId: json['reportId'] as String? ?? '',
        facilityId: json['facilityId'] as String? ?? '',
        period: (json['period'] as Map).cast<String, int>(),
        facilityMetadataSnapshot: FacilityMetadataSnapshot.fromJson(
            Map<String, dynamic>.from(json['facilityMetadataSnapshot'] as Map)),
        capabilitySnapshot: FacilityCapabilitySnapshot.fromJson(
            Map<String, dynamic>.from(json['capabilitySnapshot'] as Map)),
        workflowStatus: json['workflowStatus'] as String? ?? 'draft',
        indicatorValues: (json['indicatorValues'] as Map).map(
          (k, v) => MapEntry(
            k.toString(),
            FormAIndicatorValue.fromJson(Map<String, dynamic>.from(v as Map)),
          ),
        ),
        createdAt: json['createdAt'] as String? ?? '',
        sourceConfigVersion: json['sourceConfigVersion'] as String? ?? '1.0.0',
      );
}
