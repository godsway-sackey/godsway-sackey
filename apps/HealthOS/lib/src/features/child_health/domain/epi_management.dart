import 'package:meta/meta.dart';

@immutable
class EpiAnnualTargetInputs {
  final int? totalPopulation; // A
  final int? infants011AnnualTarget; // B
  final int? expectedPregnancy; // D
  final int? children1223AnnualTarget;
  final int? _children1223MonthlyTarget;
  final int? persons15PlusTarget;
  final int? plannedFixedSessionsAnnual;
  final int? plannedOutreachSessionsAnnual;
  final int? plannedSchoolSessionsAnnual;

  const EpiAnnualTargetInputs({
    this.totalPopulation,
    this.infants011AnnualTarget,
    this.expectedPregnancy,
    this.children1223AnnualTarget,
    int? children1223MonthlyTarget,
    this.persons15PlusTarget,
    this.plannedFixedSessionsAnnual,
    this.plannedOutreachSessionsAnnual,
    this.plannedSchoolSessionsAnnual,
  }) : _children1223MonthlyTarget = children1223MonthlyTarget;

  /// Monthly target rounded forward (ceil) to the nearest whole integer, e.g. 250 / 12 = 20.8333 -> 21
  int? get infants011MonthlyTarget =>
      infants011AnnualTarget == null ? null : (infants011AnnualTarget! / 12.0).ceil();

  /// Monthly target rounded forward (ceil) to the nearest whole integer, e.g. 20.8333 -> 21
  int? get expectedPregnancyMonthlyTarget =>
      expectedPregnancy == null ? null : (expectedPregnancy! / 12.0).ceil();

  /// Monthly target rounded forward (ceil) to the nearest whole integer, e.g. 20.8333 -> 21
  int? get children1223MonthlyTarget =>
      _children1223MonthlyTarget ??
      (children1223AnnualTarget == null ? null : (children1223AnnualTarget! / 12.0).ceil());

  /// Monthly planned Fixed vaccination sessions = Annual / 12 (rounded forward)
  int? get plannedFixedSessionsMonthly =>
      plannedFixedSessionsAnnual == null
          ? null
          : (plannedFixedSessionsAnnual! / 12.0).ceil();

  /// Monthly planned Outreach vaccination sessions = Annual / 12 (rounded forward)
  int? get plannedOutreachSessionsMonthly =>
      plannedOutreachSessionsAnnual == null
          ? null
          : (plannedOutreachSessionsAnnual! / 12.0).ceil();

  /// Monthly planned School vaccination sessions = Annual / 12 (rounded forward)
  int? get plannedSchoolSessionsMonthly =>
      plannedSchoolSessionsAnnual == null
          ? null
          : (plannedSchoolSessionsAnnual! / 12.0).ceil();

  Map<String, dynamic> toJson() => {
    'total_population': totalPopulation,
    'infants_0_11_annual_target': infants011AnnualTarget,
    'infants_0_11_monthly_target': infants011MonthlyTarget,
    'expected_pregnancy': expectedPregnancy,
    'expected_pregnancy_monthly_target': expectedPregnancyMonthlyTarget,
    'children_12_23_annual_target': children1223AnnualTarget,
    'children_12_23_monthly_target': children1223MonthlyTarget,
    'persons_15_plus_target': persons15PlusTarget,
    'planned_fixed_sessions_annual': plannedFixedSessionsAnnual,
    'planned_fixed_sessions_monthly': plannedFixedSessionsMonthly,
    'planned_outreach_sessions_annual': plannedOutreachSessionsAnnual,
    'planned_outreach_sessions_monthly': plannedOutreachSessionsMonthly,
    'planned_school_sessions_annual': plannedSchoolSessionsAnnual,
    'planned_school_sessions_monthly': plannedSchoolSessionsMonthly,
  };
  factory EpiAnnualTargetInputs.fromJson(Map<String, dynamic> json) =>
      EpiAnnualTargetInputs(
        totalPopulation: json['total_population'] as int?,
        infants011AnnualTarget: json['infants_0_11_annual_target'] as int?,
        expectedPregnancy: json['expected_pregnancy'] as int?,
        children1223AnnualTarget: json['children_12_23_annual_target'] as int?,
        children1223MonthlyTarget:
            json['children_12_23_monthly_target'] as int?,
        persons15PlusTarget: json['persons_15_plus_target'] as int?,
        plannedFixedSessionsAnnual:
            json['planned_fixed_sessions_annual'] as int?,
        plannedOutreachSessionsAnnual:
            json['planned_outreach_sessions_annual'] as int?,
        plannedSchoolSessionsAnnual:
            json['planned_school_sessions_annual'] as int?,
      );
}

@immutable
class EpiAnnualTargets {
  final String id;
  final String facilityId;
  final int targetYear;
  final String version;
  final String status; // draft | approved | superseded
  final String sourceAgency;
  final String allocationReference;
  final DateTime effectiveFrom;
  final DateTime? effectiveTo;
  final String enteredByWorkerId;
  final DateTime enteredAt;
  final String? approvedByWorkerId;
  final DateTime? approvedAt;
  final EpiAnnualTargetInputs inputs;
  final String? notes;
  const EpiAnnualTargets({
    required this.id,
    required this.facilityId,
    required this.targetYear,
    required this.version,
    this.status = 'draft',
    required this.sourceAgency,
    required this.allocationReference,
    required this.effectiveFrom,
    this.effectiveTo,
    required this.enteredByWorkerId,
    required this.enteredAt,
    this.approvedByWorkerId,
    this.approvedAt,
    required this.inputs,
    this.notes,
  });
  bool get isApproved => status == 'approved';
  EpiAnnualTargets copyWith({
    String? status,
    DateTime? effectiveTo,
    String? approvedByWorkerId,
    DateTime? approvedAt,
  }) => EpiAnnualTargets(
    id: id,
    facilityId: facilityId,
    targetYear: targetYear,
    version: version,
    status: status ?? this.status,
    sourceAgency: sourceAgency,
    allocationReference: allocationReference,
    effectiveFrom: effectiveFrom,
    effectiveTo: effectiveTo ?? this.effectiveTo,
    enteredByWorkerId: enteredByWorkerId,
    enteredAt: enteredAt,
    approvedByWorkerId: approvedByWorkerId ?? this.approvedByWorkerId,
    approvedAt: approvedAt ?? this.approvedAt,
    inputs: inputs,
    notes: notes,
  );
  Map<String, dynamic> toJson() => {
    'id': id,
    'facilityId': facilityId,
    'targetYear': targetYear,
    'version': version,
    'status': status,
    'sourceAgency': sourceAgency,
    'allocationEvidenceId': allocationReference,
    'effectiveFrom': effectiveFrom.toIso8601String(),
    'effectiveTo': effectiveTo?.toIso8601String(),
    'enteredByWorkerId': enteredByWorkerId,
    'enteredAt': enteredAt.toIso8601String(),
    'approvedByWorkerId': approvedByWorkerId,
    'approvedAt': approvedAt?.toIso8601String(),
    'inputs': inputs.toJson(),
    'notes': notes,
  };
  factory EpiAnnualTargets.fromJson(Map<String, dynamic> json) =>
      EpiAnnualTargets(
        id: json['id'] as String,
        facilityId: json['facilityId'] as String,
        targetYear: json['targetYear'] as int,
        version: json['version'] as String,
        status: json['status'] as String? ?? 'draft',
        sourceAgency: json['sourceAgency'] as String,
        allocationReference: json['allocationEvidenceId'] as String,
        effectiveFrom: DateTime.parse(json['effectiveFrom'] as String),
        effectiveTo: json['effectiveTo'] == null
            ? null
            : DateTime.tryParse(json['effectiveTo'] as String),
        enteredByWorkerId: json['enteredByWorkerId'] as String,
        enteredAt: DateTime.parse(json['enteredAt'] as String),
        approvedByWorkerId: json['approvedByWorkerId'] as String?,
        approvedAt: json['approvedAt'] == null
            ? null
            : DateTime.tryParse(json['approvedAt'] as String),
        inputs: EpiAnnualTargetInputs.fromJson(
          Map<String, dynamic>.from(json['inputs'] as Map),
        ),
        notes: json['notes'] as String?,
      );
}

@immutable
class EpiReschedule {
  final String previousDate;
  final String newDate;
  final DateTime changedAt;
  final String workerId;
  final String reason;
  const EpiReschedule({
    required this.previousDate,
    required this.newDate,
    required this.changedAt,
    required this.workerId,
    required this.reason,
  });
  Map<String, dynamic> toJson() => {
    'previousDate': previousDate,
    'newDate': newDate,
    'changedAt': changedAt.toIso8601String(),
    'workerId': workerId,
    'reason': reason,
  };
  factory EpiReschedule.fromJson(Map<String, dynamic> json) => EpiReschedule(
    previousDate: json['previousDate'] as String,
    newDate: json['newDate'] as String,
    changedAt: DateTime.parse(json['changedAt'] as String),
    workerId: json['workerId'] as String,
    reason: json['reason'] as String,
  );
}

@immutable
class EpiSessionPlan {
  final String id;
  final String facilityId;
  final String sessionType; // fixed | outreach | school
  final String originalPlannedDate;
  final String plannedDate;
  final String locationLabel;
  final List<String> assignedWorkerIds;
  final String? linkedCommunityPlanId;
  final String status;
  final String? reasonCode;
  final String? reasonDetails;
  final List<EpiReschedule> rescheduleHistory;
  final String createdByWorkerId;
  final DateTime createdAt;
  final String? completedSessionEventId;
  const EpiSessionPlan({
    required this.id,
    required this.facilityId,
    required this.sessionType,
    required this.originalPlannedDate,
    required this.plannedDate,
    required this.locationLabel,
    this.assignedWorkerIds = const [],
    this.linkedCommunityPlanId,
    this.status = 'planned',
    this.reasonCode,
    this.reasonDetails,
    this.rescheduleHistory = const [],
    required this.createdByWorkerId,
    required this.createdAt,
    this.completedSessionEventId,
  });
  EpiSessionPlan copyWith({
    String? plannedDate,
    String? status,
    String? reasonCode,
    String? reasonDetails,
    List<EpiReschedule>? rescheduleHistory,
    String? completedSessionEventId,
  }) => EpiSessionPlan(
    id: id,
    facilityId: facilityId,
    sessionType: sessionType,
    originalPlannedDate: originalPlannedDate,
    plannedDate: plannedDate ?? this.plannedDate,
    locationLabel: locationLabel,
    assignedWorkerIds: assignedWorkerIds,
    linkedCommunityPlanId: linkedCommunityPlanId,
    status: status ?? this.status,
    reasonCode: reasonCode ?? this.reasonCode,
    reasonDetails: reasonDetails ?? this.reasonDetails,
    rescheduleHistory: rescheduleHistory ?? this.rescheduleHistory,
    createdByWorkerId: createdByWorkerId,
    createdAt: createdAt,
    completedSessionEventId:
        completedSessionEventId ?? this.completedSessionEventId,
  );
  Map<String, dynamic> toJson() => {
    'sessionId': id,
    'facilityId': facilityId,
    'sessionType': sessionType,
    'originalPlannedDate': originalPlannedDate,
    'plannedDate': plannedDate,
    'locationLabel': locationLabel,
    'assignedWorkerIds': assignedWorkerIds,
    'linkedCommunityPlanId': linkedCommunityPlanId,
    'status': status,
    'reasonCode': reasonCode,
    'reasonDetails': reasonDetails,
    'rescheduleHistory': rescheduleHistory.map((e) => e.toJson()).toList(),
    'createdByWorkerId': createdByWorkerId,
    'createdAt': createdAt.toIso8601String(),
    'completedSessionEventId': completedSessionEventId,
  };
  factory EpiSessionPlan.fromJson(Map<String, dynamic> json) => EpiSessionPlan(
    id: json['sessionId'] as String,
    facilityId: json['facilityId'] as String,
    sessionType: json['sessionType'] as String,
    originalPlannedDate: json['originalPlannedDate'] as String,
    plannedDate: json['plannedDate'] as String,
    locationLabel: json['locationLabel'] as String? ?? '',
    assignedWorkerIds: (json['assignedWorkerIds'] as List? ?? [])
        .cast<String>(),
    linkedCommunityPlanId: json['linkedCommunityPlanId'] as String?,
    status: json['status'] as String? ?? 'planned',
    reasonCode: json['reasonCode'] as String?,
    reasonDetails: json['reasonDetails'] as String?,
    rescheduleHistory: (json['rescheduleHistory'] as List? ?? [])
        .map((e) => EpiReschedule.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList(),
    createdByWorkerId: json['createdByWorkerId'] as String,
    createdAt: DateTime.parse(json['createdAt'] as String),
    completedSessionEventId: json['completedSessionEventId'] as String?,
  );
}

@immutable
class EpiSessionExecution {
  final String id;
  final String facilityId;
  final String? plannedSessionId;
  final String sessionType;
  final String actualDate;
  final String status;
  final bool clinicalServiceConfirmed;
  final List<String> vaccinationEventIds;
  final String reportCountStatus;
  final String reportingRuleVersion;
  final String verifiedByWorkerId;
  final DateTime verifiedAt;
  const EpiSessionExecution({
    required this.id,
    required this.facilityId,
    this.plannedSessionId,
    required this.sessionType,
    required this.actualDate,
    required this.status,
    required this.clinicalServiceConfirmed,
    this.vaccinationEventIds = const [],
    required this.reportCountStatus,
    this.reportingRuleVersion = 'ghs-epi-source-bundle-v1.1',
    required this.verifiedByWorkerId,
    required this.verifiedAt,
  });
  bool get isVerifiedConducted =>
      reportCountStatus == 'verified_conducted' &&
      clinicalServiceConfirmed &&
      (status == 'conducted' || status == 'partially_conducted');
  Map<String, dynamic> toJson() => {
    'executionId': id,
    'facilityId': facilityId,
    'plannedSessionId': plannedSessionId,
    'sessionType': sessionType,
    'actualDate': actualDate,
    'status': status,
    'clinicalServiceConfirmed': clinicalServiceConfirmed,
    'vaccinationEventIds': vaccinationEventIds,
    'reportCountStatus': reportCountStatus,
    'reportingRuleVersion': reportingRuleVersion,
    'verifiedByWorkerId': verifiedByWorkerId,
    'verifiedAt': verifiedAt.toIso8601String(),
  };
  factory EpiSessionExecution.fromJson(Map<String, dynamic> json) =>
      EpiSessionExecution(
        id: json['executionId'] as String,
        facilityId: json['facilityId'] as String,
        plannedSessionId: json['plannedSessionId'] as String?,
        sessionType: json['sessionType'] as String,
        actualDate: json['actualDate'] as String,
        status: json['status'] as String,
        clinicalServiceConfirmed:
            json['clinicalServiceConfirmed'] as bool? ?? false,
        vaccinationEventIds: (json['vaccinationEventIds'] as List? ?? [])
            .cast<String>(),
        reportCountStatus: json['reportCountStatus'] as String,
        reportingRuleVersion:
            json['reportingRuleVersion'] as String? ??
            'ghs-epi-source-bundle-v1.1',
        verifiedByWorkerId: json['verifiedByWorkerId'] as String,
        verifiedAt: DateTime.parse(json['verifiedAt'] as String),
      );
}

class EpiSessionCounts {
  final int planned, conducted, unreconciled, missed, rescheduled;
  const EpiSessionCounts({
    this.planned = 0,
    this.conducted = 0,
    this.unreconciled = 0,
    this.missed = 0,
    this.rescheduled = 0,
  });
}

abstract final class EpiReportEngine {
  static EpiAnnualTargets? allocationFor(
    List<EpiAnnualTargets> targets,
    String facilityId,
    DateTime month,
  ) {
    if (targets.isEmpty) return null;
    final eligible =
        targets
            .where(
              (t) =>
                  t.facilityId == facilityId &&
                  t.targetYear == month.year &&
                  t.isApproved &&
                  !t.effectiveFrom.isAfter(month) &&
                  (t.effectiveTo == null || !t.effectiveTo!.isBefore(month)),
            )
            .toList()
          ..sort((a, b) => b.effectiveFrom.compareTo(a.effectiveFrom));
    if (eligible.isNotEmpty) return eligible.first;

    final byYearApproved =
        targets
            .where((t) => t.targetYear == month.year && t.isApproved)
            .toList()
          ..sort((a, b) => b.effectiveFrom.compareTo(a.effectiveFrom));
    if (byYearApproved.isNotEmpty) return byYearApproved.first;

    final byYearAny =
        targets.where((t) => t.targetYear == month.year).toList()
          ..sort((a, b) => b.effectiveFrom.compareTo(a.effectiveFrom));
    if (byYearAny.isNotEmpty) return byYearAny.first;

    final anyApproved = targets.where((t) => t.isApproved).toList()
      ..sort((a, b) => b.effectiveFrom.compareTo(a.effectiveFrom));
    return anyApproved.firstOrNull ?? targets.first;
  }

  static EpiSessionCounts countsFor(
    String type,
    DateTime month,
    List<EpiSessionPlan> plans,
    List<EpiSessionExecution> executions,
    DateTime now,
  ) {
    final key = '${month.year}-${month.month.toString().padLeft(2, '0')}';
    final planned = plans
        .where((p) => p.sessionType == type && p.plannedDate.startsWith(key))
        .toList();
    final completedPlanIds = executions
        .where(
          (e) =>
              e.sessionType == type &&
              e.actualDate.startsWith(key) &&
              e.isVerifiedConducted,
        )
        .map((e) => e.plannedSessionId ?? e.id)
        .toSet();
    return EpiSessionCounts(
      planned: planned.length,
      conducted: completedPlanIds.length,
      unreconciled: planned
          .where(
            (p) =>
                DateTime.tryParse(p.plannedDate)?.isBefore(now) == true &&
                !completedPlanIds.contains(p.id) &&
                !['completed', 'missed', 'cancelled'].contains(p.status),
          )
          .length,
      missed: planned.where((p) => p.status == 'missed').length,
      rescheduled: planned.where((p) => p.status == 'rescheduled').length,
    );
  }
}
