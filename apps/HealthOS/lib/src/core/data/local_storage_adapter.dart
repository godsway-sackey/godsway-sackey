import 'package:flutter/foundation.dart';
import '../security/clinical_licence_access.dart';
import 'local_storage_stub.dart'
    if (dart.library.js_interop) 'local_storage_web.dart';
import 'local_storage_native_stub.dart'
    if (dart.library.io) 'local_storage_native.dart' as native;

abstract final class LocalStorageAdapter {
  static const String _defaultDataKey = 'gh_hc_flutter_data_v1';
  static const String _defaultSessionKey = 'gh_hc_flutter_session_v1';
  static const String _themeKey = 'gh_hc_flutter_theme_mode';

  static final Map<String, String> _memoryFallback = {};
  static native.NativeKeyValueStore? _nativeStore;
  static bool _initialized = false;

  /// Opens the native SQLite store before clinical data is loaded.
  ///
  /// Browser storage is deliberately unchanged. A null native store is only a
  /// test/platform fallback and is never represented in the UI as durable or
  /// synchronised storage.
  static Future<void> initialize() async {
    if (kIsWeb || _initialized) return;
    _initialized = true;
    _nativeStore = await native.NativeKeyValueStore.open();
    final store = _nativeStore;
    if (store != null) {
      // Preserve any synchronous settings written during Flutter start-up
      // before the asynchronous native store was available.
      _memoryFallback.forEach(store.put);
    }
  }

  static String? getStorageScope() {
    if (kIsWeb) {
      try {
        final href = getWebLocationHref();
        if (href != null) {
          final uri = Uri.parse(href);
          final scope = uri.queryParameters['evaluation'];
          if (scope != null &&
              RegExp(r'^[a-zA-Z0-9_-]{2,64}$').hasMatch(scope)) {
            return scope;
          }
        }
      } catch (_) {}
    }
    return null;
  }

  static String _resolveKey(String base) {
    final scope = getStorageScope();
    return scope != null ? '$base/eval/$scope' : base;
  }

  static String? getItem(String key) {
    final scopedKey = _resolveKey(key);
    if (kIsWeb) {
      final val = getWebStorageItem(scopedKey);
      if (val != null) return val;
    }
    return _nativeStore?.get(scopedKey) ?? _memoryFallback[scopedKey];
  }

  static void setItem(String key, String value) {
    if (ClinicalLicenceAccess.instance.protectsStorageKey(key)) {
      ClinicalLicenceAccess.instance.requireClinicalWrite();
    }
    final scopedKey = _resolveKey(key);
    if (kIsWeb) {
      setWebStorageItem(scopedKey, value);
    }
    _nativeStore?.put(scopedKey, value);
    _memoryFallback[scopedKey] = value;
  }

  static void removeItem(String key) {
    if (ClinicalLicenceAccess.instance.protectsStorageKey(key)) {
      ClinicalLicenceAccess.instance.requireClinicalWrite();
    }
    final scopedKey = _resolveKey(key);
    if (kIsWeb) {
      removeWebStorageItem(scopedKey);
    }
    _nativeStore?.remove(scopedKey);
    _memoryFallback.remove(scopedKey);
  }

  static Future<String?> getString(String key) async {
    await initialize();
    return getItem(key);
  }

  static Future<void> setString(String key, String value) async {
    await initialize();
    setItem(key, value);
  }

  static Future<void> clear() async {
    // A commercial expiry must never allow the app to erase a patient store
    // as an accidental side effect of a reset or denied edit action.
    ClinicalLicenceAccess.instance.requireClinicalWrite();
    await initialize();
    _nativeStore?.clear();
    _memoryFallback.clear();
  }

  static String? getThemePreference() => getItem(_themeKey);
  static void setThemePreference(String mode) => setItem(_themeKey, mode);

  static String? loadDatabaseJson() => getItem(_defaultDataKey);
  static void saveDatabaseJson(String json) => setItem(_defaultDataKey, json);

  static const String _facilityKeyMaterialKey = 'gh_facility_key_material_v1';
  static String? getFacilityKeyMaterial() => getItem(_facilityKeyMaterialKey);
  static void setFacilityKeyMaterial(String? material) {
    if (material == null) {
      removeItem(_facilityKeyMaterialKey);
    } else {
      setItem(_facilityKeyMaterialKey, material);
    }
  }

  static String? getActiveSessionId() => getItem(_defaultSessionKey);
  static void setActiveSessionId(String? id) {
    if (id == null) {
      removeItem(_defaultSessionKey);
    } else {
      setItem(_defaultSessionKey, id);
    }
  }
}
