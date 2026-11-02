import 'package:health_centre_app/gs_domain_common.dart';

/// Aggregated, non-PHI reporting dataset submitted by a facility to HealthNetwork Hub.
class ReportingPackage {
  final EntityId id;
  final EntityId facilityId;
  final EntityId networkId;
  final String reportType; // e.g. SCREENING_MONTHLY, OPD_MONTHLY, STOCK_MONTHLY
  final DateTime periodStart;
  final DateTime periodEnd;
  final Map<String, num> values;
  final DateTime submittedAt;
  final EntityId submittedByUserId;
  final ProvenanceMetadata provenance;

  const ReportingPackage({
    required this.id,
    required this.facilityId,
    required this.networkId,
    required this.reportType,
    required this.periodStart,
    required this.periodEnd,
    required this.values,
    required this.submittedAt,
    required this.submittedByUserId,
    required this.provenance,
  });

  Map<String, dynamic> toJson() => {
    'id': id.value,
    'facilityId': facilityId.value,
    'networkId': networkId.value,
    'reportType': reportType,
    'periodStart': periodStart.toUtc().toIso8601String(),
    'periodEnd': periodEnd.toUtc().toIso8601String(),
    'values': values,
    'submittedAt': submittedAt.toUtc().toIso8601String(),
    'submittedByUserId': submittedByUserId.value,
    'provenance': provenance.toJson(),
  };

  factory ReportingPackage.fromJson(Map<String, dynamic> json) {
    return ReportingPackage(
      id: EntityId(json['id'] as String),
      facilityId: EntityId(json['facilityId'] as String),
      networkId: EntityId(json['networkId'] as String),
      reportType: json['reportType'] as String,
      periodStart: DateTime.parse(json['periodStart'] as String).toUtc(),
      periodEnd: DateTime.parse(json['periodEnd'] as String).toUtc(),
      values: Map<String, num>.from(json['values'] as Map),
      submittedAt: DateTime.parse(json['submittedAt'] as String).toUtc(),
      submittedByUserId: EntityId(json['submittedByUserId'] as String),
      provenance: ProvenanceMetadata.fromJson(
        Map<String, dynamic>.from(json['provenance'] as Map),
      ),
    );
  }
}
