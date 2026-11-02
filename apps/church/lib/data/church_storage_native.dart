import 'dart:convert';
import 'dart:io';

/// Native file-backed persistent storage implementation for mobile, desktop, and test runners.
class ChurchLocalStorage {
  static const String defaultKey = 'gs_church_store.json';
  final String key;
  final bool isPersistent;
  static final Map<String, String> _memoryStore = {};

  ChurchLocalStorage({
    this.key = defaultKey,
    this.isPersistent = true,
  });

  factory ChurchLocalStorage.inMemory() => ChurchLocalStorage(
        key: 'memory-${DateTime.now().microsecondsSinceEpoch}',
        isPersistent: false,
      );

  static bool get isFlutterTest {
    try {
      return Platform.environment.containsKey('FLUTTER_TEST');
    } catch (_) {
      return false;
    }
  }

  static Future<bool> requestStoragePersistence() async => true;
  static Future<bool> isStoragePersisted() async => true;

  Map<String, dynamic>? loadPayload([String? customKey]) {
    final targetKey = customKey ?? key;
    if (!isPersistent) {
      final raw = _memoryStore[targetKey];
      if (raw == null || raw.trim().isEmpty) return null;
      try {
        return jsonDecode(raw) as Map<String, dynamic>;
      } catch (_) {
        return null;
      }
    }

    try {
      final file = File(targetKey);
      if (!file.existsSync()) return null;
      final raw = file.readAsStringSync();
      if (raw.trim().isEmpty) return null;
      return jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  Future<bool> savePayload(Map<String, dynamic> payload, [String? customKey]) async {
    final targetKey = customKey ?? key;
    final encoded = jsonEncode(payload);

    if (!isPersistent) {
      _memoryStore[targetKey] = encoded;
      return true;
    }

    try {
      final file = File(targetKey);
      file.writeAsStringSync(encoded, flush: true);
      return true;
    } catch (_) {
      // Fallback to memory store if disk permission fails
      _memoryStore[targetKey] = encoded;
      return false;
    }
  }

  void clearPayload([String? customKey]) {
    final targetKey = customKey ?? key;
    _memoryStore.remove(targetKey);
    if (!isPersistent) return;

    try {
      final file = File(targetKey);
      if (file.existsSync()) {
        file.deleteSync();
      }
    } catch (_) {}
  }
}
