import 'package:health_centre_app/gs_country_profiles.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('BaseCountryProfile', () {
    final profile = BaseCountryProfile();

    test('maps canonical types to universal labels', () {
      expect(
        profile.getFacilityDisplayLabel(FacilityType.communityHealthPost),
        equals('Community Health Post'),
      );
      expect(
        profile.getFacilityDisplayLabel(FacilityType.hospital),
        equals('Hospital'),
      );
    });
  });

  group('GhanaCountryProfile', () {
    final profile = GhanaCountryProfile();

    test('maps community_health_post to CHPS display label', () {
      expect(
        profile.getFacilityDisplayLabel(FacilityType.communityHealthPost),
        equals('CHPS'),
      );
      expect(
        profile.getFacilityShortCode(FacilityType.communityHealthPost),
        equals('CHPS'),
      );
      expect(profile.currencyCode, equals('GHS'));
      expect(profile.currencySymbol, equals('GH₵'));
    });

    test('validates Ghana Card identifier pattern', () {
      final nid = profile.primaryNationalId;
      expect(nid, isNotNull);
      expect(nid!.name, equals('Ghana Card'));
      expect(nid.isValid('GHA-123456789-1'), isTrue);
      expect(nid.isValid('INVALID-ID'), isFalse);
    });

    test('validates NHIS identifier pattern', () {
      final ins = profile.primaryInsuranceId;
      expect(ins, isNotNull);
      expect(ins!.name, equals('NHIS Membership Number'));
      expect(ins.isValid('12345678'), isTrue);
      expect(ins.isValid('NHIS-88291024'), isTrue);
      expect(ins.isValid('8829102410'), isTrue);
      expect(ins.isValid('NHIS-8829102410'), isTrue);
      expect(ins.isValid('123'), isFalse);
    });

    test(
      'validates through convenience methods on GhanaCountryProfile instance',
      () {
        expect(
          GhanaCountryProfile.instance.isValidGhanaCard('GHA-712345678-9'),
          isTrue,
        );
        expect(
          GhanaCountryProfile.instance.isValidGhanaCard('INVALID'),
          isFalse,
        );
        expect(GhanaCountryProfile.instance.isValidNhis('12345678'), isTrue);
        expect(
          GhanaCountryProfile.instance.isValidNhis('NHIS-88291024'),
          isTrue,
        );
        expect(GhanaCountryProfile.instance.isValidNhis('8829102410'), isTrue);
        expect(GhanaCountryProfile.instance.isValidNhis(''), isFalse);
      },
    );

    test('configures DHIMS2 reporting', () {
      expect(profile.reportingConfig.hmisName, equals('DHIMS2'));
      expect(
        profile.reportingConfig.statutoryReportCodes['OPD'],
        equals('DHIMS2-FORM-OPD-MONTHLY'),
      );
    });
  });

  group('CountryProfileRegistry', () {
    test('resolves GH profile for "GH" and fallback for unknown code', () {
      final gh = CountryProfileRegistry.get('GH');
      expect(gh, isA<GhanaCountryProfile>());

      final unknown = CountryProfileRegistry.get('ZZ');
      expect(unknown, isA<BaseCountryProfile>());

      final nullCode = CountryProfileRegistry.get(null);
      expect(nullCode, isA<BaseCountryProfile>());
    });
  });
}
