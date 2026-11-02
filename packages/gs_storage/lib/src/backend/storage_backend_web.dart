import 'dart:async';
import 'dart:js_interop';
import 'package:web/web.dart' as web;
import '../models.dart';
import 'storage_backend.dart';
import 'storage_backend_stub.dart';

/// W3C IndexedDB persistent storage backend for Progressive Web Applications.
///
/// Each application receives an isolated IndexedDB database (`gs_db_<namespace>`)
/// with four object stores (`meta`, `records`, `snapshots`, `sync_outbox`) and
/// genuine atomic multi-store `IDBTransaction` durability.
class GsIndexedDbStorageBackend implements GsStorageBackend {
  GsIndexedDbStorageBackend(this.namespace);

  @override
  final String namespace;

  web.IDBDatabase? _db;

  @override
  String get engineName => 'indexeddb';

  String get _dbName => 'gs_db_${namespace.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_')}';

  static String _storeName(GsStoreBucket bucket) {
    switch (bucket) {
      case GsStoreBucket.meta:
        return 'meta';
      case GsStoreBucket.records:
        return 'records';
      case GsStoreBucket.snapshots:
        return 'snapshots';
      case GsStoreBucket.syncOutbox:
        return 'sync_outbox';
    }
  }

  @override
  Future<void> init() async {
    if (_db != null) return;

    // Request durable storage protection from browser eviction where supported.
    try {
      web.window.navigator.storage.persist();
    } catch (_) {}

    final completer = Completer<web.IDBDatabase>();
    final openReq = web.window.indexedDB.open(_dbName, 1);

    openReq.onupgradeneeded = ((web.IDBVersionChangeEvent _) {
      final db = openReq.result as web.IDBDatabase;
      for (final bucket in GsStoreBucket.values) {
        final name = _storeName(bucket);
        if (!db.objectStoreNames.contains(name)) {
          db.createObjectStore(name);
        }
      }
    }).toJS;

    openReq.onsuccess = ((web.Event _) {
      final db = openReq.result as web.IDBDatabase;
      if (!completer.isCompleted) completer.complete(db);
    }).toJS;

    openReq.onerror = ((web.Event _) {
      final errName = openReq.error?.name ?? 'UnknownError';
      final errMsg = openReq.error?.message ?? 'Failed to open IndexedDB $_dbName';
      if (!completer.isCompleted) {
        completer.completeError(_mapDomError(errName, errMsg));
      }
    }).toJS;

    _db = await completer.future;
  }

  web.IDBDatabase _requireDb() {
    final db = _db;
    if (db == null) {
      throw const GsStorageException('IndexedDB backend has not been initialized.');
    }
    return db;
  }

  GsStorageException _mapDomError(String name, String message) {
    if (name.contains('QuotaExceeded')) {
      return const GsQuotaExceededException();
    }
    return GsStorageException('$name: $message');
  }

  @override
  Future<String?> get(GsStoreBucket bucket, String key) {
    final db = _requireDb();
    final storeName = _storeName(bucket);
    final completer = Completer<String?>();
    final tx = db.transaction(storeName.toJS, 'readonly');
    final store = tx.objectStore(storeName);
    final req = store.get(key.toJS);

    req.onsuccess = ((web.Event _) {
      final raw = req.result;
      final str = raw == null || raw.isUndefinedOrNull ? null : (raw as JSString).toDart;
      if (!completer.isCompleted) completer.complete(str);
    }).toJS;

    req.onerror = ((web.Event _) {
      if (!completer.isCompleted) {
        completer.completeError(
          _mapDomError(req.error?.name ?? 'ReadError', req.error?.message ?? 'IndexedDB get failed'),
        );
      }
    }).toJS;

    return completer.future;
  }

  @override
  Future<Map<String, String>> getByPrefix(GsStoreBucket bucket, String keyPrefix) {
    if (keyPrefix.isEmpty) return getAll(bucket);
    final db = _requireDb();
    final storeName = _storeName(bucket);
    final completer = Completer<Map<String, String>>();
    final out = <String, String>{};

    final tx = db.transaction(storeName.toJS, 'readonly');
    final store = tx.objectStore(storeName);
    final range = web.IDBKeyRange.bound(
      keyPrefix.toJS,
      '$keyPrefix\uffff'.toJS,
      false,
      false,
    );
    final cursorReq = store.openCursor(range);

    cursorReq.onsuccess = ((web.Event _) {
      final result = cursorReq.result;
      if (result == null || result.isUndefinedOrNull) {
        if (!completer.isCompleted) completer.complete(out);
        return;
      }
      final cursor = result as web.IDBCursorWithValue;
      final k = cursor.key;
      final v = cursor.value;
      if (k != null && !k.isUndefinedOrNull && v != null && !v.isUndefinedOrNull) {
        out[(k as JSString).toDart] = (v as JSString).toDart;
      }
      cursor.continue_();
    }).toJS;

    cursorReq.onerror = ((web.Event _) {
      if (!completer.isCompleted) {
        completer.completeError(
          _mapDomError(
            cursorReq.error?.name ?? 'CursorError',
            cursorReq.error?.message ?? 'IndexedDB cursor scan failed',
          ),
        );
      }
    }).toJS;

    return completer.future;
  }

  @override
  Future<Map<String, String>> getAll(GsStoreBucket bucket) {
    final db = _requireDb();
    final storeName = _storeName(bucket);
    final completer = Completer<Map<String, String>>();
    final out = <String, String>{};

    final tx = db.transaction(storeName.toJS, 'readonly');
    final store = tx.objectStore(storeName);
    final cursorReq = store.openCursor();

    cursorReq.onsuccess = ((web.Event _) {
      final result = cursorReq.result;
      if (result == null || result.isUndefinedOrNull) {
        if (!completer.isCompleted) completer.complete(out);
        return;
      }
      final cursor = result as web.IDBCursorWithValue;
      final k = cursor.key;
      final v = cursor.value;
      if (k != null && !k.isUndefinedOrNull && v != null && !v.isUndefinedOrNull) {
        out[(k as JSString).toDart] = (v as JSString).toDart;
      }
      cursor.continue_();
    }).toJS;

    cursorReq.onerror = ((web.Event _) {
      if (!completer.isCompleted) {
        completer.completeError(
          _mapDomError(
            cursorReq.error?.name ?? 'CursorError',
            cursorReq.error?.message ?? 'IndexedDB getAll scan failed',
          ),
        );
      }
    }).toJS;

    return completer.future;
  }

  @override
  Future<void> put(GsStoreBucket bucket, String key, String jsonValue) =>
      executeAtomicBatch([GsRawBatchItem.put(bucket, key, jsonValue)]);

  @override
  Future<void> delete(GsStoreBucket bucket, String key) =>
      executeAtomicBatch([GsRawBatchItem.delete(bucket, key)]);

  @override
  Future<void> clearBucket(GsStoreBucket bucket) {
    final db = _requireDb();
    final storeName = _storeName(bucket);
    final completer = Completer<void>();
    final tx = db.transaction(storeName.toJS, 'readwrite');
    tx.objectStore(storeName).clear();

    tx.oncomplete = ((web.Event _) {
      if (!completer.isCompleted) completer.complete();
    }).toJS;
    tx.onerror = ((web.Event _) {
      if (!completer.isCompleted) {
        completer.completeError(
          _mapDomError(tx.error?.name ?? 'ClearError', tx.error?.message ?? 'IndexedDB clear failed'),
        );
      }
    }).toJS;
    return completer.future;
  }

  @override
  Future<void> executeAtomicBatch(List<GsRawBatchItem> items) async {
    if (items.isEmpty) return;
    final db = _requireDb();
    final storeNames = items.map((i) => _storeName(i.bucket)).toSet().map((s) => s.toJS).toList();
    final completer = Completer<void>();

    try {
      final tx = db.transaction(storeNames.toJS, 'readwrite');
      for (final item in items) {
        final store = tx.objectStore(_storeName(item.bucket));
        if (item.isDelete) {
          store.delete(item.key.toJS);
        } else {
          store.put(item.jsonValue!.toJS, item.key.toJS);
        }
      }

      tx.oncomplete = ((web.Event _) {
        if (!completer.isCompleted) completer.complete();
      }).toJS;

      void failTx(web.DOMException? domErr) {
        if (!completer.isCompleted) {
          completer.completeError(
            _mapDomError(domErr?.name ?? 'TransactionError', domErr?.message ?? 'IndexedDB batch failed'),
          );
        }
      }

      tx.onerror = ((web.Event _) => failTx(tx.error)).toJS;
      tx.onabort = ((web.Event _) => failTx(tx.error)).toJS;
    } catch (e) {
      if (!completer.isCompleted) {
        completer.completeError(GsStorageException('IndexedDB transaction threw synchronously', cause: e));
      }
    }

    return completer.future;
  }

  @override
  String? readLocalStorage(String key) {
    try {
      return web.window.localStorage.getItem(key);
    } catch (_) {
      return null;
    }
  }

  @override
  void writeLocalStorage(String key, String value) {
    try {
      web.window.localStorage.setItem(key, value);
    } catch (_) {}
  }

  @override
  void removeLocalStorage(String key) {
    try {
      web.window.localStorage.removeItem(key);
    } catch (_) {}
  }

  @override
  Future<void> close() async {
    _db?.close();
    _db = null;
  }
}

GsStorageBackend createPlatformStorageBackend(String namespace) {
  try {
    // Fallback cleanly to memory backend only in abnormal sandboxed contexts without indexedDB.
    final _ = web.window.indexedDB;
    return GsIndexedDbStorageBackend(namespace);
  } catch (_) {
    return GsMemoryStorageBackend(namespace);
  }
}

