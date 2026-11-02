import '../models/health_promotion_models.dart';
import 'source_catalog.dart';

/// Calculation and projection engine for GHS Monthly Health Promotion Return
class MonthlyHealthPromotionEngine {
  /// Compiles a MonthlyHealthPromotionProjection from actual conducted sessions and plans
  static MonthlyHealthPromotionProjection compile({
    required String facilityId,
    required String reportingMonth, // YYYY-MM
    required Map<String, String> facilitySnapshot,
    required List<HealthPromotionSession> sessions,
    required List<HealthPromotionPlan> plans,
    List<CommunityEngagementOutcome> engagementOutcomes = const [],
    String? approvedByWorkerId,
  }) {
    // 1. Filter sessions for the target reporting month and facility
    final eligibleSessions = sessions.where((s) {
      if (s.facilityId != facilityId) return false;
      if (!s.actualDate.startsWith(reportingMonth)) return false;
      if (s.outcome != 'conducted') return false;
      if (s.reportingEligibility == 'excluded') return false;
      return true;
    }).toList();

    // 2. Filter plans for the target reporting month and facility
    final eligiblePlans = plans.where((p) {
      if (p.facilityId != facilityId) return false;
      return p.plannedDate.startsWith(reportingMonth);
    }).toList();

    // 3. Filter engagement outcomes for the target month and facility
    final eligibleEngagements = engagementOutcomes.where((e) {
      if (e.facilityId != facilityId) return false;
      return e.actualDate.startsWith(reportingMonth);
    }).toList();

    final topicRows = <MonthlyProjectionCell>[];
    final summaryRows = <MonthlyProjectionCell>[];

    // --- Page 1: Topic Matrix ---
    // Iterate through all catalog topics
    for (final topic in HealthPromotionSourceCatalog.topics) {
      final code = topic.registerCode;
      final isBlocked = HealthPromotionSourceCatalog.isBlockedForReporting(code);
      final discrepancyExplanation =
          HealthPromotionSourceCatalog.getDiscrepancyExplanation(code);

      // Find sessions that touched this topic
      final matchingSessions = eligibleSessions
          .where((s) => s.topicCodes.contains(code))
          .toList();
      final eventIds = matchingSessions.map((s) => s.id).toList();

      final dimensions = [
        'sessions_advocacy',
        'sessions_education',
        'audience_pregnant_women',
        'audience_nursing_mothers',
        'audience_persons_with_disability',
        'audience_opinion_leaders',
        'audience_others',
        'age_5_9_male',
        'age_5_9_female',
        'age_10_19_male',
        'age_10_19_female',
        'age_20_59_male',
        'age_20_59_female',
        'age_60_plus_male',
        'age_60_plus_female',
      ];

      for (final dim in dimensions) {
        final indicatorId = 'HP.$code.$dim';

        if (isBlocked) {
          // Blocking discrepancy: preserve unverified status and explanation
          topicRows.add(MonthlyProjectionCell(
            indicatorId: indicatorId,
            value: null,
            state: 'unverified_rule',
            sourceEventIds: eventIds.isNotEmpty ? eventIds : ['catalog.$code'],
            explanation: discrepancyExplanation,
          ));
          continue;
        }

        // Calculate value
        int val = 0;
        switch (dim) {
          case 'sessions_advocacy':
            val = matchingSessions
                .where((s) => s.sessionType == 'advocacy')
                .length;
            break;
          case 'sessions_education':
            val = matchingSessions
                .where((s) => s.sessionType == 'health_education')
                .length;
            break;
          case 'audience_pregnant_women':
            val = matchingSessions.fold(0, (acc, s) => acc + s.attendance.pregnantWomen);
            break;
          case 'audience_nursing_mothers':
            val = matchingSessions.fold(0, (acc, s) => acc + s.attendance.nursingMothers);
            break;
          case 'audience_persons_with_disability':
            val = matchingSessions.fold(
                0, (acc, s) => acc + s.attendance.personsWithDisability.total);
            break;
          case 'audience_opinion_leaders':
            val = matchingSessions.fold(
                0, (acc, s) => acc + s.attendance.opinionLeaders.total);
            break;
          case 'audience_others':
            val = matchingSessions.fold(
                0, (acc, s) => acc + s.attendance.others.total);
            break;
          case 'age_5_9_male':
            val = matchingSessions.fold(
                0, (acc, s) => acc + s.attendance.children5To9.male);
            break;
          case 'age_5_9_female':
            val = matchingSessions.fold(
                0, (acc, s) => acc + s.attendance.children5To9.female);
            break;
          case 'age_10_19_male':
            val = matchingSessions.fold(
                0, (acc, s) => acc + s.attendance.adolescents10To19.male);
            break;
          case 'age_10_19_female':
            val = matchingSessions.fold(
                0, (acc, s) => acc + s.attendance.adolescents10To19.female);
            break;
          case 'age_20_59_male':
            val = matchingSessions.fold(
                0, (acc, s) => acc + s.attendance.adults20To59.male);
            break;
          case 'age_20_59_female':
            val = matchingSessions.fold(
                0, (acc, s) => acc + s.attendance.adults20To59.female);
            break;
          case 'age_60_plus_male':
            val = matchingSessions.fold(
                0, (acc, s) => acc + s.attendance.aged60Plus.male);
            break;
          case 'age_60_plus_female':
            val = matchingSessions.fold(
                0, (acc, s) => acc + s.attendance.aged60Plus.female);
            break;
        }

        topicRows.add(MonthlyProjectionCell(
          indicatorId: indicatorId,
          value: val,
          state: val > 0 ? 'calculated' : 'confirmed_zero',
          sourceEventIds: eventIds.isNotEmpty ? eventIds : ['facility.$facilityId'],
        ));
      }
    }

    // --- Page 2: Summary Tables ---
    // 1. Communication Channels
    for (final ch in HealthPromotionSession.validChannels) {
      final chSessions =
          eligibleSessions.where((s) => s.channel == ch).toList();
      summaryRows.add(MonthlyProjectionCell(
        indicatorId: 'HP.summary.channel.$ch',
        value: chSessions.length,
        state: chSessions.isNotEmpty ? 'calculated' : 'confirmed_zero',
        sourceEventIds: chSessions.map((s) => s.id).toList().isNotEmpty
            ? chSessions.map((s) => s.id).toList()
            : ['channel.$ch'],
      ));
    }

    // 2. Venues - Community
    for (final v in VenueSpecification.communityVenues) {
      final vSessions = eligibleSessions
          .where((s) => s.venue.level == 'community' && s.venue.venue == v)
          .toList();
      summaryRows.add(MonthlyProjectionCell(
        indicatorId: 'HP.summary.venue_community.$v',
        value: vSessions.length,
        state: vSessions.isNotEmpty ? 'calculated' : 'confirmed_zero',
        sourceEventIds: vSessions.map((s) => s.id).toList().isNotEmpty
            ? vSessions.map((s) => s.id).toList()
            : ['venue_community.$v'],
      ));
    }

    // 3. Venues - Facility
    for (final v in VenueSpecification.facilityVenues) {
      final vSessions = eligibleSessions
          .where((s) => s.venue.level == 'health_facility' && s.venue.venue == v)
          .toList();
      summaryRows.add(MonthlyProjectionCell(
        indicatorId: 'HP.summary.venue_facility.$v',
        value: vSessions.length,
        state: vSessions.isNotEmpty ? 'calculated' : 'confirmed_zero',
        sourceEventIds: vSessions.map((s) => s.id).toList().isNotEmpty
            ? vSessions.map((s) => s.id).toList()
            : ['venue_facility.$v'],
      ));
    }

    // 4. SBC Materials (print, audio, audiovisual, models, other)
    final matMap = {
      'print': eligibleSessions.where((s) => s.materials.contains('print')).toList(),
      'audio': eligibleSessions.where((s) => s.materials.contains('audio')).toList(),
      'audiovisual': eligibleSessions.where((s) => s.materials.contains('video')).toList(),
      'models': eligibleSessions.where((s) => s.materials.contains('models')).toList(),
      'other': eligibleSessions.where((s) => s.materials.contains('games') || s.materials.contains('other')).toList(),
    };
    matMap.forEach((matKey, matched) {
      summaryRows.add(MonthlyProjectionCell(
        indicatorId: 'HP.summary.materials.$matKey',
        value: matched.length,
        state: matched.isNotEmpty ? 'calculated' : 'confirmed_zero',
        sourceEventIds: matched.map((s) => s.id).toList().isNotEmpty
            ? matched.map((s) => s.id).toList()
            : ['material.$matKey'],
      ));
    });

    // 5. Type of Sessions Held
    final advSessions =
        eligibleSessions.where((s) => s.sessionType == 'advocacy').toList();
    final eduSessions = eligibleSessions
        .where((s) => s.sessionType == 'health_education')
        .toList();
    summaryRows.add(MonthlyProjectionCell(
      indicatorId: 'HP.summary.session_types.advocacy',
      value: advSessions.length,
      state: advSessions.isNotEmpty ? 'calculated' : 'confirmed_zero',
      sourceEventIds: advSessions.map((s) => s.id).toList().isNotEmpty
          ? advSessions.map((s) => s.id).toList()
          : ['session_types.advocacy'],
    ));
    summaryRows.add(MonthlyProjectionCell(
      indicatorId: 'HP.summary.session_types.education',
      value: eduSessions.length,
      state: eduSessions.isNotEmpty ? 'calculated' : 'confirmed_zero',
      sourceEventIds: eduSessions.map((s) => s.id).toList().isNotEmpty
          ? eduSessions.map((s) => s.id).toList()
          : ['session_types.education'],
    ));

    // 6. Community Engagement (Community Durbar, Health Committee Meeting, Household Visit, Social Group Meeting)
    final engagementKinds = [
      'community_durbar',
      'health_committee_meeting',
      'household_visit',
      'social_group_meeting',
    ];
    for (final kind in engagementKinds) {
      // Planned count from planned activities
      final kindPlans = eligiblePlans.where((p) => p.activityKind == kind).toList();
      summaryRows.add(MonthlyProjectionCell(
        indicatorId: 'HP.summary.community_engagement.$kind.planned',
        value: kindPlans.length,
        state: kindPlans.isNotEmpty ? 'calculated' : 'confirmed_zero',
        sourceEventIds: kindPlans.map((p) => p.id).toList().isNotEmpty
            ? kindPlans.map((p) => p.id).toList()
            : ['engagement_plan.$kind'],
      ));

      // Conducted count from engagement outcomes or sessions
      final conductedEngagements = eligibleEngagements
          .where((e) => e.kind == kind && e.status == 'conducted')
          .toList();
      summaryRows.add(MonthlyProjectionCell(
        indicatorId: 'HP.summary.community_engagement.$kind.conducted',
        value: conductedEngagements.length,
        state: conductedEngagements.isNotEmpty ? 'calculated' : 'confirmed_zero',
        sourceEventIds: conductedEngagements.map((e) => e.id).toList().isNotEmpty
            ? conductedEngagements.map((e) => e.id).toList()
            : ['engagement_conducted.$kind'],
      ));
    }

    // 7. Wellness Clinic
    final wellnessEngagements = eligibleEngagements
        .where((e) => e.kind == 'wellness_clinic' && e.status == 'conducted')
        .toList();
    final newMale = wellnessEngagements.fold(0, (acc, e) => acc + (e.newAttendance?.male ?? 0));
    final newFemale = wellnessEngagements.fold(0, (acc, e) => acc + (e.newAttendance?.female ?? 0));
    final totMale = wellnessEngagements.fold(0, (acc, e) => acc + (e.totalAttendance?.male ?? 0));
    final totFemale = wellnessEngagements.fold(0, (acc, e) => acc + (e.totalAttendance?.female ?? 0));
    summaryRows.add(MonthlyProjectionCell(
      indicatorId: 'HP.summary.wellness_clinic.new_attendance_male',
      value: newMale,
      state: newMale > 0 ? 'calculated' : 'confirmed_zero',
      sourceEventIds: wellnessEngagements.map((e) => e.id).toList().isNotEmpty
          ? wellnessEngagements.map((e) => e.id).toList()
          : ['wellness.new_male'],
    ));
    summaryRows.add(MonthlyProjectionCell(
      indicatorId: 'HP.summary.wellness_clinic.new_attendance_female',
      value: newFemale,
      state: newFemale > 0 ? 'calculated' : 'confirmed_zero',
      sourceEventIds: wellnessEngagements.map((e) => e.id).toList().isNotEmpty
          ? wellnessEngagements.map((e) => e.id).toList()
          : ['wellness.new_female'],
    ));
    summaryRows.add(MonthlyProjectionCell(
      indicatorId: 'HP.summary.wellness_clinic.total_attendance_male',
      value: totMale,
      state: totMale > 0 ? 'calculated' : 'confirmed_zero',
      sourceEventIds: wellnessEngagements.map((e) => e.id).toList().isNotEmpty
          ? wellnessEngagements.map((e) => e.id).toList()
          : ['wellness.tot_male'],
    ));
    summaryRows.add(MonthlyProjectionCell(
      indicatorId: 'HP.summary.wellness_clinic.total_attendance_female',
      value: totFemale,
      state: totFemale > 0 ? 'calculated' : 'confirmed_zero',
      sourceEventIds: wellnessEngagements.map((e) => e.id).toList().isNotEmpty
          ? wellnessEngagements.map((e) => e.id).toList()
          : ['wellness.tot_female'],
    ));

    // 8. Community Health Screening
    final screenEngagements = eligibleEngagements
        .where((e) => e.kind == 'community_health_screening' && e.status == 'conducted')
        .toList();
    final screenActs = screenEngagements.length;
    final screenMale = screenEngagements.fold(0, (acc, e) => acc + (e.participants?.male ?? 0));
    final screenFemale = screenEngagements.fold(0, (acc, e) => acc + (e.participants?.female ?? 0));
    summaryRows.add(MonthlyProjectionCell(
      indicatorId: 'HP.summary.community_screening.number_activities',
      value: screenActs,
      state: screenActs > 0 ? 'calculated' : 'confirmed_zero',
      sourceEventIds: screenEngagements.map((e) => e.id).toList().isNotEmpty
          ? screenEngagements.map((e) => e.id).toList()
          : ['screening.activities'],
    ));
    summaryRows.add(MonthlyProjectionCell(
      indicatorId: 'HP.summary.community_screening.participants_male',
      value: screenMale,
      state: screenMale > 0 ? 'calculated' : 'confirmed_zero',
      sourceEventIds: screenEngagements.map((e) => e.id).toList().isNotEmpty
          ? screenEngagements.map((e) => e.id).toList()
          : ['screening.male'],
    ));
    summaryRows.add(MonthlyProjectionCell(
      indicatorId: 'HP.summary.community_screening.participants_female',
      value: screenFemale,
      state: screenFemale > 0 ? 'calculated' : 'confirmed_zero',
      sourceEventIds: screenEngagements.map((e) => e.id).toList().isNotEmpty
          ? screenEngagements.map((e) => e.id).toList()
          : ['screening.female'],
    ));

    final anyBlocked = topicRows.any((c) => c.isBlocked);

    return MonthlyHealthPromotionProjection(
      facilityId: facilityId,
      reportingMonth: reportingMonth,
      facilitySnapshot: facilitySnapshot,
      status: anyBlocked ? 'needs_review' : 'draft',
      topicRows: topicRows,
      summaryRows: summaryRows,
      generatedAt: DateTime.now().toIso8601String(),
      approvedByWorkerId: approvedByWorkerId,
    );
  }
}

