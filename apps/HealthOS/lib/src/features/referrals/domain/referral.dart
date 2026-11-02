import 'package:meta/meta.dart';

@immutable
class ClinicalReferral {
  final String id;
  final String encounterId;
  final String patientId;
  final String destination;
  final String reason;
  final String clinicalSummary;
  final String urgency;
  final String referringWorkerId;
  final DateTime createdAt;
  final bool patientPermissionForMyHealth;
  final String status;
  final DateTime? acknowledgedAt;
  final String? acknowledgement;
  final String? feedback;

  const ClinicalReferral({
    required this.id,
    required this.encounterId,
    required this.patientId,
    required this.destination,
    required this.reason,
    required this.clinicalSummary,
    required this.urgency,
    required this.referringWorkerId,
    required this.createdAt,
    this.patientPermissionForMyHealth = false,
    this.status = 'OPEN',
    this.acknowledgedAt,
    this.acknowledgement,
    this.feedback,
  });

  ClinicalReferral copyWith({
    String? status,
    DateTime? acknowledgedAt,
    String? acknowledgement,
    String? feedback,
  }) => ClinicalReferral(
    id: id,
    encounterId: encounterId,
    patientId: patientId,
    destination: destination,
    reason: reason,
    clinicalSummary: clinicalSummary,
    urgency: urgency,
    referringWorkerId: referringWorkerId,
    createdAt: createdAt,
    patientPermissionForMyHealth: patientPermissionForMyHealth,
    status: status ?? this.status,
    acknowledgedAt: acknowledgedAt ?? this.acknowledgedAt,
    acknowledgement: acknowledgement ?? this.acknowledgement,
    feedback: feedback ?? this.feedback,
  );
  Map<String, dynamic> toJson() => {
    'id': id,
    'encounterId': encounterId,
    'patientId': patientId,
    'destination': destination,
    'reason': reason,
    'clinicalSummary': clinicalSummary,
    'urgency': urgency,
    'referringWorkerId': referringWorkerId,
    'createdAt': createdAt.toIso8601String(),
    'patientPermissionForMyHealth': patientPermissionForMyHealth,
    'status': status,
    if (acknowledgedAt != null)
      'acknowledgedAt': acknowledgedAt!.toIso8601String(),
    if (acknowledgement != null) 'acknowledgement': acknowledgement,
    if (feedback != null) 'feedback': feedback,
  };
  factory ClinicalReferral.fromJson(Map<String, dynamic> json) =>
      ClinicalReferral(
        id: json['id'] as String,
        encounterId: json['encounterId'] as String,
        patientId: json['patientId'] as String,
        destination: json['destination'] as String,
        reason: json['reason'] as String,
        clinicalSummary: json['clinicalSummary'] as String? ?? '',
        urgency: json['urgency'] as String? ?? 'Routine',
        referringWorkerId: json['referringWorkerId'] as String,
        createdAt:
            DateTime.tryParse(json['createdAt'] as String? ?? '') ??
            DateTime.now(),
        patientPermissionForMyHealth:
            json['patientPermissionForMyHealth'] as bool? ?? false,
        status: json['status'] as String? ?? 'OPEN',
        acknowledgedAt: json['acknowledgedAt'] == null
            ? null
            : DateTime.tryParse(json['acknowledgedAt'] as String),
        acknowledgement: json['acknowledgement'] as String?,
        feedback: json['feedback'] as String?,
      );
}
