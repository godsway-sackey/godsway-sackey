import 'package:health_centre_app/gs_domain_common.dart';
import 'screening_event.dart';

/// Standard payload contract delivered or queued to the patient's myHealth app.
class ScreeningDeliveryPackage {
  final EntityId eventId;
  final EntityId programmeId;
  final EntityId participantKey;
  final EntityId facilityId;
  final DateTime eventDate;
  final List<Map<String, dynamic>> observations;
  final Map<String, dynamic> outcome;
  final ProvenanceMetadata provenance;
  final String claimCode;

  const ScreeningDeliveryPackage({
    required this.eventId,
    required this.programmeId,
    required this.participantKey,
    required this.facilityId,
    required this.eventDate,
    required this.observations,
    required this.outcome,
    required this.provenance,
    required this.claimCode,
  });

  factory ScreeningDeliveryPackage.fromEvent(ScreeningEvent event) {
    return ScreeningDeliveryPackage(
      eventId: event.id,
      programmeId: event.programmeId,
      participantKey: event.participantKey,
      facilityId: event.facilityId,
      eventDate: event.eventDate,
      observations: event.observations.map((o) => o.toJson()).toList(),
      outcome: event.outcome.toJson(),
      provenance: event.provenance,
      claimCode: event.deliveryClaimCode,
    );
  }

  Map<String, dynamic> toJson() => {
        'eventId': eventId.value,
        'programmeId': programmeId.value,
        'participantKey': participantKey.value,
        'facilityId': facilityId.value,
        'eventDate': eventDate.toUtc().toIso8601String(),
        'observations': observations,
        'outcome': outcome,
        'provenance': provenance.toJson(),
        'claimCode': claimCode,
      };
}

/// Interface defining the contract by which Screening Passport sends verified results to myHealth.
abstract interface class MyHealthDeliveryContract {
  Future<Result<bool, String>> deliverOrQueueResult(
    ScreeningDeliveryPackage package,
  );
}

/// In-memory queue / mock implementation of myHealth delivery contract.
class MockMyHealthDeliveryClient implements MyHealthDeliveryContract {
  final List<ScreeningDeliveryPackage> deliveredPackages = [];
  final List<ScreeningDeliveryPackage> queuedPackages = [];
  bool isOnline = true;

  @override
  Future<Result<bool, String>> deliverOrQueueResult(
    ScreeningDeliveryPackage package,
  ) async {
    if (isOnline) {
      deliveredPackages.add(package);
      return const Success(true);
    } else {
      queuedPackages.add(package);
      return const Success(false); // Queued offline
    }
  }
}
