/// Supported measurement units for retail items.
enum ItemUnit {
  piece('Piece', 'pc'),
  pack('Pack', 'pk'),
  box('Box', 'bx'),
  kg('Kilogram', 'kg'),
  litre('Litre', 'L'),
  metre('Metre', 'm'),
  service('Service', 'svc');

  const ItemUnit(this.label, this.shortCode);
  final String label;
  final String shortCode;
}

/// Item record representing a product in openshop inventory.
class ItemRecord {
  ItemRecord({
    required this.id,
    required this.ref,
    required this.name,
    this.category = 'General',
    this.unit = ItemUnit.piece,
    required this.sellingPriceMinor,
    this.costPriceMinor = 0,
    this.onHand = 0,
    this.lowStockThreshold = 5,
    List<String>? images,
    this.barcode = '',
    this.description = '',
    this.publishOnline = false,
  }) : images = images ?? [];

  final String id;
  final String ref; // e.g. OS-000001
  String name;
  String category;
  ItemUnit unit;
  int sellingPriceMinor; // Integer pesewas / cents
  int costPriceMinor;
  int onHand;
  int lowStockThreshold;
  List<String> images; // Up to 3 images, 0 is hero
  String barcode;
  String description;
  bool publishOnline;

  bool get isLowStock => onHand > 0 && onHand <= lowStockThreshold;
  bool get isOutOfStock => onHand <= 0;
  bool get isAvailable => onHand > 0;

  Map<String, dynamic> toJson() => {
        'id': id,
        'ref': ref,
        'name': name,
        'category': category,
        'unit': unit.name,
        'sellingPriceMinor': sellingPriceMinor,
        'costPriceMinor': costPriceMinor,
        'onHand': onHand,
        'lowStockThreshold': lowStockThreshold,
        'images': images,
        'barcode': barcode,
        'description': description,
        'publishOnline': publishOnline,
      };

  factory ItemRecord.fromJson(Map<String, dynamic> json) => ItemRecord(
        id: json['id'] as String,
        ref: json['ref'] as String,
        name: json['name'] as String,
        category: (json['category'] as String?) ?? 'General',
        unit: ItemUnit.values.firstWhere(
          (u) => u.name == json['unit'],
          orElse: () => ItemUnit.piece,
        ),
        sellingPriceMinor: (json['sellingPriceMinor'] as int?) ?? 0,
        costPriceMinor: (json['costPriceMinor'] as int?) ?? 0,
        onHand: (json['onHand'] as int?) ?? 0,
        lowStockThreshold: (json['lowStockThreshold'] as int?) ?? 5,
        images: (json['images'] as List<dynamic>?)?.map((e) => e.toString()).toList(),
        barcode: (json['barcode'] as String?) ?? '',
        description: (json['description'] as String?) ?? '',
        publishOnline: (json['publishOnline'] as bool?) ?? false,
      );
}

/// Reason for inventory stock movement.
enum StockMovementReason {
  openingStock('Opening Stock'),
  sale('Counter Sale'),
  receiveStock('Supplier Restock'),
  damageLoss('Damage / Waste / Loss'),
  stockCountAudit('Physical Count Audit'),
  returnVoid('Sale Return / Void');

  const StockMovementReason(this.label);
  final String label;
}

/// Signed, audited movement affecting on-hand inventory.
class StockMovement {
  const StockMovement({
    required this.id,
    required this.itemId,
    required this.itemRef,
    required this.changeQty,
    required this.reason,
    required this.date,
    this.note = '',
  });

  final String id;
  final String itemId;
  final String itemRef;
  final int changeQty; // Signed integer change
  final StockMovementReason reason;
  final DateTime date;
  final String note;

  Map<String, dynamic> toJson() => {
        'id': id,
        'itemId': itemId,
        'itemRef': itemRef,
        'changeQty': changeQty,
        'reason': reason.name,
        'date': date.toIso8601String(),
        'note': note,
      };

  factory StockMovement.fromJson(Map<String, dynamic> json) => StockMovement(
        id: json['id'] as String,
        itemId: json['itemId'] as String,
        itemRef: json['itemRef'] as String,
        changeQty: (json['changeQty'] as int?) ?? 0,
        reason: StockMovementReason.values.firstWhere(
          (r) => r.name == json['reason'],
          orElse: () => StockMovementReason.receiveStock,
        ),
        date: json['date'] != null
            ? DateTime.tryParse(json['date'] as String) ?? DateTime.now()
            : DateTime.now(),
        note: (json['note'] as String?) ?? '',
      );
}

/// Line item in a counter sale.
class SaleLine {
  const SaleLine({
    required this.itemId,
    required this.itemRef,
    required this.itemName,
    required this.unitPriceMinor,
    required this.quantity,
  });

  final String itemId;
  final String itemRef;
  final String itemName;
  final int unitPriceMinor;
  final int quantity;

  int get lineTotalMinor => unitPriceMinor * quantity;

  Map<String, dynamic> toJson() => {
        'itemId': itemId,
        'itemRef': itemRef,
        'itemName': itemName,
        'unitPriceMinor': unitPriceMinor,
        'quantity': quantity,
      };

  factory SaleLine.fromJson(Map<String, dynamic> json) => SaleLine(
        itemId: json['itemId'] as String,
        itemRef: json['itemRef'] as String,
        itemName: json['itemName'] as String,
        unitPriceMinor: (json['unitPriceMinor'] as int?) ?? 0,
        quantity: (json['quantity'] as int?) ?? 1,
      );
}

/// Method of tender.
enum PaymentMethod { cash, momo, credit }

/// Completed counter sale record.
class SaleRecord {
  const SaleRecord({
    required this.id,
    required this.receiptNo,
    required this.totalMinor,
    required this.paymentMethod,
    this.paymentRef = '',
    this.customerId,
    this.customerName,
    required this.date,
    required this.lines,
    int? amountTenderedMinor,
    int? changeGivenMinor,
    this.initialPaidMinor = 0,
  })  : amountTenderedMinor = amountTenderedMinor ?? totalMinor,
        changeGivenMinor = changeGivenMinor ?? 0;

  final String id;
  final String receiptNo; // e.g. RCP-0001
  final int totalMinor;
  final PaymentMethod paymentMethod;
  final String paymentRef; // MoMo reference or cash details
  final String? customerId; // Linked if credit
  final String? customerName;
  final DateTime date;
  final List<SaleLine> lines;
  final int amountTenderedMinor; // Amount handed by customer
  final int changeGivenMinor; // Change given to customer
  final int initialPaidMinor; // Initial downpayment/deposit if credit sale

  Map<String, dynamic> toJson() => {
        'id': id,
        'receiptNo': receiptNo,
        'totalMinor': totalMinor,
        'paymentMethod': paymentMethod.name,
        'paymentRef': paymentRef,
        'customerId': customerId,
        'customerName': customerName,
        'date': date.toIso8601String(),
        'lines': lines.map((l) => l.toJson()).toList(),
        'amountTenderedMinor': amountTenderedMinor,
        'changeGivenMinor': changeGivenMinor,
        'initialPaidMinor': initialPaidMinor,
      };

  factory SaleRecord.fromJson(Map<String, dynamic> json) => SaleRecord(
        id: json['id'] as String,
        receiptNo: json['receiptNo'] as String,
        totalMinor: (json['totalMinor'] as int?) ?? 0,
        paymentMethod: PaymentMethod.values.firstWhere(
          (m) => m.name == json['paymentMethod'],
          orElse: () => PaymentMethod.cash,
        ),
        paymentRef: (json['paymentRef'] as String?) ?? '',
        customerId: json['customerId'] as String?,
        customerName: json['customerName'] as String?,
        date: json['date'] != null
            ? DateTime.tryParse(json['date'] as String) ?? DateTime.now()
            : DateTime.now(),
        lines: (json['lines'] as List<dynamic>?)
                ?.map((l) => SaleLine.fromJson(l as Map<String, dynamic>))
                .toList() ??
            [],
        amountTenderedMinor: json['amountTenderedMinor'] as int?,
        changeGivenMinor: json['changeGivenMinor'] as int?,
        initialPaidMinor: (json['initialPaidMinor'] as int?) ?? 0,
      );
}

/// Customer credit / debtor record.
class CustomerCredit {
  CustomerCredit({
    required this.id,
    required this.name,
    this.phone = '',
    this.address = '',
    this.balanceMinor = 0,
    this.dueDate,
    this.notes = '',
  });

  final String id;
  String name;
  String phone; // 10 digits formatted e.g. 024 478 9900
  String address;
  int balanceMinor; // Outstanding amount customer owes shop
  DateTime? dueDate;
  String notes;

  bool get isOverdue =>
      balanceMinor > 0 && dueDate != null && dueDate!.isBefore(DateTime.now());

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'phone': phone,
        'address': address,
        'balanceMinor': balanceMinor,
        'dueDate': dueDate?.toIso8601String(),
        'notes': notes,
      };

  factory CustomerCredit.fromJson(Map<String, dynamic> json) => CustomerCredit(
        id: json['id'] as String,
        name: json['name'] as String,
        phone: (json['phone'] as String?) ?? '',
        address: (json['address'] as String?) ?? '',
        balanceMinor: (json['balanceMinor'] as int?) ?? 0,
        dueDate: json['dueDate'] != null
            ? DateTime.tryParse(json['dueDate'] as String)
            : null,
        notes: (json['notes'] as String?) ?? '',
      );
}

/// Repayment entry towards customer debt.
class CreditRepayment {
  const CreditRepayment({
    required this.id,
    required this.customerId,
    required this.customerName,
    required this.amountMinor,
    required this.method,
    this.paymentRef = '',
    required this.date,
  });

  final String id;
  final String customerId;
  final String customerName;
  final int amountMinor;
  final PaymentMethod method; // Cash or MoMo
  final String paymentRef;
  final DateTime date;

  Map<String, dynamic> toJson() => {
        'id': id,
        'customerId': customerId,
        'customerName': customerName,
        'amountMinor': amountMinor,
        'method': method.name,
        'paymentRef': paymentRef,
        'date': date.toIso8601String(),
      };

  factory CreditRepayment.fromJson(Map<String, dynamic> json) => CreditRepayment(
        id: json['id'] as String,
        customerId: json['customerId'] as String,
        customerName: json['customerName'] as String,
        amountMinor: (json['amountMinor'] as int?) ?? 0,
        method: PaymentMethod.values.firstWhere(
          (m) => m.name == json['method'],
          orElse: () => PaymentMethod.cash,
        ),
        paymentRef: (json['paymentRef'] as String?) ?? '',
        date: json['date'] != null
            ? DateTime.tryParse(json['date'] as String) ?? DateTime.now()
            : DateTime.now(),
      );
}

/// Categories for shop operating expenditures.
enum ExpenseCategory {
  rent('Shop Rent / Stall Fees'),
  utilities('Utilities (Power / Water / Internet)'),
  wages('Staff Wages & Allowances'),
  restock('Inventory Purchase / Supplier Restock'),
  packaging('Packaging & Carrier Bags'),
  generatorFuel('Generator Fuel & Energy'),
  transport('Transport & Logistics'),
  maintenance('Repairs & Maintenance'),
  misc('Miscellaneous Operating Expense');

  const ExpenseCategory(this.label);
  final String label;
}

/// Operating expenditure record.
class ExpenseRecord {
  const ExpenseRecord({
    required this.id,
    required this.category,
    required this.amountMinor,
    required this.description,
    required this.paymentMethod,
    this.isDrawerCash = false,
    this.payee = '',
    this.receiptRef = '',
    required this.date,
    this.recordedBy = '',
    this.reversalOfId,
    this.isReversed = false,
  });

  final String id;
  final ExpenseCategory category;
  final int amountMinor;
  final String description;
  final PaymentMethod paymentMethod;
  final bool isDrawerCash; // True if paid directly from the cash drawer during a shift
  final String payee;
  final String receiptRef;
  final DateTime date;
  final String recordedBy;
  final String? reversalOfId;
  final bool isReversed;

  ExpenseRecord copyWith({bool? isReversed}) => ExpenseRecord(
        id: id,
        category: category,
        amountMinor: amountMinor,
        description: description,
        paymentMethod: paymentMethod,
        isDrawerCash: isDrawerCash,
        payee: payee,
        receiptRef: receiptRef,
        date: date,
        recordedBy: recordedBy,
        reversalOfId: reversalOfId,
        isReversed: isReversed ?? this.isReversed,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'category': category.name,
        'amountMinor': amountMinor,
        'description': description,
        'paymentMethod': paymentMethod.name,
        'isDrawerCash': isDrawerCash,
        'payee': payee,
        'receiptRef': receiptRef,
        'date': date.toIso8601String(),
        'recordedBy': recordedBy,
        if (reversalOfId != null) 'reversalOfId': reversalOfId,
        'isReversed': isReversed,
      };

  factory ExpenseRecord.fromJson(Map<String, dynamic> json) => ExpenseRecord(
        id: json['id'] as String,
        category: ExpenseCategory.values.firstWhere(
          (c) => c.name == json['category'],
          orElse: () => ExpenseCategory.misc,
        ),
        amountMinor: (json['amountMinor'] as int?) ?? 0,
        description: (json['description'] as String?) ?? '',
        paymentMethod: PaymentMethod.values.firstWhere(
          (m) => m.name == json['paymentMethod'],
          orElse: () => PaymentMethod.cash,
        ),
        isDrawerCash: (json['isDrawerCash'] as bool?) ?? false,
        payee: (json['payee'] as String?) ?? '',
        receiptRef: (json['receiptRef'] as String?) ?? '',
        date: json['date'] != null
            ? DateTime.tryParse(json['date'] as String) ?? DateTime.now()
            : DateTime.now(),
        recordedBy: (json['recordedBy'] as String?) ?? '',
        reversalOfId: json['reversalOfId'] as String?,
        isReversed: (json['isReversed'] as bool?) ?? false,
      );
}

/// Categories for non-sale auxiliary shop income.
enum OtherIncomeCategory {
  posCommission('POS / MoMo Agent Commission'),
  deliveryFee('Delivery & Errand Fees'),
  scrapCartons('Scrap / Empty Cartons Sale'),
  capitalInjection('Owner Capital / Float Injection'),
  misc('Other Auxiliary Income');

  const OtherIncomeCategory(this.label);
  final String label;
}

/// Record for auxiliary/non-merchandise income.
class OtherIncomeRecord {
  const OtherIncomeRecord({
    required this.id,
    required this.category,
    required this.amountMinor,
    required this.description,
    required this.paymentMethod,
    this.isDrawerCash = false,
    this.payer = '',
    required this.date,
    this.recordedBy = '',
    this.reversalOfId,
    this.isReversed = false,
  });

  final String id;
  final OtherIncomeCategory category;
  final int amountMinor;
  final String description;
  final PaymentMethod paymentMethod;
  final bool isDrawerCash;
  final String payer;
  final DateTime date;
  final String recordedBy;
  final String? reversalOfId;
  final bool isReversed;

  OtherIncomeRecord copyWith({bool? isReversed}) => OtherIncomeRecord(
        id: id,
        category: category,
        amountMinor: amountMinor,
        description: description,
        paymentMethod: paymentMethod,
        isDrawerCash: isDrawerCash,
        payer: payer,
        date: date,
        recordedBy: recordedBy,
        reversalOfId: reversalOfId,
        isReversed: isReversed ?? this.isReversed,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'category': category.name,
        'amountMinor': amountMinor,
        'description': description,
        'paymentMethod': paymentMethod.name,
        'isDrawerCash': isDrawerCash,
        'payer': payer,
        'date': date.toIso8601String(),
        'recordedBy': recordedBy,
        if (reversalOfId != null) 'reversalOfId': reversalOfId,
        'isReversed': isReversed,
      };

  factory OtherIncomeRecord.fromJson(Map<String, dynamic> json) =>
      OtherIncomeRecord(
        id: json['id'] as String,
        category: OtherIncomeCategory.values.firstWhere(
          (c) => c.name == json['category'],
          orElse: () => OtherIncomeCategory.misc,
        ),
        amountMinor: (json['amountMinor'] as int?) ?? 0,
        description: (json['description'] as String?) ?? '',
        paymentMethod: PaymentMethod.values.firstWhere(
          (m) => m.name == json['paymentMethod'],
          orElse: () => PaymentMethod.cash,
        ),
        isDrawerCash: (json['isDrawerCash'] as bool?) ?? false,
        payer: (json['payer'] as String?) ?? '',
        date: json['date'] != null
            ? DateTime.tryParse(json['date'] as String) ?? DateTime.now()
            : DateTime.now(),
        recordedBy: (json['recordedBy'] as String?) ?? '',
        reversalOfId: json['reversalOfId'] as String?,
        isReversed: (json['isReversed'] as bool?) ?? false,
      );
}

int? parseStoreMinor(String input) {
  final cleaned = input.trim().replaceAll(RegExp(r'[^0-9.]'), '');
  if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(cleaned)) return null;
  final parts = cleaned.split('.');
  final major = int.tryParse(parts[0]);
  if (major == null) return null;
  final minor = parts.length == 1 ? 0 : int.parse(parts[1].padRight(2, '0'));
  final value = major * 100 + minor;
  return value > 0 ? value : null;
}

/// Shift record tracking cashier drawer sessions and cash reconciliation.
class ShiftRecord {
  ShiftRecord({
    required this.id,
    required this.shiftNo,
    required this.cashierId,
    required this.cashierName,
    required this.startTime,
    this.endTime,
    this.isOpen = true,
    required this.openingFloatMinor,
    this.cashSalesMinor = 0,
    this.cashRepaymentsMinor = 0,
    this.otherCashIncomeMinor = 0,
    this.cashExpensesMinor = 0,
    this.momoSalesMinor = 0,
    this.creditSalesMinor = 0,
    this.salesCount = 0,
    this.actualCashCountedMinor,
    this.notes = '',
  });

  final String id;
  final String shiftNo; // e.g. SH-0001
  final String cashierId;
  final String cashierName;
  final DateTime startTime;
  DateTime? endTime;
  bool isOpen;
  final int openingFloatMinor;
  int cashSalesMinor;
  int cashRepaymentsMinor;
  int otherCashIncomeMinor;
  int cashExpensesMinor;
  int momoSalesMinor;
  int creditSalesMinor;
  int salesCount;
  int? actualCashCountedMinor;
  String notes;

  /// Expected cash present in the drawer at any given moment:
  /// Opening float + cash sales + cash debt repayments + auxiliary cash in - drawer cash expenses
  int get expectedCashMinor =>
      openingFloatMinor +
      cashSalesMinor +
      cashRepaymentsMinor +
      otherCashIncomeMinor -
      cashExpensesMinor;

  /// Variance between physical count and expected drawer cash.
  /// Positive = Over, Negative = Short, 0 = Balanced.
  int? get varianceMinor => actualCashCountedMinor != null
      ? actualCashCountedMinor! - expectedCashMinor
      : null;

  bool get isBalanced => varianceMinor == 0;
  bool get isShort => varianceMinor != null && varianceMinor! < 0;
  bool get isOver => varianceMinor != null && varianceMinor! > 0;

  int get totalSalesVolumeMinor =>
      cashSalesMinor + momoSalesMinor + creditSalesMinor;

  Map<String, dynamic> toJson() => {
        'id': id,
        'shiftNo': shiftNo,
        'cashierId': cashierId,
        'cashierName': cashierName,
        'startTime': startTime.toIso8601String(),
        'endTime': endTime?.toIso8601String(),
        'isOpen': isOpen,
        'openingFloatMinor': openingFloatMinor,
        'cashSalesMinor': cashSalesMinor,
        'cashRepaymentsMinor': cashRepaymentsMinor,
        'otherCashIncomeMinor': otherCashIncomeMinor,
        'cashExpensesMinor': cashExpensesMinor,
        'momoSalesMinor': momoSalesMinor,
        'creditSalesMinor': creditSalesMinor,
        'salesCount': salesCount,
        'actualCashCountedMinor': actualCashCountedMinor,
        'notes': notes,
      };

  factory ShiftRecord.fromJson(Map<String, dynamic> json) => ShiftRecord(
        id: json['id'] as String,
        shiftNo: json['shiftNo'] as String,
        cashierId: json['cashierId'] as String,
        cashierName: json['cashierName'] as String,
        startTime: json['startTime'] != null
            ? DateTime.tryParse(json['startTime'] as String) ?? DateTime.now()
            : DateTime.now(),
        endTime: json['endTime'] != null
            ? DateTime.tryParse(json['endTime'] as String)
            : null,
        isOpen: (json['isOpen'] as bool?) ?? true,
        openingFloatMinor: (json['openingFloatMinor'] as int?) ?? 0,
        cashSalesMinor: (json['cashSalesMinor'] as int?) ?? 0,
        cashRepaymentsMinor: (json['cashRepaymentsMinor'] as int?) ?? 0,
        otherCashIncomeMinor: (json['otherCashIncomeMinor'] as int?) ?? 0,
        cashExpensesMinor: (json['cashExpensesMinor'] as int?) ?? 0,
        momoSalesMinor: (json['momoSalesMinor'] as int?) ?? 0,
        creditSalesMinor: (json['creditSalesMinor'] as int?) ?? 0,
        salesCount: (json['salesCount'] as int?) ?? 0,
        actualCashCountedMinor: json['actualCashCountedMinor'] as int?,
        notes: (json['notes'] as String?) ?? '',
      );
}

/// Category of Decision Support System (DSS) intelligence recommendations.
enum DssCategory {
  reorder('Inventory Restock'),
  deadStock('Dead Stock Clearance'),
  creditRisk('Credit Default Risk'),
  margin('Margin & Pricing'),
  shift('Shift & Cash Drawer');

  const DssCategory(this.label);
  final String label;
}

/// Severity level for DSS recommendations.
enum DssSeverity {
  critical,
  warning,
  opportunity,
  info,
}

/// Actionable Decision Support recommendation item for shop management.
class DssActionItem {
  const DssActionItem({
    required this.id,
    required this.category,
    required this.title,
    required this.description,
    required this.actionLabel,
    required this.severity,
    this.targetTab = 0,
    this.estimatedAmountMinor = 0,
  });

  final String id;
  final DssCategory category;
  final String title;
  final String description;
  final String actionLabel;
  final DssSeverity severity;
  final int targetTab; // 0: Home/Finance, 1: Sell, 2: Stock, 3: Credit
  final int estimatedAmountMinor;
}
