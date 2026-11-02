import 'package:gs_mpi/gs_mpi.dart';

/// Resource utilization and financial expenditure model (Doc 05).
/// Supports actual and estimated expenses, ISO 4217 currencies (default GHS),
/// multiple payers, and explicit zero/declined reporting.
class ResourceExpense {
  final EntityId id;
  final String subjectId;
  final String activityId; // sessionId, check-in ID, or trial activity ID
  final String category; // e.g., 'glucose_test_strip', 'blood_pressure_cuff', 'medication', 'travel', 'clinic_fee'
  final double quantity;
  final String unit; // 'each', 'box', 'session', 'km', 'trip', 'minutes'
  final String costStatus; // 'actual_paid', 'estimated', 'no_cost_declared', 'declined'
  final String currency; // ISO 4217 code, default 'GHS'
  final int cashOutlayMinor; // in minor units (e.g., pesewas/cents: 100 pesewas = 1 GHS)
  final String purchaser; // 'account_owner', 'family_carer', 'facility', 'unknown'
  final String payer; // 'account_owner', 'nhis_insurance', 'private_insurance', 'employer', 'family_carer'
  final String allocationMethod; // 'no_allocation_declared', 'amortized_per_use', 'full_cash_event'
  final bool isExplicitZero;
  final bool isEstimate;
  final DateTime recordedAt;
  final String notes;

  const ResourceExpense({
    required this.id,
    required this.subjectId,
    required this.activityId,
    required this.category,
    this.quantity = 1.0,
    this.unit = 'each',
    this.costStatus = 'actual_paid',
    this.currency = 'GHS',
    this.cashOutlayMinor = 0,
    this.purchaser = 'account_owner',
    this.payer = 'account_owner',
    this.allocationMethod = 'no_allocation_declared',
    this.isExplicitZero = false,
    this.isEstimate = false,
    required this.recordedAt,
    this.notes = '',
  });

  /// Major unit amount (e.g. 10.50 GHS from 1050 minor units).
  double get amountMajor => cashOutlayMinor / 100.0;

  String get formattedCost {
    if (isExplicitZero || (cashOutlayMinor == 0 && costStatus == 'no_cost_declared')) {
      return '$currency 0.00 (No cost)';
    }
    if (costStatus == 'declined') {
      return 'Not disclosed';
    }
    final formatted = amountMajor.toStringAsFixed(2);
    final prefix = isEstimate ? '~' : '';
    return '$prefix$currency $formatted';
  }

  Map<String, dynamic> toJson() => {
    'resourceEventId': id.value,
    'subjectId': subjectId,
    'activityId': activityId,
    'category': category,
    'quantity': quantity.toString(),
    'unit': unit,
    'costStatus': costStatus,
    'currency': currency,
    'cashOutlayMinor': cashOutlayMinor.toString(),
    'purchaser': purchaser,
    'payer': payer,
    'allocationMethod': allocationMethod,
    'isExplicitZero': isExplicitZero,
    'isEstimate': isEstimate,
    'recordedAt': recordedAt.toUtc().toIso8601String(),
    'notes': notes,
  };

  factory ResourceExpense.fromJson(Map<String, dynamic> json) {
    final rawQty = json['quantity'];
    final double qty = rawQty is num
        ? rawQty.toDouble()
        : double.tryParse(rawQty?.toString() ?? '1.0') ?? 1.0;

    final rawMinor = json['cashOutlayMinor'];
    final int minor = rawMinor is int
        ? rawMinor
        : int.tryParse(rawMinor?.toString() ?? '0') ?? 0;

    final rawTime = json['recordedAt'];
    final DateTime dt = rawTime is String
        ? DateTime.parse(rawTime).toUtc()
        : DateTime.now().toUtc();

    return ResourceExpense(
      id: EntityId(json['resourceEventId'] as String? ?? json['id'] as String? ?? EntityId.generate('RES').value),
      subjectId: json['subjectId'] as String? ?? 'SELF',
      activityId: json['activityId'] as String? ?? '',
      category: json['category'] as String? ?? 'general_resource',
      quantity: qty,
      unit: json['unit'] as String? ?? 'each',
      costStatus: json['costStatus'] as String? ?? 'actual_paid',
      currency: json['currency'] as String? ?? 'GHS',
      cashOutlayMinor: minor,
      purchaser: json['purchaser'] as String? ?? 'account_owner',
      payer: json['payer'] as String? ?? 'account_owner',
      allocationMethod: json['allocationMethod'] as String? ?? 'no_allocation_declared',
      isExplicitZero: json['isExplicitZero'] as bool? ?? (minor == 0),
      isEstimate: json['isEstimate'] as bool? ?? false,
      recordedAt: dt,
      notes: json['notes'] as String? ?? '',
    );
  }
}
