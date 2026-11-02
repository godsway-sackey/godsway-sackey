import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:gs_healthos_health_promotion/gs_healthos_health_promotion.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('HealthPromotionSourceCatalog', () {
    test('loads topics and categories correctly', () {
      final topics = HealthPromotionSourceCatalog.topics;
      expect(topics.isNotEmpty, isTrue);
      expect(topics.length, greaterThanOrEqualTo(50));

      final categories = HealthPromotionSourceCatalog.categories;
      expect(categories.length, 10);
      expect(categories.contains('Communicable diseases'), isTrue);
      expect(categories.contains('Nutrition and lifestyle'), isTrue);
    });

    test('correctly identifies blocked discrepancy codes', () {
      expect(
          HealthPromotionSourceCatalog.isBlockedForReporting('CD06'), isTrue);
      expect(
          HealthPromotionSourceCatalog.isBlockedForReporting('CD07'), isTrue);
      expect(
          HealthPromotionSourceCatalog.isBlockedForReporting('NT04'), isTrue);
      expect(
          HealthPromotionSourceCatalog.isBlockedForReporting('NT05'), isTrue);
      expect(
          HealthPromotionSourceCatalog.isBlockedForReporting('NT06'), isTrue);
      expect(
          HealthPromotionSourceCatalog.isBlockedForReporting('PE06'), isTrue);
      expect(
          HealthPromotionSourceCatalog.isBlockedForReporting('CH02'), isTrue);
      expect(HealthPromotionSourceCatalog.isBlockedForReporting('CD01'),
          isFalse); // Malaria is verified
    });

    test('recommends clearly targeted topics only for matching audiences', () {
      final antenatal = HealthPromotionSourceCatalog.findByCode('SM01')!;
      final adolescentHealth = HealthPromotionSourceCatalog.findByCode('FP03')!;
      final malaria = HealthPromotionSourceCatalog.findByCode('CD01')!;

      expect(
        HealthPromotionSourceCatalog.isRelevantToAudience(
          antenatal,
          ageGroups: {'adult'},
          sexes: {'female'},
        ),
        isTrue,
      );
      expect(
        HealthPromotionSourceCatalog.isRelevantToAudience(
          antenatal,
          ageGroups: {'child'},
          sexes: {'male'},
        ),
        isFalse,
      );
      expect(
        HealthPromotionSourceCatalog.isRelevantToAudience(
          adolescentHealth,
          ageGroups: {'adolescent'},
          sexes: {'male'},
        ),
        isTrue,
      );
      expect(
        HealthPromotionSourceCatalog.isRelevantToAudience(
          malaria,
          ageGroups: {'child'},
          sexes: {'male'},
        ),
        isTrue,
      );
    });
  });

  group('HealthPromotionStore and Engine Acceptance Tests', () {
    test('monthly projections remain bound to their facility', () async {
      final store = HealthPromotionStore();
      await store.initialize();
      const snapshot = {
        'facilityName': 'Test facility',
        'subdistrict': '',
        'district': '',
        'region': '',
      };

      await store.compileMonthlyReport(
        facilityId: 'fac_one',
        reportingMonth: '2026-10',
        facilitySnapshot: snapshot,
      );
      await store.compileMonthlyReport(
        facilityId: 'fac_two',
        reportingMonth: '2026-10',
        facilitySnapshot: snapshot,
      );

      expect(
        store
            .getMonthlyReport(
              facilityId: 'fac_one',
              reportingMonth: '2026-10',
            )
            ?.facilityId,
        'fac_one',
      );
      expect(
        store
            .getMonthlyReport(
              facilityId: 'fac_two',
              reportingMonth: '2026-10',
            )
            ?.facilityId,
        'fac_two',
      );
    });

    test('1. Planned activity postponed with reason: planned=1, conducted=0',
        () async {
      final store = HealthPromotionStore();
      await store.initialize();

      const planId = 'plan_test_1';
      final plan = HealthPromotionPlan(
        id: planId,
        facilityId: 'fac_1',
        recordedAt: '2026-10-01T10:00:00Z',
        createdByWorkerId: 'worker_1',
        plannedDate: '2026-10-15',
        activityKind: 'community_durbar',
        topicCodes: ['CD01'],
        assignedWorkerIds: ['worker_1'],
        status: 'planned',
      );
      await store.savePlan(plan);

      // Postpone with reason
      await store.updatePlanStatus(
        planId: planId,
        status: 'postponed',
        reasonNotConducted: 'Heavy rain flooded the community grounds',
      );

      final updatedPlans = store.getPlans();
      expect(updatedPlans.length, 1);
      expect(updatedPlans.first.status, 'postponed');
      expect(updatedPlans.first.reasonNotConducted,
          'Heavy rain flooded the community grounds');

      // Compile monthly return for 2026-10
      final projection = await store.compileMonthlyReport(
        facilityId: 'fac_1',
        reportingMonth: '2026-10',
        facilitySnapshot: {
          'facilityName': 'Kpassa CHPS',
          'subdistrict': 'Kpassa',
          'district': 'Nkwanta North',
          'region': 'Oti',
        },
      );

      // Check community durbar planned vs conducted
      final durbarPlanned = projection
          .findCell('HP.summary.community_engagement.community_durbar.planned');
      final durbarConducted = projection.findCell(
          'HP.summary.community_engagement.community_durbar.conducted');

      expect(durbarPlanned?.value, 1);
      expect(durbarConducted?.value, 0);
    });

    test('2. Home visit without education: 0 promotion sessions', () async {
      final store = HealthPromotionStore();
      await store.initialize();

      // No promotion session recorded for home visit
      final sessions = store.getSessions(month: '2026-10');
      expect(sessions.isEmpty, isTrue);

      final session = store.getSessionForHomeVisit('hv_no_edu_123');
      expect(session, isNull);
    });

    test(
        '3. Home visit with recorded nutrition education: 1 promotion session linked, not duplicating home visits',
        () async {
      final store = HealthPromotionStore();
      await store.initialize();

      const homeVisitId = 'hv_routine_456';
      const sessionId = 'session_nutr_789';

      final session = HealthPromotionSession(
        id: sessionId,
        facilityId: 'fac_1',
        recordedAt: '2026-10-12T09:00:00Z',
        createdByWorkerId: 'worker_cho',
        sourceHomeVisitId: homeVisitId,
        actualDate: '2026-10-12',
        communityDisplay: 'Zone 1 Compound',
        topicCodes: ['NT01'], // Breastfeeding Initiation (verified)
        sessionType: 'health_education',
        channel: 'one_on_one',
        materials: ['print'],
        venue: const VenueSpecification(level: 'community', venue: 'home'),
        attendance: const AttendanceTally(
          children5To9: GenderTally(male: 0, female: 0),
          adolescents10To19: GenderTally(male: 0, female: 0),
          adults20To59: GenderTally(male: 0, female: 1),
          aged60Plus: GenderTally(male: 0, female: 0),
          nursingMothers: 1,
          reportedFemaleTotal: 1,
        ),
        outcome: 'conducted',
      );

      final inserted = await store.recordSession(session);
      expect(inserted, isTrue);

      // Verify link is preserved
      final linkedSession = store.getSessionForHomeVisit(homeVisitId);
      expect(linkedSession, isNotNull);
      expect(linkedSession?.id, sessionId);
      expect(linkedSession?.sourceHomeVisitId, homeVisitId);
      expect(store.links.length, 1);
      expect(store.links.first.homeVisitId, homeVisitId);
      expect(store.links.first.promotionSessionId, sessionId);

      // Verify monthly projection
      final projection = await store.compileMonthlyReport(
        facilityId: 'fac_1',
        reportingMonth: '2026-10',
        facilitySnapshot: {
          'facilityName': 'Kpassa CHPS',
          'subdistrict': 'Kpassa',
          'district': 'Nkwanta North',
          'region': 'Oti',
        },
      );

      final nt01Edu = projection.findCell('HP.NT01.sessions_education');
      final nt01Nursing =
          projection.findCell('HP.NT01.audience_nursing_mothers');
      final oneOnOne = projection.findCell('HP.summary.channel.one_on_one');
      final venueHome = projection.findCell('HP.summary.venue_community.home');

      expect(nt01Edu?.value, 1);
      expect(nt01Nursing?.value, 1);
      expect(oneOnOne?.value, 1);
      expect(venueHome?.value, 1);
    });

    test('4. Facility talk appears once in register and monthly totals',
        () async {
      final store = HealthPromotionStore();
      await store.initialize();

      const sessionId = 'session_fac_talk_01';
      final session = HealthPromotionSession(
        id: sessionId,
        facilityId: 'fac_1',
        recordedAt: '2026-10-05T08:30:00Z',
        createdByWorkerId: 'worker_cho',
        actualDate: '2026-10-05',
        communityDisplay: 'Health Centre OPD',
        topicCodes: ['CD01'], // Malaria
        sessionType: 'health_education',
        channel: 'group_meetings',
        materials: ['print', 'video'],
        venue: const VenueSpecification(level: 'health_facility', venue: 'opd'),
        attendance: const AttendanceTally(
          children5To9: GenderTally(male: 2, female: 3),
          adolescents10To19: GenderTally(male: 4, female: 5),
          adults20To59: GenderTally(male: 10, female: 15),
          aged60Plus: GenderTally(male: 1, female: 2),
          pregnantWomen: 6,
          nursingMothers: 4,
          reportedMaleTotal: 17,
          reportedFemaleTotal: 25,
        ),
        outcome: 'conducted',
      );

      await store.recordSession(session);
      expect(store.sessions.length, 1);

      final projection = await store.compileMonthlyReport(
        facilityId: 'fac_1',
        reportingMonth: '2026-10',
        facilitySnapshot: {
          'facilityName': 'Kpassa Health Centre',
          'subdistrict': 'Kpassa',
          'district': 'Nkwanta North',
          'region': 'Oti',
        },
      );

      final cd01Edu = projection.findCell('HP.CD01.sessions_education');
      final cd01Preg = projection.findCell('HP.CD01.audience_pregnant_women');
      final cd012059F = projection.findCell('HP.CD01.age_20_59_female');
      final opdVenue = projection.findCell('HP.summary.venue_facility.opd');
      final printMat = projection.findCell('HP.summary.materials.print');
      final vidMat = projection.findCell('HP.summary.materials.audiovisual');

      expect(cd01Edu?.value, 1);
      expect(cd01Preg?.value, 6);
      expect(cd012059F?.value, 15);
      expect(opdVenue?.value, 1);
      expect(printMat?.value, 1);
      expect(vidMat?.value, 1);
    });

    test(
        '5. Idempotent submission: retrying submission does not duplicate attendance or sessions',
        () async {
      final store = HealthPromotionStore();
      await store.initialize();

      const sessionId = 'session_retry_test';
      const eventKey = 'event_key_unique_123';

      final session1 = HealthPromotionSession(
        id: sessionId,
        facilityId: 'fac_1',
        recordedAt: '2026-10-08T09:00:00Z',
        createdByWorkerId: 'worker_1',
        actualDate: '2026-10-08',
        topicCodes: ['CD01'],
        sessionType: 'health_education',
        channel: 'radio',
        venue: const VenueSpecification(
            level: 'community', venue: 'community_centre'),
        attendance: const AttendanceTally(
          adults20To59: GenderTally(male: 10, female: 10),
          reportedMaleTotal: 10,
          reportedFemaleTotal: 10,
        ),
        eventKey: eventKey,
        outcome: 'conducted',
      );

      final firstInsert = await store.recordSession(session1);
      expect(firstInsert, isTrue);
      expect(store.sessions.length, 1);

      // Attempt retry with same session ID / eventKey
      final sessionRetry = HealthPromotionSession(
        id: sessionId,
        facilityId: 'fac_1',
        recordedAt: '2026-10-08T09:00:00Z',
        createdByWorkerId: 'worker_1',
        actualDate: '2026-10-08',
        topicCodes: ['CD01'],
        sessionType: 'health_education',
        channel: 'radio',
        venue: const VenueSpecification(
            level: 'community', venue: 'community_centre'),
        attendance: const AttendanceTally(
          adults20To59: GenderTally(male: 10, female: 10),
          reportedMaleTotal: 10,
          reportedFemaleTotal: 10,
        ),
        eventKey: eventKey,
        outcome: 'conducted',
      );

      final secondInsert = await store.recordSession(sessionRetry);
      expect(secondInsert,
          isFalse); // detected as duplicate update, not new insert
      expect(store.sessions.length, 1); // no duplicate
    });

    test(
        '6. Code crosswalk discrepancy: blocks official number when code is discrepant',
        () async {
      final store = HealthPromotionStore();
      await store.initialize();

      // Session with discrepant code CD06 (STIs vs Other Communicable)
      final session = HealthPromotionSession(
        id: 'session_discrepant_cd06',
        facilityId: 'fac_1',
        recordedAt: '2026-10-09T09:00:00Z',
        createdByWorkerId: 'worker_1',
        actualDate: '2026-10-09',
        topicCodes: ['CD06'], // Discrepant code
        sessionType: 'health_education',
        channel: 'group_meetings',
        venue: const VenueSpecification(level: 'community', venue: 'school'),
        attendance: const AttendanceTally(
          adults20To59: GenderTally(male: 5, female: 5),
          reportedMaleTotal: 5,
          reportedFemaleTotal: 5,
        ),
        outcome: 'conducted',
      );

      await store.recordSession(session);

      final projection = await store.compileMonthlyReport(
        facilityId: 'fac_1',
        reportingMonth: '2026-10',
        facilitySnapshot: {
          'facilityName': 'Kpassa CHPS',
          'subdistrict': 'Kpassa',
          'district': 'Nkwanta North',
          'region': 'Oti',
        },
      );

      final cd06Cell = projection.findCell('HP.CD06.sessions_education');
      expect(cd06Cell?.state, 'unverified_rule');
      expect(cd06Cell?.value, isNull);
      expect(cd06Cell?.explanation, contains('Discrepancy: Register CD06'));
      expect(projection.status, 'needs_review');
    });
  });
}
