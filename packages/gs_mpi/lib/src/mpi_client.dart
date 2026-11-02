import 'entity_id.dart';
import 'mpi_identity.dart';
import 'result.dart';

abstract class MpiClient {
  Future<Result<MpiPatientIdentity?, String>> getByKey(EntityId key);
  Future<Result<void, String>> registerIdentity(MpiPatientIdentity identity);
}

abstract class MpiShortCodeResolver {
  Future<Result<List<MpiPatientIdentity>, String>> findByShortCode(
      String shortCode);
}

abstract class MpiFacilityLinker {
  Future<Result<MpiPatientIdentity, String>> linkFacilityIdentifier({
    required EntityId universalPersonKey,
    required String facilityId,
    required String localIdentifier,
  });
}

/// In-memory implementation of MPI client for testing and offline local exchange.
class MockMpiClient
    implements MpiClient, MpiShortCodeResolver, MpiFacilityLinker {
  final Map<String, MpiPatientIdentity> _store = {};

  @override
  Future<Result<MpiPatientIdentity?, String>> getByKey(EntityId key) async {
    return Success(_store[key.toString()]);
  }

  @override
  Future<Result<void, String>> registerIdentity(
      MpiPatientIdentity identity) async {
    _store[identity.universalPersonKey.toString()] = identity;
    return const Success(null);
  }

  @override
  Future<Result<List<MpiPatientIdentity>, String>> findByShortCode(
      String shortCode) async {
    final clean = shortCode.trim().toUpperCase();
    final matches = _store.values
        .where((id) =>
            MpiIdentityFormat.shortCode(id.universalPersonKey).contains(clean) ||
            id.universalPersonKey.toString().toUpperCase().contains(clean))
        .toList();
    return Success(matches);
  }

  @override
  Future<Result<MpiPatientIdentity, String>> linkFacilityIdentifier({
    required EntityId universalPersonKey,
    required String facilityId,
    required String localIdentifier,
  }) async {
    final existing = _store[universalPersonKey.toString()];
    if (existing == null) {
      return const Failure('Identity not found');
    }
    final updatedMap =
        Map<String, String>.from(existing.localFacilityIdentifiers);
    updatedMap[facilityId] = localIdentifier;
    final updated = MpiPatientIdentity(
      universalPersonKey: existing.universalPersonKey,
      nationalId: existing.nationalId,
      givenName: existing.givenName,
      familyName: existing.familyName,
      dateOfBirth: existing.dateOfBirth,
      gender: existing.gender,
      phoneNumber: existing.phoneNumber,
      isTemporaryOffline: existing.isTemporaryOffline,
      localFacilityIdentifiers: updatedMap,
    );
    _store[universalPersonKey.toString()] = updated;
    return Success(updated);
  }
}

