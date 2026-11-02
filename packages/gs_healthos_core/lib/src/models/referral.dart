enum ReferralStatus { requested, acknowledged, accepted, completed, declined }

class ReferralRecord {
  const ReferralRecord({
    required this.id,
    required this.patientId,
    required this.fromFacilityId,
    required this.toFacilityId,
    required this.reason,
    required this.createdAt,
    this.status = ReferralStatus.requested,
    this.sourceEncounterId,
  });
  final String id;
  final String patientId;
  final String fromFacilityId;
  final String toFacilityId;
  final String reason;
  final DateTime createdAt;
  final ReferralStatus status;
  final String? sourceEncounterId;

  bool canTransition(ReferralStatus next) => switch (status) {
    ReferralStatus.requested => next == ReferralStatus.acknowledged || next == ReferralStatus.declined,
    ReferralStatus.acknowledged => next == ReferralStatus.accepted || next == ReferralStatus.declined,
    ReferralStatus.accepted => next == ReferralStatus.completed,
    ReferralStatus.completed || ReferralStatus.declined => false,
  };

  ReferralRecord transition(ReferralStatus next) {
    if (!canTransition(next)) throw StateError('Invalid referral status transition');
    return ReferralRecord(
      id: id, patientId: patientId, fromFacilityId: fromFacilityId,
      toFacilityId: toFacilityId, reason: reason, createdAt: createdAt,
      sourceEncounterId: sourceEncounterId, status: next,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'patientId': patientId,
    'fromFacilityId': fromFacilityId,
    'toFacilityId': toFacilityId,
    'reason': reason,
    'createdAt': createdAt.toUtc().toIso8601String(),
    'status': status.name,
    if (sourceEncounterId != null) 'sourceEncounterId': sourceEncounterId,
  };

  factory ReferralRecord.fromJson(Map<String, dynamic> json) => ReferralRecord(
    id: json['id'] as String,
    patientId: json['patientId'] as String,
    fromFacilityId: json['fromFacilityId'] as String,
    toFacilityId: json['toFacilityId'] as String,
    reason: json['reason'] as String,
    createdAt: DateTime.parse(json['createdAt'] as String),
    status: ReferralStatus.values.byName(json['status'] as String? ?? 'requested'),
    sourceEncounterId: json['sourceEncounterId'] as String?,
  );
}
