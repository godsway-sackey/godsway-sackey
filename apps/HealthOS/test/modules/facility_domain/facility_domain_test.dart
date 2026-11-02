import 'package:health_centre_app/gs_domain_common.dart';
import 'package:health_centre_app/gs_facility_domain.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('FacilityType', () {
    test('has canonical facility types', () {
      expect(FacilityType.values.length, equals(13));
      expect(
        FacilityType.values.map((t) => t.code).toList(),
        containsAll([
          'hospital',
          'health_centre',
          'community_health_post',
          'clinic',
          'polyclinic',
          'maternity_home',
          'nursing_home',
          'retail_pharmacy',
          'wholesale_pharmacy',
          'otc_medicine_seller',
          'medical_laboratory',
          'imaging_centre',
          'diagnostic_centre',
        ]),
      );
    });

    test('parses from valid codes and rejects non-canonical codes', () {
      expect(FacilityType.fromCode('hospital'), equals(FacilityType.hospital));
      expect(
        FacilityType.fromCode('community_health_post'),
        equals(FacilityType.communityHealthPost),
      );
      expect(
        FacilityType.fromCode('polyclinic'),
        equals(FacilityType.polyclinic),
      );
      expect(
        FacilityType.fromCode('diagnostic_centre'),
        equals(FacilityType.diagnosticCentre),
      );

      expect(
        () => FacilityType.fromCode('district_hospital'),
        throwsArgumentError,
      );
      expect(() => FacilityType.fromCode('regional_hospital'), throwsArgumentError);
      expect(() => FacilityType.fromCode('unknown_type'), throwsArgumentError);
    });
  });

  group('HealthNetworkType', () {
    test('supports common organizational networks', () {
      expect(
        HealthNetworkType.fromCode('district'),
        equals(HealthNetworkType.district),
      );
      expect(
        HealthNetworkType.fromCode('county'),
        equals(HealthNetworkType.county),
      );
      expect(
        HealthNetworkType.fromCode('faith_based_network'),
        equals(HealthNetworkType.faithBasedNetwork),
      );
    });
  });

  group('Facility & Network Hierarchy', () {
    test('models full organization, network, and facility structure', () {
      final orgId = EntityId.generate('ORG');
      final netId = EntityId.generate('NET');
      final facId = EntityId.generate('FAC');

      final org = Organisation(
        id: orgId,
        name: 'Ministry of Health',
        countryCode: 'GH',
      );

      final network = HealthNetwork(
        id: netId,
        organisationId: orgId,
        name: 'Adansi South Health Directorate',
        type: HealthNetworkType.district,
        countryCode: 'GH',
      );
      final childNetwork = HealthNetwork(
        id: EntityId.generate('NET'),
        organisationId: orgId,
        parentNetworkId: netId,
        name: 'Adansi South Subdistrict',
        type: HealthNetworkType.otherAuthorizedNetwork,
        countryCode: 'GH',
      );

      final facility = Facility(
        id: facId,
        organisationId: orgId,
        networkId: netId,
        name: 'New Edubiase Health Centre',
        type: FacilityType.healthCentre,
        countryCode: 'GH',
      );

      expect(org.id, equals(orgId));
      expect(facility.id, equals(facId));
      expect(facility.type, equals(FacilityType.healthCentre));
      expect(network.type, equals(HealthNetworkType.district));
      expect(childNetwork.parentNetworkId, equals(netId));

      final networkJson = childNetwork.toJson();
      expect(HealthNetwork.fromJson(networkJson), equals(childNetwork));

      // JSON round-trip
      final json = facility.toJson();
      final parsed = Facility.fromJson(json);
      expect(parsed, equals(facility));
    });
  });
}
