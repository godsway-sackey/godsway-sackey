/// Offline-first event envelope. Sync/server signature, authorisation and consent
/// must be verified at the shared backend; this DTO grants no access by itself.
class HealthOsEvent {
  const HealthOsEvent({
    required this.eventId,
    required this.eventType,
    required this.facilityId,
    required this.occurredAt,
    required this.recordedAt,
    required this.schemaVersion,
    required this.payload,
    this.patientId,
    this.sourceSystem = 'healthcentre-flutter',
  });
  final String eventId;
  final String eventType;
  final String facilityId;
  final String? patientId;
  final DateTime occurredAt;
  final DateTime recordedAt;
  final String schemaVersion;
  final String sourceSystem;
  final Map<String, Object?> payload;

  Map<String, Object?> toJson() => {
    'event_id': eventId,
    'event_type': eventType,
    'facility_id': facilityId,
    'patient_id': patientId,
    'occurred_at': occurredAt.toUtc().toIso8601String(),
    'recorded_at': recordedAt.toUtc().toIso8601String(),
    'schema_version': schemaVersion,
    'source_system': sourceSystem,
    'payload': payload,
  };
}
