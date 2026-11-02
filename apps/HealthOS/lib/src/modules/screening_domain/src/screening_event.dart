import 'package:health_centre_app/gs_domain_common.dart';
import 'provider_outcome.dart';
import 'screening_observation.dart';

/// Complete screening encounter record created by a provider.
class ScreeningEvent {
  final EntityId id;
  final EntityId programmeId;
  final EntityId participantKey; // MPI universal person key or temporary offline key
  final EntityId facilityId;
  final DateTime eventDate;
  final List<ScreeningObservation> observations;
  final ProviderOutcome outcome;
  final ProvenanceMetadata provenance;
  final bool isDeliveredToMyHealth;
  final String deliveryClaimCode;

  const ScreeningEvent({
    required this.id,
    required this.programmeId,
    required this.participantKey,
    required this.facilityId,
    required this.eventDate,
    required this.observations,
    required this.outcome,
    required this.provenance,
    this.isDeliveredToMyHealth = false,
    required this.deliveryClaimCode,
  });

  ScreeningEvent copyWith({
    bool? isDeliveredToMyHealth,
  }) {
    return ScreeningEvent(
      id: id,
      programmeId: programmeId,
      participantKey: participantKey,
      facilityId: facilityId,
      eventDate: eventDate,
      observations: observations,
      outcome: outcome,
      provenance: provenance,
      isDeliveredToMyHealth:
          isDeliveredToMyHealth ?? this.isDeliveredToMyHealth,
      deliveryClaimCode: deliveryClaimCode,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id.value,
        'programmeId': programmeId.value,
        'participantKey': participantKey.value,
        'facilityId': facilityId.value,
        'eventDate': eventDate.toUtc().toIso8601String(),
        'observations': observations.map((o) => o.toJson()).toList(),
        'outcome': outcome.toJson(),
        'provenance': provenance.toJson(),
        'isDeliveredToMyHealth': isDeliveredToMyHealth,
        'deliveryClaimCode': deliveryClaimCode,
      };

  factory ScreeningEvent.fromJson(Map<String, dynamic> json) {
    return ScreeningEvent(
      id: EntityId(json['id'] as String),
      programmeId: EntityId(json['programmeId'] as String),
      participantKey: EntityId(json['participantKey'] as String),
      facilityId: EntityId(json['facilityId'] as String),
      eventDate: DateTime.parse(json['eventDate'] as String).toUtc(),
      observations: (json['observations'] as List)
          .map((o) => ScreeningObservation.fromJson(o as Map<String, dynamic>))
          .toList(),
      outcome: ProviderOutcome.fromJson(json['outcome'] as Map<String, dynamic>),
      provenance: ProvenanceMetadata.fromJson(
        json['provenance'] as Map<String, dynamic>,
      ),
      isDeliveredToMyHealth: json['isDeliveredToMyHealth'] as bool? ?? false,
      deliveryClaimCode: json['deliveryClaimCode'] as String,
    );
  }
}
