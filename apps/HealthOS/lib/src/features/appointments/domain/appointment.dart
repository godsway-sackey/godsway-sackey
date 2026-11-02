class ClinicalAppointment {
  final String id;
  final String patientId;
  final String patientName;
  final DateTime scheduledAt;
  final String service;
  final String status;
  final String? notes;

  const ClinicalAppointment({
    required this.id,
    required this.patientId,
    required this.patientName,
    required this.scheduledAt,
    required this.service,
    this.status = 'SCHEDULED',
    this.notes,
  });

  ClinicalAppointment copyWith({String? status}) => ClinicalAppointment(
    id: id,
    patientId: patientId,
    patientName: patientName,
    scheduledAt: scheduledAt,
    service: service,
    status: status ?? this.status,
    notes: notes,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'patientId': patientId,
    'patientName': patientName,
    'scheduledAt': scheduledAt.toIso8601String(),
    'service': service,
    'status': status,
    'notes': notes,
  };

  factory ClinicalAppointment.fromJson(Map<String, dynamic> json) =>
      ClinicalAppointment(
        id: json['id'] as String,
        patientId: json['patientId'] as String,
        patientName: json['patientName'] as String,
        scheduledAt: DateTime.parse(json['scheduledAt'] as String),
        service: json['service'] as String,
        status: json['status'] as String? ?? 'SCHEDULED',
        notes: json['notes'] as String?,
      );
}
