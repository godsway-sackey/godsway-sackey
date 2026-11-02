import 'package:meta/meta.dart';

enum ServiceEventType {
  opdEncounter('OPD_ENCOUNTER'),
  ancVisit('ANC_VISIT'),
  delivery('DELIVERY'),
  pncVisit('PNC_VISIT'),
  cwcVisit('CWC_VISIT'),
  vaccination('VACCINATION'),
  familyPlanning('FAMILY_PLANNING'),
  tbScreening('TB_SCREENING'),
  htcTest('HTC_TEST'),
  syphilisTest('SYPHILIS_TEST'),
  homeVisit('HOME_VISIT'),
  healthPromotion('HEALTH_PROMOTION'),
  dispensing('DISPENSING');

  final String code;
  const ServiceEventType(this.code);

  static ServiceEventType fromCode(String code) {
    return ServiceEventType.values.firstWhere(
      (e) => e.code == code,
      orElse: () => ServiceEventType.opdEncounter,
    );
  }
}

@immutable
class ServiceEvent {
  final String id;
  final ServiceEventType eventType;
  final String patientId;
  final String workerId;
  final DateTime eventDate;
  final Map<String, dynamic> payload;
  final String? externalReference;

  const ServiceEvent({
    required this.id,
    required this.eventType,
    required this.patientId,
    required this.workerId,
    required this.eventDate,
    required this.payload,
    this.externalReference,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'eventType': eventType.code,
        'patientId': patientId,
        'workerId': workerId,
        'eventDate': eventDate.toIso8601String(),
        'payload': payload,
        if (externalReference != null) 'externalReference': externalReference,
      };

  factory ServiceEvent.fromJson(Map<String, dynamic> json) => ServiceEvent(
        id: json['id'] as String,
        eventType: ServiceEventType.fromCode(json['eventType'] as String? ?? ''),
        patientId: json['patientId'] as String,
        workerId: json['workerId'] as String,
        eventDate: DateTime.tryParse(json['eventDate'] as String? ?? '') ??
            DateTime.now(),
        payload: Map<String, dynamic>.from(json['payload'] as Map? ?? {}),
        externalReference: json['externalReference'] as String?,
      );
}

