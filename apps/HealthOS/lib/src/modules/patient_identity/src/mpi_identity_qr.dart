import 'dart:convert';

import 'package:health_centre_app/gs_domain_common.dart';

import 'mpi_identity.dart';
import 'mpi_identity_format.dart';

/// Versioned contract name for MPI identity QR payloads.
///
/// The same document is produced by any ecosystem surface (myHealth patient
/// card, ClinicOS patient search, screening tablet) and consumed by any other,
/// so a single scanned code resolves to one universal person key across
/// products. Business semantics are independent of transport: the document may
/// be delivered by QR, NFC, BLE, a signed file or an API.
const String mpiIdentityQrContractV1 = 'gs-mpi-identity/v1';

/// Patient-asserted emergency subset that may optionally accompany an identity
/// payload so a responder can act before records are reachable.
///
/// This block is only ever present when the patient has explicitly enabled
/// emergency details in their identity QR. It is patient-asserted, not
/// facility-verified.
class MpiEmergencySummary {
  static const String fieldBloodGroup = 'bloodGroup';
  static const String fieldAllergies = 'allergies';
  static const String fieldEmergencyContact = 'emergencyContact';
  static const String fieldCriticalMedication = 'criticalMedication';

  final String? bloodGroup;
  final String? allergies;
  final String? emergencyContact;
  final String? criticalMedication;

  const MpiEmergencySummary({
    this.bloodGroup,
    this.allergies,
    this.emergencyContact,
    this.criticalMedication,
  });

  bool get isEmpty =>
      _blank(bloodGroup) &&
      _blank(allergies) &&
      _blank(emergencyContact) &&
      _blank(criticalMedication);

  bool get isNotEmpty => !isEmpty;

  static bool _blank(String? value) => value == null || value.trim().isEmpty;

  String get bloodGroupDisplay =>
      _blank(bloodGroup) ? 'Unknown' : bloodGroup!.trim();

  Map<String, dynamic> toJson() => {
        if (!_blank(bloodGroup)) fieldBloodGroup: bloodGroup,
        if (!_blank(allergies)) fieldAllergies: allergies,
        if (!_blank(emergencyContact)) fieldEmergencyContact: emergencyContact,
        if (!_blank(criticalMedication))
          fieldCriticalMedication: criticalMedication,
      };

  factory MpiEmergencySummary.fromJson(Map<String, dynamic> json) {
    return MpiEmergencySummary(
      bloodGroup: json[fieldBloodGroup] as String?,
      allergies: json[fieldAllergies] as String?,
      emergencyContact: json[fieldEmergencyContact] as String?,
      criticalMedication: json[fieldCriticalMedication] as String?,
    );
  }
}

/// A scannable MPI identity document.
///
/// Carries the authoritative [universalPersonKey] plus the derived
/// [shortCode] for visual corroboration, and an optional [emergency] subset.
class MpiIdentityQrPayload {
  static const String contractName = mpiIdentityQrContractV1;
  static const int currentVersion = 1;

  final EntityId universalPersonKey;
  final String shortCode;
  final DateTime issuedAt;

  /// Application that produced the code (e.g. `myHealth`, `ClinicOS`).
  final String sourceApp;

  /// True while the key is still a provisional offline key awaiting
  /// authoritative MPI registration at a participating facility.
  final bool isProvisional;

  /// Display name included only when the producing surface chooses to disclose
  /// it (least-data default is to omit it).
  final String? displayName;

  final MpiEmergencySummary? emergency;

  const MpiIdentityQrPayload({
    required this.universalPersonKey,
    required this.issuedAt,
    this.shortCode = '',
    this.sourceApp = 'myHealth',
    this.isProvisional = true,
    this.displayName,
    this.emergency,
  });

  /// Short code for this payload, derived from the universal person key when
  /// not supplied.
  String get resolvedShortCode => shortCode.trim().isEmpty
      ? MpiIdentityFormat.shortCode(universalPersonKey)
      : shortCode;

  /// Whether an emergency subset is attached and non-empty.
  bool get hasEmergency => emergency?.isNotEmpty ?? false;

  Map<String, dynamic> toJson() => {
        'contract': contractName,
        'version': currentVersion,
        'universalPersonKey': universalPersonKey.value,
        'shortCode': resolvedShortCode,
        'issuedAt': issuedAt.toUtc().toIso8601String(),
        'sourceApp': sourceApp,
        'isProvisional': isProvisional,
        if (displayName != null && displayName!.trim().isNotEmpty)
          'displayName': displayName,
        if (hasEmergency) 'emergency': emergency!.toJson(),
      };

  /// Compact encoding used for QR transport (no indentation).
  String encode() => jsonEncode(toJson());

  /// Whether [raw] looks like an MPI identity QR document.
  ///
  /// Scanners use this to route a scanned string to the right handler before
  /// attempting a full decode.
  static bool looksLike(String raw) {
    final trimmed = raw.trim();
    return trimmed.contains('"contract"') &&
        trimmed.contains(mpiIdentityQrContractV1);
  }

  /// Attempts to decode a scanned identity document.
  ///
  /// Returns null when [raw] is not a valid identity payload; callers keep the
  /// raw text for auditing.
  static MpiIdentityQrPayload? tryDecode(String raw) {
    if (!looksLike(raw)) return null;
    try {
      final json = jsonDecode(raw.trim());
      if (json is! Map) return null;
      return MpiIdentityQrPayload.fromJson(Map<String, dynamic>.from(json));
    } catch (_) {
      return null;
    }
  }

  factory MpiIdentityQrPayload.fromJson(Map<String, dynamic> json) {
    final key = json['universalPersonKey'] as String?;
    if (key == null || key.trim().isEmpty) {
      throw const FormatException('MPI identity payload is missing a key.');
    }
    return MpiIdentityQrPayload(
      universalPersonKey: EntityId(key),
      shortCode: json['shortCode'] as String? ?? '',
      issuedAt: DateTime.tryParse(json['issuedAt'] as String? ?? '')?.toUtc() ??
          DateTime.now().toUtc(),
      sourceApp: json['sourceApp'] as String? ?? 'unknown',
      isProvisional: json['isProvisional'] as bool? ?? false,
      displayName: json['displayName'] as String?,
      emergency: json['emergency'] is Map
          ? MpiEmergencySummary.fromJson(
              Map<String, dynamic>.from(json['emergency'] as Map),
            )
          : null,
    );
  }

  /// Builds an identity payload directly from an MPI identity record.
  factory MpiIdentityQrPayload.fromIdentity(
    MpiPatientIdentity identity, {
    String sourceApp = 'myHealth',
    DateTime? issuedAt,
    String? displayName,
    MpiEmergencySummary? emergency,
  }) {
    return MpiIdentityQrPayload(
      universalPersonKey: identity.universalPersonKey,
      shortCode: identity.shortCode,
      issuedAt: issuedAt ?? DateTime.now().toUtc(),
      sourceApp: sourceApp,
      isProvisional: identity.isTemporaryOffline,
      displayName: displayName,
      emergency: emergency,
    );
  }
}
