import 'dart:convert';

import 'package:gs_mpi/gs_mpi.dart';

/// Versioned contract name for myHealth → ClinicOS patient-share payloads.
///
/// Business payload semantics are independent of transport: the same JSON
/// document may be delivered to a ClinicOS user via a versioned API, a signed
/// offline file, QR, or Bluetooth. ClinicOS validates the contract name and
/// version before consuming the payload.
const String myHealthShareContractV1 = 'myhealth-share/v1';

/// The ClinicOS destination a share bundle is addressed to.
class ShareDestination {
  final String facilityName;
  final String? facilityId;
  final String? contactHint; // e.g. 'Dr Mensah — Records office'

  const ShareDestination({
    required this.facilityName,
    this.facilityId,
    this.contactHint,
  });

  Map<String, dynamic> toJson() => {
        'facilityName': facilityName,
        if (facilityId != null && facilityId!.isNotEmpty)
          'facilityId': facilityId,
        if (contactHint != null && contactHint!.isNotEmpty)
          'contactHint': contactHint,
      };

  factory ShareDestination.fromJson(Map<String, dynamic> json) {
    return ShareDestination(
      facilityName: json['facilityName'] as String,
      facilityId: json['facilityId'] as String?,
      contactHint: json['contactHint'] as String?,
    );
  }
}

/// A user-selected, least-data snapshot of patient details addressed to a
/// ClinicOS user. This is the artifact the patient hands to the facility.
class MyHealthShareBundle {
  static const String contractName = myHealthShareContractV1;

  final EntityId bundleId;
  final EntityId patientProfileUuid;
  final DateTime generatedAt;
  final ShareDestination destination;

  /// Consent purpose the patient agrees the facility may use the data for,
  /// e.g. 'create_patient_record', 'update_care_details', 'facility_prefill'.
  final String purpose;

  /// Selected profile fields only (see [PatientProfile.toShareableJson]).
  final Map<String, dynamic> profile;

  /// Selected HealthRecord JSON snapshots.
  final List<Map<String, dynamic>> records;

  /// Selected DiaryEntry JSON snapshots (patient-generated data, PGHD).
  final List<Map<String, dynamic>> diaryEntries;

  const MyHealthShareBundle({
    required this.bundleId,
    required this.patientProfileUuid,
    required this.generatedAt,
    required this.destination,
    required this.purpose,
    this.profile = const {},
    this.records = const [],
    this.diaryEntries = const [],
  });

  int get recordCount => records.length;
  int get diaryCount => diaryEntries.length;

  Map<String, dynamic> toJson() => {
        'contract': contractName,
        'bundleId': bundleId.value,
        'patientProfileUuid': patientProfileUuid.value,
        'generatedAt': generatedAt.toUtc().toIso8601String(),
        'destination': destination.toJson(),
        'consent': {
          'purpose': purpose,
          'profileFieldCount': profile.containsKey('profileUuid')
              ? profile.length - 1
              : profile.length,
          'recordCount': records.length,
          'diaryCount': diaryEntries.length,
        },
        'patientData': {
          'profile': profile,
          'records': records,
          'diaryEntries': diaryEntries,
        },
      };

  /// Encodes this bundle as a readable JSON document for transport/export.
  String encodePayload() => JsonEncoder.withIndent('  ').convert(toJson());

  factory MyHealthShareBundle.fromJson(Map<String, dynamic> json) {
    final patientData = Map<String, dynamic>.from(
      json['patientData'] as Map? ?? const {},
    );
    return MyHealthShareBundle(
      bundleId: EntityId(json['bundleId'] as String),
      patientProfileUuid: EntityId(json['patientProfileUuid'] as String),
      generatedAt: DateTime.parse(json['generatedAt'] as String).toUtc(),
      destination: ShareDestination.fromJson(
        Map<String, dynamic>.from(json['destination'] as Map),
      ),
      purpose: (json['consent'] as Map? ?? const {})['purpose'] as String? ??
          'unspecified',
      profile: Map<String, dynamic>.from(patientData['profile'] as Map? ?? {}),
      records: (patientData['records'] as List<dynamic>? ?? const [])
          .map((r) => Map<String, dynamic>.from(r as Map))
          .toList(),
      diaryEntries: (patientData['diaryEntries'] as List<dynamic>? ?? const [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList(),
    );
  }
}
/// A locally recorded consent/audit entry for a share bundle produced on this
/// device. Status: 'queued' (created, not yet handed over), 'delivered'
/// (recorded as handed over by the user), or 'revoked' (withdrawn by user).
class ShareConsent {
  final EntityId id;
  final DateTime createdAt;
  final ShareDestination destination;
  final String purpose;
  final MyHealthShareBundle bundle;

  /// Snapshot of the exact JSON [MyHealthShareBundle.encodePayload] output.
  final String payload;
  final String status;

  const ShareConsent({
    required this.id,
    required this.createdAt,
    required this.destination,
    required this.purpose,
    required this.bundle,
    required this.payload,
    this.status = 'queued',
  });

  Map<String, dynamic> toJson() => {
        'id': id.value,
        'createdAt': createdAt.toUtc().toIso8601String(),
        'destination': destination.toJson(),
        'purpose': purpose,
        'status': status,
        'bundle': bundle.toJson(),
      };

  factory ShareConsent.fromJson(Map<String, dynamic> json) {
    final bundle = MyHealthShareBundle.fromJson(
      Map<String, dynamic>.from(json['bundle'] as Map),
    );
    return ShareConsent(
      id: EntityId(json['id'] as String),
      createdAt: DateTime.parse(json['createdAt'] as String).toUtc(),
      destination: ShareDestination.fromJson(
        Map<String, dynamic>.from(json['destination'] as Map),
      ),
      purpose: json['purpose'] as String,
      bundle: bundle,
      payload: json['payload'] as String? ?? bundle.encodePayload(),
      status: json['status'] as String? ?? 'queued',
    );
  }
}