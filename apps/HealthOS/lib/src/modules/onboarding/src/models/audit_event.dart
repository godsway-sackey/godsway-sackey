class AuditEvent {
  final String id;
  final DateTime timestamp;
  final String actorId;
  final String actorName;
  final String action;
  final String resource;
  final String decision;
  final String details;

  const AuditEvent({
    required this.id,
    required this.timestamp,
    required this.actorId,
    required this.actorName,
    required this.action,
    required this.resource,
    required this.decision,
    this.details = '',
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'timestamp': timestamp.toIso8601String(),
        'actorId': actorId,
        'actorName': actorName,
        'action': action,
        'resource': resource,
        'decision': decision,
        'details': details,
      };

  factory AuditEvent.fromJson(Map<String, dynamic> json) => AuditEvent(
        id: json['id'] as String? ?? '',
        timestamp: DateTime.tryParse(json['timestamp'] as String? ?? '') ??
            DateTime.now(),
        actorId: json['actorId'] as String? ?? 'system',
        actorName: json['actorName'] as String? ?? 'System',
        action: json['action'] as String? ?? '',
        resource: json['resource'] as String? ?? '',
        decision: json['decision'] as String? ?? 'allow',
        details: json['details'] as String? ?? '',
      );
}

