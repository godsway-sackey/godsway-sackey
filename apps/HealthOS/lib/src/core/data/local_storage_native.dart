import 'dart:io';

import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart';

/// Durable native storage for the established [HealthCentreLocalStore] keys.
///
/// This intentionally stores the existing key/value JSON without changing any
/// clinical schema or identity. A later record-level sync adapter can migrate
/// individual source events to the hub without rewriting the EMR's workflow.
class NativeKeyValueStore {
  NativeKeyValueStore._(this._database);

  final Database _database;

  static Future<NativeKeyValueStore?> open() async {
    if (Platform.environment.containsKey('FLUTTER_TEST')) {
      return null;
    }
    try {
      // The first native launch can take longer while Windows/macOS finishes
      // provisioning the application-support directory. A one-second timeout
      // silently selected the in-memory fallback and made a fresh station
      // appear to lose records after restart. Give the platform path provider
      // enough time to initialise before falling back for test-only hosts.
      final directory = await getApplicationSupportDirectory().timeout(
        const Duration(seconds: 10),
      );
      final dataDirectory = Directory(path.join(directory.path, 'HealthOS'));
      await dataDirectory.create(recursive: true);
      final database =
          sqlite3.open(path.join(dataDirectory.path, 'client.sqlite'));
      database.execute('PRAGMA journal_mode = WAL');
      database.execute('PRAGMA foreign_keys = ON');
      database.execute('''
        CREATE TABLE IF NOT EXISTS client_key_values (
          storage_key TEXT PRIMARY KEY,
          value TEXT NOT NULL,
          updated_at INTEGER NOT NULL
        )
      ''');
      return NativeKeyValueStore._(database);
    } catch (_) {
      // The app remains usable in memory when a platform has not initialised
      // its storage plugin yet (for example, lightweight widget tests). The
      // caller does not report that fallback as durable storage.
      return null;
    }
  }

  String? get(String key) {
    final rows = _database.select(
      'SELECT value FROM client_key_values WHERE storage_key = ?',
      [key],
    );
    return rows.isEmpty ? null : rows.single['value'] as String;
  }

  void put(String key, String value) {
    _database.execute('''
      INSERT INTO client_key_values (storage_key, value, updated_at)
      VALUES (?, ?, ?)
      ON CONFLICT(storage_key) DO UPDATE SET
        value = excluded.value,
        updated_at = excluded.updated_at
    ''', [key, value, DateTime.now().millisecondsSinceEpoch]);
  }

  void remove(String key) {
    _database.execute(
      'DELETE FROM client_key_values WHERE storage_key = ?',
      [key],
    );
  }

  void clear() => _database.execute('DELETE FROM client_key_values');
}
