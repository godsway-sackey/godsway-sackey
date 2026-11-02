import 'dart:convert';
import 'dart:js_interop';
import 'package:web/web.dart' as web;

/// Browser-local persistent storage implementation using localStorage & persistent storage API.
class ChurchLocalStorage {
  static const String defaultKey = 'gs-church-store:v1';
  final String key;
  final bool isPersistent;

  ChurchLocalStorage({
    this.key = defaultKey,
    this.isPersistent = true,
  }) {
    if (isPersistent) {
      requestStoragePersistence().ignore();
    }
  }

  factory ChurchLocalStorage.inMemory() => ChurchLocalStorage(
        key: 'memory-${DateTime.now().microsecondsSinceEpoch}',
        isPersistent: false,
      );

  static bool get isFlutterTest => false;

  /// Requests persistent storage permission so browser does not evict data under storage pressure.
  static Future<bool> requestStoragePersistence() async {
    try {
      final storage = web.window.navigator.storage;
      final result = await storage.persist().toDart;
      return result.toDart;
    } catch (_) {
      return false;
    }
  }

  /// Checks whether storage persistence is already active.
  static Future<bool> isStoragePersisted() async {
    try {
      final storage = web.window.navigator.storage;
      final result = await storage.persisted().toDart;
      return result.toDart;
    } catch (_) {
      return false;
    }
  }

  Map<String, dynamic>? loadPayload([String? customKey]) {
    if (!isPersistent) return null;
    try {
      final raw = web.window.localStorage.getItem(customKey ?? key);
      if (raw == null || raw.trim().isEmpty) return null;
      return jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  Future<bool> savePayload(Map<String, dynamic> payload, [String? customKey]) async {
    if (!isPersistent) return true;
    try {
      final encoded = jsonEncode(payload);
      web.window.localStorage.setItem(customKey ?? key, encoded);
      return true;
    } catch (_) {
      return false;
    }
  }

  void clearPayload([String? customKey]) {
    if (!isPersistent) return;
    try {
      web.window.localStorage.removeItem(customKey ?? key);
    } catch (_) {}
  }
}
