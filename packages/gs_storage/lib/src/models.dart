class GsStorageException implements Exception {
  const GsStorageException(this.message, {this.cause});

  final String message;
  final Object? cause;

  @override
  String toString() => 'GsStorageException: $message${cause != null ? ' ($cause)' : ''}';
}

class GsQuotaExceededException extends GsStorageException {
  const GsQuotaExceededException([
    super.message = 'Device browser storage quota is full. Export a backup and free local space.',
  ]);
}

class GsVaultDecryptionException extends GsStorageException {
  const GsVaultDecryptionException([
    super.message = 'Unable to decrypt archive or vault. Verify the passphrase or PIN and archive integrity.',
  ]);
}

class GsStoredRecord {
  const GsStoredRecord({
    required this.collection,
    required this.id,
    required this.schemaVersion,
    required this.version,
    required this.createdAt,
    required this.updatedAt,
    required this.data,
  });

  final String collection;
  final String id;
  final int schemaVersion;
  final int version;
  final DateTime createdAt;
  final DateTime updatedAt;
  final Map<String, dynamic> data;

  String get compositeKey => '$collection::$id';

  GsStoredRecord copyWith({
    int? schemaVersion,
    int? version,
    DateTime? updatedAt,
    Map<String, dynamic>? data,
  }) =>
      GsStoredRecord(
        collection: collection,
        id: id,
        schemaVersion: schemaVersion ?? this.schemaVersion,
        version: version ?? this.version,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
        data: data ?? this.data,
      );

  Map<String, dynamic> toJson() => {
        'compositeKey': compositeKey,
        'collection': collection,
        'id': id,
        'schemaVersion': schemaVersion,
        'version': version,
        'createdAt': createdAt.toUtc().toIso8601String(),
        'updatedAt': updatedAt.toUtc().toIso8601String(),
        'data': data,
      };

  factory GsStoredRecord.fromJson(Map<String, dynamic> json) {
    final collection = json['collection'] as String? ?? '';
    final id = json['id'] as String? ?? '';
    if (collection.isEmpty || id.isEmpty) {
      throw const GsStorageException('Stored record is missing collection or id.');
    }
    final rawData = json['data'];
    if (rawData is! Map) {
      throw const GsStorageException('Stored record data must be a JSON object.');
    }
    return GsStoredRecord(
      collection: collection,
      id: id,
      schemaVersion: (json['schemaVersion'] as num?)?.toInt() ?? 1,
      version: (json['version'] as num?)?.toInt() ?? 1,
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '')?.toUtc() ?? DateTime.now().toUtc(),
      updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '')?.toUtc() ?? DateTime.now().toUtc(),
      data: Map<String, dynamic>.from(rawData),
    );
  }
}

enum GsBatchOpKind { put, delete }

class GsBatchOp {
  const GsBatchOp._({
    required this.kind,
    required this.collection,
    required this.id,
    this.data,
  });

  factory GsBatchOp.put({
    required String collection,
    required String id,
    required Map<String, dynamic> data,
  }) =>
      GsBatchOp._(
        kind: GsBatchOpKind.put,
        collection: collection,
        id: id,
        data: data,
      );

  factory GsBatchOp.delete({
    required String collection,
    required String id,
  }) =>
      GsBatchOp._(
        kind: GsBatchOpKind.delete,
        collection: collection,
        id: id,
      );

  final GsBatchOpKind kind;
  final String collection;
  final String id;
  final Map<String, dynamic>? data;
}

class GsOutboxEntry {
  const GsOutboxEntry({
    required this.idempotencyKey,
    required this.appId,
    required this.endpoint,
    this.method = 'POST',
    required this.collection,
    required this.recordId,
    this.baseVersion = 0,
    this.operation = 'upsert',
    required this.payload,
    required this.createdAt,
    this.attempts = 0,
    this.nextRetryAt,
    this.lastError,
  });

  final String idempotencyKey;
  final String appId;
  final String endpoint;
  final String method;
  final String collection;
  final String recordId;
  final int baseVersion;
  final String operation;
  final Map<String, dynamic> payload;
  final DateTime createdAt;
  final int attempts;
  final DateTime? nextRetryAt;
  final String? lastError;

  GsOutboxEntry withFailure(String error, {DateTime? now}) {
    final ts = (now ?? DateTime.now()).toUtc();
    final nextAttempt = attempts + 1;
    // Exponential backoff: 5s, 10s, 20s, 40s ... capped at 15 minutes
    final delaySeconds = (5 * (1 << (nextAttempt.clamp(1, 8) - 1))).clamp(5, 900);
    return GsOutboxEntry(
      idempotencyKey: idempotencyKey,
      appId: appId,
      endpoint: endpoint,
      method: method,
      collection: collection,
      recordId: recordId,
      baseVersion: baseVersion,
      operation: operation,
      payload: payload,
      createdAt: createdAt,
      attempts: nextAttempt,
      nextRetryAt: ts.add(Duration(seconds: delaySeconds)),
      lastError: error,
    );
  }

  Map<String, dynamic> toJson() => {
        'idempotencyKey': idempotencyKey,
        'appId': appId,
        'endpoint': endpoint,
        'method': method,
        'collection': collection,
        'recordId': recordId,
        'baseVersion': baseVersion,
        'operation': operation,
        'payload': payload,
        'createdAt': createdAt.toUtc().toIso8601String(),
        'attempts': attempts,
        'nextRetryAt': nextRetryAt?.toUtc().toIso8601String(),
        'lastError': lastError,
      };

  factory GsOutboxEntry.fromJson(Map<String, dynamic> json) => GsOutboxEntry(
        idempotencyKey: json['idempotencyKey'] as String,
        appId: json['appId'] as String,
        endpoint: json['endpoint'] as String,
        method: (json['method'] as String?) ?? 'POST',
        collection: (json['collection'] as String?) ?? 'default',
        recordId: (json['recordId'] as String?) ?? '',
        baseVersion: (json['baseVersion'] as num?)?.toInt() ?? 0,
        operation: (json['operation'] as String?) ?? 'upsert',
        payload: Map<String, dynamic>.from((json['payload'] as Map?) ?? const {}),
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '')?.toUtc() ?? DateTime.now().toUtc(),
        attempts: (json['attempts'] as num?)?.toInt() ?? 0,
        nextRetryAt: json['nextRetryAt'] != null
            ? DateTime.tryParse(json['nextRetryAt'] as String)?.toUtc()
            : null,
        lastError: json['lastError'] as String?,
      );
}

class GsSyncConflict {
  const GsSyncConflict({
    required this.idempotencyKey,
    required this.collection,
    required this.recordId,
    required this.clientBaseVersion,
    required this.serverVersion,
    this.serverRecord,
  });

  final String idempotencyKey;
  final String collection;
  final String recordId;
  final int clientBaseVersion;
  final int serverVersion;
  final Map<String, dynamic>? serverRecord;
}

