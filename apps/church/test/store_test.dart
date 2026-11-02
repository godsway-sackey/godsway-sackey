import 'package:flutter_test/flutter_test.dart';
import 'package:gs_admin/gs_admin.dart';
import 'package:gs_storage/gs_storage.dart';
import 'package:soos_church/data/church_demo_store.dart';

void main() {
  test('parses integer pesewas with no floating-point rounding', () {
    expect(parseGhsMinor('10'), 1000);
    expect(parseGhsMinor('10.5'), 1050);
    expect(parseGhsMinor('0.01'), 1);
    expect(parseGhsMinor('0'), isNull);
    expect(parseGhsMinor('1.234'), isNull);
    expect(parseGhsMinor('-1'), isNull);
    expect(formatGhs(-115), '-GH₵1.15');
  });

  test('attendance cannot duplicate member in same meeting', () {
    final store = ChurchDemoStore();
    final member = store.addMember(name: 'Test Member');
    store.createMeeting('Sunday Service');
    store.setPresent(memberId: member.id, present: true);
    store.setPresent(memberId: member.id, present: true);
    expect(store.presentCount, 1);
    store.setPresent(memberId: member.id, present: false);
    expect(store.presentCount, 0);
  });

  test('visitor conversion retains history and avoids double count in overview', () {
    final store = ChurchDemoStore();
    final visitor = store.addVisitor(name: 'Test Visitor', permission: FollowUpPermission.notAsked);
    store.convertVisitor(visitor.id);
    expect(store.memberCount, 1);
    expect(store.visitors.length, 1);
    expect(store.visitorCount, 0);
    store.convertVisitor(visitor.id);
    expect(store.memberCount, 1);
  });

  test('income and expenses are independently summarized', () {
    final store = ChurchDemoStore();
    store.recordTransaction(kind: TransactionKind.income, category: 'Offering', method: 'Cash', amountMinor: 12345);
    store.recordTransaction(kind: TransactionKind.expense, category: 'Utilities', method: 'Bank', amountMinor: 350);
    expect(store.netMovementMinor, 11995);
    expect(store.incomeMinor, 12345);
  });

  test('admin account setup requires 6-digit PIN and manages lock state', () {
    final store = ChurchDemoStore();
    expect(store.hasAdminPin, isFalse);
    expect(store.isUnlocked, isFalse);

    // Rejects invalid PIN formats
    expect(() => store.setupAdminPin('12345'), throwsArgumentError);
    expect(() => store.setupAdminPin('1234567'), throwsArgumentError);
    expect(() => store.setupAdminPin('abcdef'), throwsArgumentError);

    // Sets up valid 6-digit PIN with custom admin username
    store.setupAdminPin('123456', name: 'Pastor Grace');
    expect(store.hasAdminPin, isTrue);
    expect(store.isUnlocked, isTrue);
    final admin = store.authService.users.firstWhere((u) => u.verifyPin('123456'));
    expect(admin.name, 'Pastor Grace');
    expect(admin.pin, isEmpty);

    // Can lock
    store.lockApp();
    expect(store.isUnlocked, isFalse);

    // Fails on wrong PIN
    expect(store.unlockWithPin('000000'), isFalse);
    expect(store.isUnlocked, isFalse);

    // Unlocks on correct PIN
    expect(store.unlockWithPin('123456'), isTrue);
    expect(store.isUnlocked, isTrue);
  });

  test('contacts enforce 10-digit phone format 024 478 9900 and persist address', () {
    final store = ChurchDemoStore();
    
    // Add member with raw phone digits and address
    final m = store.addMember(
      name: 'Kwame Mensah',
      phone: '0244789900',
      address: 'House No 12, High Street, Accra',
    );
    expect(m.phone, '024 478 9900');
    expect(m.address, 'House No 12, High Street, Accra');
    expect(validateGhanaPhone(m.phone), isNull);

    // Add visitor with formatted phone
    final v = store.addVisitor(
      name: 'Akua Osei',
      phone: '020 123 4567',
      address: 'Plot 4, Airport Hills',
      permission: FollowUpPermission.yes,
    );
    expect(v.phone, '020 123 4567');
    expect(v.address, 'Plot 4, Airport Hills');
    expect(validateGhanaPhone(v.phone), isNull);
  });

  test('attendance tracks members and visitors separately with accurate metrics and retroactive dates', () {
    final store = ChurchDemoStore();

    final m1 = store.addMember(name: 'Member 1', phone: '024 111 1111');
    final m2 = store.addMember(name: 'Member 2', phone: '024 222 2222');
    final v1 = store.addVisitor(name: 'Visitor 1', phone: '024 333 3333', permission: FollowUpPermission.yes);

    // Create past meeting (retroactive date)
    final retroDate = DateTime.now().subtract(const Duration(days: 7));
    final meeting = store.createMeeting('Past Revival', date: retroDate, notes: 'Day 1 of Revival');
    expect(meeting.date, retroDate);
    expect(store.activeMeetingId, meeting.id);

    // Mark m1 and v1 present
    store.setPresent(memberId: m1.id, present: true);
    store.setVisitorPresent(visitorId: v1.id, present: true);

    expect(store.isPresent(m1.id), isTrue);
    expect(store.isPresent(m2.id), isFalse);
    expect(store.isVisitorPresent(v1.id), isTrue);

    // Check attendance metrics
    expect(store.memberPresentCount, 1);
    expect(store.visitorPresentCount, 1);
    expect(store.presentCount, 2);
    expect(store.memberAttendanceRate, 50.0); // 1 out of 2 members = 50%

    final metrics = store.getMeetingMetrics(meeting);
    expect(metrics.totalPresent, 2);
    expect(metrics.membersPresent, 1);
    expect(metrics.visitorsPresent, 1);
    expect(metrics.memberAttendanceRate, 50.0);
  });

  test('finance supports retroactive entries and generates 5 periodic reports', () {
    final store = ChurchDemoStore();
    final ref = DateTime(2026, 10, 15);

    // Entry 1: Oct 14, 2026 (this week, this month, Q4, H2, 2026)
    store.recordTransaction(
      kind: TransactionKind.income,
      category: 'Tithe',
      method: 'Mobile Money',
      amountMinor: 50000, // GH₵500.00
      date: DateTime(2026, 10, 14),
    );

    // Entry 2: Oct 2, 2026 (earlier this month, Q4, H2, 2026)
    store.recordTransaction(
      kind: TransactionKind.income,
      category: 'Offering',
      method: 'Cash',
      amountMinor: 30000, // GH₵300.00
      date: DateTime(2026, 10, 2),
    );

    // Entry 3: Aug 10, 2026 (Q3, H2, 2026)
    store.recordTransaction(
      kind: TransactionKind.expense,
      category: 'Instruments',
      method: 'Bank Transfer',
      amountMinor: 20000, // GH₵200.00
      date: DateTime(2026, 8, 10),
    );

    // Entry 4: Mar 5, 2026 (Q1, H1, 2026)
    store.recordTransaction(
      kind: TransactionKind.expense,
      category: 'Repairs',
      method: 'Bank Transfer',
      amountMinor: 10000, // GH₵100.00
      date: DateTime(2026, 3, 5),
    );

    // 1. Weekly report (last 7 days up to ref: Oct 9 to Oct 15)
    final weekly = store.generateFinanceReport(period: FinanceReportPeriod.weekly, referenceDate: ref);
    expect(weekly.totalIncomeMinor, 50000);
    expect(weekly.totalExpenseMinor, 0);
    expect(weekly.netMovementMinor, 50000);
    expect(weekly.transactionCount, 1);

    // 2. Monthly report (Oct 1 to Oct 31)
    final monthly = store.generateFinanceReport(period: FinanceReportPeriod.monthly, referenceDate: ref);
    expect(monthly.totalIncomeMinor, 80000); // 50000 + 30000
    expect(monthly.totalExpenseMinor, 0);
    expect(monthly.netMovementMinor, 80000);
    expect(monthly.transactionCount, 2);

    // 3. Quarterly report (Q4: Oct 1 to Dec 31)
    final quarterly = store.generateFinanceReport(period: FinanceReportPeriod.quarterly, referenceDate: ref);
    expect(quarterly.totalIncomeMinor, 80000);
    expect(quarterly.totalExpenseMinor, 0);
    expect(quarterly.netMovementMinor, 80000);
    expect(quarterly.transactionCount, 2);
    expect(quarterly.incomeByCategory['Tithe'], 50000);

    // 4. Half-Yearly report (H2: Jul 1 to Dec 31)
    final halfYearly = store.generateFinanceReport(period: FinanceReportPeriod.halfYearly, referenceDate: ref);
    expect(halfYearly.totalIncomeMinor, 80000);
    expect(halfYearly.totalExpenseMinor, 20000); // Instruments
    expect(halfYearly.netMovementMinor, 60000);
    expect(halfYearly.transactionCount, 3);

    // 5. Annually report (Jan 1 to Dec 31, 2026)
    final annually = store.generateFinanceReport(period: FinanceReportPeriod.annually, referenceDate: ref);
    expect(annually.totalIncomeMinor, 80000);
    expect(annually.totalExpenseMinor, 30000); // Instruments + Repairs
    expect(annually.netMovementMinor, 50000);
    expect(annually.transactionCount, 4);
    expect(annually.toSummaryText(), contains('Annual (2026)'));
    expect(annually.toSummaryText(), contains('GH₵800.00'));
    expect(annually.toSummaryText(), contains('GH₵300.00'));
  });

  test('backup and restore preserves entire church state with cryptographic checksums', () {
    final store = ChurchDemoStore();
    store.setupAdminPin('123456');
    store.renameChurch('Victory Community Chapel');

    final m = store.addMember(name: 'Grace Darko', phone: '024 123 4567', address: 'Tema Comm 1');
    final v = store.addVisitor(name: 'Samuel Mensah', phone: '020 987 6543', permission: FollowUpPermission.yes);
    store.createMeeting('Sunday Service');
    store.setPresent(memberId: m.id, present: true);
    store.setVisitorPresent(visitorId: v.id, present: true);
    store.recordTransaction(
      kind: TransactionKind.income,
      category: 'Thanksgiving',
      method: 'Cash',
      amountMinor: 75000,
    );

    // Create authenticated, checksummed backup archive using soos_admin service
    final rawRecords = store.exportBackupPayload();
    final archive = GsBackupService.createBackupArchive(
      appId: 'openchurch',
      data: rawRecords,
      summaryCounts: store.getSummaryCounts(),
    );
    expect(archive.contains('gsBackupHeader') || archive.contains('soosBackupHeader'), isTrue);
    expect(archive, contains('openchurch'));

    // Inspect and validate backup archive
    final inspection = GsBackupService.preflightInspect(
      backupJsonString: archive,
      expectedAppId: 'openchurch',
    );
    expect(inspection.isValid, isTrue);
    expect(inspection.appId, 'openchurch');
    expect(inspection.payload, isNotNull);

    // Create a new fresh store and restore into it
    final restoredStore = ChurchDemoStore();
    restoredStore.restoreBackupPayload(inspection.payload!);

    expect(restoredStore.churchName, 'Victory Community Chapel');
    expect(restoredStore.members.length, 1);
    expect(restoredStore.members.first.name, 'Grace Darko');
    expect(restoredStore.members.first.phone, '024 123 4567');
    expect(restoredStore.members.first.address, 'Tema Comm 1');

    expect(restoredStore.visitors.length, 1);
    expect(restoredStore.visitors.first.name, 'Samuel Mensah');

    expect(restoredStore.meetings.length, 1);
    expect(restoredStore.presentCount, 2);
    // Locked after restore until PIN is verified
    expect(restoredStore.incomeMinor, 0);
    expect(restoredStore.unlockWithPin('123456'), isTrue);
    expect(restoredStore.incomeMinor, 75000);
  });

  test('CSV export and import roundtrip for members, attendance, and finance', () {
    final store = ChurchDemoStore();
    store.addMember(name: 'John Doe', phone: '024 111 2222', address: 'Spintex Rd');
    store.addVisitor(name: 'Jane Smith', phone: '020 333 4444', address: 'East Legon', permission: FollowUpPermission.yes);
    store.createMeeting('Test Service');
    store.setPresent(memberId: store.members.first.id, present: true);
    store.recordTransaction(
      kind: TransactionKind.income,
      category: 'Offering',
      method: 'Cash',
      amountMinor: 2500,
    );

    // CSV Exports
    final membersCsv = store.exportMembersCsv();
    expect(membersCsv, contains('John Doe'));
    expect(membersCsv, contains('Jane Smith'));
    expect(membersCsv, contains('Spintex Rd'));

    final attendanceCsv = store.exportAttendanceCsv();
    expect(attendanceCsv, contains('Test Service'));
    expect(attendanceCsv, contains('John Doe'));

    final financeCsv = store.exportFinanceCsv();
    expect(financeCsv, contains('Offering'));
    expect(financeCsv, contains('25.00'));

    // CSV Import into new store
    final newStore = ChurchDemoStore();
    final parsed = GsDataPortabilityService.parseCsv(membersCsv);
    final importedCount = newStore.importMembersFromCsv(parsed);
    expect(importedCount, 2); // 1 member + 1 visitor
    expect(newStore.members.length, 1);
    expect(newStore.visitors.length, 1);
    expect(newStore.members.first.name, 'John Doe');
    expect(newStore.members.first.phone, '024 111 2222');
    expect(newStore.members.first.address, 'Spintex Rd');
  });

  test('configurable currencies format integer minor units with custom and standard symbols', () {
    final store = ChurchDemoStore();
    expect(store.currencyCode, 'GHS');
    expect(store.currencySymbol, 'GH₵');
    expect(store.formatCurrency(5000), 'GH₵50.00');

    // Switch to USD
    store.setCurrency(code: 'USD', symbol: r'$', name: 'US Dollars', minorName: 'Cents');
    expect(store.currencyCode, 'USD');
    expect(store.currencySymbol, r'$');
    expect(store.formatCurrency(1999), r'$19.99');
    expect(store.formatCurrency(-250), r'-$2.50');

    // Switch to EUR
    store.setCurrency(code: 'EUR', symbol: '€', name: 'Euros', minorName: 'Cents');
    expect(store.formatCurrency(10050), '€100.50');

    // Switch to Custom Currency (e.g. Kenyan Shillings)
    store.setCurrency(code: 'KES', symbol: 'KSh', name: 'Kenyan Shilling', minorName: 'Cents');
    expect(store.currencyCode, 'KES');
    expect(store.currencySymbol, 'KSh');
    expect(store.formatCurrency(75000), 'KSh750.00');
  });

  test('church logo updates and backup preserves both logo and currency settings', () {
    final store = ChurchDemoStore();
    expect(store.churchLogo, isNull);

    // Set uploaded device image logo (base64)
    const deviceLogo = 'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==';
    store.updateChurchLogo(deviceLogo);
    expect(store.churchLogo, deviceLogo);

    // Set custom currency
    store.setCurrency(code: 'NGN', symbol: '₦', name: 'Nigerian Naira', minorName: 'Kobo');

    // Export backup payload
    final payload = store.exportBackupPayload();
    expect(payload['churchLogo'], deviceLogo);
    expect(payload['currencyCode'], 'NGN');
    expect(payload['currencySymbol'], '₦');
    expect(payload['currencyName'], 'Nigerian Naira');
    expect(payload['minorUnitName'], 'Kobo');

    // Restore into fresh store
    final restored = ChurchDemoStore();
    restored.restoreBackupPayload(payload);
    expect(restored.churchLogo, deviceLogo);
    expect(restored.currencyCode, 'NGN');
    expect(restored.currencySymbol, '₦');
    expect(restored.currencyName, 'Nigerian Naira');
    expect(restored.minorUnitName, 'Kobo');
    expect(restored.formatCurrency(12500), '₦125.00');

    // Clear logo
    restored.updateChurchLogo(null);
    expect(restored.churchLogo, isNull);
  });

  test('openPersistent encrypts workspace in GsOfflineDatabase and reloads cleanly', () async {
    final backend = createDefaultStorageBackend('gs_db_gs-church_test');
    final store1 = await ChurchStore.openPersistent(customBackend: backend);
    store1.setupAdminPin('123456', name: 'Elder Boateng');
    store1.renameChurch('Bethel Sanctuary');
    store1.addMember(name: 'Ama Kyei', phone: '024 555 6666');
    store1.recordTransaction(
      kind: TransactionKind.income,
      category: 'Tithes',
      method: 'Cash',
      amountMinor: 42000,
    );
    await store1.flushPersistence();

    final store2 = await ChurchStore.openPersistent(customBackend: backend);
    expect(store2.churchName, 'Bethel Sanctuary');
    expect(store2.hasAdminPin, isTrue);
    expect(store2.unlockWithPin('123456'), isTrue);
    expect(store2.memberCount, 1);
    expect(store2.incomeMinor, 42000);
  });

  test('role-based access control restricts finance from Ushers and enforces audited reversals', () {
    final store = ChurchDemoStore();
    store.setupAdminPin('111111', name: 'Lead Pastor');
    store.authService.createUser(
      name: 'Usher Kofi',
      phone: '024 777 8888',
      roleId: GsRole.usher.id,
      pin: '222222',
    );
    store.authService.createUser(
      name: 'Treasurer Esi',
      phone: '020 999 0000',
      roleId: GsRole.treasurer.id,
      pin: '333333',
    );

    final entry = store.recordTransaction(
      kind: TransactionKind.income,
      category: 'Offering',
      method: 'Cash',
      amountMinor: 15000,
    );
    expect(store.incomeMinor, 15000);

    // Switch to Usher -> attendance only; cannot view or mutate people, finance, or settings
    store.lockApp();
    expect(store.unlockWithPin('222222'), isTrue);
    expect(store.canAccessModule('attendance'), isTrue);
    expect(store.canAccessModule('people'), isFalse);
    expect(store.canAccessModule('finance'), isFalse);
    expect(store.canAccessModule('settings'), isFalse);
    expect(store.incomeMinor, 0); // Hidden from unauthorized role
    expect(
      () => store.recordTransaction(
        kind: TransactionKind.income,
        category: 'Tithes',
        method: 'Cash',
        amountMinor: 1000,
      ),
      throwsStateError,
    );
    expect(() => store.exportFinanceCsv(), throwsStateError);

    // Switch to Treasurer -> can view and reverse finance, cannot rename church
    store.lockApp();
    expect(store.unlockWithPin('333333'), isTrue);
    expect(store.canAccessModule('finance'), isTrue);
    expect(store.canAccessModule('settings'), isFalse);
    expect(() => store.renameChurch('Unauthorized Rename'), throwsStateError);

    final rev = store.reverseTransaction(
      entryId: entry.id,
      reason: 'Duplicate receipt entry',
    );
    expect(rev.amountMinor, -15000);
    expect(rev.reversalOfId, entry.id);
    expect(store.incomeMinor, 0);
    expect(
      () => store.reverseTransaction(entryId: entry.id, reason: 'Again'),
      throwsStateError,
    );
  });
}
