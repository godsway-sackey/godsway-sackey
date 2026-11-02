import 'package:health_centre_app/gs_domain_common.dart';
import 'identity_provenance.dart';
import 'mpi_client.dart';
import 'mpi_identity.dart';
import 'mpi_identity_format.dart';
import 'mpi_match.dart';

/// In-memory and offline-first MPI implementation for testing and isolated frontline deployments.
class MockMpiClient
    implements
        MpiClient,
        MpiShortCodeResolver,
        MpiFacilityLinker,
        MpiCandidateMatcher {
  final Map<EntityId, MpiPatientIdentity> _registry = {};

  MockMpiClient([List<MpiPatientIdentity>? initial]) {
    if (initial != null) {
      for (final p in initial) {
        _registry[p.universalPersonKey] = p;
      }
    }
  }

  @override
  Future<Result<List<MpiPatientIdentity>, String>> searchOrMatch({
    String? nationalId,
    String? name,
    String? phoneNumber,
    DateTime? dateOfBirth,
  }) async {
    final candidates = buildMpiMatchCandidates(
      _registry.values,
      nationalId: nationalId,
      name: name,
      phoneNumber: phoneNumber,
      dateOfBirth: dateOfBirth,
    );
    return Success(candidates.map((candidate) => candidate.identity).toList());
  }

  @override
  Future<Result<List<MpiMatchCandidate>, String>> matchCandidates({
    String? nationalId,
    String? name,
    String? phoneNumber,
    DateTime? dateOfBirth,
  }) async {
    return Success(
      buildMpiMatchCandidates(
        _registry.values,
        nationalId: nationalId,
        name: name,
        phoneNumber: phoneNumber,
        dateOfBirth: dateOfBirth,
      ),
    );
  }

  @override
  Future<Result<MpiPatientIdentity?, String>> getByKey(
    EntityId universalPersonKey,
  ) async {
    return Success(_registry[universalPersonKey]);
  }

  @override
  Future<Result<MpiPatientIdentity, String>> registerIdentity(
    MpiPatientIdentity identity,
  ) async {
    final duplicateNationalId = _registry.values.where(
      (existing) =>
          existing.universalPersonKey != identity.universalPersonKey &&
          _sameIdentifier(existing.nationalId, identity.nationalId),
    );
    if (duplicateNationalId.isNotEmpty) {
      return const Failure(
        'A different identity already has this national ID. Review and reconcile; identities are never merged automatically.',
      );
    }
    _registry[identity.universalPersonKey] = identity;
    return Success(identity);
  }

  @override
  Future<Result<List<MpiPatientIdentity>, String>> findByShortCode(
    String shortCode,
  ) async {
    final normalised = MpiIdentityFormat.normaliseShortCode(shortCode);
    if (normalised == null) {
      return const Failure(
        'That is not a valid MPI short code. Full keys are carried by the identity QR code.',
      );
    }

    final matches = _registry.values
        .where((person) => person.matchesShortCode(normalised))
        .toList();
    return Success(matches);
  }

  @override
  Future<Result<MpiPatientIdentity, String>> linkFacilityIdentifier({
    required EntityId universalPersonKey,
    required String facilityId,
    required String localIdentifier,
  }) async {
    final existing = _registry[universalPersonKey];
    if (existing == null) {
      return const Failure('Unknown universal person key in the local MPI.');
    }
    if (facilityId.trim().isEmpty || localIdentifier.trim().isEmpty) {
      return const Failure('A facility and local identifier are required.');
    }
    final folderAlreadyLinked = _registry.values.any(
      (person) =>
          person.universalPersonKey != universalPersonKey &&
          person.localFacilityIdentifiers[facilityId.trim()] ==
              localIdentifier.trim(),
    );
    if (folderAlreadyLinked) {
      return const Failure(
        'That local identifier is already linked to another identity. Review and reconcile before changing any record.',
      );
    }

    final linked = existing.copyWith(
      localFacilityIdentifiers: {
        ...existing.localFacilityIdentifiers,
        facilityId.trim(): localIdentifier.trim(),
      },
    );
    _registry[universalPersonKey] = linked;
    return Success(linked);
  }

  /// All identities currently held in this local registry (insertion order).
  List<MpiPatientIdentity> get allIdentities =>
      List.unmodifiable(_registry.values);

  /// Number of identities held locally.
  int get identityCount => _registry.length;

  @override
  MpiPatientIdentity createTemporaryOfflineIdentity({
    required String givenName,
    required String familyName,
    required String gender,
    String? phoneNumber,
    DateTime? dateOfBirth,
    String? nationalId,
  }) {
    final tempKey = EntityId.generate('OFFLINE-PERSON');
    final identity = MpiPatientIdentity(
      universalPersonKey: tempKey,
      nationalId: nationalId,
      givenName: givenName,
      familyName: familyName,
      gender: gender,
      phoneNumber: phoneNumber,
      dateOfBirth: dateOfBirth,
      isTemporaryOffline: true,
      provenance: const IdentityProvenance(
        source: IdentitySource.offlineRegistration,
        verificationStatus: IdentityVerificationStatus.locallyRecorded,
      ),
    );
    _registry[tempKey] = identity;
    return identity;
  }

  bool _sameIdentifier(String? left, String? right) {
    final normalisedLeft = left?.trim().toUpperCase();
    final normalisedRight = right?.trim().toUpperCase();
    return normalisedLeft != null &&
        normalisedLeft.isNotEmpty &&
        normalisedLeft == normalisedRight;
  }
}
