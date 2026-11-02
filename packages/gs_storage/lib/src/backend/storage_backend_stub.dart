import '../models.dart';
import 'storage_backend.dart';

/// Deterministic transactional in-memory backend for Dart VM unit/widget tests
/// and headless validation environments.
class GsMemoryStorageBackend implements GsStorageBackend {
  GsMemoryStorageBackend(this.namespace, {this.maxBytesQuota});

  @override
  final String namespace;

  final int? maxBytesQuota;
  bool _initialized = false;

  final Map<GsStoreBucket, Map<String, String>> _buckets = {
    for (final b in GsStoreBucket.values) b: <String, String>{},
  };
  final Map<String, String> _localStorage = <String, String>{};

  @override
  String get engineName => 'memory-transactional';

  int get approximateUsedBytes {
    var total = 0;
    for (final map in _buckets.values) {
      for (final e in map.entries) {
        total += e.key.length + e.value.length;
      }
    }
    return total;
  }

  void _ensureOpen() {
    if (!_initialized) {
      throw const GsStorageException('Storage backend used before init().');
    }
  }

  void _checkQuota(int deltaBytes) {
    if (maxBytesQuota != null && approximateUsedBytes + deltaBytes > maxBytesQuota!) {
      throw const GsQuotaExceededException();
    }
  }

  @override
  Future<void> init() async {
    _initialized = true;
  }

  @override
  Future<String?> get(GsStoreBucket bucket, String key) async {
    _ensureOpen();
    return _buckets[bucket]![key];
  }

  @override
  Future<Map<String, String>> getByPrefix(GsStoreBucket bucket, String keyPrefix) async {
    _ensureOpen();
    final out = <String, String>{};
    for (final entry in _buckets[bucket]!.entries) {
      if (entry.key.startsWith(keyPrefix)) {
        out[entry.key] = entry.value;
      }
    }
    return out;
  }

  @override
  Future<Map<String, String>> getAll(GsStoreBucket bucket) async {
    _ensureOpen();
    return Map<String, String>.from(_buckets[bucket]!);
  }

  @override
  Future<void> put(GsStoreBucket bucket, String key, String jsonValue) async {
    _ensureOpen();
    final oldLen = _buckets[bucket]![key]?.length ?? 0;
    _checkQuota(key.length + jsonValue.length - oldLen);
    _buckets[bucket]![key] = jsonValue;
  }

  @override
  Future<void> delete(GsStoreBucket bucket, String key) async {
    _ensureOpen();
    _buckets[bucket]!.remove(key);
  }

  @override
  Future<void> clearBucket(GsStoreBucket bucket) async {
    _ensureOpen();
    _buckets[bucket]!.clear();
  }

  @override
  Future<void> executeAtomicBatch(List<GsRawBatchItem> items) async {
    _ensureOpen();
    // Snapshot prior state so any failure rolls back atomically.
    final snapshot = {
      for (final entry in _buckets.entries) entry.key: Map<String, String>.from(entry.value),
    };
    try {
      for (final item in items) {
        if (item.isDelete) {
          _buckets[item.bucket]!.remove(item.key);
        } else {
          final val = item.jsonValue!;
          final oldLen = _buckets[item.bucket]![item.key]?.length ?? 0;
          _checkQuota(item.key.length + val.length - oldLen);
          _buckets[item.bucket]![item.key] = val;
        }
      }
    } catch (e) {
      for (final entry in snapshot.entries) {
        _buckets[entry.key]!
          ..clear()
          ..addAll(entry.value);
      }
      rethrow;
    }
  }

  @override
  String? readLocalStorage(String key) => _localStorage[key];

  @override
  void writeLocalStorage(String key, String value) {
    _localStorage[key] = value;
  }

  @override
  void removeLocalStorage(String key) {
    _localStorage.remove(key);
  }

  @override
  Future<void> close() async {
    _initialized = false;
  }
}

GsStorageBackend createPlatformStorageBackend(String namespace) =>
    GsMemoryStorageBackend(namespace);

