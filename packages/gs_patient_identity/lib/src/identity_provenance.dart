/// How an identity record entered HealthOS. This records provenance; it does
/// not itself establish that an external MPI has verified the person.
enum IdentitySource {
  unknown,
  localRegistration,
  offlineRegistration,
  paperRecordTranscription,
  authorisedExternalMpi,
}

/// The assurance level of an identity record.
///
/// Only an authorised external MPI adapter may set [externalMpiVerified]. A
/// local demographic match is never enough to promote an identity to this
/// state.
enum IdentityVerificationStatus {
  unverified,
  locallyRecorded,
  facilityCorroborated,
  externalMpiVerified,
}

class IdentityProvenance {
  final IdentitySource source;
  final IdentityVerificationStatus verificationStatus;
  final String? sourceReference;
  final DateTime? verifiedAt;

  const IdentityProvenance({
    this.source = IdentitySource.unknown,
    this.verificationStatus = IdentityVerificationStatus.unverified,
    this.sourceReference,
    this.verifiedAt,
  });

  bool get isExternallyVerified =>
      verificationStatus == IdentityVerificationStatus.externalMpiVerified;

  IdentityProvenance copyWith({
    IdentitySource? source,
    IdentityVerificationStatus? verificationStatus,
    String? sourceReference,
    DateTime? verifiedAt,
  }) {
    return IdentityProvenance(
      source: source ?? this.source,
      verificationStatus: verificationStatus ?? this.verificationStatus,
      sourceReference: sourceReference ?? this.sourceReference,
      verifiedAt: verifiedAt ?? this.verifiedAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'source': source.name,
    'verificationStatus': verificationStatus.name,
    if (sourceReference != null) 'sourceReference': sourceReference,
    if (verifiedAt != null) 'verifiedAt': verifiedAt!.toUtc().toIso8601String(),
  };

  factory IdentityProvenance.fromJson(Map<String, dynamic> json) {
    return IdentityProvenance(
      source: IdentitySource.values.byNameOr(
        json['source'] as String?,
        IdentitySource.unknown,
      ),
      verificationStatus: IdentityVerificationStatus.values.byNameOr(
        json['verificationStatus'] as String?,
        IdentityVerificationStatus.unverified,
      ),
      sourceReference: json['sourceReference'] as String?,
      verifiedAt: json['verifiedAt'] == null
          ? null
          : DateTime.tryParse(json['verifiedAt'] as String)?.toUtc(),
    );
  }
}

extension on Iterable<IdentitySource> {
  IdentitySource byNameOr(String? value, IdentitySource fallback) {
    if (value == null) return fallback;
    for (final item in this) {
      if (item.name == value) return item;
    }
    return fallback;
  }
}

extension on Iterable<IdentityVerificationStatus> {
  IdentityVerificationStatus byNameOr(
    String? value,
    IdentityVerificationStatus fallback,
  ) {
    if (value == null) return fallback;
    for (final item in this) {
      if (item.name == value) return item;
    }
    return fallback;
  }
}
