import 'package:flutter_test/flutter_test.dart';
import 'package:health_centre_app/gs_healthos_rch.dart';

void main() {
  const metadata = FacilityMetadataSnapshot(
    facilityName: 'Synthetic CHPS',
    subDistrict: 'Test Subdistrict',
    district: 'Test District',
    region: 'Test Region',
    facilityIdentifier: 'synthetic-chps',
    facilityType: 'CHPS',
  );
  const capability = FacilityCapabilitySnapshot(
    effectiveDate: '2026-10-01',
    sourceFacilityConfigurationId: 'test-anc-only',
    conductDelivery: false,
    pmtct: false,
  );

  test(
      'Form A: 11 registrants + 4 subsequent visits = 15 ANC attendances; '
      'age and trimester disaggregate only the 11 registrants', () {
    const ages = [13, 16, 22, 27, 32, 37, 25, 19, 30, 21, 34];
    const trimesters = [1, 1, 1, 1, 2, 2, 2, 2, 2, 3, 3];

    final bookings = List.generate(ages.length, (i) {
      return AncBookingRecord(
        id: 'booking-$i',
        facilityId: 'synthetic-chps',
        patientId: 'patient-$i',
        pregnancyId: 'pregnancy-$i',
        workerId: 'test-midwife',
        registrationDate: '2026-10-05',
        recordedAt: '2026-10-05T09:00:00Z',
        ageYears: ages[i],
        trimesterAtRegistration: trimesters[i],
      ).toRchRecord();
    });

    final followups = List.generate(4, (i) {
      return AncSubsequentVisitRecord(
        id: 'followup-$i',
        facilityId: 'synthetic-chps',
        patientId: 'patient-$i',
        pregnancyId: 'pregnancy-$i',
        workerId: 'test-midwife',
        visitNumber: 2,
        visitDate: '2026-10-18',
        recordedAt: '2026-10-18T09:00:00Z',
      ).toRchRecord();
    });

    final report = const FormAEngine().compile(
      records: [...bookings, ...followups],
      facilityMetadata: metadata,
      capability: capability,
      month: 10,
      year: 2026,
    );
    int value(String key) => report.indicatorValues[key]!.value!;

    expect(value('antenatal.indicators.registrants'), 11);
    expect(value('antenatal.indicators.attendances'), 15);

    const ageIndicators = [
      'antenatal_profile.ageMotherAtRegistration.age10_14',
      'antenatal_profile.ageMotherAtRegistration.age15_19',
      'antenatal_profile.ageMotherAtRegistration.age20_24',
      'antenatal_profile.ageMotherAtRegistration.age25_29',
      'antenatal_profile.ageMotherAtRegistration.age30_34',
      'antenatal_profile.ageMotherAtRegistration.age35_plus',
    ];
    const trimesterIndicators = [
      'antenatal.durationPregnancyAtRegistration.first_trimester',
      'antenatal.durationPregnancyAtRegistration.second_trimester',
      'antenatal.durationPregnancyAtRegistration.third_trimester',
    ];

    expect(ageIndicators.map(value).reduce((a, b) => a + b), 11);
    expect(trimesterIndicators.map(value).toList(), [4, 5, 2]);
    expect(trimesterIndicators.map(value).reduce((a, b) => a + b), 11);

    final bookingIds = bookings.map((b) => b.id).toSet();
    final visitIds = followups.map((f) => f.id).toSet();
    final attendanceIds = report
        .indicatorValues['antenatal.indicators.attendances']!.sourceEventIds
        .toSet();
    final registrantIds = report
        .indicatorValues['antenatal.indicators.registrants']!.sourceEventIds
        .toSet();
    expect(registrantIds, bookingIds);
    expect(attendanceIds, {...bookingIds, ...visitIds});
    for (final key in [...ageIndicators, ...trimesterIndicators]) {
      final ids = report.indicatorValues[key]!.sourceEventIds.toSet();
      expect(ids.difference(bookingIds), isEmpty,
          reason:
              'Registration disaggregations must exclude follow-up visits: $key');
      expect(ids.intersection(visitIds), isEmpty);
    }
  });

  test(
      'Form A: a subsequent visit from a pregnancy booked earlier is '
      'attendance, not a new registration or age/trimester entry', () {
    final earlierBooking = const AncBookingRecord(
      id: 'older-booking',
      facilityId: 'synthetic-chps',
      patientId: 'synthetic-mother',
      pregnancyId: 'synthetic-pregnancy',
      workerId: 'test-midwife',
      registrationDate: '2026-09-15',
      recordedAt: '2026-09-15T09:00:00Z',
      ageYears: 24,
      trimesterAtRegistration: 2,
    ).toRchRecord();

    final returnVisit = const AncSubsequentVisitRecord(
      id: 'october-followup',
      facilityId: 'synthetic-chps',
      patientId: 'synthetic-mother',
      pregnancyId: 'synthetic-pregnancy',
      workerId: 'test-midwife',
      visitNumber: 2,
      visitDate: '2026-10-08',
      recordedAt: '2026-10-08T09:00:00Z',
    ).toRchRecord();

    final report = const FormAEngine().compile(
      records: [earlierBooking, returnVisit],
      facilityMetadata: metadata,
      capability: capability,
      month: 10,
      year: 2026,
    );
    int value(String key) => report.indicatorValues[key]!.value!;
    expect(value('antenatal.indicators.registrants'), 0);
    expect(value('antenatal.indicators.attendances'), 1);
    expect(value('antenatal_profile.ageMotherAtRegistration.age20_24'), 0);
    expect(
        value('antenatal.durationPregnancyAtRegistration.second_trimester'), 0);
  });
}
