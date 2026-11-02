import 'package:health_centre_app/gs_domain_common.dart';
import 'identity_provenance.dart';
import 'mpi_identity.dart';

/// Clean contract for connecting to an authorised external Master Patient Index
/// (e.g. National GHS MPI, NITA, or NHIA registry).
///
/// Implemented by network adapters when authorized institutional credentials
/// and verified endpoints are provisioned. Local facility operations proceed
/// normally with internal identity management when no external adapter is configured
/// or during offline frontline care.
abstract interface class ExternalMpiAdapter {
  /// Name or authority identifier of the external system (e.g. 'GHS-Central-MPI', 'NHIA-Card-Registry').
  String get systemName;

  /// Whether the external MPI adapter has verified connectivity and active credentials.
  bool get isConfigured;

  /// Queries the external authority by National ID (e.g. Ghana Card / NHIS PIN).
  ///
  /// Returns [MpiPatientIdentity] with [IdentityVerificationStatus.externalMpiVerified]
  /// only upon authentic remote response. Never synthesize or fabricate external verification.
  Future<Result<MpiPatientIdentity?, String>> lookupByNationalId(String nationalId);

  /// Submits a locally recorded patient identity for external MPI accreditation and linkage.
  Future<Result<IdentityProvenance, String>> submitForVerification(MpiPatientIdentity identity);
}

/// Standalone adapter representing an unconfigured or disconnected external MPI.
///
/// Used during development, synthetic testing, or when an external endpoint
/// is pending institutional authorization. Clearly attributes identity provenance
/// as local/unverified rather than falsely failing or claiming live connection.
class DisconnectedExternalMpiAdapter implements ExternalMpiAdapter {
  final String _unavailabilityReason;

  const DisconnectedExternalMpiAdapter({
    String unavailabilityReason = 'External MPI endpoint not provisioned; operating with internal identity governance.',
  }) : _unavailabilityReason = unavailabilityReason;

  @override
  String get systemName => 'Disconnected-External-MPI';

  @override
  bool get isConfigured => false;

  @override
  Future<Result<MpiPatientIdentity?, String>> lookupByNationalId(String nationalId) async {
    return Failure('External MPI unavailable: $_unavailabilityReason');
  }

  @override
  Future<Result<IdentityProvenance, String>> submitForVerification(MpiPatientIdentity identity) async {
    return Failure('External MPI unavailable: $_unavailabilityReason');
  }
}

