import 'package:gs_mpi/gs_mpi.dart';

/// Explicit, versioned consent and data-processing grant model (Doc 06).
/// Invariants:
/// - Distinct per recipient, purpose, and subject
/// - Never bundles independent optional external research or facility uploads with local tracking
/// - No new monitoring modules added silently to an existing grant
class ConsentGrant {
  final EntityId id;
  final String subjectId;
  final String principalId;
  final String recipientType; // 'verified_facility', 'research_study', 'health_worker', 'emergency_card'
  final String recipientId;
  final String recipientName;
  final String purpose; // 'selected_home_monitoring_summary', 'research_evaluation', 'care_coordination'
  final List<String> dataCategories; // e.g. ['home_glucose', 'home_blood_pressure']
  final DateTime startDate;
  final DateTime? endDate;
  final DateTime? expiresAt;
  final String status; // 'draft_not_authorized', 'authorized', 'revoked', 'expired'
  final String legalBasis; // 'explicit_consent', 'contract_performance', 'vital_interests'
  final bool affirmativeConsentRecorded;
  final String consentTextVersion;
  final bool newModulesIncludedAutomatically;
  final DateTime createdAt;
  final DateTime? revokedAt;

  const ConsentGrant({
    required this.id,
    required this.subjectId,
    required this.principalId,
    required this.recipientType,
    required this.recipientId,
    this.recipientName = '',
    required this.purpose,
    this.dataCategories = const [],
    required this.startDate,
    this.endDate,
    this.expiresAt,
    this.status = 'draft_not_authorized',
    this.legalBasis = 'explicit_consent',
    this.affirmativeConsentRecorded = false,
    this.consentTextVersion = '1.0',
    this.newModulesIncludedAutomatically = false,
    required this.createdAt,
    this.revokedAt,
  });

  bool get isActive {
    if (status != 'authorized') return false;
    if (revokedAt != null) return false;
    if (expiresAt != null && DateTime.now().isAfter(expiresAt!)) return false;
    return true;
  }

  Map<String, dynamic> toJson() => {
    'grantId': id.value,
    'subjectId': subjectId,
    'principalId': principalId,
    'recipientType': recipientType,
    'recipientId': recipientId,
    'recipientName': recipientName,
    'purpose': purpose,
    'dataCategories': dataCategories,
    'timeRange': {
      'start': startDate.toUtc().toIso8601String().split('T').first,
      if (endDate != null) 'end': endDate!.toUtc().toIso8601String().split('T').first,
    },
    if (expiresAt != null) 'expiresAt': expiresAt!.toUtc().toIso8601String(),
    'status': status,
    'legalBasis': legalBasis,
    'affirmativeConsentRecorded': affirmativeConsentRecorded,
    'consentTextVersion': consentTextVersion,
    'newModulesIncludedAutomatically': newModulesIncludedAutomatically,
    'createdAt': createdAt.toUtc().toIso8601String(),
    if (revokedAt != null) 'revokedAt': revokedAt!.toUtc().toIso8601String(),
  };

  factory ConsentGrant.fromJson(Map<String, dynamic> json) {
    final tr = json['timeRange'] as Map<String, dynamic>? ?? {};
    final startStr = tr['start'] as String?;
    final endStr = tr['end'] as String?;
    final expStr = json['expiresAt'] as String?;
    final createdStr = json['createdAt'] as String?;
    final revStr = json['revokedAt'] as String?;

    return ConsentGrant(
      id: EntityId(json['grantId'] as String? ?? json['id'] as String? ?? EntityId.generate('GRANT').value),
      subjectId: json['subjectId'] as String? ?? 'SELF',
      principalId: json['principalId'] as String? ?? 'SELF',
      recipientType: json['recipientType'] as String? ?? 'verified_facility',
      recipientId: json['recipientId'] as String? ?? '',
      recipientName: json['recipientName'] as String? ?? '',
      purpose: json['purpose'] as String? ?? '',
      dataCategories: (json['dataCategories'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? const [],
      startDate: startStr != null ? DateTime.parse(startStr).toUtc() : DateTime.now().toUtc(),
      endDate: endStr != null ? DateTime.parse(endStr).toUtc() : null,
      expiresAt: expStr != null ? DateTime.parse(expStr).toUtc() : null,
      status: json['status'] as String? ?? 'draft_not_authorized',
      legalBasis: json['legalBasis'] as String? ?? 'explicit_consent',
      affirmativeConsentRecorded: json['affirmativeConsentRecorded'] as bool? ?? false,
      consentTextVersion: json['consentTextVersion'] as String? ?? '1.0',
      newModulesIncludedAutomatically: json['newModulesIncludedAutomatically'] as bool? ?? false,
      createdAt: createdStr != null ? DateTime.parse(createdStr).toUtc() : DateTime.now().toUtc(),
      revokedAt: revStr != null ? DateTime.parse(revStr).toUtc() : null,
    );
  }
}
