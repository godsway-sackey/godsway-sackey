import 'package:health_centre_app/gs_domain_common.dart';
import 'package:health_centre_app/gs_facility_domain.dart';
import 'package:health_centre_app/gs_screening_domain.dart';
import 'package:test/test.dart';

void main() {
  final now = DateTime.utc(2026, 9, 5, 11, 0, 0);
  final progId = const EntityId('PROG-CVD-DIAB');
  final facId = const EntityId('FAC-SCREEN-01');
  final personKey = const EntityId('PER-100');
  final screenerId = const EntityId('USER-SCREENER-1');

  final programme = ScreeningProgramme(
    id: progId,
    name: 'Adult Hypertension & Diabetes Screening',
    version: '1.0',
    targetPopulation: 'Adults 25+',
  );

  final provenance = ProvenanceMetadata(
    sourceFacilityId: facId.value,
    recordedByUserId: screenerId.value,
    recordedAt: now,
    sourceAppName: 'ScreeningPassport',
    appVersion: '1.0.0',
  );

  group('ScreeningEvent & Observations', () {
    test('models complete screening event with provider outcome', () {
      final obsBP = ScreeningObservation(
        code: '85354-9',
        display: 'Systolic / Diastolic Blood Pressure',
        value: 155,
        unit: 'mmHg',
        isElevatedOrAbnormal: true,
        timestamp: now,
      );

      final obsGlucose = ScreeningObservation(
        code: '2339-0',
        display: 'Random Blood Glucose',
        value: 8.5,
        unit: 'mmol/L',
        isElevatedOrAbnormal: true,
        timestamp: now,
      );

      final outcome = const ProviderOutcome(
        assessment: 'Stage 2 Hypertension and impaired fasting glucose finding',
        requiresReferral: true,
        referralFacilityId: const EntityId('FAC-HOSP-01'),
        referralFacilityType: FacilityType.hospital,
        referralReason:
            'Urgent physician evaluation for elevated BP and glucose',
      );

      final event = ScreeningEvent(
        id: EntityId.generate('EV'),
        programmeId: programme.id,
        participantKey: personKey,
        facilityId: facId,
        eventDate: now,
        observations: [obsBP, obsGlucose],
        outcome: outcome,
        provenance: provenance,
        deliveryClaimCode: 'CLAIM-9876-XYZ',
      );

      expect(event.observations.length, equals(2));
      expect(event.outcome.requiresReferral, isTrue);
      expect(event.outcome.referralFacilityType, equals(FacilityType.hospital));

      // JSON round-trip
      final json = event.toJson();
      final parsed = ScreeningEvent.fromJson(json);
      expect(parsed.id, equals(event.id));
      expect(parsed.observations.first.display, equals(obsBP.display));
      expect(parsed.outcome.assessment, equals(outcome.assessment));
    });
  });

  group('myHealth Delivery Contract', () {
    test('packages verified result and delivers to contract', () async {
      final deliveryClient = MockMyHealthDeliveryClient();

      final event = ScreeningEvent(
        id: const EntityId('EV-100'),
        programmeId: programme.id,
        participantKey: personKey,
        facilityId: facId,
        eventDate: now,
        observations: [
          ScreeningObservation(
            code: '85354-9',
            display: 'Blood Pressure',
            value: 120,
            unit: 'mmHg',
            timestamp: now,
          ),
        ],
        outcome: const ProviderOutcome(assessment: 'Normotensive'),
        provenance: provenance,
        deliveryClaimCode: 'CLAIM-1234',
      );

      final package = ScreeningDeliveryPackage.fromEvent(event);
      final result = await deliveryClient.deliverOrQueueResult(package);

      expect(result.isSuccess, isTrue);
      expect(deliveryClient.deliveredPackages.length, equals(1));
      expect(deliveryClient.deliveredPackages.first.eventId, equals(event.id));
    });
  });

  group('ScreeningAggregateReport', () {
    test('computes aggregate numbers correctly', () {
      final event1 = ScreeningEvent(
        id: const EntityId('EV-1'),
        programmeId: progId,
        participantKey: const EntityId('P-1'),
        facilityId: facId,
        eventDate: now,
        observations: [
          ScreeningObservation(
              code: 'BP',
              display: 'BP',
              value: 160,
              unit: 'mmHg',
              isElevatedOrAbnormal: true,
              timestamp: now),
        ],
        outcome: const ProviderOutcome(
            assessment: 'High BP', requiresReferral: true),
        provenance: provenance,
        isDeliveredToMyHealth: true,
        deliveryClaimCode: 'C-1',
      );

      final event2 = ScreeningEvent(
        id: const EntityId('EV-2'),
        programmeId: progId,
        participantKey: const EntityId('P-2'),
        facilityId: facId,
        eventDate: now,
        observations: [
          ScreeningObservation(
              code: 'BP',
              display: 'BP',
              value: 118,
              unit: 'mmHg',
              isElevatedOrAbnormal: false,
              timestamp: now),
        ],
        outcome: const ProviderOutcome(assessment: 'Normal'),
        provenance: provenance,
        isDeliveredToMyHealth: false,
        deliveryClaimCode: 'C-2',
      );

      final report = ScreeningAggregateReport.fromEvents(
        facilityId: facId,
        programmeId: progId,
        events: [event1, event2],
        asOf: now,
      );

      expect(report.totalScreened, equals(2));
      expect(report.totalReferred, equals(1));
      expect(report.totalDeliveredToMyHealth, equals(1));
      expect(report.abnormalFindingsCount, equals(1));
    });
  });
}
