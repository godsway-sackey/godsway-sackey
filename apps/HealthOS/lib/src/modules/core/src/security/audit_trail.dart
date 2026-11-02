import 'dart:convert';
import 'package:crypto/crypto.dart';

/// An immutable, tamper-evident audit event within the clinical audit log.
class ClinicalAuditEvent {
  static const String genesisHash =
      '0000000000000000000000000000000000000000000000000000000000000000';

  final String id;
  final DateTime timestamp;
  final String facilityId;
  final String actorId;
  final String actorRole;
  final String action;
  final String entityType;
  final String entityId;
  final String? detailsJson;
  final String previousHash;
  final String hash;

  const ClinicalAuditEvent({
    required this.id,
    required this.timestamp,
    required this.facilityId,
    required this.actorId,
    required this.actorRole,
    required this.action,
    required this.entityType,
    required this.entityId,
    this.detailsJson,
    required this.previousHash,
    required this.hash,
  });

  /// Computes the cryptographic SHA-256 hash of an audit event.
  static String computeHash({
    required String id,
    required DateTime timestamp,
    required String facilityId,
    required String actorId,
    required String actorRole,
    required String action,
    required String entityType,
    required String entityId,
    String? detailsJson,
    required String previousHash,
  }) {
    final payload = [
      id,
      timestamp.toUtc().toIso8601String(),
      facilityId,
      actorId,
      actorRole,
      action,
      entityType,
      entityId,
      detailsJson ?? '',
      previousHash,
    ].join('|');

    return sha256.convert(utf8.encode(payload)).toString();
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'timestamp': timestamp.toUtc().toIso8601String(),
        'facilityId': facilityId,
        'actorId': actorId,
        'actorRole': actorRole,
        'action': action,
        'entityType': entityType,
        'entityId': entityId,
        if (detailsJson != null) 'detailsJson': detailsJson,
        'previousHash': previousHash,
        'hash': hash,
      };

  factory ClinicalAuditEvent.fromJson(Map<String, dynamic> json) {
    return ClinicalAuditEvent(
      id: json['id'] as String? ?? '',
      timestamp: DateTime.tryParse(json['timestamp'] as String? ?? '')?.toUtc() ??
          DateTime.now().toUtc(),
      facilityId: json['facilityId'] as String? ?? '',
      actorId: json['actorId'] as String? ?? '',
      actorRole: json['actorRole'] as String? ?? '',
      action: json['action'] as String? ?? '',
      entityType: json['entityType'] as String? ?? '',
      entityId: json['entityId'] as String? ?? '',
      detailsJson: json['detailsJson'] as String?,
      previousHash: json['previousHash'] as String? ?? genesisHash,
      hash: json['hash'] as String? ?? '',
    );
  }
}

/// Cryptographically chained append-only audit ledger for facility audit trails.
class AuditTrailLedger {
  final List<ClinicalAuditEvent> _events = [];

  List<ClinicalAuditEvent> get events => List.unmodifiable(_events);

  String get latestHash =>
      _events.isEmpty ? ClinicalAuditEvent.genesisHash : _events.last.hash;

  /// Appends an event to the ledger, computing its hash chained to the latest event.
  ClinicalAuditEvent record({
    required String id,
    required String facilityId,
    required String actorId,
    required String actorRole,
    required String action,
    required String entityType,
    required String entityId,
    Map<String, dynamic>? details,
  }) {
    final now = DateTime.now().toUtc();
    final prevHash = latestHash;
    final detailsStr = details != null ? jsonEncode(details) : null;

    final hash = ClinicalAuditEvent.computeHash(
      id: id,
      timestamp: now,
      facilityId: facilityId,
      actorId: actorId,
      actorRole: actorRole,
      action: action,
      entityType: entityType,
      entityId: entityId,
      detailsJson: detailsStr,
      previousHash: prevHash,
    );

    final event = ClinicalAuditEvent(
      id: id,
      timestamp: now,
      facilityId: facilityId,
      actorId: actorId,
      actorRole: actorRole,
      action: action,
      entityType: entityType,
      entityId: entityId,
      detailsJson: detailsStr,
      previousHash: prevHash,
      hash: hash,
    );

    _events.add(event);
    return event;
  }

  /// Verifies the cryptographic chain integrity of all events in the ledger.
  bool verifyIntegrity() {
    var expectedPrevHash = ClinicalAuditEvent.genesisHash;

    for (final event in _events) {
      if (event.previousHash != expectedPrevHash) {
        return false;
      }

      final computedHash = ClinicalAuditEvent.computeHash(
        id: event.id,
        timestamp: event.timestamp,
        facilityId: event.facilityId,
        actorId: event.actorId,
        actorRole: event.actorRole,
        action: event.action,
        entityType: event.entityType,
        entityId: event.entityId,
        detailsJson: event.detailsJson,
        previousHash: event.previousHash,
      );

      if (computedHash != event.hash) {
        return false;
      }

      expectedPrevHash = event.hash;
    }

    return true;
  }

  void loadEvents(Iterable<ClinicalAuditEvent> events) {
    _events.clear();
    _events.addAll(events);
    if (!verifyIntegrity()) {
      _events.clear();
      throw StateError('Audit trail integrity verification failed on load: hash chain broken.');
    }
  }
}

