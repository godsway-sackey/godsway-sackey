import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/health_promotion_models.dart';
import 'monthly_engine.dart';

/// Central store for Health Promotion plans, sessions, home-visit links, and monthly projections
class HealthPromotionStore extends ChangeNotifier {
  static final HealthPromotionStore instance = HealthPromotionStore();

  static const String _keyPlans = 'healthos_hp_plans_v1';
  static const String _keySessions = 'healthos_hp_sessions_v1';
  static const String _keyLinks = 'healthos_hp_links_v1';
  static const String _keyOutcomes = 'healthos_hp_outcomes_v1';
  static const String _keyProjections = 'healthos_hp_projections_v1';

  final List<HealthPromotionPlan> _plans = [];
  final List<HealthPromotionSession> _sessions = [];
  final List<HomeVisitPromotionLink> _links = [];
  final List<CommunityEngagementOutcome> _outcomes = [];
  final Map<String, MonthlyHealthPromotionProjection> _projections = {};

  bool _initialized = false;
  bool get isInitialized => _initialized;

  List<HealthPromotionPlan> get plans => List.unmodifiable(_plans);
  List<HealthPromotionSession> get sessions => List.unmodifiable(_sessions);
  List<HomeVisitPromotionLink> get links => List.unmodifiable(_links);
  List<CommunityEngagementOutcome> get outcomes => List.unmodifiable(_outcomes);

  /// Initialize store and load persisted data
  Future<void> initialize() async {
    if (_initialized) return;
    try {
      final prefs = await SharedPreferences.getInstance();

      final plansRaw = prefs.getString(_keyPlans);
      if (plansRaw != null) {
        final list = json.decode(plansRaw) as List<dynamic>;
        _plans.clear();
        for (final item in list) {
          _plans
              .add(HealthPromotionPlan.fromJson(item as Map<String, dynamic>));
        }
      }

      final sessionsRaw = prefs.getString(_keySessions);
      if (sessionsRaw != null) {
        final list = json.decode(sessionsRaw) as List<dynamic>;
        _sessions.clear();
        for (final item in list) {
          _sessions.add(
              HealthPromotionSession.fromJson(item as Map<String, dynamic>));
        }
      }

      final linksRaw = prefs.getString(_keyLinks);
      if (linksRaw != null) {
        final list = json.decode(linksRaw) as List<dynamic>;
        _links.clear();
        for (final item in list) {
          _links.add(
              HomeVisitPromotionLink.fromJson(item as Map<String, dynamic>));
        }
      }

      final outcomesRaw = prefs.getString(_keyOutcomes);
      if (outcomesRaw != null) {
        final list = json.decode(outcomesRaw) as List<dynamic>;
        _outcomes.clear();
        for (final item in list) {
          _outcomes.add(CommunityEngagementOutcome.fromJson(
              item as Map<String, dynamic>));
        }
      }

      final projectionsRaw = prefs.getString(_keyProjections);
      if (projectionsRaw != null) {
        final map = json.decode(projectionsRaw) as Map<String, dynamic>;
        _projections.clear();
        map.forEach((k, v) {
          _projections[k] = MonthlyHealthPromotionProjection.fromJson(
              v as Map<String, dynamic>);
        });
      }
    } catch (e) {
      debugPrint('HealthPromotionStore initialization error: $e');
    } finally {
      _initialized = true;
      notifyListeners();
    }
  }

  // --- Plans Management ---
  Future<void> savePlan(HealthPromotionPlan plan) async {
    final index = _plans.indexWhere((p) => p.id == plan.id);
    if (index >= 0) {
      _plans[index] = plan;
    } else {
      _plans.insert(0, plan);
    }
    await _persistPlans();
    notifyListeners();
  }

  Future<void> updatePlanStatus({
    required String planId,
    required String status,
    String? reasonNotConducted,
    String? rescheduledToPlanId,
  }) async {
    final index = _plans.indexWhere((p) => p.id == planId);
    if (index >= 0) {
      final old = _plans[index];
      _plans[index] = old.copyWith(
        status: status,
        reasonNotConducted: reasonNotConducted ?? old.reasonNotConducted,
        rescheduledToPlanId: rescheduledToPlanId ?? old.rescheduledToPlanId,
      );
      await _persistPlans();
      notifyListeners();
    }
  }

  List<HealthPromotionPlan> getPlans({String? status, String? month}) {
    return _plans.where((p) {
      if (status != null && p.status != status) return false;
      if (month != null && !p.plannedDate.startsWith(month)) return false;
      return true;
    }).toList();
  }

  // --- Sessions Management ---
  /// Idempotent session submission: checks if session with same ID or eventKey already exists
  Future<bool> recordSession(HealthPromotionSession session) async {
    // Check idempotent duplicate
    final existingIndex = _sessions.indexWhere((s) =>
        s.id == session.id ||
        (session.eventKey != null &&
            session.eventKey!.isNotEmpty &&
            s.eventKey == session.eventKey));

    if (existingIndex >= 0) {
      // Update existing record without duplicating
      _sessions[existingIndex] = session;
      await _persistSessions();
      notifyListeners();
      return false; // not a newly inserted record
    }

    _sessions.insert(0, session);

    // If session was conducted and linked to a plan, mark plan conducted
    if (session.planId != null && session.isConducted) {
      final pIndex = _plans.indexWhere((p) => p.id == session.planId);
      if (pIndex >= 0) {
        _plans[pIndex] = _plans[pIndex].copyWith(status: 'conducted');
        await _persistPlans();
      }
    }

    // If linked to home visit, ensure home visit link is registered
    if (session.sourceHomeVisitId != null &&
        session.sourceHomeVisitId!.isNotEmpty) {
      final linkExists = _links.any((l) =>
          l.homeVisitId == session.sourceHomeVisitId &&
          l.promotionSessionId == session.id);
      if (!linkExists) {
        _links.add(HomeVisitPromotionLink(
          id: 'link_${session.id}',
          facilityId: session.facilityId,
          homeVisitId: session.sourceHomeVisitId!,
          promotionSessionId: session.id,
          samePhysicalActivity: true,
        ));
        await _persistLinks();
      }
    }

    await _persistSessions();
    notifyListeners();
    return true; // newly inserted
  }

  List<HealthPromotionSession> getSessions({String? month, String? topicCode}) {
    return _sessions.where((s) {
      if (month != null && !s.actualDate.startsWith(month)) return false;
      if (topicCode != null && !s.topicCodes.contains(topicCode)) return false;
      return true;
    }).toList();
  }

  HealthPromotionSession? getSessionForHomeVisit(String homeVisitId) {
    for (final s in _sessions) {
      if (s.sourceHomeVisitId == homeVisitId) return s;
    }
    return null;
  }

  // --- Home Visit Links ---
  Future<void> linkHomeVisitToPromotion({
    required String facilityId,
    required String homeVisitId,
    required String promotionSessionId,
    String? note,
  }) async {
    final existing = _links.any((l) =>
        l.homeVisitId == homeVisitId &&
        l.promotionSessionId == promotionSessionId);
    if (!existing) {
      _links.add(HomeVisitPromotionLink(
        id: 'link_${DateTime.now().millisecondsSinceEpoch}',
        facilityId: facilityId,
        homeVisitId: homeVisitId,
        promotionSessionId: promotionSessionId,
        samePhysicalActivity: true,
        note: note,
      ));
      await _persistLinks();
      notifyListeners();
    }
  }

  // --- Community Engagement Outcomes ---
  Future<void> recordEngagementOutcome(
      CommunityEngagementOutcome outcome) async {
    final index = _outcomes.indexWhere((o) => o.id == outcome.id);
    if (index >= 0) {
      _outcomes[index] = outcome;
    } else {
      _outcomes.insert(0, outcome);
    }
    await _persistOutcomes();
    notifyListeners();
  }

  // --- Monthly Reporting Projections ---
  Future<MonthlyHealthPromotionProjection> compileMonthlyReport({
    required String facilityId,
    required String reportingMonth,
    required Map<String, String> facilitySnapshot,
    String? approvedByWorkerId,
  }) async {
    final projection = MonthlyHealthPromotionEngine.compile(
      facilityId: facilityId,
      reportingMonth: reportingMonth,
      facilitySnapshot: facilitySnapshot,
      sessions: _sessions,
      plans: _plans,
      engagementOutcomes: _outcomes,
      approvedByWorkerId: approvedByWorkerId,
    );
    _projections[_projectionKey(facilityId, reportingMonth)] = projection;
    await _persistProjections();
    notifyListeners();
    return projection;
  }

  MonthlyHealthPromotionProjection? getMonthlyReport({
    required String facilityId,
    required String reportingMonth,
  }) {
    return _projections[_projectionKey(facilityId, reportingMonth)];
  }

  String _projectionKey(String facilityId, String reportingMonth) =>
      '$facilityId:$reportingMonth';

  // --- Persistence Helpers ---
  Future<void> _persistPlans() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _keyPlans, json.encode(_plans.map((p) => p.toJson()).toList()));
  }

  Future<void> _persistSessions() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _keySessions, json.encode(_sessions.map((s) => s.toJson()).toList()));
  }

  Future<void> _persistLinks() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _keyLinks, json.encode(_links.map((l) => l.toJson()).toList()));
  }

  Future<void> _persistOutcomes() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _keyOutcomes, json.encode(_outcomes.map((o) => o.toJson()).toList()));
  }

  Future<void> _persistProjections() async {
    final prefs = await SharedPreferences.getInstance();
    final map = _projections.map((k, v) => MapEntry(k, v.toJson()));
    await prefs.setString(_keyProjections, json.encode(map));
  }

  /// Reset all stored records (used in tests or debugging)
  Future<void> clearAll() async {
    _plans.clear();
    _sessions.clear();
    _links.clear();
    _outcomes.clear();
    _projections.clear();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyPlans);
    await prefs.remove(_keySessions);
    await prefs.remove(_keyLinks);
    await prefs.remove(_keyOutcomes);
    await prefs.remove(_keyProjections);
    notifyListeners();
  }
}
