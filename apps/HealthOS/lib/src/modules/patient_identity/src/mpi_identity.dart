import 'package:health_centre_app/gs_domain_common.dart';

import 'identity_provenance.dart';
import 'mpi_identity_format.dart';

/// Person identity model registered in the Master Patient Index (MPI).
class MpiPatientIdentity {
  final EntityId universalPersonKey;
  final String? nationalId;
  final String givenName;
  final String familyName;
  final DateTime? dateOfBirth;
  final String gender; // 'male', 'female', 'other', 'unknown'
  final String? phoneNumber;
  final bool isTemporaryOffline;
  final IdentityProvenance provenance;
  final Map<String, String>
  localFacilityIdentifiers; // facilityId -> localFolderNumber

  const MpiPatientIdentity({
    required this.universalPersonKey,
    this.nationalId,
    required this.givenName,
    required this.familyName,
    this.dateOfBirth,
    required this.gender,
    this.phoneNumber,
    this.isTemporaryOffline = false,
    this.provenance = const IdentityProvenance(),
    this.localFacilityIdentifiers = const {},
  });

  String get fullName => '$givenName $familyName'.trim();

  /// Deterministic, non-reversible display code for this person
  /// (e.g. `UUID-84A-92F-11C`).
  ///
  /// Use it to read an identifier aloud or confirm it visually. Never use a
  /// short code to resolve a patient; the full [universalPersonKey] is
  /// authoritative.
  String get shortCode => MpiIdentityFormat.shortCode(universalPersonKey);

  /// Masked variant of [shortCode] for shoulder-surfing safety.
  String get maskedShortCode => MpiIdentityFormat.maskShortCode(shortCode);

  /// Whether [candidate] corroborates this identity's short code.
  bool matchesShortCode(String candidate) {
    final normalised = MpiIdentityFormat.normaliseShortCode(candidate);
    return normalised != null && normalised == shortCode;
  }

  MpiPatientIdentity copyWith({
    EntityId? universalPersonKey,
    String? nationalId,
    String? givenName,
    String? familyName,
    DateTime? dateOfBirth,
    String? gender,
    String? phoneNumber,
    bool? isTemporaryOffline,
    IdentityProvenance? provenance,
    Map<String, String>? localFacilityIdentifiers,
  }) {
    return MpiPatientIdentity(
      universalPersonKey: universalPersonKey ?? this.universalPersonKey,
      nationalId: nationalId ?? this.nationalId,
      givenName: givenName ?? this.givenName,
      familyName: familyName ?? this.familyName,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      gender: gender ?? this.gender,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      isTemporaryOffline: isTemporaryOffline ?? this.isTemporaryOffline,
      provenance: provenance ?? this.provenance,
      localFacilityIdentifiers:
          localFacilityIdentifiers ?? this.localFacilityIdentifiers,
    );
  }

  Map<String, dynamic> toJson() => {
    'universalPersonKey': universalPersonKey.value,
    if (nationalId != null) 'nationalId': nationalId,
    'givenName': givenName,
    'familyName': familyName,
    if (dateOfBirth != null)
      'dateOfBirth': dateOfBirth!.toUtc().toIso8601String(),
    'gender': gender,
    if (phoneNumber != null) 'phoneNumber': phoneNumber,
    'isTemporaryOffline': isTemporaryOffline,
    'provenance': provenance.toJson(),
    'localFacilityIdentifiers': localFacilityIdentifiers,
  };

  factory MpiPatientIdentity.fromJson(Map<String, dynamic> json) {
    return MpiPatientIdentity(
      universalPersonKey: EntityId(json['universalPersonKey'] as String),
      nationalId: json['nationalId'] as String?,
      givenName: json['givenName'] as String,
      familyName: json['familyName'] as String,
      dateOfBirth: json['dateOfBirth'] != null
          ? DateTime.parse(json['dateOfBirth'] as String).toUtc()
          : null,
      gender: json['gender'] as String? ?? 'unknown',
      phoneNumber: json['phoneNumber'] as String?,
      isTemporaryOffline: json['isTemporaryOffline'] as bool? ?? false,
      provenance: json['provenance'] is Map
          ? IdentityProvenance.fromJson(
              Map<String, dynamic>.from(json['provenance'] as Map),
            )
          : const IdentityProvenance(),
      localFacilityIdentifiers: Map<String, String>.from(
        json['localFacilityIdentifiers'] as Map? ?? {},
      ),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MpiPatientIdentity &&
          runtimeType == other.runtimeType &&
          universalPersonKey == other.universalPersonKey;

  @override
  int get hashCode => universalPersonKey.hashCode;
}
