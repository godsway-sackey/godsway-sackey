/// Non-`dart:io` placeholder for the native SQLite storage implementation.
///
/// It keeps the conditional import usable in Flutter web builds, which continue
/// to use the browser implementation in [LocalStorageAdapter].
class NativeKeyValueStore {
  NativeKeyValueStore._();

  static Future<NativeKeyValueStore?> open() async => null;

  String? get(String key) => null;

  void put(String key, String value) {}

  void remove(String key) {}

  void clear() {}
}
