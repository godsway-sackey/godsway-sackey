import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:gs_admin/gs_admin.dart';
import 'package:gs_storage/gs_storage.dart';
import 'shop_models.dart';

class ShopInsight {
  const ShopInsight({
    required this.title,
    required this.description,
    required this.severity, // 'warning', 'info', 'success'
  });

  final String title;
  final String description;
  final String severity;
}

class ShopDemoStore extends ChangeNotifier {
  ShopDemoStore({
    String? initialAdminPin,
    String initialAdminName = 'Administrator',
    bool initiallyUnlocked = false,
    GsOfflineDatabase? database,
    List<int>? vaultKey,
    bool seedSampleData = true,
  })  : _database = database,
        _vaultKey = vaultKey,
        firebaseAuth = GsFirebaseAuthClient(
          appId: 'gs-store',
          database: database,
        ),
        syncEngine = database != null
            ? GsSyncEngine(
                database: database,
                apiOrigin: GsTelemetryService.defaultApiBase,
              )
            : null,
        authService = GsAuthService(
          adminPin: initialAdminPin,
          initialRoles: GsRole.defaultsForApp('gs-store'),
          initialUsers: initialAdminPin != null
              ? [
                  GsUser(
                    id: 'user-admin-1',
                    name: initialAdminName.trim().isEmpty
                        ? 'Administrator'
                        : initialAdminName.trim(),
                    phone: '024 000 0000',
                    roleId: GsRole.admin.id,
                    pin: initialAdminPin,
                  ),
                ]
              : null,
        ) {
    authService.addListener(_onAuthServiceChanged);
    if (initiallyUnlocked && initialAdminPin != null) {
      authService.unlockWithPin(initialAdminPin);
    }
    if (seedSampleData) {
      _suppressPersist = true;
      try {
        _seedDefaultData();
      } finally {
        _suppressPersist = false;
      }
    }
  }

  /// Opens durable IndexedDB storage (`gs_db_gs-store`) with AES-256-GCM encryption
  /// at rest. Production launches start clean (`seedSampleData: false`) without fake debt/sales.
  static Future<ShopDemoStore> openPersistent({
    GsStorageBackend? customBackend,
  }) async {
    final db = await GsOfflineDatabase.open(
      appId: 'gs-store',
      schemaVersion: 2,
      customBackend: customBackend,
    );
    GsTelemetryService.instance.attachDatabase(db);

    var keyB64 = await db.getMeta('__vault_key_v1__');
    List<int> vaultKey;
    if (keyB64 != null && keyB64.isNotEmpty) {
      vaultKey = base64Decode(keyB64);
    } else {
      vaultKey = GsVaultCrypto.randomBytes(32);
      await db.putMeta('__vault_key_v1__', base64Encode(vaultKey));
    }

    final store = ShopDemoStore(
      database: db,
      vaultKey: vaultKey,
      seedSampleData: false,
    );

    final existing = await db.getSnapshot('workspace', encryptionKey: vaultKey);
    if (existing != null) {
      store._restorePayloadInternal(existing, persist: false);
    }
    return store;
  }

  final GsOfflineDatabase? _database;
  final List<int>? _vaultKey;
  final GsFirebaseAuthClient firebaseAuth;
  final GsSyncEngine? syncEngine;
  final GsAuthService authService;

  bool _suppressPersist = false;
  Future<void> _pendingWrite = Future<void>.value();
  DateTime? lastLocalSaveAt;
  DateTime? lastCloudBackupAt;
  int _cloudSnapshotVersion = 0;

  String get storageStatusLabel {
    final db = _database;
    if (db != null) {
      return '${db.engineName} Encrypted Vault (AES-256-GCM)';
    }
    return 'Local Session Storage';
  }

  Future<void> flushPersistence() => _pendingWrite;

  void _onAuthServiceChanged() {
    if (_suppressPersist) return;
    _persist();
    super.notifyListeners();
  }

  void _persist() {
    if (_suppressPersist) return;
    final db = _database;
    if (db != null) {
      lastLocalSaveAt = DateTime.now();
      final snapshot = _exportPayloadInternal();
      final key = _vaultKey;
      _pendingWrite = _pendingWrite.then(
        (_) => db.putSnapshot('workspace', snapshot, encryptionKey: key),
      );
    }
  }

  @override
  void notifyListeners() {
    _persist();
    super.notifyListeners();
  }

  bool canAccessModule(String module) {
    if (!authService.isInitialized) return true;
    authService.touchActivity();
    return authService.canAccess(module);
  }

  void _requireModule(String module) {
    if (!canAccessModule(module)) {
      throw StateError(
        'Access denied: your current staff role is not authorized for "$module".',
      );
    }
  }

  /// Explicitly loads sample retail catalogue items (marked `[SAMPLE]`) when requested by an administrator.
  void loadSampleCatalogue() {
    _requireModule('stock');
    _seedDefaultData();
    notifyListeners();
  }

  // Shop Profile
  String shopName = 'My Shop';
  String shopPhone = '024 478 9900';
  String shopLocation = 'Accra, Ghana';
  String? shopLogo;
  String currencyCode = 'GHS';
  String currencySymbol = 'GH₵';
  String currencyName = 'Ghana Cedis';
  String minorUnitName = 'Pesewas';
  bool publicShopPublished = false;
  String publicSlug = 'myshop';

  // Data collections
  final List<ItemRecord> items = [];
  final List<StockMovement> stockMovements = [];
  final List<SaleRecord> sales = [];
  final List<CustomerCredit> customers = [];
  final List<CreditRepayment> repayments = [];
  final List<ExpenseRecord> expenses = [];
  final List<OtherIncomeRecord> otherIncomes = [];
  final List<ShiftRecord> shiftHistory = [];
  ShiftRecord? activeShift;

  // Active Cart: itemId -> quantity
  final Map<String, int> cart = {};

  int _nextItemSeq = 0;
  int _nextSaleSeq = 0;
  int _nextCustSeq = 0;
  int _nextMoveSeq = 0;
  int _nextExpSeq = 0;
  int _nextIncSeq = 0;
  int _nextShiftSeq = 0;

  bool get hasAdminPin => authService.isInitialized;
  bool get isUnlocked => authService.isUnlocked;
  String get adminName => authService.currentUser?.name ?? 'Administrator';

  void setupAdminPin(String pin, {String name = 'Administrator'}) {
    authService.initializeAdmin(pin: pin, name: name);
    notifyListeners();
  }

  bool unlockWithPin(String pin) {
    final ok = authService.unlockWithPin(pin);
    notifyListeners();
    return ok;
  }

  void lockApp() {
    authService.lock();
    notifyListeners();
  }

  // Currency & Formatting
  void setCurrency({
    required String code,
    required String symbol,
    String? name,
    String? minorName,
  }) {
    _requireModule('settings');
    final cleanCode = code.trim().toUpperCase();
    final cleanSym = symbol.trim();
    if (cleanCode.isEmpty) throw ArgumentError('Currency code required');
    if (cleanSym.isEmpty) throw ArgumentError('Currency symbol required');
    currencyCode = cleanCode;
    currencySymbol = cleanSym;
    currencyName = (name != null && name.trim().isNotEmpty) ? name.trim() : cleanCode;
    minorUnitName = (minorName != null && minorName.trim().isNotEmpty) ? minorName.trim() : 'cents';
    notifyListeners();
  }

  String formatCurrency(int minor) {
    final absolute = minor.abs();
    return '${minor < 0 ? '-' : ''}$currencySymbol${absolute ~/ 100}.${(absolute % 100).toString().padLeft(2, '0')}';
  }

  // Shop Profile updates
  void updateShopProfile({
    String? name,
    String? phone,
    String? location,
    String? slug,
    bool? publish,
  }) {
    _requireModule('settings');
    if (name != null && name.trim().isNotEmpty) shopName = name.trim();
    if (phone != null && phone.trim().isNotEmpty) {
      final err = validateGhanaPhone(phone.trim(), required: true);
      if (err != null) throw ArgumentError(err);
      shopPhone = formatGhanaPhone(phone.trim());
    }
    if (location != null) shopLocation = location.trim();
    if (slug != null && slug.trim().isNotEmpty) publicSlug = slug.trim().toLowerCase();
    if (publish != null) publicShopPublished = publish;
    notifyListeners();
  }

  void updateShopLogo(String? logo) {
    _requireModule('settings');
    final clean = logo?.trim();
    shopLogo = (clean != null && clean.isNotEmpty) ? clean : null;
    notifyListeners();
  }

  // --- INVENTORY MANAGEMENT ---

  String _generateItemRef() {
    _nextItemSeq++;
    return 'OS-${_nextItemSeq.toString().padLeft(6, '0')}';
  }

  ItemRecord addItem({
    required String name,
    required int sellingPriceMinor,
    ItemUnit unit = ItemUnit.piece,
    String category = 'General',
    int costPriceMinor = 0,
    int onHand = 0,
    int lowStockThreshold = 5,
    List<String>? images,
    String barcode = '',
    String description = '',
    bool publishOnline = false,
  }) {
    final cleanName = name.trim();
    if (cleanName.isEmpty) throw ArgumentError('Product name is required');
    if (sellingPriceMinor < 0) throw ArgumentError('Price cannot be negative');

    final ref = _generateItemRef();
    final item = ItemRecord(
      id: 'item-${DateTime.now().millisecondsSinceEpoch}-${items.length + 1}',
      ref: ref,
      name: cleanName,
      category: category.trim().isEmpty ? 'General' : category.trim(),
      unit: unit,
      sellingPriceMinor: sellingPriceMinor,
      costPriceMinor: costPriceMinor,
      onHand: onHand,
      lowStockThreshold: lowStockThreshold,
      images: images,
      barcode: barcode.trim(),
      description: description.trim(),
      publishOnline: publishOnline,
    );
    items.add(item);

    if (onHand > 0) {
      stockMovements.add(StockMovement(
        id: 'mov-${++_nextMoveSeq}',
        itemId: item.id,
        itemRef: item.ref,
        changeQty: onHand,
        reason: StockMovementReason.openingStock,
        date: DateTime.now(),
        note: 'Initial opening stock',
      ));
    }

    notifyListeners();
    return item;
  }

  void adjustStock({
    required String itemId,
    required int changeQty,
    required StockMovementReason reason,
    String note = '',
  }) {
    final item = items.firstWhere((i) => i.id == itemId, orElse: () => throw ArgumentError('Item not found'));
    
    if (reason == StockMovementReason.damageLoss && changeQty > 0) {
      changeQty = -changeQty; // Damaged or lost stock reduces count
    }

    item.onHand += changeQty;
    if (item.onHand < 0) item.onHand = 0; // Safeguard

    stockMovements.add(StockMovement(
      id: 'mov-${++_nextMoveSeq}',
      itemId: item.id,
      itemRef: item.ref,
      changeQty: changeQty,
      reason: reason,
      date: DateTime.now(),
      note: note.trim(),
    ));

    notifyListeners();
  }

  void setStockCount({required String itemId, required int countedQty, String note = ''}) {
    final item = items.firstWhere((i) => i.id == itemId, orElse: () => throw ArgumentError('Item not found'));
    final diff = countedQty - item.onHand;
    item.onHand = countedQty;

    stockMovements.add(StockMovement(
      id: 'mov-${++_nextMoveSeq}',
      itemId: item.id,
      itemRef: item.ref,
      changeQty: diff,
      reason: StockMovementReason.stockCountAudit,
      date: DateTime.now(),
      note: 'Audit adjustment (was ${item.onHand - diff}, counted $countedQty). ${note.trim()}',
    ));

    notifyListeners();
  }

  // --- CART & SELLING ---

  void addToCart(ItemRecord item, [int qty = 1]) {
    final current = cart[item.id] ?? 0;
    cart[item.id] = current + qty;
    notifyListeners();
  }

  void removeFromCart(String itemId, [int qty = 1]) {
    final current = cart[itemId] ?? 0;
    if (current <= qty) {
      cart.remove(itemId);
    } else {
      cart[itemId] = current - qty;
    }
    notifyListeners();
  }

  void setCartQty(String itemId, int qty) {
    if (qty <= 0) {
      cart.remove(itemId);
    } else {
      cart[itemId] = qty;
    }
    notifyListeners();
  }

  void clearCart() {
    cart.clear();
    notifyListeners();
  }

  int get cartCount => cart.values.fold(0, (sum, q) => sum + q);

  int get cartSubtotalMinor {
    int sum = 0;
    for (final entry in cart.entries) {
      final item = items.firstWhere((i) => i.id == entry.key, orElse: () => ItemRecord(id: '', ref: '', name: '', sellingPriceMinor: 0));
      sum += item.sellingPriceMinor * entry.value;
    }
    return sum;
  }

  SaleRecord completeSale({
    required PaymentMethod method,
    String paymentRef = '',
    String? customerId,
    String? newCustomerName,
    String? newCustomerPhone,
    int? amountTenderedMinor,
    int initialPaidMinor = 0,
    PaymentMethod initialPaidMethod = PaymentMethod.cash,
    String initialPaidRef = '',
  }) {
    if (cart.isEmpty) throw StateError('Cart is empty');

    // Resolve credit customer if credit sale
    String? linkedCustomerId = customerId;
    String? linkedCustomerName;

    if (method == PaymentMethod.credit) {
      if (linkedCustomerId != null && linkedCustomerId.isNotEmpty) {
        final cust = customers.firstWhere((c) => c.id == linkedCustomerId);
        linkedCustomerName = cust.name;
      } else if (newCustomerName != null && newCustomerName.trim().isNotEmpty) {
        final cust = addCustomer(
          name: newCustomerName.trim(),
          phone: newCustomerPhone?.trim() ?? '',
          notes: 'Created during credit checkout',
        );
        linkedCustomerId = cust.id;
        linkedCustomerName = cust.name;
      } else {
        throw ArgumentError('Credit customer required for credit tender');
      }
    }

    final saleLines = <SaleLine>[];
    final saleDate = DateTime.now();

    for (final entry in cart.entries) {
      final item = items.firstWhere((i) => i.id == entry.key);
      final qty = entry.value;

      // Update on-hand stock and record movement
      item.onHand -= qty;
      stockMovements.add(StockMovement(
        id: 'mov-${++_nextMoveSeq}',
        itemId: item.id,
        itemRef: item.ref,
        changeQty: -qty,
        reason: StockMovementReason.sale,
        date: saleDate,
        note: 'Sale counter checkout',
      ));

      saleLines.add(SaleLine(
        itemId: item.id,
        itemRef: item.ref,
        itemName: item.name,
        unitPriceMinor: item.sellingPriceMinor,
        quantity: qty,
      ));
    }

    final totalMinor = cartSubtotalMinor;
    _nextSaleSeq++;
    final receiptNo = 'RCP-${_nextSaleSeq.toString().padLeft(5, '0')}';

    final effectiveTendered = amountTenderedMinor ??
        (method == PaymentMethod.credit ? initialPaidMinor : totalMinor);
    final changeGiven = (method == PaymentMethod.cash && effectiveTendered > totalMinor)
        ? (effectiveTendered - totalMinor)
        : 0;

    final sale = SaleRecord(
      id: 'sale-${DateTime.now().millisecondsSinceEpoch}-$_nextSaleSeq',
      receiptNo: receiptNo,
      totalMinor: totalMinor,
      paymentMethod: method,
      paymentRef: paymentRef.trim(),
      customerId: linkedCustomerId,
      customerName: linkedCustomerName,
      date: saleDate,
      lines: saleLines,
      amountTenderedMinor: effectiveTendered,
      changeGivenMinor: changeGiven,
      initialPaidMinor: initialPaidMinor,
    );
    sales.add(sale);

    // If active shift is open, update shift sales counters
    if (activeShift != null && activeShift!.isOpen) {
      activeShift!.salesCount++;
      if (method == PaymentMethod.cash) {
        activeShift!.cashSalesMinor += totalMinor;
      } else if (method == PaymentMethod.momo) {
        activeShift!.momoSalesMinor += totalMinor;
      } else if (method == PaymentMethod.credit) {
        activeShift!.creditSalesMinor += totalMinor;
        if (initialPaidMinor > 0 && initialPaidMethod == PaymentMethod.cash) {
          activeShift!.cashSalesMinor += initialPaidMinor;
        } else if (initialPaidMinor > 0 && initialPaidMethod == PaymentMethod.momo) {
          activeShift!.momoSalesMinor += initialPaidMinor;
        }
      }
    }

    // If credit, record debt against customer balance and record initial repayment if any
    if (method == PaymentMethod.credit && linkedCustomerId != null) {
      final cust = customers.firstWhere((c) => c.id == linkedCustomerId);
      final netDebt = totalMinor - initialPaidMinor;
      cust.balanceMinor += (netDebt > 0 ? netDebt : 0);

      if (initialPaidMinor > 0) {
        repayments.add(CreditRepayment(
          id: 'rep-${repayments.length + 1}',
          customerId: cust.id,
          customerName: cust.name,
          amountMinor: initialPaidMinor,
          method: initialPaidMethod,
          paymentRef: initialPaidRef.isNotEmpty
              ? initialPaidRef.trim()
              : 'Initial part-payment for $receiptNo',
          date: saleDate,
        ));
      }
    }

    clearCart();
    notifyListeners();
    return sale;
  }

  // --- CUSTOMER & CREDIT BOOK ---

  CustomerCredit addCustomer({
    required String name,
    String phone = '',
    String address = '',
    int initialBalanceMinor = 0,
    int initialPaidMinor = 0,
    PaymentMethod initialPaidMethod = PaymentMethod.cash,
    String initialPaidRef = '',
    DateTime? dueDate,
    String notes = '',
  }) {
    final cleanName = name.trim();
    if (cleanName.isEmpty) throw ArgumentError('Customer name is required');

    final cleanPhone = phone.trim();
    if (cleanPhone.isNotEmpty) {
      final err = validateGhanaPhone(cleanPhone, required: true);
      if (err != null) throw ArgumentError(err);
    }

    final netOpeningDebt = (initialBalanceMinor - initialPaidMinor) > 0
        ? (initialBalanceMinor - initialPaidMinor)
        : 0;

    final cust = CustomerCredit(
      id: 'cust-${++_nextCustSeq}',
      name: cleanName,
      phone: cleanPhone.isEmpty ? '' : formatGhanaPhone(cleanPhone),
      address: address.trim(),
      balanceMinor: netOpeningDebt,
      dueDate: dueDate,
      notes: notes.trim(),
    );
    customers.add(cust);

    if (initialPaidMinor > 0) {
      repayments.add(CreditRepayment(
        id: 'rep-${repayments.length + 1}',
        customerId: cust.id,
        customerName: cust.name,
        amountMinor: initialPaidMinor,
        method: initialPaidMethod,
        paymentRef: initialPaidRef.isNotEmpty
            ? initialPaidRef.trim()
            : 'Initial opening deposit',
        date: DateTime.now(),
      ));
      if (activeShift != null && activeShift!.isOpen && initialPaidMethod == PaymentMethod.cash) {
        activeShift!.cashRepaymentsMinor += initialPaidMinor;
      }
    }

    notifyListeners();
    return cust;
  }

  CreditRepayment recordCreditPayment({
    required String customerId,
    required int amountMinor,
    required PaymentMethod method,
    String paymentRef = '',
  }) {
    if (amountMinor <= 0) throw ArgumentError('Amount must be greater than zero');
    final cust = customers.firstWhere((c) => c.id == customerId, orElse: () => throw ArgumentError('Customer not found'));

    cust.balanceMinor -= amountMinor;
    if (cust.balanceMinor < 0) cust.balanceMinor = 0; // No negative debt

    final repayment = CreditRepayment(
      id: 'rep-${repayments.length + 1}',
      customerId: cust.id,
      customerName: cust.name,
      amountMinor: amountMinor,
      method: method,
      paymentRef: paymentRef.trim(),
      date: DateTime.now(),
    );
    repayments.add(repayment);

    if (activeShift != null && activeShift!.isOpen && method == PaymentMethod.cash) {
      activeShift!.cashRepaymentsMinor += amountMinor;
    }

    notifyListeners();
    return repayment;
  }

  // --- SHIFT & CASH DRAWER MANAGEMENT ---

  bool get hasActiveShift => activeShift != null && activeShift!.isOpen;

  ShiftRecord startShift({required int openingFloatMinor, String notes = ''}) {
    if (hasActiveShift) {
      throw StateError('A shift is already open. Reconcile and close the active shift first.');
    }
    _nextShiftSeq++;
    final shiftNo = 'SH-${_nextShiftSeq.toString().padLeft(4, '0')}';
    final user = authService.currentUser;
    final shift = ShiftRecord(
      id: 'shift-${DateTime.now().millisecondsSinceEpoch}-$_nextShiftSeq',
      shiftNo: shiftNo,
      cashierId: user?.id ?? 'user-default',
      cashierName: user?.name ?? 'Cashier',
      startTime: DateTime.now(),
      openingFloatMinor: openingFloatMinor,
      notes: notes.trim(),
    );
    activeShift = shift;
    notifyListeners();
    return shift;
  }

  ShiftRecord closeShift({required int actualCashCountedMinor, String notes = ''}) {
    final shift = activeShift;
    if (shift == null || !shift.isOpen) {
      throw StateError('No active shift to close');
    }
    shift.isOpen = false;
    shift.endTime = DateTime.now();
    shift.actualCashCountedMinor = actualCashCountedMinor;
    if (notes.trim().isNotEmpty) {
      shift.notes = shift.notes.isEmpty ? notes.trim() : '${shift.notes}\nClose notes: ${notes.trim()}';
    }
    shiftHistory.add(shift);
    activeShift = null;
    notifyListeners();
    return shift;
  }

  void recordShiftCashOut({required int amountMinor, required String reason, String payee = ''}) {
    if (!hasActiveShift) throw StateError('No active shift open');
    addExpense(
      category: ExpenseCategory.misc,
      amountMinor: amountMinor,
      description: reason,
      paymentMethod: PaymentMethod.cash,
      isDrawerCash: true,
      payee: payee,
    );
  }

  // --- FINANCE MODULE (INCOME & EXPENDITURE) ---

  ExpenseRecord addExpense({
    required ExpenseCategory category,
    required int amountMinor,
    required String description,
    required PaymentMethod paymentMethod,
    bool isDrawerCash = false,
    String payee = '',
    String receiptRef = '',
    DateTime? date,
  }) {
    _requireModule('finance');
    if (amountMinor <= 0) throw ArgumentError('Expense amount must be greater than zero');
    _nextExpSeq++;
    final exp = ExpenseRecord(
      id: 'exp-${DateTime.now().millisecondsSinceEpoch}-$_nextExpSeq',
      category: category,
      amountMinor: amountMinor,
      description: description.trim(),
      paymentMethod: paymentMethod,
      isDrawerCash: isDrawerCash,
      payee: payee.trim(),
      receiptRef: receiptRef.trim(),
      date: date ?? DateTime.now(),
      recordedBy: authService.currentUser?.name ?? 'Admin',
    );
    expenses.add(exp);

    if (isDrawerCash && activeShift != null && activeShift!.isOpen) {
      activeShift!.cashExpensesMinor += amountMinor;
    }

    notifyListeners();
    return exp;
  }

  /// Records an audited offsetting reversal entry rather than invisibly deleting expenses.
  ExpenseRecord reverseExpense({
    required String id,
    required String reason,
  }) {
    _requireModule('finance');
    final cleanReason = reason.trim();
    if (cleanReason.isEmpty) {
      throw ArgumentError('Reversal reason is required for the audit log.');
    }
    final index = expenses.indexWhere((e) => e.id == id);
    if (index < 0) throw ArgumentError('Expense record not found');
    final original = expenses[index];
    if (original.isReversed || original.reversalOfId != null) {
      throw StateError('This expense entry has already been reversed.');
    }

    expenses[index] = original.copyWith(isReversed: true);
    _nextExpSeq++;
    final actor = authService.currentUser?.name ?? 'Admin';
    final reversal = ExpenseRecord(
      id: 'exp-rev-${DateTime.now().millisecondsSinceEpoch}-$_nextExpSeq',
      category: original.category,
      amountMinor: -original.amountMinor,
      description: 'Reversal: ${original.description} ($cleanReason)',
      paymentMethod: original.paymentMethod,
      isDrawerCash: original.isDrawerCash,
      payee: original.payee,
      receiptRef: original.receiptRef,
      date: DateTime.now(),
      recordedBy: actor,
      reversalOfId: original.id,
    );
    expenses.add(reversal);

    if (original.isDrawerCash && activeShift != null && activeShift!.isOpen) {
      activeShift!.cashExpensesMinor -= original.amountMinor;
    }
    notifyListeners();
    return reversal;
  }

  void deleteExpense(String id) {
    reverseExpense(id: id, reason: 'Ledger correction');
  }

  OtherIncomeRecord addOtherIncome({
    required OtherIncomeCategory category,
    required int amountMinor,
    required String description,
    required PaymentMethod paymentMethod,
    bool isDrawerCash = false,
    String payer = '',
    DateTime? date,
  }) {
    _requireModule('finance');
    if (amountMinor <= 0) throw ArgumentError('Income amount must be greater than zero');
    _nextIncSeq++;
    final inc = OtherIncomeRecord(
      id: 'inc-${DateTime.now().millisecondsSinceEpoch}-$_nextIncSeq',
      category: category,
      amountMinor: amountMinor,
      description: description.trim(),
      paymentMethod: paymentMethod,
      isDrawerCash: isDrawerCash,
      payer: payer.trim(),
      date: date ?? DateTime.now(),
      recordedBy: authService.currentUser?.name ?? 'Admin',
    );
    otherIncomes.add(inc);

    if (isDrawerCash && activeShift != null && activeShift!.isOpen) {
      activeShift!.otherCashIncomeMinor += amountMinor;
    }

    notifyListeners();
    return inc;
  }

  /// Records an audited offsetting reversal entry rather than invisibly deleting income records.
  OtherIncomeRecord reverseOtherIncome({
    required String id,
    required String reason,
  }) {
    _requireModule('finance');
    final cleanReason = reason.trim();
    if (cleanReason.isEmpty) {
      throw ArgumentError('Reversal reason is required for the audit log.');
    }
    final index = otherIncomes.indexWhere((i) => i.id == id);
    if (index < 0) throw ArgumentError('Income record not found');
    final original = otherIncomes[index];
    if (original.isReversed || original.reversalOfId != null) {
      throw StateError('This income entry has already been reversed.');
    }

    otherIncomes[index] = original.copyWith(isReversed: true);
    _nextIncSeq++;
    final actor = authService.currentUser?.name ?? 'Admin';
    final reversal = OtherIncomeRecord(
      id: 'inc-rev-${DateTime.now().millisecondsSinceEpoch}-$_nextIncSeq',
      category: original.category,
      amountMinor: -original.amountMinor,
      description: 'Reversal: ${original.description} ($cleanReason)',
      paymentMethod: original.paymentMethod,
      isDrawerCash: original.isDrawerCash,
      payer: original.payer,
      date: DateTime.now(),
      recordedBy: actor,
      reversalOfId: original.id,
    );
    otherIncomes.add(reversal);

    if (original.isDrawerCash && activeShift != null && activeShift!.isOpen) {
      activeShift!.otherCashIncomeMinor -= original.amountMinor;
    }
    notifyListeners();
    return reversal;
  }

  void deleteOtherIncome(String id) {
    reverseOtherIncome(id: id, reason: 'Ledger correction');
  }

  int get totalSalesIncomeMinor =>
      canAccessModule('finance') ? sales.fold(0, (sum, s) => sum + s.totalMinor) : 0;
  int get totalOtherIncomeMinor =>
      canAccessModule('finance') ? otherIncomes.fold(0, (sum, i) => sum + i.amountMinor) : 0;
  int get totalGrossIncomeMinor => totalSalesIncomeMinor + totalOtherIncomeMinor;
  int get totalExpensesMinor =>
      canAccessModule('finance') ? expenses.fold(0, (sum, e) => sum + e.amountMinor) : 0;
  int get netOperatingProfitMinor => totalGrossIncomeMinor - totalExpensesMinor;

  int get todaySalesMinor {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return sales
        .where((s) => !s.date.isBefore(today))
        .fold(0, (sum, s) => sum + s.totalMinor);
  }

  int get todaySalesCount {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return sales.where((s) => !s.date.isBefore(today)).length;
  }

  int get todayExpensesMinor {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return expenses
        .where((e) => !e.date.isBefore(today))
        .fold(0, (sum, e) => sum + e.amountMinor);
  }

  int get todayOtherIncomeMinor {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return otherIncomes
        .where((i) => !i.date.isBefore(today))
        .fold(0, (sum, i) => sum + i.amountMinor);
  }

  int get todayNetCashFlowMinor =>
      (todaySalesMinor + todayOtherIncomeMinor) - todayExpensesMinor;

  int get totalCostOfGoodsSoldMinor {
    int sum = 0;
    for (final s in sales) {
      for (final l in s.lines) {
        final item = items.firstWhere(
          (i) => i.id == l.itemId,
          orElse: () => ItemRecord(id: '', ref: '', name: '', sellingPriceMinor: 0),
        );
        sum += item.costPriceMinor * l.quantity;
      }
    }
    return sum;
  }

  int get grossMerchandiseMarginMinor =>
      totalSalesIncomeMinor - totalCostOfGoodsSoldMinor;

  double get grossMarginPercentage {
    if (totalSalesIncomeMinor == 0) return 0.0;
    return (grossMerchandiseMarginMinor / totalSalesIncomeMinor) * 100.0;
  }

  int get lowStockCount => items.where((i) => i.isLowStock || i.isOutOfStock).length;

  int get totalCreditDueMinor =>
      customers.fold(0, (sum, c) => sum + (c.balanceMinor > 0 ? c.balanceMinor : 0));

  int get creditsDueCount => customers.where((c) => c.balanceMinor > 0).length;

  // --- DECISION SUPPORT SYSTEM (DSS) RECOMMENDATIONS ---

  List<DssActionItem> getDssActionItems() {
    final list = <DssActionItem>[];

    // 1. Reorder DSS
    final outOfStock = items.where((i) => i.isOutOfStock).toList();
    final lowStock = items.where((i) => i.isLowStock).toList();
    final needRestock = [...outOfStock, ...lowStock];

    if (needRestock.isNotEmpty) {
      int estimatedRestockCapital = 0;
      for (final item in needRestock) {
        final targetQty = (item.lowStockThreshold * 2) - item.onHand;
        final buyQty = targetQty > 0 ? targetQty : item.lowStockThreshold;
        final unitCost = item.costPriceMinor > 0
            ? item.costPriceMinor
            : (item.sellingPriceMinor * 0.7).round();
        estimatedRestockCapital += buyQty * unitCost;
      }

      final isCritical = outOfStock.isNotEmpty;
      list.add(DssActionItem(
        id: 'dss-reorder',
        category: DssCategory.reorder,
        title: isCritical
            ? '${outOfStock.length} Out of Stock & ${lowStock.length} Low Stock'
            : '${lowStock.length} Products Running Low',
        description:
            'Estimated ${formatCurrency(estimatedRestockCapital)} restock capital needed to prevent customer walkaways. Critical: ${needRestock.take(2).map((i) => i.name).join(", ")}.',
        actionLabel: 'Restock Inventory',
        severity: isCritical ? DssSeverity.critical : DssSeverity.warning,
        targetTab: 2, // Stock
        estimatedAmountMinor: estimatedRestockCapital,
      ));
    }

    // 2. Dead / Stagnant Stock Clearance DSS
    final soldItemIds = <String>{};
    for (final s in sales) {
      for (final l in s.lines) {
        soldItemIds.add(l.itemId);
      }
    }
    final slowMoving = items.where((i) => !soldItemIds.contains(i.id) && i.onHand >= 8).toList();
    if (slowMoving.isNotEmpty) {
      final tiedCapital = slowMoving.fold(
        0,
        (sum, i) =>
            sum +
            (i.costPriceMinor > 0
                ? i.costPriceMinor * i.onHand
                : (i.sellingPriceMinor * 0.7).round() * i.onHand),
      );
      list.add(DssActionItem(
        id: 'dss-dead-stock',
        category: DssCategory.deadStock,
        title: '${slowMoving.length} Stagnant Items Tying Capital',
        description:
            '${formatCurrency(tiedCapital)} in working capital is locked in zero-sales inventory (${slowMoving.take(2).map((i) => i.name).join(", ")}). Recommend 15% markdown or checkout combo to unlock cash flow.',
        actionLabel: 'Run Promo / Discount',
        severity: DssSeverity.opportunity,
        targetTab: 2, // Stock
        estimatedAmountMinor: tiedCapital,
      ));
    }

    // 3. Debtor Default Risk Scoring DSS
    final overdueDebtors = customers.where((c) => c.isOverdue).toList();
    if (overdueDebtors.isNotEmpty) {
      final totalOverdue = overdueDebtors.fold(0, (sum, c) => sum + c.balanceMinor);
      final highRisk = overdueDebtors.where((c) =>
          c.dueDate != null && DateTime.now().difference(c.dueDate!).inDays >= 7).toList();

      list.add(DssActionItem(
        id: 'dss-credit-risk',
        category: DssCategory.creditRisk,
        title: highRisk.isNotEmpty
            ? '${highRisk.length} High-Risk Debtor Default Alerts'
            : '${overdueDebtors.length} Overdue Accounts Due for Collection',
        description:
            '${formatCurrency(totalOverdue)} total past due. Priority collections: ${overdueDebtors.take(2).map((c) => "${c.name} (${formatCurrency(c.balanceMinor)})").join(", ")}. Send reminders or freeze credit line.',
        actionLabel: 'Collect Overdue Debt',
        severity: highRisk.isNotEmpty ? DssSeverity.critical : DssSeverity.warning,
        targetTab: 3, // Credit
        estimatedAmountMinor: totalOverdue,
      ));
    }

    // 4. Operating Margin & Expenditure Health DSS
    if (todayExpensesMinor > (todaySalesMinor + todayOtherIncomeMinor) && todayExpensesMinor > 0) {
      final deficit = todayExpensesMinor - (todaySalesMinor + todayOtherIncomeMinor);
      list.add(DssActionItem(
        id: 'dss-deficit',
        category: DssCategory.margin,
        title: 'Daily Operating Deficit',
        description:
            'Expenses today exceed total inflows by ${formatCurrency(deficit)}. Defer non-critical store cash outlays.',
        actionLabel: 'Review Expenses',
        severity: DssSeverity.warning,
        targetTab: 0,
        estimatedAmountMinor: deficit,
      ));
    } else if (sales.isNotEmpty) {
      list.add(DssActionItem(
        id: 'dss-margin',
        category: DssCategory.margin,
        title: 'Healthy Merchandise Margin (${grossMarginPercentage.toStringAsFixed(0)}%)',
        description:
            'Cumulative gross retail margin is ${formatCurrency(grossMerchandiseMarginMinor)} across ${sales.length} counter sales.',
        actionLabel: 'View Cashbook',
        severity: DssSeverity.info,
        targetTab: 0,
        estimatedAmountMinor: grossMerchandiseMarginMinor,
      ));
    }

    // 5. Shift & Cash Drawer Control DSS
    if (hasActiveShift) {
      final shift = activeShift!;
      list.add(DssActionItem(
        id: 'dss-shift',
        category: DssCategory.shift,
        title: '${shift.shiftNo} Live Drawer Balance',
        description:
            'Expected cash in drawer is ${formatCurrency(shift.expectedCashMinor)} (${shift.salesCount} sales). Complete end-of-shift cash count before handover.',
        actionLabel: 'Reconcile Drawer',
        severity: DssSeverity.info,
        targetTab: 1, // Sell tab
        estimatedAmountMinor: shift.expectedCashMinor,
      ));
    } else {
      list.add(const DssActionItem(
        id: 'dss-no-shift',
        category: DssCategory.shift,
        title: 'No Active Cashier Shift',
        description:
            'Cash drawer is unmonitored. Start a shift with an opening float to audit drawer cash drops, cash sales, and end-of-day handover.',
        actionLabel: 'Start Shift',
        severity: DssSeverity.warning,
        targetTab: 1, // Sell tab
      ));
    }

    return list;
  }

  List<ShopInsight> getInsights() {
    final list = <ShopInsight>[];
    for (final item in getDssActionItems()) {
      String sev = 'info';
      if (item.severity == DssSeverity.critical || item.severity == DssSeverity.warning) {
        sev = 'warning';
      } else if (item.severity == DssSeverity.opportunity) {
        sev = 'success';
      }
      list.add(ShopInsight(
        title: item.title,
        description: item.description,
        severity: sev,
      ));
    }
    return list;
  }

  // --- CLOUD SYNC, BACKUP & RESTORE ---

  Future<String> syncCloudSnapshotNow() async {
    _requireModule('settings');
    final db = _database;
    final engine = syncEngine;
    if (db == null || engine == null) {
      throw StateError('Cloud sync requires persistent storage initialization.');
    }
    final token = await firebaseAuth.getValidIdToken();
    if (token == null || token.isEmpty) {
      throw StateError('Sign in to your cloud account before syncing.');
    }
    final key = _vaultKey ?? GsVaultCrypto.randomBytes(32);
    final encryptedEnvelope = await GsVaultCrypto.encryptJsonWithKey(
      _exportPayloadInternal(),
      key,
      aad: utf8.encode('gs-store::cloud-workspace'),
    );
    final idempKey = 'store-snap-${DateTime.now().millisecondsSinceEpoch}';
    await db.enqueueOutbox(
      GsOutboxEntry(
        idempotencyKey: idempKey,
        appId: 'gs-store',
        endpoint: '/v1/gs-store/sync/push',
        collection: 'encrypted_workspace',
        recordId: 'primary',
        baseVersion: _cloudSnapshotVersion,
        payload: encryptedEnvelope,
        createdAt: DateTime.now().toUtc(),
      ),
    );
    final result = await engine.flushOutbox(bearerIdToken: token);
    if (result.status == GsSyncStatus.synced) {
      _cloudSnapshotVersion += 1;
      lastCloudBackupAt = DateTime.now();
      notifyListeners();
      return 'Encrypted Store snapshot synced to cloud (v$_cloudSnapshotVersion).';
    }
    if (result.status == GsSyncStatus.conflict) {
      return 'Cloud conflict detected on v$_cloudSnapshotVersion — local data preserved without overwrite.';
    }
    return 'Queued offline (${result.remainingCount} pending) — will sync when online.';
  }

  Map<String, dynamic> exportBackupPayload() {
    _requireModule('settings');
    return _exportPayloadInternal();
  }

  Map<String, dynamic> _exportPayloadInternal() => {
        'shopName': shopName,
        'shopPhone': shopPhone,
        'shopLocation': shopLocation,
        'shopLogo': shopLogo,
        'currencyCode': currencyCode,
        'currencySymbol': currencySymbol,
        'currencyName': currencyName,
        'minorUnitName': minorUnitName,
        'publicShopPublished': publicShopPublished,
        'publicSlug': publicSlug,
        'nextItemSeq': _nextItemSeq,
        'nextSaleSeq': _nextSaleSeq,
        'nextCustSeq': _nextCustSeq,
        'nextMoveSeq': _nextMoveSeq,
        'nextExpSeq': _nextExpSeq,
        'nextIncSeq': _nextIncSeq,
        'nextShiftSeq': _nextShiftSeq,
        'cloudSnapshotVersion': _cloudSnapshotVersion,
        'auth': authService.toJson(),
        'items': items.map((i) => i.toJson()).toList(),
        'stockMovements': stockMovements.map((m) => m.toJson()).toList(),
        'sales': sales.map((s) => s.toJson()).toList(),
        'customers': customers.map((c) => c.toJson()).toList(),
        'repayments': repayments.map((r) => r.toJson()).toList(),
        'expenses': expenses.map((e) => e.toJson()).toList(),
        'otherIncomes': otherIncomes.map((i) => i.toJson()).toList(),
        'shiftHistory': shiftHistory.map((s) => s.toJson()).toList(),
        'activeShift': activeShift?.toJson(),
      };

  Map<String, int> getSummaryCounts() => {
        'products': items.length,
        'sales': sales.length,
        'movements': stockMovements.length,
        'customers': customers.length,
        'expenses': expenses.length,
        'otherIncomes': otherIncomes.length,
        'shifts': shiftHistory.length + (hasActiveShift ? 1 : 0),
        'users': authService.users.length,
      };

  void restoreBackupPayload(Map<String, dynamic> payload) {
    _requireModule('settings');
    _restorePayloadInternal(payload, persist: true);
  }

  void _restorePayloadInternal(
    Map<String, dynamic> payload, {
    required bool persist,
  }) {
    _suppressPersist = true;
    try {
      if (payload['shopName'] is String) shopName = payload['shopName'] as String;
      if (payload['shopPhone'] is String) shopPhone = payload['shopPhone'] as String;
      if (payload['shopLocation'] is String) shopLocation = payload['shopLocation'] as String;
      if (payload.containsKey('shopLogo')) shopLogo = payload['shopLogo'] as String?;
      if (payload['currencyCode'] is String) currencyCode = payload['currencyCode'] as String;
      if (payload['currencySymbol'] is String) currencySymbol = payload['currencySymbol'] as String;
      if (payload['currencyName'] is String) currencyName = payload['currencyName'] as String;
      if (payload['minorUnitName'] is String) minorUnitName = payload['minorUnitName'] as String;
      if (payload['publicShopPublished'] is bool) publicShopPublished = payload['publicShopPublished'] as bool;
      if (payload['publicSlug'] is String) publicSlug = payload['publicSlug'] as String;
      if (payload['nextItemSeq'] is int) _nextItemSeq = payload['nextItemSeq'] as int;
      if (payload['nextSaleSeq'] is int) _nextSaleSeq = payload['nextSaleSeq'] as int;
      if (payload['nextCustSeq'] is int) _nextCustSeq = payload['nextCustSeq'] as int;
      if (payload['nextMoveSeq'] is int) _nextMoveSeq = payload['nextMoveSeq'] as int;
      if (payload['nextExpSeq'] is int) _nextExpSeq = payload['nextExpSeq'] as int;
      if (payload['nextIncSeq'] is int) _nextIncSeq = payload['nextIncSeq'] as int;
      if (payload['nextShiftSeq'] is int) _nextShiftSeq = payload['nextShiftSeq'] as int;
      if (payload['cloudSnapshotVersion'] is int) {
        _cloudSnapshotVersion = payload['cloudSnapshotVersion'] as int;
      }

      if (payload['auth'] is Map) {
        authService.loadFromJson(Map<String, dynamic>.from(payload['auth'] as Map));
      }

      items.clear();
      if (payload['items'] is List<dynamic>) {
        for (final i in payload['items'] as List<dynamic>) {
          items.add(ItemRecord.fromJson(Map<String, dynamic>.from(i as Map)));
        }
      }

      stockMovements.clear();
      if (payload['stockMovements'] is List<dynamic>) {
        for (final m in payload['stockMovements'] as List<dynamic>) {
          stockMovements.add(StockMovement.fromJson(Map<String, dynamic>.from(m as Map)));
        }
      }

      sales.clear();
      if (payload['sales'] is List<dynamic>) {
        for (final s in payload['sales'] as List<dynamic>) {
          sales.add(SaleRecord.fromJson(Map<String, dynamic>.from(s as Map)));
        }
      }

      customers.clear();
      if (payload['customers'] is List<dynamic>) {
        for (final c in payload['customers'] as List<dynamic>) {
          customers.add(CustomerCredit.fromJson(Map<String, dynamic>.from(c as Map)));
        }
      }

      repayments.clear();
      if (payload['repayments'] is List<dynamic>) {
        for (final r in payload['repayments'] as List<dynamic>) {
          repayments.add(CreditRepayment.fromJson(Map<String, dynamic>.from(r as Map)));
        }
      }

      expenses.clear();
      if (payload['expenses'] is List<dynamic>) {
        for (final e in payload['expenses'] as List<dynamic>) {
          expenses.add(ExpenseRecord.fromJson(Map<String, dynamic>.from(e as Map)));
        }
      }

      otherIncomes.clear();
      if (payload['otherIncomes'] is List<dynamic>) {
        for (final i in payload['otherIncomes'] as List<dynamic>) {
          otherIncomes.add(OtherIncomeRecord.fromJson(Map<String, dynamic>.from(i as Map)));
        }
      }

      shiftHistory.clear();
      if (payload['shiftHistory'] is List<dynamic>) {
        for (final s in payload['shiftHistory'] as List<dynamic>) {
          shiftHistory.add(ShiftRecord.fromJson(Map<String, dynamic>.from(s as Map)));
        }
      }

      if (payload['activeShift'] is Map) {
        activeShift = ShiftRecord.fromJson(Map<String, dynamic>.from(payload['activeShift'] as Map));
      } else {
        activeShift = null;
      }

      if (_nextItemSeq < items.length) _nextItemSeq = items.length;
      if (_nextSaleSeq < sales.length) _nextSaleSeq = sales.length;
      if (_nextCustSeq < customers.length) _nextCustSeq = customers.length;
      if (_nextMoveSeq < stockMovements.length) _nextMoveSeq = stockMovements.length;

      cart.clear();
    } finally {
      _suppressPersist = false;
    }

    if (persist) {
      notifyListeners();
    } else {
      super.notifyListeners();
    }
  }

  // --- CSV EXPORTS & IMPORTS ---

  String exportProductsCsv() {
    return GsDataPortabilityService.toCsv(
      headers: ['Item Ref', 'Name', 'Category', 'Unit', 'Price ($currencyCode)', 'On Hand', 'Low Stock Qty', 'Barcode'],
      rows: items
          .map((i) => [
                i.ref,
                i.name,
                i.category,
                i.unit.label,
                (i.sellingPriceMinor / 100).toStringAsFixed(2),
                i.onHand,
                i.lowStockThreshold,
                i.barcode,
              ])
          .toList(),
    );
  }

  String exportSalesCsv() {
    return GsDataPortabilityService.toCsv(
      headers: ['Receipt No', 'Date', 'Total ($currencyCode)', 'Payment Method', 'Reference', 'Customer'],
      rows: sales
          .map((s) => [
                s.receiptNo,
                s.date.toIso8601String(),
                (s.totalMinor / 100).toStringAsFixed(2),
                s.paymentMethod.name.toUpperCase(),
                s.paymentRef,
                s.customerName ?? 'Walk-in',
              ])
          .toList(),
    );
  }

  String exportCreditCsv() {
    return GsDataPortabilityService.toCsv(
      headers: ['Customer Name', 'Phone', 'Address', 'Balance ($currencyCode)', 'Due Date', 'Notes'],
      rows: customers
          .map((c) => [
                c.name,
                c.phone,
                c.address,
                (c.balanceMinor / 100).toStringAsFixed(2),
                c.dueDate?.toIso8601String() ?? 'None',
                c.notes,
              ])
          .toList(),
    );
  }

  String exportMovementsCsv() {
    return GsDataPortabilityService.toCsv(
      headers: ['Movement ID', 'Item Ref', 'Change Qty', 'Reason', 'Date', 'Note'],
      rows: stockMovements
          .map((m) => [
                m.id,
                m.itemRef,
                m.changeQty,
                m.reason.label,
                m.date.toIso8601String(),
                m.note,
              ])
          .toList(),
    );
  }

  String exportExpensesCsv() {
    return GsDataPortabilityService.toCsv(
      headers: ['Expense ID', 'Date', 'Category', 'Description', 'Amount ($currencyCode)', 'Payment Method', 'Drawer Cash', 'Payee', 'Receipt Ref', 'Recorded By'],
      rows: expenses
          .map((e) => [
                e.id,
                e.date.toIso8601String(),
                e.category.label,
                e.description,
                (e.amountMinor / 100).toStringAsFixed(2),
                e.paymentMethod.name.toUpperCase(),
                e.isDrawerCash ? 'YES' : 'NO',
                e.payee,
                e.receiptRef,
                e.recordedBy,
              ])
          .toList(),
    );
  }

  String exportOtherIncomeCsv() {
    return GsDataPortabilityService.toCsv(
      headers: ['Income ID', 'Date', 'Category', 'Description', 'Amount ($currencyCode)', 'Payment Method', 'Drawer Cash', 'Payer', 'Recorded By'],
      rows: otherIncomes
          .map((i) => [
                i.id,
                i.date.toIso8601String(),
                i.category.label,
                i.description,
                (i.amountMinor / 100).toStringAsFixed(2),
                i.paymentMethod.name.toUpperCase(),
                i.isDrawerCash ? 'YES' : 'NO',
                i.payer,
                i.recordedBy,
              ])
          .toList(),
    );
  }

  String exportShiftsCsv() {
    return GsDataPortabilityService.toCsv(
      headers: ['Shift No', 'Cashier', 'Start Time', 'End Time', 'Status', 'Opening Float ($currencyCode)', 'Cash Sales ($currencyCode)', 'Cash In Drawer ($currencyCode)', 'Actual Count ($currencyCode)', 'Variance ($currencyCode)', 'Notes'],
      rows: [...shiftHistory, if (activeShift != null) activeShift!]
          .map((s) => [
                s.shiftNo,
                s.cashierName,
                s.startTime.toIso8601String(),
                s.endTime?.toIso8601String() ?? 'ACTIVE',
                s.isOpen ? 'OPEN' : 'CLOSED',
                (s.openingFloatMinor / 100).toStringAsFixed(2),
                (s.cashSalesMinor / 100).toStringAsFixed(2),
                (s.expectedCashMinor / 100).toStringAsFixed(2),
                s.actualCashCountedMinor != null ? (s.actualCashCountedMinor! / 100).toStringAsFixed(2) : 'PENDING',
                s.varianceMinor != null ? (s.varianceMinor! / 100).toStringAsFixed(2) : 'PENDING',
                s.notes,
              ])
          .toList(),
    );
  }

  String exportItemsCsv() => exportProductsCsv();
  String exportCustomersCsv() => exportCreditCsv();

  List<String> detectDuplicateProductsCsv(List<Map<String, String>> rows) {
    final existingNames = <String>{
      for (final i in items) i.name.trim().toLowerCase(),
    };
    final existingBarcodes = <String>{
      for (final i in items)
        if (i.barcode.trim().isNotEmpty) i.barcode.trim().toLowerCase(),
    };
    final warnings = <String>[];
    for (final row in rows) {
      final name = (row['Name'] ?? row['name'] ?? row['item_name'] ?? '').trim();
      final barcode = (row['Barcode'] ?? row['barcode'] ?? '').trim();
      if (name.isEmpty) continue;
      if (existingNames.contains(name.toLowerCase()) ||
          (barcode.isNotEmpty && existingBarcodes.contains(barcode.toLowerCase()))) {
        warnings.add('$name${barcode.isNotEmpty ? " [$barcode]" : ""}');
      }
    }
    return warnings;
  }

  int importProductsFromCsv(List<Map<String, String>> rows) {
    _requireModule('stock');
    final existingNames = <String>{
      for (final i in items) i.name.trim().toLowerCase(),
    };
    final existingBarcodes = <String>{
      for (final i in items)
        if (i.barcode.trim().isNotEmpty) i.barcode.trim().toLowerCase(),
    };

    int count = 0;
    for (final row in rows) {
      final name = (row['Name'] ?? row['name'] ?? row['item_name'] ?? '').trim();
      if (name.isEmpty) continue;
      final barcode = (row['Barcode'] ?? row['barcode'] ?? '').trim();
      if (existingNames.contains(name.toLowerCase()) ||
          (barcode.isNotEmpty && existingBarcodes.contains(barcode.toLowerCase()))) {
        continue;
      }

      String? priceStr = row['Price'] ?? row['price'] ?? row['selling_price_ghs'];
      if (priceStr == null) {
        for (final entry in row.entries) {
          if (entry.key.toLowerCase().startsWith('price')) {
            priceStr = entry.value;
            break;
          }
        }
      }
      final priceMinor = parseStoreMinor(priceStr ?? '0') ?? 0;
      final qtyStr = row['On Hand'] ?? row['qty'] ?? row['opening_qty'] ?? '0';
      final qty = int.tryParse(qtyStr.trim()) ?? 0;
      final category = row['Category'] ?? row['category'] ?? 'General';

      addItem(
        name: name,
        sellingPriceMinor: priceMinor,
        onHand: qty,
        category: category,
        barcode: barcode,
      );
      existingNames.add(name.toLowerCase());
      if (barcode.isNotEmpty) existingBarcodes.add(barcode.toLowerCase());
      count++;
    }
    return count;
  }

  // Seed sample retail demo items
  void _seedDefaultData() {
    addItem(name: 'Ideal Milk 160g', sellingPriceMinor: 850, costPriceMinor: 650, category: 'Provisions', onHand: 24, lowStockThreshold: 6);
    addItem(name: 'Gusto Jasmine Rice 5kg', sellingPriceMinor: 9500, costPriceMinor: 7800, category: 'Grains & Rice', onHand: 8, lowStockThreshold: 3);
    addItem(name: 'Frytol Cooking Oil 1L', sellingPriceMinor: 3800, costPriceMinor: 3100, category: 'Oils', onHand: 12, lowStockThreshold: 4);
    addItem(name: 'Milo 400g Tin', sellingPriceMinor: 4200, costPriceMinor: 3400, category: 'Provisions', onHand: 3, lowStockThreshold: 5); // Low stock!
    addItem(name: 'Pepsodent Cavity Fighter 140g', sellingPriceMinor: 1500, costPriceMinor: 1100, category: 'Toiletries', onHand: 18, lowStockThreshold: 5);
    addItem(name: 'Key Soap Bar 200g', sellingPriceMinor: 1200, costPriceMinor: 900, category: 'Cleaning', onHand: 0, lowStockThreshold: 5); // Out of stock!

    addCustomer(
      name: 'Sister Mary Appiah',
      phone: '024 411 2233',
      address: 'Near Chief Palace',
      initialBalanceMinor: 4500, // GH₵45.00
      dueDate: DateTime.now().add(const Duration(days: 3)),
      notes: 'Weekly provisions credit',
    );
    addCustomer(
      name: 'Kofi Owusu',
      phone: '020 889 9776',
      address: 'Block B, Market St',
      initialBalanceMinor: 8000, // GH₵80.00
      dueDate: DateTime.now().subtract(const Duration(days: 2)), // Overdue!
      notes: 'Agreed repayment on Friday',
    );

    // Seed sample operating expenses
    addExpense(
      category: ExpenseCategory.utilities,
      amountMinor: 12000, // GH₵120.00
      description: 'Electricity prepaid meter token',
      paymentMethod: PaymentMethod.momo,
      payee: 'ECG Prepaid Vendor',
    );
    addExpense(
      category: ExpenseCategory.packaging,
      amountMinor: 4500, // GH₵45.00
      description: 'Poly carrier bags (5 bundles)',
      paymentMethod: PaymentMethod.cash,
      isDrawerCash: false,
      payee: 'Accra Plastics Ltd',
    );

    // Seed sample auxiliary income
    addOtherIncome(
      category: OtherIncomeCategory.posCommission,
      amountMinor: 3500, // GH₵35.00
      description: 'POS cash-out agency commission',
      paymentMethod: PaymentMethod.cash,
      isDrawerCash: false,
      payer: 'Agency Banking',
    );

    // Seed a closed previous shift
    final prevShift = ShiftRecord(
      id: 'shift-prev-1',
      shiftNo: 'SH-0001',
      cashierId: 'user-admin-1',
      cashierName: 'Sister Mary (Cashier)',
      startTime: DateTime.now().subtract(const Duration(days: 1, hours: 8)),
      endTime: DateTime.now().subtract(const Duration(days: 1)),
      isOpen: false,
      openingFloatMinor: 5000, // GH₵50.00
      cashSalesMinor: 25000, // GH₵250.00
      cashRepaymentsMinor: 2000, // GH₵20.00
      otherCashIncomeMinor: 0,
      cashExpensesMinor: 1500, // GH₵15.00
      momoSalesMinor: 18000,
      creditSalesMinor: 0,
      salesCount: 8,
      actualCashCountedMinor: 30500, // GH₵305.00 (Balanced!)
      notes: 'Morning shift handover, balanced drawer.',
    );
    shiftHistory.add(prevShift);
    _nextShiftSeq = 1;
  }
}
