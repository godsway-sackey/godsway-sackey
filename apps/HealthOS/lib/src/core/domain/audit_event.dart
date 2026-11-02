import 'package:meta/meta.dart';

@immutable
class AuditEvent {
  final String id;
  final DateTime timestamp;
  final String workerId;
  final String action;
  final String? entityType;
  final String? entityId;
  final String? details;

  const AuditEvent({
    required this.id,
    required this.timestamp,
    required this.workerId,
    required this.action,
    this.entityType,
    this.entityId,
    this.details,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'timestamp': timestamp.toIso8601String(),
        'workerId': workerId,
        'action': action,
        if (entityType != null) 'entityType': entityType,
        if (entityId != null) 'entityId': entityId,
        if (details != null) 'details': details,
      };

  factory AuditEvent.fromJson(Map<String, dynamic> json) => AuditEvent(
        id: json['id'] as String,
        timestamp: DateTime.tryParse(json['timestamp'] as String? ?? '') ??
            DateTime.now(),
        workerId: json['workerId'] as String,
        action: json['action'] as String,
        entityType: json['entityType'] as String?,
        entityId: json['entityId'] as String?,
        details: json['details'] as String?,
      );
}

