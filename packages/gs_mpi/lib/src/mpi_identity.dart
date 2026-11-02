import 'dart:convert';
import 'entity_id.dart';
import 'provenance.dart';

/// Authoritative or provisional Master Patient Index (MPI) identity record.
class MpiPatientIdentity {
  final EntityId universalPersonKey;
  final String? nationalId;
  final String givenName;
  final String familyName;
  final DateTime? dateOfBirth;
  final String gender;
  final String? phoneNumber;
  final bool isTemporaryOffline;
  final Map<String, String> localFacilityIdentifiers;

  const MpiPatientIdentity({
    required this.universalPersonKey,
    this.nationalId,
    required this.givenName,
    required this.familyName,
    this.dateOfBirth,
    required this.gender,
    this.phoneNumber,
    this.isTemporaryOffline = false,
    this.localFacilityIdentifiers = const {},
  });

  String get fullName => '$givenName $familyName'.trim();

  Map<String, dynamic> toJson() => {
        'universalPersonKey': universalPersonKey.toString(),
        if (nationalId != null) 'nationalId': nationalId,
        'givenName': givenName,
        'familyName': familyName,
        if (dateOfBirth != null) 'dateOfBirth': dateOfBirth!.toIso8601String(),
        'gender': gender,
        if (phoneNumber != null) 'phoneNumber': phoneNumber,
        'isTemporaryOffline': isTemporaryOffline,
        'localFacilityIdentifiers': localFacilityIdentifiers,
      };

  factory MpiPatientIdentity.fromJson(Map<String, dynamic> json) =>
      MpiPatientIdentity(
        universalPersonKey: EntityId(
          json['universalPersonKey'] as String? ?? json['id'] as String? ?? '',
        ),
        nationalId: json['nationalId'] as String?,
        givenName: json['givenName'] as String? ?? '',
        familyName: json['familyName'] as String? ?? '',
        dateOfBirth: json['dateOfBirth'] != null
            ? DateTime.tryParse(json['dateOfBirth'].toString())
            : null,
        gender: json['gender'] as String? ?? 'unknown',
        phoneNumber: json['phoneNumber'] as String?,
        isTemporaryOffline: json['isTemporaryOffline'] as bool? ?? false,
        localFacilityIdentifiers:
            (json['localFacilityIdentifiers'] as Map?)?.map(
                  (k, v) => MapEntry(k.toString(), v.toString()),
                ) ??
                const {},
      );
}

/// Emergency medical summary carried by an MPI card.
class MpiEmergencySummary {
  final String? bloodGroup;
  final String? allergies;
  final String? emergencyContact;
  final String? emergencyContactPhone;

  const MpiEmergencySummary({
    this.bloodGroup,
    this.allergies,
    this.emergencyContact,
    this.emergencyContactPhone,
  });

  bool get isEmpty =>
      (bloodGroup == null || bloodGroup!.isEmpty) &&
      (allergies == null || allergies!.isEmpty) &&
      (emergencyContact == null || emergencyContact!.isEmpty) &&
      (emergencyContactPhone == null || emergencyContactPhone!.isEmpty);

  String get bloodGroupDisplay =>
      (bloodGroup != null && bloodGroup!.isNotEmpty) ? bloodGroup! : 'Unknown';

  Map<String, dynamic> toJson() => {
        if (bloodGroup != null) 'bloodGroup': bloodGroup,
        if (allergies != null) 'allergies': allergies,
        if (emergencyContact != null) 'emergencyContact': emergencyContact,
        if (emergencyContactPhone != null)
          'emergencyContactPhone': emergencyContactPhone,
      };

  factory MpiEmergencySummary.fromJson(Map<String, dynamic> json) =>
      MpiEmergencySummary(
        bloodGroup: json['bloodGroup'] as String?,
        allergies: json['allergies'] as String?,
        emergencyContact: json['emergencyContact'] as String?,
        emergencyContactPhone: json['emergencyContactPhone'] as String?,
      );
}

/// Scannable QR code exchange payload containing verified or provisional MPI identity.
class MpiIdentityQrPayload {
  final EntityId universalPersonKey;
  final DateTime issuedAt;
  final String sourceApp;
  final bool isProvisional;
  final String? displayName;
  final MpiEmergencySummary? emergency;

  const MpiIdentityQrPayload({
    required this.universalPersonKey,
    required this.issuedAt,
    this.sourceApp = 'myHealth',
    this.isProvisional = true,
    this.displayName,
    this.emergency,
  });

  static MpiIdentityQrPayload fromIdentity(
    MpiPatientIdentity identity, {
    required DateTime issuedAt,
    String? displayName,
    MpiEmergencySummary? emergency,
  }) =>
      MpiIdentityQrPayload(
        universalPersonKey: identity.universalPersonKey,
        issuedAt: issuedAt,
        isProvisional: identity.isTemporaryOffline,
        displayName: displayName ?? identity.fullName,
        emergency: emergency,
      );

  String encodeQr() => jsonEncode({
        'v': 1,
        'type': 'gs-mpi-identity',
        'upk': universalPersonKey.toString(),
        'issuedAt': issuedAt.toIso8601String(),
        'source': sourceApp,
        'provisional': isProvisional,
        if (displayName != null) 'name': displayName,
        if (emergency != null) 'emergency': emergency!.toJson(),
      });

  static MpiIdentityQrPayload? tryDecode(String raw) {
    try {
      final trimmed = raw.trim();
      if (!trimmed.startsWith('{') || !trimmed.endsWith('}')) return null;
      final map = jsonDecode(trimmed) as Map<String, dynamic>;
      if (map['type'] != 'gs-mpi-identity' && map['upk'] == null) return null;
      return MpiIdentityQrPayload(
        universalPersonKey: EntityId(map['upk']?.toString() ?? ''),
        issuedAt: DateTime.tryParse(map['issuedAt']?.toString() ?? '') ??
            DateTime.now().toUtc(),
        sourceApp: map['source'] as String? ?? 'myHealth',
        isProvisional: map['provisional'] as bool? ?? true,
        displayName: map['name'] as String?,
        emergency: map['emergency'] != null
            ? MpiEmergencySummary.fromJson(
                Map<String, dynamic>.from(map['emergency'] as Map),
              )
            : null,
      );
    } catch (_) {
      return null;
    }
  }
}

/// Helper for rendering human-readable short codes for MPI identifiers.
class MpiIdentityFormat {
  static String shortCode(EntityId key) {
    final clean = key.value.replaceAll('-', '').toUpperCase();
    if (clean.length < 12) return key.value;
    return '${clean.substring(0, 4)}-${clean.substring(4, 7)}-${clean.substring(7, 10)}-${clean.substring(10, 13)}';
  }
}

/// Delivery package for claiming a verified community screening record.
class ScreeningDeliveryPackage {
  final EntityId eventId;
  final EntityId programmeId;
  final EntityId participantKey;
  final EntityId facilityId;
  final DateTime eventDate;
  final List<Map<String, dynamic>> observations;
  final Map<String, dynamic> outcome;
  final ProvenanceMetadata provenance;
  final String claimCode;
  final String? packageId;

  const ScreeningDeliveryPackage({
    required this.eventId,
    required this.programmeId,
    required this.participantKey,
    required this.facilityId,
    required this.eventDate,
    required this.observations,
    required this.outcome,
    required this.provenance,
    required this.claimCode,
    this.packageId,
  });
}
