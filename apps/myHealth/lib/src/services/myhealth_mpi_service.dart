import 'package:gs_mpi/gs_mpi.dart';

import '../models/myhealth_family.dart';
import '../models/patient_profile.dart';
import 'myhealth_local_store.dart';

/// Bridges this device's master patient profile to the Master Patient Index
/// (MPI).
///
/// myHealth never embeds institutional credentials and never writes to a site
/// database. While the patient has not yet been registered by a participating
/// facility, the app keeps an **offline-provisional** MPI identity derived from
/// the device-issued profile key. Once a facility binds the person to an
/// authoritative universal person key, that key replaces the provisional one
/// everywhere the app presents the patient.
class MyHealthMpiService {
  final MyHealthLocalStore _store;
  final MpiClient _client;

  MyHealthMpiService({
    required MyHealthLocalStore store,
    MpiClient? client,
  })  : _store = store,
        _client = client ?? MockMpiClient();

  MpiClient get client => _client;

  /// Authoritative MPI key for [profile].
  ///
  /// A facility binding wins; otherwise the device-issued profile key is used
  /// as a provisional MPI key.
  EntityId universalPersonKeyFor(PatientProfile profile) =>
      profile.boundUniversalPersonKey ?? profile.profileUuid;

  /// Deterministic display code for [profile] (e.g. `UUID-84A-92F-11C`).
  String shortCodeFor(PatientProfile profile) =>
      MpiIdentityFormat.shortCode(universalPersonKeyFor(profile));

  /// Whether [profile] is still awaiting authoritative MPI registration.
  bool isProvisional(PatientProfile profile) =>
      profile.boundUniversalPersonKey == null;

  /// Identity previously registered on this device, if any (offline snapshot).
  MpiPatientIdentity? cachedIdentity() => _store.loadMostRecentMpiIdentity();

  /// Registers or refreshes the local MPI identity for [profile].
  ///
  /// Safe to call on every app start: registration is an upsert keyed by the
  /// universal person key.
  Future<MpiPatientIdentity> ensureIdentity(PatientProfile profile) async {
    final key = universalPersonKeyFor(profile);
    final profileIsProvisional = isProvisional(profile);

    final existing = await _client.getByKey(key);
    final current = existing.isSuccess ? existing.valueOrNull : null;

    final identity = MpiPatientIdentity(
      universalPersonKey: key,
      nationalId: current?.nationalId,
      givenName: profile.givenName,
      familyName: profile.familyName,
      dateOfBirth: profile.dateOfBirth,
      gender: _mpiGender(profile.gender),
      phoneNumber: profile.phoneNumber,
      // A bound key is authoritative MPI registration; an unbound key is
      // provisional until a facility registers the person.
      isTemporaryOffline: profileIsProvisional,
      localFacilityIdentifiers: current?.localFacilityIdentifiers ?? const {},
    );

    await _client.registerIdentity(identity);
    _store.saveMpiIdentity(identity);
    return identity;
  }

  /// Registers a dependant's sub-key as an MPI identity this device vouches for.
  ///
  /// The dependant's key stays provisional so the dependant can later own it.
  Future<MpiPatientIdentity> registerDependant(
    MyHealthDependant dependant,
  ) async {
    final identity = MpiPatientIdentity(
      universalPersonKey: dependant.subUniversalPersonKey,
      givenName: dependant.givenName,
      familyName: dependant.familyName,
      dateOfBirth: dependant.dateOfBirth,
      gender: _mpiGender(dependant.gender),
      isTemporaryOffline: true,
    );
    await _client.registerIdentity(identity);
    _store.saveMpiIdentity(identity);
    return identity;
  }

  static String _mpiGender(String gender) => switch (gender.toLowerCase()) {
        'male' => 'male',
        'female' => 'female',
        'other' => 'other',
        _ => 'unknown',
      };

  /// Builds the scannable MPI identity document carried by the patient card.
  Future<MpiIdentityQrPayload> buildIdentityQrFor({
    required PatientProfile profile,
    required MpiEmergencySummary? emergency,
    bool includeDisplayName = false,
  }) async {
    final identity = await ensureIdentity(profile);
    return MpiIdentityQrPayload.fromIdentity(
      identity,
      issuedAt: DateTime.now().toUtc(),
      displayName: includeDisplayName ? profile.fullName : null,
      emergency: emergency,
    );
  }

  /// Builds a scannable identity document for a linked dependant.
  MpiIdentityQrPayload buildIdentityQrForDependant({
    required MyHealthDependant dependant,
    required MpiEmergencySummary? emergency,
    bool includeDisplayName = true,
  }) {
    return MpiIdentityQrPayload(
      universalPersonKey: dependant.subUniversalPersonKey,
      issuedAt: DateTime.now().toUtc(),
      sourceApp: 'myHealth',
      isProvisional: true,
      displayName: includeDisplayName ? dependant.fullName : null,
      emergency: emergency,
    );
  }

  /// Resolves a scanned identity document against the local MPI registry.
  ///
  /// Returns the local identity when known; otherwise a decode-only identity so
  /// the caller can still show whose code was scanned.
  Future<MpiPatientIdentity?> resolveIdentityQr(String raw) async {
    final payload = MpiIdentityQrPayload.tryDecode(raw);
    if (payload == null) return null;

    final byKey = await _client.getByKey(payload.universalPersonKey);
    if (byKey.isSuccess && byKey.valueOrNull != null) {
      return byKey.valueOrNull;
    }

    final nameParts = (payload.displayName ?? '').split(' ').toList();
    return MpiPatientIdentity(
      universalPersonKey: payload.universalPersonKey,
      givenName: nameParts.isEmpty || nameParts.first.isEmpty
          ? 'Unknown'
          : nameParts.first,
      familyName: nameParts.length > 1 ? nameParts.skip(1).join(' ') : 'person',
      gender: 'unknown',
      isTemporaryOffline: payload.isProvisional,
    );
  }

  /// Corroborates a short code a user reads out against local identities.
  ///
  /// Short codes never identify a person on their own; this only confirms a
  /// code the user has already been shown.
  Future<List<MpiPatientIdentity>> corroborateShortCode(String shortCode) async {
    final client = _client;
    if (client is! MpiShortCodeResolver) {
      return const [];
    }
    final result =
        await (client as MpiShortCodeResolver).findByShortCode(shortCode);
    return result.isSuccess ? result.valueOrNull ?? const [] : const [];
  }

  /// Records a facility-local identifier for the person's MPI key.
  Future<Result<MpiPatientIdentity, String>> linkFacilityIdentifier({
    required EntityId universalPersonKey,
    required String facilityId,
    required String localIdentifier,
  }) async {
    final client = _client;
    if (client is! MpiFacilityLinker) {
      return const Failure(
        'This MPI implementation cannot record facility identifiers.',
      );
    }
    final result = await (client as MpiFacilityLinker).linkFacilityIdentifier(
      universalPersonKey: universalPersonKey,
      facilityId: facilityId,
      localIdentifier: localIdentifier,
    );
    if (result.isSuccess && result.valueOrNull != null) {
      _store.saveMpiIdentity(result.valueOrNull!);
    }
    return result;
  }
}
