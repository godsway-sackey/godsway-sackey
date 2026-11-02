import 'package:flutter_test/flutter_test.dart';
import 'package:soos_church/data/church_demo_store.dart';
import 'package:soos_church/data/church_storage.dart';

void main() {
  group('ChurchStore Persistent Storage Tests', () {
    test('persists members, attendance, and finance to device storage and restores them', () async {
      final sharedStorage = ChurchLocalStorage.inMemory();

      // Store Instance 1: Create and populate church data
      final store1 = ChurchStore(storage: sharedStorage, autoLoad: false);
      store1.setupAdminPin('123456', name: 'Pastor Mensah');
      store1.renameChurch('Grace Community Church');

      // Add member
      final member = store1.addMember(
        name: 'Kofi Mensah',
        phone: '024 412 3456',
        address: 'Adabraka, Accra',
      );

      // Create meeting and record attendance
      final meeting = store1.createMeeting('Sunday Celebration');
      expect(meeting.title, equals('Sunday Celebration'));
      store1.setPresent(memberId: member.id, present: true);

      // Record financial collection
      store1.recordTransaction(
        kind: TransactionKind.income,
        category: 'Tithe',
        method: 'MoMo',
        amountMinor: 50000, // GH₵ 500.00
      );

      expect(store1.memberCount, equals(1));
      expect(store1.presentCount, equals(1));
      expect(store1.incomeMinor, equals(50000));
      expect(store1.lastLocalSaveAt, isNotNull);

      // Store Instance 2: Simulating browser reload / app reopening
      // Initializes with same persistent storage with autoLoad: true
      final store2 = ChurchStore(storage: sharedStorage, autoLoad: true);

      expect(store2.hasAdminPin, isTrue);
      expect(store2.adminName, equals('Pastor Mensah'));
      expect(store2.churchName, equals('Grace Community Church'));
      expect(store2.memberCount, equals(1));
      expect(store2.members.first.name, equals('Kofi Mensah'));
      expect(store2.members.first.phone, equals('024 412 3456'));
      expect(store2.meetings.length, equals(1));
      expect(store2.meetings.first.title, equals('Sunday Celebration'));
      expect(store2.isPresent(member.id), isTrue);
      // While locked, financial totals are zeroed out (fail-closed)
      expect(store2.isUnlocked, isFalse);
      expect(store2.incomeMinor, equals(0));
      expect(store2.unlockWithPin('123456'), isTrue);
      expect(store2.incomeMinor, equals(50000));
    });

    test('resetLocalVault clears persistent device storage cleanly', () {
      final sharedStorage = ChurchLocalStorage.inMemory();

      final store = ChurchStore(storage: sharedStorage, autoLoad: false);
      store.addMember(name: 'Akua Serwaa');
      expect(store.memberCount, equals(1));

      // Reset vault
      store.resetLocalVault();
      expect(store.memberCount, equals(0));

      // New store instance should load empty state
      final storeAfterReset = ChurchStore(storage: sharedStorage, autoLoad: true);
      expect(storeAfterReset.memberCount, equals(0));
    });
  });
}
