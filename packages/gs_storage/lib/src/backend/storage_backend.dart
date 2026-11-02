import 'storage_backend_stub.dart'
    if (dart.library.js_interop) 'storage_backend_web.dart' as impl;

enum GsStoreBucket { meta, records, snapshots, syncOutbox }

class GsRawBatchItem {
  const GsRawBatchItem.put(this.bucket, this.key, this.jsonValue) : isDelete = false;
  const GsRawBatchItem.delete(this.bucket, this.key)
      : jsonValue = null,
        isDelete = true;

  final GsStoreBucket bucket;
  final String key;
  final String? jsonValue;
  final bool isDelete;
}

abstract class GsStorageBackend {
  String get namespace;
  String get engineName;

  Future<void> init();
  Future<String?> get(GsStoreBucket bucket, String key);
  Future<Map<String, String>> getByPrefix(GsStoreBucket bucket, String keyPrefix);
  Future<Map<String, String>> getAll(GsStoreBucket bucket);
  Future<void> put(GsStoreBucket bucket, String key, String jsonValue);
  Future<void> delete(GsStoreBucket bucket, String key);
  Future<void> clearBucket(GsStoreBucket bucket);
  Future<void> executeAtomicBatch(List<GsRawBatchItem> items);

  /// Reads a small non-sensitive preference or legacy `localStorage` entry.
  String? readLocalStorage(String key);
  void writeLocalStorage(String key, String value);
  void removeLocalStorage(String key);

  Future<void> close();
}

GsStorageBackend createDefaultStorageBackend(String namespace) =>
    impl.createPlatformStorageBackend(namespace);

