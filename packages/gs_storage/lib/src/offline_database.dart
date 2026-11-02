import 'dart:convert';
import 'backend/storage_backend.dart';
import 'models.dart';
import 'vault_crypto.dart';

class GsMigration {
  const GsMigration({
    required this.fromVersion,
    required this.toVersion,
    required this.migrate,
  });

  final int fromVersion;
  final int toVersion;
  final Future<void> Function(GsOfflineDatabase db) migrate;
}

/// Shared offline-first persistent database abstraction for Godsway Sackey PWAs.
///
/// Backed by app-isolated W3C IndexedDB (`gs_db_<appId>`) on Web and deterministic
/// transactional storage in Dart VM tests. Supports:
/// - Collection CRUD (`putRecord`, `getRecord`, `listRecords`, `deleteRecord`)
/// - Atomic multi-record transactions (`runTransaction`)
/// - Schema version tracking and ordered migrations
/// - Seamless one-time migration from legacy `window.localStorage` keys
/// - Optional AES-256-GCM encryption at rest for snapshots and records
/// - Pre-restore rollback snapshots so failed restores never destroy local data
/// - Durable offline write-ahead outbox queue (`sync_outbox`)
class GsOfflineDatabase {
  GsOfflineDatabase._({
    required this.appId,
    required int schemaVersion,
    required GsStorageBackend backend,
  })  : _schemaVersion = schemaVersion,
        _backend = backend;

  final String appId;
  int _schemaVersion;
  final GsStorageBackend _backend;

  int get schemaVersion => _schemaVersion;
  String get engineName => _backend.engineName;
  GsStorageBackend get backend => _backend;

  static Future<GsOfflineDatabase> open({
    required String appId,
    int schemaVersion = 1,
    List<GsMigration> migrations = const [],
    String? legacyLocalStorageKey,
    Future<void> Function(String rawLegacyJson, GsOfflineDatabase db)? onMigrateLegacyLocalStorage,
    GsStorageBackend? customBackend,
  }) async {
    final cleanAppId = appId.trim().toLowerCase();
    if (cleanAppId.isEmpty) {
      throw ArgumentError('appId cannot be empty');
    }

    final backend = customBackend ?? createDefaultStorageBackend(cleanAppId);
    await backend.init();

    final db = GsOfflineDatabase._(
      appId: cleanAppId,
      schemaVersion: schemaVersion,
      backend: backend,
    );

    await db._initializeSchemaAndMigrations(schemaVersion, migrations);

    if (legacyLocalStorageKey != null && legacyLocalStorageKey.isNotEmpty) {
      await db._migrateLegacyLocalStorageIfPresent(
        legacyLocalStorageKey,
        onMigrateLegacyLocalStorage,
      );
    }

    return db;
  }

  Future<void> _initializeSchemaAndMigrations(
    int targetVersion,
    List<GsMigration> migrations,
  ) async {
    final rawMeta = await _backend.get(GsStoreBucket.meta, 'schema');
    final now = DateTime.now().toUtc().toIso8601String();

    if (rawMeta == null) {
      _schemaVersion = targetVersion;
      await _backend.put(
        GsStoreBucket.meta,
        'schema',
        jsonEncode({
          'appId': appId,
          'schemaVersion': targetVersion,
          'createdAt': now,
          'updatedAt': now,
        }),
      );
      return;
    }

    final decoded = jsonDecode(rawMeta) as Map<String, dynamic>;
    var currentVersion = (decoded['schemaVersion'] as num?)?.toInt() ?? 1;

    if (currentVersion < targetVersion) {
      final sorted = List<GsMigration>.from(migrations)
        ..sort((a, b) => a.fromVersion.compareTo(b.fromVersion));

      for (final step in sorted) {
        if (step.fromVersion == currentVersion && step.toVersion <= targetVersion) {
          await step.migrate(this);
          currentVersion = step.toVersion;
        }
      }
      _schemaVersion = targetVersion;
      await _backend.put(
        GsStoreBucket.meta,
        'schema',
        jsonEncode({
          ...decoded,
          'schemaVersion': targetVersion,
          'previousVersion': (decoded['schemaVersion'] as num?)?.toInt() ?? 1,
          'updatedAt': now,
        }),
      );
    } else {
      _schemaVersion = currentVersion;
    }
  }

  Future<void> _migrateLegacyLocalStorageIfPresent(
    String legacyKey,
    Future<void> Function(String rawLegacyJson, GsOfflineDatabase db)? customHandler,
  ) async {
    final alreadyMigrated = await getMeta('migrated_legacy::$legacyKey');
    if (alreadyMigrated == 'true') return;

    final rawLegacy = _backend.readLocalStorage(legacyKey);
    if (rawLegacy == null || rawLegacy.trim().isEmpty) return;

    try {
      if (customHandler != null) {
        await customHandler(rawLegacy, this);
      } else {
        final decoded = jsonDecode(rawLegacy);
        if (decoded is Map) {
          await putSnapshot('workspace', Map<String, dynamic>.from(decoded));
        }
      }
      await putMeta('migrated_legacy::$legacyKey', 'true');
      // Remove plaintext legacy localStorage copy after verified IndexedDB migration.
      _backend.removeLocalStorage(legacyKey);
    } catch (_) {
      // Leave legacy key untouched if corrupt so user data is never lost silently.
    }
  }

  // ---------------------------------------------------------------------------
  // Metadata & Small Non-Sensitive Preferences
  // ---------------------------------------------------------------------------

  Future<String?> getMeta(String key) => _backend.get(GsStoreBucket.meta, key);

  Future<void> putMeta(String key, String value) =>
      _backend.put(GsStoreBucket.meta, key, value);

  String? readPreference(String key) => _backend.readLocalStorage('gs_pref_${appId}_$key');

  void writePreference(String key, String value) =>
      _backend.writeLocalStorage('gs_pref_${appId}_$key', value);

  // ---------------------------------------------------------------------------
  // Structured Record CRUD & Atomic Transactions
  // ---------------------------------------------------------------------------

  Future<GsStoredRecord> putRecord({
    required String collection,
    required String id,
    required Map<String, dynamic> data,
    List<int>? encryptionKey,
  }) async {
    _validateIdentifier(collection, 'collection');
    _validateIdentifier(id, 'id');

    final compositeKey = '$collection::$id';
    final existing = await getRecord(collection, id, encryptionKey: encryptionKey);
    final now = DateTime.now().toUtc();
    final storedData = encryptionKey != null
        ? await GsVaultCrypto.encryptJsonWithKey(data, encryptionKey, aad: utf8.encode(compositeKey))
        : data;

    final nextRecord = GsStoredRecord(
      collection: collection,
      id: id,
      schemaVersion: _schemaVersion,
      version: (existing?.version ?? 0) + 1,
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
      data: data,
    );

    final serialized = jsonEncode({
      ...nextRecord.toJson(),
      'data': storedData,
    });
    await _backend.put(GsStoreBucket.records, compositeKey, serialized);
    return nextRecord;
  }

  Future<GsStoredRecord?> getRecord(
    String collection,
    String id, {
    List<int>? encryptionKey,
  }) async {
    final compositeKey = '$collection::$id';
    final raw = await _backend.get(GsStoreBucket.records, compositeKey);
    if (raw == null) return null;
    return _decodeRecord(raw, compositeKey: compositeKey, encryptionKey: encryptionKey);
  }

  Future<List<GsStoredRecord>> listRecords(
    String collection, {
    List<int>? encryptionKey,
  }) async {
    _validateIdentifier(collection, 'collection');
    final map = await _backend.getByPrefix(GsStoreBucket.records, '$collection::');
    final records = <GsStoredRecord>[];
    for (final entry in map.entries) {
      records.add(
        await _decodeRecord(
          entry.value,
          compositeKey: entry.key,
          encryptionKey: encryptionKey,
        ),
      );
    }
    records.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return records;
  }

  Future<void> deleteRecord(String collection, String id) =>
      _backend.delete(GsStoreBucket.records, '$collection::$id');

  Future<void> clearCollection(String collection) async {
    final map = await _backend.getByPrefix(GsStoreBucket.records, '$collection::');
    if (map.isEmpty) return;
    await _backend.executeAtomicBatch([
      for (final key in map.keys) GsRawBatchItem.delete(GsStoreBucket.records, key),
    ]);
  }

  Future<void> runTransaction(
    List<GsBatchOp> operations, {
    List<int>? encryptionKey,
  }) async {
    if (operations.isEmpty) return;
    final now = DateTime.now().toUtc();
    final batchItems = <GsRawBatchItem>[];

    for (final op in operations) {
      _validateIdentifier(op.collection, 'collection');
      _validateIdentifier(op.id, 'id');
      final compositeKey = '${op.collection}::${op.id}';

      if (op.kind == GsBatchOpKind.delete) {
        batchItems.add(GsRawBatchItem.delete(GsStoreBucket.records, compositeKey));
      } else {
        final existing = await getRecord(op.collection, op.id, encryptionKey: encryptionKey);
        final payload = op.data ?? const <String, dynamic>{};
        final storedData = encryptionKey != null
            ? await GsVaultCrypto.encryptJsonWithKey(payload, encryptionKey, aad: utf8.encode(compositeKey))
            : payload;
        final rec = GsStoredRecord(
          collection: op.collection,
          id: op.id,
          schemaVersion: _schemaVersion,
          version: (existing?.version ?? 0) + 1,
          createdAt: existing?.createdAt ?? now,
          updatedAt: now,
          data: storedData,
        );
        batchItems.add(GsRawBatchItem.put(GsStoreBucket.records, compositeKey, jsonEncode(rec.toJson())));
      }
    }

    await _backend.executeAtomicBatch(batchItems);
  }

  Future<GsStoredRecord> _decodeRecord(
    String rawJson, {
    required String compositeKey,
    List<int>? encryptionKey,
  }) async {
    final decoded = jsonDecode(rawJson);
    if (decoded is! Map<String, dynamic>) {
      throw const GsStorageException('Corrupt record JSON structure.');
    }
    final record = GsStoredRecord.fromJson(decoded);
    if (GsVaultCrypto.isEncryptedEnvelope(record.data)) {
      if (encryptionKey == null) {
        throw const GsVaultDecryptionException('Encrypted record requires an active vault key.');
      }
      final decrypted = await GsVaultCrypto.decryptJsonWithKey(
        record.data,
        encryptionKey,
        aad: utf8.encode(compositeKey),
      );
      return record.copyWith(data: decrypted);
    }
    return record;
  }

  // ---------------------------------------------------------------------------
  // Atomic Workspace Snapshots & Disaster-Recovery Rollback Points
  // ---------------------------------------------------------------------------

  Future<void> putSnapshot(
    String key,
    Map<String, dynamic> data, {
    List<int>? encryptionKey,
  }) async {
    _validateIdentifier(key, 'snapshotKey');
    final now = DateTime.now().toUtc().toIso8601String();
    final payload = encryptionKey != null
        ? await GsVaultCrypto.encryptJsonWithKey(data, encryptionKey, aad: utf8.encode('$appId::$key'))
        : data;
    final wrapper = {
      'appId': appId,
      'schemaVersion': _schemaVersion,
      'encrypted': encryptionKey != null,
      'updatedAt': now,
      'payload': payload,
    };
    await _backend.put(GsStoreBucket.snapshots, key, jsonEncode(wrapper));
  }

  Future<Map<String, dynamic>?> getSnapshot(
    String key, {
    List<int>? encryptionKey,
  }) async {
    final raw = await _backend.get(GsStoreBucket.snapshots, key);
    if (raw == null) return null;
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) {
      throw const GsStorageException('Corrupt snapshot structure.');
    }
    final payload = decoded['payload'];
    if (payload is! Map) {
      throw const GsStorageException('Snapshot payload is missing.');
    }
    final mapPayload = Map<String, dynamic>.from(payload);
    if (GsVaultCrypto.isEncryptedEnvelope(mapPayload)) {
      if (encryptionKey == null) {
        throw const GsVaultDecryptionException('Encrypted workspace snapshot requires vault key.');
      }
      return GsVaultCrypto.decryptJsonWithKey(
        mapPayload,
        encryptionKey,
        aad: utf8.encode('$appId::$key'),
      );
    }
    return mapPayload;
  }

  /// Stores a pre-restore rollback snapshot so a failed restore can revert cleanly.
  Future<void> saveRollbackPoint(
    Map<String, dynamic> currentWorkspace, {
    List<int>? encryptionKey,
  }) =>
      putSnapshot('__rollback_pre_restore__', currentWorkspace, encryptionKey: encryptionKey);

  Future<Map<String, dynamic>?> readRollbackPoint({List<int>? encryptionKey}) =>
      getSnapshot('__rollback_pre_restore__', encryptionKey: encryptionKey);

  /// Exports a full database bundle including metadata, snapshots, and structured collections.
  Future<Map<String, dynamic>> exportAll({List<int>? encryptionKey}) async {
    final rawRecords = await _backend.getAll(GsStoreBucket.records);
    final collections = <String, List<Map<String, dynamic>>>{};
    for (final entry in rawRecords.entries) {
      final rec = await _decodeRecord(entry.value, compositeKey: entry.key, encryptionKey: encryptionKey);
      collections.putIfAbsent(rec.collection, () => []).add(rec.toJson());
    }
    final workspace = await getSnapshot('workspace', encryptionKey: encryptionKey);
    return {
      'appId': appId,
      'schemaVersion': _schemaVersion,
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      if (workspace != null) 'workspace': workspace,
      'collections': collections,
    };
  }

  // ---------------------------------------------------------------------------
  // Durable Offline Write-Ahead Outbox Queue (`sync_outbox`)
  // ---------------------------------------------------------------------------

  Future<void> enqueueOutbox(GsOutboxEntry entry) =>
      _backend.put(GsStoreBucket.syncOutbox, entry.idempotencyKey, jsonEncode(entry.toJson()));

  Future<List<GsOutboxEntry>> listPendingOutbox({DateTime? now}) async {
    final cutoff = (now ?? DateTime.now()).toUtc();
    final raw = await _backend.getAll(GsStoreBucket.syncOutbox);
    final entries = <GsOutboxEntry>[];
    for (final val in raw.values) {
      final entry = GsOutboxEntry.fromJson(jsonDecode(val) as Map<String, dynamic>);
      if (entry.nextRetryAt == null || !entry.nextRetryAt!.isAfter(cutoff)) {
        entries.add(entry);
      }
    }
    entries.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return entries;
  }

  Future<int> countOutbox() async => (await _backend.getAll(GsStoreBucket.syncOutbox)).length;

  /// Removes a queued mutation ONLY after durable server acknowledgement.
  Future<void> ackOutbox(String idempotencyKey) =>
      _backend.delete(GsStoreBucket.syncOutbox, idempotencyKey);

  Future<void> recordOutboxFailure(String idempotencyKey, String error, {DateTime? now}) async {
    final raw = await _backend.get(GsStoreBucket.syncOutbox, idempotencyKey);
    if (raw == null) return;
    final current = GsOutboxEntry.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    final updated = current.withFailure(error, now: now);
    await _backend.put(GsStoreBucket.syncOutbox, idempotencyKey, jsonEncode(updated.toJson()));
  }

  Future<void> close() => _backend.close();

  static void _validateIdentifier(String value, String label) {
    if (value.trim().isEmpty || value.contains('::')) {
      throw ArgumentError.value(value, label, 'Must be non-empty and must not contain "::".');
    }
  }
}

