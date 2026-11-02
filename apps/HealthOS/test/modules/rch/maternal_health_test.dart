import 'package:flutter_test/flutter_test.dart';
import 'package:health_centre_app/gs_healthos_rch.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ANC Preserved Schemas Integrity', () {
    test('both ANC v1.1 schemas match exact SHA-256 hashes byte-for-byte',
        () async {
      final hashes = await const RchSourceCatalog().verifyAncPreservedHashes();
      expect(hashes['ghs_anc_registration_visit1.schema.json'],
          '0f83e296e13774a5b6180799e38e048ff185d37db00f0489123ac9e46f643732');
      expect(hashes['ghs_anc_subsequent_visit.schema.json'],
          'de39f1c01f3521809e6092092324d7fb97606db7fc9eb9cf43a516e6ec17f613');
    });
  });

  group('Maternal Delivery Validation', () {
    final facilityWithDelivery = const FacilityCapabilitySnapshot(
      effectiveDate: '2026-10-01',
      sourceFacilityConfigurationId: 'hc-01-config',
      conductDelivery: true,
      emoncService: 'basic',
    );

    final chpsWithoutDelivery = const FacilityCapabilitySnapshot(
      effectiveDate: '2026-10-01',
      sourceFacilityConfigurationId: 'chps-01-config',
      conductDelivery: false,
      emoncService: 'none',
    );

    test('permits in-facility delivery without facility authorization metadata',
        () {
      final delivery = const DeliveryRecord(
        deliveryEventId: 'del-test-01',
        facilityId: 'chps-kofi',
        patientId: 'patient-ama',
        pregnancyId: 'preg-ama-01',
        recordedByWorkerId: 'worker-cho',
        status: 'completed',
        recordedAt: '2026-10-10T14:00:00Z',
        birthDate: '2026-10-10',
        deliveryServiceSource: 'at_reporting_facility',
        siteOfDelivery: 'government_hc_hp',
        deliveryMethod: 'normal_vaginal',
        newborns: [
          NewbornOutcome(
            birthEventId: 'baby-01',
            birthOrder: 1,
            sex: 'female',
            outcome: 'live_birth',
            birthWeightGrams: 3200,
          ),
        ],
      );

      expect(
          () => MaternalAuthorizationGuard.validateDelivery(
              delivery, chpsWithoutDelivery),
          returnsNormally);
    });

    test('permits in-facility delivery without a worker authorization flag',
        () {
      final delivery = const DeliveryRecord(
        deliveryEventId: 'del-test-02',
        facilityId: 'hc-suhum',
        patientId: 'patient-ama',
        pregnancyId: 'preg-ama-01',
        recordedByWorkerId: 'worker-clerk',
        status: 'completed',
        recordedAt: '2026-10-10T14:00:00Z',
        birthDate: '2026-10-10',
        deliveryServiceSource: 'at_reporting_facility',
        siteOfDelivery: 'government_hc_hp',
        deliveryMethod: 'normal_vaginal',
        newborns: [
          NewbornOutcome(
            birthEventId: 'baby-01',
            birthOrder: 1,
            sex: 'female',
            outcome: 'live_birth',
            birthWeightGrams: 3200,
          ),
        ],
      );

      expect(
        () => MaternalAuthorizationGuard.validateDelivery(
          delivery,
          facilityWithDelivery,
          workerAuthorized: false,
        ),
        returnsNormally,
      );
    });

    test('permits in-facility delivery', () {
      final delivery = const DeliveryRecord(
        deliveryEventId: 'del-test-03',
        facilityId: 'hc-suhum',
        patientId: 'patient-ama',
        pregnancyId: 'preg-ama-01',
        recordedByWorkerId: 'worker-midwife',
        status: 'completed',
        recordedAt: '2026-10-10T14:00:00Z',
        birthDate: '2026-10-10',
        deliveryServiceSource: 'at_reporting_facility',
        siteOfDelivery: 'government_hc_hp',
        deliveryMethod: 'normal_vaginal',
        newborns: [
          NewbornOutcome(
            birthEventId: 'baby-01',
            birthOrder: 1,
            sex: 'female',
            outcome: 'live_birth',
            birthWeightGrams: 3200,
          ),
        ],
      );

      expect(
        () => MaternalAuthorizationGuard.validateDelivery(
            delivery, facilityWithDelivery),
        returnsNormally,
      );
    });

    test('permits outside / BBA delivery at non-delivery CHPS compound', () {
      final bbaDelivery = const DeliveryRecord(
        deliveryEventId: 'del-test-04',
        facilityId: 'chps-kofi',
        patientId: 'patient-ama',
        pregnancyId: 'preg-ama-01',
        recordedByWorkerId: 'worker-cho',
        status: 'completed',
        recordedAt: '2026-10-10T14:00:00Z',
        birthDate: '2026-10-10',
        deliveryServiceSource: 'outside_or_bba',
        siteOfDelivery: 'home',
        deliveryMethod: 'normal_vaginal',
        newborns: [
          NewbornOutcome(
            birthEventId: 'baby-01',
            birthOrder: 1,
            sex: 'female',
            outcome: 'live_birth',
            birthWeightGrams: 3000,
          ),
        ],
      );

      expect(
        () => MaternalAuthorizationGuard.validateDelivery(
            bbaDelivery, chpsWithoutDelivery),
        returnsNormally,
      );
    });
  });

  group('Clinical Workflows & Form A Automatic Compilation', () {
    test(
        'compiles all 183 indicators across 12 sections with synthetic records',
        () async {
      final facilityMeta = const FacilityMetadataSnapshot(
        facilityName: 'Suhum Health Centre',
        subDistrict: 'Suhum Central',
        district: 'Suhum Municipal',
        region: 'Eastern',
        facilityIdentifier: 'hc-suhum-01',
        facilityType: 'HEALTH_CENTRE',
      );

      final facilityCap = const FacilityCapabilitySnapshot(
        effectiveDate: '2026-10-01',
        sourceFacilityConfigurationId: 'config-suhum-01',
        conductDelivery: true,
        emoncService: 'basic',
        pmtct: true,
        eidServices: true,
        babyFriendlyServices: true,
      );

      // Fictional clinical records in October 2026:
      // 1. Mother 1: Booking ANC Visit 1 + subsequent visit 2
      final ancBookingMother1 = const AncBookingRecord(
        id: 'anc-book-01',
        facilityId: 'hc-suhum-01',
        patientId: 'pat-mother-01',
        pregnancyId: 'preg-01',
        workerId: 'midwife-rita',
        registrationDate: '2026-10-02',
        recordedAt: '2026-10-02T09:00:00Z',
        clientName: 'Akosua Mensah',
        ageYears: 24,
        parity: 0, // Primigravida
        gravida: 1,
        gestationalAgeWeeks: 10,
        trimesterAtRegistration: 1,
        heightCm: 158.0,
        weightKg: 58.0,
        bpSystolic: 110,
        bpDiastolic: 70,
        hbGdl: 11.5,
        hivTestResult: 'negative',
        syphilisScreened: true,
        syphilisPositive: false,
        tbScreened: true,
        itnGiven: true,
        ttDose: 1,
        maleInvolvement: true,
      );

      final ancFollowupMother1 = const AncSubsequentVisitRecord(
        id: 'anc-vis-02',
        facilityId: 'hc-suhum-01',
        patientId: 'pat-mother-01',
        pregnancyId: 'preg-01',
        workerId: 'midwife-rita',
        visitNumber: 2,
        visitDate: '2026-10-30',
        recordedAt: '2026-10-30T10:00:00Z',
        gestationalAgeWeeks: 14,
        bpSystolic: 112,
        bpDiastolic: 72,
        iptDose: 1,
        ttDose: 2,
        ifaGiven: true,
        maleInvolvement: true,
      );

      // 2. Mother 2: Authorized Delivery with TWINS (1 mother, 2 newborn outcomes: 1 male, 1 female)
      final deliveryMother2 = const DeliveryRecord(
        deliveryEventId: 'del-twin-01',
        facilityId: 'hc-suhum-01',
        patientId: 'pat-mother-02',
        pregnancyId: 'preg-02',
        recordedByWorkerId: 'midwife-rita',
        status: 'completed',
        recordedAt: '2026-10-12T15:00:00Z',
        birthDate: '2026-10-12',
        deliveryServiceSource: 'at_reporting_facility',
        siteOfDelivery: 'government_hc_hp',
        deliveryMethod: 'normal_vaginal',
        parityBeforeDelivery: 1, // Multipara
        gravidaAtDelivery: 2,
        maternalAgeYears: 28,
        maternalOutcome: 'alive',
        maleInvolvement: true,
        newborns: [
          NewbornOutcome(
            birthEventId: 'twin-baby-01',
            birthOrder: 1,
            sex: 'female',
            outcome: 'live_birth',
            birthWeightGrams: 2600,
            breastfeedingWithin30Minutes: 'yes',
            eyeProphylaxisGiven: 'yes',
            cordCareAgent: 'chlorhexidine',
            exclusiveBreastfeedingAtDischarge: 'yes',
          ),
          NewbornOutcome(
            birthEventId: 'twin-baby-02',
            birthOrder: 2,
            sex: 'male',
            outcome: 'live_birth',
            birthWeightGrams: 2400, // < 2.5kg
            breastfeedingWithin30Minutes: 'yes',
            eyeProphylaxisGiven: 'yes',
            cordCareAgent: 'chlorhexidine',
            exclusiveBreastfeedingAtDischarge: 'yes',
          ),
        ],
      );

      // 3. Mother 2: First PNC visit (day 2) and return visit (day 7)
      final pncVisit1 = const PncVisitRecord(
        pncVisitId: 'pnc-vis-01',
        facilityId: 'hc-suhum-01',
        patientId: 'pat-mother-02',
        pregnancyId: 'preg-02',
        recordedByWorkerId: 'midwife-rita',
        status: 'completed',
        recordedAt: '2026-10-14T09:00:00Z',
        visitDate: '2026-10-14',
        visitNumber: 1, // First PNC -> registers PNC
        pncRegistrationDate: '2026-10-14',
        deliveryDate: '2026-10-12',
        postpartumDaysAtVisit: 2,
        maternalAgeAtFirstPncYears: 28,
        bpSystolic: 118,
        bpDiastolic: 78,
        postpartumFpAccepted: true,
        ifaGivenEventId: 'ifa-dispense-01',
        maleInvolvementDocumented: 'yes',
        motherInfantExclusiveBreastfeedingAtDischarge: 'yes',
        linkedNewbornPatientIds: ['twin-baby-01', 'twin-baby-02'],
      );

      final pncVisit2 = const PncVisitRecord(
        pncVisitId: 'pnc-vis-02',
        facilityId: 'hc-suhum-01',
        patientId: 'pat-mother-02',
        pregnancyId: 'preg-02',
        recordedByWorkerId: 'midwife-rita',
        status: 'completed',
        recordedAt: '2026-10-19T10:00:00Z',
        visitDate: '2026-10-19',
        visitNumber: 2, // Subsequent PNC -> attendance only
        deliveryDate: '2026-10-12',
        postpartumDaysAtVisit: 7,
      );

      // 4. Newborn Follow-up: 7-day weight check for twin baby 2
      final newbornCheck = const NewbornFollowupRecord(
        newbornEventId: 'nb-check-01',
        facilityId: 'hc-suhum-01',
        newbornPatientId: 'twin-baby-02',
        motherPatientId: 'pat-mother-02',
        pregnancyId: 'preg-02',
        eventDate: '2026-10-19',
        recordedByWorkerId: 'midwife-rita',
        eventKind: 'six_to_ten_day_weight_check',
        ageInDaysAtEvent: 7,
        weightGrams: 2550,
      );

      // 5. Maternal Referral: 1 labour referral out
      final referralEvent = const MaternalReferralRecord(
        referralId: 'ref-01',
        facilityId: 'hc-suhum-01',
        patientId: 'pat-mother-03',
        pregnancyId: 'preg-03',
        phase: 'labour',
        direction: 'out',
        referralDate: '2026-10-21',
        patientAgeAtReferralYears: 22,
        indication: 'Prolonged second stage of labour',
      );

      // Assemble all records into the repository format
      final records = [
        ancBookingMother1.toRchRecord(),
        ancFollowupMother1.toRchRecord(),
        deliveryMother2.toRchRecord(),
        pncVisit1.toRchRecord(),
        pncVisit2.toRchRecord(),
        newbornCheck.toRchRecord(),
        referralEvent.toRchRecord(),
      ];

      // Compile Form A report
      final snapshot = const FormAEngine().compile(
        records: records,
        facilityMetadata: facilityMeta,
        capability: facilityCap,
        month: 10,
        year: 2026,
      );

      // Verify Snapshot structure
      expect(snapshot.schemaVersion, '1.0.0');
      expect(snapshot.formId, 'ghs-monthly-midwives-returns-form-a');
      expect(snapshot.month, 10);
      expect(snapshot.year, 2026);
      expect(snapshot.facilityMetadataSnapshot.facilityName,
          'Suhum Health Centre');
      expect(snapshot.indicatorValues.length, 183); // EXACT structural coverage

      // Verify Section 1: Antenatal
      // 1 unique booking registrant
      expect(
          snapshot.indicatorValues['antenatal.indicators.registrants']!.value,
          1);
      expect(
          snapshot.indicatorValues['antenatal.indicators.registrants']!.state,
          'calculated');
      // 2 total attendances (1 booking + 1 followup)
      expect(
          snapshot.indicatorValues['antenatal.indicators.attendances']!.value,
          2);
      // TD2+ (subsequent visit had ttDose = 2)
      expect(
          snapshot.indicatorValues['antenatal.indicators.td2_plus']!.value, 1);
      // IPT1 (subsequent visit had iptDose = 1)
      expect(snapshot.indicatorValues['antenatal.ipt.ipt1']!.value, 1);
      // First trimester
      expect(
          snapshot
              .indicatorValues[
                  'antenatal.durationPregnancyAtRegistration.first_trimester']!
              .value,
          1);

      // Verify Section 2: Antenatal Profile
      expect(
          snapshot
              .indicatorValues[
                  'antenatal_profile.ageMotherAtRegistration.age20_24']!
              .value,
          1);
      expect(
          snapshot.indicatorValues['antenatal_profile.parity.parity0']!.value,
          1);
      expect(
          snapshot
              .indicatorValues[
                  'antenatal_profile.itnDistributed.itn_distributed']!
              .value,
          1);

      // Verify Section 3: Anaemia at Registration
      expect(
          snapshot
              .indicatorValues[
                  'anaemia_registration_36_weeks.indicators.hb_checked_registration']!
              .value,
          1);
      expect(
          snapshot
              .indicatorValues[
                  'anaemia_registration_36_weeks.indicators.hb_less_11_registration']!
              .value,
          0);

      // Verify Section 5 & 6: Deliveries & Twin Outcomes
      // 1 mother delivered
      expect(
          snapshot
              .indicatorValues[
                  'delivery_outcomes_morbidity_births.outcomeOfDelivery.total_mothers']!
              .value,
          1);
      // Twins: exactly 1 mother, 2 children
      expect(
          snapshot
              .indicatorValues[
                  'delivery_outcomes_morbidity_births.outcomeOfDelivery.twins_mothers']!
              .value,
          1);
      expect(
          snapshot
              .indicatorValues[
                  'delivery_outcomes_morbidity_births.outcomeOfDelivery.twins_children']!
              .value,
          2);
      expect(
          snapshot
              .indicatorValues[
                  'delivery_outcomes_morbidity_births.outcomeOfDelivery.total_children']!
              .value,
          2);
      // Live births: 1 male, 1 female
      expect(
          snapshot
              .indicatorValues[
                  'delivery_outcomes_morbidity_births.totalBirths.live.male']!
              .value,
          1);
      expect(
          snapshot
              .indicatorValues[
                  'delivery_outcomes_morbidity_births.totalBirths.live.female']!
              .value,
          1);
      expect(
          snapshot
              .indicatorValues[
                  'delivery_outcomes_morbidity_births.totalBirths.still.total']!
              .value,
          0);

      // Birth weights: 1 baby < 2.5kg (multipara), 1 baby >= 2.5kg
      expect(
          snapshot
              .indicatorValues['deliveries.birthWeight.below2_5kg.multipara']!
              .value,
          1);
      expect(
          snapshot
              .indicatorValues[
                  'deliveries.birthWeight.age2_5kg_and_above.weight2_5kg_plus']!
              .value,
          1);

      // Essential newborn care
      expect(
          snapshot
              .indicatorValues[
                  'deliveries.essentialNewbornCare.breastfeeding_within_30min']!
              .value,
          2);
      expect(
          snapshot
              .indicatorValues[
                  'deliveries.essentialNewbornCare.cord_care_chlorhexidine']!
              .value,
          2);

      // Verify Section 8: Postnatal Care
      // 1 PNC registrant (first PNC visit only)
      expect(
          snapshot
              .indicatorValues[
                  'type_delivery_postnatal.postnatalRegistrants.first_pnc_day1_2']!
              .value,
          1);
      expect(
          snapshot
              .indicatorValues[
                  'type_delivery_postnatal.postnatalRegistrants.first_pnc_day3_7']!
              .value,
          0);
      expect(
          snapshot
              .indicatorValues[
                  'type_delivery_postnatal.ageGroupPostnatalRegistrants.age25_29']!
              .value,
          1);
      expect(
          snapshot
              .indicatorValues[
                  'type_delivery_postnatal.additional.postpartum_fp_acceptors']!
              .value,
          1);
      expect(
          snapshot
              .indicatorValues['type_delivery_postnatal.additional.ifa_given']!
              .value,
          1);

      // Caesarean section is NOT APPLICABLE at basic EMONC health centre
      expect(
          snapshot
              .indicatorValues[
                  'type_delivery_postnatal.typeOfDelivery.c_section']!
              .state,
          'not_applicable');

      // Verify Section 9: Site of delivery & Male involvement
      expect(
          snapshot
              .indicatorValues[
                  'site_delivery_male_involvement.siteOfDelivery.government_hc_hp']!
              .value,
          1);
      expect(
          snapshot
              .indicatorValues[
                  'site_delivery_male_involvement.maleInvolvement.anc']!
              .value,
          2);
      expect(
          snapshot
              .indicatorValues[
                  'site_delivery_male_involvement.maleInvolvement.delivery']!
              .value,
          1);
      expect(
          snapshot
              .indicatorValues[
                  'site_delivery_male_involvement.maleInvolvement.pnc']!
              .value,
          1);

      // Verify Section 11: Referrals
      expect(snapshot.indicatorValues['referrals.stages.labour_out']!.value, 1);
      expect(
          snapshot.indicatorValues['referrals.stages.antenatal_in']!.value, 0);
      expect(
          snapshot.indicatorValues['referrals.ageGroupForReferrals.age20_24']!
              .value,
          1);

      // Verify Section 12: Abortions confirmed zero
      expect(snapshot.indicatorValues['abortions.type.spontaneous']!.value, 0);
      expect(snapshot.indicatorValues['abortions.type.spontaneous']!.state,
          'confirmed_zero');
    });
  });
}
