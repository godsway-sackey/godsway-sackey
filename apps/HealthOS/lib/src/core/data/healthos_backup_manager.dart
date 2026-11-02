import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:health_centre_app/gs_healthos_core.dart';
import 'package:http/http.dart' as http;

import 'health_centre_local_store.dart';
import '../../features/patients/domain/patient.dart';
import '../../features/opd/domain/encounter.dart';
import '../../features/diagnostics/domain/diagnostics.dart';
import '../security/facility_oidc_service.dart';
import '../security/d1_clinical_sync_service.dart';
import 'local_storage_adapter.dart';

class HealthOsClinicalSyncReport {
  const HealthOsClinicalSyncReport({
    required this.pushed,
    required this.accepted,
    required this.conflicts,
    required this.pulled,
  });

  final int pushed;
  final int accepted;
  final int conflicts;
  final int pulled;
}

/// Clinical and administrative backup manager for HealthOS EMR.
///
/// Coordinates local encrypted JSON export/import, clinical data sharing bundles,
/// and automated synchronization with the Cloud Safe backup vault.
class HealthOsBackupManager {
  HealthOsBackupManager._();

  static const _deviceKey = 'healthos_clinical_sync_device_v1';
  static const _cursorPrefix = 'healthos_clinical_sync_cursor_v1/';

  static const String defaultCloudUrl =
      FacilityCloudAuthService.defaultCloudUrl;

  /// Pushes the local patient/encounter SQLite tables and applies remote
  /// events. The same content produces the same idempotency key, so a retry
  /// after a rural-network drop is safe.
  static Future<HealthOsClinicalSyncReport> syncClinicalRecords({
    http.Client? client,
  }) async {
    final session = await FacilityOidcService.shared.ensureAuthenticated();
    final store = HealthCentreLocalStore.instance;
    final facility = await store.facility.getFacility();
    final facilityId = facility?.id;
    if (facilityId == null || facilityId.isEmpty) {
      throw StateError('Complete facility setup before synchronizing records.');
    }
    var deviceId = await LocalStorageAdapter.getString(_deviceKey);
    if (deviceId == null || deviceId.trim().isEmpty) {
      deviceId = uuidV7();
      await LocalStorageAdapter.setString(_deviceKey, deviceId);
    }
    final cursorKey = '$_cursorPrefix$facilityId';
    final cursor = int.tryParse(
          await LocalStorageAdapter.getString(cursorKey) ?? '0',
        ) ??
        0;
    final patients = await store.patients.getPatients();
    final encounters = await store.encounters.getEncounters();
    final events = <Map<String, dynamic>>[];
    for (final patient in patients) {
      final demographics = patient.toJson();
      final dedupeMaterial = [
        patient.fullName.trim().toLowerCase(),
        patient.dateOfBirth.trim(),
        (patient.phone ?? '').trim(),
        (patient.ghanaCard ?? '').trim(),
      ].join('|');
      final payload = <String, dynamic>{
        'local_mrn': patient.folderNumber,
        'dedupe_key': sha256.convert(utf8.encode(dedupeMaterial)).toString(),
        'demographics': demographics,
      };
      events.add(_event(
        deviceId: deviceId,
        resourceType: 'patient',
        resourceId: patient.id,
        payload: payload,
      ));
    }
    for (final encounter in encounters) {
      final payload = <String, dynamic>{
        'patient_id': encounter.patientId,
        'local_reference': encounter.id,
        ...encounter.toJson(),
      };
      events.add(_event(
        deviceId: deviceId,
        resourceType: 'encounter',
        resourceId: encounter.id,
        payload: payload,
      ));
    }

    var accepted = 0;
    var conflicts = 0;
    final httpClient = client ?? http.Client();
    final sync = D1ClinicalSyncService(client: httpClient);
    try {
      for (var offset = 0; offset < events.length; offset += 100) {
        final end = offset + 100 < events.length ? offset + 100 : events.length;
        final batch = events.sublist(offset, end);
        final result = await sync.push(
          session: session,
          facilityId: facilityId,
          events: batch,
        );
        accepted += (result['accepted'] as List<dynamic>? ?? const []).length;
        conflicts += (result['conflicts'] as List<dynamic>? ?? const []).length;
      }
      final remoteEvents = await sync.pull(
        session: session,
        facilityId: facilityId,
        cursor: cursor,
      );
      var latestCursor = cursor;
      for (final event in remoteEvents) {
        final eventCursor = (event['cursor'] as num?)?.toInt() ?? latestCursor;
        final payloadValue = event['payload_json'];
        final payload = payloadValue is String
            ? (jsonDecode(payloadValue) as Map<String, dynamic>)
            : (payloadValue is Map
                ? Map<String, dynamic>.from(payloadValue)
                : <String, dynamic>{});
        final type = event['resource_type'];
        if (type == 'patient' && payload['demographics'] is Map) {
          await store.patients.registerPatient(Patient.fromJson(
            Map<String, dynamic>.from(payload['demographics'] as Map),
          ));
        } else if (type == 'encounter') {
          await store.encounters.saveEncounter(Encounter.fromJson(payload));
        }
        if (eventCursor > latestCursor) latestCursor = eventCursor;
      }
      if (latestCursor > cursor) {
        await LocalStorageAdapter.setString(cursorKey, '$latestCursor');
      }
      return HealthOsClinicalSyncReport(
        pushed: events.length,
        accepted: accepted,
        conflicts: conflicts,
        pulled: remoteEvents.length,
      );
    } finally {
      if (client == null) httpClient.close();
    }
  }

  static Map<String, dynamic> _event({
    required String deviceId,
    required String resourceType,
    required String resourceId,
    required Map<String, dynamic> payload,
  }) {
    final canonical = jsonEncode(payload);
    final digest = sha256.convert(utf8.encode(canonical)).toString();
    return {
      'device_id': deviceId,
      'idempotency_key': '$resourceType:$resourceId:$digest',
      'resource_type': resourceType,
      'resource_id': resourceId,
      'operation': 'upsert',
      'payload': payload,
    };
  }

  /// Exports the entire facility operational and clinical database as an unencrypted [HealthOsBackupVault].
  static Future<HealthOsBackupVault> exportVault() async {
    final s = HealthCentreLocalStore.instance;
    final facility = await s.facility.getFacility();
    final snapshot = await s.exportStoreSnapshot();

    final summary = <String, int>{
      'patients': (snapshot['patients'] as List? ?? []).length,
      'encounters': (snapshot['encounters'] as List? ?? []).length,
      'diagnosticOrders': (snapshot['diagnosticOrders'] as List? ?? []).length,
      'diagnosticResults':
          (snapshot['diagnosticResults'] as List? ?? []).length,
      'referrals': (snapshot['referrals'] as List? ?? []).length,
      'appointments': (snapshot['appointments'] as List? ?? []).length,
      'pregnancies': (snapshot['pregnancies'] as List? ?? []).length,
      'ancVisits': (snapshot['ancVisits'] as List? ?? []).length,
      'pncVisits': (snapshot['pncVisits'] as List? ?? []).length,
      'deliveries': (snapshot['deliveries'] as List? ?? []).length,
      'childRecords': (snapshot['childRecords'] as List? ?? []).length,
      'vaccineDoses': (snapshot['vaccineDoses'] as List? ?? []).length,
      'stockItems': (snapshot['stockItems'] as List? ?? []).length,
      'stockBatches': (snapshot['stockBatches'] as List? ?? []).length,
      'financeTransactions':
          (snapshot['financeTransactions'] as List? ?? []).length,
      'claims': (snapshot['claimDrafts'] as List? ?? []).length,
    };

    return HealthOsBackupVault(
      facilityId: facility?.id ?? 'fac-standalone',
      facilityName: facility?.name ?? 'HealthOS Frontline Facility',
      exportedAt: DateTime.now().toUtc(),
      appVersion: '1.0.9',
      data: snapshot,
      summary: summary,
    );
  }

  /// Exports an authenticated, encrypted JSON string protected by [passphrase].
  static Future<String> exportEncryptedBackupJson({
    required String passphrase,
  }) async {
    final vault = await exportVault();
    final jsonPayload = vault.encode();

    final envelope = HealthOsEncryptedEnvelope.encrypt(
      jsonPayload: jsonPayload,
      facilityId: vault.facilityId,
      facilityName: vault.facilityName,
      passphrase: passphrase,
      summary: vault.summary,
    );

    return envelope.encode();
  }

  /// Decrypts and restores a facility database from an encrypted JSON string.
  /// Throws [ArgumentError] or [StateError] on incorrect passphrase or corrupt file.
  static Future<HealthOsRestoreReport> importAndRestoreEncryptedBackup(
    String encryptedJson, {
    required String passphrase,
  }) async {
    final trimmed = encryptedJson.trim();
    if (!HealthOsEncryptedEnvelope.looksLike(trimmed)) {
      // Check if user accidentally pasted unencrypted vault JSON
      if (HealthOsBackupVault.looksLike(trimmed)) {
        final vault = HealthOsBackupVault.tryDecode(trimmed);
        if (vault != null) {
          return HealthCentreLocalStore.instance
              .importStoreSnapshot(vault.data);
        }
      }
      throw ArgumentError(
          'The provided file or text is not a valid HealthOS encrypted backup.');
    }

    final envelopeMap = jsonDecode(trimmed) as Map<String, dynamic>;
    final decryptedJson = HealthOsEncryptedEnvelope.decrypt(
      envelopeMap: envelopeMap,
      passphrase: passphrase,
    );

    if (decryptedJson == null) {
      throw StateError(
          'Invalid decryption passphrase or corrupted backup file. Verification failed.');
    }

    final vault = HealthOsBackupVault.tryDecode(decryptedJson);
    if (vault == null) {
      throw StateError(
          'Decryption succeeded but the vault schema is malformed.');
    }

    return HealthCentreLocalStore.instance.importStoreSnapshot(vault.data);
  }

  /// Uploads the encrypted facility database to Cloud Safe storage.
  static Future<bool> pushCloudSafeBackup({
    required String passphrase,
    String? cloudUrl,
    http.Client? client,
  }) async {
    final encryptedJson =
        await exportEncryptedBackupJson(passphrase: passphrase);
    final s = HealthCentreLocalStore.instance;
    final facility = await s.facility.getFacility();
    final facilityId = facility?.id ?? 'fac-standalone';

    final base =
        FacilityCloudAuthService.normalizeUrl(cloudUrl ?? defaultCloudUrl);
    final uri = Uri.parse('$base/v1/facilities/$facilityId/clinical-backup');
    final session = await FacilityOidcService.shared.ensureAuthenticated();
    final worker = await s.workers.getActiveWorker();

    final httpClient = client ?? http.Client();
    try {
      final res = await httpClient
          .post(
            uri,
            headers: {
              'content-type': 'application/json',
              'authorization': 'Bearer ${session.accessToken}',
            },
            body: jsonEncode({
              'encrypted_payload': encryptedJson,
              'device_id': worker?.id ?? 'web-device',
              'retention_until': DateTime.now()
                  .toUtc()
                  .add(const Duration(days: 30))
                  .toIso8601String(),
            }),
          )
          .timeout(const Duration(seconds: 15));

      return res.statusCode == 200 || res.statusCode == 201;
    } catch (_) {
      // Offline fallback: returns false if cloud is unreachable
      return false;
    } finally {
      if (client == null) httpClient.close();
    }
  }

  /// Restores the facility database from the latest Cloud Safe storage snapshot.
  static Future<HealthOsRestoreReport> restoreFromCloudSafe({
    required String passphrase,
    String? cloudUrl,
    String? backupId,
    http.Client? client,
  }) async {
    final s = HealthCentreLocalStore.instance;
    final facility = await s.facility.getFacility();
    final facilityId = facility?.id ?? 'fac-standalone';

    final base =
        FacilityCloudAuthService.normalizeUrl(cloudUrl ?? defaultCloudUrl);
    final uri = Uri.parse('$base/v1/facilities/$facilityId/clinical-backup');
    final session = await FacilityOidcService.shared.ensureAuthenticated();

    final httpClient = client ?? http.Client();
    try {
      final res = await httpClient.get(
        uri,
        headers: {'authorization': 'Bearer ${session.accessToken}'},
      ).timeout(const Duration(seconds: 15));

      if (res.statusCode != 200) {
        throw StateError(
            'Cloud safe returned status ${res.statusCode}: No cloud backup available or facility unauthorized.');
      }

      final bodyMap = jsonDecode(res.body) as Map<String, dynamic>;
      final encryptedPayload = bodyMap['encrypted_payload'] as String?;
      if (encryptedPayload == null || encryptedPayload.isEmpty) {
        throw StateError('Empty encrypted payload received from cloud safe.');
      }

      return await importAndRestoreEncryptedBackup(encryptedPayload,
          passphrase: passphrase);
    } finally {
      if (client == null) httpClient.close();
    }
  }

  /// Exports an encrypted clinical exchange bundle for a single patient for inter-facility or patient sharing.
  static Future<HealthOsExchangeBundle> exportPatientExchangeBundle(
      String patientId) async {
    final s = HealthCentreLocalStore.instance;
    final facility = await s.facility.getFacility();
    final patient = (await s.patients.getPatients())
        .where((p) => p.id == patientId)
        .firstOrNull;
    if (patient == null) {
      throw ArgumentError('Patient $patientId not found in local facility.');
    }

    final encounters = (await s.encounters.getEncounters(patientId: patientId))
        .map((e) => e.toJson())
        .toList();

    final diagResults = (await s.diagnostics.getResults(patientId: patientId))
        .map((r) => r.toJson())
        .toList();

    return HealthOsExchangeBundle(
      senderFacilityId: facility?.id ?? 'fac-local',
      senderFacilityName: facility?.name ?? 'HealthOS Frontline Facility',
      exportedAt: DateTime.now().toUtc(),
      purpose: 'clinical_referral_transfer',
      patient: patient.toJson(),
      encounters: encounters,
      diagnosticResults: diagResults,
    );
  }

  /// Imports and safely merges a shared clinical exchange bundle.
  static Future<String> importPatientExchangeBundle(String bundleJson) async {
    final bundle = HealthOsExchangeBundle.tryDecode(bundleJson);
    if (bundle == null) {
      throw ArgumentError('Invalid clinical exchange bundle format.');
    }

    final s = HealthCentreLocalStore.instance;
    final incomingPatient = Patient.fromJson(bundle.patient);
    final encounters =
        bundle.encounters.map((e) => Encounter.fromJson(e)).toList();
    final diagnosticResults = bundle.diagnosticResults
        .map((r) => DiagnosticResult.fromJson(r))
        .toList();

    await s.importPatientExchangeRecord(
      patient: incomingPatient,
      encounters: encounters,
      diagnosticResults: diagnosticResults,
    );

    return 'Imported clinical exchange record for ${incomingPatient.fullName} (${bundle.encounters.length} encounters, ${bundle.diagnosticResults.length} diagnostic results) from ${bundle.senderFacilityName}.';
  }
}
