import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:gs_admin/gs_admin.dart';
import 'package:gs_storage/gs_storage.dart';
import 'church_storage.dart';

enum FinanceReportPeriod { weekly, monthly, quarterly, halfYearly, annually }

class FinanceSummaryReport {
  const FinanceSummaryReport({
    required this.period,
    required this.periodLabel,
    required this.startDate,
    required this.endDate,
    required this.totalIncomeMinor,
    required this.totalExpenseMinor,
    required this.netMovementMinor,
    required this.incomeByCategory,
    required this.expenseByCategory,
    required this.byMethod,
    required this.transactionCount,
    required this.transactions,
  });

  final FinanceReportPeriod period;
  final String periodLabel;
  final DateTime startDate;
  final DateTime endDate;
  final int totalIncomeMinor;
  final int totalExpenseMinor;
  final int netMovementMinor;
  final Map<String, int> incomeByCategory;
  final Map<String, int> expenseByCategory;
  final Map<String, int> byMethod;
  final int transactionCount;
  final List<CashEntry> transactions;

  String toSummaryText([String? customSymbol]) {
    final sym = customSymbol ?? 'GH₵';
    String fmt(int minor) {
      final absolute = minor.abs();
      return '${minor < 0 ? '-' : ''}$sym${absolute ~/ 100}.${(absolute % 100).toString().padLeft(2, '0')}';
    }

    final buffer = StringBuffer();
    buffer.writeln('=== FINANCE REPORT: $periodLabel ===');
    buffer.writeln(
        'Period: ${startDate.toLocal().toString().split(" ")[0]} to ${endDate.toLocal().toString().split(" ")[0]}');
    buffer.writeln('Total Income: ${fmt(totalIncomeMinor)}');
    buffer.writeln('Total Expenses: ${fmt(totalExpenseMinor)}');
    buffer.writeln('Net Movement: ${fmt(netMovementMinor)}');
    buffer.writeln('Transactions Count: $transactionCount\n');

    buffer.writeln('--- Income by Category ---');
    for (final entry in incomeByCategory.entries) {
      buffer.writeln('${entry.key}: ${fmt(entry.value)}');
    }

    buffer.writeln('\n--- Expenses by Category ---');
    for (final entry in expenseByCategory.entries) {
      buffer.writeln('${entry.key}: ${fmt(entry.value)}');
    }

    buffer.writeln('\n--- Movement by Method ---');
    for (final entry in byMethod.entries) {
      buffer.writeln('${entry.key}: ${fmt(entry.value)}');
    }

    return buffer.toString();
  }
}

class MeetingMetrics {
  const MeetingMetrics({
    required this.meeting,
    required this.membersPresent,
    required this.visitorsPresent,
    required this.totalPresent,
    required this.memberAttendanceRate,
  });

  final MeetingRecord meeting;
  final int membersPresent;
  final int visitorsPresent;
  final int totalPresent;
  final double memberAttendanceRate;
}

typedef ChurchDemoStore = ChurchStore;

/// Primary production store for Church (`gs-church`).
///
/// - Persists member records, visitor follow-up histories, meeting attendance,
///   and integer-pesewa financial ledgers inside an AES-256-GCM encrypted
///   IndexedDB database (`gs_db_gs-church`) via [GsOfflineDatabase].
/// - Transparently migrates legacy `gs-church-store:v1` `localStorage` data
///   into IndexedDB and removes the legacy plaintext key.
/// - Enforces role-based access control at the repository/store boundary.
/// - Implements immutable cashbook reversals rather than invisible deletion.
class ChurchStore extends ChangeNotifier {
  ChurchStore({
    String? initialAdminPin,
    String initialAdminName = 'Administrator',
    bool initiallyUnlocked = false,
    ChurchLocalStorage? storage,
    GsOfflineDatabase? database,
    List<int>? vaultKey,
    bool? autoLoad,
  })  : _database = database,
        _vaultKey = vaultKey,
        storage = storage ??
            (ChurchLocalStorage.isFlutterTest
                ? ChurchLocalStorage.inMemory()
                : ChurchLocalStorage()),
        firebaseAuth = GsFirebaseAuthClient(
          appId: 'gs-church',
          database: database,
        ),
        syncEngine = database != null
            ? GsSyncEngine(
                database: database,
                apiOrigin: GsTelemetryService.defaultApiBase,
              )
            : null,
        authService = GsAuthService(
          initialRoles: GsRole.defaultsForApp('gs-church'),
          adminPin: initialAdminPin,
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
    if ((autoLoad ?? true) && _database == null) {
      _loadFromStorage();
    }
  }

  /// Opens durable IndexedDB storage (`gs_db_gs-church`) with AES-256-GCM encryption
  /// at rest and automatic migration from legacy `gs-church-store:v1`.
  static Future<ChurchStore> openPersistent({
    GsStorageBackend? customBackend,
  }) async {
    Map<String, dynamic>? migratedLegacyPayload;
    final db = await GsOfflineDatabase.open(
      appId: 'gs-church',
      schemaVersion: 2,
      customBackend: customBackend,
      legacyLocalStorageKey: 'gs-church-store:v1',
      onMigrateLegacyLocalStorage: (rawJson, _) async {
        final decoded = jsonDecode(rawJson);
        if (decoded is Map) {
          migratedLegacyPayload = Map<String, dynamic>.from(decoded);
        }
      },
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

    final store = ChurchStore(
      storage: ChurchLocalStorage.inMemory(),
      database: db,
      vaultKey: vaultKey,
      autoLoad: false,
    );
    await store.firebaseAuth.initialize();

    if (migratedLegacyPayload != null) {
      store._restorePayloadInternal(migratedLegacyPayload!, persist: true);
    } else {
      final existing = await db.getSnapshot('workspace', encryptionKey: vaultKey);
      if (existing != null && existing.isNotEmpty) {
        store._restorePayloadInternal(existing, persist: false);
      }
    }
    return store;
  }

  factory ChurchStore.inMemory() => ChurchStore(
        storage: ChurchLocalStorage.inMemory(),
        autoLoad: false,
      );

  final GsOfflineDatabase? _database;
  final List<int>? _vaultKey;
  final ChurchLocalStorage storage;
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

  void _loadFromStorage() {
    final payload = storage.loadPayload();
    if (payload != null && payload.isNotEmpty) {
      _restorePayloadInternal(payload, persist: false);
    }
  }

  void _persist() {
    if (_suppressPersist) return;
    final snapshot = _exportPayloadInternal();
    lastLocalSaveAt = DateTime.now();
    final db = _database;
    if (db != null) {
      final key = _vaultKey;
      _pendingWrite = _pendingWrite.then(
        (_) => db.putSnapshot('workspace', snapshot, encryptionKey: key),
      );
    } else {
      storage.savePayload(snapshot);
    }
  }

  @override
  void notifyListeners() {
    _persist();
    super.notifyListeners();
  }

  /// Checks whether the current session may access [module].
  /// Before initial PIN enrollment (e.g. headless unit tests), returns `true`;
  /// once an admin account exists, delegates strictly to [GsAuthService.canAccess].
  bool canAccessModule(String module) {
    if (!authService.isInitialized) return true;
    authService.touchActivity();
    return authService.canAccess(module);
  }

  void _requireModule(String module) {
    if (!canAccessModule(module)) {
      throw StateError(
        'Access denied: your current role is not authorized for "$module".',
      );
    }
  }

  /// Clears device local storage and restores store to blank initial state.
  void resetLocalVault() {
    _requireModule('settings');
    storage.clearPayload();
    members.clear();
    visitors.clear();
    meetings.clear();
    transactions.clear();
    _memberAttendance.clear();
    _visitorAttendance.clear();
    churchName = 'My Church';
    churchLogo = null;
    activeMeetingId = null;
    notifyListeners();
  }

  String churchName = 'My Church';
  String? churchLogo;
  String currencyCode = 'GHS';
  String currencySymbol = 'GH₵';
  String currencyName = 'Ghana Cedis';
  String minorUnitName = 'Pesewas';

  final List<MemberRecord> members = [];
  final List<VisitorRecord> visitors = [];
  final List<MeetingRecord> meetings = [];
  final List<CashEntry> transactions = [];

  // meetingId -> Set of member IDs
  final Map<String, Set<String>> _memberAttendance = {};
  // meetingId -> Set of visitor IDs
  final Map<String, Set<String>> _visitorAttendance = {};

  String? activeMeetingId;
  int _nextId = 0;

  String _id(String prefix) => '$prefix-${++_nextId}';

  bool get hasAdminPin => authService.isInitialized;
  bool get isUnlocked => authService.isUnlocked;
  String get adminName {
    if (authService.currentUser != null) return authService.currentUser!.name;
    for (final u in authService.users) {
      if (u.roleId == GsRole.admin.id) return u.name;
    }
    return 'Administrator';
  }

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

  int get memberCount => members.length;
  int get visitorCount =>
      visitors.where((v) => v.convertedMemberId == null).length;

  MeetingRecord? get activeMeeting {
    for (final meeting in meetings) {
      if (meeting.id == activeMeetingId) return meeting;
    }
    return null;
  }

  int get memberPresentCount => _memberAttendance[activeMeetingId]?.length ?? 0;
  int get visitorPresentCount =>
      _visitorAttendance[activeMeetingId]?.length ?? 0;
  int get presentCount => memberPresentCount + visitorPresentCount;

  double get memberAttendanceRate =>
      members.isEmpty ? 0.0 : (memberPresentCount / members.length) * 100.0;

  bool isPresent(String memberId, [String? meetingId]) {
    final target = meetingId ?? activeMeetingId;
    return _memberAttendance[target]?.contains(memberId) ?? false;
  }

  bool isVisitorPresent(String visitorId, [String? meetingId]) {
    final target = meetingId ?? activeMeetingId;
    return _visitorAttendance[target]?.contains(visitorId) ?? false;
  }

  MeetingMetrics? getActiveMeetingMetrics() {
    if (activeMeeting == null) return null;
    return MeetingMetrics(
      meeting: activeMeeting!,
      membersPresent: memberPresentCount,
      visitorsPresent: visitorPresentCount,
      totalPresent: presentCount,
      memberAttendanceRate: memberAttendanceRate,
    );
  }

  MeetingMetrics getMeetingMetrics(MeetingRecord meeting) {
    final mCount = _memberAttendance[meeting.id]?.length ?? 0;
    final vCount = _visitorAttendance[meeting.id]?.length ?? 0;
    final rate = members.isEmpty ? 0.0 : (mCount / members.length) * 100.0;
    return MeetingMetrics(
      meeting: meeting,
      membersPresent: mCount,
      visitorsPresent: vCount,
      totalPresent: mCount + vCount,
      memberAttendanceRate: rate,
    );
  }

  void renameChurch(String value) {
    _requireModule('settings');
    final clean = value.trim();
    if (clean.isEmpty) throw ArgumentError('Church name is required');
    churchName = clean;
    notifyListeners();
  }

  void updateChurchLogo(String? value) {
    _requireModule('settings');
    final clean = value?.trim();
    churchLogo = (clean != null && clean.isNotEmpty) ? clean : null;
    notifyListeners();
  }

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
    currencyName =
        (name != null && name.trim().isNotEmpty) ? name.trim() : cleanCode;
    minorUnitName = (minorName != null && minorName.trim().isNotEmpty)
        ? minorName.trim()
        : 'cents';
    notifyListeners();
  }

  String formatCurrency(int minor) {
    final absolute = minor.abs();
    return '${minor < 0 ? '-' : ''}$currencySymbol${absolute ~/ 100}.${(absolute % 100).toString().padLeft(2, '0')}';
  }

  MemberRecord addMember({
    required String name,
    String? phone,
    String? address,
    DateTime? joinedAt,
  }) {
    _requireModule('people');
    final cleanName = name.trim();
    if (cleanName.isEmpty) throw ArgumentError('Member name is required');

    final cleanPhone = phone?.trim() ?? '';
    if (cleanPhone.isNotEmpty) {
      final phoneErr = validateGhanaPhone(cleanPhone, required: true);
      if (phoneErr != null) throw ArgumentError(phoneErr);
    }

    final value = MemberRecord(
      id: _id('member'),
      name: cleanName,
      phone: cleanPhone.isEmpty ? '' : formatGhanaPhone(cleanPhone),
      address: address?.trim() ?? '',
      joinedAt: joinedAt ?? DateTime.now(),
    );
    members.add(value);
    notifyListeners();
    return value;
  }

  VisitorRecord addVisitor({
    required String name,
    String? phone,
    String? address,
    required FollowUpPermission permission,
    DateTime? visitAt,
    String? meetingId,
  }) {
    if (!canAccessModule('people') && !canAccessModule('attendance')) {
      _requireModule('people');
    }
    final cleanName = name.trim();
    if (cleanName.isEmpty) throw ArgumentError('Visitor name is required');

    final cleanPhone = phone?.trim() ?? '';
    if (cleanPhone.isNotEmpty) {
      final phoneErr = validateGhanaPhone(cleanPhone, required: true);
      if (phoneErr != null) throw ArgumentError(phoneErr);
    }

    final value = VisitorRecord(
      id: _id('visitor'),
      name: cleanName,
      phone: cleanPhone.isEmpty ? '' : formatGhanaPhone(cleanPhone),
      address: address?.trim() ?? '',
      permission: permission,
      visitAt: visitAt ?? DateTime.now(),
      meetingId: meetingId ?? activeMeetingId,
    );
    visitors.add(value);

    final targetMeeting = meetingId ?? activeMeetingId;
    if (targetMeeting != null) {
      final set =
          _visitorAttendance.putIfAbsent(targetMeeting, () => <String>{});
      set.add(value.id);
    }

    notifyListeners();
    return value;
  }

  MemberRecord convertVisitor(String visitorId) {
    _requireModule('people');
    final visitor = visitors.firstWhere((v) => v.id == visitorId);
    if (visitor.convertedMemberId != null) {
      return members.firstWhere((m) => m.id == visitor.convertedMemberId);
    }
    final member = MemberRecord(
      id: _id('member'),
      name: visitor.name,
      phone: visitor.phone,
      address: visitor.address,
      joinedAt: DateTime.now(),
    );
    members.add(member);
    visitor.convertedMemberId = member.id;
    notifyListeners();
    return member;
  }

  MeetingRecord createMeeting(String title, {DateTime? date, String? notes}) {
    _requireModule('attendance');
    final clean = title.trim();
    if (clean.isEmpty) throw ArgumentError('Meeting title is required');
    final meeting = MeetingRecord(
      id: _id('meeting'),
      title: clean,
      date: date ?? DateTime.now(),
      notes: notes?.trim() ?? '',
    );
    meetings.add(meeting);
    activeMeetingId = meeting.id;
    _memberAttendance.putIfAbsent(meeting.id, () => <String>{});
    _visitorAttendance.putIfAbsent(meeting.id, () => <String>{});
    notifyListeners();
    return meeting;
  }

  void chooseMeeting(String meetingId) {
    _requireModule('attendance');
    if (!meetings.any((m) => m.id == meetingId)) {
      throw ArgumentError('Unknown meeting');
    }
    activeMeetingId = meetingId;
    notifyListeners();
  }

  void setPresent({
    required String memberId,
    required bool present,
    String? meetingId,
  }) {
    _requireModule('attendance');
    final target = meetingId ?? activeMeetingId;
    if (target == null) throw StateError('Select a meeting first');
    if (!members.any((m) => m.id == memberId)) {
      throw ArgumentError('Unknown member');
    }
    final checked = _memberAttendance.putIfAbsent(target, () => <String>{});
    if (present) {
      checked.add(memberId);
    } else {
      checked.remove(memberId);
    }
    notifyListeners();
  }

  void setVisitorPresent({
    required String visitorId,
    required bool present,
    String? meetingId,
  }) {
    _requireModule('attendance');
    final target = meetingId ?? activeMeetingId;
    if (target == null) throw StateError('Select a meeting first');
    if (!visitors.any((v) => v.id == visitorId)) {
      throw ArgumentError('Unknown visitor');
    }
    final checked = _visitorAttendance.putIfAbsent(target, () => <String>{});
    if (present) {
      checked.add(visitorId);
    } else {
      checked.remove(visitorId);
    }
    notifyListeners();
  }

  CashEntry recordTransaction({
    required TransactionKind kind,
    required String category,
    required String method,
    required int amountMinor,
    DateTime? date,
    String? notes,
  }) {
    _requireModule('finance');
    if (amountMinor <= 0) {
      throw ArgumentError('Enter an amount greater than zero');
    }
    if (category.trim().isEmpty || method.trim().isEmpty) {
      throw ArgumentError('Category and method required');
    }
    final entry = CashEntry(
      id: _id('cash'),
      kind: kind,
      category: category.trim(),
      method: method.trim(),
      amountMinor: amountMinor,
      date: date ?? DateTime.now(),
      currency: currencyCode,
      notes: notes?.trim() ?? '',
    );
    transactions.add(entry);
    notifyListeners();
    return entry;
  }

  /// Records an immutable ledger reversal entry rather than invisibly deleting records.
  CashEntry reverseTransaction({
    required String entryId,
    required String reason,
    DateTime? date,
  }) {
    _requireModule('finance');
    final cleanReason = reason.trim();
    if (cleanReason.isEmpty) {
      throw ArgumentError('A reversal reason is required for the audit trail.');
    }
    final index = transactions.indexWhere((t) => t.id == entryId);
    if (index < 0) {
      throw ArgumentError('Transaction not found.');
    }
    final original = transactions[index];
    if (original.isReversed || original.reversalOfId != null) {
      throw StateError('This transaction has already been reversed.');
    }

    transactions[index] = original.copyWith(isReversed: true);
    final actor = authService.currentUser?.name ?? 'Administrator';
    final reversal = CashEntry(
      id: _id('cash-rev'),
      kind: original.kind,
      category: 'Reversal: ${original.category}',
      method: original.method,
      amountMinor: -original.amountMinor,
      date: date ?? DateTime.now(),
      currency: original.currency,
      notes: 'Reversal of ${original.id} by $actor — $cleanReason',
      reversalOfId: original.id,
    );
    transactions.add(reversal);
    notifyListeners();
    return reversal;
  }

  int get incomeMinor {
    if (!canAccessModule('finance')) return 0;
    return transactions
        .where((t) => t.kind == TransactionKind.income)
        .fold(0, (int sum, CashEntry t) => sum + t.amountMinor);
  }

  int get expenseMinor {
    if (!canAccessModule('finance')) return 0;
    return transactions
        .where((t) => t.kind == TransactionKind.expense)
        .fold(0, (int sum, CashEntry t) => sum + t.amountMinor);
  }

  int get netMovementMinor => incomeMinor - expenseMinor;

  /// Generates summary finance reports across weekly, monthly, quarterly, half-yearly, and annually.
  FinanceSummaryReport generateFinanceReport({
    required FinanceReportPeriod period,
    DateTime? referenceDate,
  }) {
    _requireModule('finance');
    final ref = referenceDate ?? DateTime.now();
    late DateTime startDate;
    late DateTime endDate;
    late String periodLabel;

    switch (period) {
      case FinanceReportPeriod.weekly:
        startDate = DateTime(ref.year, ref.month, ref.day)
            .subtract(const Duration(days: 6));
        endDate = DateTime(ref.year, ref.month, ref.day, 23, 59, 59);
        periodLabel =
            'Weekly (${startDate.day}/${startDate.month} - ${endDate.day}/${endDate.month}/${endDate.year})';
        break;
      case FinanceReportPeriod.monthly:
        startDate = DateTime(ref.year, ref.month, 1);
        final nextMonth = ref.month == 12
            ? DateTime(ref.year + 1, 1, 1)
            : DateTime(ref.year, ref.month + 1, 1);
        endDate = nextMonth.subtract(const Duration(seconds: 1));
        periodLabel = 'Monthly (${_monthName(ref.month)} ${ref.year})';
        break;
      case FinanceReportPeriod.quarterly:
        final quarter = ((ref.month - 1) ~/ 3) + 1;
        final startMonth = (quarter - 1) * 3 + 1;
        startDate = DateTime(ref.year, startMonth, 1);
        final endMonth = startMonth + 3;
        final nextQuarter = endMonth > 12
            ? DateTime(ref.year + 1, 1, 1)
            : DateTime(ref.year, endMonth, 1);
        endDate = nextQuarter.subtract(const Duration(seconds: 1));
        periodLabel = 'Quarter $quarter ($ref.year)';
        break;
      case FinanceReportPeriod.halfYearly:
        final half = ref.month <= 6 ? 1 : 2;
        startDate = DateTime(ref.year, half == 1 ? 1 : 7, 1);
        final nextHalf =
            half == 1 ? DateTime(ref.year, 7, 1) : DateTime(ref.year + 1, 1, 1);
        endDate = nextHalf.subtract(const Duration(seconds: 1));
        periodLabel = 'Half Year $half ($ref.year)';
        break;
      case FinanceReportPeriod.annually:
        startDate = DateTime(ref.year, 1, 1);
        endDate = DateTime(ref.year, 12, 31, 23, 59, 59);
        periodLabel = 'Annual (${ref.year})';
        break;
    }

    final filtered = transactions.where((t) {
      return !t.date.isBefore(startDate) && !t.date.isAfter(endDate);
    }).toList();

    int inc = 0;
    int exp = 0;
    final incCat = <String, int>{};
    final expCat = <String, int>{};
    final methods = <String, int>{};

    for (final t in filtered) {
      if (t.kind == TransactionKind.income) {
        inc += t.amountMinor;
        incCat[t.category] = (incCat[t.category] ?? 0) + t.amountMinor;
      } else {
        exp += t.amountMinor;
        expCat[t.category] = (expCat[t.category] ?? 0) + t.amountMinor;
      }
      methods[t.method] = (methods[t.method] ?? 0) + t.amountMinor;
    }

    return FinanceSummaryReport(
      period: period,
      periodLabel: periodLabel,
      startDate: startDate,
      endDate: endDate,
      totalIncomeMinor: inc,
      totalExpenseMinor: exp,
      netMovementMinor: inc - exp,
      incomeByCategory: incCat,
      expenseByCategory: expCat,
      byMethod: methods,
      transactionCount: filtered.length,
      transactions: filtered,
    );
  }

  static String _monthName(int month) {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December'
    ];
    return months[month - 1];
  }

  // --- Cloud Sync (Optional Firebase Auth + Encrypted Snapshot) ---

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
      aad: utf8.encode('gs-church::cloud-workspace'),
    );
    final idempKey = 'church-snap-${DateTime.now().millisecondsSinceEpoch}';
    await db.enqueueOutbox(
      GsOutboxEntry(
        idempotencyKey: idempKey,
        appId: 'gs-church',
        endpoint: '/v1/gs-church/sync/push',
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
      return 'Encrypted Church snapshot synced to cloud (v$_cloudSnapshotVersion).';
    }
    if (result.status == GsSyncStatus.conflict) {
      return 'Cloud conflict detected on v$_cloudSnapshotVersion — local data preserved without overwrite.';
    }
    return 'Queued offline (${result.remainingCount} pending) — will sync when online.';
  }

  // --- Export and Backup Integration ---

  Map<String, dynamic> exportBackupPayload() {
    _requireModule('settings');
    return _exportPayloadInternal();
  }

  Map<String, dynamic> _exportPayloadInternal() => {
        'churchName': churchName,
        'churchLogo': churchLogo,
        'currencyCode': currencyCode,
        'currencySymbol': currencySymbol,
        'currencyName': currencyName,
        'minorUnitName': minorUnitName,
        'nextId': _nextId,
        'cloudSnapshotVersion': _cloudSnapshotVersion,
        'auth': authService.toJson(),
        'members': members.map((m) => m.toJson()).toList(),
        'visitors': visitors.map((v) => v.toJson()).toList(),
        'meetings': meetings.map((m) => m.toJson()).toList(),
        'transactions': transactions.map((t) => t.toJson()).toList(),
        'memberAttendance':
            _memberAttendance.map((k, v) => MapEntry(k, v.toList())),
        'visitorAttendance':
            _visitorAttendance.map((k, v) => MapEntry(k, v.toList())),
      };

  Map<String, int> getSummaryCounts() => {
        'members': members.length,
        'visitors': visitors.length,
        'meetings': meetings.length,
        'transactions': transactions.length,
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
      if (payload['churchName'] is String) {
        churchName = payload['churchName'] as String;
      }
      if (payload.containsKey('churchLogo')) {
        churchLogo = payload['churchLogo'] as String?;
      }
      if (payload['currencyCode'] is String) {
        currencyCode = payload['currencyCode'] as String;
      }
      if (payload['currencySymbol'] is String) {
        currencySymbol = payload['currencySymbol'] as String;
      }
      if (payload['currencyName'] is String) {
        currencyName = payload['currencyName'] as String;
      }
      if (payload['minorUnitName'] is String) {
        minorUnitName = payload['minorUnitName'] as String;
      }
      if (payload['nextId'] is int) {
        _nextId = payload['nextId'] as int;
      }
      if (payload['cloudSnapshotVersion'] is int) {
        _cloudSnapshotVersion = payload['cloudSnapshotVersion'] as int;
      }
      if (payload['auth'] is Map) {
        authService.loadFromJson(
          Map<String, dynamic>.from(payload['auth'] as Map),
        );
      }

      members.clear();
      if (payload['members'] is List<dynamic>) {
        for (final m in payload['members'] as List<dynamic>) {
          members.add(
            MemberRecord.fromJson(Map<String, dynamic>.from(m as Map)),
          );
        }
      }

      visitors.clear();
      if (payload['visitors'] is List<dynamic>) {
        for (final v in payload['visitors'] as List<dynamic>) {
          visitors.add(
            VisitorRecord.fromJson(Map<String, dynamic>.from(v as Map)),
          );
        }
      }

      meetings.clear();
      if (payload['meetings'] is List<dynamic>) {
        for (final m in payload['meetings'] as List<dynamic>) {
          meetings.add(
            MeetingRecord.fromJson(Map<String, dynamic>.from(m as Map)),
          );
        }
      }

      transactions.clear();
      if (payload['transactions'] is List<dynamic>) {
        for (final t in payload['transactions'] as List<dynamic>) {
          transactions.add(
            CashEntry.fromJson(Map<String, dynamic>.from(t as Map)),
          );
        }
      }

      _memberAttendance.clear();
      if (payload['memberAttendance'] is Map) {
        final map = Map<String, dynamic>.from(payload['memberAttendance'] as Map);
        for (final e in map.entries) {
          if (e.value is List<dynamic>) {
            _memberAttendance[e.key] =
                (e.value as List<dynamic>).map((x) => x.toString()).toSet();
          }
        }
      }

      _visitorAttendance.clear();
      if (payload['visitorAttendance'] is Map) {
        final map =
            Map<String, dynamic>.from(payload['visitorAttendance'] as Map);
        for (final e in map.entries) {
          if (e.value is List<dynamic>) {
            _visitorAttendance[e.key] =
                (e.value as List<dynamic>).map((x) => x.toString()).toSet();
          }
        }
      }

      final maxExistingCount =
          members.length + visitors.length + meetings.length + transactions.length;
      if (_nextId < maxExistingCount) {
        _nextId = maxExistingCount + 1;
      }

      activeMeetingId = meetings.isNotEmpty ? meetings.last.id : null;
    } finally {
      _suppressPersist = false;
    }

    if (persist) {
      notifyListeners();
    } else {
      super.notifyListeners();
    }
  }

  String exportMembersCsv() {
    _requireModule('people');
    return GsDataPortabilityService.toCsv(
      headers: ['ID', 'Type', 'Name', 'Phone', 'Address', 'Date Registered'],
      rows: [
        ...members.map((m) => [
              m.id,
              'Member',
              m.name,
              m.phone,
              m.address,
              m.joinedAt.toIso8601String()
            ]),
        ...visitors.map((v) => [
              v.id,
              'Visitor',
              v.name,
              v.phone,
              v.address,
              v.visitAt.toIso8601String()
            ]),
      ],
    );
  }

  String exportAttendanceCsv() {
    _requireModule('attendance');
    final rows = <List<dynamic>>[];
    for (final meeting in meetings) {
      final mSet = _memberAttendance[meeting.id] ?? {};
      final vSet = _visitorAttendance[meeting.id] ?? {};
      for (final mId in mSet) {
        final m = members.firstWhere((x) => x.id == mId,
            orElse: () =>
                MemberRecord(id: mId, name: 'Unknown', phone: '', address: ''));
        rows.add([
          meeting.title,
          meeting.date.toIso8601String(),
          'Member',
          m.name,
          m.phone
        ]);
      }
      for (final vId in vSet) {
        final v = visitors.firstWhere((x) => x.id == vId,
            orElse: () => VisitorRecord(
                id: vId,
                name: 'Unknown',
                phone: '',
                address: '',
                permission: FollowUpPermission.notAsked,
                visitAt: meeting.date,
                meetingId: meeting.id));
        rows.add([
          meeting.title,
          meeting.date.toIso8601String(),
          'Visitor',
          v.name,
          v.phone
        ]);
      }
    }
    return GsDataPortabilityService.toCsv(
      headers: ['Meeting', 'Date', 'Type', 'Name', 'Phone'],
      rows: rows,
    );
  }

  String exportFinanceCsv() {
    _requireModule('finance');
    return GsDataPortabilityService.toCsv(
      headers: [
        'ID',
        'Date',
        'Type',
        'Category',
        'Method',
        'Amount $currencyCode',
        'Reversal Of',
        'Notes'
      ],
      rows: transactions
          .map((t) => [
                t.id,
                t.date.toIso8601String(),
                t.kind == TransactionKind.income ? 'Income' : 'Expense',
                t.category,
                t.method,
                (t.amountMinor / 100).toStringAsFixed(2),
                t.reversalOfId ?? '',
                t.notes,
              ])
          .toList(),
    );
  }

  List<String> detectDuplicatePeopleCsv(List<Map<String, String>> rows) {
    final existingPhones = <String>{
      for (final m in members)
        if (cleanGhanaPhone(m.phone).isNotEmpty) cleanGhanaPhone(m.phone),
      for (final v in visitors)
        if (cleanGhanaPhone(v.phone).isNotEmpty) cleanGhanaPhone(v.phone),
    };
    final existingNames = <String>{
      for (final m in members) m.name.trim().toLowerCase(),
      for (final v in visitors) v.name.trim().toLowerCase(),
    };
    final warnings = <String>[];
    for (final row in rows) {
      final name = (row['Name'] ?? row['name'] ?? '').trim();
      final phone = cleanGhanaPhone(row['Phone'] ?? row['phone'] ?? '');
      if (name.isEmpty) continue;
      if ((phone.isNotEmpty && existingPhones.contains(phone)) ||
          existingNames.contains(name.toLowerCase())) {
        warnings.add('$name${phone.isNotEmpty ? " ($phone)" : ""}');
      }
    }
    return warnings;
  }

  int importMembersFromCsv(List<Map<String, String>> rows) {
    _requireModule('people');
    final existingPhones = <String>{
      for (final m in members)
        if (cleanGhanaPhone(m.phone).isNotEmpty) cleanGhanaPhone(m.phone),
      for (final v in visitors)
        if (cleanGhanaPhone(v.phone).isNotEmpty) cleanGhanaPhone(v.phone),
    };
    final existingNames = <String>{
      for (final m in members) m.name.trim().toLowerCase(),
      for (final v in visitors) v.name.trim().toLowerCase(),
    };

    int count = 0;
    for (final row in rows) {
      final name = (row['Name'] ?? row['name'] ?? '').trim();
      if (name.isEmpty) continue;
      final phone = (row['Phone'] ?? row['phone'] ?? '').trim();
      final normPhone = cleanGhanaPhone(phone);
      final address = row['Address'] ?? row['address'] ?? '';
      final type = (row['Type'] ?? row['type'] ?? 'member').toLowerCase();

      if ((normPhone.isNotEmpty && existingPhones.contains(normPhone)) ||
          (normPhone.isEmpty && existingNames.contains(name.toLowerCase()))) {
        continue;
      }

      try {
        if (type == 'visitor') {
          addVisitor(
            name: name,
            phone: phone.isNotEmpty ? phone : null,
            address: address,
            permission: FollowUpPermission.notAsked,
          );
        } else {
          addMember(
            name: name,
            phone: phone.isNotEmpty ? phone : null,
            address: address,
          );
        }
        if (normPhone.isNotEmpty) existingPhones.add(normPhone);
        existingNames.add(name.toLowerCase());
        count++;
      } catch (_) {
        // Skip invalid rows gracefully
      }
    }
    return count;
  }
}

class MemberRecord {
  MemberRecord({
    required this.id,
    required this.name,
    required this.phone,
    this.address = '',
    DateTime? joinedAt,
  }) : joinedAt = joinedAt ?? DateTime.fromMillisecondsSinceEpoch(0);

  final String id;
  final String name;
  final String phone;
  final String address;
  final DateTime joinedAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'phone': phone,
        'address': address,
        'joinedAt': joinedAt.toIso8601String(),
      };

  factory MemberRecord.fromJson(Map<String, dynamic> json) => MemberRecord(
        id: json['id'] as String,
        name: json['name'] as String,
        phone: (json['phone'] as String?) ?? '',
        address: (json['address'] as String?) ?? '',
        joinedAt: json['joinedAt'] != null
            ? DateTime.tryParse(json['joinedAt'] as String) ?? DateTime.now()
            : DateTime.now(),
      );
}

enum FollowUpPermission { notAsked, yes, no }

class VisitorRecord {
  VisitorRecord({
    required this.id,
    required this.name,
    required this.phone,
    this.address = '',
    required this.permission,
    required this.visitAt,
    required this.meetingId,
    this.convertedMemberId,
  });

  final String id;
  final String name;
  final String phone;
  final String address;
  final FollowUpPermission permission;
  final DateTime visitAt;
  final String? meetingId;
  String? convertedMemberId;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'phone': phone,
        'address': address,
        'permission': permission.name,
        'visitAt': visitAt.toIso8601String(),
        'meetingId': meetingId,
        'convertedMemberId': convertedMemberId,
      };

  factory VisitorRecord.fromJson(Map<String, dynamic> json) => VisitorRecord(
        id: json['id'] as String,
        name: json['name'] as String,
        phone: (json['phone'] as String?) ?? '',
        address: (json['address'] as String?) ?? '',
        permission: FollowUpPermission.values.firstWhere(
          (e) => e.name == json['permission'],
          orElse: () => FollowUpPermission.notAsked,
        ),
        visitAt: json['visitAt'] != null
            ? DateTime.tryParse(json['visitAt'] as String) ?? DateTime.now()
            : DateTime.now(),
        meetingId: json['meetingId'] as String?,
        convertedMemberId: json['convertedMemberId'] as String?,
      );
}

class MeetingRecord {
  const MeetingRecord({
    required this.id,
    required this.title,
    required this.date,
    this.notes = '',
  });

  final String id;
  final String title;
  final DateTime date;
  final String notes;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'date': date.toIso8601String(),
        'notes': notes,
      };

  factory MeetingRecord.fromJson(Map<String, dynamic> json) => MeetingRecord(
        id: json['id'] as String,
        title: json['title'] as String,
        date: json['date'] != null
            ? DateTime.tryParse(json['date'] as String) ?? DateTime.now()
            : DateTime.now(),
        notes: (json['notes'] as String?) ?? '',
      );
}

enum TransactionKind { income, expense }

class CashEntry {
  const CashEntry({
    required this.id,
    required this.kind,
    required this.category,
    required this.method,
    required this.amountMinor,
    required this.date,
    required this.currency,
    this.notes = '',
    this.reversalOfId,
    this.isReversed = false,
  });

  final String id;
  final TransactionKind kind;
  final String category;
  final String method;
  final int amountMinor; // Integer pesewas (negative on offsetting reversal entries)
  final DateTime date;
  final String currency;
  final String notes;
  final String? reversalOfId;
  final bool isReversed;

  CashEntry copyWith({
    bool? isReversed,
  }) =>
      CashEntry(
        id: id,
        kind: kind,
        category: category,
        method: method,
        amountMinor: amountMinor,
        date: date,
        currency: currency,
        notes: notes,
        reversalOfId: reversalOfId,
        isReversed: isReversed ?? this.isReversed,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'kind': kind.name,
        'category': category,
        'method': method,
        'amountMinor': amountMinor,
        'date': date.toIso8601String(),
        'currency': currency,
        'notes': notes,
        if (reversalOfId != null) 'reversalOfId': reversalOfId,
        'isReversed': isReversed,
      };

  factory CashEntry.fromJson(Map<String, dynamic> json) => CashEntry(
        id: json['id'] as String,
        kind: TransactionKind.values.firstWhere(
          (e) => e.name == json['kind'],
          orElse: () => TransactionKind.income,
        ),
        category: json['category'] as String,
        method: json['method'] as String,
        amountMinor: (json['amountMinor'] as int?) ?? 0,
        date: json['date'] != null
            ? DateTime.tryParse(json['date'] as String) ?? DateTime.now()
            : DateTime.now(),
        currency: (json['currency'] as String?) ?? 'GHS',
        notes: (json['notes'] as String?) ?? '',
        reversalOfId: json['reversalOfId'] as String?,
        isReversed: (json['isReversed'] as bool?) ?? false,
      );
}

int? parseCurrencyMinor(String input) => parseGhsMinor(input);

int? parseGhsMinor(String input) {
  final cleaned = input.trim();
  if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(cleaned)) return null;
  final parts = cleaned.split('.');
  final cedis = int.tryParse(parts[0]);
  if (cedis == null) return null;
  final pesewas = parts.length == 1 ? 0 : int.parse(parts[1].padRight(2, '0'));
  final value = cedis * 100 + pesewas;
  return value > 0 ? value : null;
}

String formatGhs(int minor) {
  final absolute = minor.abs();
  return '${minor < 0 ? '-' : ''}GH₵${absolute ~/ 100}.${(absolute % 100).toString().padLeft(2, '0')}';
}
