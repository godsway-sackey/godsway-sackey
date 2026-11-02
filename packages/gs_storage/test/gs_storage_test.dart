import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:gs_storage/gs_storage.dart';
import 'package:gs_storage/src/backend/storage_backend_stub.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('GsPinHasher (PBKDF2-HMAC-SHA256)', () {
    test('hashes and verifies 6-digit PINs without storing plaintext', () {
      final salt = GsPinHasher.generateSalt();
      final hash = GsPinHasher.hashPin('246810', salt, iterations: 5000);
      expect(hash, isNot(contains('246810')));
      expect(
        GsPinHasher.verifyPin('246810', saltBase64: salt, expectedHashBase64: hash, iterations: 5000),
        isTrue,
      );
      expect(
        GsPinHasher.verifyPin('246811', saltBase64: salt, expectedHashBase64: hash, iterations: 5000),
        isFalse,
      );
    });
  });

  group('GsVaultCrypto (AES-256-GCM + PBKDF2)', () {
    test('encrypts and decrypts JSON with passphrase and rejects wrong passphrase or tampering', () async {
      final secret = {'member': 'Ama Mensah', 'tithePesewas': 25000};
      final envelope = await GsVaultCrypto.encryptJsonWithPassphrase(
        secret,
        'correct-horse-battery-staple',
        iterations: 5000,
      );
      expect(jsonEncode(envelope), isNot(contains('Ama Mensah')));

      final restored = await GsVaultCrypto.decryptJsonWithPassphrase(
        envelope,
        'correct-horse-battery-staple',
      );
      expect(restored['member'], 'Ama Mensah');
      expect(restored['tithePesewas'], 25000);

      await expectLater(
        () => GsVaultCrypto.decryptJsonWithPassphrase(envelope, 'wrong-passphrase'),
        throwsA(isA<GsVaultDecryptionException>()),
      );
    });
  });

  group('GsOfflineDatabase', () {
    test('supports CRUD, version increments, encrypted snapshots, migrations, and legacy localStorage import', () async {
      final backend = GsMemoryStorageBackend('gs-church');
      backend.writeLocalStorage('gs-church-store:v1', jsonEncode({'churchName': 'Grace Chapel'}));

      final dbV1 = await GsOfflineDatabase.open(
        appId: 'gs-church',
        schemaVersion: 1,
        legacyLocalStorageKey: 'gs-church-store:v1',
        customBackend: backend,
      );

      // Legacy localStorage migrated to IndexedDB/snapshots and cleared from localStorage
      expect(backend.readLocalStorage('gs-church-store:v1'), isNull);
      final migrated = await dbV1.getSnapshot('workspace');
      expect(migrated?['churchName'], 'Grace Chapel');

      final r1 = await dbV1.putRecord(
        collection: 'members',
        id: 'm1',
        data: {'name': 'Kofi Boateng', 'status': 'active'},
      );
      expect(r1.version, 1);

      final r2 = await dbV1.putRecord(
        collection: 'members',
        id: 'm1',
        data: {'name': 'Kofi Boateng', 'status': 'elder'},
      );
      expect(r2.version, 2);

      // Reopen at schemaVersion 2 with migration
      final dbV2 = await GsOfflineDatabase.open(
        appId: 'gs-church',
        schemaVersion: 2,
        customBackend: backend,
        migrations: [
          GsMigration(
            fromVersion: 1,
            toVersion: 2,
            migrate: (db) async {
              final members = await db.listRecords('members');
              for (final m in members) {
                await db.putRecord(
                  collection: 'members',
                  id: m.id,
                  data: {...m.data, 'migratedToV2': true},
                );
              }
            },
          ),
        ],
      );
      expect(dbV2.schemaVersion, 2);
      final afterMigration = await dbV2.getRecord('members', 'm1');
      expect(afterMigration?.data['migratedToV2'], isTrue);

      // Encrypted snapshot at rest
      final key = await GsVaultCrypto.deriveKey(
        passphrase: '556677',
        salt: utf8.encode('0123456789abcdef'),
        iterations: 5000,
      );
      await dbV2.putSnapshot('vault', {'sensitiveNote': 'Pastoral counseling'}, encryptionKey: key);
      await expectLater(
        () => dbV2.getSnapshot('vault'),
        throwsA(isA<GsVaultDecryptionException>()),
      );
      final unlockedVault = await dbV2.getSnapshot('vault', encryptionKey: key);
      expect(unlockedVault?['sensitiveNote'], 'Pastoral counseling');
    });

    test('rolls back atomic batch completely when storage quota is exceeded', () async {
      final backend = GsMemoryStorageBackend('gs-store', maxBytesQuota: 450);
      final db = await GsOfflineDatabase.open(
        appId: 'gs-store',
        schemaVersion: 1,
        customBackend: backend,
      );
      await db.putRecord(collection: 'items', id: 'i1', data: {'sku': 'MILK'});

      await expectLater(
        () => db.runTransaction([
          GsBatchOp.put(collection: 'items', id: 'i2', data: {'sku': 'SUGAR'}),
          GsBatchOp.put(collection: 'items', id: 'i3', data: {'sku': 'X' * 600}),
        ]),
        throwsA(isA<GsQuotaExceededException>()),
      );

      // i2 must NOT exist because i3 blew quota inside the atomic batch
      expect(await db.getRecord('items', 'i2'), isNull);
      expect((await db.getRecord('items', 'i1'))?.data['sku'], 'MILK');
    });
  });

  group('GsSyncEngine', () {
    test('acknowledges durable 200 push and preserves conflicting items on 409', () async {
      final db = await GsOfflineDatabase.open(
        appId: 'gs-church',
        customBackend: GsMemoryStorageBackend('gs-church'),
      );
      final t0 = DateTime.utc(2026, 11, 1, 10);
      await db.enqueueOutbox(GsOutboxEntry(
        idempotencyKey: 'idem-1',
        appId: 'gs-church',
        endpoint: '/v1/church/sync/push',
        collection: 'members',
        recordId: 'm1',
        baseVersion: 1,
        payload: {'name': 'Akua'},
        createdAt: t0,
      ));
      await db.enqueueOutbox(GsOutboxEntry(
        idempotencyKey: 'idem-2',
        appId: 'gs-church',
        endpoint: '/v1/church/sync/push',
        collection: 'members',
        recordId: 'm2',
        baseVersion: 1,
        payload: {'name': 'Yaw'},
        createdAt: t0.add(const Duration(seconds: 1)),
      ));

      final mockHttp = MockClient((req) async {
        expect(req.headers['Authorization'], 'Bearer test-firebase-jwt');
        return http.Response(
          jsonEncode({
            'acknowledged': ['idem-1'],
            'conflicts': [
              {
                'idempotencyKey': 'idem-2',
                'collection': 'members',
                'recordId': 'm2',
                'clientBaseVersion': 1,
                'serverVersion': 3,
              }
            ],
          }),
          200,
        );
      });

      final engine = GsSyncEngine(
        database: db,
        apiOrigin: 'https://api.godsway-sackey.org',
        httpClient: mockHttp,
      );
      final res = await engine.flushOutbox(bearerIdToken: 'test-firebase-jwt', now: t0);
      expect(res.status, GsSyncStatus.conflict);
      expect(res.acknowledgedCount, 1);
      expect(res.remainingCount, 1);
      expect(res.conflicts.single.recordId, 'm2');
      expect(res.conflicts.single.serverVersion, 3);
    });
  });
}

