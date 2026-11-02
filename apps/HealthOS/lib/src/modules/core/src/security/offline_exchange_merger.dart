import 'dart:convert';
import 'package:meta/meta.dart';
import 'clinical_storage_encryption.dart';

/// Patient consent record for cross-facility health record sharing.
@immutable
class PatientExchangeConsent {
  final String patientId;
  final String? nationalId;
  final String consentScope; // 'DISTRICT_EXCHANGE' | 'NATIONAL_MYHEALTH_EXCHANGE'
  final bool isGranted;
  final DateTime grantedAt;
  final String grantedBy; // e.g. 'PATIENT_DIRECT' | 'GUARDIAN'

  const PatientExchangeConsent({
    required this.patientId,
    this.nationalId,
    this.consentScope = 'DISTRICT_EXCHANGE',
    this.isGranted = true,
    required this.grantedAt,
    this.grantedBy = 'PATIENT_DIRECT',
  });

  Map<String, dynamic> toJson() => {
        'patientId': patientId,
        if (nationalId != null) 'nationalId': nationalId,
        'consentScope': consentScope,
        'isGranted': isGranted,
        'grantedAt': grantedAt.toUtc().toIso8601String(),
        'grantedBy': grantedBy,
      };

  factory PatientExchangeConsent.fromJson(Map<String, dynamic> json) =>
      PatientExchangeConsent(
        patientId: json['patientId'] as String,
        nationalId: json['nationalId'] as String?,
        consentScope: json['consentScope'] as String? ?? 'DISTRICT_EXCHANGE',
        isGranted: json['isGranted'] as bool? ?? true,
        grantedAt: DateTime.tryParse(json['grantedAt'] as String? ?? '') ??
            DateTime.now(),
        grantedBy: json['grantedBy'] as String? ?? 'PATIENT_DIRECT',
      );
}

/// High-level encrypted exchange envelope wrapping offline JSON payloads
/// transferred between frontline health workers (nurses, PAs) via USB,
/// Wi-Fi Direct, or local peer-to-peer sharing.
@immutable
class EncryptedExchangeEnvelope {
  final String schema;
  final String version;
  final String sourceFacilityId;
  final String sourceFacilityName;
  final String exportedBy;
  final DateTime exportedAt;
  final EncryptedClinicalEnvelope encryptedPayload;

  const EncryptedExchangeEnvelope({
    this.schema = 'urn:healthos:exchange:encrypted:v1',
    this.version = '1.0.0',
    required this.sourceFacilityId,
    required this.sourceFacilityName,
    required this.exportedBy,
    required this.exportedAt,
    required this.encryptedPayload,
  });

  Map<String, dynamic> toJson() => {
        r'$schema': schema,
        'version': version,
        'sourceFacilityId': sourceFacilityId,
        'sourceFacilityName': sourceFacilityName,
        'exportedBy': exportedBy,
        'exportedAt': exportedAt.toUtc().toIso8601String(),
        'encryptedPayload': encryptedPayload.toJson(),
      };

  factory EncryptedExchangeEnvelope.fromJson(Map<String, dynamic> json) {
    return EncryptedExchangeEnvelope(
      schema: json[r'$schema'] as String? ?? 'urn:healthos:exchange:encrypted:v1',
      version: json['version'] as String? ?? '1.0.0',
      sourceFacilityId: json['sourceFacilityId'] as String? ?? '',
      sourceFacilityName: json['sourceFacilityName'] as String? ?? '',
      exportedBy: json['exportedBy'] as String? ?? 'worker',
      exportedAt: DateTime.tryParse(json['exportedAt'] as String? ?? '') ??
          DateTime.now(),
      encryptedPayload: EncryptedClinicalEnvelope.fromJson(
        Map<String, dynamic>.from(json['encryptedPayload'] as Map? ?? {}),
      ),
    );
  }

  /// Encrypts an exchange bundle into an encrypted envelope string.
  static String exportEncrypted({
    required String plaintextJson,
    required String facilityId,
    required String facilityName,
    required String workerId,
    required List<int> derivedKey,
    ClinicalDataClassification classification =
        ClinicalDataClassification.syntheticEvaluation,
  }) {
    final clinicalEnvelope = ClinicalStorageEncryption.encrypt(
      plaintext: plaintextJson,
      facilityId: facilityId,
      derivedKey: derivedKey,
      classification: classification,
    );

    final exchangeEnvelope = EncryptedExchangeEnvelope(
      sourceFacilityId: facilityId,
      sourceFacilityName: facilityName,
      exportedBy: workerId,
      exportedAt: DateTime.now(),
      encryptedPayload: clinicalEnvelope,
    );

    return const JsonEncoder.withIndent('  ').convert(exchangeEnvelope.toJson());
  }

  /// Decrypts and verifies an encrypted exchange envelope string.
  static String decryptAndVerify({
    required String envelopeJsonString,
    required List<int> derivedKey,
    required String targetFacilityId,
    ClinicalDataClassification expectedClassification =
        ClinicalDataClassification.syntheticEvaluation,
    bool allowCrossFacilityDistrictExchange = true,
  }) {
    final Map<String, dynamic> raw =
        jsonDecode(envelopeJsonString) as Map<String, dynamic>;
    final envelope = EncryptedExchangeEnvelope.fromJson(raw);

    // If district exchange is allowed, we verify using the envelope's source facility binding
    final expectedFacility = allowCrossFacilityDistrictExchange
        ? envelope.sourceFacilityId
        : targetFacilityId;

    return ClinicalStorageEncryption.decrypt(
      envelope: envelope.encryptedPayload,
      targetFacilityId: expectedFacility,
      derivedKey: derivedKey,
      expectedClassification: expectedClassification,
    );
  }
}

/// Summary of a duplicate-free merge operation.
@immutable
class MergeSummary {
  final int patientsInserted;
  final int patientsUpdated;
  final int encountersInserted;
  final int encountersSkipped;

  const MergeSummary({
    required this.patientsInserted,
    required this.patientsUpdated,
    required this.encountersInserted,
    required this.encountersSkipped,
  });

  int get totalPatientsProcessed => patientsInserted + patientsUpdated;
  int get totalEncountersProcessed => encountersInserted + encountersSkipped;
}

/// Offline Exchange Merger: imports and merges clinical bundles across devices
/// and facilities without duplicate creation.
class OfflineExchangeMerger {
  const OfflineExchangeMerger();

  /// Performs an intelligent, deduplicated merge of incoming patients and encounters
  /// into existing lists.
  MergeSummary merge({
    required List<Map<String, dynamic>> existingPatients,
    required List<Map<String, dynamic>> existingEncounters,
    required List<Map<String, dynamic>> incomingPatients,
    required List<Map<String, dynamic>> incomingEncounters,
  }) {
    int patientsInserted = 0;
    int patientsUpdated = 0;
    int encountersInserted = 0;
    int encountersSkipped = 0;

    for (final inc in incomingPatients) {
      final incId = (inc['id'] ?? '').toString();
      final incUpk = (inc['universalPersonKey'] ?? '').toString();
      final incName = (inc['fullName'] ?? '').toString().trim().toLowerCase();
      final incDob = (inc['dateOfBirth'] ?? inc['dob'] ?? '').toString().trim();
      final incGhCard = (inc['ghanaCard'] ?? inc['ghana_card_or_ecowas'] ?? '')
          .toString()
          .trim();
      final incNhis = (inc['nhisNumber'] ?? inc['insuranceNo'] ?? '')
          .toString()
          .trim();

      int matchIdx = -1;
      for (int i = 0; i < existingPatients.length; i++) {
        final ex = existingPatients[i];
        final exId = (ex['id'] ?? '').toString();
        final exUpk = (ex['universalPersonKey'] ?? '').toString();
        final exName = (ex['fullName'] ?? '').toString().trim().toLowerCase();
        final exDob = (ex['dateOfBirth'] ?? ex['dob'] ?? '').toString().trim();
        final exGhCard =
            (ex['ghanaCard'] ?? ex['ghana_card_or_ecowas'] ?? '').toString().trim();
        final exNhis =
            (ex['nhisNumber'] ?? ex['insuranceNo'] ?? '').toString().trim();

        // 1. Direct ID or Universal Person Key match
        if (incId.isNotEmpty && exId == incId) {
          matchIdx = i;
          break;
        }
        if (incUpk.isNotEmpty && exUpk == incUpk) {
          matchIdx = i;
          break;
        }
        // 2. National ID match (Ghana Card or NHIS)
        if (incGhCard.isNotEmpty && exGhCard.isNotEmpty && exGhCard == incGhCard) {
          matchIdx = i;
          break;
        }
        if (incNhis.isNotEmpty && exNhis.isNotEmpty && exNhis == incNhis) {
          matchIdx = i;
          break;
        }
        // 3. Demographic match (Full Name and DOB)
        if (incName.isNotEmpty && incDob.isNotEmpty && exName == incName && exDob == incDob) {
          matchIdx = i;
          break;
        }
      }

      if (matchIdx >= 0) {
        // Reconcile and update existing without creating duplicate
        final existing = existingPatients[matchIdx];
        final updated = Map<String, dynamic>.from(existing);

        // Update phone, community, or identifiers if missing in existing
        if ((updated['phone'] == null || updated['phone'].toString().isEmpty) &&
            inc['phone'] != null) {
          updated['phone'] = inc['phone'];
        }
        if ((updated['community'] == null ||
                updated['community'].toString().isEmpty) &&
            inc['community'] != null) {
          updated['community'] = inc['community'];
        }
        if ((updated['ghanaCard'] == null ||
                updated['ghanaCard'].toString().isEmpty) &&
            inc['ghanaCard'] != null) {
          updated['ghanaCard'] = inc['ghanaCard'];
        }
        if ((updated['nhisNumber'] == null ||
                updated['nhisNumber'].toString().isEmpty) &&
            inc['nhisNumber'] != null) {
          updated['nhisNumber'] = inc['nhisNumber'];
        }

        existingPatients[matchIdx] = updated;
        patientsUpdated++;
      } else {
        existingPatients.add(Map<String, dynamic>.from(inc));
        patientsInserted++;
      }
    }

    // Process encounters with deduplication
    for (final inc in incomingEncounters) {
      final incId = (inc['id'] ?? '').toString();
      final incPatId = (inc['patientId'] ?? '').toString();
      final incDate = (inc['visitDate'] ?? inc['opdStartAt'] ?? inc['startedAt'] ?? '')
          .toString();

      final isDuplicate = existingEncounters.any((ex) {
        final exId = (ex['id'] ?? '').toString();
        final exPatId = (ex['patientId'] ?? '').toString();
        final exDate =
            (ex['visitDate'] ?? ex['opdStartAt'] ?? ex['startedAt'] ?? '').toString();

        if (incId.isNotEmpty && exId == incId) return true;
        if (incPatId.isNotEmpty &&
            incDate.isNotEmpty &&
            exPatId == incPatId &&
            exDate == incDate) {
          return true;
        }
        return false;
      });

      if (isDuplicate) {
        encountersSkipped++;
      } else {
        existingEncounters.add(Map<String, dynamic>.from(inc));
        encountersInserted++;
      }
    }

    return MergeSummary(
      patientsInserted: patientsInserted,
      patientsUpdated: patientsUpdated,
      encountersInserted: encountersInserted,
      encountersSkipped: encountersSkipped,
    );
  }
}

