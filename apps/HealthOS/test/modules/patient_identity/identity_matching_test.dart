import 'package:health_centre_app/gs_domain_common.dart';
import 'package:health_centre_app/gs_patient_identity.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  MpiPatientIdentity sampleIdentity({
    required String key,
    String? nationalId,
    String? phoneNumber,
    DateTime? dateOfBirth,
  }) {
    return MpiPatientIdentity(
      universalPersonKey: EntityId(key),
      nationalId: nationalId,
      givenName: 'Sample',
      familyName: 'Patient',
      gender: 'unknown',
      phoneNumber: phoneNumber,
      dateOfBirth: dateOfBirth,
      provenance: const IdentityProvenance(
        source: IdentitySource.paperRecordTranscription,
        verificationStatus: IdentityVerificationStatus.locallyRecorded,
      ),
    );
  }

  test(
    'provenance distinguishes local records from external MPI verification',
    () {
      final identity = sampleIdentity(key: 'person-1');
      final restored = MpiPatientIdentity.fromJson(identity.toJson());

      expect(
        restored.provenance.source,
        IdentitySource.paperRecordTranscription,
      );
      expect(restored.provenance.isExternallyVerified, isFalse);
    },
  );

  test(
    'demographic candidates require reconciliation and never auto-merge',
    () async {
      final client = MockMpiClient([
        sampleIdentity(
          key: 'person-1',
          phoneNumber: '+233 20 000 0000',
          dateOfBirth: DateTime.utc(1990, 1, 2),
        ),
      ]);

      final result = await client.matchCandidates(
        name: 'sample patient',
        phoneNumber: '+233200000000',
        dateOfBirth: DateTime.utc(1990, 1, 2),
      );

      expect(result.isSuccess, isTrue);
      final candidate = result.valueOrNull!.single;
      expect(candidate.strength, MpiMatchStrength.exactPhoneAndDateOfBirth);
      expect(candidate.requiresReconciliation, isTrue);
      expect(candidate.identity.provenance.isExternallyVerified, isFalse);
    },
  );

  test(
    'registry rejects duplicate national and facility identifiers',
    () async {
      final first = sampleIdentity(key: 'person-1', nationalId: 'GHA-0001');
      final second = sampleIdentity(key: 'person-2', nationalId: 'gha-0001');
      final client = MockMpiClient([first]);

      final duplicateNationalId = await client.registerIdentity(second);
      expect(duplicateNationalId.isSuccess, isFalse);

      final firstLink = await client.linkFacilityIdentifier(
        universalPersonKey: first.universalPersonKey,
        facilityId: 'facility-a',
        localIdentifier: 'folder-001',
      );
      expect(firstLink.isSuccess, isTrue);

      await client.registerIdentity(
        sampleIdentity(key: 'person-3', nationalId: 'GHA-0003'),
      );
      final duplicateFolder = await client.linkFacilityIdentifier(
        universalPersonKey: EntityId('person-3'),
        facilityId: 'facility-a',
        localIdentifier: 'folder-001',
      );
      expect(duplicateFolder.isSuccess, isFalse);
    },
  );
}
