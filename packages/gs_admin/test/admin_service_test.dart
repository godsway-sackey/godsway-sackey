import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:gs_admin/gs_admin.dart';

void main() {
  group('GhanaPhoneFormatter & Validator', () {
    test('formats 10 digits into 024 478 9900 grouping', () {
      expect(formatGhanaPhone('0244789900'), '024 478 9900');
      expect(formatGhanaPhone('0551234567'), '055 123 4567');
      expect(formatGhanaPhone('0208889999'), '020 888 9999');
    });

    test('validates 10-digit requirements', () {
      expect(validateGhanaPhone('024 478 9900'), isNull);
      expect(validateGhanaPhone('0244789900'), isNull);
      expect(validateGhanaPhone(''), 'Phone number is required');
      expect(validateGhanaPhone('', required: false), isNull);
      expect(validateGhanaPhone('1244789900'), contains('must start with 0'));
      expect(validateGhanaPhone('02447899'), contains('must be exactly 10 digits'));
      expect(validateGhanaPhone('024478990011'), contains('must be exactly 10 digits'));
    });

    test('cleans formatted phone to digits', () {
      expect(cleanGhanaPhone('024 478 9900'), '0244789900');
    });
  });

  group('GsAuthService, PBKDF2 PIN Hashing, Lockout & Roles', () {
    test('initializes admin user with hashed 6-digit PIN and emits zero plaintext PINs', () {
      final auth = GsAuthService();
      expect(auth.isInitialized, isFalse);
      expect(auth.isUnlocked, isFalse);

      auth.initializeAdmin(pin: '654321', name: 'Super Admin', phone: '024 478 9900');
      expect(auth.isInitialized, isTrue);
      expect(auth.isUnlocked, isTrue);
      expect(auth.currentUser?.name, 'Super Admin');
      expect(auth.currentUser?.phone, '024 478 9900');
      expect(auth.currentUser?.pin, isEmpty);
      expect(auth.currentUser?.verifyPin('654321'), isTrue);
      expect(auth.canAccess('settings'), isTrue);
      expect(auth.canAccess('finance'), isTrue);

      final serialized = jsonEncode(auth.toJson());
      expect(serialized.contains('654321'), isFalse);

      auth.lock();
      expect(auth.isUnlocked, isFalse);
      expect(auth.currentUser, isNull);
      expect(auth.canAccess('finance'), isFalse);

      expect(auth.unlockWithPin('000000'), isFalse);
      expect(auth.unlockWithPin('654321'), isTrue);
      expect(auth.isUnlocked, isTrue);
    });

    test('throttles brute-force PIN attempts and expires idle sessions', () {
      var now = DateTime.utc(2026, 11, 1, 10, 0, 0);
      final auth = GsAuthService(
        clock: () => now,
        sessionTimeout: const Duration(minutes: 10),
      );
      auth.initializeAdmin(pin: '246810');
      auth.lock();

      for (var i = 0; i < 5; i++) {
        expect(auth.unlockWithPin('000000'), isFalse);
      }
      expect(auth.isLockedOut, isTrue);
      expect(auth.lockoutRemainingSeconds, greaterThan(0));
      // Correct PIN must still be rejected during active lockout window
      expect(auth.unlockWithPin('246810'), isFalse);

      // Advance past 30s lockout
      now = now.add(const Duration(seconds: 31));
      expect(auth.isLockedOut, isFalse);
      expect(auth.unlockWithPin('246810'), isTrue);

      // Advance past 10m idle timeout
      now = now.add(const Duration(minutes: 11));
      expect(auth.checkSessionExpiry(), isTrue);
      expect(auth.isUnlocked, isFalse);
    });

    test('transparently migrates legacy plaintext JSON PINs to PBKDF2 hashes', () {
      final auth = GsAuthService();
      auth.loadFromJson({
        'adminPin': '778899',
        'users': [
          {
            'id': 'u-legacy',
            'name': 'Legacy Admin',
            'phone': '024 000 0000',
            'roleId': 'role-admin',
            'pin': '778899',
            'isActive': true,
          },
        ],
      });
      expect(auth.unlockWithPin('778899'), isTrue);
      final reserialized = jsonEncode(auth.toJson());
      expect(reserialized.contains('778899'), isFalse);
    });

    test('creates custom role with selective module permissions and requireAccess guard', () {
      final auth = GsAuthService();
      auth.initializeAdmin(pin: '123456');

      final role = auth.createRole(
        name: 'Attendance Clerk',
        description: 'Can only mark attendance',
        modules: {'attendance'},
      );

      final user = auth.createUser(
        name: 'Clerk John',
        phone: '024 111 2222',
        roleId: role.id,
        pin: '112233',
      );
      expect(user.name, 'Clerk John');

      auth.lock();
      expect(auth.unlockWithPin('112233'), isTrue);
      expect(auth.currentUser?.name, 'Clerk John');
      expect(auth.canAccess('attendance'), isTrue);
      expect(auth.canAccess('finance'), isFalse);
      expect(auth.canAccess('settings'), isFalse);
      expect(() => auth.requireAccess('finance'), throwsStateError);
    });

    test('admin role has universal access to all modules in any app shell', () {
      final auth = GsAuthService();
      auth.initializeAdmin(pin: '999999');

      expect(auth.canAccess('sell'), isTrue);
      expect(auth.canAccess('stock'), isTrue);
      expect(auth.canAccess('credit'), isTrue);
      expect(auth.canAccess('attendance'), isTrue);
      expect(auth.canAccess('people'), isTrue);
      expect(auth.canAccess('finance'), isTrue);
      expect(auth.canAccess('custom_module'), isTrue);
    });

    test('updates user details, toggles status, and resets PIN without storing plaintext', () {
      final auth = GsAuthService();
      auth.initializeAdmin(pin: '123456');

      final user = auth.createUser(
        name: 'Initial Name',
        phone: '024 111 2222',
        roleId: GsRole.admin.id,
        pin: '111111',
      );

      final updated = user.copyWith(name: 'Updated Name', pin: '222222');
      auth.updateUser(updated);

      final savedUser = auth.users.firstWhere((u) => u.id == user.id);
      expect(savedUser.name, 'Updated Name');
      expect(savedUser.pin, isEmpty);
      expect(savedUser.verifyPin('222222'), isTrue);
      expect(savedUser.verifyPin('111111'), isFalse);

      // Copy without changing PIN preserves existing hash
      final renamed = savedUser.copyWith(name: 'Renamed Only');
      expect(renamed.verifyPin('222222'), isTrue);

      auth.toggleUserStatus(user.id);
      expect(auth.users.firstWhere((u) => u.id == user.id).isActive, isFalse);

      auth.toggleUserStatus(user.id);
      expect(auth.users.firstWhere((u) => u.id == user.id).isActive, isTrue);
    });

    test('updateCurrentUserProfile updates name, telephone, and changes 6-digit PIN', () {
      final auth = GsAuthService();
      auth.initializeAdmin(pin: '111111', name: 'Original Admin', phone: '024 000 0000');
      expect(auth.currentUser?.name, 'Original Admin');
      expect(auth.currentUser?.phone, '024 000 0000');
      expect(auth.currentUser?.verifyPin('111111'), isTrue);

      auth.updateCurrentUserProfile(
        name: 'Pastor Samuel Boateng',
        phone: '024 310 5589',
      );
      expect(auth.currentUser?.name, 'Pastor Samuel Boateng');
      expect(auth.currentUser?.phone, '024 310 5589');
      expect(auth.currentUser?.verifyPin('111111'), isTrue);

      expect(
        () => auth.updateCurrentUserProfile(
          name: 'Pastor Samuel Boateng',
          phone: '024 310 5589',
          currentPin: '999999',
          newPin: '654321',
        ),
        throwsArgumentError,
      );

      expect(
        () => auth.updateCurrentUserProfile(
          name: 'Pastor Samuel Boateng',
          phone: '024 310 5589',
          currentPin: '111111',
          newPin: '1234',
        ),
        throwsArgumentError,
      );

      auth.updateCurrentUserProfile(
        name: 'Pastor Samuel Boateng',
        phone: '024 310 5589',
        currentPin: '111111',
        newPin: '654321',
      );
      expect(auth.currentUser?.verifyPin('654321'), isTrue);

      auth.lock();
      expect(auth.unlockWithPin('111111'), isFalse);
      expect(auth.unlockWithPin('654321'), isTrue);
      expect(auth.currentUser?.name, 'Pastor Samuel Boateng');
    });

    test('creates, updates, and deletes custom roles safely', () {
      final auth = GsAuthService();
      auth.initializeAdmin(pin: '123456');

      final role = auth.createRole(
        name: 'Cashier',
        description: 'Cashier role',
        modules: {'sell'},
      );
      expect(auth.roles.any((r) => r.id == role.id), isTrue);

      final updatedRole = role.copyWith(name: 'Senior Cashier', modules: {'sell', 'stock'});
      auth.updateRole(updatedRole);
      expect(auth.getRole(role.id)?.name, 'Senior Cashier');
      expect(auth.getRole(role.id)?.canAccess('stock'), isTrue);

      final cashierUser = auth.createUser(
        name: 'Cashier Joe',
        phone: '',
        roleId: role.id,
        pin: '333333',
      );

      expect(() => auth.deleteRole(role.id), throwsStateError);

      auth.deleteUser(cashierUser.id);
      auth.deleteRole(role.id);
      expect(auth.getRole(role.id), isNull);
    });
  });

  group('GsBackupService', () {
    test('creates and preflight validates v1 archive integrity and appId aliases', () {
      final data = {'members': ['Kwame', 'Ama'], 'meetings': ['Sunday']};
      final archive = GsBackupService.createBackupArchive(
        appId: 'openchurch',
        data: data,
        summaryCounts: {'members': 2, 'meetings': 1},
      );

      final result = GsBackupService.preflightInspect(
        backupJsonString: archive,
        expectedAppId: 'gs-church',
      );

      expect(result.isValid, isTrue);
      expect(result.summaryCounts['members'], 2);
      expect(result.payload?['members'], ['Kwame', 'Ama']);

      final mismatch = GsBackupService.preflightInspect(
        backupJsonString: archive,
        expectedAppId: 'gs-store',
      );
      expect(mismatch.isValid, isFalse);
      expect(mismatch.error, contains('mismatch'));
    });

    test('creates and validates AES-256-GCM encrypted v2 archive and rejects wrong passphrase', () async {
      final data = {
        'members': ['Sister Abena'],
        'cashEntries': [
          {'id': 'c1', 'amountPesewas': 25000},
        ],
      };
      final encryptedArchive = await GsBackupService.createEncryptedBackupArchive(
        appId: 'gs-church',
        data: data,
        passphrase: 'correct-horse-battery',
        summaryCounts: {'members': 1, 'cashEntries': 1},
        pbkdf2Iterations: 5000,
      );

      expect(encryptedArchive.contains('Sister Abena'), isFalse);

      final wrongPass = await GsBackupService.preflightInspectAsync(
        backupJsonString: encryptedArchive,
        expectedAppId: 'gs-church',
        passphrase: 'wrong-passphrase',
      );
      expect(wrongPass.isValid, isFalse);

      final valid = await GsBackupService.preflightInspectAsync(
        backupJsonString: encryptedArchive,
        expectedAppId: 'gs-church',
        passphrase: 'correct-horse-battery',
      );
      expect(valid.isValid, isTrue);
      expect(valid.isEncrypted, isTrue);
      expect(valid.payload?['members'], ['Sister Abena']);
    });
  });

  group('GsDataPortabilityService', () {
    test('converts to CSV, neutralizes spreadsheet formulas, and parses back cleanly', () {
      final headers = ['Name', 'Phone', 'Address'];
      final rows = [
        ['Mensah, Kwame', '024 478 9900', 'Accra "Central"'],
        ['=CMD|calc', '020 111 2222', 'Kumasi'],
      ];

      final csv = GsDataPortabilityService.toCsv(headers: headers, rows: rows);
      expect(csv.contains("'=CMD|calc"), isTrue);

      final parsed = GsDataPortabilityService.parseCsv(csv);
      expect(parsed.length, 2);
      expect(parsed[0]['Name'], 'Mensah, Kwame');
      expect(parsed[0]['Phone'], '024 478 9900');
      expect(parsed[0]['Address'], 'Accra "Central"');
      expect(parsed[1]['Name'], '=CMD|calc');
    });
  });
}
