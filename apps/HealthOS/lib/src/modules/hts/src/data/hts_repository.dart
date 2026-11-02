import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../domain/hts_models.dart';
import '../domain/hts_logistics.dart';
import '../domain/hts_referral.dart';
import '../domain/hts_summary.dart';
import 'hts_fixtures.dart';

abstract class HtsRepository {
  Future<List<HtsPatientIdentity>> getPatients();
  Future<void> savePatient(HtsPatientIdentity patient);

  Future<List<HtsEpisode>> getEpisodes({String? facilityId});
  Future<HtsEpisode?> getEpisodeById(String id);
  Future<void> saveEpisode(HtsEpisode episode);

  Future<List<HtsKitLot>> getKitLots({String? facilityId});
  Future<void> saveKitLot(HtsKitLot lot);

  Future<List<HtsStockTransaction>> getStockTransactions({String? facilityId});
  Future<void> recordStockTransaction(HtsStockTransaction transaction);

  Future<List<HtsConfidentialReferral>> getReferrals({
    String? facilityId,
    bool? incoming,
  });
  Future<void> saveReferral(HtsConfidentialReferral referral);

  Future<HtsMonthlyConsumption?> getMonthlyConsumption({
    required String facilityId,
    required int year,
    required int month,
  });
  Future<void> saveMonthlyConsumption(HtsMonthlyConsumption consumption);

  Future<HtsMonthlyReport> generateMonthlyReport({
    required String facilityId,
    required String facilityName,
    required String subdistrict,
    required String district,
    required String region,
    required int year,
    required int month,
  });

  Future<void> resetEvaluationData(String facilityId);
}

/// Evaluation and persistent local repository for HTS using SharedPreferencesAsync.
/// Includes in-memory caching for synchronous responsiveness and immediate reactivity.
class HtsEvaluationRepository implements HtsRepository {
  final String storageNamespace;
  final bool enableDiskPersistence;
  final bool autoSeedFixtures;
  SharedPreferencesAsync? _prefs;

  // In-memory cache
  final List<HtsPatientIdentity> _patients = [];
  final List<HtsEpisode> _episodes = [];
  final List<HtsKitLot> _kitLots = [];
  final List<HtsStockTransaction> _stockTransactions = [];
  final List<HtsConfidentialReferral> _referrals = [];
  final List<HtsMonthlyConsumption> _monthlyConsumptions = [];
  bool _initialised = false;

  HtsEvaluationRepository({
    this.storageNamespace = 'healthos_hts_v1',
    this.enableDiskPersistence = true,
    this.autoSeedFixtures = false,
  });

  SharedPreferencesAsync? get _safePrefs {
    if (!enableDiskPersistence) return null;
    try {
      _prefs ??= SharedPreferencesAsync();
      return _prefs;
    } catch (_) {
      return null;
    }
  }

  String _key(String entity, String facilityId) =>
      '$storageNamespace:$entity:$facilityId';

  Future<void> init(String facilityId) async {
    if (_initialised) return;

    final prefs = _safePrefs;
    if (prefs != null) {
      // Load patients
      try {
        final rawPatients = await prefs.getString('${storageNamespace}:patients');
        if (rawPatients != null && rawPatients.isNotEmpty) {
          final list = (jsonDecode(rawPatients) as List<dynamic>)
              .map((e) => HtsPatientIdentity.fromJson(e as Map<String, dynamic>))
              .toList();
          _patients.clear();
          _patients.addAll(list);
        } else {
          _patients.clear();
          if (autoSeedFixtures) {
            _patients.addAll(HtsFixtures.initialPatients());
            await _savePatientsToDisk();
          }
        }
      } catch (_) {
        _patients.clear();
        if (autoSeedFixtures) {
          _patients.addAll(HtsFixtures.initialPatients());
        }
      }

      // Load Kit Lots
      try {
        final rawLots = await prefs.getString(_key('lots', facilityId));
        if (rawLots != null && rawLots.isNotEmpty) {
          final list = (jsonDecode(rawLots) as List<dynamic>)
              .map((e) => HtsKitLot.fromJson(e as Map<String, dynamic>))
              .toList();
          _kitLots.clear();
          _kitLots.addAll(list);
        } else {
          _kitLots.clear();
          _kitLots.addAll(HtsFixtures.initialKitLots(facilityId));
          await _saveLotsToDisk(facilityId);
        }
      } catch (_) {
        _kitLots.clear();
        _kitLots.addAll(HtsFixtures.initialKitLots(facilityId));
      }

      // Load Episodes
      try {
        final rawEpisodes = await prefs.getString(_key('episodes', facilityId));
        if (rawEpisodes != null && rawEpisodes.isNotEmpty) {
          final list = (jsonDecode(rawEpisodes) as List<dynamic>)
              .map((e) => HtsEpisode.fromJson(e as Map<String, dynamic>))
              .toList();
          _episodes.clear();
          _episodes.addAll(list);
        } else {
          _episodes.clear();
          if (autoSeedFixtures) {
            _episodes.addAll(HtsFixtures.initialEpisodes(facilityId));
            await _saveEpisodesToDisk(facilityId);
          }
        }
      } catch (_) {
        _episodes.clear();
        if (autoSeedFixtures) {
          _episodes.addAll(HtsFixtures.initialEpisodes(facilityId));
        }
      }

      // Load Referrals
      try {
        final rawReferrals = await prefs.getString('${storageNamespace}:referrals');
        if (rawReferrals != null && rawReferrals.isNotEmpty) {
          final list = (jsonDecode(rawReferrals) as List<dynamic>)
              .map((e) =>
                  HtsConfidentialReferral.fromJson(e as Map<String, dynamic>))
              .toList();
          _referrals.clear();
          _referrals.addAll(list);
        } else {
          _referrals.clear();
          if (autoSeedFixtures) {
            _referrals.addAll(HtsFixtures.initialReferrals(
              facilityId,
              'fac-health-centre-01',
            ));
            await _saveReferralsToDisk();
          }
        }
      } catch (_) {
        _referrals.clear();
        if (autoSeedFixtures) {
          _referrals.addAll(HtsFixtures.initialReferrals(
            facilityId,
            'fac-health-centre-01',
          ));
        }
      }

      // Load Stock Transactions
      try {
        final rawTx = await prefs.getString(_key('stock_tx', facilityId));
        if (rawTx != null && rawTx.isNotEmpty) {
          final list = (jsonDecode(rawTx) as List<dynamic>)
              .map((e) => HtsStockTransaction.fromJson(e as Map<String, dynamic>))
              .toList();
          _stockTransactions.clear();
          _stockTransactions.addAll(list);
        }
      } catch (_) {}

      // Load Monthly Consumptions
      try {
        final rawMc = await prefs.getString(_key('monthly_consumption', facilityId));
        if (rawMc != null && rawMc.isNotEmpty) {
          final list = (jsonDecode(rawMc) as List<dynamic>)
              .map((e) => HtsMonthlyConsumption.fromJson(e as Map<String, dynamic>))
              .toList();
          _monthlyConsumptions.clear();
          _monthlyConsumptions.addAll(list);
        }
      } catch (_) {}
    } else {
      _patients.clear();
      if (autoSeedFixtures) {
        _patients.addAll(HtsFixtures.initialPatients());
      }
      _kitLots.clear();
      _kitLots.addAll(HtsFixtures.initialKitLots(facilityId));
      _episodes.clear();
      if (autoSeedFixtures) {
        _episodes.addAll(HtsFixtures.initialEpisodes(facilityId));
      }
      _referrals.clear();
      if (autoSeedFixtures) {
        _referrals.addAll(HtsFixtures.initialReferrals(
          facilityId,
          'fac-health-centre-01',
        ));
      }
    }

    _initialised = true;
  }

  Future<void> _savePatientsToDisk() async {
    final prefs = _safePrefs;
    if (prefs == null) return;
    try {
      final raw = jsonEncode(_patients.map((p) => p.toJson()).toList());
      await prefs.setString('${storageNamespace}:patients', raw);
    } catch (_) {}
  }

  Future<void> _saveLotsToDisk(String facilityId) async {
    final prefs = _safePrefs;
    if (prefs == null) return;
    try {
      final raw = jsonEncode(_kitLots.map((l) => l.toJson()).toList());
      await prefs.setString(_key('lots', facilityId), raw);
    } catch (_) {}
  }

  Future<void> _saveEpisodesToDisk(String facilityId) async {
    final prefs = _safePrefs;
    if (prefs == null) return;
    try {
      final raw = jsonEncode(_episodes.map((e) => e.toJson()).toList());
      await prefs.setString(_key('episodes', facilityId), raw);
    } catch (_) {}
  }

  Future<void> _saveReferralsToDisk() async {
    final prefs = _safePrefs;
    if (prefs == null) return;
    try {
      final raw = jsonEncode(_referrals.map((r) => r.toJson()).toList());
      await prefs.setString('${storageNamespace}:referrals', raw);
    } catch (_) {}
  }

  Future<void> _saveStockTxToDisk(String facilityId) async {
    final prefs = _safePrefs;
    if (prefs == null) return;
    try {
      final raw = jsonEncode(_stockTransactions.map((t) => t.toJson()).toList());
      await prefs.setString(_key('stock_tx', facilityId), raw);
    } catch (_) {}
  }

  Future<void> _saveMonthlyConsumptionToDisk(String facilityId) async {
    final prefs = _safePrefs;
    if (prefs == null) return;
    try {
      final raw =
          jsonEncode(_monthlyConsumptions.map((m) => m.toJson()).toList());
      await prefs.setString(_key('monthly_consumption', facilityId), raw);
    } catch (_) {}
  }

  @override
  Future<List<HtsPatientIdentity>> getPatients() async {
    return List.unmodifiable(_patients);
  }

  @override
  Future<void> savePatient(HtsPatientIdentity patient) async {
    final index = _patients.indexWhere((p) => p.id == patient.id);
    if (index >= 0) {
      _patients[index] = patient;
    } else {
      _patients.add(patient);
    }
    await _savePatientsToDisk();
  }

  @override
  Future<List<HtsEpisode>> getEpisodes({String? facilityId}) async {
    if (facilityId == null) return List.unmodifiable(_episodes);
    return _episodes.where((e) => e.facilityId == facilityId).toList();
  }

  @override
  Future<HtsEpisode?> getEpisodeById(String id) async {
    for (final ep in _episodes) {
      if (ep.id == id) return ep;
    }
    return null;
  }

  @override
  Future<void> saveEpisode(HtsEpisode episode) async {
    // 1. Save episode
    final index = _episodes.indexWhere((e) => e.id == episode.id);
    if (index >= 0) {
      _episodes[index] = episode;
    } else {
      _episodes.add(episode);
    }
    await _saveEpisodesToDisk(episode.facilityId);

    // 2. Automated attempt-level stock association with idempotency
    for (final attempt in episode.attempts) {
      // Check if stock transaction already recorded for this physical attempt
      final alreadyRecorded = _stockTransactions.any(
        (t) => t.attemptId == attempt.id,
      );
      if (!alreadyRecorded) {
        // Record consumption transaction
        final tx = HtsStockTransaction(
          id: 'tx-${attempt.id}',
          facilityId: episode.facilityId,
          lotId: attempt.lotId,
          episodeId: episode.id,
          attemptId: attempt.id,
          kind: 'test_consumption',
          quantity: 1,
          reason: 'HTS assay ${attempt.position} for ${episode.registerRow.clientName}',
          authorisedBy: episode.createdBy,
          createdAt: DateTime.now(),
        );
        _stockTransactions.add(tx);

        // Decrement kit lot inventory
        final lotIndex = _kitLots.indexWhere((l) => l.id == attempt.lotId);
        if (lotIndex >= 0) {
          final lot = _kitLots[lotIndex];
          final newQty = (lot.quantityOnHand - 1) >= 0 ? lot.quantityOnHand - 1 : 0;
          _kitLots[lotIndex] = lot.copyWith(quantityOnHand: newQty);
        }
      }
    }
    await _saveStockTxToDisk(episode.facilityId);
    await _saveLotsToDisk(episode.facilityId);
  }

  @override
  Future<List<HtsKitLot>> getKitLots({String? facilityId}) async {
    if (facilityId == null) return List.unmodifiable(_kitLots);
    return _kitLots.where((l) => l.facilityId == facilityId).toList();
  }

  @override
  Future<void> saveKitLot(HtsKitLot lot) async {
    final index = _kitLots.indexWhere((l) => l.id == lot.id);
    if (index >= 0) {
      _kitLots[index] = lot;
    } else {
      _kitLots.add(lot);
    }
    await _saveLotsToDisk(lot.facilityId);
  }

  @override
  Future<List<HtsStockTransaction>> getStockTransactions({
    String? facilityId,
  }) async {
    if (facilityId == null) return List.unmodifiable(_stockTransactions);
    return _stockTransactions.where((t) => t.facilityId == facilityId).toList();
  }

  @override
  Future<void> recordStockTransaction(HtsStockTransaction transaction) async {
    _stockTransactions.add(transaction);
    // Apply inventory adjustment to the target lot
    final lotIndex = _kitLots.indexWhere((l) => l.id == transaction.lotId);
    if (lotIndex >= 0) {
      final lot = _kitLots[lotIndex];
      int updatedQty = lot.quantityOnHand;
      if (transaction.kind == 'receipt' || transaction.kind == 'adjustment_add') {
        updatedQty += transaction.quantity;
      } else {
        updatedQty -= transaction.quantity;
        if (updatedQty < 0) updatedQty = 0;
      }
      _kitLots[lotIndex] = lot.copyWith(quantityOnHand: updatedQty);
      await _saveLotsToDisk(lot.facilityId);
    }
    await _saveStockTxToDisk(transaction.facilityId);
  }

  @override
  Future<List<HtsConfidentialReferral>> getReferrals({
    String? facilityId,
    bool? incoming,
  }) async {
    if (facilityId == null) return List.unmodifiable(_referrals);
    if (incoming == true) {
      return _referrals
          .where((r) => r.destinationFacilityId == facilityId)
          .toList();
    } else if (incoming == false) {
      return _referrals
          .where((r) => r.sourceFacilityId == facilityId)
          .toList();
    }
    return _referrals
        .where((r) =>
            r.sourceFacilityId == facilityId ||
            r.destinationFacilityId == facilityId)
        .toList();
  }

  @override
  Future<void> saveReferral(HtsConfidentialReferral referral) async {
    final index = _referrals.indexWhere((r) => r.id == referral.id);
    if (index >= 0) {
      _referrals[index] = referral;
    } else {
      _referrals.add(referral);
    }
    await _saveReferralsToDisk();
  }

  @override
  Future<HtsMonthlyConsumption?> getMonthlyConsumption({
    required String facilityId,
    required int year,
    required int month,
  }) async {
    final found = _monthlyConsumptions.where(
      (m) =>
          m.facilityId == facilityId && m.year == year && m.month == month,
    );
    if (found.isNotEmpty) return found.first;

    // Dynamically compile consumption from lots, transactions and register
    final lots = await getKitLots(facilityId: facilityId);
    final txs = await getStockTransactions(facilityId: facilityId);
    final monthTxs = txs.where((t) {
      return t.createdAt.year == year && t.createdAt.month == month;
    }).toList();

    // Map unique products
    final products = [
      ('STANDARD_Q_HIV', 'Standard Q HIV 1/2 Rapid Test'),
      ('FIRST_RESPONSE_HIV', 'First Response HIV 1-2.0 Card'),
      ('ORAQUICK_HIV', 'OraQuick HIV Rapid Test'),
      ('ABBOTT_BIOLINE_HIV', 'Abbott / SD Bioline HIV 1/2 3.0'),
    ];

    final items = <HtsMonthlyConsumptionItem>[];
    for (final p in products) {
      final pLots = lots.where((l) => l.catalogueId == p.$1).toList();
      final currentPhysical =
          pLots.fold<int>(0, (sum, l) => sum + l.quantityOnHand);

      final pTxs = monthTxs.where((t) {
        final lot = lots.firstWhere((l) => l.id == t.lotId, orElse: () => pLots.isNotEmpty ? pLots.first : lots.first);
        return lot.catalogueId == p.$1;
      }).toList();

      final received = pTxs
          .where((t) => t.kind == 'receipt')
          .fold<int>(0, (sum, t) => sum + t.quantity);
      final used = pTxs
          .where((t) => t.kind == 'test_consumption' || t.kind == 'qc_consumption')
          .fold<int>(0, (sum, t) => sum + t.quantity);
      final wasted = pTxs
          .where((t) => t.kind == 'waste' || t.kind == 'expired')
          .fold<int>(0, (sum, t) => sum + t.quantity);

      // Beginning balance estimate
      final begBalance = currentPhysical + used + wasted - received;

      items.add(HtsMonthlyConsumptionItem(
        productId: p.$1,
        displayName: p.$2,
        beginningBalance: begBalance >= 0 ? begBalance : 50,
        received: received,
        used: used,
        wastedDamagedExpired: wasted,
        endingBalance: currentPhysical,
      ));
    }

    return HtsMonthlyConsumption(
      id: 'mc-$facilityId-$year-$month',
      facilityId: facilityId,
      facilityName: 'Health Facility',
      year: year,
      month: month,
      items: items,
      reportingWorker: 'In-Charge / Midwife',
    );
  }

  @override
  Future<void> saveMonthlyConsumption(HtsMonthlyConsumption consumption) async {
    final index = _monthlyConsumptions.indexWhere((m) => m.id == consumption.id);
    if (index >= 0) {
      _monthlyConsumptions[index] = consumption;
    } else {
      _monthlyConsumptions.add(consumption);
    }
    await _saveMonthlyConsumptionToDisk(consumption.facilityId);
  }

  @override
  Future<HtsMonthlyReport> generateMonthlyReport({
    required String facilityId,
    required String facilityName,
    required String subdistrict,
    required String district,
    required String region,
    required int year,
    required int month,
  }) async {
    final episodes = await getEpisodes(facilityId: facilityId);
    return HtsSummaryCompiler.compile(
      facilityName: facilityName,
      subdistrict: subdistrict,
      district: district,
      region: region,
      year: year,
      month: month,
      episodes: episodes,
    );
  }

  @override
  Future<void> resetEvaluationData(String facilityId) async {
    _patients.clear();
    _patients.addAll(HtsFixtures.initialPatients());
    await _savePatientsToDisk();

    _kitLots.clear();
    _kitLots.addAll(HtsFixtures.initialKitLots(facilityId));
    await _saveLotsToDisk(facilityId);

    _episodes.clear();
    _episodes.addAll(HtsFixtures.initialEpisodes(facilityId));
    await _saveEpisodesToDisk(facilityId);

    _referrals.clear();
    _referrals.addAll(HtsFixtures.initialReferrals(
      facilityId,
      'fac-health-centre-01',
    ));
    await _saveReferralsToDisk();

    _stockTransactions.clear();
    await _saveStockTxToDisk(facilityId);

    _monthlyConsumptions.clear();
    await _saveMonthlyConsumptionToDisk(facilityId);
  }
}
