import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:gs_storage/gs_storage.dart';
import 'package:http/http.dart' as http;

class OnboardingTelemetryRecord {
  const OnboardingTelemetryRecord({
    required this.id,
    required this.installId,
    required this.appId,
    required this.username,
    required this.country,
    required this.isGhanaUser,
    required this.marketingConsent,
    this.enrolledCompany,
    required this.timestamp,
  });

  final String id;
  final String installId;
  final String appId;
  final String username;
  final String country;
  final bool isGhanaUser;
  final bool marketingConsent;
  final String? enrolledCompany;
  final DateTime timestamp;

  Map<String, dynamic> toJson() => {
        'id': id,
        'installId': installId,
        'appId': appId,
        'username': username,
        'country': country,
        'isGhanaUser': isGhanaUser,
        'marketingConsent': marketingConsent,
        'enrolledCompany': enrolledCompany,
        'timestamp': timestamp.toUtc().toIso8601String(),
      };
}

/// Central Onboarding Intake & Advisory Consent Service for Godsway Sackey Portfolio.
///
/// - Deduplicates onboarding intake per device install (`installId`) so repeated setups
///   or retries never spam Cloudflare D1 writes.
/// - Never blocks local offline usage when the device has no connectivity.
class GsTelemetryService {
  GsTelemetryService._();
  static final GsTelemetryService instance = GsTelemetryService._();

  static const String defaultApiBase = String.fromEnvironment(
    'GS_API_ORIGIN',
    defaultValue: 'https://gs-api.geesackey.workers.dev',
  );

  final List<OnboardingTelemetryRecord> _localLog = [];
  final Set<String> _sentInstallKeys = {};
  GsOfflineDatabase? _attachedDatabase;

  List<OnboardingTelemetryRecord> get localLog => List.unmodifiable(_localLog);

  void attachDatabase(GsOfflineDatabase database) {
    _attachedDatabase = database;
  }

  /// Record initial device setup, explicit consent, and user region.
  Future<void> recordOnboarding({
    required String appId,
    required String username,
    required bool isGhanaUser,
    required bool marketingConsent,
    String? enrolledCompany,
    String? apiBaseUrl,
    GsOfflineDatabase? database,
  }) async {
    final db = database ?? _attachedDatabase;
    var installId = 'ephemeral-${_randomHex(8)}';
    if (db != null) {
      final existing = await db.getMeta('__install_id__');
      if (existing != null && existing.isNotEmpty) {
        installId = existing;
      } else {
        installId = 'inst-${_randomHex(12)}';
        await db.putMeta('__install_id__', installId);
      }
      final alreadySent = await db.getMeta('__onboarding_sent__');
      if (alreadySent == '1') {
        return;
      }
    }

    final dedupKey = '$appId:$installId';
    if (_sentInstallKeys.contains(dedupKey)) return;

    final record = OnboardingTelemetryRecord(
      id: '${DateTime.now().millisecondsSinceEpoch}_$appId',
      installId: installId,
      appId: appId,
      username: username.trim(),
      country: isGhanaUser ? 'Ghana' : 'International',
      isGhanaUser: isGhanaUser,
      marketingConsent: isGhanaUser && marketingConsent,
      enrolledCompany: enrolledCompany,
      timestamp: DateTime.now().toUtc(),
    );

    _localLog.insert(0, record);

    final base = (apiBaseUrl ?? defaultApiBase).trim();
    if (base.isEmpty) return;

    try {
      final endpoint = Uri.parse('$base/v1/intake/onboarding');
      final resp = await http
          .post(
            endpoint,
            headers: {
              'Content-Type': 'application/json',
              'Idempotency-Key': dedupKey,
            },
            body: jsonEncode(record.toJson()),
          )
          .timeout(const Duration(seconds: 4));
      if (resp.statusCode >= 200 && resp.statusCode < 300) {
        _sentInstallKeys.add(dedupKey);
        if (db != null) {
          await db.putMeta('__onboarding_sent__', '1');
        }
      } else if (db != null) {
        await _queueForLater(db, dedupKey, record);
      }
    } catch (e) {
      if (db != null) {
        await _queueForLater(db, dedupKey, record);
      }
      if (kDebugMode) {
        debugPrint('[GsTelemetry] Offline onboarding queued locally: $e');
      }
    }
  }

  Future<void> _queueForLater(
    GsOfflineDatabase db,
    String dedupKey,
    OnboardingTelemetryRecord record,
  ) async {
    await db.enqueueOutbox(
      GsOutboxEntry(
        idempotencyKey: dedupKey,
        appId: record.appId,
        endpoint: '/v1/intake/onboarding',
        method: 'POST',
        collection: 'onboarding',
        recordId: record.installId,
        payload: record.toJson(),
        createdAt: DateTime.now().toUtc(),
      ),
    );
  }

  static String _randomHex(int bytes) {
    final rng = Random.secure();
    final sb = StringBuffer();
    for (var i = 0; i < bytes; i++) {
      sb.write(rng.nextInt(256).toRadixString(16).padLeft(2, '0'));
    }
    return sb.toString();
  }
}

// Backward compatibility aliases
typedef SoosTelemetryService = GsTelemetryService;
typedef gsTelemetryService = GsTelemetryService;
