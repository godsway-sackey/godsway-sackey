import 'package:health_centre_app/gs_domain_common.dart';
import 'screening_event.dart';

/// Aggregate reporting indicators for a screening event or facility session.
class ScreeningAggregateReport {
  final EntityId facilityId;
  final EntityId programmeId;
  final DateTime generatedAt;
  final int totalScreened;
  final int totalReferred;
  final int totalDeliveredToMyHealth;
  final int abnormalFindingsCount;

  const ScreeningAggregateReport({
    required this.facilityId,
    required this.programmeId,
    required this.generatedAt,
    required this.totalScreened,
    required this.totalReferred,
    required this.totalDeliveredToMyHealth,
    required this.abnormalFindingsCount,
  });

  factory ScreeningAggregateReport.fromEvents({
    required EntityId facilityId,
    required EntityId programmeId,
    required List<ScreeningEvent> events,
    required DateTime asOf,
  }) {
    final programmeEvents = events
        .where((e) => e.facilityId == facilityId && e.programmeId == programmeId)
        .toList();

    var referred = 0;
    var delivered = 0;
    var abnormal = 0;

    for (final ev in programmeEvents) {
      if (ev.outcome.requiresReferral) referred++;
      if (ev.isDeliveredToMyHealth) delivered++;
      if (ev.observations.any((o) => o.isElevatedOrAbnormal)) abnormal++;
    }

    return ScreeningAggregateReport(
      facilityId: facilityId,
      programmeId: programmeId,
      generatedAt: asOf,
      totalScreened: programmeEvents.length,
      totalReferred: referred,
      totalDeliveredToMyHealth: delivered,
      abnormalFindingsCount: abnormal,
    );
  }
}
