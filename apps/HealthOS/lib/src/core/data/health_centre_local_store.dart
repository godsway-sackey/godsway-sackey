import 'dart:convert';

import 'package:health_centre_app/gs_healthos_onboarding.dart' hide AuditEvent;
import 'package:health_centre_app/gs_patient_identity.dart';
import 'package:health_centre_app/gs_healthos_core.dart';
import '../domain/facility.dart';
import '../domain/worker.dart';
import '../domain/audit_event.dart';
import '../domain/report_draft.dart';
import '../../features/patients/domain/patient.dart';
import '../../features/opd/domain/encounter.dart';
import '../../features/diagnostics/domain/diagnostics.dart';
import '../../features/maternal/domain/maternal.dart';
import '../../features/child_health/domain/child_health.dart';
import '../../features/child_health/domain/epi_management.dart';
import '../../features/family_planning/domain/family_planning.dart';
import '../../features/screening/domain/screening.dart';
import '../../features/stores/domain/inventory.dart';
import '../../features/nhis/domain/claims.dart';
import '../../features/exchange/domain/exchange_bundle.dart';
import '../../features/referrals/domain/referral.dart';
import '../../features/appointments/domain/appointment.dart';
import '../../features/registers_reports/domain/reports.dart';
import '../../features/settings/domain/facility_lab.dart';
import '../../features/settings/domain/facility_fp_pricing.dart';
import '../../features/stores/domain/standard_commodity_catalog.dart';
import '../../features/finance/domain/finance.dart';
import 'health_centre_repository_bundle.dart';
import 'local_storage_adapter.dart';
import '../security/clinical_licence_access.dart';
import 'evaluation_fixtures.dart';
import 'comprehensive_evaluation_data.dart';

class HealthCentreLocalStore implements HealthCentreRepositoryBundle {
  HealthCentreLocalStore._();
  static final HealthCentreLocalStore instance = HealthCentreLocalStore._();

  static const _kFacilityFpPricing = 'health_centre_facility_fp_pricing';
  static const _kOperationalEnv = '${_kPrefix}operational_env';

  ProductionSafetyGate _safetyGate = const ProductionSafetyGate(
    environment: OperationalEnvironment.syntheticEvaluation,
  );
  ProductionSafetyGate get safetyGate => _safetyGate;

  Future<void> setOperationalEnvironment(OperationalEnvironment env) async {
    ClinicalLicenceAccess.instance.requireClinicalWrite();
    _safetyGate = ProductionSafetyGate(environment: env);
    await LocalStorageAdapter.setString(_kOperationalEnv, env.name);
  }

  final cloudSyncLimiter = CloudSyncRateLimiter();

  bool _initialized = false;

  Facility? _facility;
  Facility? get currentFacility => _facility;
  final List<Worker> _workers = [];
  Worker? _activeWorker;
  Worker? get activeWorker => _activeWorker;
  final List<Patient> _patients = [];
  final List<Encounter> _encounters = [];
  final List<DiagnosticOrder> _diagnosticOrders = [];
  final List<DiagnosticResult> _diagnosticResults = [];
  final List<ClinicalReferral> _referrals = [];
  final List<ClinicalAppointment> _appointments = [];
  final List<PregnancyRecord> _pregnancies = [];
  final List<AncVisit> _ancVisits = [];
  final List<PncVisit> _pncVisits = [];
  final List<DeliveryRecord> _deliveries = [];
  final List<ChildHealthRecord> _childRecords = [];
  final List<VaccineDose> _vaccineDoses = [];
  final List<EpiAnnualTargets> _epiAnnualTargets = [];
  final List<EpiSessionPlan> _epiSessionPlans = [];
  final List<EpiSessionExecution> _epiSessionExecutions = [];
  final List<FpClientRecord> _fpRecords = [];
  final List<TbScreeningRecord> _tbScreenings = [];
  final List<HtcRecord> _htcRecords = [];
  final List<SyphilisTestRecord> _syphilisTests = [];
  final List<StockItem> _stockItems = [];
  final List<StockBatch> _stockBatches = [];
  final List<StockTransaction> _stockTransactions = [];
  final List<NhisClaimDraft> _claimDrafts = [];
  final List<AuditEvent> _auditLog = [];
  final List<FacilityLabTest> _facilityLabs = [];
  final List<FacilityFpPricing> _facilityFpPricing = [];
  final List<FinanceTransaction> _financeTransactions = [];
  final List<Map<String, dynamic>> _clientInteractions = [];

  Future<void> init() async {
    if (_initialized) return;
    await LocalStorageAdapter.initialize();
    await reload();
    _initialized = true;
  }

  /// Load only launch identity and safety metadata before the first screen.
  ///
  /// Full clinical collections stay on disk until a worker has authenticated.
  /// This is a *read-only* boot path: no patient, encounter, financial or
  /// evaluation data is changed or discarded by opening HealthOS.
  Future<void> initForLaunch() async {
    if (_initialized) return;
    await LocalStorageAdapter.initialize();
    await _loadIdentityAndSafetyGate();
  }

  void _logAudit({
    required String action,
    required String entityType,
    required String entityId,
    Map<String, dynamic>? details,
  }) {
    _auditLog.add(
      AuditEvent(
        id: 'aud-${DateTime.now().microsecondsSinceEpoch}',
        timestamp: DateTime.now(),
        workerId: _activeWorker?.id ?? 'system',
        action: action,
        entityType: entityType,
        entityId: entityId,
        details: details != null ? jsonEncode(details) : null,
      ),
    );
  }

  /// Records a staff interaction with a patient for module-level Recent Clients ordering.
  Future<void> recordClientInteraction(
    String patientId, {
    String? module,
  }) async {
    ClinicalLicenceAccess.instance.requireClinicalWrite();
    final workerId = _activeWorker?.id ?? 'system';
    final nowIso = DateTime.now().toIso8601String();
    _clientInteractions.removeWhere(
      (item) =>
          item['patientId'] == patientId &&
          item['workerId'] == workerId &&
          (module == null || item['module'] == module),
    );
    _clientInteractions.insert(0, {
      'patientId': patientId,
      'workerId': workerId,
      'module': module ?? 'general',
      'timestamp': nowIso,
    });
    if (_clientInteractions.length > 200) {
      _clientInteractions.removeRange(200, _clientInteractions.length);
    }
    await LocalStorageAdapter.setString(
      _kClientInteractions,
      jsonEncode(_clientInteractions),
    );
  }

  /// Returns recent patients ordered by actual staff interaction (NOT by patient creation date).
  Future<List<Patient>> getRecentPatients({
    String? module,
    int limit = 8,
    bool Function(Patient)? filter,
  }) async {
    final activeWorkerId = _activeWorker?.id;
    final activeWorkerName = _activeWorker?.displayName;
    final interactionScores = <String, DateTime>{};

    void recordTime(String patientId, DateTime time,
        {bool isCurrentWorker = false}) {
      // Boost current worker's interactions slightly so staff see their own recent clients first
      final effective =
          isCurrentWorker ? time.add(const Duration(days: 3650)) : time;
      final existing = interactionScores[patientId];
      if (existing == null || effective.isAfter(existing)) {
        interactionScores[patientId] = effective;
      }
    }

    for (final entry in _clientInteractions) {
      final pid = entry['patientId'] as String?;
      final mod = entry['module'] as String?;
      final ts = DateTime.tryParse(entry['timestamp'] as String? ?? '');
      final wid = entry['workerId'] as String?;
      if (pid == null || ts == null) continue;
      if (module != null && mod != null && mod != module && mod != 'general') {
        continue;
      }
      recordTime(
        pid,
        ts,
        isCurrentWorker: activeWorkerId != null && wid == activeWorkerId,
      );
    }

    if (module == null || module == 'diagnostics') {
      for (final o in _diagnosticOrders) {
        final t = o.sampleCollectedAt ?? o.orderedAt;
        recordTime(
          o.patientId,
          t,
          isCurrentWorker:
              activeWorkerName != null && o.orderedBy == activeWorkerName,
        );
      }
      for (final r in _diagnosticResults) {
        final t = r.verifiedAt ?? r.processedAt;
        recordTime(
          r.patientId,
          t,
          isCurrentWorker: activeWorkerName != null &&
              (r.technicianName == activeWorkerName ||
                  r.verifiedBy == activeWorkerName),
        );
      }
    }

    if (module == null || module == 'maternal') {
      for (final v in _ancVisits) {
        if (v.isExternalHistory) continue;
        recordTime(
          v.patientId,
          v.visitDate,
          isCurrentWorker:
              activeWorkerId != null && v.workerId == activeWorkerId,
        );
      }
      for (final d in _deliveries) {
        recordTime(
          d.patientId,
          d.deliveryDate,
          isCurrentWorker:
              activeWorkerId != null && d.workerId == activeWorkerId,
        );
      }
      for (final p in _pncVisits) {
        recordTime(
          p.patientId,
          p.visitDate,
          isCurrentWorker:
              activeWorkerId != null && p.workerId == activeWorkerId,
        );
      }
      for (final preg in _pregnancies) {
        recordTime(preg.patientId, preg.registeredDate);
      }
    }

    if (module == null || module == 'family_planning') {
      for (final fp in _fpRecords) {
        recordTime(
          fp.patientId,
          fp.registeredDate,
          isCurrentWorker:
              activeWorkerId != null && fp.workerId == activeWorkerId,
        );
      }
    }

    if (module == null || module == 'opd' || module == 'patients') {
      for (final enc in _encounters) {
        recordTime(
          enc.patientId,
          enc.completedAt,
          isCurrentWorker:
              activeWorkerId != null && enc.workerId == activeWorkerId,
        );
      }
    }

    final patientsById = {for (final p in _patients) p.id: p};
    final sortedIds = interactionScores.keys.toList()
      ..sort((a, b) => interactionScores[b]!.compareTo(interactionScores[a]!));

    final result = <Patient>[];
    for (final id in sortedIds) {
      final p = patientsById[id];
      if (p == null) continue;
      if (filter != null && !filter(p)) continue;
      result.add(p);
      if (result.length >= limit) break;
    }
    return result;
  }

  // --- Core Persistence ---

  static const _kPrefix = 'health_centre_app_';
  static const _kFacility = '${_kPrefix}facility';
  static const _kWorkers = '${_kPrefix}workers';
  static const _kActiveWorker = '${_kPrefix}active_worker';
  static const _kPatients = '${_kPrefix}patients';
  static const _kEncounters = '${_kPrefix}encounters';
  static const _kDiagOrders = '${_kPrefix}diagnostic_orders';
  static const _kDiagResults = '${_kPrefix}diagnostic_results';
  static const _kReferrals = '${_kPrefix}referrals';
  static const _kAppointments = '${_kPrefix}appointments';
  static const _kPregnancies = '${_kPrefix}pregnancies';
  static const _kAnc = '${_kPrefix}anc_visits';
  static const _kPnc = '${_kPrefix}pnc_visits';
  static const _kDeliveries = '${_kPrefix}deliveries';
  static const _kChild = '${_kPrefix}child_records';
  static const _kVaccines = '${_kPrefix}vaccine_doses';
  static const _kEpiTargets = '${_kPrefix}epi_targets';
  static const _kEpiPlans = '${_kPrefix}epi_plans';
  static const _kEpiExecs = '${_kPrefix}epi_executions';
  static const _kFp = '${_kPrefix}fp_records';
  static const _kTb = '${_kPrefix}tb_records';
  static const _kHtc = '${_kPrefix}htc_records';
  static const _kSyphilis = '${_kPrefix}syphilis_records';
  static const _kStockItems = '${_kPrefix}stock_items';
  static const _kStockBatches = '${_kPrefix}stock_batches';
  // Reserved for future persistent data; not yet read/written by this store.
  // ignore: unused_field
  static const _kStockTx = '${_kPrefix}stock_tx';
  static const _kClaims = '${_kPrefix}claims';
  // Reserved for future persistent data; not yet read/written by this store.
  // ignore: unused_field
  static const _kAudit = '${_kPrefix}audit';
  static const _kFacilityLabs = '${_kPrefix}facility_labs';
  static const _kFinance = '${_kPrefix}finance_transactions';
  static const _kClientInteractions = '${_kPrefix}client_interactions';

  /// Facility, workers, active-session hint and operational safety gate are
  /// required for secure routing. Reading them does not populate any clinical
  /// record table, so the first-use/returning-user screen can be immediate.
  Future<void> _loadIdentityAndSafetyGate() async {
    final facJson = await LocalStorageAdapter.getString(_kFacility);
    _facility = null;
    if (facJson != null) {
      try {
        _facility = Facility.fromJson(jsonDecode(facJson));
      } catch (_) {}
    }

    final workersJson = await LocalStorageAdapter.getString(_kWorkers);
    _workers.clear();
    if (workersJson != null) {
      try {
        final list = jsonDecode(workersJson) as List;
        _workers.addAll(list.map((e) => Worker.fromJson(e)));
      } catch (_) {}
    }

    final activeWorkerId = await LocalStorageAdapter.getString(_kActiveWorker);
    // Never carry an earlier worker session forward when the persisted key
    // was cleared. The app still explicitly clears the key on each boot.
    _activeWorker = activeWorkerId == null
        ? null
        : _workers.where((w) => w.id == activeWorkerId).firstOrNull;

    final envStr = await LocalStorageAdapter.getString(_kOperationalEnv);
    _safetyGate = ProductionSafetyGate(
      environment:
          envStr == OperationalEnvironment.approvedClinicalOperation.name
              ? OperationalEnvironment.approvedClinicalOperation
              : OperationalEnvironment.syntheticEvaluation,
    );
  }

  @override
  Future<void> reload() async {
    await _loadIdentityAndSafetyGate();

    final ptsJson = await LocalStorageAdapter.getString(_kPatients);
    _patients.clear();
    if (ptsJson != null) {
      try {
        final list = jsonDecode(ptsJson) as List;
        _patients.addAll(list.map((e) => Patient.fromJson(e)));
      } catch (_) {}
    }

    final encsJson = await LocalStorageAdapter.getString(_kEncounters);
    _encounters.clear();
    if (encsJson != null) {
      try {
        final list = jsonDecode(encsJson) as List;
        _encounters.addAll(list.map((e) => Encounter.fromJson(e)));
      } catch (_) {}
    }

    final diagOrdersJson = await LocalStorageAdapter.getString(_kDiagOrders);
    _diagnosticOrders.clear();
    if (diagOrdersJson != null) {
      try {
        final list = jsonDecode(diagOrdersJson) as List;
        _diagnosticOrders.addAll(list.map((e) => DiagnosticOrder.fromJson(e)));
      } catch (_) {}
    }

    final diagResultsJson = await LocalStorageAdapter.getString(_kDiagResults);
    _diagnosticResults.clear();
    if (diagResultsJson != null) {
      try {
        final list = jsonDecode(diagResultsJson) as List;
        _diagnosticResults
            .addAll(list.map((e) => DiagnosticResult.fromJson(e)));
      } catch (_) {}
    }

    final refsJson = await LocalStorageAdapter.getString(_kReferrals);
    _referrals.clear();
    if (refsJson != null) {
      try {
        final list = jsonDecode(refsJson) as List;
        _referrals.addAll(list.map((e) => ClinicalReferral.fromJson(e)));
      } catch (_) {}
    }

    final appsJson = await LocalStorageAdapter.getString(_kAppointments);
    _appointments.clear();
    if (appsJson != null) {
      try {
        final list = jsonDecode(appsJson) as List;
        _appointments.addAll(list.map((e) => ClinicalAppointment.fromJson(e)));
      } catch (_) {}
    }

    final pregJson = await LocalStorageAdapter.getString(_kPregnancies);
    _pregnancies.clear();
    if (pregJson != null) {
      try {
        final list = jsonDecode(pregJson) as List;
        _pregnancies.addAll(list.map((e) => PregnancyRecord.fromJson(e)));
      } catch (_) {}
    }

    final ancJson = await LocalStorageAdapter.getString(_kAnc);
    _ancVisits.clear();
    if (ancJson != null) {
      try {
        final list = jsonDecode(ancJson) as List;
        _ancVisits.addAll(list.map((e) => AncVisit.fromJson(e)));
      } catch (_) {}
    }

    final pncJson = await LocalStorageAdapter.getString(_kPnc);
    _pncVisits.clear();
    if (pncJson != null) {
      try {
        final list = jsonDecode(pncJson) as List;
        _pncVisits.addAll(list.map((e) => PncVisit.fromJson(e)));
      } catch (_) {}
    }

    final delJson = await LocalStorageAdapter.getString(_kDeliveries);
    _deliveries.clear();
    if (delJson != null) {
      try {
        final list = jsonDecode(delJson) as List;
        _deliveries.addAll(list.map((e) => DeliveryRecord.fromJson(e)));
      } catch (_) {}
    }

    final chJson = await LocalStorageAdapter.getString(_kChild);
    _childRecords.clear();
    if (chJson != null) {
      try {
        final list = jsonDecode(chJson) as List;
        _childRecords.addAll(list.map((e) => ChildHealthRecord.fromJson(e)));
      } catch (_) {}
    }

    final vacJson = await LocalStorageAdapter.getString(_kVaccines);
    _vaccineDoses.clear();
    if (vacJson != null) {
      try {
        final list = jsonDecode(vacJson) as List;
        _vaccineDoses.addAll(list.map((e) => VaccineDose.fromJson(e)));
      } catch (_) {}
    }

    final epiTargetsJson = await LocalStorageAdapter.getString(_kEpiTargets);
    _epiAnnualTargets.clear();
    if (epiTargetsJson != null) {
      try {
        final list = jsonDecode(epiTargetsJson) as List;
        _epiAnnualTargets.addAll(list.map((e) => EpiAnnualTargets.fromJson(e)));
      } catch (_) {}
    }
    if (_epiAnnualTargets.isEmpty) {
      _epiAnnualTargets.add(
        EpiAnnualTargets(
          id: 'epi-target-2026-default',
          facilityId: _facility?.id ?? 'facility-default',
          targetYear: 2026,
          version: 'v1.0',
          status: 'approved',
          sourceAgency: 'District Health Directorate',
          allocationReference: 'DHD/EPI/2026/01',
          effectiveFrom: DateTime(2026, 1, 1),
          enteredByWorkerId: 'system',
          enteredAt: DateTime(2026, 1, 1),
          approvedByWorkerId: 'system',
          approvedAt: DateTime(2026, 1, 1),
          inputs: const EpiAnnualTargetInputs(
            totalPopulation: 5000,
            infants011AnnualTarget: 250,
            expectedPregnancy: 250,
            children1223AnnualTarget: 240,
            persons15PlusTarget: 2900,
          ),
          notes: 'Standard annual EPI allocation baseline',
        ),
      );
    }

    final epiPlansJson = await LocalStorageAdapter.getString(_kEpiPlans);
    _epiSessionPlans.clear();
    if (epiPlansJson != null) {
      try {
        final list = jsonDecode(epiPlansJson) as List;
        _epiSessionPlans.addAll(list.map((e) => EpiSessionPlan.fromJson(e)));
      } catch (_) {}
    }

    final epiExecsJson = await LocalStorageAdapter.getString(_kEpiExecs);
    _epiSessionExecutions.clear();
    if (epiExecsJson != null) {
      try {
        final list = jsonDecode(epiExecsJson) as List;
        _epiSessionExecutions
            .addAll(list.map((e) => EpiSessionExecution.fromJson(e)));
      } catch (_) {}
    }

    final fpJson = await LocalStorageAdapter.getString(_kFp);
    _fpRecords.clear();
    if (fpJson != null) {
      try {
        final list = jsonDecode(fpJson) as List;
        _fpRecords.addAll(list.map((e) => FpClientRecord.fromJson(e)));
      } catch (_) {}
    }

    final tbJson = await LocalStorageAdapter.getString(_kTb);
    _tbScreenings.clear();
    if (tbJson != null) {
      try {
        final list = jsonDecode(tbJson) as List;
        _tbScreenings.addAll(list.map((e) => TbScreeningRecord.fromJson(e)));
      } catch (_) {}
    }

    final htcJson = await LocalStorageAdapter.getString(_kHtc);
    _htcRecords.clear();
    if (htcJson != null) {
      try {
        final list = jsonDecode(htcJson) as List;
        _htcRecords.addAll(list.map((e) => HtcRecord.fromJson(e)));
      } catch (_) {}
    }

    final sypJson = await LocalStorageAdapter.getString(_kSyphilis);
    _syphilisTests.clear();
    if (sypJson != null) {
      try {
        final list = jsonDecode(sypJson) as List;
        _syphilisTests.addAll(list.map((e) => SyphilisTestRecord.fromJson(e)));
      } catch (_) {}
    }

    final itemsJson = await LocalStorageAdapter.getString(_kStockItems);
    _stockItems.clear();
    if (itemsJson != null) {
      try {
        final list = jsonDecode(itemsJson) as List;
        _stockItems.addAll(list.map((e) => StockItem.fromJson(e)));
      } catch (_) {}
    }

    final batchesJson = await LocalStorageAdapter.getString(_kStockBatches);
    _stockBatches.clear();
    if (batchesJson != null) {
      try {
        final list = jsonDecode(batchesJson) as List;
        _stockBatches.addAll(list.map((e) => StockBatch.fromJson(e)));
      } catch (_) {}
    }

    final clmsJson = await LocalStorageAdapter.getString(_kClaims);
    _claimDrafts.clear();
    if (clmsJson != null) {
      try {
        final list = jsonDecode(clmsJson) as List;
        _claimDrafts.addAll(list.map((e) => NhisClaimDraft.fromJson(e)));
      } catch (_) {}
    }

    final labsJson = await LocalStorageAdapter.getString(_kFacilityLabs);
    _facilityLabs.clear();
    if (labsJson != null) {
      try {
        final list = jsonDecode(labsJson) as List;
        _facilityLabs.addAll(list.map((e) => FacilityLabTest.fromJson(e)));
      } catch (_) {}
    }
    if (_facilityLabs.isEmpty) {
      _facilityLabs.addAll(FacilityLabTest.standardFacilityLabs);
    }

    final fpPricingJson =
        await LocalStorageAdapter.getString(_kFacilityFpPricing);
    _facilityFpPricing.clear();
    if (fpPricingJson != null) {
      try {
        final list = jsonDecode(fpPricingJson) as List;
        _facilityFpPricing
            .addAll(list.map((e) => FacilityFpPricing.fromJson(e)));
      } catch (_) {}
    }
    if (_facilityFpPricing.isEmpty) {
      _facilityFpPricing.addAll(FacilityFpPricing.standardPricing);
    }

    final finJson = await LocalStorageAdapter.getString(_kFinance);
    _financeTransactions.clear();
    if (finJson != null) {
      try {
        final list = jsonDecode(finJson) as List;
        _financeTransactions
            .addAll(list.map((e) => FinanceTransaction.fromJson(e)));
      } catch (_) {}
    }

    final ciJson = await LocalStorageAdapter.getString(_kClientInteractions);
    _clientInteractions.clear();
    if (ciJson != null) {
      try {
        final list = jsonDecode(ciJson) as List;
        _clientInteractions.addAll(
          list.map((e) => Map<String, dynamic>.from(e as Map)),
        );
      } catch (_) {}
    }

    // A fresh installation remains empty. Evaluation fixtures are available
    // only through the administrator-controlled training-data workflow.
  }

  /// Exports an exhaustive snapshot map of all facility tables for backup and cloud safe.
  Future<Map<String, dynamic>> exportStoreSnapshot() async {
    return {
      'facility': _facility?.toJson(),
      'workers': _workers.map((w) => w.toJson()).toList(),
      'activeWorker': _activeWorker?.id,
      'patients': _patients.map((p) => p.toJson()).toList(),
      'encounters': _encounters.map((e) => e.toJson()).toList(),
      'diagnosticOrders': _diagnosticOrders.map((d) => d.toJson()).toList(),
      'diagnosticResults': _diagnosticResults.map((d) => d.toJson()).toList(),
      'referrals': _referrals.map((r) => r.toJson()).toList(),
      'appointments': _appointments.map((a) => a.toJson()).toList(),
      'pregnancies': _pregnancies.map((p) => p.toJson()).toList(),
      'ancVisits': _ancVisits.map((a) => a.toJson()).toList(),
      'pncVisits': _pncVisits.map((p) => p.toJson()).toList(),
      'deliveries': _deliveries.map((d) => d.toJson()).toList(),
      'childRecords': _childRecords.map((c) => c.toJson()).toList(),
      'vaccineDoses': _vaccineDoses.map((v) => v.toJson()).toList(),
      'epiAnnualTargets': _epiAnnualTargets.map((t) => t.toJson()).toList(),
      'epiSessionPlans': _epiSessionPlans.map((p) => p.toJson()).toList(),
      'epiSessionExecutions':
          _epiSessionExecutions.map((e) => e.toJson()).toList(),
      'fpRecords': _fpRecords.map((f) => f.toJson()).toList(),
      'tbScreenings': _tbScreenings.map((t) => t.toJson()).toList(),
      'htcRecords': _htcRecords.map((h) => h.toJson()).toList(),
      'syphilisTests': _syphilisTests.map((s) => s.toJson()).toList(),
      'stockItems': _stockItems.map((s) => s.toJson()).toList(),
      'stockBatches': _stockBatches.map((b) => b.toJson()).toList(),
      'stockTransactions': _stockTransactions.map((t) => t.toJson()).toList(),
      'claimDrafts': _claimDrafts.map((c) => c.toJson()).toList(),
      'facilityLabs': _facilityLabs.map((l) => l.toJson()).toList(),
      'facilityFpPricing': _facilityFpPricing.map((p) => p.toJson()).toList(),
      'financeTransactions':
          _financeTransactions.map((f) => f.toJson()).toList(),
      'clientInteractions': _clientInteractions,
    };
  }

  /// Imports an exhaustive snapshot map of facility tables, persists to storage,
  /// reloads local caches, and returns a verified [HealthOsRestoreReport].
  Future<HealthOsRestoreReport> importStoreSnapshot(
      Map<String, dynamic> data) async {
        ClinicalLicenceAccess.instance.requireClinicalWrite();
    if (data['facility'] is Map) {
      _facility =
          Facility.fromJson(Map<String, dynamic>.from(data['facility'] as Map));
      await LocalStorageAdapter.setString(
          _kFacility, jsonEncode(_facility!.toJson()));
    }
    if (data['workers'] is List) {
      _workers.clear();
      for (final item in (data['workers'] as List).whereType<Map>()) {
        _workers.add(Worker.fromJson(Map<String, dynamic>.from(item)));
      }
      await LocalStorageAdapter.setString(
          _kWorkers, jsonEncode(_workers.map((w) => w.toJson()).toList()));
    }
    if (data['patients'] is List) {
      _patients.clear();
      for (final item in (data['patients'] as List).whereType<Map>()) {
        _patients.add(Patient.fromJson(Map<String, dynamic>.from(item)));
      }
      await LocalStorageAdapter.setString(
          _kPatients, jsonEncode(_patients.map((p) => p.toJson()).toList()));
    }
    if (data['encounters'] is List) {
      _encounters.clear();
      for (final item in (data['encounters'] as List).whereType<Map>()) {
        _encounters.add(Encounter.fromJson(Map<String, dynamic>.from(item)));
      }
      await LocalStorageAdapter.setString(_kEncounters,
          jsonEncode(_encounters.map((e) => e.toJson()).toList()));
    }
    if (data['diagnosticOrders'] is List) {
      _diagnosticOrders.clear();
      for (final item in (data['diagnosticOrders'] as List).whereType<Map>()) {
        _diagnosticOrders
            .add(DiagnosticOrder.fromJson(Map<String, dynamic>.from(item)));
      }
      await LocalStorageAdapter.setString(_kDiagOrders,
          jsonEncode(_diagnosticOrders.map((d) => d.toJson()).toList()));
    }
    if (data['diagnosticResults'] is List) {
      _diagnosticResults.clear();
      for (final item in (data['diagnosticResults'] as List).whereType<Map>()) {
        _diagnosticResults
            .add(DiagnosticResult.fromJson(Map<String, dynamic>.from(item)));
      }
      await LocalStorageAdapter.setString(_kDiagResults,
          jsonEncode(_diagnosticResults.map((r) => r.toJson()).toList()));
    }
    if (data['referrals'] is List) {
      _referrals.clear();
      for (final item in (data['referrals'] as List).whereType<Map>()) {
        _referrals
            .add(ClinicalReferral.fromJson(Map<String, dynamic>.from(item)));
      }
      await LocalStorageAdapter.setString(
          _kReferrals, jsonEncode(_referrals.map((r) => r.toJson()).toList()));
    }
    if (data['appointments'] is List) {
      _appointments.clear();
      for (final item in (data['appointments'] as List).whereType<Map>()) {
        _appointments
            .add(ClinicalAppointment.fromJson(Map<String, dynamic>.from(item)));
      }
      await LocalStorageAdapter.setString(_kAppointments,
          jsonEncode(_appointments.map((a) => a.toJson()).toList()));
    }
    if (data['pregnancies'] is List) {
      _pregnancies.clear();
      for (final item in (data['pregnancies'] as List).whereType<Map>()) {
        _pregnancies
            .add(PregnancyRecord.fromJson(Map<String, dynamic>.from(item)));
      }
      await LocalStorageAdapter.setString(_kPregnancies,
          jsonEncode(_pregnancies.map((p) => p.toJson()).toList()));
    }
    if (data['ancVisits'] is List) {
      _ancVisits.clear();
      for (final item in (data['ancVisits'] as List).whereType<Map>()) {
        _ancVisits.add(AncVisit.fromJson(Map<String, dynamic>.from(item)));
      }
      await LocalStorageAdapter.setString(
          _kAnc, jsonEncode(_ancVisits.map((a) => a.toJson()).toList()));
    }
    if (data['pncVisits'] is List) {
      _pncVisits.clear();
      for (final item in (data['pncVisits'] as List).whereType<Map>()) {
        _pncVisits.add(PncVisit.fromJson(Map<String, dynamic>.from(item)));
      }
      await LocalStorageAdapter.setString(
          _kPnc, jsonEncode(_pncVisits.map((p) => p.toJson()).toList()));
    }
    if (data['deliveries'] is List) {
      _deliveries.clear();
      for (final item in (data['deliveries'] as List).whereType<Map>()) {
        _deliveries
            .add(DeliveryRecord.fromJson(Map<String, dynamic>.from(item)));
      }
      await LocalStorageAdapter.setString(_kDeliveries,
          jsonEncode(_deliveries.map((d) => d.toJson()).toList()));
    }
    if (data['childRecords'] is List) {
      _childRecords.clear();
      for (final item in (data['childRecords'] as List).whereType<Map>()) {
        _childRecords
            .add(ChildHealthRecord.fromJson(Map<String, dynamic>.from(item)));
      }
      await LocalStorageAdapter.setString(
          _kChild, jsonEncode(_childRecords.map((c) => c.toJson()).toList()));
    }
    if (data['vaccineDoses'] is List) {
      _vaccineDoses.clear();
      for (final item in (data['vaccineDoses'] as List).whereType<Map>()) {
        _vaccineDoses
            .add(VaccineDose.fromJson(Map<String, dynamic>.from(item)));
      }
      await LocalStorageAdapter.setString(_kVaccines,
          jsonEncode(_vaccineDoses.map((v) => v.toJson()).toList()));
    }
    if (data['epiAnnualTargets'] is List) {
      _epiAnnualTargets.clear();
      for (final item in (data['epiAnnualTargets'] as List).whereType<Map>()) {
        _epiAnnualTargets
            .add(EpiAnnualTargets.fromJson(Map<String, dynamic>.from(item)));
      }
      await LocalStorageAdapter.setString(_kEpiTargets,
          jsonEncode(_epiAnnualTargets.map((t) => t.toJson()).toList()));
    }
    if (data['epiSessionPlans'] is List) {
      _epiSessionPlans.clear();
      for (final item in (data['epiSessionPlans'] as List).whereType<Map>()) {
        _epiSessionPlans
            .add(EpiSessionPlan.fromJson(Map<String, dynamic>.from(item)));
      }
      await LocalStorageAdapter.setString(_kEpiPlans,
          jsonEncode(_epiSessionPlans.map((p) => p.toJson()).toList()));
    }
    if (data['epiSessionExecutions'] is List) {
      _epiSessionExecutions.clear();
      for (final item
          in (data['epiSessionExecutions'] as List).whereType<Map>()) {
        _epiSessionExecutions
            .add(EpiSessionExecution.fromJson(Map<String, dynamic>.from(item)));
      }
      await LocalStorageAdapter.setString(_kEpiExecs,
          jsonEncode(_epiSessionExecutions.map((e) => e.toJson()).toList()));
    }
    if (data['fpRecords'] is List) {
      _fpRecords.clear();
      for (final item in (data['fpRecords'] as List).whereType<Map>()) {
        _fpRecords
            .add(FpClientRecord.fromJson(Map<String, dynamic>.from(item)));
      }
      await LocalStorageAdapter.setString(
          _kFp, jsonEncode(_fpRecords.map((f) => f.toJson()).toList()));
    }
    if (data['tbScreenings'] is List) {
      _tbScreenings.clear();
      for (final item in (data['tbScreenings'] as List).whereType<Map>()) {
        _tbScreenings
            .add(TbScreeningRecord.fromJson(Map<String, dynamic>.from(item)));
      }
      await LocalStorageAdapter.setString(
          _kTb, jsonEncode(_tbScreenings.map((t) => t.toJson()).toList()));
    }
    if (data['htcRecords'] is List) {
      _htcRecords.clear();
      for (final item in (data['htcRecords'] as List).whereType<Map>()) {
        _htcRecords.add(HtcRecord.fromJson(Map<String, dynamic>.from(item)));
      }
      await LocalStorageAdapter.setString(
          _kHtc, jsonEncode(_htcRecords.map((h) => h.toJson()).toList()));
    }
    if (data['syphilisTests'] is List) {
      _syphilisTests.clear();
      for (final item in (data['syphilisTests'] as List).whereType<Map>()) {
        _syphilisTests
            .add(SyphilisTestRecord.fromJson(Map<String, dynamic>.from(item)));
      }
      await LocalStorageAdapter.setString(_kSyphilis,
          jsonEncode(_syphilisTests.map((s) => s.toJson()).toList()));
    }
    if (data['stockItems'] is List) {
      _stockItems.clear();
      for (final item in (data['stockItems'] as List).whereType<Map>()) {
        _stockItems.add(StockItem.fromJson(Map<String, dynamic>.from(item)));
      }
      await LocalStorageAdapter.setString(_kStockItems,
          jsonEncode(_stockItems.map((s) => s.toJson()).toList()));
    }
    if (data['stockBatches'] is List) {
      _stockBatches.clear();
      for (final item in (data['stockBatches'] as List).whereType<Map>()) {
        _stockBatches.add(StockBatch.fromJson(Map<String, dynamic>.from(item)));
      }
      await LocalStorageAdapter.setString(_kStockBatches,
          jsonEncode(_stockBatches.map((b) => b.toJson()).toList()));
    }
    if (data['stockTransactions'] is List) {
      _stockTransactions.clear();
      for (final item in (data['stockTransactions'] as List).whereType<Map>()) {
        _stockTransactions
            .add(StockTransaction.fromJson(Map<String, dynamic>.from(item)));
      }
      await LocalStorageAdapter.setString(_kStockTx,
          jsonEncode(_stockTransactions.map((t) => t.toJson()).toList()));
    }
    if (data['claimDrafts'] is List) {
      _claimDrafts.clear();
      for (final item in (data['claimDrafts'] as List).whereType<Map>()) {
        _claimDrafts
            .add(NhisClaimDraft.fromJson(Map<String, dynamic>.from(item)));
      }
      await LocalStorageAdapter.setString(
          _kClaims, jsonEncode(_claimDrafts.map((c) => c.toJson()).toList()));
    }
    if (data['facilityLabs'] is List) {
      _facilityLabs.clear();
      for (final item in (data['facilityLabs'] as List).whereType<Map>()) {
        _facilityLabs
            .add(FacilityLabTest.fromJson(Map<String, dynamic>.from(item)));
      }
      await LocalStorageAdapter.setString(_kFacilityLabs,
          jsonEncode(_facilityLabs.map((l) => l.toJson()).toList()));
    }
    if (data['facilityFpPricing'] is List) {
      _facilityFpPricing.clear();
      for (final item in (data['facilityFpPricing'] as List).whereType<Map>()) {
        _facilityFpPricing
            .add(FacilityFpPricing.fromJson(Map<String, dynamic>.from(item)));
      }
      await LocalStorageAdapter.setString(_kFacilityFpPricing,
          jsonEncode(_facilityFpPricing.map((p) => p.toJson()).toList()));
    }
    if (data['financeTransactions'] is List) {
      _financeTransactions.clear();
      for (final item
          in (data['financeTransactions'] as List).whereType<Map>()) {
        _financeTransactions
            .add(FinanceTransaction.fromJson(Map<String, dynamic>.from(item)));
      }
      await LocalStorageAdapter.setString(_kFinance,
          jsonEncode(_financeTransactions.map((f) => f.toJson()).toList()));
    }
    if (data['clientInteractions'] is List) {
      _clientInteractions.clear();
      for (final item
          in (data['clientInteractions'] as List).whereType<Map>()) {
        _clientInteractions.add(Map<String, dynamic>.from(item));
      }
      await LocalStorageAdapter.setString(
          _kClientInteractions, jsonEncode(_clientInteractions));
    }

    await reload();

    return HealthOsRestoreReport(
      facilityId: _facility?.id ?? 'fac-restored',
      facilityName: _facility?.name ?? 'HealthOS Frontline Facility',
      patients: _patients.length,
      encounters: _encounters.length,
      diagnosticOrders: _diagnosticOrders.length,
      diagnosticResults: _diagnosticResults.length,
      referrals: _referrals.length,
      appointments: _appointments.length,
      pregnancies: _pregnancies.length,
      ancVisits: _ancVisits.length,
      pncVisits: _pncVisits.length,
      deliveries: _deliveries.length,
      childRecords: _childRecords.length,
      vaccineDoses: _vaccineDoses.length,
      stockItems: _stockItems.length,
      stockBatches: _stockBatches.length,
      financeTransactions: _financeTransactions.length,
      claims: _claimDrafts.length,
      restoredAt: DateTime.now(),
    );
  }

  /// Safely merges a portable clinical exchange bundle into local facility storage.
  Future<void> importPatientExchangeRecord({
    required Patient patient,
    required List<Encounter> encounters,
    required List<DiagnosticResult> diagnosticResults,
  }) async {
    ClinicalLicenceAccess.instance.requireClinicalWrite();
    _patients.removeWhere((p) => p.id == patient.id);
    _patients.add(patient);
    await LocalStorageAdapter.setString(
      _kPatients,
      jsonEncode(_patients.map((p) => p.toJson()).toList()),
    );

    for (final enc in encounters) {
      _encounters.removeWhere((e) => e.id == enc.id);
      _encounters.add(enc);
    }
    await LocalStorageAdapter.setString(
      _kEncounters,
      jsonEncode(_encounters.map((e) => e.toJson()).toList()),
    );

    for (final res in diagnosticResults) {
      _diagnosticResults.removeWhere((r) => r.id == res.id);
      _diagnosticResults.add(res);
    }
    await LocalStorageAdapter.setString(
      _kDiagResults,
      jsonEncode(_diagnosticResults.map((r) => r.toJson()).toList()),
    );

    await reload();
  }

  @override
  Future<void> seedEvaluationData() async {
    ClinicalLicenceAccess.instance.requireClinicalWrite();
    // Training data must never replace the facility, staff accounts, active
    // session, or login configuration already established on this device.
    // It is solely a fictional service-delivery dataset for exercising forms
    // and reports.

    // A fresh synthetic evaluation profile needs a facility context and an
    // authenticated worker so integration/widget tests exercise the clinical
    // workspace rather than the first-run onboarding guard.  Never replace a
    // real or previously configured facility/session.
    if (_facility == null) {
      await facility.saveFacility(EvaluationFixtures.sampleFacility);
    }
    if (_workers.isEmpty) {
      for (final worker in EvaluationFixtures.sampleWorkers) {
        await workers.saveWorker(worker);
      }
    }
    if (_activeWorker == null && _workers.isNotEmpty) {
      await workers.setActiveWorker(_workers.first);
    }

    _patients.clear();
    _patients.addAll(ComprehensiveEvaluationData.patients);
    await LocalStorageAdapter.setString(
        _kPatients, jsonEncode(_patients.map((p) => p.toJson()).toList()));

    _encounters.clear();
    _encounters.addAll(ComprehensiveEvaluationData.encounters);
    await LocalStorageAdapter.setString(
        _kEncounters, jsonEncode(_encounters.map((e) => e.toJson()).toList()));

    _diagnosticOrders.clear();
    _diagnosticOrders.addAll(ComprehensiveEvaluationData.diagnosticOrders);
    await LocalStorageAdapter.setString(_kDiagOrders,
        jsonEncode(_diagnosticOrders.map((d) => d.toJson()).toList()));

    _diagnosticResults.clear();
    _diagnosticResults.addAll(ComprehensiveEvaluationData.diagnosticResults);
    await LocalStorageAdapter.setString(_kDiagResults,
        jsonEncode(_diagnosticResults.map((r) => r.toJson()).toList()));

    _referrals.clear();
    _referrals.addAll(ComprehensiveEvaluationData.referrals);
    await LocalStorageAdapter.setString(
        _kReferrals, jsonEncode(_referrals.map((r) => r.toJson()).toList()));

    _appointments.clear();
    _appointments.addAll(ComprehensiveEvaluationData.appointments);
    await LocalStorageAdapter.setString(_kAppointments,
        jsonEncode(_appointments.map((a) => a.toJson()).toList()));

    _pregnancies.clear();
    _pregnancies.addAll(ComprehensiveEvaluationData.pregnancies);
    await LocalStorageAdapter.setString(_kPregnancies,
        jsonEncode(_pregnancies.map((p) => p.toJson()).toList()));

    _ancVisits.clear();
    _ancVisits.addAll(ComprehensiveEvaluationData.ancVisits);
    await LocalStorageAdapter.setString(
        _kAnc, jsonEncode(_ancVisits.map((a) => a.toJson()).toList()));

    _pncVisits.clear();
    _pncVisits.addAll(ComprehensiveEvaluationData.pncVisits);
    await LocalStorageAdapter.setString(
        _kPnc, jsonEncode(_pncVisits.map((p) => p.toJson()).toList()));

    _deliveries.clear();
    _deliveries.addAll(ComprehensiveEvaluationData.deliveries);
    await LocalStorageAdapter.setString(
        _kDeliveries, jsonEncode(_deliveries.map((d) => d.toJson()).toList()));

    _childRecords.clear();
    _childRecords.addAll(ComprehensiveEvaluationData.childRecords);
    await LocalStorageAdapter.setString(
        _kChild, jsonEncode(_childRecords.map((c) => c.toJson()).toList()));

    _vaccineDoses.clear();
    _vaccineDoses.addAll(ComprehensiveEvaluationData.vaccineDoses);
    await LocalStorageAdapter.setString(
        _kVaccines, jsonEncode(_vaccineDoses.map((v) => v.toJson()).toList()));

    _epiAnnualTargets.clear();
    _epiAnnualTargets.add(
      EpiAnnualTargets(
        id: 'epi-target-2026-eval',
        facilityId: _facility?.id ?? 'facility-default',
        targetYear: 2026,
        version: 'v1.0',
        status: 'approved',
        sourceAgency: 'District Health Directorate',
        allocationReference: 'DHD/EPI/2026/01',
        effectiveFrom: DateTime(2026, 1, 1),
        enteredByWorkerId: 'system',
        enteredAt: DateTime(2026, 1, 1),
        approvedByWorkerId: 'system',
        approvedAt: DateTime(2026, 1, 1),
        inputs: const EpiAnnualTargetInputs(
          totalPopulation: 5000,
          infants011AnnualTarget: 250,
          expectedPregnancy: 250,
          children1223AnnualTarget: 240,
          persons15PlusTarget: 2900,
        ),
        notes: 'Standard annual EPI allocation baseline',
      ),
    );
    await LocalStorageAdapter.setString(
      _kEpiTargets,
      jsonEncode(_epiAnnualTargets.map((t) => t.toJson()).toList()),
    );

    _fpRecords.clear();
    _fpRecords.addAll(ComprehensiveEvaluationData.fpRecords);
    await LocalStorageAdapter.setString(
        _kFp, jsonEncode(_fpRecords.map((f) => f.toJson()).toList()));

    _tbScreenings.clear();
    _tbScreenings.addAll(ComprehensiveEvaluationData.tbScreenings);
    await LocalStorageAdapter.setString(
        _kTb, jsonEncode(_tbScreenings.map((t) => t.toJson()).toList()));

    _htcRecords.clear();
    _htcRecords.addAll(ComprehensiveEvaluationData.htcRecords);
    await LocalStorageAdapter.setString(
        _kHtc, jsonEncode(_htcRecords.map((h) => h.toJson()).toList()));

    _syphilisTests.clear();
    _syphilisTests.addAll(ComprehensiveEvaluationData.syphilisTests);
    await LocalStorageAdapter.setString(
        _kSyphilis, jsonEncode(_syphilisTests.map((s) => s.toJson()).toList()));

    _stockItems.clear();
    _stockItems.addAll(ComprehensiveEvaluationData.stockItems);
    await LocalStorageAdapter.setString(
        _kStockItems, jsonEncode(_stockItems.map((s) => s.toJson()).toList()));

    _stockBatches.clear();
    _stockBatches.addAll(ComprehensiveEvaluationData.stockBatches);
    await LocalStorageAdapter.setString(_kStockBatches,
        jsonEncode(_stockBatches.map((b) => b.toJson()).toList()));

    _stockTransactions.clear();
    _stockTransactions.addAll(ComprehensiveEvaluationData.stockTransactions);
    await LocalStorageAdapter.setString(_kStockTx,
        jsonEncode(_stockTransactions.map((t) => t.toJson()).toList()));

    _claimDrafts.clear();
    final activeSeedFacName = _facility?.name.trim().isNotEmpty == true
        ? _facility!.name.trim()
        : (OnboardingService.instance.facility?.name.trim().isNotEmpty == true
            ? OnboardingService.instance.facility!.name.trim()
            : null);
    final activeSeedFacCode = _facility?.nhiaProviderCode.trim().isNotEmpty == true
        ? _facility!.nhiaProviderCode.trim()
        : (OnboardingService.instance.nhisConfig.hiCode.trim().isNotEmpty == true
            ? OnboardingService.instance.nhisConfig.hiCode.trim()
            : null);
    final isChpsSeed = _facility?.isChps == true ||
        OnboardingService.instance.facility?.tier.usesChpsWorkspace == true;
    _claimDrafts.addAll(
      ComprehensiveEvaluationData.claimDrafts.map((cd) {
        if (activeSeedFacName != null && activeSeedFacName.isNotEmpty) {
          return cd.copyWith(
            facilityName: activeSeedFacName,
            facilityCode: activeSeedFacCode ?? cd.facilityCode,
            facilityLevel:
                isChpsSeed ? 'Level A (CHPS)' : 'Level B1 (Health Centre)',
          );
        }
        return cd;
      }),
    );
    await LocalStorageAdapter.setString(
        _kClaims, jsonEncode(_claimDrafts.map((c) => c.toJson()).toList()));

    _financeTransactions.clear();
    _financeTransactions.addAll(ComprehensiveEvaluationData.financeTransactions);
    await LocalStorageAdapter.setString(_kFinance,
        jsonEncode(_financeTransactions.map((f) => f.toJson()).toList()));

    _facilityLabs.clear();
    _facilityFpPricing.clear();
    LocalStorageAdapter.removeItem(_kFacilityLabs);
    LocalStorageAdapter.removeItem(_kFacilityFpPricing);

    _clientInteractions.clear();
    LocalStorageAdapter.removeItem(_kClientInteractions);
  }

  Map<String, int> getEvaluationCounts() {
    return {
      'patients': _patients.length,
      'encounters': _encounters.length,
      'diagnosticOrders': _diagnosticOrders.length,
      'diagnosticResults': _diagnosticResults.length,
      'referrals': _referrals.length,
      'appointments': _appointments.length,
      'pregnancies': _pregnancies.length,
      'ancVisits': _ancVisits.length,
      'pncVisits': _pncVisits.length,
      'deliveries': _deliveries.length,
      'childRecords': _childRecords.length,
      'vaccineDoses': _vaccineDoses.length,
      'fpRecords': _fpRecords.length,
      'tbScreenings': _tbScreenings.length,
      'htcRecords': _htcRecords.length,
      'syphilisTests': _syphilisTests.length,
      'stockItems': _stockItems.length,
      'stockBatches': _stockBatches.length,
      'claimDrafts': _claimDrafts.length,
    };
  }

  /// Removes the practice dataset while preserving the real facility setup,
  /// staff accounts, active session, and device key material.  Training tools
  /// must not make a configured clinical station look like a new device.
  Future<void> clearTrainingData() async {
    ClinicalLicenceAccess.instance.requireClinicalWrite();
    final facility = _facility;
    final workers = List<Worker>.from(_workers);
    final activeWorkerId = _activeWorker?.id;
    final environment = _safetyGate.environment;
    final facilityKey = LocalStorageAdapter.getFacilityKeyMaterial();

    await clearAll();

    _facility = facility;
    _workers
      ..clear()
      ..addAll(workers);
    _activeWorker =
        workers.where((worker) => worker.id == activeWorkerId).firstOrNull;
    if (facility != null) {
      await LocalStorageAdapter.setString(
          _kFacility, jsonEncode(facility.toJson()));
    }
    await LocalStorageAdapter.setString(
      _kWorkers,
      jsonEncode(workers.map((worker) => worker.toJson()).toList()),
    );
    if (activeWorkerId != null) {
      await LocalStorageAdapter.setString(_kActiveWorker, activeWorkerId);
    }
    if (facilityKey != null && facilityKey.isNotEmpty) {
      LocalStorageAdapter.setFacilityKeyMaterial(facilityKey);
    }
    await setOperationalEnvironment(environment);
  }

  @override
  Future<void> clearAll() async {
    ClinicalLicenceAccess.instance.requireClinicalWrite();
    _facility = null;
    _workers.clear();
    _activeWorker = null;
    _patients.clear();
    _encounters.clear();
    _diagnosticOrders.clear();
    _diagnosticResults.clear();
    _referrals.clear();
    _appointments.clear();
    _pregnancies.clear();
    _ancVisits.clear();
    _pncVisits.clear();
    _deliveries.clear();
    _childRecords.clear();
    _vaccineDoses.clear();
    _fpRecords.clear();
    _tbScreenings.clear();
    _htcRecords.clear();
    _syphilisTests.clear();
    _stockItems.clear();
    _stockBatches.clear();
    _stockTransactions.clear();
    _claimDrafts.clear();
    _auditLog.clear();
    _facilityLabs.clear();
    _facilityFpPricing.clear();
    _financeTransactions.clear();
    _clientInteractions.clear();
    LocalStorageAdapter.removeItem(_kFacilityFpPricing);
    LocalStorageAdapter.removeItem(_kClientInteractions);

    await LocalStorageAdapter.clear();
    await setOperationalEnvironment(
        OperationalEnvironment.approvedClinicalOperation);
  }

  // --- Sub-Repositories ---

  @override
  FacilityRepository get facility => _FacilityRepo(this);

  @override
  WorkerRepository get workers => _WorkerRepo(this);

  @override
  PatientRepository get patients => _PatientRepo(this);

  @override
  EncounterRepository get encounters => _EncounterRepo(this);

  @override
  DiagnosticsRepository get diagnostics => _DiagnosticsRepo(this);

  @override
  ReferralRepository get referrals => _ReferralRepo(this);

  @override
  AppointmentRepository get appointments => _AppointmentRepo(this);

  @override
  MaternalRepository get maternal => _MaternalRepo(this);

  @override
  ChildHealthRepository get childHealth => _ChildHealthRepo(this);

  @override
  FamilyPlanningRepository get familyPlanning => _FpRepo(this);

  @override
  ScreeningRepository get screening => _ScreeningRepo(this);

  @override
  InventoryRepository get inventory => _InventoryRepo(this);

  @override
  FinanceRepository get finance => _FinanceRepo(this);

  @override
  NhisClaimsRepository get nhisClaims => _NhisClaimsRepo(this);

  @override
  ReportRepository get reports => _ReportRepo(this);

  @override
  ExchangeRepository get exchange => _ExchangeRepo(this);

  Future<List<FacilityLabTest>> getFacilityLabs() async {
    if (_facilityLabs.isEmpty) {
      _facilityLabs.addAll(FacilityLabTest.standardFacilityLabs);
      await LocalStorageAdapter.setString(_kFacilityLabs,
          jsonEncode(_facilityLabs.map((l) => l.toJson()).toList()));
    }
    return List.unmodifiable(_facilityLabs);
  }

  Future<FacilityLabTest> saveFacilityLab(FacilityLabTest test) async {
    ClinicalLicenceAccess.instance.requireClinicalWrite();
    final idx = _facilityLabs.indexWhere((t) => t.id == test.id);
    if (idx >= 0) {
      _facilityLabs[idx] = test;
    } else {
      _facilityLabs.add(test);
    }
    _logAudit(
      action: 'SAVE_FACILITY_LAB',
      entityType: 'FACILITY_LAB',
      entityId: test.id,
      details: {'name': test.name, 'charge': test.internalChargeGhs},
    );
    await LocalStorageAdapter.setString(_kFacilityLabs,
        jsonEncode(_facilityLabs.map((l) => l.toJson()).toList()));
    return test;
  }

  Future<void> resetFacilityLabs() async {
    ClinicalLicenceAccess.instance.requireClinicalWrite();
    _facilityLabs.clear();
    _facilityLabs.addAll(FacilityLabTest.standardFacilityLabs);
    _logAudit(
      action: 'RESET_FACILITY_LABS',
      entityType: 'FACILITY_LAB',
      entityId: 'ALL',
    );
    await LocalStorageAdapter.setString(_kFacilityLabs,
        jsonEncode(_facilityLabs.map((l) => l.toJson()).toList()));
  }

  Future<List<FacilityFpPricing>> getFacilityFpPricing() async {
    if (_facilityFpPricing.isEmpty) {
      _facilityFpPricing.addAll(FacilityFpPricing.standardPricing);
      await LocalStorageAdapter.setString(_kFacilityFpPricing,
          jsonEncode(_facilityFpPricing.map((p) => p.toJson()).toList()));
    }
    return List.unmodifiable(_facilityFpPricing);
  }

  Future<FacilityFpPricing> saveFacilityFpPricing(
      FacilityFpPricing item) async {
        ClinicalLicenceAccess.instance.requireClinicalWrite();
    final idx = _facilityFpPricing.indexWhere((p) => p.id == item.id);
    if (idx >= 0) {
      _facilityFpPricing[idx] = item;
    } else {
      _facilityFpPricing.add(item);
    }
    _logAudit(
      action: 'SAVE_FACILITY_FP_PRICING',
      entityType: 'FACILITY_FP_PRICING',
      entityId: item.id,
      details: {'commodity': item.commodityName, 'price': item.unitPriceGhs},
    );
    await LocalStorageAdapter.setString(_kFacilityFpPricing,
        jsonEncode(_facilityFpPricing.map((p) => p.toJson()).toList()));
    return item;
  }

  /// Enrol a signed staff profile without touching clinical collections.
  /// Two identity keys are written as one guarded operation; on a write
  /// failure, restore their exact previous persistent and in-memory values.
  /// Never replaces a different facility or an existing staff account.
  Future<void> installOfflineStaffEnrollment({
    required Facility facility,
    required Worker worker,
  }) async {
    final oldFacility = _facility;
    final oldWorkers = List<Worker>.from(_workers);
    final oldFacilityRaw = await LocalStorageAdapter.getString(_kFacility);
    final oldWorkersRaw = await LocalStorageAdapter.getString(_kWorkers);
    if (oldFacility != null && oldFacility.id != facility.id) {
      throw StateError('Another facility is enrolled on this device.');
    }
    if (_workers.any((w) => w.id == worker.id ||
        w.username.toLowerCase() == worker.username.toLowerCase())) {
      throw StateError('This staff account already exists on the device.');
    }
    try {
      if (oldFacility == null) {
        await this.facility.saveFacility(facility);
      }
      await workers.saveWorker(worker);
    } catch (_) {
      _facility = oldFacility;
      _workers
        ..clear()
        ..addAll(oldWorkers);
      if (oldFacilityRaw == null) {
        LocalStorageAdapter.removeItem(_kFacility);
      } else {
        await LocalStorageAdapter.setString(_kFacility, oldFacilityRaw);
      }
      if (oldWorkersRaw == null) {
        LocalStorageAdapter.removeItem(_kWorkers);
      } else {
        await LocalStorageAdapter.setString(_kWorkers, oldWorkersRaw);
      }
      rethrow;
    }
  }

  Future<void> resetFacilityFpPricing() async {
    ClinicalLicenceAccess.instance.requireClinicalWrite();
    _facilityFpPricing.clear();
    _facilityFpPricing.addAll(FacilityFpPricing.standardPricing);
    _logAudit(
      action: 'RESET_FACILITY_FP_PRICING',
      entityType: 'FACILITY_FP_PRICING',
      entityId: 'ALL',
    );
    await LocalStorageAdapter.setString(_kFacilityFpPricing,
        jsonEncode(_facilityFpPricing.map((p) => p.toJson()).toList()));
  }
}

// ==========================================
// Sub-repository implementations
// ==========================================

class _FacilityRepo implements FacilityRepository {
  final HealthCentreLocalStore _store;
  _FacilityRepo(this._store);

  @override
  Future<Facility?> getFacility() async => _store._facility;

  @override
  Future<Facility> saveFacility(Facility facility) async {
    ClinicalLicenceAccess.instance.requireClinicalWrite();
    _store._facility = facility;
    await LocalStorageAdapter.setString(
      HealthCentreLocalStore._kFacility,
      jsonEncode(facility.toJson()),
    );
    if (_store._claimDrafts.isNotEmpty) {
      for (int i = 0; i < _store._claimDrafts.length; i++) {
        final cd = _store._claimDrafts[i];
        _store._claimDrafts[i] = cd.copyWith(
          facilityName: facility.name,
          facilityCode: facility.nhiaProviderCode.trim().isNotEmpty
              ? facility.nhiaProviderCode.trim()
              : (cd.facilityCode ?? facility.id),
        );
      }
      await LocalStorageAdapter.setString(
        HealthCentreLocalStore._kClaims,
        jsonEncode(_store._claimDrafts.map((c) => c.toJson()).toList()),
      );
    }
    _store._logAudit(
      action: 'FACILITY_UPDATED',
      entityType: 'Facility',
      entityId: facility.id,
    );
    return facility;
  }
}

class _WorkerRepo implements WorkerRepository {
  final HealthCentreLocalStore _store;
  _WorkerRepo(this._store);

  @override
  Future<List<Worker>> getWorkers() async => List.unmodifiable(_store._workers);

  @override
  Future<Worker?> getActiveWorker() async => _store._activeWorker;

  @override
  Future<Worker?> authenticate(String username, String pin) async {
    final normUser = username.trim().toLowerCase();
    for (final w in _store._workers) {
      if (w.active && w.username.toLowerCase() == normUser && w.verifyPin(pin)) {
        await setActiveWorker(w);
        return w;
      }
    }
    return null;
  }

  @override
  Future<void> setActiveWorker(Worker? worker) async {
    _store._activeWorker = worker;
    if (worker != null) {
      await LocalStorageAdapter.setString(
        HealthCentreLocalStore._kActiveWorker,
        worker.id,
      );
    } else {
      LocalStorageAdapter.removeItem(HealthCentreLocalStore._kActiveWorker);
    }
  }

  @override
  Future<Worker> saveWorker(Worker worker) async {
    ClinicalLicenceAccess.instance.requireClinicalWrite();
    final idx = _store._workers.indexWhere((w) => w.id == worker.id);
    if (idx >= 0) {
      _store._workers[idx] = worker;
    } else {
      _store._workers.add(worker);
    }
    await LocalStorageAdapter.setString(
      HealthCentreLocalStore._kWorkers,
      jsonEncode(_store._workers.map((w) => w.toJson()).toList()),
    );
    return worker;
  }
}

class _PatientRepo implements PatientRepository {
  final HealthCentreLocalStore _store;
  _PatientRepo(this._store);

  @override
  Future<List<Patient>> getPatients({String? query}) async {
    if (query == null || query.trim().isEmpty) {
      return List.unmodifiable(_store._patients);
    }
    final q = query.trim().toLowerCase();
    return _store._patients.where((p) {
      return p.fullName.toLowerCase().contains(q) ||
          p.folderNumber.toLowerCase().contains(q) ||
          (p.phone ?? '').contains(q) ||
          (p.nhisNumber ?? '').contains(q) ||
          (p.mpiId ?? '').toLowerCase().contains(q) ||
          (p.ghanaCard ?? '').toLowerCase().contains(q);
    }).toList();
  }

  @override
  Future<Patient?> getPatientById(String id) async {
    final matches = _store._patients.where((p) => p.id == id);
    return matches.isNotEmpty ? matches.first : null;
  }

  @override
  Future<Patient> registerPatient(Patient patient) async {
    ClinicalLicenceAccess.instance.requireClinicalWrite();
    final idx = _store._patients.indexWhere((p) => p.id == patient.id);
    if (idx >= 0) {
      _store._patients[idx] = patient;
    } else {
      _store._patients.insert(0, patient);
    }
    await LocalStorageAdapter.setString(
      HealthCentreLocalStore._kPatients,
      jsonEncode(_store._patients.map((p) => p.toJson()).toList()),
    );
    _store._logAudit(
      action: idx >= 0 ? 'PATIENT_UPDATED' : 'PATIENT_REGISTERED',
      entityType: 'Patient',
      entityId: patient.id,
    );
    return patient;
  }

  @override
  Future<Patient?> findDuplicate(String fullName, String dateOfBirth) async {
    return Patient.findDuplicate(
      _store._patients,
      fullName: fullName,
      dateOfBirth: dateOfBirth,
    );
  }

  @override
  Future<List<MpiMatchCandidate>> matchCandidates({
    String? nationalId,
    String? name,
    String? phoneNumber,
    DateTime? dateOfBirth,
  }) async {
    final facilityId = _store._facility?.id ?? 'HC-CURRENT';
    final mpiIdentities = _store._patients.map(
      (p) => p.toMpiIdentity(facilityId: facilityId),
    );
    return buildMpiMatchCandidates(
      mpiIdentities,
      nationalId: nationalId,
      name: name,
      phoneNumber: phoneNumber,
      dateOfBirth: dateOfBirth,
    );
  }
}

class _EncounterRepo implements EncounterRepository {
  final HealthCentreLocalStore _store;
  _EncounterRepo(this._store);

  @override
  Future<List<Encounter>> getEncounters({String? patientId}) async {
    if (patientId != null) {
      return _store._encounters.where((e) => e.patientId == patientId).toList();
    }
    return List.unmodifiable(_store._encounters);
  }

  @override
  Future<Encounter?> getEncounterById(String id) async {
    final matches = _store._encounters.where((e) => e.id == id);
    return matches.isNotEmpty ? matches.first : null;
  }

  @override
  Future<Encounter> saveEncounter(Encounter encounter) async {
    ClinicalLicenceAccess.instance.requireClinicalWrite();
    final idx = _store._encounters.indexWhere((e) => e.id == encounter.id);
    if (idx >= 0) {
      _store._encounters[idx] = encounter;
    } else {
      _store._encounters.insert(0, encounter);
    }
    await LocalStorageAdapter.setString(
      HealthCentreLocalStore._kEncounters,
      jsonEncode(_store._encounters.map((e) => e.toJson()).toList()),
    );
    _store._logAudit(
      action: 'ENCOUNTER_SAVED',
      entityType: 'Encounter',
      entityId: encounter.id,
    );
    return encounter;
  }
}

class _DiagnosticsRepo implements DiagnosticsRepository {
  final HealthCentreLocalStore _store;
  _DiagnosticsRepo(this._store);

  Worker _requireDiagnosticsAccess(
    WorkerPermission permission,
    String action,
  ) {
    if (_store._facility?.capabilities.diagnostics != true) {
      throw StateError('Diagnostics is not authorised for this facility.');
    }
    final worker = _store._activeWorker;
    if (worker == null || !worker.active || !worker.hasPermission(permission)) {
      throw StateError('You are not authorised to $action.');
    }
    return worker;
  }

  void _validateOrderContext(DiagnosticOrder order) {
    if (!_store._patients.any((patient) => patient.id == order.patientId)) {
      throw StateError('The selected patient is no longer available.');
    }
    if (order.encounterId == null || order.encounterId!.trim().isEmpty) {
      throw const FormatException(
        'A diagnostic order must be linked to an existing patient encounter.',
      );
    }
    final encounter = _store._encounters
        .where((value) => value.id == order.encounterId)
        .cast<Encounter?>()
        .firstWhere((value) => value != null, orElse: () => null);
    if (encounter == null || encounter.patientId != order.patientId) {
      throw const FormatException(
        'The selected encounter does not belong to this patient.',
      );
    }
    if (order.tests.isEmpty) {
      throw const FormatException('Select at least one diagnostic test.');
    }
  }

  @override
  Future<List<DiagnosticOrder>> getOrders(
      {String? status, String? patientId}) async {
    var list = _store._diagnosticOrders.toList();
    if (patientId != null) {
      list = list.where((o) => o.patientId == patientId).toList();
    }
    if (status != null && status.isNotEmpty) {
      list = list.where((o) => o.status.code == status).toList();
    }
    return list;
  }

  @override
  Future<DiagnosticOrder?> getOrderById(String id) async {
    final m = _store._diagnosticOrders.where((o) => o.id == id);
    return m.isNotEmpty ? m.first : null;
  }

  @override
  Future<DiagnosticOrder> saveOrder(DiagnosticOrder order) async {
    ClinicalLicenceAccess.instance.requireClinicalWrite();
    _requireDiagnosticsAccess(
        WorkerPermission.diagnosticsOrder, 'order diagnostics');
    _validateOrderContext(order);
    final idx = _store._diagnosticOrders.indexWhere((o) => o.id == order.id);
    if (idx >= 0) {
      _store._diagnosticOrders[idx] = order;
    } else {
      _store._diagnosticOrders.insert(0, order);
    }
    await LocalStorageAdapter.setString(
      HealthCentreLocalStore._kDiagOrders,
      jsonEncode(_store._diagnosticOrders.map((o) => o.toJson()).toList()),
    );
    await _store.recordClientInteraction(order.patientId,
        module: 'diagnostics');
    _store._logAudit(
      action: idx >= 0 ? 'DIAG_ORDER_UPDATED' : 'DIAG_ORDER_CREATED',
      entityType: 'DiagnosticOrder',
      entityId: order.id,
    );
    return order;
  }

  @override
  Future<DiagnosticOrder> updateOrderStatus(
    String orderId,
    LabOrderStatus status, {
    String? accessionNumber,
    DateTime? collectedAt,
  }) async {
    ClinicalLicenceAccess.instance.requireClinicalWrite();
    _requireDiagnosticsAccess(
      status == LabOrderStatus.verified
          ? WorkerPermission.diagnosticsVerify
          : WorkerPermission.diagnosticsProcess,
      status == LabOrderStatus.verified
          ? 'verify diagnostic results'
          : 'process diagnostic specimens',
    );
    final order = await getOrderById(orderId);
    if (order == null) throw StateError('Diagnostic order not found: $orderId');

    final updated = order.copyWith(
      status: status,
      accessionNumber: accessionNumber ?? order.accessionNumber,
      sampleCollectedAt: collectedAt ??
          (status == LabOrderStatus.sampleCollected
              ? DateTime.now()
              : order.sampleCollectedAt),
    );
    return saveOrder(updated);
  }

  @override
  Future<List<DiagnosticResult>> getResults({String? patientId}) async {
    if (patientId != null) {
      return _store._diagnosticResults
          .where((r) => r.patientId == patientId)
          .toList();
    }
    return List.unmodifiable(_store._diagnosticResults);
  }

  @override
  Future<DiagnosticResult?> getResultByOrderId(String orderId) async {
    final m = _store._diagnosticResults.where((r) => r.orderId == orderId);
    return m.isNotEmpty ? m.first : null;
  }

  @override
  Future<DiagnosticResult> saveResult(DiagnosticResult result) async {
    ClinicalLicenceAccess.instance.requireClinicalWrite();
    final worker = _requireDiagnosticsAccess(
      WorkerPermission.diagnosticsProcess,
      'enter diagnostic results',
    );
    if (result.isVerified) {
      throw const FormatException(
        'Results must be saved before a separate verification step.',
      );
    }
    if (result.technicianName.trim().isEmpty ||
        result.technicianName != worker.displayName) {
      throw const FormatException(
          'Result attribution must match the active worker.');
    }
    final order = await getOrderById(result.orderId);
    if (order == null ||
        order.patientId != result.patientId ||
        order.encounterId != result.encounterId) {
      throw const FormatException(
          'Result context does not match its diagnostic order.');
    }
    if (order.status != LabOrderStatus.sampleCollected &&
        order.status != LabOrderStatus.inProgress &&
        order.status != LabOrderStatus.completed) {
      throw const FormatException(
          'Collect the specimen before entering results.');
    }
    if (result.items.length != order.tests.length ||
        result.items.any((item) => item.resultValue.trim().isEmpty) ||
        result.items.any(
            (item) => !order.tests.any((test) => test.code == item.testCode))) {
      throw const FormatException(
        'Record an explicit result for every ordered test before saving.',
      );
    }
    final idx = _store._diagnosticResults.indexWhere((r) => r.id == result.id);
    if (idx >= 0) {
      _store._diagnosticResults[idx] = result;
    } else {
      _store._diagnosticResults.insert(0, result);
    }
    await LocalStorageAdapter.setString(
      HealthCentreLocalStore._kDiagResults,
      jsonEncode(_store._diagnosticResults.map((r) => r.toJson()).toList()),
    );

    // Also update order status to completed/verified
    await updateOrderStatus(result.orderId, LabOrderStatus.completed);
    await _store.recordClientInteraction(result.patientId,
        module: 'diagnostics');

    _store._logAudit(
      action: 'DIAG_RESULT_SAVED',
      entityType: 'DiagnosticResult',
      entityId: result.id,
    );
    return result;
  }

  @override
  Future<DiagnosticResult> verifyResult(
      String resultId, String verifierName) async {
    final worker = _requireDiagnosticsAccess(
      WorkerPermission.diagnosticsVerify,
      'verify diagnostic results',
    );
    if (verifierName != worker.displayName) {
      throw const FormatException(
          'Verification attribution must match the active worker.');
    }
    final idx = _store._diagnosticResults.indexWhere((r) => r.id == resultId);
    if (idx < 0) throw StateError('Diagnostic result not found: $resultId');

    final res = _store._diagnosticResults[idx];
    if (res.isVerified) return res;
    final verified = res.copyWith(
      isVerified: true,
      verifiedBy: verifierName,
      verifiedAt: DateTime.now(),
    );
    _store._diagnosticResults[idx] = verified;
    await LocalStorageAdapter.setString(
      HealthCentreLocalStore._kDiagResults,
      jsonEncode(_store._diagnosticResults.map((r) => r.toJson()).toList()),
    );
    await updateOrderStatus(res.orderId, LabOrderStatus.verified);
    await _store.recordClientInteraction(verified.patientId,
        module: 'diagnostics');
    _store._logAudit(
      action: 'DIAG_RESULT_VERIFIED',
      entityType: 'DiagnosticResult',
      entityId: verified.id,
    );
    return verified;
  }
}

class _ReferralRepo implements ReferralRepository {
  final HealthCentreLocalStore _store;
  _ReferralRepo(this._store);

  @override
  Future<List<ClinicalReferral>> getReferrals() async =>
      List.unmodifiable(_store._referrals);

  @override
  Future<ClinicalReferral> saveReferral(ClinicalReferral referral) async {
    ClinicalLicenceAccess.instance.requireClinicalWrite();
    final idx = _store._referrals.indexWhere((r) => r.id == referral.id);
    if (idx >= 0) {
      _store._referrals[idx] = referral;
    } else {
      _store._referrals.insert(0, referral);
    }
    await LocalStorageAdapter.setString(
      HealthCentreLocalStore._kReferrals,
      jsonEncode(_store._referrals.map((r) => r.toJson()).toList()),
    );
    return referral;
  }
}

class _AppointmentRepo implements AppointmentRepository {
  final HealthCentreLocalStore _store;
  _AppointmentRepo(this._store);

  @override
  Future<List<ClinicalAppointment>> getAppointments() async =>
      List.unmodifiable(_store._appointments);

  @override
  Future<ClinicalAppointment> saveAppointment(
      ClinicalAppointment appointment) async {
        ClinicalLicenceAccess.instance.requireClinicalWrite();
    if (!_store._patients
        .any((patient) => patient.id == appointment.patientId)) {
      throw StateError('The selected patient is no longer available.');
    }
    final duplicate = _store._appointments.any(
      (existing) =>
          existing.id != appointment.id &&
          existing.status == 'SCHEDULED' &&
          appointment.status == 'SCHEDULED' &&
          existing.patientId == appointment.patientId &&
          existing.service == appointment.service &&
          existing.scheduledAt == appointment.scheduledAt,
    );
    if (duplicate) {
      throw StateError(
          'An active appointment already exists for this patient, service and time.');
    }
    final idx = _store._appointments.indexWhere((a) => a.id == appointment.id);
    if (idx >= 0) {
      _store._appointments[idx] = appointment;
    } else {
      _store._appointments.insert(0, appointment);
    }
    await LocalStorageAdapter.setString(
      HealthCentreLocalStore._kAppointments,
      jsonEncode(_store._appointments.map((a) => a.toJson()).toList()),
    );
    return appointment;
  }
}

class _MaternalRepo implements MaternalRepository {
  final HealthCentreLocalStore _store;
  _MaternalRepo(this._store);

  Worker _requireMaternalAccess(
    WorkerPermission permission,
    String action, {
    required bool capabilityEnabled,
  }) {
    if (!capabilityEnabled) {
      throw StateError(
          'This maternal service is not authorised for this facility.');
    }
    final worker = _store._activeWorker;
    if (worker == null || !worker.active || !worker.hasPermission(permission)) {
      throw StateError('You are not authorised to $action.');
    }
    return worker;
  }

  Worker _requireDeliveryAccess() {
    final worker = _store._activeWorker;
    if (worker == null || !worker.active) {
      throw StateError(
          'An active workstation user is required to record a delivery.');
    }
    return worker;
  }

  PregnancyRecord _requirePregnancyLink(String pregnancyId, String patientId) {
    final pregnancy = _store._pregnancies
        .where((item) => item.id == pregnancyId)
        .cast<PregnancyRecord?>()
        .firstWhere((item) => item != null, orElse: () => null);
    if (pregnancy == null || pregnancy.patientId != patientId) {
      throw const FormatException(
        'The selected maternal record is not linked to this patient.',
      );
    }
    return pregnancy;
  }

  @override
  Future<List<PregnancyRecord>> getPregnancies({String? patientId}) async {
    if (patientId != null) {
      return _store._pregnancies
          .where((p) => p.patientId == patientId)
          .toList();
    }
    return List.unmodifiable(_store._pregnancies);
  }

  @override
  Future<PregnancyRecord> savePregnancy(PregnancyRecord pregnancy) async {
    ClinicalLicenceAccess.instance.requireClinicalWrite();
    _requireMaternalAccess(
      WorkerPermission.maternalWrite,
      'register pregnancies',
      capabilityEnabled: _store._facility?.capabilities.anc == true,
    );
    final patient = _store._patients
        .where((item) => item.id == pregnancy.patientId)
        .cast<Patient?>()
        .firstWhere((item) => item != null, orElse: () => null);
    if (patient == null || patient.sex != 'Female' || patient.ageYears < 10) {
      throw const FormatException(
          'Select an eligible patient before registration.');
    }
    if (pregnancy.registeredDate
        .isAfter(DateTime.now().add(const Duration(days: 1)))) {
      throw const FormatException('Review the pregnancy registration date.');
    }
    DateTime? parseDate(String? raw) {
      if (raw == null || raw.trim().isEmpty) return null;
      final parsedIso = DateTime.tryParse(raw.trim());
      if (parsedIso != null) return parsedIso;
      final dmy =
          RegExp(r'^(\d{1,2})-(\d{1,2})-(\d{4})$').firstMatch(raw.trim());
      if (dmy != null) {
        final d = int.tryParse(dmy[1]!);
        final m = int.tryParse(dmy[2]!);
        final y = int.tryParse(dmy[3]!);
        if (d != null && m != null && y != null) return DateTime(y, m, d);
      }
      return null;
    }

    if (parseDate(pregnancy.lmpDate) == null ||
        parseDate(pregnancy.eddDate) == null) {
      throw const FormatException('Record valid LMP and EDD dates.');
    }
    if (pregnancy.gravida < 1 ||
        pregnancy.parity < 0 ||
        pregnancy.abortions < 0 ||
        pregnancy.parity + pregnancy.abortions > pregnancy.gravida) {
      throw const FormatException(
          'Review the obstetric history before saving.');
    }
    if (pregnancy.isHighRisk &&
        (pregnancy.highRiskFactors == null ||
            pregnancy.highRiskFactors!.trim().isEmpty)) {
      throw const FormatException('Record the reason for the high-risk flag.');
    }
    final duplicate = _store._pregnancies.any(
      (existing) =>
          existing.id != pregnancy.id &&
          existing.patientId == pregnancy.patientId &&
          existing.status == 'ACTIVE' &&
          existing.lmpDate == pregnancy.lmpDate &&
          existing.eddDate == pregnancy.eddDate,
    );
    if (duplicate) {
      throw StateError('This active pregnancy is already registered.');
    }
    final idx = _store._pregnancies.indexWhere((p) => p.id == pregnancy.id);
    if (idx >= 0) {
      _store._pregnancies[idx] = pregnancy;
    } else {
      _store._pregnancies.insert(0, pregnancy);
    }
    await LocalStorageAdapter.setString(
      HealthCentreLocalStore._kPregnancies,
      jsonEncode(_store._pregnancies.map((p) => p.toJson()).toList()),
    );
    await _store.recordClientInteraction(pregnancy.patientId,
        module: 'maternal');
    return pregnancy;
  }

  @override
  Future<List<AncVisit>> getAncVisits({String? pregnancyId}) async {
    if (pregnancyId != null) {
      return _store._ancVisits
          .where((a) => a.pregnancyId == pregnancyId)
          .toList();
    }
    return List.unmodifiable(_store._ancVisits);
  }

  @override
  Future<AncVisit> recordAncVisit(AncVisit visit) async {
    ClinicalLicenceAccess.instance.requireClinicalWrite();
    final worker = _requireMaternalAccess(
      WorkerPermission.maternalWrite,
      'record ANC visits',
      capabilityEnabled: _store._facility?.capabilities.anc == true,
    );
    final pregnancy = _requirePregnancyLink(visit.pregnancyId, visit.patientId);
    if (visit.workerId != worker.id) {
      throw StateError('ANC visit attribution must match the active worker.');
    }
    if (pregnancy.status != 'ACTIVE') {
      throw const FormatException(
          'ANC visits can only be recorded for an active pregnancy.');
    }
    if (visit.visitNumber < 1 || visit.gestationalAgeWeeks < 1) {
      throw const FormatException(
          'Record a valid ANC visit number and gestational age.');
    }
    if (_store._ancVisits.any((existing) =>
        existing.id != visit.id &&
        existing.pregnancyId == visit.pregnancyId &&
        existing.visitNumber == visit.visitNumber &&
        existing.isExternalHistory == visit.isExternalHistory)) {
      throw StateError(
          'This ANC visit number is already recorded for the pregnancy.');
    }
    final idx = _store._ancVisits.indexWhere((a) => a.id == visit.id);
    if (idx >= 0) {
      _store._ancVisits[idx] = visit;
    } else {
      _store._ancVisits.insert(0, visit);
    }
    await LocalStorageAdapter.setString(
      HealthCentreLocalStore._kAnc,
      jsonEncode(_store._ancVisits.map((a) => a.toJson()).toList()),
    );
    if (!visit.isExternalHistory) {
      await _store.recordClientInteraction(visit.patientId, module: 'maternal');
    }
    return visit;
  }

  @override
  Future<List<PncVisit>> getPncVisits({String? pregnancyId}) async {
    if (pregnancyId != null) {
      return _store._pncVisits
          .where((p) => p.pregnancyId == pregnancyId)
          .toList();
    }
    return List.unmodifiable(_store._pncVisits);
  }

  @override
  Future<PncVisit> recordPncVisit(PncVisit visit) async {
    ClinicalLicenceAccess.instance.requireClinicalWrite();
    final worker = _requireMaternalAccess(
      WorkerPermission.maternalWrite,
      'record postnatal visits',
      capabilityEnabled: _store._facility?.capabilities.pnc == true,
    );
    _requirePregnancyLink(visit.pregnancyId, visit.patientId);
    if (visit.workerId != worker.id) {
      throw StateError('PNC visit attribution must match the active worker.');
    }
    if (visit.target == 'CHILD') {
      final linkedId = visit.linkedChildPatientId ??
          _store._deliveries
              .where((d) =>
                  d.pregnancyId == visit.pregnancyId &&
                  d.linkedChildId != null &&
                  d.linkedChildId!.trim().isNotEmpty)
              .map((d) => d.linkedChildId)
              .firstOrNull;
      if (linkedId == null || !_store._patients.any((p) => p.id == linkedId)) {
        throw UnsupportedError(
          'Newborn PNC capture is unavailable until a newborn patient identity can be linked to the delivery record.',
        );
      }
    }
    final idx = _store._pncVisits.indexWhere((p) => p.id == visit.id);
    if (idx >= 0) {
      _store._pncVisits[idx] = visit;
    } else {
      _store._pncVisits.insert(0, visit);
    }
    await LocalStorageAdapter.setString(
      HealthCentreLocalStore._kPnc,
      jsonEncode(_store._pncVisits.map((p) => p.toJson()).toList()),
    );
    await _store.recordClientInteraction(visit.patientId, module: 'maternal');
    return visit;
  }

  @override
  Future<List<DeliveryRecord>> getDeliveries({String? pregnancyId}) async {
    if (pregnancyId != null) {
      return _store._deliveries
          .where((d) => d.pregnancyId == pregnancyId)
          .toList();
    }
    return List.unmodifiable(_store._deliveries);
  }

  @override
  Future<DeliveryRecord> recordDelivery(DeliveryRecord delivery) async {
    ClinicalLicenceAccess.instance.requireClinicalWrite();
    final isExternal = delivery.isExternalDelivery;
    final worker = _requireDeliveryAccess();
    final pregnancy =
        _requirePregnancyLink(delivery.pregnancyId, delivery.patientId);
    if (delivery.workerId != worker.id) {
      throw StateError('Delivery attribution must match the active worker.');
    }
    if (pregnancy.status != 'ACTIVE') {
      throw const FormatException(
          'Delivery must be linked to an active pregnancy record.');
    }
    if (delivery.birthWeightKg <= 0 ||
        delivery.apgarScore1Min < 0 ||
        delivery.apgarScore1Min > 10 ||
        delivery.apgarScore5Min < 0 ||
        delivery.apgarScore5Min > 10 ||
        delivery.bloodLossMl < 0) {
      throw const FormatException(
          'Review required delivery observations before saving.');
    }
    if (_store._deliveries.any((existing) =>
        existing.id != delivery.id &&
        existing.pregnancyId == delivery.pregnancyId &&
        existing.deliveryDate == delivery.deliveryDate &&
        existing.deliveryTime == delivery.deliveryTime)) {
      throw StateError(
          'A delivery is already recorded for this pregnancy at that date and time.');
    }
    final idx = _store._deliveries.indexWhere((d) => d.id == delivery.id);
    if (idx >= 0) {
      _store._deliveries[idx] = delivery;
    } else {
      _store._deliveries.insert(0, delivery);
    }
    await LocalStorageAdapter.setString(
      HealthCentreLocalStore._kDeliveries,
      jsonEncode(_store._deliveries.map((d) => d.toJson()).toList()),
    );
    await _store.recordClientInteraction(delivery.patientId,
        module: 'maternal');
    _store._logAudit(
      action: isExternal ? 'EXTERNAL_DELIVERY_RECORDED' : 'DELIVERY_RECORDED',
      entityType: 'DeliveryRecord',
      entityId: delivery.id,
    );
    return delivery;
  }
}

class _ChildHealthRepo implements ChildHealthRepository {
  final HealthCentreLocalStore _store;
  _ChildHealthRepo(this._store);

  @override
  Future<List<ChildHealthRecord>> getChildRecords({String? patientId}) async {
    if (patientId != null) {
      return _store._childRecords
          .where((c) => c.patientId == patientId)
          .toList();
    }
    return List.unmodifiable(_store._childRecords);
  }

  @override
  Future<ChildHealthRecord> recordChildVisit(ChildHealthRecord record) async {
    ClinicalLicenceAccess.instance.requireClinicalWrite();
    final idx = _store._childRecords.indexWhere((c) => c.id == record.id);
    if (idx >= 0) {
      _store._childRecords[idx] = record;
    } else {
      _store._childRecords.insert(0, record);
    }
    await LocalStorageAdapter.setString(
      HealthCentreLocalStore._kChild,
      jsonEncode(_store._childRecords.map((c) => c.toJson()).toList()),
    );
    return record;
  }

  @override
  Future<List<VaccineDose>> getVaccineDoses({String? patientId}) async {
    if (patientId != null) {
      return _store._vaccineDoses
          .where((v) => v.patientId == patientId)
          .toList();
    }
    return List.unmodifiable(_store._vaccineDoses);
  }

  @override
  Future<VaccineDose> recordVaccineDose(VaccineDose dose) async {
    ClinicalLicenceAccess.instance.requireClinicalWrite();
    final idx = _store._vaccineDoses.indexWhere((v) => v.id == dose.id);
    if (idx >= 0) {
      _store._vaccineDoses[idx] = dose;
    } else {
      _store._vaccineDoses.insert(0, dose);
    }
    await LocalStorageAdapter.setString(
      HealthCentreLocalStore._kVaccines,
      jsonEncode(_store._vaccineDoses.map((v) => v.toJson()).toList()),
    );
    return dose;
  }

  @override
  Future<List<EpiAnnualTargets>> getEpiAnnualTargets({int? year}) async {
    if (year != null) {
      return List.unmodifiable(
        _store._epiAnnualTargets.where((t) => t.targetYear == year),
      );
    }
    return List.unmodifiable(_store._epiAnnualTargets);
  }

  @override
  Future<EpiAnnualTargets> saveEpiAnnualTargets(
      EpiAnnualTargets targets) async {
        ClinicalLicenceAccess.instance.requireClinicalWrite();
    _store._epiAnnualTargets.removeWhere(
        (t) => t.id == targets.id || t.targetYear == targets.targetYear);
    _store._epiAnnualTargets.add(targets);
    await LocalStorageAdapter.setString(
      HealthCentreLocalStore._kEpiTargets,
      jsonEncode(_store._epiAnnualTargets.map((t) => t.toJson()).toList()),
    );
    return targets;
  }

  @override
  Future<List<EpiSessionPlan>> getEpiSessionPlans({String? month}) async {
    if (month != null) {
      return List.unmodifiable(
        _store._epiSessionPlans.where((p) => p.plannedDate.startsWith(month)),
      );
    }
    return List.unmodifiable(_store._epiSessionPlans);
  }

  @override
  Future<EpiSessionPlan> saveEpiSessionPlan(EpiSessionPlan plan) async {
    ClinicalLicenceAccess.instance.requireClinicalWrite();
    _store._epiSessionPlans.removeWhere((p) => p.id == plan.id);
    _store._epiSessionPlans.add(plan);
    await LocalStorageAdapter.setString(
      HealthCentreLocalStore._kEpiPlans,
      jsonEncode(_store._epiSessionPlans.map((p) => p.toJson()).toList()),
    );
    return plan;
  }

  @override
  Future<List<EpiSessionExecution>> getEpiSessionExecutions(
      {String? month}) async {
    if (month != null) {
      return List.unmodifiable(
        _store._epiSessionExecutions
            .where((e) => e.actualDate.startsWith(month)),
      );
    }
    return List.unmodifiable(_store._epiSessionExecutions);
  }

  @override
  Future<EpiSessionExecution> recordEpiSessionExecution(
      EpiSessionExecution execution) async {
        ClinicalLicenceAccess.instance.requireClinicalWrite();
    _store._epiSessionExecutions.removeWhere((e) => e.id == execution.id);
    _store._epiSessionExecutions.add(execution);
    await LocalStorageAdapter.setString(
      HealthCentreLocalStore._kEpiExecs,
      jsonEncode(_store._epiSessionExecutions.map((e) => e.toJson()).toList()),
    );
    return execution;
  }
}

class _FpRepo implements FamilyPlanningRepository {
  final HealthCentreLocalStore _store;
  _FpRepo(this._store);

  @override
  Future<List<FpClientRecord>> getFpRecords({String? patientId}) async {
    if (patientId != null) {
      return _store._fpRecords.where((f) => f.patientId == patientId).toList();
    }
    return List.unmodifiable(_store._fpRecords);
  }

  @override
  Future<FpClientRecord> recordFpVisit(FpClientRecord record) async {
    ClinicalLicenceAccess.instance.requireClinicalWrite();
    final idx = _store._fpRecords.indexWhere((f) => f.id == record.id);
    if (idx >= 0) {
      _store._fpRecords[idx] = record;
    } else {
      _store._fpRecords.insert(0, record);
    }
    await LocalStorageAdapter.setString(
      HealthCentreLocalStore._kFp,
      jsonEncode(_store._fpRecords.map((f) => f.toJson()).toList()),
    );
    await _store.recordClientInteraction(record.patientId,
        module: 'family_planning');
    return record;
  }
}

class _ScreeningRepo implements ScreeningRepository {
  final HealthCentreLocalStore _store;
  _ScreeningRepo(this._store);

  @override
  Future<List<TbScreeningRecord>> getTbScreenings({String? patientId}) async {
    if (patientId != null) {
      return _store._tbScreenings
          .where((t) => t.patientId == patientId)
          .toList();
    }
    return List.unmodifiable(_store._tbScreenings);
  }

  @override
  Future<TbScreeningRecord> recordTbScreening(TbScreeningRecord record) async {
    ClinicalLicenceAccess.instance.requireClinicalWrite();
    final idx = _store._tbScreenings.indexWhere((t) => t.id == record.id);
    if (idx >= 0) {
      _store._tbScreenings[idx] = record;
    } else {
      _store._tbScreenings.insert(0, record);
    }
    await LocalStorageAdapter.setString(
      HealthCentreLocalStore._kTb,
      jsonEncode(_store._tbScreenings.map((t) => t.toJson()).toList()),
    );
    return record;
  }

  @override
  Future<List<HtcRecord>> getHtcRecords({String? patientId}) async {
    if (patientId != null) {
      return _store._htcRecords.where((h) => h.patientId == patientId).toList();
    }
    return List.unmodifiable(_store._htcRecords);
  }

  @override
  Future<HtcRecord> recordHtcTest(HtcRecord record) async {
    ClinicalLicenceAccess.instance.requireClinicalWrite();
    final idx = _store._htcRecords.indexWhere((h) => h.id == record.id);
    if (idx >= 0) {
      _store._htcRecords[idx] = record;
    } else {
      _store._htcRecords.insert(0, record);
    }
    await LocalStorageAdapter.setString(
      HealthCentreLocalStore._kHtc,
      jsonEncode(_store._htcRecords.map((h) => h.toJson()).toList()),
    );
    return record;
  }

  @override
  Future<List<SyphilisTestRecord>> getSyphilisTests({String? patientId}) async {
    if (patientId != null) {
      return _store._syphilisTests
          .where((s) => s.patientId == patientId)
          .toList();
    }
    return List.unmodifiable(_store._syphilisTests);
  }

  @override
  Future<SyphilisTestRecord> recordSyphilisTest(
      SyphilisTestRecord record) async {
        ClinicalLicenceAccess.instance.requireClinicalWrite();
    final idx = _store._syphilisTests.indexWhere((s) => s.id == record.id);
    if (idx >= 0) {
      _store._syphilisTests[idx] = record;
    } else {
      _store._syphilisTests.insert(0, record);
    }
    await LocalStorageAdapter.setString(
      HealthCentreLocalStore._kSyphilis,
      jsonEncode(_store._syphilisTests.map((s) => s.toJson()).toList()),
    );
    return record;
  }
}

class _InventoryRepo implements InventoryRepository {
  final HealthCentreLocalStore _store;
  _InventoryRepo(this._store);

  @override
  Future<List<StockItem>> getStockItems() async =>
      List.unmodifiable(_store._stockItems);

  @override
  Future<List<StockBatch>> getStockBatches({String? itemId}) async {
    if (itemId != null) {
      return _store._stockBatches.where((b) => b.itemId == itemId).toList();
    }
    return List.unmodifiable(_store._stockBatches);
  }

  @override
  Future<StockItem> saveStockItem(StockItem item) async {
    ClinicalLicenceAccess.instance.requireClinicalWrite();
    final idx = _store._stockItems.indexWhere((i) => i.id == item.id);
    if (idx >= 0) {
      _store._stockItems[idx] = item;
    } else {
      _store._stockItems.add(item);
    }
    _store._logAudit(
      action: 'SAVE_STOCK_ITEM',
      entityType: 'STOCK_ITEM',
      entityId: item.id,
      details: {'name': item.name, 'category': item.category.code},
    );
    await LocalStorageAdapter.setString(
      HealthCentreLocalStore._kStockItems,
      jsonEncode(_store._stockItems.map((i) => i.toJson()).toList()),
    );
    return item;
  }

  @override
  Future<bool> deleteStockItem(String itemId) async {
    ClinicalLicenceAccess.instance.requireClinicalWrite();
    final initialLength = _store._stockItems.length;
    _store._stockItems.removeWhere((i) => i.id == itemId);
    _store._stockBatches.removeWhere((b) => b.itemId == itemId);
    final removed = _store._stockItems.length < initialLength;
    if (removed) {
      _store._logAudit(
        action: 'DELETE_STOCK_ITEM',
        entityType: 'STOCK_ITEM',
        entityId: itemId,
        details: {'deletedItemId': itemId},
      );
      await LocalStorageAdapter.setString(
        HealthCentreLocalStore._kStockItems,
        jsonEncode(_store._stockItems.map((i) => i.toJson()).toList()),
      );
      await LocalStorageAdapter.setString(
        HealthCentreLocalStore._kStockBatches,
        jsonEncode(_store._stockBatches.map((b) => b.toJson()).toList()),
      );
    }
    return removed;
  }

  @override
  Future<void> seedStandardFormulary() async {
    ClinicalLicenceAccess.instance.requireClinicalWrite();
    for (final stdItem in ComprehensiveEvaluationData.stockItems) {
      final exists = _store._stockItems.any((i) =>
          i.id == stdItem.id ||
          i.name.trim().toLowerCase() == stdItem.name.trim().toLowerCase());
      if (!exists) {
        _store._stockItems.add(stdItem);
      }
    }
    for (final batch in ComprehensiveEvaluationData.stockBatches) {
      final batchExists = _store._stockBatches.any((b) => b.id == batch.id);
      if (!batchExists) {
        _store._stockBatches.add(batch);
      }
    }
    _store._logAudit(
      action: 'SEED_STANDARD_FORMULARY',
      entityType: 'STOCK_FORMULARY',
      entityId: 'STANDARD_CATALOG',
      details: {'itemCount': _store._stockItems.length},
    );
    await LocalStorageAdapter.setString(
      HealthCentreLocalStore._kStockItems,
      jsonEncode(_store._stockItems.map((i) => i.toJson()).toList()),
    );
    await LocalStorageAdapter.setString(
      HealthCentreLocalStore._kStockBatches,
      jsonEncode(_store._stockBatches.map((b) => b.toJson()).toList()),
    );
  }

  @override
  Future<int> seedCommodityGroups({
    required Set<String> groupIds,
    bool includeBatches = true,
  }) async {
    ClinicalLicenceAccess.instance.requireClinicalWrite();
    int count = 0;
    for (final group in StandardCommodityCatalog.groups) {
      if (!groupIds.contains(group.id) && !groupIds.contains('all')) continue;
      for (final catItem in group.items) {
        final exists = _store._stockItems.any(
          (i) =>
              i.id == catItem.id ||
              i.name.trim().toLowerCase() == catItem.name.trim().toLowerCase(),
        );
        if (!exists) {
          _store._stockItems.add(catItem.toStockItem());
          count++;
        }
        if (includeBatches) {
          final batch = catItem.toStockBatch(batchIdPrefix: 'seed');
          final batchExists = _store._stockBatches.any(
            (b) =>
                b.id == batch.id ||
                (b.itemId == catItem.id &&
                    b.batchNumber == catItem.defaultBatchNumber),
          );
          if (!batchExists) {
            _store._stockBatches.add(batch);
          }
        }
      }
    }
    _store._logAudit(
      action: 'SEED_COMMODITY_GROUPS',
      entityType: 'INVENTORY_CATALOG',
      entityId: groupIds.join(','),
      details: {'seededItems': count},
    );
    await LocalStorageAdapter.setString(
      HealthCentreLocalStore._kStockItems,
      jsonEncode(_store._stockItems.map((i) => i.toJson()).toList()),
    );
    await LocalStorageAdapter.setString(
      HealthCentreLocalStore._kStockBatches,
      jsonEncode(_store._stockBatches.map((b) => b.toJson()).toList()),
    );
    return count;
  }

  @override
  Future<StockBatch> receiveStock({
    required StockItem item,
    required String batchNumber,
    required String expiryDate,
    required int quantity,
    required String workerId,
  }) async {
    ClinicalLicenceAccess.instance.requireClinicalWrite();
    final batch = StockBatch(
      id: 'batch-${DateTime.now().microsecondsSinceEpoch}',
      itemId: item.id,
      batchNumber: batchNumber,
      expiryDate: expiryDate,
      quantityReceived: quantity,
      quantityRemaining: quantity,
    );
    _store._stockBatches.add(batch);
    if (!_store._stockItems.any((i) => i.id == item.id)) {
      _store._stockItems.add(item);
    }
    await LocalStorageAdapter.setString(
      HealthCentreLocalStore._kStockBatches,
      jsonEncode(_store._stockBatches.map((b) => b.toJson()).toList()),
    );
    await LocalStorageAdapter.setString(
      HealthCentreLocalStore._kStockItems,
      jsonEncode(_store._stockItems.map((i) => i.toJson()).toList()),
    );
    return batch;
  }

  @override
  Future<List<FefoAllocation>> dispenseStock({
    required String itemId,
    required int quantity,
    required String workerId,
    String? encounterId,
    String? patientId,
    required String idempotencyKey,
  }) async {
    ClinicalLicenceAccess.instance.requireClinicalWrite();
    final allocations = InventoryEngine.allocateFefo(
      _store._stockBatches,
      itemId,
      quantity,
    );

    for (final alloc in allocations) {
      final bIdx =
          _store._stockBatches.indexWhere((b) => b.id == alloc.batchId);
      if (bIdx >= 0) {
        final current = _store._stockBatches[bIdx];
        _store._stockBatches[bIdx] = current.copyWith(
          quantityRemaining: current.quantityRemaining - alloc.quantity,
        );
      }
    }
    await LocalStorageAdapter.setString(
      HealthCentreLocalStore._kStockBatches,
      jsonEncode(_store._stockBatches.map((b) => b.toJson()).toList()),
    );
    return allocations;
  }
}

class _NhisClaimsRepo implements NhisClaimsRepository {
  final HealthCentreLocalStore _store;
  _NhisClaimsRepo(this._store);

  @override
  Future<List<NhisClaimDraft>> getClaimDrafts() async {
    final activeFacName = _store._facility?.name.trim().isNotEmpty == true
        ? _store._facility!.name.trim()
        : (OnboardingService.instance.facility?.name.trim().isNotEmpty == true
            ? OnboardingService.instance.facility!.name.trim()
            : null);
    final activeFacCode = _store._facility?.nhiaProviderCode.trim().isNotEmpty == true
        ? _store._facility!.nhiaProviderCode.trim()
        : (OnboardingService.instance.nhisConfig.hiCode.trim().isNotEmpty == true
            ? OnboardingService.instance.nhisConfig.hiCode.trim()
            : null);
    if (activeFacName != null && activeFacName.isNotEmpty) {
      bool changed = false;
      for (int i = 0; i < _store._claimDrafts.length; i++) {
        final cd = _store._claimDrafts[i];
        if (cd.facilityName != activeFacName ||
            (activeFacCode != null && cd.facilityCode != activeFacCode)) {
          _store._claimDrafts[i] = cd.copyWith(
            facilityName: activeFacName,
            facilityCode: activeFacCode ?? cd.facilityCode,
          );
          changed = true;
        }
      }
      if (changed) {
        await LocalStorageAdapter.setString(
          HealthCentreLocalStore._kClaims,
          jsonEncode(_store._claimDrafts.map((c) => c.toJson()).toList()),
        );
      }
    }
    return List.unmodifiable(_store._claimDrafts);
  }

  @override
  Future<String> exportClaimLineListCsv() async {
    final csv = NhisClaimLineList.toCsv(_store._claimDrafts);
    _store._logAudit(
      action: 'EXPORT_NHIS_CLAIM_LINE_LIST',
      entityType: 'NHIS_CLAIM',
      entityId: 'line-list',
      details: {'claimCount': _store._claimDrafts.length},
    );
    return csv;
  }

  @override
  Future<String> exportClaimLineListXml({bool validatedOnly = true}) async {
    final facilityId = _store._facility?.id ?? 'HC-FAC-001';
    final facilityName = _store._facility?.name ?? 'Health Centre';
    final xml = NhisClaimLineList.toXml(
      _store._claimDrafts,
      facilityId: facilityId,
      facilityName: facilityName,
      validatedOnly: validatedOnly,
    );
    _store._logAudit(
      action: 'EXPORT_NHIS_CLAIM_LINE_LIST_XML',
      entityType: 'NHIS_CLAIM',
      entityId: 'line-list-xml',
      details: {
        'claimCount': _store._claimDrafts.length,
        'validatedOnly': validatedOnly,
      },
    );
    return xml;
  }

  @override
  Future<NhisClaimDraft> generateClaimDraft(
    Encounter encounter,
    Patient patient, {
    List<DiagnosticOrder>? labOrders,
  }) async {
    ClinicalLicenceAccess.instance.requireClinicalWrite();
    final facility = _store._facility;
    final isChps = facility?.isChps == true;
    final items = <NhisClaimItem>[];

    // 1. Consultation Tariff matched to facility accreditation (Level A for CHPS, Level B1 for Health Centre)
    if (isChps) {
      items.add(
        const NhisClaimItem(
          itemCode: 'SRV-OPD-A',
          description: 'Level A Outpatient Consultation (CHPS)',
          category: 'SERVICE',
          quantity: 1,
          unitPriceGhs: 12.0,
          totalAmountGhs: 12.0,
          isApprovedLevelA: true,
        ),
      );
    } else {
      items.add(
        const NhisClaimItem(
          itemCode: 'SRV-OPD-B1',
          description:
              'Level B1 Outpatient Consultation (Health Centre / Clinic)',
          category: 'SERVICE',
          quantity: 1,
          unitPriceGhs: 18.0,
          totalAmountGhs: 18.0,
          isApprovedLevelA: true,
        ),
      );
    }

    // 2. Add Diagnostic Investigations ordered during or linked to this encounter
    // For Health Centre (Level B1), include accredited facility laboratory investigations.
    // For CHPS (Level A), CHPS does not operate an accredited Level B1 diagnostic lab;
    // PoC rapid tests are covered under Primary Care Consultation and formal lab tests are referred.
    // Billing Level B1 lab investigations on a CHPS claim will trigger NHIA rejection.
    if (!isChps) {
      final linkedOrders = labOrders ??
          _store._diagnosticOrders
              .where((o) =>
                  o.encounterId == encounter.id || o.patientId == patient.id)
              .toList();

      for (final order in linkedOrders) {
        for (final test in order.tests) {
          if (test.nhisCovered) {
            items.add(
              NhisClaimItem(
                itemCode: test.code,
                description: '${test.shortLabel} (${test.display})',
                category: 'INVESTIGATION',
                quantity: 1,
                unitPriceGhs: test.nhisTariffGhs,
                totalAmountGhs: test.nhisTariffGhs,
                isApprovedLevelA: false,
              ),
            );
          }
        }
      }
    }

    // 3. Add Prescribed & Dispensed Medicines
    final messages = <String>[];
    String status = 'VALIDATED';

    for (final med in encounter.prescribedMedicines) {
      double unitPrice = (med.nhisTariff != null && med.nhisTariff! > 0)
          ? med.nhisTariff!
          : 0.50;
      if (unitPrice == 0.50) {
        if (med.medicineName.contains('Artemether')) unitPrice = 0.95;
        if (med.medicineName.contains('Paracetamol')) unitPrice = 0.15;
        if (med.medicineName.contains('Amoxicillin')) unitPrice = 0.85;
        if (med.medicineName.contains('Amlodipine')) unitPrice = 0.60;
        if (med.medicineName.contains('Metformin')) unitPrice = 0.45;
        if (med.medicineName.contains('Ciprofloxacin')) unitPrice = 1.20;
      }

      // Check Level A formulary restriction:
      // Medicines like Amlodipine, Metformin, Ciprofloxacin are Level B1 / C,
      // not approved for Level A CHPS claims.
      final isLevelB1Restricted = med.medicineName.contains('Amlodipine') ||
          med.medicineName.contains('Metformin') ||
          med.medicineName.contains('Ciprofloxacin');
      final isApprovedLevelA = !isLevelB1Restricted;

      if (isChps && !isApprovedLevelA) {
        messages.add(
          '${med.medicineName} is restricted to Level B1 and not reimbursable under CHPS claims. Claims will be rejected by NHIA.',
        );
        status = 'BLOCKED';
      }

      final qty = med.quantity > 0 ? med.quantity : 10;
      items.add(
        NhisClaimItem(
          itemCode: med.itemCode ?? med.medicineName,
          description: med.medicineName,
          category: 'MEDICINE',
          quantity: qty,
          unitPriceGhs: unitPrice,
          totalAmountGhs: unitPrice * qty,
          isApprovedLevelA: isApprovedLevelA,
        ),
      );
    }

    final totalGhs = items.fold(0.0, (sum, i) => sum + i.totalAmountGhs);

    if (patient.nhisNumber == null || patient.nhisNumber!.trim().isEmpty) {
      messages.add('Missing NHIS Card Number.');
      status = 'BLOCKED';
    }
    if (encounter.nhisCcc == null || encounter.nhisCcc!.trim().isEmpty) {
      messages.add(
          'Claim Check Code (CCC) is missing. Update CCC before submission.');
      if (status != 'BLOCKED') status = 'DRAFT';
    }

    final isFollowUp = encounter.caseClassification == 'RE_ATTENDANCE' ||
        encounter.caseClassification == 'FOLLOW_UP';

    // Consolidate claims for the same patient in the same week/month (episode) at the same facility level
    NhisClaimDraft? existingDraft;
    final expectedFacilityLevel =
        isChps ? 'Level A (CHPS)' : 'Level B1 (Health Centre)';
    for (final c in _store._claimDrafts) {
      if (c.patientId == patient.id &&
          c.validationStatus != 'SUBMITTED' &&
          c.facilityLevel == expectedFacilityLevel) {
        final sameMonth = c.visitDate.year == encounter.startedAt.year &&
            c.visitDate.month == encounter.startedAt.month;
        final withinSpell =
            encounter.startedAt.difference(c.visitDate).inDays.abs() <= 30;
        if (isFollowUp || (sameMonth && withinSpell)) {
          existingDraft = c;
          break;
        }
      }
    }

    if (existingDraft != null) {
      final updatedVisitDates =
          List<DateTime>.from(existingDraft.allVisitDates);
      final isSameDay = updatedVisitDates.any((d) =>
          d.year == encounter.startedAt.year &&
          d.month == encounter.startedAt.month &&
          d.day == encounter.startedAt.day);
      if (!isSameDay) {
        updatedVisitDates.add(encounter.startedAt);
        updatedVisitDates.sort();
      }

      final updatedEncounterIds =
          List<String>.from(existingDraft.allEncounterIds);
      if (!updatedEncounterIds.contains(encounter.id)) {
        updatedEncounterIds.add(encounter.id);
      }

      final consolidatedItems = List<NhisClaimItem>.from(existingDraft.items);
      for (final newItem in items) {
        if (newItem.category == 'SERVICE') {
          if (!isSameDay) {
            consolidatedItems.add(
              NhisClaimItem(
                itemCode: isChps ? 'SRV-OPD-A-REP' : 'SRV-OPD-B1-REP',
                description: isChps
                    ? 'Level A Repeat Attendance Consultation (CHPS)'
                    : 'Level B1 Repeat Attendance Consultation (Health Centre)',
                category: 'SERVICE',
                quantity: 1,
                unitPriceGhs: isChps ? 12.0 : 18.0,
                totalAmountGhs: isChps ? 12.0 : 18.0,
                isApprovedLevelA: true,
              ),
            );
          }
        } else {
          consolidatedItems.add(newItem);
        }
      }

      final consolidatedTotalGhs =
          consolidatedItems.fold(0.0, (sum, i) => sum + i.totalAmountGhs);

      final updatedMessages = [
        ...existingDraft.validationMessages,
        ...messages,
        if (!isSameDay)
          'Follow-up visit on ${encounter.startedAt.toIso8601String().substring(0, 10)} consolidated under Claim (Visit ${updatedVisitDates.length}).',
      ].toSet().toList();

      final consolidatedDraft = existingDraft.copyWith(
        attendanceType: 'REPEAT',
        visitDates: updatedVisitDates,
        encounterIds: updatedEncounterIds,
        items: consolidatedItems,
        totalClaimGhs: consolidatedTotalGhs,
        cccNumber: encounter.nhisCcc ?? existingDraft.cccNumber,
        validationStatus:
            status == 'BLOCKED' ? 'BLOCKED' : existingDraft.validationStatus,
        validationMessages: updatedMessages,
      );

      _store._logAudit(
        action: 'CONSOLIDATE_NHIS_CLAIM_FOLLOW_UP',
        entityType: 'NHIS_CLAIM',
        entityId: consolidatedDraft.id,
        details: {
          'patientId': patient.id,
          'visitCount': updatedVisitDates.length,
          'totalGhs': consolidatedTotalGhs,
        },
      );

      return saveClaimDraft(consolidatedDraft);
    }

    final primaryDiagCode = (encounter.icd10Code != null &&
            encounter.icd10Code!.trim().isNotEmpty)
        ? encounter.icd10Code!
        : 'B54';
    final primaryDiagName = encounter.diagnosis.trim().isNotEmpty
        ? encounter.diagnosis
        : (encounter.assessment.trim().isNotEmpty
            ? encounter.assessment
            : 'Outpatient Consultation');

    final draft = NhisClaimDraft(
      id: 'clm-${DateTime.now().microsecondsSinceEpoch}',
      encounterId: encounter.id,
      patientId: patient.id,
      patientFullName: patient.fullName,
      nhisNumber: patient.nhisNumber ?? 'PENDING',
      cccNumber: encounter.nhisCcc,
      visitDate: encounter.startedAt,
      visitDates: [encounter.startedAt],
      encounterIds: [encounter.id],
      primaryDiagnosisCode: primaryDiagCode,
      primaryDiagnosisName: primaryDiagName,
      gdrgCandidate: isChps
          ? 'OPD-A-$primaryDiagCode'
          : 'OPD-B1-$primaryDiagCode',
      items: items,
      totalClaimGhs: totalGhs,
      validationStatus: status,
      validationMessages: messages.isEmpty
          ? [
              isChps
                  ? 'Level A CHPS claim validated and tariffs verified against CHPS accredited schedule.'
                  : 'Level B1 Health Centre claim validated and tariffs verified.'
            ]
          : messages,
      externalSubmissionLocked: true,
      folderNumber: patient.folderNumber,
      dateOfBirth: patient.dateOfBirth,
      gender: patient.sex,
      facilityName: (facility?.name.trim().isNotEmpty == true
              ? facility!.name.trim()
              : (OnboardingService.instance.facility?.name.trim().isNotEmpty == true
                  ? OnboardingService.instance.facility!.name.trim()
                  : (isChps ? 'CHPS Compound' : 'Health Centre'))),
      facilityCode: (facility?.nhiaProviderCode.trim().isNotEmpty == true
              ? facility!.nhiaProviderCode.trim()
              : (OnboardingService.instance.nhisConfig.hiCode.trim().isNotEmpty == true
                  ? OnboardingService.instance.nhisConfig.hiCode.trim()
                  : (facility?.id ?? (isChps ? 'CHPS-FAC-01' : 'HC-FAC-01')))),
      facilityLevel: isChps ? 'Level A (CHPS)' : 'Level B1 (Health Centre)',
      attendanceType: isFollowUp ? 'REPEAT' : 'NEW',
    );

    return saveClaimDraft(draft);
  }

  @override
  Future<int> scanAndGenerateDraftsFromEncounters() async {
    final patientMap = {for (final p in _store._patients) p.id: p};
    final eligibleEncounters = _store._encounters.where((e) {
      if (e.isDraft) return false;
      final patient = patientMap[e.patientId];
      if (patient == null) return false;
      final sponsor = patient.sponsorType.trim().toUpperCase();
      final hasNhis = sponsor == 'NHIS' ||
          sponsor == 'INSURED' ||
          (patient.nhisNumber != null &&
              patient.nhisNumber!.trim().isNotEmpty &&
              patient.nhisNumber != 'NONE');
      return hasNhis;
    }).toList();

    int generatedCount = 0;
    for (final enc in eligibleEncounters) {
      final patient = patientMap[enc.patientId]!;
      final alreadyClaimed = _store._claimDrafts.any(
        (c) => c.encounterId == enc.id || c.allEncounterIds.contains(enc.id),
      );
      if (!alreadyClaimed) {
        await generateClaimDraft(enc, patient);
        generatedCount++;
      }
    }
    return generatedCount;
  }

  @override
  Future<NhisClaimDraft> saveClaimDraft(NhisClaimDraft draft) async {
    ClinicalLicenceAccess.instance.requireClinicalWrite();
    final idx = _store._claimDrafts.indexWhere((c) => c.id == draft.id);
    if (idx >= 0) {
      _store._claimDrafts[idx] = draft;
    } else {
      _store._claimDrafts.insert(0, draft);
    }
    await LocalStorageAdapter.setString(
      HealthCentreLocalStore._kClaims,
      jsonEncode(_store._claimDrafts.map((c) => c.toJson()).toList()),
    );
    return draft;
  }
}

class _ReportRepo implements ReportRepository {
  final HealthCentreLocalStore _store;
  _ReportRepo(this._store);

  ReportDraft _draft(String id, String title, String formCode, String period,
      String workerId, Map<String, int> values, String source) {
    return ReportDraft(
      id: '$id-$period',
      title: title,
      formCode: formCode,
      period: period,
      generatedAt: DateTime.now(),
      generatedByWorkerId: workerId,
      fields: values.entries
          .map((e) => ReportField(
                key: e.key,
                label: e.key,
                value: e.value,
                sourceRegister: source,
              ))
          .toList(),
    );
  }

  @override
  Future<ReportDraft> generateOpdReport(String period, String workerId) async =>
      GhsMonthlyReportEngine.generateOpdReport(
        period: period,
        workerId: workerId,
        patients: _store._patients,
        encounters: _store._encounters,
      );

  @override
  Future<ReportDraft> generateMaternalReport(
          String period, String workerId) async =>
      GhsMonthlyReportEngine.generateMaternalFormA(
        period: period,
        workerId: workerId,
        pregnancies: _store._pregnancies,
        ancVisits: _store._ancVisits,
        pncVisits: _store._pncVisits,
        deliveries: _store._deliveries,
      );

  @override
  Future<ReportDraft> generateEpiReport(String period, String workerId) async =>
      GhsMonthlyReportEngine.generateEpiReport(
        period: period,
        workerId: workerId,
        vaccineDoses: _store._vaccineDoses,
        childHealthRecords: _store._childRecords,
        patients: _store._patients,
        epiAnnualTargets: _store._epiAnnualTargets,
        epiSessionPlans: _store._epiSessionPlans,
        epiSessionExecutions: _store._epiSessionExecutions,
        facilityId: _store._facility?.id,
      );

  @override
  Future<ReportDraft> generateNutritionReport(
    String period,
    String workerId,
  ) async =>
      GhsMonthlyReportEngine.generateNutritionReport(
        period: period,
        workerId: workerId,
        patients: _store._patients,
        childHealthRecords: _store._childRecords,
      );

  @override
  Future<ReportDraft> generateFpReport(String period, String workerId) async =>
      GhsMonthlyReportEngine.generateFpReport(
        period: period,
        workerId: workerId,
        patients: _store._patients,
        fpRecords: _store._fpRecords,
        stockTransactions: _store._stockTransactions,
      );

  @override
  Future<ReportDraft> generateMalariaReport(
    String period,
    String workerId,
  ) async =>
      GhsMonthlyReportEngine.generateMalariaReport(
        period: period,
        workerId: workerId,
        patients: _store._patients,
        encounters: _store._encounters,
        stockTransactions: _store._stockTransactions,
      );

  @override
  Future<ReportDraft> generateLabReport(String period, String workerId) async =>
      _draft(
          'rep-lab',
          'Laboratory Register (Level B1)',
          'GHS-LAB-B1',
          period,
          workerId,
          {
            'ordersCount': _store._diagnosticOrders.length,
            'resultsCount': _store._diagnosticResults.length,
            'verifiedCount':
                _store._diagnosticResults.where((r) => r.isVerified).length,
          },
          'Laboratory Register');

  @override
  Future<ReportDraft> generateChoReport(String period, String workerId) async =>
      GhsMonthlyReportEngine.generateChoReport(
        period: period,
        workerId: workerId,
      );

  @override
  Future<ReportDraft> generateNtdReport(String period, String workerId) async =>
      GhsMonthlyReportEngine.generateNtdReport(
        period: period,
        workerId: workerId,
        patients: _store._patients,
        encounters: _store._encounters,
        screenings: _store._tbScreenings,
      );

  @override
  Future<ReportDraft> generateFpFormB2Report(
    String period,
    String workerId,
  ) async =>
      GhsMonthlyReportEngine.generateFpFormB2Report(
        period: period,
        workerId: workerId,
        patients: _store._patients,
        fpRecords: _store._fpRecords,
        stockTransactions: _store._stockTransactions,
      );

  @override
  Future<ReportDraft> generateHpReport(String period, String workerId) async =>
      GhsMonthlyReportEngine.generateHpReport(
        period: period,
        workerId: workerId,
      );

  @override
  Future<ReportDraft> generateHtcReport(String period, String workerId) async =>
      GhsMonthlyReportEngine.generateHtcReport(
        period: period,
        workerId: workerId,
        htcRecords: _store._htcRecords,
        patients: _store._patients,
      );
}

class _ExchangeRepo implements ExchangeRepository {
  final HealthCentreLocalStore _store;
  _ExchangeRepo(this._store);

  @override
  Future<ClinicOSExchangeBundle> exportClinicOSBundle({
    Set<String>? enabledModules,
  }) async {
    return ClinicOSExchangeBundle.create(
      facility: _store._facility ?? EvaluationFixtures.sampleFacility,
      worker: _store._activeWorker ?? EvaluationFixtures.sampleWorker,
      patientList: _store._patients,
      encounterList: _store._encounters,
      auditList: _store._auditLog,
      enabledModules: enabledModules,
    );
  }

  @override
  Future<int> importClinicOSBundle(ClinicOSExchangeBundle bundle) async {
    ClinicalLicenceAccess.instance.requireClinicalWrite();
    final existingPatientsMap =
        _store._patients.map((p) => p.toJson()).toList();
    final existingEncountersMap =
        _store._encounters.map((e) => e.toJson()).toList();

    const merger = OfflineExchangeMerger();
    final summary = merger.merge(
      existingPatients: existingPatientsMap,
      existingEncounters: existingEncountersMap,
      incomingPatients: bundle.patients,
      incomingEncounters: bundle.encounters,
    );

    _store._patients
      ..clear()
      ..addAll(existingPatientsMap.map((m) => Patient.fromJson(m)));

    _store._encounters
      ..clear()
      ..addAll(existingEncountersMap.map((m) => Encounter.fromJson(m)));

    await LocalStorageAdapter.setString(
      HealthCentreLocalStore._kPatients,
      jsonEncode(_store._patients.map((p) => p.toJson()).toList()),
    );
    await LocalStorageAdapter.setString(
      HealthCentreLocalStore._kEncounters,
      jsonEncode(_store._encounters.map((e) => e.toJson()).toList()),
    );

    _store._logAudit(
      action: 'IMPORT_CLINICOS_BUNDLE',
      entityType: 'EXCHANGE',
      entityId: 'BUNDLE',
      details: {
        'patientsInserted': summary.patientsInserted,
        'patientsUpdated': summary.patientsUpdated,
        'encountersInserted': summary.encountersInserted,
        'encountersSkipped': summary.encountersSkipped,
      },
    );

    return summary.patientsInserted + summary.patientsUpdated;
  }

  @override
  Future<String> exportEncryptedBundle({
    String? exchangePassphrase,
    Set<String>? enabledModules,
  }) async {
    final bundle = await exportClinicOSBundle(enabledModules: enabledModules);
    final facility = _store._facility ?? EvaluationFixtures.sampleFacility;
    final worker = _store._activeWorker ?? EvaluationFixtures.sampleWorker;

    final salt = utf8.encode(
      'healthos-district-exchange-${facility.district}',
    );
    final key = ClinicalStorageEncryption.deriveFacilityKey(
      facilityId: facility.id,
      masterSecret: exchangePassphrase ?? 'district-offline-exchange-key-2026',
      salt: salt,
    );

    final encrypted = EncryptedExchangeEnvelope.exportEncrypted(
      plaintextJson: bundle.toJsonString(pretty: false),
      facilityId: facility.id,
      facilityName: facility.name,
      workerId: worker.displayName,
      derivedKey: key,
      classification: ClinicalDataClassification.syntheticEvaluation,
    );

    _store._logAudit(
      action: 'EXPORT_ENCRYPTED_EXCHANGE_BUNDLE',
      entityType: 'EXCHANGE',
      entityId: 'ENC-BUNDLE-${bundle.exportedAt.millisecondsSinceEpoch}',
    );

    return encrypted;
  }

  @override
  Future<MergeSummary> importEncryptedBundle(
    String encryptedEnvelopeJson, {
    String? exchangePassphrase,
  }) async {
    ClinicalLicenceAccess.instance.requireClinicalWrite();
    final facility = _store._facility ?? EvaluationFixtures.sampleFacility;
    final salt = utf8.encode(
      'healthos-district-exchange-${facility.district}',
    );
    final key = ClinicalStorageEncryption.deriveFacilityKey(
      facilityId: facility.id,
      masterSecret: exchangePassphrase ?? 'district-offline-exchange-key-2026',
      salt: salt,
    );

    final decryptedJson = EncryptedExchangeEnvelope.decryptAndVerify(
      envelopeJsonString: encryptedEnvelopeJson,
      derivedKey: key,
      targetFacilityId: facility.id,
      allowCrossFacilityDistrictExchange: true,
      expectedClassification: ClinicalDataClassification.syntheticEvaluation,
    );

    final bundle = ClinicOSExchangeBundle.fromJson(
      jsonDecode(decryptedJson) as Map<String, dynamic>,
    );

    final existingPatientsMap =
        _store._patients.map((p) => p.toJson()).toList();
    final existingEncountersMap =
        _store._encounters.map((e) => e.toJson()).toList();

    const merger = OfflineExchangeMerger();
    final summary = merger.merge(
      existingPatients: existingPatientsMap,
      existingEncounters: existingEncountersMap,
      incomingPatients: bundle.patients,
      incomingEncounters: bundle.encounters,
    );

    _store._patients
      ..clear()
      ..addAll(existingPatientsMap.map((m) => Patient.fromJson(m)));

    _store._encounters
      ..clear()
      ..addAll(existingEncountersMap.map((m) => Encounter.fromJson(m)));

    await LocalStorageAdapter.setString(
      HealthCentreLocalStore._kPatients,
      jsonEncode(_store._patients.map((p) => p.toJson()).toList()),
    );
    await LocalStorageAdapter.setString(
      HealthCentreLocalStore._kEncounters,
      jsonEncode(_store._encounters.map((e) => e.toJson()).toList()),
    );

    _store._logAudit(
      action: 'IMPORT_ENCRYPTED_EXCHANGE_BUNDLE',
      entityType: 'EXCHANGE',
      entityId: 'ENC-BUNDLE',
      details: {
        'patientsInserted': summary.patientsInserted,
        'patientsUpdated': summary.patientsUpdated,
        'encountersInserted': summary.encountersInserted,
        'encountersSkipped': summary.encountersSkipped,
      },
    );

    return summary;
  }
}

class _FinanceRepo implements FinanceRepository {
  final HealthCentreLocalStore _store;
  _FinanceRepo(this._store);

  @override
  Future<List<FinanceTransaction>> getTransactions({
    DateTime? startDate,
    DateTime? endDate,
    FinanceType? type,
  }) async {
    var list = _store._financeTransactions.toList();
    if (startDate != null) {
      list = list.where((t) => !t.recordedAt.isBefore(startDate)).toList();
    }
    if (endDate != null) {
      list = list.where((t) => !t.recordedAt.isAfter(endDate)).toList();
    }
    if (type != null) {
      list = list.where((t) => t.type == type).toList();
    }
    list.sort((a, b) => b.recordedAt.compareTo(a.recordedAt));
    return List.unmodifiable(list);
  }

  @override
  Future<FinanceTransaction> recordTransaction(
    FinanceTransaction transaction,
  ) async {
    ClinicalLicenceAccess.instance.requireClinicalWrite();
    _store._financeTransactions.insert(0, transaction);
    _store._logAudit(
      action: 'RECORD_FINANCE_TRANSACTION',
      entityType: 'FINANCE_TRANSACTION',
      entityId: transaction.id,
      details: {
        'type': transaction.type.name,
        'category': transaction.category.label,
        'amount': transaction.amountGhs,
        'collectedBy': transaction.collectedBy ?? transaction.recordedBy,
        'recordedBy': transaction.recordedBy,
        if (transaction.workerId != null) 'workerId': transaction.workerId,
        if (transaction.patientId != null) 'patientId': transaction.patientId,
        if (transaction.encounterId != null)
          'encounterId': transaction.encounterId,
      },
    );
    await LocalStorageAdapter.setString(
      HealthCentreLocalStore._kFinance,
      jsonEncode(_store._financeTransactions.map((f) => f.toJson()).toList()),
    );
    return transaction;
  }

  @override
  Future<FinanceSummary> getSummary() async {
    return FinanceSummary.fromTransactions(_store._financeTransactions);
  }

  @override
  Future<String> exportTransactionsCsv() async {
    final csv = FinanceLedger.toCsv(_store._financeTransactions);
    _store._logAudit(
      action: 'EXPORT_FINANCE_LEDGER',
      entityType: 'FINANCE_LEDGER',
      entityId: 'csv',
      details: {'count': _store._financeTransactions.length},
    );
    return csv;
  }
}
