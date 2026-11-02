import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'fp_models.dart';

/// Physical inventory batch managed via FEFO rules for Family Planning.
class FpStockBatch {
  final String id;
  final String commodityRowId;
  final String batchNumber;
  final String expiryDate; // YYYY-MM-DD
  final double quantityRemaining;
  final double unitPriceCedis;
  final String issueSource; // 'ghs' or 'other'

  const FpStockBatch({
    required this.id,
    required this.commodityRowId,
    required this.batchNumber,
    required this.expiryDate,
    required this.quantityRemaining,
    this.unitPriceCedis = 0.0,
    this.issueSource = 'ghs',
  });

  bool isExpired(DateTime onDate) {
    try {
      final exp = DateTime.parse(expiryDate);
      return exp.isBefore(onDate);
    } catch (_) {
      return false;
    }
  }

  FpStockBatch copyWith({
    double? quantityRemaining,
  }) {
    return FpStockBatch(
      id: id,
      commodityRowId: commodityRowId,
      batchNumber: batchNumber,
      expiryDate: expiryDate,
      quantityRemaining: quantityRemaining ?? this.quantityRemaining,
      unitPriceCedis: unitPriceCedis,
      issueSource: issueSource,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'commodityRowId': commodityRowId,
    'batchNumber': batchNumber,
    'expiryDate': expiryDate,
    'quantityRemaining': quantityRemaining,
    'unitPriceCedis': unitPriceCedis,
    'issueSource': issueSource,
  };

  factory FpStockBatch.fromJson(Map<String, dynamic> json) => FpStockBatch(
    id: json['id'] as String? ?? '',
    commodityRowId: json['commodityRowId'] as String? ?? '',
    batchNumber: json['batchNumber'] as String? ?? '',
    expiryDate: json['expiryDate'] as String? ?? '',
    quantityRemaining: (json['quantityRemaining'] as num?)?.toDouble() ?? 0.0,
    unitPriceCedis: (json['unitPriceCedis'] as num?)?.toDouble() ?? 0.0,
    issueSource: json['issueSource'] as String? ?? 'ghs',
  );
}

/// Result of an automated FEFO allocation.
class FpAllocationResult {
  final String batchId;
  final String batchNumber;
  final String lotId;
  final double quantityAllocated;
  final String stockTransactionId;
  final String issueSource;
  final double unitPriceCedis;

  const FpAllocationResult({
    required this.batchId,
    required this.batchNumber,
    required this.lotId,
    required this.quantityAllocated,
    required this.stockTransactionId,
    required this.issueSource,
    required this.unitPriceCedis,
  });
}

/// Abstract contract for FP data persistence and FEFO inventory allocation.
abstract interface class FpRepository {
  Future<List<FpClientEnrollment>> getEnrollments({String? facilityId});
  Future<FpClientEnrollment?> getEnrollmentByPatientId(String patientId);
  Future<FpClientEnrollment?> getEnrollmentById(String enrollmentId);
  Future<void> saveEnrollment(FpClientEnrollment enrollment);

  Future<List<FpServiceContact>> getContacts({
    String? facilityId,
    String? enrollmentId,
    String? patientId,
  });
  Future<void> saveContact(FpServiceContact contact);

  Future<List<FpStockBatch>> getStockBatches({String? commodityRowId});
  Future<void> saveStockBatch(FpStockBatch batch);
  Future<List<FpAllocationResult>> allocateFefo({
    required String commodityRowId,
    required double quantity,
    required String workerId,
    required String patientId,
    DateTime? onDate,
  });
}

/// Synthetic stock batches for explicit test setup only.
///
/// No repository seeds these as on-hand inventory. A facility must record an
/// authorised receipt or opening balance before a commodity can be dispensed.
List<FpStockBatch> generateDefaultFpBatches() {
  return [
    const FpStockBatch(
      id: 'batch-say-01',
      commodityRowId: FpCommodityRow.dmpaScProviderAdmin,
      batchNumber: 'SAY-2027-04',
      expiryDate: '2027-04-30',
      quantityRemaining: 150,
      unitPriceCedis: 0.0,
    ),
    const FpStockBatch(
      id: 'batch-say-02',
      commodityRowId: FpCommodityRow.dmpaScSelfInject,
      batchNumber: 'SAY-SELF-27',
      expiryDate: '2027-06-30',
      quantityRemaining: 80,
      unitPriceCedis: 0.0,
    ),
    const FpStockBatch(
      id: 'batch-depo-01',
      commodityRowId: FpCommodityRow.dmpa150DepoProvera,
      batchNumber: 'DP-2027-09',
      expiryDate: '2027-09-30',
      quantityRemaining: 120,
      unitPriceCedis: 0.0,
    ),
    const FpStockBatch(
      id: 'batch-jadelle-01',
      commodityRowId: FpCommodityRow.jadelle,
      batchNumber: 'JAD-2028-11',
      expiryDate: '2028-11-30',
      quantityRemaining: 40,
      unitPriceCedis: 0.0,
    ),
    const FpStockBatch(
      id: 'batch-implanon-01',
      commodityRowId: FpCommodityRow.implanonNxt,
      batchNumber: 'IMP-2028-05',
      expiryDate: '2028-05-31',
      quantityRemaining: 45,
      unitPriceCedis: 0.0,
    ),
    const FpStockBatch(
      id: 'batch-mcondom-01',
      commodityRowId: FpCommodityRow.maleCondomLatex,
      batchNumber: 'MC-2027-06',
      expiryDate: '2027-06-30',
      quantityRemaining: 500,
      unitPriceCedis: 0.0,
    ),
    const FpStockBatch(
      id: 'batch-fcondom-01',
      commodityRowId: FpCommodityRow.femaleCondom,
      batchNumber: 'FC-2027-08',
      expiryDate: '2027-08-31',
      quantityRemaining: 200,
      unitPriceCedis: 0.0,
    ),
    const FpStockBatch(
      id: 'batch-microgynon-01',
      commodityRowId: FpCommodityRow.microgynon,
      batchNumber: 'MIC-2027-03',
      expiryDate: '2027-03-31',
      quantityRemaining: 250,
      unitPriceCedis: 0.0,
    ),
    const FpStockBatch(
      id: 'batch-microlut-01',
      commodityRowId: FpCommodityRow.microlut,
      batchNumber: 'MCL-2027-05',
      expiryDate: '2027-05-31',
      quantityRemaining: 180,
      unitPriceCedis: 0.0,
    ),
    const FpStockBatch(
      id: 'batch-ecp-01',
      commodityRowId: FpCommodityRow.emergencyContraceptivePills,
      batchNumber: 'ECP-2027-10',
      expiryDate: '2027-10-31',
      quantityRemaining: 60,
      unitPriceCedis: 0.0,
    ),
    const FpStockBatch(
      id: 'batch-iud-01',
      commodityRowId: FpCommodityRow.copperTcu380aIud,
      batchNumber: 'TCU-2029-12',
      expiryDate: '2029-12-31',
      quantityRemaining: 35,
      unitPriceCedis: 0.0,
    ),
    const FpStockBatch(
      id: 'batch-lng-01',
      commodityRowId: FpCommodityRow.lngIus,
      batchNumber: 'LNG-2029-07',
      expiryDate: '2029-07-31',
      quantityRemaining: 20,
      unitPriceCedis: 0.0,
    ),
  ];
}

/// In-memory implementation of FpRepository for tests and previews.
class MemoryFpRepository implements FpRepository {
  final Map<String, FpClientEnrollment> _enrollments = {};
  final List<FpServiceContact> _contacts = [];
  final List<FpStockBatch> _batches = [];

  MemoryFpRepository({List<FpStockBatch>? initialBatches}) {
    _batches.addAll(initialBatches ?? const []);
  }

  @override
  Future<List<FpClientEnrollment>> getEnrollments({String? facilityId}) async {
    if (facilityId == null) return _enrollments.values.toList();
    return _enrollments.values.where((e) => e.facilityId == facilityId).toList();
  }

  @override
  Future<FpClientEnrollment?> getEnrollmentByPatientId(String patientId) async {
    return _enrollments.values.where((e) => e.patientId == patientId).firstOrNull;
  }

  @override
  Future<FpClientEnrollment?> getEnrollmentById(String enrollmentId) async {
    return _enrollments[enrollmentId];
  }

  @override
  Future<void> saveEnrollment(FpClientEnrollment enrollment) async {
    _enrollments[enrollment.enrollmentId] = enrollment;
  }

  @override
  Future<List<FpServiceContact>> getContacts({
    String? facilityId,
    String? enrollmentId,
    String? patientId,
  }) async {
    var res = _contacts.toList();
    if (facilityId != null) res = res.where((c) => c.facilityId == facilityId).toList();
    if (enrollmentId != null) res = res.where((c) => c.enrollmentId == enrollmentId).toList();
    if (patientId != null) res = res.where((c) => c.patientId == patientId).toList();
    return res;
  }

  @override
  Future<void> saveContact(FpServiceContact contact) async {
    // Duplicate prevention: check idempotencyKey or existing contactId
    final existingIdx = _contacts.indexWhere(
      (c) => c.contactId == contact.contactId || (contact.idempotencyKey.isNotEmpty && c.idempotencyKey == contact.idempotencyKey),
    );
    if (existingIdx >= 0) {
      _contacts[existingIdx] = contact; // idempotent update
    } else {
      _contacts.add(contact);
    }
  }

  @override
  Future<List<FpStockBatch>> getStockBatches({String? commodityRowId}) async {
    if (commodityRowId == null) return _batches.toList();
    return _batches.where((b) => b.commodityRowId == commodityRowId).toList();
  }

  @override
  Future<void> saveStockBatch(FpStockBatch batch) async {
    final idx = _batches.indexWhere((b) => b.id == batch.id);
    if (idx >= 0) {
      _batches[idx] = batch;
    } else {
      _batches.add(batch);
    }
  }

  @override
  Future<List<FpAllocationResult>> allocateFefo({
    required String commodityRowId,
    required double quantity,
    required String workerId,
    required String patientId,
    DateTime? onDate,
  }) async {
    if (quantity <= 0) {
      throw ArgumentError('Allocation quantity must be greater than zero.');
    }
    final now = onDate ?? DateTime.now();
    // Filter active, non-expired batches for the given commodity
    final eligible = _batches
        .where((b) => b.commodityRowId == commodityRowId && b.quantityRemaining > 0 && !b.isExpired(now))
        .toList();

    // Sort by FEFO (earliest expiry first)
    eligible.sort((a, b) => a.expiryDate.compareTo(b.expiryDate));

    double remainingToAllocate = quantity;
    final allocations = <FpAllocationResult>[];

    for (final batch in eligible) {
      final take = batch.quantityRemaining >= remainingToAllocate
          ? remainingToAllocate
          : batch.quantityRemaining;

      final updatedBatch = batch.copyWith(quantityRemaining: batch.quantityRemaining - take);
      final idx = _batches.indexWhere((b) => b.id == batch.id);
      _batches[idx] = updatedBatch;

      allocations.add(FpAllocationResult(
        batchId: batch.id,
        batchNumber: batch.batchNumber,
        lotId: batch.batchNumber,
        quantityAllocated: take,
        stockTransactionId: 'tx-fp-${DateTime.now().millisecondsSinceEpoch}-${allocations.length}',
        issueSource: batch.issueSource,
        unitPriceCedis: batch.unitPriceCedis,
      ));

      remainingToAllocate -= take;
      if (remainingToAllocate <= 0) break;
    }

    if (remainingToAllocate > 0) {
      throw StateError('Insufficient in-date stock for commodity: $commodityRowId (Requested: $quantity, Short: $remainingToAllocate)');
    }

    return allocations;
  }
}

/// SharedPreferencesAsync implementation for persistent evaluation.
class FpEvaluationPrefsRepository implements FpRepository {
  final String storageNamespace;
  final SharedPreferencesAsync _prefs = SharedPreferencesAsync();
  final MemoryFpRepository _memoryFallback;

  FpEvaluationPrefsRepository({
    this.storageNamespace = 'healthos_fp_eval_v1',
  }) : _memoryFallback = MemoryFpRepository();

  String _enrollmentsKey(String? facilityId) => '$storageNamespace:enrollments:${facilityId ?? "all"}';
  String _contactsKey(String? facilityId) => '$storageNamespace:contacts:${facilityId ?? "all"}';
  String _batchesKey() => '$storageNamespace:batches';

  @override
  Future<List<FpClientEnrollment>> getEnrollments({String? facilityId}) async {
    final raw = await _prefs.getString(_enrollmentsKey(facilityId));
    if (raw == null) return _memoryFallback.getEnrollments(facilityId: facilityId);
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list.map((e) => FpClientEnrollment.fromJson(e as Map<String, dynamic>)).toList();
    } catch (_) {
      return _memoryFallback.getEnrollments(facilityId: facilityId);
    }
  }

  @override
  Future<FpClientEnrollment?> getEnrollmentByPatientId(String patientId) async {
    final all = await getEnrollments();
    return all.where((e) => e.patientId == patientId).firstOrNull;
  }

  @override
  Future<FpClientEnrollment?> getEnrollmentById(String enrollmentId) async {
    final all = await getEnrollments();
    return all.where((e) => e.enrollmentId == enrollmentId).firstOrNull;
  }

  @override
  Future<void> saveEnrollment(FpClientEnrollment enrollment) async {
    await _memoryFallback.saveEnrollment(enrollment);
    final all = await getEnrollments(facilityId: enrollment.facilityId);
    final idx = all.indexWhere((e) => e.enrollmentId == enrollment.enrollmentId);
    final updated = List<FpClientEnrollment>.from(all);
    if (idx >= 0) {
      updated[idx] = enrollment;
    } else {
      updated.add(enrollment);
    }
    await _prefs.setString(
      _enrollmentsKey(enrollment.facilityId),
      jsonEncode(updated.map((e) => e.toJson()).toList()),
    );
  }

  @override
  Future<List<FpServiceContact>> getContacts({
    String? facilityId,
    String? enrollmentId,
    String? patientId,
  }) async {
    final raw = await _prefs.getString(_contactsKey(facilityId));
    List<FpServiceContact> contacts;
    if (raw == null) {
      contacts = await _memoryFallback.getContacts(facilityId: facilityId);
    } else {
      try {
        final list = jsonDecode(raw) as List<dynamic>;
        contacts = list.map((e) => FpServiceContact.fromJson(e as Map<String, dynamic>)).toList();
      } catch (_) {
        contacts = await _memoryFallback.getContacts(facilityId: facilityId);
      }
    }
    if (enrollmentId != null) contacts = contacts.where((c) => c.enrollmentId == enrollmentId).toList();
    if (patientId != null) contacts = contacts.where((c) => c.patientId == patientId).toList();
    return contacts;
  }

  @override
  Future<void> saveContact(FpServiceContact contact) async {
    await _memoryFallback.saveContact(contact);
    final all = await getContacts(facilityId: contact.facilityId);
    final idx = all.indexWhere(
      (c) => c.contactId == contact.contactId || (contact.idempotencyKey.isNotEmpty && c.idempotencyKey == contact.idempotencyKey),
    );
    final updated = List<FpServiceContact>.from(all);
    if (idx >= 0) {
      updated[idx] = contact;
    } else {
      updated.add(contact);
    }
    await _prefs.setString(
      _contactsKey(contact.facilityId),
      jsonEncode(updated.map((c) => c.toJson()).toList()),
    );
  }

  @override
  Future<List<FpStockBatch>> getStockBatches({String? commodityRowId}) async {
    final raw = await _prefs.getString(_batchesKey());
    List<FpStockBatch> batches;
    if (raw == null) {
      batches = await _memoryFallback.getStockBatches();
      await _prefs.setString(_batchesKey(), jsonEncode(batches.map((b) => b.toJson()).toList()));
    } else {
      try {
        final list = jsonDecode(raw) as List<dynamic>;
        batches = list.map((e) => FpStockBatch.fromJson(e as Map<String, dynamic>)).toList();
      } catch (_) {
        batches = await _memoryFallback.getStockBatches();
      }
    }
    if (commodityRowId != null) {
      return batches.where((b) => b.commodityRowId == commodityRowId).toList();
    }
    return batches;
  }

  @override
  Future<void> saveStockBatch(FpStockBatch batch) async {
    await _memoryFallback.saveStockBatch(batch);
    final all = await getStockBatches();
    final idx = all.indexWhere((b) => b.id == batch.id);
    final updated = List<FpStockBatch>.from(all);
    if (idx >= 0) {
      updated[idx] = batch;
    } else {
      updated.add(batch);
    }
    await _prefs.setString(_batchesKey(), jsonEncode(updated.map((b) => b.toJson()).toList()));
  }

  @override
  Future<List<FpAllocationResult>> allocateFefo({
    required String commodityRowId,
    required double quantity,
    required String workerId,
    required String patientId,
    DateTime? onDate,
  }) async {
    // Rehydrate the allocator from durable evaluation storage on every issue.
    // Mutating only the memory fallback would otherwise issue stale stock
    // after an application restart.
    final allocator =
        MemoryFpRepository(initialBatches: await getStockBatches());
    final allocs = await allocator.allocateFefo(
      commodityRowId: commodityRowId,
      quantity: quantity,
      workerId: workerId,
      patientId: patientId,
      onDate: onDate,
    );
    final batches = await allocator.getStockBatches();
    await _prefs.setString(_batchesKey(), jsonEncode(batches.map((b) => b.toJson()).toList()));
    return allocs;
  }
}

