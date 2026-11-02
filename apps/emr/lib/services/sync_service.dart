import 'dart:convert';
import '../data/models.dart';

class SyncMergeResult {
  final int patientsAdded;
  final int patientsUpdated;
  final int entriesAdded;
  final int entriesUpdated;
  final int registersAdded;

  const SyncMergeResult({
    this.patientsAdded = 0,
    this.patientsUpdated = 0,
    this.entriesAdded = 0,
    this.entriesUpdated = 0,
    this.registersAdded = 0,
  });

  String get summary =>
      'Synced: +$patientsAdded ($patientsUpdated updated) patients, +$entriesAdded ($entriesUpdated updated) entries, +$registersAdded registers.';
}

class SyncService {
  /// Generates the standard EMR Offline Sync JSON payload.
  static Map<String, dynamic> createSyncPayload({
    required String deviceId,
    required Facility facility,
    required List<Patient> patients,
    required List<RegisterDef> registers,
    required List<RegisterEntry> entries,
  }) {
    return {
      'deviceId': deviceId,
      'exportedAt': DateTime.now().toIso8601String(),
      'facility': facility.toMap(),
      'patients': patients.map((p) => p.toMap()).toList(),
      'registers': registers.map((r) => r.toMap()).toList(),
      'entries': entries.map((e) => e.toMap()).toList(),
    };
  }

  /// Encodes sync payload into string.
  static String exportSyncJson({
    required String deviceId,
    required Facility facility,
    required List<Patient> patients,
    required List<RegisterDef> registers,
    required List<RegisterEntry> entries,
  }) {
    final payload = createSyncPayload(
      deviceId: deviceId,
      facility: facility,
      patients: patients,
      registers: registers,
      entries: entries,
    );
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  /// Splits a payload string into chunked frames for offline QR scanning.
  static List<String> chunkForQr(String data, {int chunkSize = 400}) {
    if (data.length <= chunkSize) {
      return ['1/1:$data'];
    }

    final chunks = <String>[];
    final total = (data.length / chunkSize).ceil();

    for (int i = 0; i < total; i++) {
      final start = i * chunkSize;
      final end = (start + chunkSize < data.length) ? start + chunkSize : data.length;
      final piece = data.substring(start, end);
      chunks.add('${i + 1}/$total:$piece');
    }

    return chunks;
  }

  /// Reassembles chunked QR codes into original payload string.
  static String? reassembleQrChunks(List<String> chunks) {
    if (chunks.isEmpty) return null;

    final Map<int, String> map = {};
    int totalCount = 0;

    for (final c in chunks) {
      final colon = c.indexOf(':');
      if (colon == -1) continue;
      final prefix = c.substring(0, colon);
      final content = c.substring(colon + 1);

      final parts = prefix.split('/');
      if (parts.length != 2) continue;

      final idx = int.tryParse(parts[0]);
      final total = int.tryParse(parts[1]);

      if (idx == null || total == null) continue;
      totalCount = total;
      map[idx] = content;
    }

    if (totalCount == 0 || map.length != totalCount) return null;

    final buffer = StringBuffer();
    for (int i = 1; i <= totalCount; i++) {
      buffer.write(map[i] ?? '');
    }

    return buffer.toString();
  }
}

