import 'package:health_centre_app/gs_domain_common.dart';
import 'package:health_centre_app/gs_patient_identity.dart';
import 'package:test/test.dart';

void main() {
  group('MpiPatientIdentity', () {
    test('serializes and deserializes cleanly', () {
      final dob = DateTime.utc(1990, 5, 12);
      final id = MpiPatientIdentity(
        universalPersonKey: const EntityId('PER-001'),
        nationalId: 'GHA-123456789-1',
        givenName: 'Kofi',
        familyName: 'Mensah',
        dateOfBirth: dob,
        gender: 'male',
        phoneNumber: '+233240000000',
        localFacilityIdentifiers: {'FAC-001': 'OPD-9988'},
      );

      final json = id.toJson();
      final parsed = MpiPatientIdentity.fromJson(json);

      expect(parsed.universalPersonKey, equals(id.universalPersonKey));
      expect(parsed.nationalId, equals('GHA-123456789-1'));
      expect(parsed.fullName, equals('Kofi Mensah'));
      expect(parsed.localFacilityIdentifiers['FAC-001'], equals('OPD-9988'));
    });
  });

  group('MockMpiClient', () {
    test('creates offline temporary identity and supports retrieval and search',
        () async {
      final client = MockMpiClient();

      final offlinePerson = client.createTemporaryOfflineIdentity(
        givenName: 'Ama',
        familyName: 'Serwaa',
        gender: 'female',
        phoneNumber: '+233201111111',
      );

      expect(offlinePerson.isTemporaryOffline, isTrue);
      expect(offlinePerson.universalPersonKey.value,
          startsWith('OFFLINE-PERSON-'));

      // Search by phone
      final searchResult =
          await client.searchOrMatch(phoneNumber: '+233201111111');
      expect(searchResult.isSuccess, isTrue);
      expect(searchResult.valueOrNull!.length, equals(1));
      expect(searchResult.valueOrNull!.first.fullName, equals('Ama Serwaa'));

      // Get by key
      final getResult = await client.getByKey(offlinePerson.universalPersonKey);
      expect(getResult.isSuccess, isTrue);
      expect(getResult.valueOrNull, equals(offlinePerson));
    });
  });
}
