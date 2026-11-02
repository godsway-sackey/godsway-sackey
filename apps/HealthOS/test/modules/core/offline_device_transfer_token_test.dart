import 'dart:convert';
import 'package:health_centre_app/gs_healthos_core.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('OfflineDeviceTransferToken Tests', () {
    final salt = utf8.encode('ghana-health-salt-2026');
    final facilityKey = ClinicalStorageEncryption.deriveFacilityKey(
      facilityId: 'fac-nkwanta-north-chps',
      masterSecret: 'ghs-facility-master-secret',
      salt: salt,
    );

    test('Issues, exports, and parses valid device transfer token', () {
      final token = OfflineDeviceTransferToken.issue(
        facilityId: 'fac-nkwanta-north-chps',
        facilityName: 'Nkwanta North CHPS',
        facilityType: 'CHPS_COMPOUND',
        district: 'Nkwanta North',
        community: 'Kpassa',
        capabilities: ['opd', 'family_planning', 'child_health'],
        workerId: 'w-cho-01',
        workerName: 'Akosua Owusu',
        workerUsername: 'akosua.owusu',
        workerPinHash: 'hashed-pin-123456',
        workerRole: 'Community Health Officer (CHO)',
        workerPermissions: ['patient.read', 'patient.write', 'encounter.write'],
        facilityKeyBytes: facilityKey,
        saltBytes: salt,
        validity: const Duration(days: 14),
      );

      expect(token.facilityId, 'fac-nkwanta-north-chps');
      expect(token.workerUsername, 'akosua.owusu');
      expect(token.facilityKeyBytes, equals(facilityKey));
      expect(token.isExpired(), isFalse);

      final exported = token.exportToken();
      expect(exported, startsWith(OfflineDeviceTransferToken.tokenPrefix));

      final imported = OfflineDeviceTransferToken.parse(exported);
      expect(imported.facilityId, 'fac-nkwanta-north-chps');
      expect(imported.facilityName, 'Nkwanta North CHPS');
      expect(imported.facilityType, 'CHPS_COMPOUND');
      expect(imported.district, 'Nkwanta North');
      expect(imported.community, 'Kpassa');
      expect(imported.capabilities, contains('family_planning'));
      expect(imported.workerId, 'w-cho-01');
      expect(imported.workerName, 'Akosua Owusu');
      expect(imported.workerUsername, 'akosua.owusu');
      expect(imported.workerPinHash, 'hashed-pin-123456');
      expect(imported.workerRole, 'Community Health Officer (CHO)');
      expect(imported.workerPermissions, contains('encounter.write'));
      expect(imported.facilityKeyBytes, equals(facilityKey));
      expect(imported.saltBytes, equals(salt));
      expect(imported.isExpired(), isFalse);
    });

    test('Rejects tampered token payload', () {
      final token = OfflineDeviceTransferToken.issue(
        facilityId: 'fac-nkwanta-north-chps',
        facilityName: 'Nkwanta North CHPS',
        facilityType: 'CHPS_COMPOUND',
        district: 'Nkwanta North',
        community: 'Kpassa',
        capabilities: ['opd'],
        workerId: 'w-cho-01',
        workerName: 'Akosua Owusu',
        workerUsername: 'akosua.owusu',
        workerPinHash: 'hashed-pin-123456',
        workerRole: 'CHO',
        workerPermissions: ['patient.read'],
        facilityKeyBytes: facilityKey,
        saltBytes: salt,
      );

      final exported = token.exportToken();
      final rawBase64 = exported.substring(OfflineDeviceTransferToken.tokenPrefix.length);
      final jsonMap = jsonDecode(utf8.decode(base64Url.decode(rawBase64))) as Map<String, dynamic>;

      // Tamper: elevate permissions to include admin wildcard
      jsonMap['w_perms'] = ['*'];
      final tamperedBase64 = base64UrlEncode(utf8.encode(jsonEncode(jsonMap)));
      final tamperedToken = '${OfflineDeviceTransferToken.tokenPrefix}$tamperedBase64';

      expect(
        () => OfflineDeviceTransferToken.parse(tamperedToken),
        throwsA(isA<StateError>().having(
          (e) => e.message,
          'message',
          contains('Token integrity check failed'),
        )),
      );
    });

    test('Rejects expired token', () {
      final pastDate = DateTime.now().subtract(const Duration(days: 31));
      final token = OfflineDeviceTransferToken.issue(
        facilityId: 'fac-nkwanta-north-chps',
        facilityName: 'Nkwanta North CHPS',
        facilityType: 'CHPS_COMPOUND',
        district: 'Nkwanta North',
        community: 'Kpassa',
        capabilities: ['opd'],
        workerId: 'w-cho-01',
        workerName: 'Akosua Owusu',
        workerUsername: 'akosua.owusu',
        workerPinHash: 'hashed-pin-123456',
        workerRole: 'CHO',
        workerPermissions: ['patient.read'],
        facilityKeyBytes: facilityKey,
        saltBytes: salt,
        validity: const Duration(days: 30),
        now: pastDate,
      );

      final exported = token.exportToken();
      expect(
        () => OfflineDeviceTransferToken.parse(exported),
        throwsA(isA<StateError>().having(
          (e) => e.message,
          'message',
          contains('has expired'),
        )),
      );
    });
  });
}

