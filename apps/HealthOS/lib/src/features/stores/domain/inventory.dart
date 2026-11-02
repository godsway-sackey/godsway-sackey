import 'package:meta/meta.dart';

enum StockCategory {
  medicine('MEDICINE', 'Level B1 Essential Medicine'),
  consumable('CONSUMABLE', 'Clinical Consumable (Cotton, Gauze, Syringe)'),
  programmeCommodity('PROGRAM_COMMODITY', 'Programme Funded Commodity (LLIN, Vaccine, FP)'),
  labSupply('LAB_SUPPLY', 'Laboratory Reagents, Test Kits & Controls'),
  equipment('EQUIPMENT', 'Medical Equipment & Furniture (Clinic Assets)');

  final String code;
  final String label;
  const StockCategory(this.code, this.label);

  static StockCategory fromCode(String code) {
    final normalized = code.trim().toUpperCase();
    return StockCategory.values.firstWhere(
      (c) => c.code == normalized || c.name.toUpperCase() == normalized,
      orElse: () => StockCategory.medicine,
    );
  }
}

@immutable
class StockItem {
  final String id;
  final String name;
  final StockCategory category;
  final bool nhisEligible;
  final String unit; // 'tabs' | 'vials' | 'pieces' | 'sachets' | 'rolls'
  final int reorderLevel;

  const StockItem({
    required this.id,
    required this.name,
    this.category = StockCategory.medicine,
    this.nhisEligible = true,
    this.unit = 'units',
    this.reorderLevel = 20,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'category': category.code,
        'nhisEligible': nhisEligible,
        'unit': unit,
        'reorderLevel': reorderLevel,
      };

  factory StockItem.fromJson(Map<String, dynamic> json) => StockItem(
        id: json['id'] as String,
        name: json['name'] as String,
        category: StockCategory.fromCode(json['category'] as String? ?? ''),
        nhisEligible: json['nhisEligible'] as bool? ?? true,
        unit: json['unit'] as String? ?? 'units',
        reorderLevel: json['reorderLevel'] as int? ?? 20,
      );
}

@immutable
class StockBatch {
  final String id;
  final String itemId;
  final String batchNumber;
  final String expiryDate; // YYYY-MM-DD
  final int quantityReceived;
  final int quantityRemaining;

  const StockBatch({
    required this.id,
    required this.itemId,
    required this.batchNumber,
    required this.expiryDate,
    required this.quantityReceived,
    required this.quantityRemaining,
  });

  bool isExpired([DateTime? onDate]) {
    final expiry = DateTime.tryParse(expiryDate);
    if (expiry == null) return false;
    final compare = onDate ?? DateTime.now();
    return expiry.isBefore(compare);
  }

  int? daysUntilExpiry([DateTime? fromDate]) {
    final expiry = DateTime.tryParse(expiryDate);
    if (expiry == null) return null;
    final compare = fromDate ?? DateTime.now();
    final compareDate = DateTime(compare.year, compare.month, compare.day);
    final expDate = DateTime(expiry.year, expiry.month, expiry.day);
    return expDate.difference(compareDate).inDays;
  }

  bool isExpiringSoon({int days = 90, DateTime? fromDate}) {
    final d = daysUntilExpiry(fromDate);
    if (d == null) return false;
    return d >= 0 && d <= days;
  }

  StockBatch copyWith({int? quantityRemaining}) {
    return StockBatch(
      id: id,
      itemId: itemId,
      batchNumber: batchNumber,
      expiryDate: expiryDate,
      quantityReceived: quantityReceived,
      quantityRemaining: quantityRemaining ?? this.quantityRemaining,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'itemId': itemId,
        'batchNumber': batchNumber,
        'expiryDate': expiryDate,
        'quantityReceived': quantityReceived,
        'quantityRemaining': quantityRemaining,
      };

  factory StockBatch.fromJson(Map<String, dynamic> json) => StockBatch(
        id: json['id'] as String,
        itemId: json['itemId'] as String,
        batchNumber: json['batchNumber'] as String,
        expiryDate: json['expiryDate'] as String,
        quantityReceived: json['quantityReceived'] as int? ?? 0,
        quantityRemaining: json['quantityRemaining'] as int? ?? 0,
      );
}

enum StockTransactionType {
  receipt('RECEIPT'),
  dispense('DISPENSE'),
  adjustment('ADJUSTMENT'),
  returnToSupplier('RETURN');

  final String code;
  const StockTransactionType(this.code);

  static StockTransactionType fromCode(String code) {
    return StockTransactionType.values.firstWhere(
      (t) => t.code == code,
      orElse: () => StockTransactionType.receipt,
    );
  }
}

@immutable
class StockTransaction {
  final String id;
  final StockTransactionType type;
  final String itemId;
  final String batchId;
  final int quantity;
  final DateTime at;
  final String workerId;
  final String? encounterId;
  final String? patientId;
  final String idempotencyKey;

  const StockTransaction({
    required this.id,
    required this.type,
    required this.itemId,
    required this.batchId,
    required this.quantity,
    required this.at,
    required this.workerId,
    this.encounterId,
    this.patientId,
    required this.idempotencyKey,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.code,
        'itemId': itemId,
        'batchId': batchId,
        'quantity': quantity,
        'at': at.toIso8601String(),
        'workerId': workerId,
        if (encounterId != null) 'encounterId': encounterId,
        if (patientId != null) 'patientId': patientId,
        'idempotencyKey': idempotencyKey,
      };

  factory StockTransaction.fromJson(Map<String, dynamic> json) =>
      StockTransaction(
        id: json['id'] as String,
        type: StockTransactionType.fromCode(json['type'] as String? ?? ''),
        itemId: json['itemId'] as String,
        batchId: json['batchId'] as String,
        quantity: json['quantity'] as int? ?? 1,
        at: DateTime.tryParse(json['at'] as String? ?? '') ?? DateTime.now(),
        workerId: json['workerId'] as String,
        encounterId: json['encounterId'] as String?,
        patientId: json['patientId'] as String?,
        idempotencyKey: json['idempotencyKey'] as String? ?? 'idemp-default',
      );
}

@immutable
class FefoAllocation {
  final String batchId;
  final int quantity;

  const FefoAllocation({
    required this.batchId,
    required this.quantity,
  });
}

abstract final class InventoryEngine {
  static List<StockBatch> activeFefoBatches(
    List<StockBatch> batches,
    String itemId, [
    DateTime? onDate,
  ]) {
    final now = onDate ?? DateTime.now();
    return batches
        .where((b) => b.itemId == itemId && b.quantityRemaining > 0 && !b.isExpired(now))
        .toList()
      ..sort((a, b) => a.expiryDate.compareTo(b.expiryDate));
  }

  static List<FefoAllocation> allocateFefo(
    List<StockBatch> batches,
    String itemId,
    int quantity, [
    DateTime? onDate,
  ]) {
    if (quantity <= 0) {
      throw ArgumentError('Dispense quantity must be greater than zero.');
    }
    final active = activeFefoBatches(batches, itemId, onDate);
    final allocations = <FefoAllocation>[];
    int outstanding = quantity;

    for (final batch in active) {
      final allocated = batch.quantityRemaining >= outstanding
          ? outstanding
          : batch.quantityRemaining;
      allocations.add(FefoAllocation(batchId: batch.id, quantity: allocated));
      outstanding -= allocated;
      if (outstanding == 0) return allocations;
    }

    throw StateError('Insufficient in-date stock for this dispense.');
  }
}

