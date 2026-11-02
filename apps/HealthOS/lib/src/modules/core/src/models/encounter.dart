enum EncounterStatus { open, completed, referred }

class EncounterRecord {
  const EncounterRecord({
    required this.id,
    required this.facilityId,
    required this.patientId,
    required this.occurredAt,
    required this.recordedBy,
    this.presentingConcern = '',
    this.observationNote = '',
    this.clinicalData = const {},
    this.status = EncounterStatus.open,
    this.schemaVersion = '1',
  });
  final String id;
  final String facilityId;
  final String patientId;
  final DateTime occurredAt;
  final String recordedBy;
  final String presentingConcern;
  final String observationNote;
  /// Structured synthetic capture for OPD, reporting and claims adapters.
  /// Authoritative clinical event resources remain a backend concern.
  final Map<String, Object?> clinicalData;
  final EncounterStatus status;
  final String schemaVersion;
  Map<String, Object?> toJson() => {
    'id': id, 'facility_id': facilityId, 'patient_id': patientId,
    'occurred_at': occurredAt.toUtc().toIso8601String(), 'recorded_by': recordedBy,
    'presenting_concern': presentingConcern, 'observation_note': observationNote,
    'clinical_data': clinicalData, 'status': status.name, 'schema_version': schemaVersion,
  };
  factory EncounterRecord.fromJson(Map<String, dynamic> json) => EncounterRecord(
    id: json['id'] as String, facilityId: json['facility_id'] as String,
    patientId: json['patient_id'] as String,
    occurredAt: DateTime.parse(json['occurred_at'] as String),
    recordedBy: json['recorded_by'] as String,
    presentingConcern: json['presenting_concern'] as String? ?? '',
    observationNote: json['observation_note'] as String? ?? '',
    clinicalData: Map<String, Object?>.from(json['clinical_data'] as Map? ?? const {}),
    status: EncounterStatus.values.byName(json['status'] as String? ?? 'open'),
    schemaVersion: json['schema_version'] as String? ?? '1');
}
