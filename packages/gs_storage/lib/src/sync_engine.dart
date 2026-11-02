import 'dart:convert';
import 'package:http/http.dart' as http;
import 'models.dart';
import 'offline_database.dart';

enum GsSyncStatus { idle, syncing, synced, offline, conflict, error }

class GsSyncRunResult {
  const GsSyncRunResult({
    required this.status,
    required this.acknowledgedCount,
    required this.remainingCount,
    this.conflicts = const [],
    this.errorMessage,
  });

  final GsSyncStatus status;
  final int acknowledgedCount;
  final int remainingCount;
  final List<GsSyncConflict> conflicts;
  final String? errorMessage;
}

/// Shared incremental synchronisation & durable outbox dispatcher.
///
/// Principles:
/// - Zero automatic polling or startup network chatter.
/// - Local IndexedDB storage is always the primary write path.
/// - Batches pending mutations per endpoint with idempotency keys.
/// - Removes queued items ONLY after explicit 2xx acknowledgement.
/// - Surfaces 409 optimistic-concurrency conflicts without silent overwrites.
class GsSyncEngine {
  GsSyncEngine({
    required this.database,
    required this.apiOrigin,
    http.Client? httpClient,
    this.maxBatchSize = 25,
  }) : _http = httpClient ?? http.Client();

  final GsOfflineDatabase database;
  final String apiOrigin;
  final http.Client _http;
  final int maxBatchSize;

  GsSyncStatus _status = GsSyncStatus.idle;
  GsSyncStatus get status => _status;

  DateTime? _lastSyncedAt;
  DateTime? get lastSyncedAt => _lastSyncedAt;

  /// Flushes eligible pending outbox entries explicitly.
  Future<GsSyncRunResult> flushOutbox({
    String? bearerIdToken,
    DateTime? now,
  }) async {
    final cleanOrigin = apiOrigin.trim().replaceAll(RegExp(r'/+$'), '');
    if (cleanOrigin.isEmpty) {
      _status = GsSyncStatus.offline;
      return GsSyncRunResult(
        status: _status,
        acknowledgedCount: 0,
        remainingCount: await database.countOutbox(),
        errorMessage: 'API origin is not configured; changes remain safely queued offline.',
      );
    }

    final pending = await database.listPendingOutbox(now: now);
    if (pending.isEmpty) {
      _status = GsSyncStatus.synced;
      return GsSyncRunResult(
        status: _status,
        acknowledgedCount: 0,
        remainingCount: await database.countOutbox(),
      );
    }

    _status = GsSyncStatus.syncing;
    var ackCount = 0;
    final conflicts = <GsSyncConflict>[];
    String? lastError;

    // Group sync mutations destined for batch push endpoints vs single intake endpoints.
    final syncPushEntries = <String, List<GsOutboxEntry>>{};
    final directEntries = <GsOutboxEntry>[];

    for (final entry in pending.take(maxBatchSize)) {
      if (entry.endpoint.endsWith('/sync/push')) {
        syncPushEntries.putIfAbsent(entry.endpoint, () => []).add(entry);
      } else {
        directEntries.add(entry);
      }
    }

    // 1. Dispatch direct idempotent intake/referral entries
    for (final entry in directEntries) {
      try {
        final uri = Uri.parse('$cleanOrigin${entry.endpoint}');
        final headers = <String, String>{
          'Content-Type': 'application/json',
          'Idempotency-Key': entry.idempotencyKey,
          if (bearerIdToken != null && bearerIdToken.isNotEmpty)
            'Authorization': 'Bearer $bearerIdToken',
        };
        final resp = await _http
            .post(uri, headers: headers, body: jsonEncode(entry.payload))
            .timeout(const Duration(seconds: 8));

        if (resp.statusCode >= 200 && resp.statusCode < 300) {
          await database.ackOutbox(entry.idempotencyKey);
          ackCount++;
        } else if (resp.statusCode == 409) {
          conflicts.add(GsSyncConflict(
            idempotencyKey: entry.idempotencyKey,
            collection: entry.collection,
            recordId: entry.recordId,
            clientBaseVersion: entry.baseVersion,
            serverVersion: entry.baseVersion + 1,
          ));
          await database.recordOutboxFailure(entry.idempotencyKey, 'HTTP 409 conflict', now: now);
        } else {
          lastError = 'HTTP ${resp.statusCode}';
          await database.recordOutboxFailure(entry.idempotencyKey, lastError, now: now);
        }
      } catch (e) {
        lastError = e.toString();
        await database.recordOutboxFailure(entry.idempotencyKey, lastError, now: now);
      }
    }

    // 2. Dispatch batched incremental sync mutations (`POST /v1/<app>/sync/push`)
    for (final group in syncPushEntries.entries) {
      final endpoint = group.key;
      final batch = group.value;
      try {
        final uri = Uri.parse('$cleanOrigin$endpoint');
        final headers = <String, String>{
          'Content-Type': 'application/json',
          if (bearerIdToken != null && bearerIdToken.isNotEmpty)
            'Authorization': 'Bearer $bearerIdToken',
        };
        final body = jsonEncode({
          'mutations': batch
              .map((e) => {
                    'idempotencyKey': e.idempotencyKey,
                    'collection': e.collection,
                    'recordId': e.recordId,
                    'baseVersion': e.baseVersion,
                    'operation': e.operation,
                    'delta': e.payload,
                    'updatedAt': e.createdAt.toUtc().toIso8601String(),
                  })
              .toList(),
        });

        final resp = await _http
            .post(uri, headers: headers, body: body)
            .timeout(const Duration(seconds: 10));

        if (resp.statusCode >= 200 && resp.statusCode < 300) {
          final decoded = jsonDecode(resp.body) as Map<String, dynamic>;
          final ackedKeys = ((decoded['acknowledged'] as List?) ?? const [])
              .map((k) => k.toString())
              .toSet();
          final rawConflicts = (decoded['conflicts'] as List?) ?? const [];

          for (final c in rawConflicts) {
            if (c is Map) {
              conflicts.add(GsSyncConflict(
                idempotencyKey: (c['idempotencyKey'] ?? '').toString(),
                collection: (c['collection'] ?? '').toString(),
                recordId: (c['recordId'] ?? '').toString(),
                clientBaseVersion: (c['clientBaseVersion'] as num?)?.toInt() ?? 0,
                serverVersion: (c['serverVersion'] as num?)?.toInt() ?? 1,
                serverRecord: c['serverRecord'] is Map
                    ? Map<String, dynamic>.from(c['serverRecord'] as Map)
                    : null,
              ));
            }
          }

          for (final item in batch) {
            if (ackedKeys.contains(item.idempotencyKey)) {
              await database.ackOutbox(item.idempotencyKey);
              ackCount++;
            } else {
              await database.recordOutboxFailure(item.idempotencyKey, 'Conflict or unacknowledged', now: now);
            }
          }
        } else {
          lastError = 'HTTP ${resp.statusCode}';
          for (final item in batch) {
            await database.recordOutboxFailure(item.idempotencyKey, lastError, now: now);
          }
        }
      } catch (e) {
        lastError = e.toString();
        for (final item in batch) {
          await database.recordOutboxFailure(item.idempotencyKey, lastError, now: now);
        }
      }
    }

    final remaining = await database.countOutbox();
    if (conflicts.isNotEmpty) {
      _status = GsSyncStatus.conflict;
    } else if (lastError != null) {
      _status = GsSyncStatus.error;
    } else {
      _status = GsSyncStatus.synced;
      _lastSyncedAt = (now ?? DateTime.now()).toUtc();
    }

    return GsSyncRunResult(
      status: _status,
      acknowledgedCount: ackCount,
      remainingCount: remaining,
      conflicts: conflicts,
      errorMessage: lastError,
    );
  }
}

