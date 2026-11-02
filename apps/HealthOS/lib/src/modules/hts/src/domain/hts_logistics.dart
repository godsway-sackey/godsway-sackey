import 'package:meta/meta.dart';

/// Test kit inventory lot stored in facility stores.
@immutable
class HtsKitLot {
  final String id;
  final String facilityId;
  final String catalogueId; // 'STANDARD_Q_HIV', 'ORAQUICK_HIV', 'ABBOTT_BIOLINE_HIV', 'FIRST_RESPONSE_HIV'
  final String displayName;
  final String lotNumber;
  final DateTime expiryDate;
  final String storageLocation;
  final int quantityOnHand;

  const HtsKitLot({
    required this.id,
    required this.facilityId,
    required this.catalogueId,
    required this.displayName,
    required this.lotNumber,
    required this.expiryDate,
    required this.storageLocation,
    required this.quantityOnHand,
  });

  bool get isExpired => expiryDate.isBefore(DateTime.now());

  HtsKitLot copyWith({
    String? id,
    String? facilityId,
    String? catalogueId,
    String? displayName,
    String? lotNumber,
    DateTime? expiryDate,
    String? storageLocation,
    int? quantityOnHand,
  }) {
    return HtsKitLot(
      id: id ?? this.id,
      facilityId: facilityId ?? this.facilityId,
      catalogueId: catalogueId ?? this.catalogueId,
      displayName: displayName ?? this.displayName,
      lotNumber: lotNumber ?? this.lotNumber,
      expiryDate: expiryDate ?? this.expiryDate,
      storageLocation: storageLocation ?? this.storageLocation,
      quantityOnHand: quantityOnHand ?? this.quantityOnHand,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'facilityId': facilityId,
        'catalogueId': catalogueId,
        'displayName': displayName,
        'lotNumber': lotNumber,
        'expiryDate': expiryDate.toIso8601String().split('T').first,
        'storageLocation': storageLocation,
        'quantityOnHand': quantityOnHand,
      };

  factory HtsKitLot.fromJson(Map<String, dynamic> json) => HtsKitLot(
        id: json['id'] as String,
        facilityId: json['facilityId'] as String,
        catalogueId: json['catalogueId'] as String,
        displayName: json['displayName'] as String? ?? 'HIV Test Kit',
        lotNumber: json['lotNumber'] as String,
        expiryDate: DateTime.tryParse(json['expiryDate'] as String? ?? '') ??
            DateTime.now().add(const Duration(days: 180)),
        storageLocation: json['storageLocation'] as String? ?? 'Cold Chain / Stores',
        quantityOnHand: json['quantityOnHand'] as int? ?? 0,
      );
}

/// Ledger transaction for HIV testing commodities.
/// Kinds: 'receipt', 'issue', 'test_consumption', 'qc_consumption', 'waste', 'expired', 'transfer', 'adjustment'.
@immutable
class HtsStockTransaction {
  final String id;
  final String facilityId;
  final String lotId;
  final String? episodeId;
  final String? attemptId; // Ensures idempotency: exactly one transaction per physical attempt
  final String kind;
  final int quantity; // Absolute quantity affected
  final String? reason;
  final String authorisedBy;
  final DateTime createdAt;

  const HtsStockTransaction({
    required this.id,
    required this.facilityId,
    required this.lotId,
    this.episodeId,
    this.attemptId,
    required this.kind,
    required this.quantity,
    this.reason,
    required this.authorisedBy,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'facilityId': facilityId,
        'lotId': lotId,
        if (episodeId != null) 'episodeId': episodeId,
        if (attemptId != null) 'attemptId': attemptId,
        'kind': kind,
        'quantity': quantity,
        if (reason != null) 'reason': reason,
        'authorisedBy': authorisedBy,
        'createdAt': createdAt.toIso8601String(),
      };

  factory HtsStockTransaction.fromJson(Map<String, dynamic> json) =>
      HtsStockTransaction(
        id: json['id'] as String,
        facilityId: json['facilityId'] as String,
        lotId: json['lotId'] as String,
        episodeId: json['episodeId'] as String?,
        attemptId: json['attemptId'] as String?,
        kind: json['kind'] as String,
        quantity: json['quantity'] as int,
        reason: json['reason'] as String?,
        authorisedBy: json['authorisedBy'] as String? ?? 'system',
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
            DateTime.now(),
      );
}

/// Commodity row in the Monthly Consumption Register.
@immutable
class HtsMonthlyConsumptionItem {
  final String productId;
  final String displayName;
  final int beginningBalance;
  final int received;
  final int used; // test_consumption + qc_consumption
  final int transfersIn;
  final int transfersOut;
  final int wastedDamagedExpired;
  final int adjustmentNet;
  final int endingBalance;

  const HtsMonthlyConsumptionItem({
    required this.productId,
    required this.displayName,
    required this.beginningBalance,
    required this.received,
    required this.used,
    this.transfersIn = 0,
    this.transfersOut = 0,
    this.wastedDamagedExpired = 0,
    this.adjustmentNet = 0,
    required this.endingBalance,
  });

  int get calculatedBalance =>
      beginningBalance +
      received +
      transfersIn -
      transfersOut -
      used -
      wastedDamagedExpired +
      adjustmentNet;

  int get discrepancy => calculatedBalance - endingBalance;

  bool get hasDiscrepancy => discrepancy != 0;

  Map<String, dynamic> toJson() => {
        'productId': productId,
        'displayName': displayName,
        'beginningBalance': beginningBalance,
        'received': received,
        'used': used,
        'transfersIn': transfersIn,
        'transfersOut': transfersOut,
        'wastedDamagedExpired': wastedDamagedExpired,
        'adjustmentNet': adjustmentNet,
        'endingBalance': endingBalance,
        'discrepancy': discrepancy,
      };

  factory HtsMonthlyConsumptionItem.fromJson(Map<String, dynamic> json) =>
      HtsMonthlyConsumptionItem(
        productId: json['productId'] as String,
        displayName: json['displayName'] as String,
        beginningBalance: json['beginningBalance'] as int? ?? 0,
        received: json['received'] as int? ?? 0,
        used: json['used'] as int? ?? 0,
        transfersIn: json['transfersIn'] as int? ?? 0,
        transfersOut: json['transfersOut'] as int? ?? 0,
        wastedDamagedExpired: json['wastedDamagedExpired'] as int? ?? 0,
        adjustmentNet: json['adjustmentNet'] as int? ?? 0,
        endingBalance: json['endingBalance'] as int? ?? 0,
      );
}

/// Photographed legacy format: Monthly Test Kit Consumption Register.
@immutable
class HtsMonthlyConsumption {
  final String id;
  final String facilityId;
  final String facilityName;
  final int year;
  final int month;
  final List<HtsMonthlyConsumptionItem> items;
  final String reportingWorker;
  final String? verifiedBy;
  final DateTime? verifiedAt;
  final String status; // 'draft' | 'verified' | 'submitted'

  const HtsMonthlyConsumption({
    required this.id,
    required this.facilityId,
    required this.facilityName,
    required this.year,
    required this.month,
    required this.items,
    required this.reportingWorker,
    this.verifiedBy,
    this.verifiedAt,
    this.status = 'draft',
  });

  bool get hasDiscrepancies => items.any((i) => i.hasDiscrepancy);

  Map<String, dynamic> toJson() => {
        'id': id,
        'facilityId': facilityId,
        'facilityName': facilityName,
        'year': year,
        'month': month,
        'items': items.map((i) => i.toJson()).toList(),
        'reportingWorker': reportingWorker,
        if (verifiedBy != null) 'verifiedBy': verifiedBy,
        if (verifiedAt != null) 'verifiedAt': verifiedAt!.toIso8601String(),
        'status': status,
      };

  factory HtsMonthlyConsumption.fromJson(Map<String, dynamic> json) =>
      HtsMonthlyConsumption(
        id: json['id'] as String,
        facilityId: json['facilityId'] as String,
        facilityName: json['facilityName'] as String,
        year: json['year'] as int,
        month: json['month'] as int,
        items: (json['items'] as List<dynamic>? ?? [])
            .map((i) =>
                HtsMonthlyConsumptionItem.fromJson(i as Map<String, dynamic>))
            .toList(),
        reportingWorker: json['reportingWorker'] as String? ?? 'In-Charge / Storekeeper',
        verifiedBy: json['verifiedBy'] as String?,
        verifiedAt: json['verifiedAt'] == null
            ? null
            : DateTime.tryParse(json['verifiedAt'] as String),
        status: json['status'] as String? ?? 'draft',
      );
}

/// Helper for sorting lots using FEFO (First Expired, First Out) rules.
class HtsFefoSelector {
  HtsFefoSelector._();

  static HtsKitLot? selectBestLot(List<HtsKitLot> lots, String catalogueId) {
    final eligible = lots
        .where((l) =>
            l.catalogueId == catalogueId &&
            l.quantityOnHand > 0 &&
            !l.isExpired)
        .toList();

    if (eligible.isEmpty) {
      // Fallback to unexpired lots with zero count or first lot
      final fallback = lots.where((l) => l.catalogueId == catalogueId).toList();
      return fallback.isNotEmpty ? fallback.first : null;
    }

    // Sort by earliest expiry date first (FEFO)
    eligible.sort((a, b) => a.expiryDate.compareTo(b.expiryDate));
    return eligible.first;
  }
}

