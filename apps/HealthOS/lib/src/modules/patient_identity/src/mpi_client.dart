import 'package:health_centre_app/gs_domain_common.dart';
import 'mpi_identity.dart';

export 'mpi_match.dart'
    show MpiCandidateMatcher, MpiMatchCandidate, MpiMatchStrength;

/// Contract for querying and managing patient identities across the Master Patient Index.
abstract interface class MpiClient {
  /// Match candidates against demographics or IDs.
  Future<Result<List<MpiPatientIdentity>, String>> searchOrMatch({
    String? nationalId,
    String? name,
    String? phoneNumber,
    DateTime? dateOfBirth,
  });

  /// Retrieve identity by universal person key.
  Future<Result<MpiPatientIdentity?, String>> getByKey(
    EntityId universalPersonKey,
  );

  /// Register or link a patient identity.
  Future<Result<MpiPatientIdentity, String>> registerIdentity(
    MpiPatientIdentity identity,
  );

  /// Create a temporary offline identifier when disconnected from central MPI.
  MpiPatientIdentity createTemporaryOfflineIdentity({
    required String givenName,
    required String familyName,
    required String gender,
    String? phoneNumber,
    DateTime? dateOfBirth,
    String? nationalId,
  });
}

/// Optional MPI capability: corroborating a displayed short code against
/// registered identities.
///
/// Short codes are non-reversible display codes, so this capability is used to
/// *confirm* an identity a user has already been shown, never to identify a
/// person on its own. Declared separately from [MpiClient] so existing
/// implementations keep compiling.
abstract interface class MpiShortCodeResolver {
  /// Finds registered identities whose derived short code matches [shortCode].
  Future<Result<List<MpiPatientIdentity>, String>> findByShortCode(
    String shortCode,
  );
}

/// Optional MPI capability: recording a facility-local identifier (folder
/// number, OPD number) against a universal person key once a facility has
/// accepted the patient.
abstract interface class MpiFacilityLinker {
  /// Links a facility-local identifier to a registered identity.
  Future<Result<MpiPatientIdentity, String>> linkFacilityIdentifier({
    required EntityId universalPersonKey,
    required String facilityId,
    required String localIdentifier,
  });
}
