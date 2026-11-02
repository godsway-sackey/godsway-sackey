import 'package:flutter_test/flutter_test.dart';
import 'package:gs_country_profiles/gs_country_profiles.dart';
import 'package:health_centre_app/src/core/domain/facility.dart';
import 'package:health_centre_app/src/features/screening/domain/screening.dart';

void main() {
  group('Shared Packages Integration Tests (Health Centre)', () {
    test(
        'country_profiles: GhanaCountryProfile validates national identifiers and currency',
        () {
      final ghana = GhanaCountryProfile.instance;

      // Currency
      expect(ghana.currencyCode, equals('GHS'));
      expect(ghana.currencySymbol, equals('GH₵'));

      // Ghana Card (NIA) validation
      expect(ghana.isValidGhanaCard('GHA-712345678-9'), isTrue);
      expect(ghana.isValidGhanaCard('GHA-823456789-2'), isTrue);
      expect(ghana.isValidGhanaCard('INVALID-CARD'), isFalse);
      expect(ghana.isValidGhanaCard(''), isFalse);
      expect(ghana.isValidGhanaCard(null), isFalse);

      // NHIS validation (supports 8 digits and NHIS-prefixed numbers)
      expect(ghana.isValidNhis('12345678'), isTrue);
      expect(ghana.isValidNhis('987654321'), isTrue);
      expect(ghana.isValidNhis('NHIS-88291024'), isTrue);
      expect(ghana.isValidNhis('12345'), isFalse);
      expect(ghana.isValidNhis(''), isFalse);
      expect(ghana.isValidNhis(null), isFalse);

      // Facility display label mapping
      expect(ghana.getFacilityDisplayLabel(FacilityType.healthCentre),
          equals('Health Centre'));
      expect(ghana.getFacilityDisplayLabel(FacilityType.communityHealthPost),
          equals('CHPS'));
    });

    test(
        'facility_domain: Facility model cleanly maps to canonical FacilityType',
        () {
      final hc = Facility(
        id: 'fac-hc-01',
        name: 'Nkawkaw Urban Health Centre',
        district: 'Kwahu West',
        community: 'Nkawkaw',
        facilityType: 'HEALTH_CENTRE',
        createdAt: DateTime(2026, 1, 1),
      );

      expect(hc.canonicalType, equals(FacilityType.healthCentre));
      expect(hc.canonicalDisplayLabel, equals('Health Centre'));
    });

    test(
        'facility_domain: CHPS identity remains distinct from health centre identity',
        () {
      final chps = Facility(
        id: 'fac-chps-01',
        name: 'Atorkor CHPS Compound',
        district: 'Anloga',
        community: 'Atorkor',
        facilityType: 'CHPS_COMPOUND',
        createdAt: DateTime(2026, 1, 1),
      );

      expect(chps.isChps, isTrue);
      expect(chps.tierDisplayName, equals('CHPS Compound'));
      expect(chps.tierAndLevelDisplayName, equals('CHPS Compound'));
    });

    test(
        'screening_domain: TB, HIV, and Syphilis records convert to ScreeningDeliveryPackage',
        () {
      final now = DateTime(2026, 10, 14, 10, 0);

      // 1. TB Screening
      final tb = TbScreeningRecord(
        id: 'tb-scr-hc-001',
        patientId: 'pat-hc-101',
        screeningDate: now,
        workerId: 'w-doctor-1',
        coughTwoWeeksOrMore: false,
        persistentFever: false,
        nightSweats: false,
        unexplainedWeightLoss: false,
        hemoptysisOrChestPain: false,
        isPresumptiveTb: false,
        outcome: 'NEGATIVE',
      );

      final tbPkg = tb.toScreeningDeliveryPackage(facilityId: 'fac-nkawkaw-hc');
      expect(tbPkg.eventId.value, equals('tb-scr-hc-001'));
      expect(tbPkg.programmeId.value, equals('prog-ghs-ntp-tb'));
      expect(tbPkg.participantKey.value, equals('pat-hc-101'));
      expect(tbPkg.facilityId.value, equals('fac-nkawkaw-hc'));
      expect(tbPkg.outcome['assessment'], equals('TB Screen Negative'));
      expect(tbPkg.claimCode, startsWith('CLAIM-TB-'));

      // 2. HIV HTC Record
      final htc = HtcRecord(
        id: 'htc-rec-hc-002',
        patientId: 'pat-hc-102',
        testDate: now,
        workerId: 'w-doctor-1',
        testKitLotNumber: 'LOT-SD-BIOLINE-10',
        screeningResult: 'REACTIVE',
        confirmatoryResult: 'REACTIVE',
        finalResult: 'POSITIVE',
        postTestCounselled: true,
        linkedToArtCare: true,
      );

      final htcPkg =
          htc.toScreeningDeliveryPackage(facilityId: 'fac-nkawkaw-hc');
      expect(htcPkg.programmeId.value, equals('prog-ghs-nacc-hts'));
      expect(htcPkg.outcome['finalResult'], equals('POSITIVE'));
      expect(htcPkg.claimCode, startsWith('CLAIM-HTC-'));

      // 3. Syphilis Test Record
      final syph = SyphilisTestRecord(
        id: 'syph-rec-hc-003',
        patientId: 'pat-hc-103',
        testDate: now,
        workerId: 'w-doctor-1',
        testKitLotNumber: 'LOT-SYPH-02',
        result: 'REACTIVE',
        treatmentInitiated: true,
      );

      final syphPkg =
          syph.toScreeningDeliveryPackage(facilityId: 'fac-nkawkaw-hc');
      expect(syphPkg.programmeId.value, equals('prog-ghs-syphilis'));
      expect(syphPkg.outcome['result'], equals('REACTIVE'));
      expect(syphPkg.outcome['treatmentInitiated'], isTrue);
      expect(syphPkg.claimCode, startsWith('CLAIM-SYPH-'));
    });
  });
}
