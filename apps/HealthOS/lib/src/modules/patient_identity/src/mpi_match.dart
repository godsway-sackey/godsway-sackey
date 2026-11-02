import 'package:health_centre_app/gs_domain_common.dart';

import 'mpi_identity.dart';

/// Strength of a candidate identity match. Candidates must be reviewed by an
/// authorised user; this package never merges identities automatically.
enum MpiMatchStrength {
  exactNationalId,
  exactPhoneAndDateOfBirth,
  exactNameAndDateOfBirth,
  possibleDemographic,
}

class MpiMatchCandidate {
  final MpiPatientIdentity identity;
  final MpiMatchStrength strength;
  final List<String> matchedAttributes;

  const MpiMatchCandidate({
    required this.identity,
    required this.strength,
    required this.matchedAttributes,
  });

  bool get requiresReconciliation => true;
}

/// Optional capability for an MPI client that can expose why an identity was
/// suggested. A match candidate is never an external-MPI verification.
abstract interface class MpiCandidateMatcher {
  Future<Result<List<MpiMatchCandidate>, String>> matchCandidates({
    String? nationalId,
    String? name,
    String? phoneNumber,
    DateTime? dateOfBirth,
  });
}

List<MpiMatchCandidate> buildMpiMatchCandidates(
  Iterable<MpiPatientIdentity> identities, {
  String? nationalId,
  String? name,
  String? phoneNumber,
  DateTime? dateOfBirth,
}) {
  final candidates = <MpiMatchCandidate>[];
  final wantedNationalId = _normaliseIdentifier(nationalId);
  final wantedPhone = _normalisePhone(phoneNumber);
  final wantedName = _normaliseName(name);

  for (final identity in identities) {
    final identityNationalId = _normaliseIdentifier(identity.nationalId);
    final identityPhone = _normalisePhone(identity.phoneNumber);
    final nameMatches =
        wantedName.isNotEmpty &&
        _normaliseName(identity.fullName) == wantedName;
    final dobMatches =
        dateOfBirth != null &&
        identity.dateOfBirth != null &&
        _sameDate(identity.dateOfBirth!, dateOfBirth);
    final phoneMatches =
        wantedPhone != null &&
        identityPhone != null &&
        identityPhone == wantedPhone;
    final nationalIdMatches =
        wantedNationalId != null &&
        identityNationalId != null &&
        identityNationalId == wantedNationalId;

    if (nationalIdMatches) {
      candidates.add(
        MpiMatchCandidate(
          identity: identity,
          strength: MpiMatchStrength.exactNationalId,
          matchedAttributes: const ['nationalId'],
        ),
      );
    } else if (phoneMatches && dobMatches) {
      candidates.add(
        MpiMatchCandidate(
          identity: identity,
          strength: MpiMatchStrength.exactPhoneAndDateOfBirth,
          matchedAttributes: const ['phoneNumber', 'dateOfBirth'],
        ),
      );
    } else if (nameMatches && dobMatches) {
      candidates.add(
        MpiMatchCandidate(
          identity: identity,
          strength: MpiMatchStrength.exactNameAndDateOfBirth,
          matchedAttributes: const ['name', 'dateOfBirth'],
        ),
      );
    } else if (nameMatches || phoneMatches) {
      candidates.add(
        MpiMatchCandidate(
          identity: identity,
          strength: MpiMatchStrength.possibleDemographic,
          matchedAttributes: nameMatches
              ? const ['name']
              : const ['phoneNumber'],
        ),
      );
    }
  }

  candidates.sort((a, b) => a.strength.index.compareTo(b.strength.index));
  return List.unmodifiable(candidates);
}

String? _normaliseIdentifier(String? value) {
  final normalised = value?.trim().toUpperCase();
  return normalised == null || normalised.isEmpty ? null : normalised;
}

String? _normalisePhone(String? value) {
  final normalised = value?.replaceAll(RegExp(r'[^0-9+]'), '');
  return normalised == null || normalised.isEmpty ? null : normalised;
}

String _normaliseName(String? value) =>
    value?.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ') ?? '';

bool _sameDate(DateTime left, DateTime right) =>
    left.year == right.year &&
    left.month == right.month &&
    left.day == right.day;
