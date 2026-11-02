import 'package:health_centre_app/gs_domain_common.dart';
import 'package:health_centre_app/gs_patient_identity.dart';
import 'package:test/test.dart';

void main() {
  group('ExternalMpiAdapter and Provenance Separation', () {
    test(
        'DisconnectedExternalMpiAdapter reports unconfigured status with informative reason',
        () async {
      final adapter = const DisconnectedExternalMpiAdapter(
        unavailabilityReason: 'GHS Central MPI sandbox not yet connected.',
      );

      expect(adapter.isConfigured, isFalse);
      expect(adapter.systemName, 'Disconnected-External-MPI');

      final lookupResult = await adapter.lookupByNationalId('GHA-123456789-0');
      expect(lookupResult.isFailure, isTrue);
      expect(lookupResult.errorOrNull,
          contains('GHS Central MPI sandbox not yet connected'));
    });

    test(
        'Local identity matching does not elevate provenance to externalMpiVerified',
        () {
      final identity = const MpiPatientIdentity(
        universalPersonKey: const EntityId('pat-uuidv7-1'),
        givenName: 'Akosua',
        familyName: 'Mensah',
        gender: 'female',
        provenance: IdentityProvenance(
          source: IdentitySource.localRegistration,
          verificationStatus: IdentityVerificationStatus.locallyRecorded,
        ),
      );

      expect(identity.provenance.isExternallyVerified, isFalse);
      expect(identity.provenance.verificationStatus,
          IdentityVerificationStatus.locallyRecorded);

      // Promotion to externalMpiVerified requires an authentic remote response
      final verifiedProvenance = identity.provenance.copyWith(
        source: IdentitySource.authorisedExternalMpi,
        verificationStatus: IdentityVerificationStatus.externalMpiVerified,
        sourceReference: 'GHS-MPI-REF-2026-99',
        verifiedAt: DateTime.utc(2026, 10, 14),
      );

      expect(verifiedProvenance.isExternallyVerified, isTrue);
      expect(verifiedProvenance.sourceReference, 'GHS-MPI-REF-2026-99');
    });
  });
}
