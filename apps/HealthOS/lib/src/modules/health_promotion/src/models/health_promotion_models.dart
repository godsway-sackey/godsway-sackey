import 'package:meta/meta.dart';

/// Single Gender / Sex count tally
@immutable
class GenderTally {
  final int male;
  final int female;
  final int otherUnmapped;

  const GenderTally({
    this.male = 0,
    this.female = 0,
    this.otherUnmapped = 0,
  });

  int get total => male + female + otherUnmapped;

  Map<String, dynamic> toJson() => {
        'male': male,
        'female': female,
        if (otherUnmapped > 0) 'otherUnmapped': otherUnmapped,
      };

  factory GenderTally.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const GenderTally();
    return GenderTally(
      male: (json['male'] as num?)?.toInt() ?? 0,
      female: (json['female'] as num?)?.toInt() ?? 0,
      otherUnmapped: (json['otherUnmapped'] as num?)?.toInt() ?? 0,
    );
  }

  GenderTally copyWith({int? male, int? female, int? otherUnmapped}) =>
      GenderTally(
        male: male ?? this.male,
        female: female ?? this.female,
        otherUnmapped: otherUnmapped ?? this.otherUnmapped,
      );
}

/// Venue specification for health promotion session
@immutable
class VenueSpecification {
  /// 'community' | 'health_facility'
  final String level;

  /// Community: 'school' | 'community_centre' | 'outreach_cwc' | 'church' | 'mosque' | 'home' | 'market' | 'other'
  /// Facility: 'static_cwc' | 'opd' | 'rch_anc_fp_pnc' | 'other'
  final String venue;
  final String? otherSpecify;

  const VenueSpecification({
    required this.level,
    required this.venue,
    this.otherSpecify,
  });

  Map<String, dynamic> toJson() => {
        'level': level,
        'venue': venue,
        if (otherSpecify != null && otherSpecify!.trim().isNotEmpty)
          'otherSpecify': otherSpecify,
      };

  factory VenueSpecification.fromJson(Map<String, dynamic> json) =>
      VenueSpecification(
        level: json['level'] as String? ?? 'community',
        venue: json['venue'] as String? ?? 'school',
        otherSpecify: json['otherSpecify'] as String?,
      );

  static const List<String> communityVenues = [
    'school',
    'community_centre',
    'outreach_cwc',
    'church',
    'mosque',
    'home',
    'market',
    'other',
  ];

  static const List<String> facilityVenues = [
    'static_cwc',
    'opd',
    'rch_anc_fp_pnc',
    'other',
  ];
}

/// Attendance breakdown by age/sex and target category
@immutable
class AttendanceTally {
  final GenderTally children5To9;
  final GenderTally adolescents10To19;
  final GenderTally adults20To59;
  final GenderTally aged60Plus;

  /// Paper report does not state a 0-4 age group. Kept separate to prevent distortion.
  final GenderTally children0To4;

  // Target categories (overlapping groups - never sum directly with age strata!)
  final int pregnantWomen;
  final int nursingMothers;
  final GenderTally personsWithDisability;
  final GenderTally opinionLeaders;
  final GenderTally others;

  final int reportedMaleTotal;
  final int reportedFemaleTotal;

  /// 'verified_tally' | 'direct_count' | 'estimated_review_required'
  final String countMethod;

  const AttendanceTally({
    this.children5To9 = const GenderTally(),
    this.adolescents10To19 = const GenderTally(),
    this.adults20To59 = const GenderTally(),
    this.aged60Plus = const GenderTally(),
    this.children0To4 = const GenderTally(),
    this.pregnantWomen = 0,
    this.nursingMothers = 0,
    this.personsWithDisability = const GenderTally(),
    this.opinionLeaders = const GenderTally(),
    this.others = const GenderTally(),
    this.reportedMaleTotal = 0,
    this.reportedFemaleTotal = 0,
    this.countMethod = 'direct_count',
  });

  int get calculatedMaleTotal =>
      children5To9.male +
      adolescents10To19.male +
      adults20To59.male +
      aged60Plus.male +
      children0To4.male;

  int get calculatedFemaleTotal =>
      children5To9.female +
      adolescents10To19.female +
      adults20To59.female +
      aged60Plus.female +
      children0To4.female;

  int get effectiveMaleTotal =>
      reportedMaleTotal > 0 ? reportedMaleTotal : calculatedMaleTotal;
  int get effectiveFemaleTotal =>
      reportedFemaleTotal > 0 ? reportedFemaleTotal : calculatedFemaleTotal;
  int get totalParticipants => effectiveMaleTotal + effectiveFemaleTotal;

  Map<String, dynamic> toJson() => {
        'byAgeAndSex': {
          'children_5_9': children5To9.toJson(),
          'adolescents_10_19': adolescents10To19.toJson(),
          'adults_20_59': adults20To59.toJson(),
          'aged_60_plus': aged60Plus.toJson(),
          if (children0To4.total > 0)
            'children_0_4_flagged': children0To4.toJson(),
        },
        'byTargetCategory': {
          'pregnantWomen': pregnantWomen,
          'nursingMothers': nursingMothers,
          'personsWithDisability': personsWithDisability.toJson(),
          'opinionLeaders': opinionLeaders.toJson(),
          'others': others.toJson(),
        },
        'reportedMaleTotal': effectiveMaleTotal,
        'reportedFemaleTotal': effectiveFemaleTotal,
        'countMethod': countMethod,
      };

  factory AttendanceTally.fromJson(Map<String, dynamic> json) {
    final ageMap = json['byAgeAndSex'] as Map<String, dynamic>? ?? {};
    final catMap = json['byTargetCategory'] as Map<String, dynamic>? ?? {};

    return AttendanceTally(
      children5To9: GenderTally.fromJson(ageMap['children_5_9'] as Map<String, dynamic>?),
      adolescents10To19: GenderTally.fromJson(ageMap['adolescents_10_19'] as Map<String, dynamic>?),
      adults20To59: GenderTally.fromJson(ageMap['adults_20_59'] as Map<String, dynamic>?),
      aged60Plus: GenderTally.fromJson(ageMap['aged_60_plus'] as Map<String, dynamic>?),
      children0To4: GenderTally.fromJson(ageMap['children_0_4_flagged'] as Map<String, dynamic>?),
      pregnantWomen: (catMap['pregnantWomen'] as num?)?.toInt() ?? 0,
      nursingMothers: (catMap['nursingMothers'] as num?)?.toInt() ?? 0,
      personsWithDisability: GenderTally.fromJson(catMap['personsWithDisability'] as Map<String, dynamic>?),
      opinionLeaders: GenderTally.fromJson(catMap['opinionLeaders'] as Map<String, dynamic>?),
      others: GenderTally.fromJson(catMap['others'] as Map<String, dynamic>?),
      reportedMaleTotal: (json['reportedMaleTotal'] as num?)?.toInt() ?? 0,
      reportedFemaleTotal: (json['reportedFemaleTotal'] as num?)?.toInt() ?? 0,
      countMethod: json['countMethod'] as String? ?? 'direct_count',
    );
  }
}

/// Catalog item representing a single topic from the GHS register/report crosswalk
@immutable
class HealthPromotionTopic {
  final String registerCode;
  final String registerLabel;
  final String category;
  final String? candidateReportCode;
  final String? reportLabelAsPhotographed;
  final String mappingStatus;
  final String reviewNote;
  final String source;

  const HealthPromotionTopic({
    required this.registerCode,
    required this.registerLabel,
    required this.category,
    this.candidateReportCode,
    this.reportLabelAsPhotographed,
    this.mappingStatus = 'visually_aligned',
    this.reviewNote = '',
    this.source = '',
  });

  bool get isDiscrepant =>
      mappingStatus != 'visually_aligned' ||
      candidateReportCode == null ||
      candidateReportCode != registerCode;

  Map<String, dynamic> toJson() => {
        'registerCode': registerCode,
        'registerLabel': registerLabel,
        'category': category,
        if (candidateReportCode != null)
          'candidateReportCode': candidateReportCode,
        if (reportLabelAsPhotographed != null)
          'reportLabelAsPhotographed': reportLabelAsPhotographed,
        'mappingStatus': mappingStatus,
        'reviewNote': reviewNote,
        'source': source,
      };

  factory HealthPromotionTopic.fromJson(Map<String, dynamic> json) =>
      HealthPromotionTopic(
        registerCode: json['registerCode'] as String,
        registerLabel: json['registerLabel'] as String,
        category: json['category'] as String? ?? 'General',
        candidateReportCode: json['candidateReportCode'] as String?,
        reportLabelAsPhotographed: json['reportLabelAsPhotographed'] as String?,
        mappingStatus: json['mappingStatus'] as String? ?? 'visually_aligned',
        reviewNote: json['reviewNote'] as String? ?? '',
        source: json['source'] as String? ?? '',
      );
}

/// Planned Health Promotion Activity (links to Community Planner)
@immutable
class HealthPromotionPlan {
  final String id;
  final String facilityId;
  final String recordedAt;
  final String createdByWorkerId;
  final String plannedDate; // YYYY-MM-DD
  final String? plannedStartTime;
  final String? plannedEndTime;
  final String? plannedLocation;
  final String? communityId;
  final String? sessionType; // 'advocacy' | 'health_education' | 'other_community_engagement'
  final String activityKind; // 'standalone_education' | 'community_durbar' | 'committee_meeting' | 'home_visit' | 'social_group_meeting' | 'wellness_clinic' | 'community_screening' | 'other'
  final List<String> topicCodes;
  final List<String> assignedWorkerIds;
  final int? estimatedParticipants;
  final String status; // 'planned' | 'in_progress' | 'conducted' | 'missed' | 'postponed' | 'cancelled'
  final String? reasonNotConducted;
  final String? rescheduledToPlanId;
  final String? parentCommunityPlanId;
  final String sourceApp; // 'chps' | 'health_centre'

  const HealthPromotionPlan({
    required this.id,
    required this.facilityId,
    required this.recordedAt,
    required this.createdByWorkerId,
    required this.plannedDate,
    this.plannedStartTime,
    this.plannedEndTime,
    this.plannedLocation,
    this.communityId,
    this.sessionType,
    required this.activityKind,
    required this.topicCodes,
    required this.assignedWorkerIds,
    this.estimatedParticipants,
    this.status = 'planned',
    this.reasonNotConducted,
    this.rescheduledToPlanId,
    this.parentCommunityPlanId,
    this.sourceApp = 'chps',
  });

  bool get isConducted => status == 'conducted';
  bool get isPostponed => status == 'postponed';
  bool get isMissed => status == 'missed';
  bool get isCancelled => status == 'cancelled';
  bool get isPlanned => status == 'planned';

  Map<String, dynamic> toJson() => {
        'id': id,
        'facilityId': facilityId,
        'recordedAt': recordedAt,
        'createdByWorkerId': createdByWorkerId,
        'plannedDate': plannedDate,
        if (plannedStartTime != null) 'plannedStartTime': plannedStartTime,
        if (plannedEndTime != null) 'plannedEndTime': plannedEndTime,
        if (plannedLocation != null) 'plannedLocation': plannedLocation,
        if (communityId != null) 'communityId': communityId,
        if (sessionType != null) 'sessionType': sessionType,
        'activityKind': activityKind,
        'topicCodes': topicCodes,
        'assignedWorkerIds': assignedWorkerIds,
        if (estimatedParticipants != null)
          'estimatedParticipants': estimatedParticipants,
        'status': status,
        if (reasonNotConducted != null)
          'reasonNotConducted': reasonNotConducted,
        if (rescheduledToPlanId != null)
          'rescheduledToPlanId': rescheduledToPlanId,
        if (parentCommunityPlanId != null)
          'parentCommunityPlanId': parentCommunityPlanId,
        'sourceApp': sourceApp,
      };

  factory HealthPromotionPlan.fromJson(Map<String, dynamic> json) =>
      HealthPromotionPlan(
        id: json['id'] as String,
        facilityId: json['facilityId'] as String,
        recordedAt: json['recordedAt'] as String? ?? DateTime.now().toIso8601String(),
        createdByWorkerId: json['createdByWorkerId'] as String? ?? 'w-system',
        plannedDate: json['plannedDate'] as String,
        plannedStartTime: json['plannedStartTime'] as String?,
        plannedEndTime: json['plannedEndTime'] as String?,
        plannedLocation: json['plannedLocation'] as String?,
        communityId: json['communityId'] as String?,
        sessionType: json['sessionType'] as String?,
        activityKind: json['activityKind'] as String? ?? 'standalone_education',
        topicCodes: (json['topicCodes'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
        assignedWorkerIds: (json['assignedWorkerIds'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
        estimatedParticipants: (json['estimatedParticipants'] as num?)?.toInt(),
        status: json['status'] as String? ?? 'planned',
        reasonNotConducted: json['reasonNotConducted'] as String?,
        rescheduledToPlanId: json['rescheduledToPlanId'] as String?,
        parentCommunityPlanId: json['parentCommunityPlanId'] as String?,
        sourceApp: json['sourceApp'] as String? ?? 'chps',
      );

  HealthPromotionPlan copyWith({
    String? id,
    String? facilityId,
    String? recordedAt,
    String? createdByWorkerId,
    String? plannedDate,
    String? plannedStartTime,
    String? plannedEndTime,
    String? plannedLocation,
    String? communityId,
    String? sessionType,
    String? activityKind,
    List<String>? topicCodes,
    List<String>? assignedWorkerIds,
    int? estimatedParticipants,
    String? status,
    String? reasonNotConducted,
    String? rescheduledToPlanId,
    String? parentCommunityPlanId,
    String? sourceApp,
  }) {
    return HealthPromotionPlan(
      id: id ?? this.id,
      facilityId: facilityId ?? this.facilityId,
      recordedAt: recordedAt ?? this.recordedAt,
      createdByWorkerId: createdByWorkerId ?? this.createdByWorkerId,
      plannedDate: plannedDate ?? this.plannedDate,
      plannedStartTime: plannedStartTime ?? this.plannedStartTime,
      plannedEndTime: plannedEndTime ?? this.plannedEndTime,
      plannedLocation: plannedLocation ?? this.plannedLocation,
      communityId: communityId ?? this.communityId,
      sessionType: sessionType ?? this.sessionType,
      activityKind: activityKind ?? this.activityKind,
      topicCodes: topicCodes ?? this.topicCodes,
      assignedWorkerIds: assignedWorkerIds ?? this.assignedWorkerIds,
      estimatedParticipants: estimatedParticipants ?? this.estimatedParticipants,
      status: status ?? this.status,
      reasonNotConducted: reasonNotConducted ?? this.reasonNotConducted,
      rescheduledToPlanId: rescheduledToPlanId ?? this.rescheduledToPlanId,
      parentCommunityPlanId: parentCommunityPlanId ?? this.parentCommunityPlanId,
      sourceApp: sourceApp ?? this.sourceApp,
    );
  }
}

/// Actual Health Promotion Session Event
@immutable
class HealthPromotionSession {
  final String id;
  final String facilityId;
  final String recordedAt;
  final String createdByWorkerId;
  final String? planId;
  /// Optional durable link if actual education occurred during a real home visit
  final String? sourceHomeVisitId;
  final String? sourceCommunityActivityId;
  final String actualDate; // YYYY-MM-DD
  final String? actualStart;
  final String? actualEnd;
  final String? communityId;
  final String? communityDisplay;
  final List<String> topicCodes;
  /// 'advocacy' | 'health_education'
  final String sessionType;
  /// Exactly 1 channel: 'group_meetings' | 'radio' | 'one_on_one' | 'drama_role_play' | 'community_information_centre' | 'video_show' | 'television' | 'social_media_digital' | 'public_address_mobile_van' | 'other'
  final String channel;
  /// Multiselect materials: 'print' | 'games' | 'audio' | 'video' | 'models' | 'other'
  final List<String> materials;
  final List<String> partnerNames;
  final VenueSpecification venue;
  final AttendanceTally attendance;
  /// 'conducted' | 'not_conducted'
  final String outcome;
  final String? reasonNotConducted;
  final String? notes;
  /// 'pending_review' | 'approved' | 'excluded'
  final String reportingEligibility;
  final String? approvalWorkerId;
  final String? approvedAt;
  final String? eventKey;

  const HealthPromotionSession({
    required this.id,
    required this.facilityId,
    required this.recordedAt,
    required this.createdByWorkerId,
    this.planId,
    this.sourceHomeVisitId,
    this.sourceCommunityActivityId,
    required this.actualDate,
    this.actualStart,
    this.actualEnd,
    this.communityId,
    this.communityDisplay,
    required this.topicCodes,
    required this.sessionType,
    required this.channel,
    this.materials = const [],
    this.partnerNames = const [],
    required this.venue,
    required this.attendance,
    this.outcome = 'conducted',
    this.reasonNotConducted,
    this.notes,
    this.reportingEligibility = 'approved',
    this.approvalWorkerId,
    this.approvedAt,
    this.eventKey,
  });

  bool get isConducted => outcome == 'conducted';
  bool get isLinkedToHomeVisit => sourceHomeVisitId != null && sourceHomeVisitId!.isNotEmpty;

  static const List<String> validChannels = [
    'group_meetings',
    'radio',
    'one_on_one',
    'drama_role_play',
    'community_information_centre',
    'video_show',
    'television',
    'social_media_digital',
    'public_address_mobile_van',
    'other',
  ];

  static const List<String> validMaterials = [
    'print',
    'games',
    'audio',
    'video',
    'models',
    'other',
  ];

  static String channelLabel(String ch) {
    switch (ch) {
      case 'group_meetings':
        return 'Group Meetings';
      case 'radio':
        return 'Radio';
      case 'one_on_one':
        return 'One On One';
      case 'drama_role_play':
        return 'Drama / Role Play';
      case 'community_information_centre':
        return 'Community Information Centre';
      case 'video_show':
        return 'Video Show';
      case 'television':
        return 'Television';
      case 'social_media_digital':
        return 'Social Media / Digital';
      case 'public_address_mobile_van':
        return 'Public Address / Mobile Van';
      case 'other':
      default:
        return 'Other';
    }
  }

  static String materialLabel(String mat) {
    switch (mat) {
      case 'print':
        return 'Print / Posters / Leaflets';
      case 'games':
        return 'Games / Quizzes';
      case 'audio':
        return 'Audio Jingles / Tapes';
      case 'video':
        return 'Video / Audio-Visual';
      case 'models':
        return 'Models / Demonstrations';
      case 'other':
      default:
        return 'Other Materials';
    }
  }

  static String venueLabel(String ven) {
    switch (ven) {
      case 'school':
        return 'School';
      case 'community_centre':
        return 'Community Centre';
      case 'outreach_cwc':
        return 'Outreach CWC';
      case 'church':
        return 'Church';
      case 'mosque':
        return 'Mosque';
      case 'home':
        return 'Home / Compound';
      case 'market':
        return 'Market';
      case 'static_cwc':
        return 'Static CWC';
      case 'opd':
        return 'OPD';
      case 'rch_anc_fp_pnc':
        return 'RCH (ANC/FP/PNC)';
      case 'other':
      default:
        return 'Other';
    }
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'facilityId': facilityId,
        'recordedAt': recordedAt,
        'createdByWorkerId': createdByWorkerId,
        if (planId != null) 'planId': planId,
        if (sourceHomeVisitId != null) 'sourceHomeVisitId': sourceHomeVisitId,
        if (sourceCommunityActivityId != null)
          'sourceCommunityActivityId': sourceCommunityActivityId,
        'actualDate': actualDate,
        if (actualStart != null) 'actualStart': actualStart,
        if (actualEnd != null) 'actualEnd': actualEnd,
        if (communityId != null) 'communityId': communityId,
        if (communityDisplay != null) 'communityDisplay': communityDisplay,
        'topicCodes': topicCodes,
        'sessionType': sessionType,
        'channel': channel,
        'materials': materials,
        'partnerNames': partnerNames,
        'venue': venue.toJson(),
        'attendance': attendance.toJson(),
        'outcome': outcome,
        if (reasonNotConducted != null)
          'reasonNotConducted': reasonNotConducted,
        if (notes != null) 'notes': notes,
        'reportingEligibility': reportingEligibility,
        if (approvalWorkerId != null) 'approvalWorkerId': approvalWorkerId,
        if (approvedAt != null) 'approvedAt': approvedAt,
        if (eventKey != null) 'eventKey': eventKey,
      };

  factory HealthPromotionSession.fromJson(Map<String, dynamic> json) =>
      HealthPromotionSession(
        id: json['id'] as String,
        facilityId: json['facilityId'] as String,
        recordedAt: json['recordedAt'] as String? ?? DateTime.now().toIso8601String(),
        createdByWorkerId: json['createdByWorkerId'] as String? ?? 'w-system',
        planId: json['planId'] as String?,
        sourceHomeVisitId: json['sourceHomeVisitId'] as String?,
        sourceCommunityActivityId: json['sourceCommunityActivityId'] as String?,
        actualDate: json['actualDate'] as String,
        actualStart: json['actualStart'] as String?,
        actualEnd: json['actualEnd'] as String?,
        communityId: json['communityId'] as String?,
        communityDisplay: json['communityDisplay'] as String?,
        topicCodes: (json['topicCodes'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
        sessionType: json['sessionType'] as String? ?? 'health_education',
        channel: json['channel'] as String? ?? 'group_meetings',
        materials: (json['materials'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
        partnerNames: (json['partnerNames'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
        venue: VenueSpecification.fromJson(
            json['venue'] as Map<String, dynamic>? ?? {'level': 'community', 'venue': 'school'}),
        attendance: AttendanceTally.fromJson(
            json['attendance'] as Map<String, dynamic>? ?? {}),
        outcome: json['outcome'] as String? ?? 'conducted',
        reasonNotConducted: json['reasonNotConducted'] as String?,
        notes: json['notes'] as String?,
        reportingEligibility: json['reportingEligibility'] as String? ?? 'approved',
        approvalWorkerId: json['approvalWorkerId'] as String?,
        approvedAt: json['approvedAt'] as String?,
        eventKey: json['eventKey'] as String?,
      );
}

/// Home Visit ↔ Health Promotion link record
@immutable
class HomeVisitPromotionLink {
  final String id;
  final String facilityId;
  final String homeVisitId;
  final String promotionSessionId;
  final bool samePhysicalActivity;
  final String? note;

  const HomeVisitPromotionLink({
    required this.id,
    required this.facilityId,
    required this.homeVisitId,
    required this.promotionSessionId,
    this.samePhysicalActivity = true,
    this.note,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'facilityId': facilityId,
        'homeVisitId': homeVisitId,
        'promotionSessionId': promotionSessionId,
        'samePhysicalActivity': samePhysicalActivity,
        if (note != null) 'note': note,
      };

  factory HomeVisitPromotionLink.fromJson(Map<String, dynamic> json) =>
      HomeVisitPromotionLink(
        id: json['id'] as String,
        facilityId: json['facilityId'] as String,
        homeVisitId: json['homeVisitId'] as String,
        promotionSessionId: json['promotionSessionId'] as String,
        samePhysicalActivity: json['samePhysicalActivity'] as bool? ?? true,
        note: json['note'] as String?,
      );
}

/// Community engagement, wellness clinic and screening outcome record
@immutable
class CommunityEngagementOutcome {
  final String id;
  final String facilityId;
  final String recordedAt;
  final String createdByWorkerId;
  final String? planId;
  final String? communityActivityId;
  final String actualDate;
  /// 'community_durbar' | 'health_committee_meeting' | 'household_visit' | 'social_group_meeting' | 'wellness_clinic' | 'community_health_screening'
  final String kind;
  /// 'conducted' | 'missed' | 'postponed' | 'cancelled'
  final String status;
  final String? reasonIfNotConducted;
  final GenderTally? participants;
  final GenderTally? newAttendance;
  final GenderTally? totalAttendance;
  final int? sessionsHeld;
  final String? notes;

  const CommunityEngagementOutcome({
    required this.id,
    required this.facilityId,
    required this.recordedAt,
    required this.createdByWorkerId,
    this.planId,
    this.communityActivityId,
    required this.actualDate,
    required this.kind,
    required this.status,
    this.reasonIfNotConducted,
    this.participants,
    this.newAttendance,
    this.totalAttendance,
    this.sessionsHeld,
    this.notes,
  });

  bool get isConducted => status == 'conducted';

  Map<String, dynamic> toJson() => {
        'id': id,
        'facilityId': facilityId,
        'recordedAt': recordedAt,
        'createdByWorkerId': createdByWorkerId,
        if (planId != null) 'planId': planId,
        if (communityActivityId != null) 'communityActivityId': communityActivityId,
        'actualDate': actualDate,
        'kind': kind,
        'status': status,
        if (reasonIfNotConducted != null)
          'reasonIfNotConducted': reasonIfNotConducted,
        if (participants != null) 'participants': participants!.toJson(),
        if (newAttendance != null) 'newAttendance': newAttendance!.toJson(),
        if (totalAttendance != null) 'totalAttendance': totalAttendance!.toJson(),
        if (sessionsHeld != null) 'sessionsHeld': sessionsHeld,
        if (notes != null) 'notes': notes,
      };

  factory CommunityEngagementOutcome.fromJson(Map<String, dynamic> json) =>
      CommunityEngagementOutcome(
        id: json['id'] as String,
        facilityId: json['facilityId'] as String,
        recordedAt: json['recordedAt'] as String? ?? DateTime.now().toIso8601String(),
        createdByWorkerId: json['createdByWorkerId'] as String? ?? 'w-system',
        planId: json['planId'] as String?,
        communityActivityId: json['communityActivityId'] as String?,
        actualDate: json['actualDate'] as String,
        kind: json['kind'] as String,
        status: json['status'] as String? ?? 'conducted',
        reasonIfNotConducted: json['reasonIfNotConducted'] as String?,
        participants: json['participants'] != null
            ? GenderTally.fromJson(json['participants'] as Map<String, dynamic>)
            : null,
        newAttendance: json['newAttendance'] != null
            ? GenderTally.fromJson(json['newAttendance'] as Map<String, dynamic>)
            : null,
        totalAttendance: json['totalAttendance'] != null
            ? GenderTally.fromJson(json['totalAttendance'] as Map<String, dynamic>)
            : null,
        sessionsHeld: (json['sessionsHeld'] as num?)?.toInt(),
        notes: json['notes'] as String?,
      );
}

/// A cell / row indicator result in the Monthly Health Promotion Projection
@immutable
class MonthlyProjectionCell {
  final String indicatorId;
  final int? value;
  /// 'calculated' | 'confirmed_zero' | 'missing' | 'not_applicable' | 'unverified_rule'
  final String state;
  final List<String> sourceEventIds;
  final String? explanation;

  const MonthlyProjectionCell({
    required this.indicatorId,
    this.value,
    required this.state,
    required this.sourceEventIds,
    this.explanation,
  });

  bool get isBlocked => state == 'unverified_rule';
  bool get isConfirmedZero => state == 'confirmed_zero';
  bool get isCalculated => state == 'calculated';

  Map<String, dynamic> toJson() => {
        'indicatorId': indicatorId,
        'value': value,
        'state': state,
        'sourceEventIds': sourceEventIds,
        if (explanation != null) 'explanation': explanation,
      };

  factory MonthlyProjectionCell.fromJson(Map<String, dynamic> json) =>
      MonthlyProjectionCell(
        indicatorId: json['indicatorId'] as String,
        value: (json['value'] as num?)?.toInt(),
        state: json['state'] as String? ?? 'confirmed_zero',
        sourceEventIds: (json['sourceEventIds'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
        explanation: json['explanation'] as String?,
      );
}

/// Monthly Health Promotion Return / Projection model (matching monthly_health_promotion_projection.schema.json)
@immutable
class MonthlyHealthPromotionProjection {
  final String facilityId;
  final String reportingMonth; // YYYY-MM
  final String sourceFormVersion;
  final Map<String, String> facilitySnapshot;
  /// 'draft' | 'needs_review' | 'approved'
  final String status;
  final List<MonthlyProjectionCell> topicRows;
  final List<MonthlyProjectionCell> summaryRows;
  final String generatedAt;
  final String? approvedAt;
  final String? approvedByWorkerId;

  const MonthlyHealthPromotionProjection({
    required this.facilityId,
    required this.reportingMonth,
    this.sourceFormVersion = 'GHS-HP-2026-v1',
    required this.facilitySnapshot,
    this.status = 'draft',
    required this.topicRows,
    required this.summaryRows,
    required this.generatedAt,
    this.approvedAt,
    this.approvedByWorkerId,
  });

  MonthlyProjectionCell? findCell(String indicatorId) {
    for (final cell in topicRows) {
      if (cell.indicatorId == indicatorId) return cell;
    }
    for (final cell in summaryRows) {
      if (cell.indicatorId == indicatorId) return cell;
    }
    return null;
  }

  Map<String, dynamic> toJson() => {
        'facilityId': facilityId,
        'reportingMonth': reportingMonth,
        'sourceFormVersion': sourceFormVersion,
        'facilitySnapshot': facilitySnapshot,
        'status': status,
        'topicRows': topicRows.map((e) => e.toJson()).toList(),
        'summaryRows': summaryRows.map((e) => e.toJson()).toList(),
        'generatedAt': generatedAt,
        if (approvedAt != null) 'approvedAt': approvedAt,
        if (approvedByWorkerId != null) 'approvedByWorkerId': approvedByWorkerId,
      };

  factory MonthlyHealthPromotionProjection.fromJson(Map<String, dynamic> json) =>
      MonthlyHealthPromotionProjection(
        facilityId: json['facilityId'] as String,
        reportingMonth: json['reportingMonth'] as String,
        sourceFormVersion: json['sourceFormVersion'] as String? ?? 'GHS-HP-2026-v1',
        facilitySnapshot: (json['facilitySnapshot'] as Map<String, dynamic>?)
                ?.map((k, v) => MapEntry(k, v.toString())) ??
            {},
        status: json['status'] as String? ?? 'draft',
        topicRows: (json['topicRows'] as List<dynamic>?)
                ?.map((e) => MonthlyProjectionCell.fromJson(e as Map<String, dynamic>))
                .toList() ??
            const [],
        summaryRows: (json['summaryRows'] as List<dynamic>?)
                ?.map((e) => MonthlyProjectionCell.fromJson(e as Map<String, dynamic>))
                .toList() ??
            const [],
        generatedAt: json['generatedAt'] as String? ?? DateTime.now().toIso8601String(),
        approvedAt: json['approvedAt'] as String?,
        approvedByWorkerId: json['approvedByWorkerId'] as String?,
      );
}

