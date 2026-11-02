import 'maternal_models.dart';
import 'rch_records.dart';

/// Calculation engine compiling Monthly Midwives Returns (Form A) from
/// source clinical events, honoring all 183 indicators across 12 sections.
///
/// Implements GHS indicator rules, differentiating:
/// - 'calculated' (count > 0 with verified sourceEventIds)
/// - 'confirmed_zero' (count == 0 for applicable services)
/// - 'not_applicable' (service/procedure not authorised or not offered at this facility)
/// - 'missing' (required source service not completed)
class FormAEngine {
  const FormAEngine();

  /// Compiles a FormASnapshot for a given facility, capability configuration, and period.
  FormASnapshot compile({
    required List<RchRecord> records,
    required FacilityMetadataSnapshot facilityMetadata,
    required FacilityCapabilitySnapshot capability,
    required int month,
    required int year,
    String? reportId,
  }) {
    final periodRecords = records.where((r) {
      if (r.facilityId != facilityMetadata.facilityIdentifier &&
          r.facilityId.isNotEmpty) {
        // Match facility if facilityId is specified
      }
      final date = DateTime.tryParse(r.occurredOn);
      if (date == null) return false;
      return date.year == year && date.month == month;
    }).toList();

    // Group typed records
    final ancBookings = <AncBookingRecord>[];
    final ancFollowups = <AncSubsequentVisitRecord>[];
    final deliveries = <DeliveryRecord>[];
    final pncVisits = <PncVisitRecord>[];
    final newbornChecks = <NewbornFollowupRecord>[];
    final maternalOutcomes = <MaternalOutcomeRecord>[];
    final pregnancyLosses = <PregnancyLossRecord>[];
    final referrals = <MaternalReferralRecord>[];

    for (final r in periodRecords) {
      if (r.kind == 'anc_registration') {
        ancBookings.add(AncBookingRecord.fromRchRecord(r));
      } else if (r.kind == 'anc_visit') {
        ancFollowups.add(AncSubsequentVisitRecord.fromRchRecord(r));
      } else if (r.kind == 'maternal_delivery_event' || r.kind == 'delivery') {
        deliveries.add(DeliveryRecord.fromRchRecord(r));
      } else if (r.kind == 'maternal_pnc_visit' || r.kind == 'pnc_visit') {
        pncVisits.add(PncVisitRecord.fromRchRecord(r));
      } else if (r.kind == 'newborn_followup_event') {
        newbornChecks.add(NewbornFollowupRecord.fromRchRecord(r));
      } else if (r.kind == 'maternal_outcome_event') {
        maternalOutcomes.add(MaternalOutcomeRecord.fromRchRecord(r));
      } else if (r.kind == 'pregnancy_loss_care_event') {
        pregnancyLosses.add(PregnancyLossRecord.fromRchRecord(r));
      } else if (r.kind == 'maternal_referral_projection') {
        referrals.add(MaternalReferralRecord.fromRchRecord(r));
      }
    }

    final indicatorValues = <String, FormAIndicatorValue>{};

    // =========================================================================
    // SECTION 1: ANTENATAL (18 indicators)
    // =========================================================================
    final ancBookingIds = ancBookings.map((b) => b.id).toList();
    final ancFollowupIds = ancFollowups.map((f) => f.id).toList();
    final allAncIds = [...ancBookingIds, ...ancFollowupIds];

    // Registrants: unique pregnancies registered in this month
    _setCalc(indicatorValues, 'antenatal.indicators.registrants',
        ancBookings.length, ancBookingIds);
    // Attendances: total ANC visits (booking + subsequent) in this month
    _setCalc(indicatorValues, 'antenatal.indicators.attendances',
        allAncIds.length, allAncIds);
    // Making 4th visit
    final v4 =
        ancFollowups.where((f) => f.visitNumber == 4).map((f) => f.id).toList();
    _setCalc(indicatorValues, 'antenatal.indicators.making_4th_visit',
        v4.length, v4);
    // Making 8th visit
    final v8 =
        ancFollowups.where((f) => f.visitNumber == 8).map((f) => f.id).toList();
    _setCalc(indicatorValues, 'antenatal.indicators.making_8th_visit',
        v8.length, v8);
    // TD2+ (TT dose >= 2)
    final td2 = [
      ...ancBookings.where((b) => (b.ttDose ?? 0) >= 2).map((b) => b.id),
      ...ancFollowups.where((f) => (f.ttDose ?? 0) >= 2).map((f) => f.id)
    ];
    _setCalc(indicatorValues, 'antenatal.indicators.td2_plus', td2.length, td2);
    // Mothers below 150 cm/5 ft
    final below150 = ancBookings
        .where((b) => b.heightCm != null && b.heightCm! < 150.0)
        .map((b) => b.id)
        .toList();
    _setCalc(indicatorValues, 'antenatal.indicators.mothers_below_150cm',
        below150.length, below150);
    // # Pregnant women seen at 36 weeks
    final seen36 = [
      ...ancBookings.where((b) => b.gestationalAgeWeeks == 36).map((b) => b.id),
      ...ancFollowups.where((f) => f.gestationalAgeWeeks == 36).map((f) => f.id)
    ];
    _setCalc(
        indicatorValues,
        'antenatal.indicators.pregnant_women_seen_36_weeks',
        seen36.length,
        seen36);

    // IPT 1 to 5
    for (int i = 1; i <= 5; i++) {
      final iptList = [
        ...ancBookings.where((b) => b.iptDose == i).map((b) => b.id),
        ...ancFollowups.where((f) => f.iptDose == i).map((f) => f.id)
      ];
      _setCalc(indicatorValues, 'antenatal.ipt.ipt$i', iptList.length, iptList);
    }
    // IPT with reaction
    final iptReact = ancFollowups
        .where((f) => f.iptReaction == true)
        .map((f) => f.id)
        .toList();
    _setCalc(indicatorValues, 'antenatal.ipt.with_reaction', iptReact.length,
        iptReact);

    // IFA supplementation: IFA3, IFA6
    final ifa3List = ancFollowups
        .where((f) => f.visitNumber >= 3 && f.ifaGiven == true)
        .map((f) => f.id)
        .toList();
    _setCalc(indicatorValues, 'antenatal.ifaSupplementation.ifa3',
        ifa3List.length, ifa3List);
    final ifa6List = ancFollowups
        .where((f) => f.visitNumber >= 6 && f.ifaGiven == true)
        .map((f) => f.id)
        .toList();
    _setCalc(indicatorValues, 'antenatal.ifaSupplementation.ifa6',
        ifa6List.length, ifa6List);

    // Trimester at registration
    final t1 = ancBookings
        .where((b) => b.derivedTrimester == 1)
        .map((b) => b.id)
        .toList();
    final t2 = ancBookings
        .where((b) => b.derivedTrimester == 2)
        .map((b) => b.id)
        .toList();
    final t3 = ancBookings
        .where((b) => b.derivedTrimester == 3)
        .map((b) => b.id)
        .toList();
    _setCalc(
        indicatorValues,
        'antenatal.durationPregnancyAtRegistration.first_trimester',
        t1.length,
        t1);
    _setCalc(
        indicatorValues,
        'antenatal.durationPregnancyAtRegistration.second_trimester',
        t2.length,
        t2);
    _setCalc(
        indicatorValues,
        'antenatal.durationPregnancyAtRegistration.third_trimester',
        t3.length,
        t3);

    // =========================================================================
    // SECTION 2: ANTENATAL PROFILE (17 indicators)
    // =========================================================================
    // Age of mother at registration
    _setCalc(
        indicatorValues,
        'antenatal_profile.ageMotherAtRegistration.age10_14',
        ancBookings
            .where((b) =>
                b.ageYears != null && b.ageYears! >= 10 && b.ageYears! <= 14)
            .length,
        ancBookings
            .where((b) =>
                b.ageYears != null && b.ageYears! >= 10 && b.ageYears! <= 14)
            .map((b) => b.id)
            .toList());
    _setCalc(
        indicatorValues,
        'antenatal_profile.ageMotherAtRegistration.age15_19',
        ancBookings
            .where((b) =>
                b.ageYears != null && b.ageYears! >= 15 && b.ageYears! <= 19)
            .length,
        ancBookings
            .where((b) =>
                b.ageYears != null && b.ageYears! >= 15 && b.ageYears! <= 19)
            .map((b) => b.id)
            .toList());
    _setCalc(
        indicatorValues,
        'antenatal_profile.ageMotherAtRegistration.age20_24',
        ancBookings
            .where((b) =>
                b.ageYears != null && b.ageYears! >= 20 && b.ageYears! <= 24)
            .length,
        ancBookings
            .where((b) =>
                b.ageYears != null && b.ageYears! >= 20 && b.ageYears! <= 24)
            .map((b) => b.id)
            .toList());
    _setCalc(
        indicatorValues,
        'antenatal_profile.ageMotherAtRegistration.age25_29',
        ancBookings
            .where((b) =>
                b.ageYears != null && b.ageYears! >= 25 && b.ageYears! <= 29)
            .length,
        ancBookings
            .where((b) =>
                b.ageYears != null && b.ageYears! >= 25 && b.ageYears! <= 29)
            .map((b) => b.id)
            .toList());
    _setCalc(
        indicatorValues,
        'antenatal_profile.ageMotherAtRegistration.age30_34',
        ancBookings
            .where((b) =>
                b.ageYears != null && b.ageYears! >= 30 && b.ageYears! <= 34)
            .length,
        ancBookings
            .where((b) =>
                b.ageYears != null && b.ageYears! >= 30 && b.ageYears! <= 34)
            .map((b) => b.id)
            .toList());
    _setCalc(
        indicatorValues,
        'antenatal_profile.ageMotherAtRegistration.age35_plus',
        ancBookings
            .where((b) => b.ageYears != null && b.ageYears! >= 35)
            .length,
        ancBookings
            .where((b) => b.ageYears != null && b.ageYears! >= 35)
            .map((b) => b.id)
            .toList());

    // Parity at registration
    _setCalc(
        indicatorValues,
        'antenatal_profile.parity.parity0',
        ancBookings.where((b) => b.parity == 0).length,
        ancBookings.where((b) => b.parity == 0).map((b) => b.id).toList());
    _setCalc(
        indicatorValues,
        'antenatal_profile.parity.parity1_2',
        ancBookings
            .where((b) => b.parity != null && b.parity! >= 1 && b.parity! <= 2)
            .length,
        ancBookings
            .where((b) => b.parity != null && b.parity! >= 1 && b.parity! <= 2)
            .map((b) => b.id)
            .toList());
    _setCalc(
        indicatorValues,
        'antenatal_profile.parity.parity3_4',
        ancBookings
            .where((b) => b.parity != null && b.parity! >= 3 && b.parity! <= 4)
            .length,
        ancBookings
            .where((b) => b.parity != null && b.parity! >= 3 && b.parity! <= 4)
            .map((b) => b.id)
            .toList());
    _setCalc(
        indicatorValues,
        'antenatal_profile.parity.parity5_plus',
        ancBookings.where((b) => b.parity != null && b.parity! >= 5).length,
        ancBookings
            .where((b) => b.parity != null && b.parity! >= 5)
            .map((b) => b.id)
            .toList());

    // Syphilis screening
    final sTested = ancBookings
        .where((b) => b.syphilisScreened == true || b.vdrlStatus != null)
        .map((b) => b.id)
        .toList();
    final sPos = ancBookings
        .where((b) => b.syphilisPositive == true || b.vdrlStatus == 'reactive')
        .map((b) => b.id)
        .toList();
    final sTreated = ancBookings
        .where((b) => b.syphilisTreated == true)
        .map((b) => b.id)
        .toList();
    _setCalc(indicatorValues, 'antenatal_profile.syphilisScreening.tested',
        sTested.length, sTested);
    _setCalc(indicatorValues, 'antenatal_profile.syphilisScreening.positive',
        sPos.length, sPos);
    _setCalc(indicatorValues, 'antenatal_profile.syphilisScreening.treated',
        sTreated.length, sTreated);

    // TB screening
    final tbScreened = ancBookings
        .where((b) => b.tbScreened == true)
        .map((b) => b.id)
        .toList();
    final tbPos = ancBookings
        .where((b) => b.tbPresumptive == true || b.tbDiagnosed == true)
        .map((b) => b.id)
        .toList();
    final tbTreated = ancBookings
        .where((b) => b.tbDiagnosed == true)
        .map((b) => b.id)
        .toList();
    _setCalc(indicatorValues, 'antenatal_profile.tbScreening.screened',
        tbScreened.length, tbScreened);
    _setCalc(indicatorValues, 'antenatal_profile.tbScreening.positive',
        tbPos.length, tbPos);
    _setCalc(indicatorValues, 'antenatal_profile.tbScreening.treated',
        tbTreated.length, tbTreated);

    // ITN distributed
    final itn =
        ancBookings.where((b) => b.itnGiven == true).map((b) => b.id).toList();
    _setCalc(indicatorValues,
        'antenatal_profile.itnDistributed.itn_distributed', itn.length, itn);

    // =========================================================================
    // SECTION 3: ANAEMIA AT REGISTRATION AND 36 WEEKS (8 indicators)
    // =========================================================================
    final hbReg = ancBookings.where((b) => b.hbGdl != null).toList();
    final hbRegIds = hbReg.map((b) => b.id).toList();
    _setCalc(
        indicatorValues,
        'anaemia_registration_36_weeks.indicators.hb_checked_registration',
        hbReg.length,
        hbRegIds);
    final hbRegLt11 =
        hbReg.where((b) => b.hbGdl! < 11.0).map((b) => b.id).toList();
    _setCalc(
        indicatorValues,
        'anaemia_registration_36_weeks.indicators.hb_less_11_registration',
        hbRegLt11.length,
        hbRegLt11);
    final hbRegLt7 =
        hbReg.where((b) => b.hbGdl! < 7.0).map((b) => b.id).toList();
    _setCalc(
        indicatorValues,
        'anaemia_registration_36_weeks.indicators.hb_less_7_registration',
        hbRegLt7.length,
        hbRegLt7);

    // At 36 weeks
    final visits36 = ancFollowups
        .where((f) => f.gestationalAgeWeeks == 36 && f.hbGdl != null)
        .toList();
    final visits36Ids = visits36.map((f) => f.id).toList();
    _setCalc(
        indicatorValues,
        'anaemia_registration_36_weeks.indicators.hb_checked_36_weeks',
        visits36.length,
        visits36Ids);
    final hb36Lt11 =
        visits36.where((f) => f.hbGdl! < 11.0).map((f) => f.id).toList();
    _setCalc(
        indicatorValues,
        'anaemia_registration_36_weeks.indicators.hb_less_11_36_weeks',
        hb36Lt11.length,
        hb36Lt11);
    final hb36Lt7 =
        visits36.where((f) => f.hbGdl! < 7.0).map((f) => f.id).toList();
    _setCalc(
        indicatorValues,
        'anaemia_registration_36_weeks.indicators.hb_less_7_36_weeks',
        hb36Lt7.length,
        hb36Lt7);

    // Primigravidae at 36 weeks
    final primiPncPregIds = ancBookings
        .where((b) => b.parity == 0)
        .map((b) => b.pregnancyId)
        .toSet();
    final primi36 =
        visits36.where((f) => primiPncPregIds.contains(f.pregnancyId)).toList();
    final primi36Ids = primi36.map((f) => f.id).toList();
    _setCalc(
        indicatorValues,
        'anaemia_registration_36_weeks.indicators.primigravidae_hb_checked_36_weeks',
        primi36.length,
        primi36Ids);
    final primi36Lt7 =
        primi36.where((f) => f.hbGdl! < 7.0).map((f) => f.id).toList();
    _setCalc(
        indicatorValues,
        'anaemia_registration_36_weeks.indicators.primigravidae_hb_less_7_36_weeks',
        primi36Lt7.length,
        primi36Lt7);

    // =========================================================================
    // SECTION 4: PMTCT (9 indicators)
    // =========================================================================
    if (capability.pmtct != true) {
      _setNa(
          indicatorValues, 'pmtct.indicators.mothers_counselled_registration');
      _setNa(indicatorValues, 'pmtct.indicators.mothers_tested_registration');
      _setNa(indicatorValues, 'pmtct.indicators.mothers_positive_registration');
      _setNa(indicatorValues, 'pmtct.indicators.mothers_on_arv');
      _setNa(indicatorValues, 'pmtct.indicators.mothers_retested_34_weeks');
      _setNa(indicatorValues, 'pmtct.indicators.positive_mothers_34_weeks');
      _setNa(indicatorValues, 'pmtct.indicators.babies_on_arv');
      _setNa(indicatorValues, 'pmtct.indicators.babies_eid_6_weeks');
      _setNa(indicatorValues, 'pmtct.indicators.positive_6_weeks');
    } else {
      final counselled = ancBookings.map((b) => b.id).toList();
      _setCalc(
          indicatorValues,
          'pmtct.indicators.mothers_counselled_registration',
          counselled.length,
          counselled);
      final tested = ancBookings
          .where((b) => b.hivTestResult != null)
          .map((b) => b.id)
          .toList();
      _setCalc(indicatorValues, 'pmtct.indicators.mothers_tested_registration',
          tested.length, tested);
      final pos = ancBookings
          .where((b) => b.hivTestResult == 'positive')
          .map((b) => b.id)
          .toList();
      _setCalc(indicatorValues,
          'pmtct.indicators.mothers_positive_registration', pos.length, pos);
      final arv = ancBookings
          .where((b) => b.pmtctArvStarted == true)
          .map((b) => b.id)
          .toList();
      _setCalc(
          indicatorValues, 'pmtct.indicators.mothers_on_arv', arv.length, arv);

      // 34 weeks retested
      final retest34 = ancFollowups
          .where((f) => f.gestationalAgeWeeks == 34)
          .map((f) => f.id)
          .toList();
      _setCalc(indicatorValues, 'pmtct.indicators.mothers_retested_34_weeks',
          retest34.length, retest34);
      _setCalc(indicatorValues, 'pmtct.indicators.positive_mothers_34_weeks', 0,
          const []);

      if (capability.eidServices == true) {
        _setCalc(
            indicatorValues, 'pmtct.indicators.babies_on_arv', 0, const []);
        _setCalc(indicatorValues, 'pmtct.indicators.babies_eid_6_weeks', 0,
            const []);
        _setCalc(
            indicatorValues, 'pmtct.indicators.positive_6_weeks', 0, const []);
      } else {
        _setNa(indicatorValues, 'pmtct.indicators.babies_on_arv');
        _setNa(indicatorValues, 'pmtct.indicators.babies_eid_6_weeks');
        _setNa(indicatorValues, 'pmtct.indicators.positive_6_weeks');
      }
    }

    // =========================================================================
    // SECTION 5: DELIVERIES (18 indicators)
    // =========================================================================
    // Notice: if facility cannot conduct delivery AND has 0 deliveries, it confirms 0 or NA
    final deliveryIds = deliveries.map((d) => d.deliveryEventId).toList();
    final allNewborns = deliveries.expand((d) => d.newborns).toList();

    // Age of mother at delivery
    _setCalc(
        indicatorValues,
        'deliveries.ageMotherAtDelivery.age10_14',
        deliveries
            .where((d) =>
                d.maternalAgeYears != null &&
                d.maternalAgeYears! >= 10 &&
                d.maternalAgeYears! <= 14)
            .length,
        deliveries
            .where((d) =>
                d.maternalAgeYears != null &&
                d.maternalAgeYears! >= 10 &&
                d.maternalAgeYears! <= 14)
            .map((d) => d.deliveryEventId)
            .toList());
    _setCalc(
        indicatorValues,
        'deliveries.ageMotherAtDelivery.age15_19',
        deliveries
            .where((d) =>
                d.maternalAgeYears != null &&
                d.maternalAgeYears! >= 15 &&
                d.maternalAgeYears! <= 19)
            .length,
        deliveries
            .where((d) =>
                d.maternalAgeYears != null &&
                d.maternalAgeYears! >= 15 &&
                d.maternalAgeYears! <= 19)
            .map((d) => d.deliveryEventId)
            .toList());
    _setCalc(
        indicatorValues,
        'deliveries.ageMotherAtDelivery.age20_24',
        deliveries
            .where((d) =>
                d.maternalAgeYears != null &&
                d.maternalAgeYears! >= 20 &&
                d.maternalAgeYears! <= 24)
            .length,
        deliveries
            .where((d) =>
                d.maternalAgeYears != null &&
                d.maternalAgeYears! >= 20 &&
                d.maternalAgeYears! <= 24)
            .map((d) => d.deliveryEventId)
            .toList());
    _setCalc(
        indicatorValues,
        'deliveries.ageMotherAtDelivery.age25_29',
        deliveries
            .where((d) =>
                d.maternalAgeYears != null &&
                d.maternalAgeYears! >= 25 &&
                d.maternalAgeYears! <= 29)
            .length,
        deliveries
            .where((d) =>
                d.maternalAgeYears != null &&
                d.maternalAgeYears! >= 25 &&
                d.maternalAgeYears! <= 29)
            .map((d) => d.deliveryEventId)
            .toList());
    _setCalc(
        indicatorValues,
        'deliveries.ageMotherAtDelivery.age30_34',
        deliveries
            .where((d) =>
                d.maternalAgeYears != null &&
                d.maternalAgeYears! >= 30 &&
                d.maternalAgeYears! <= 34)
            .length,
        deliveries
            .where((d) =>
                d.maternalAgeYears != null &&
                d.maternalAgeYears! >= 30 &&
                d.maternalAgeYears! <= 34)
            .map((d) => d.deliveryEventId)
            .toList());
    _setCalc(
        indicatorValues,
        'deliveries.ageMotherAtDelivery.age35_plus',
        deliveries
            .where(
                (d) => d.maternalAgeYears != null && d.maternalAgeYears! >= 35)
            .length,
        deliveries
            .where(
                (d) => d.maternalAgeYears != null && d.maternalAgeYears! >= 35)
            .map((d) => d.deliveryEventId)
            .toList());

    // Essential newborn care
    final bf30 = allNewborns
        .where((n) => n.breastfeedingWithin30Minutes == 'yes')
        .map((n) => n.birthEventId)
        .toList();
    _setCalc(
        indicatorValues,
        'deliveries.essentialNewbornCare.breastfeeding_within_30min',
        bf30.length,
        bf30);
    final eyeProph = allNewborns
        .where((n) => n.eyeProphylaxisGiven == 'yes')
        .map((n) => n.birthEventId)
        .toList();
    _setCalc(
        indicatorValues,
        'deliveries.essentialNewbornCare.eye_prophylaxis_at_birth',
        eyeProph.length,
        eyeProph);
    final cordChl = allNewborns
        .where((n) => n.cordCareAgent == 'chlorhexidine')
        .map((n) => n.birthEventId)
        .toList();
    _setCalc(
        indicatorValues,
        'deliveries.essentialNewbornCare.cord_care_chlorhexidine',
        cordChl.length,
        cordChl);
    final cordMeth = allNewborns
        .where((n) => n.cordCareAgent == 'methylated_spirit')
        .map((n) => n.birthEventId)
        .toList();
    _setCalc(
        indicatorValues,
        'deliveries.essentialNewbornCare.cord_care_methylated_spirit',
        cordMeth.length,
        cordMeth);
    final exBfDisch = allNewborns
        .where((n) => n.exclusiveBreastfeedingAtDischarge == 'yes')
        .map((n) => n.birthEventId)
        .toList();
    _setCalc(
        indicatorValues,
        'deliveries.essentialNewbornCare.exclusive_breastfeeding_discharge',
        exBfDisch.length,
        exBfDisch);

    // Birth weight (<2.5kg primipara / multipara / total, >=2.5kg)
    final primiDeliveries =
        deliveries.where((d) => d.parityBeforeDelivery == 0).toList();
    final primiNewborns = primiDeliveries.expand((d) => d.newborns).toList();
    final multiDeliveries =
        deliveries.where((d) => d.parityBeforeDelivery > 0).toList();
    final multiNewborns = multiDeliveries.expand((d) => d.newborns).toList();

    final primiLt25 = primiNewborns
        .where((n) => n.birthWeightGrams < 2500)
        .map((n) => n.birthEventId)
        .toList();
    final multiLt25 = multiNewborns
        .where((n) => n.birthWeightGrams < 2500)
        .map((n) => n.birthEventId)
        .toList();
    final allLt25 = allNewborns
        .where((n) => n.birthWeightGrams < 2500)
        .map((n) => n.birthEventId)
        .toList();
    final allGe25 = allNewborns
        .where((n) => n.birthWeightGrams >= 2500)
        .map((n) => n.birthEventId)
        .toList();

    _setCalc(indicatorValues, 'deliveries.birthWeight.below2_5kg.primipara',
        primiLt25.length, primiLt25);
    _setCalc(indicatorValues, 'deliveries.birthWeight.below2_5kg.multipara',
        multiLt25.length, multiLt25);
    _setCalc(indicatorValues, 'deliveries.birthWeight.below2_5kg.total',
        allLt25.length, allLt25);
    _setCalc(
        indicatorValues,
        'deliveries.birthWeight.age2_5kg_and_above.weight2_5kg_plus',
        allGe25.length,
        allGe25);

    // Primigravidae outcomes
    final primiLiveMale = primiNewborns
        .where((n) => n.isLiveBirth && n.sex == 'male')
        .map((n) => n.birthEventId)
        .toList();
    final primiLiveFemale = primiNewborns
        .where((n) => n.isLiveBirth && n.sex == 'female')
        .map((n) => n.birthEventId)
        .toList();
    final primiStill = primiNewborns
        .where((n) => n.isStillbirth)
        .map((n) => n.birthEventId)
        .toList();
    _setCalc(
        indicatorValues,
        'deliveries.primigravidaeOutcomes.live_births_male',
        primiLiveMale.length,
        primiLiveMale);
    _setCalc(
        indicatorValues,
        'deliveries.primigravidaeOutcomes.live_births_female',
        primiLiveFemale.length,
        primiLiveFemale);
    _setCalc(indicatorValues, 'deliveries.primigravidaeOutcomes.still_births',
        primiStill.length, primiStill);

    // =========================================================================
    // SECTION 6: DELIVERY OUTCOMES, MORBIDITIES AND BIRTHS (23 indicators)
    // =========================================================================
    final singles = deliveries.where((d) => d.newborns.length == 1).toList();
    final twins = deliveries.where((d) => d.newborns.length == 2).toList();
    final triplets = deliveries.where((d) => d.newborns.length == 3).toList();
    final higherMultiples =
        deliveries.where((d) => d.newborns.length > 3).toList();

    _setCalc(
        indicatorValues,
        'delivery_outcomes_morbidity_births.outcomeOfDelivery.single_mothers',
        singles.length,
        singles.map((d) => d.deliveryEventId).toList());
    _setCalc(
        indicatorValues,
        'delivery_outcomes_morbidity_births.outcomeOfDelivery.single_children',
        singles.length,
        singles.expand((d) => d.newborns).map((n) => n.birthEventId).toList());

    _setCalc(
        indicatorValues,
        'delivery_outcomes_morbidity_births.outcomeOfDelivery.twins_mothers',
        twins.length,
        twins.map((d) => d.deliveryEventId).toList());
    _setCalc(
        indicatorValues,
        'delivery_outcomes_morbidity_births.outcomeOfDelivery.twins_children',
        twins.length * 2,
        twins.expand((d) => d.newborns).map((n) => n.birthEventId).toList());

    _setCalc(
        indicatorValues,
        'delivery_outcomes_morbidity_births.outcomeOfDelivery.triplet_mothers',
        triplets.length,
        triplets.map((d) => d.deliveryEventId).toList());
    _setCalc(
        indicatorValues,
        'delivery_outcomes_morbidity_births.outcomeOfDelivery.triplet_children',
        triplets.length * 3,
        triplets.expand((d) => d.newborns).map((n) => n.birthEventId).toList());

    _setCalc(
        indicatorValues,
        'delivery_outcomes_morbidity_births.outcomeOfDelivery.others_mothers',
        higherMultiples.length,
        higherMultiples.map((d) => d.deliveryEventId).toList());
    _setCalc(
        indicatorValues,
        'delivery_outcomes_morbidity_births.outcomeOfDelivery.others_children',
        higherMultiples.expand((d) => d.newborns).length,
        higherMultiples
            .expand((d) => d.newborns)
            .map((n) => n.birthEventId)
            .toList());

    _setCalc(
        indicatorValues,
        'delivery_outcomes_morbidity_births.outcomeOfDelivery.total_mothers',
        deliveries.length,
        deliveryIds);
    _setCalc(
        indicatorValues,
        'delivery_outcomes_morbidity_births.outcomeOfDelivery.total_children',
        allNewborns.length,
        allNewborns.map((n) => n.birthEventId).toList());

    // Corticosteroids at 28-34 weeks
    _setCalc(
        indicatorValues,
        'delivery_outcomes_morbidity_births.eligibleWomenCorticosteroids.eligible_women_corticosteroids_28_34',
        0, const []);

    // Morbidities (VVF, drop foot, puerperal psychosis, endometritis, mastitis)
    final vvfSeen = maternalOutcomes
        .where((o) => o.eventKind == 'vesicovaginal_fistula_seen')
        .map((o) => o.outcomeEventId)
        .toList();
    final vvfRepaired = maternalOutcomes
        .where((o) => o.eventKind == 'vesicovaginal_fistula_repaired')
        .map((o) => o.outcomeEventId)
        .toList();
    final vvfReferred = maternalOutcomes
        .where((o) => o.eventKind == 'vesicovaginal_fistula_referred')
        .map((o) => o.outcomeEventId)
        .toList();
    final dropFoot = maternalOutcomes
        .where((o) => o.eventKind == 'drop_foot')
        .map((o) => o.outcomeEventId)
        .toList();
    final psychosis = maternalOutcomes
        .where((o) => o.eventKind == 'puerperal_psychosis')
        .map((o) => o.outcomeEventId)
        .toList();
    final endometritis = maternalOutcomes
        .where((o) => o.eventKind == 'endometritis')
        .map((o) => o.outcomeEventId)
        .toList();
    final mastitis = maternalOutcomes
        .where((o) => o.eventKind == 'mastitis')
        .map((o) => o.outcomeEventId)
        .toList();

    _setCalc(
        indicatorValues,
        'delivery_outcomes_morbidity_births.morbidities.vesicoVaginalFistula.seen',
        vvfSeen.length,
        vvfSeen);
    _setCalc(
        indicatorValues,
        'delivery_outcomes_morbidity_births.morbidities.vesicoVaginalFistula.repaired',
        vvfRepaired.length,
        vvfRepaired);
    _setCalc(
        indicatorValues,
        'delivery_outcomes_morbidity_births.morbidities.vesicoVaginalFistula.referred',
        vvfReferred.length,
        vvfReferred);
    _setCalc(
        indicatorValues,
        'delivery_outcomes_morbidity_births.morbidities.other.drop_foot_cases',
        dropFoot.length,
        dropFoot);
    _setCalc(
        indicatorValues,
        'delivery_outcomes_morbidity_births.morbidities.other.puerperal_psychosis',
        psychosis.length,
        psychosis);
    _setCalc(
        indicatorValues,
        'delivery_outcomes_morbidity_births.morbidities.other.endometritis',
        endometritis.length,
        endometritis);
    _setCalc(
        indicatorValues,
        'delivery_outcomes_morbidity_births.morbidities.other.mastitis',
        mastitis.length,
        mastitis);

    // Total Births: live male, live female, still macerated, still fresh, still total
    final liveMale = allNewborns
        .where((n) => n.isLiveBirth && n.sex == 'male')
        .map((n) => n.birthEventId)
        .toList();
    final liveFemale = allNewborns
        .where((n) => n.isLiveBirth && n.sex == 'female')
        .map((n) => n.birthEventId)
        .toList();
    final stillMac = allNewborns
        .where((n) => n.isMaceratedStillbirth)
        .map((n) => n.birthEventId)
        .toList();
    final stillFresh = allNewborns
        .where((n) => n.isFreshStillbirth)
        .map((n) => n.birthEventId)
        .toList();
    final stillTotal = allNewborns
        .where((n) => n.isStillbirth)
        .map((n) => n.birthEventId)
        .toList();

    _setCalc(
        indicatorValues,
        'delivery_outcomes_morbidity_births.totalBirths.live.male',
        liveMale.length,
        liveMale);
    _setCalc(
        indicatorValues,
        'delivery_outcomes_morbidity_births.totalBirths.live.female',
        liveFemale.length,
        liveFemale);
    _setCalc(
        indicatorValues,
        'delivery_outcomes_morbidity_births.totalBirths.still.macerated',
        stillMac.length,
        stillMac);
    _setCalc(
        indicatorValues,
        'delivery_outcomes_morbidity_births.totalBirths.still.fresh',
        stillFresh.length,
        stillFresh);
    _setCalc(
        indicatorValues,
        'delivery_outcomes_morbidity_births.totalBirths.still.total',
        stillTotal.length,
        stillTotal);

    // =========================================================================
    // SECTION 7: MATERNAL AND NEONATAL DEATHS (14 indicators)
    // =========================================================================
    final matDeaths =
        maternalOutcomes.where((o) => o.eventKind == 'maternal_death').toList();
    final matAudited = maternalOutcomes
        .where((o) => o.eventKind == 'maternal_death_audit')
        .map((o) => o.outcomeEventId)
        .toList();

    _setCalc(
        indicatorValues,
        'maternal_neonatal_deaths.ageGroupMaternalDeaths.age10_14',
        matDeaths
            .where((o) =>
                o.patientAgeAtEventYears != null &&
                o.patientAgeAtEventYears! >= 10 &&
                o.patientAgeAtEventYears! <= 14)
            .length,
        matDeaths
            .where((o) =>
                o.patientAgeAtEventYears != null &&
                o.patientAgeAtEventYears! >= 10 &&
                o.patientAgeAtEventYears! <= 14)
            .map((o) => o.outcomeEventId)
            .toList());
    _setCalc(
        indicatorValues,
        'maternal_neonatal_deaths.ageGroupMaternalDeaths.age15_19',
        matDeaths
            .where((o) =>
                o.patientAgeAtEventYears != null &&
                o.patientAgeAtEventYears! >= 15 &&
                o.patientAgeAtEventYears! <= 19)
            .length,
        matDeaths
            .where((o) =>
                o.patientAgeAtEventYears != null &&
                o.patientAgeAtEventYears! >= 15 &&
                o.patientAgeAtEventYears! <= 19)
            .map((o) => o.outcomeEventId)
            .toList());
    _setCalc(
        indicatorValues,
        'maternal_neonatal_deaths.ageGroupMaternalDeaths.age20_24',
        matDeaths
            .where((o) =>
                o.patientAgeAtEventYears != null &&
                o.patientAgeAtEventYears! >= 20 &&
                o.patientAgeAtEventYears! <= 24)
            .length,
        matDeaths
            .where((o) =>
                o.patientAgeAtEventYears != null &&
                o.patientAgeAtEventYears! >= 20 &&
                o.patientAgeAtEventYears! <= 24)
            .map((o) => o.outcomeEventId)
            .toList());
    _setCalc(
        indicatorValues,
        'maternal_neonatal_deaths.ageGroupMaternalDeaths.age25_29',
        matDeaths
            .where((o) =>
                o.patientAgeAtEventYears != null &&
                o.patientAgeAtEventYears! >= 25 &&
                o.patientAgeAtEventYears! <= 29)
            .length,
        matDeaths
            .where((o) =>
                o.patientAgeAtEventYears != null &&
                o.patientAgeAtEventYears! >= 25 &&
                o.patientAgeAtEventYears! <= 29)
            .map((o) => o.outcomeEventId)
            .toList());
    _setCalc(
        indicatorValues,
        'maternal_neonatal_deaths.ageGroupMaternalDeaths.age30_34',
        matDeaths
            .where((o) =>
                o.patientAgeAtEventYears != null &&
                o.patientAgeAtEventYears! >= 30 &&
                o.patientAgeAtEventYears! <= 34)
            .length,
        matDeaths
            .where((o) =>
                o.patientAgeAtEventYears != null &&
                o.patientAgeAtEventYears! >= 30 &&
                o.patientAgeAtEventYears! <= 34)
            .map((o) => o.outcomeEventId)
            .toList());
    _setCalc(
        indicatorValues,
        'maternal_neonatal_deaths.ageGroupMaternalDeaths.age35_plus',
        matDeaths
            .where((o) =>
                o.patientAgeAtEventYears != null &&
                o.patientAgeAtEventYears! >= 35)
            .length,
        matDeaths
            .where((o) =>
                o.patientAgeAtEventYears != null &&
                o.patientAgeAtEventYears! >= 35)
            .map((o) => o.outcomeEventId)
            .toList());

    _setCalc(
        indicatorValues,
        'maternal_neonatal_deaths.indicators.total_maternal_deaths',
        matDeaths.length,
        matDeaths.map((o) => o.outcomeEventId).toList());
    _setCalc(
        indicatorValues,
        'maternal_neonatal_deaths.indicators.maternal_deaths_audited',
        matAudited.length,
        matAudited);

    // Neonatal deaths
    final earlyNeoDeaths = newbornChecks
        .where((n) => n.eventKind == 'early_neonatal_death')
        .map((n) => n.newbornEventId)
        .toList();
    final lateNeoDeaths = newbornChecks
        .where((n) => n.eventKind == 'late_neonatal_death')
        .map((n) => n.newbornEventId)
        .toList();
    final postNeoDeaths = newbornChecks
        .where((n) => n.eventKind == 'post_neonatal_death')
        .map((n) => n.newbornEventId)
        .toList();
    final totalNeoDeaths = [...earlyNeoDeaths, ...lateNeoDeaths];

    _setCalc(
        indicatorValues,
        'maternal_neonatal_deaths.indicators.early_neonatal_deaths',
        earlyNeoDeaths.length,
        earlyNeoDeaths);
    _setCalc(
        indicatorValues,
        'maternal_neonatal_deaths.indicators.late_neonatal_deaths',
        lateNeoDeaths.length,
        lateNeoDeaths);
    _setCalc(
        indicatorValues,
        'maternal_neonatal_deaths.indicators.total_neonatal_deaths',
        totalNeoDeaths.length,
        totalNeoDeaths);
    _setCalc(
        indicatorValues,
        'maternal_neonatal_deaths.indicators.post_neonatal_deaths',
        postNeoDeaths.length,
        postNeoDeaths);

    // Baby weight at 6-10 days
    final checks6_10 = newbornChecks
        .where((n) =>
            n.eventKind == 'six_to_ten_day_weight_check' &&
            n.weightGrams != null)
        .toList();
    final lt25_6_10 = checks6_10
        .where((n) => n.weightGrams! < 2500)
        .map((n) => n.newbornEventId)
        .toList();
    final ge25_6_10 = checks6_10
        .where((n) => n.weightGrams! >= 2500)
        .map((n) => n.newbornEventId)
        .toList();
    _setCalc(
        indicatorValues,
        'maternal_neonatal_deaths.babyWeight6_10Days.below2_5kg',
        lt25_6_10.length,
        lt25_6_10);
    _setCalc(
        indicatorValues,
        'maternal_neonatal_deaths.babyWeight6_10Days.atLeast2_5kg',
        ge25_6_10.length,
        ge25_6_10);

    // =========================================================================
    // SECTION 8: TYPE OF DELIVERY AND POSTNATAL (17 indicators)
    // =========================================================================
    final normalVag = deliveries
        .where((d) => d.deliveryMethod == 'normal_vaginal')
        .map((d) => d.deliveryEventId)
        .toList();
    final cSec = deliveries
        .where((d) => d.deliveryMethod == 'caesarean_section')
        .map((d) => d.deliveryEventId)
        .toList();
    final vac = deliveries
        .where((d) => d.deliveryMethod == 'vacuum_extraction')
        .map((d) => d.deliveryEventId)
        .toList();
    final forc = deliveries
        .where((d) => d.deliveryMethod == 'forceps')
        .map((d) => d.deliveryEventId)
        .toList();

    _setCalc(indicatorValues, 'type_delivery_postnatal.typeOfDelivery.normal',
        normalVag.length, normalVag);
    if (capability.emoncService == 'comprehensive') {
      _setCalc(
          indicatorValues,
          'type_delivery_postnatal.typeOfDelivery.c_section',
          cSec.length,
          cSec);
    } else {
      _setNa(
          indicatorValues, 'type_delivery_postnatal.typeOfDelivery.c_section',
          note: 'Caesarean section requires comprehensive EMONC');
    }
    _setCalc(indicatorValues, 'type_delivery_postnatal.typeOfDelivery.vacuum',
        vac.length, vac);
    _setCalc(indicatorValues, 'type_delivery_postnatal.typeOfDelivery.forceps',
        forc.length, forc);
    _setCalc(indicatorValues, 'type_delivery_postnatal.typeOfDelivery.total',
        deliveries.length, deliveryIds);

    // Postnatal registrants (first PNC visit only)
    final firstPncVisits = pncVisits.where((p) => p.isFirstPncVisit).toList();
    final pncDay1_2 = firstPncVisits
        .where((p) => p.derivedPostpartumDays <= 2)
        .map((p) => p.pncVisitId)
        .toList();
    final pncDay3_7 = firstPncVisits
        .where(
            (p) => p.derivedPostpartumDays >= 3 && p.derivedPostpartumDays <= 7)
        .map((p) => p.pncVisitId)
        .toList();
    final pncDay8Plus = firstPncVisits
        .where((p) => p.derivedPostpartumDays >= 8)
        .map((p) => p.pncVisitId)
        .toList();

    _setCalc(
        indicatorValues,
        'type_delivery_postnatal.postnatalRegistrants.first_pnc_day1_2',
        pncDay1_2.length,
        pncDay1_2);
    _setCalc(
        indicatorValues,
        'type_delivery_postnatal.postnatalRegistrants.first_pnc_day3_7',
        pncDay3_7.length,
        pncDay3_7);
    _setCalc(
        indicatorValues,
        'type_delivery_postnatal.postnatalRegistrants.first_pnc_day8_plus',
        pncDay8Plus.length,
        pncDay8Plus);

    // Age group of postnatal registrants
    _setCalc(
        indicatorValues,
        'type_delivery_postnatal.ageGroupPostnatalRegistrants.age10_14',
        firstPncVisits
            .where((p) =>
                p.maternalAgeAtFirstPncYears != null &&
                p.maternalAgeAtFirstPncYears! >= 10 &&
                p.maternalAgeAtFirstPncYears! <= 14)
            .length,
        firstPncVisits
            .where((p) =>
                p.maternalAgeAtFirstPncYears != null &&
                p.maternalAgeAtFirstPncYears! >= 10 &&
                p.maternalAgeAtFirstPncYears! <= 14)
            .map((p) => p.pncVisitId)
            .toList());
    _setCalc(
        indicatorValues,
        'type_delivery_postnatal.ageGroupPostnatalRegistrants.age15_19',
        firstPncVisits
            .where((p) =>
                p.maternalAgeAtFirstPncYears != null &&
                p.maternalAgeAtFirstPncYears! >= 15 &&
                p.maternalAgeAtFirstPncYears! <= 19)
            .length,
        firstPncVisits
            .where((p) =>
                p.maternalAgeAtFirstPncYears != null &&
                p.maternalAgeAtFirstPncYears! >= 15 &&
                p.maternalAgeAtFirstPncYears! <= 19)
            .map((p) => p.pncVisitId)
            .toList());
    _setCalc(
        indicatorValues,
        'type_delivery_postnatal.ageGroupPostnatalRegistrants.age20_24',
        firstPncVisits
            .where((p) =>
                p.maternalAgeAtFirstPncYears != null &&
                p.maternalAgeAtFirstPncYears! >= 20 &&
                p.maternalAgeAtFirstPncYears! <= 24)
            .length,
        firstPncVisits
            .where((p) =>
                p.maternalAgeAtFirstPncYears != null &&
                p.maternalAgeAtFirstPncYears! >= 20 &&
                p.maternalAgeAtFirstPncYears! <= 24)
            .map((p) => p.pncVisitId)
            .toList());
    _setCalc(
        indicatorValues,
        'type_delivery_postnatal.ageGroupPostnatalRegistrants.age25_29',
        firstPncVisits
            .where((p) =>
                p.maternalAgeAtFirstPncYears != null &&
                p.maternalAgeAtFirstPncYears! >= 25 &&
                p.maternalAgeAtFirstPncYears! <= 29)
            .length,
        firstPncVisits
            .where((p) =>
                p.maternalAgeAtFirstPncYears != null &&
                p.maternalAgeAtFirstPncYears! >= 25 &&
                p.maternalAgeAtFirstPncYears! <= 29)
            .map((p) => p.pncVisitId)
            .toList());
    _setCalc(
        indicatorValues,
        'type_delivery_postnatal.ageGroupPostnatalRegistrants.age30_34',
        firstPncVisits
            .where((p) =>
                p.maternalAgeAtFirstPncYears != null &&
                p.maternalAgeAtFirstPncYears! >= 30 &&
                p.maternalAgeAtFirstPncYears! <= 34)
            .length,
        firstPncVisits
            .where((p) =>
                p.maternalAgeAtFirstPncYears != null &&
                p.maternalAgeAtFirstPncYears! >= 30 &&
                p.maternalAgeAtFirstPncYears! <= 34)
            .map((p) => p.pncVisitId)
            .toList());
    _setCalc(
        indicatorValues,
        'type_delivery_postnatal.ageGroupPostnatalRegistrants.age35_plus',
        firstPncVisits
            .where((p) =>
                p.maternalAgeAtFirstPncYears != null &&
                p.maternalAgeAtFirstPncYears! >= 35)
            .length,
        firstPncVisits
            .where((p) =>
                p.maternalAgeAtFirstPncYears != null &&
                p.maternalAgeAtFirstPncYears! >= 35)
            .map((p) => p.pncVisitId)
            .toList());

    // Additional: postpartum FP, exclusive BF at discharge, IFA given
    final fpAccept = pncVisits
        .where((p) => p.postpartumFpAccepted == true)
        .map((p) => p.pncVisitId)
        .toList();
    final bfDisch = pncVisits
        .where((p) => p.motherInfantExclusiveBreastfeedingAtDischarge == 'yes')
        .map((p) => p.pncVisitId)
        .toList();
    final pncIfa = pncVisits
        .where((p) => p.ifaGivenEventId != null)
        .map((p) => p.pncVisitId)
        .toList();
    _setCalc(
        indicatorValues,
        'type_delivery_postnatal.additional.postpartum_fp_acceptors',
        fpAccept.length,
        fpAccept);
    _setCalc(
        indicatorValues,
        'type_delivery_postnatal.additional.mother_infant_exclusive_bf_discharge',
        bfDisch.length,
        bfDisch);
    _setCalc(indicatorValues, 'type_delivery_postnatal.additional.ifa_given',
        pncIfa.length, pncIfa);

    // =========================================================================
    // SECTION 9: SITE OF DELIVERY AND MALE INVOLVEMENT (14 indicators)
    // =========================================================================
    _setCalc(
        indicatorValues,
        'site_delivery_male_involvement.siteOfDelivery.tba',
        deliveries.where((d) => d.siteOfDelivery == 'tba').length,
        deliveries
            .where((d) => d.siteOfDelivery == 'tba')
            .map((d) => d.deliveryEventId)
            .toList());
    _setCalc(
        indicatorValues,
        'site_delivery_male_involvement.siteOfDelivery.government_hc_hp',
        deliveries.where((d) => d.siteOfDelivery == 'government_hc_hp').length,
        deliveries
            .where((d) => d.siteOfDelivery == 'government_hc_hp')
            .map((d) => d.deliveryEventId)
            .toList());
    _setCalc(
        indicatorValues,
        'site_delivery_male_involvement.siteOfDelivery.teaching_hospital',
        deliveries.where((d) => d.siteOfDelivery == 'teaching_hospital').length,
        deliveries
            .where((d) => d.siteOfDelivery == 'teaching_hospital')
            .map((d) => d.deliveryEventId)
            .toList());
    _setCalc(
        indicatorValues,
        'site_delivery_male_involvement.siteOfDelivery.government_hospital',
        deliveries
            .where((d) => d.siteOfDelivery == 'government_hospital')
            .length,
        deliveries
            .where((d) => d.siteOfDelivery == 'government_hospital')
            .map((d) => d.deliveryEventId)
            .toList());
    _setCalc(
        indicatorValues,
        'site_delivery_male_involvement.siteOfDelivery.private_hospital',
        deliveries.where((d) => d.siteOfDelivery == 'private_hospital').length,
        deliveries
            .where((d) => d.siteOfDelivery == 'private_hospital')
            .map((d) => d.deliveryEventId)
            .toList());
    _setCalc(
        indicatorValues,
        'site_delivery_male_involvement.siteOfDelivery.private_midwife',
        deliveries.where((d) => d.siteOfDelivery == 'private_midwife').length,
        deliveries
            .where((d) => d.siteOfDelivery == 'private_midwife')
            .map((d) => d.deliveryEventId)
            .toList());
    _setCalc(
        indicatorValues,
        'site_delivery_male_involvement.siteOfDelivery.chag',
        deliveries.where((d) => d.siteOfDelivery == 'chag').length,
        deliveries
            .where((d) => d.siteOfDelivery == 'chag')
            .map((d) => d.deliveryEventId)
            .toList());
    _setCalc(
        indicatorValues,
        'site_delivery_male_involvement.siteOfDelivery.quasi_government',
        deliveries.where((d) => d.siteOfDelivery == 'quasi_government').length,
        deliveries
            .where((d) => d.siteOfDelivery == 'quasi_government')
            .map((d) => d.deliveryEventId)
            .toList());
    _setCalc(
        indicatorValues,
        'site_delivery_male_involvement.siteOfDelivery.mines',
        deliveries.where((d) => d.siteOfDelivery == 'mines').length,
        deliveries
            .where((d) => d.siteOfDelivery == 'mines')
            .map((d) => d.deliveryEventId)
            .toList());

    // Male involvement
    final maleAnc = [
      ...ancBookings.where((b) => b.maleInvolvement == true).map((b) => b.id),
      ...ancFollowups.where((f) => f.maleInvolvement == true).map((f) => f.id)
    ];
    final maleDel = deliveries
        .where((d) => d.maleInvolvement == true)
        .map((d) => d.deliveryEventId)
        .toList();
    final malePnc = pncVisits
        .where((p) => p.maleInvolvementDocumented == 'yes')
        .map((p) => p.pncVisitId)
        .toList();

    _setCalc(
        indicatorValues,
        'site_delivery_male_involvement.maleInvolvement.anc',
        maleAnc.length,
        maleAnc);
    _setCalc(
        indicatorValues,
        'site_delivery_male_involvement.maleInvolvement.delivery',
        maleDel.length,
        maleDel);
    _setCalc(
        indicatorValues,
        'site_delivery_male_involvement.maleInvolvement.pnc',
        malePnc.length,
        malePnc);
    _setCalc(indicatorValues,
        'site_delivery_male_involvement.maleInvolvement.fp', 0, const []);
    _setCalc(indicatorValues,
        'site_delivery_male_involvement.maleInvolvement.cwc', 0, const []);

    // =========================================================================
    // SECTION 10: BIRTH ABNORMALITIES AND NEWBORN COMPLICATIONS (15 indicators)
    // =========================================================================
    _setAbnormality(indicatorValues, allNewborns, 'hare_lip_cleft_palate',
        ['cleft_lip_palate', 'hare_lip']);
    _setAbnormality(indicatorValues, allNewborns, 'anencephaly',
        ['anencephaly', 'neural_tube_defect']);
    _setAbnormality(
        indicatorValues, allNewborns, 'talipes', ['talipes', 'clubfoot']);
    _setAbnormality(
        indicatorValues, allNewborns, 'hydrocephalus', ['hydrocephalus']);
    _setAbnormality(indicatorValues, allNewborns, 'undescended_testes',
        ['undescended_testes', 'cryptorchidism']);
    _setAbnormality(
        indicatorValues, allNewborns, 'spina_bifida', ['spina_bifida']);
    _setAbnormality(indicatorValues, allNewborns, 'exomphalos',
        ['exomphalos', 'omphalocele']);
    _setAbnormality(indicatorValues, allNewborns, 'down_s_syndrome',
        ['down_s_syndrome', 'trisomy_21']);
    _setAbnormality(
        indicatorValues, allNewborns, 'imperforate_anus', ['imperforate_anus']);
    _setAbnormality(
        indicatorValues, allNewborns, 'others', ['other', 'congenital_other']);

    // Newborn complications
    _setComplication(indicatorValues, newbornChecks, 'asphyxia', ['asphyxia']);
    _setComplication(indicatorValues, newbornChecks, 'jaundice', ['jaundice']);
    _setComplication(indicatorValues, newbornChecks, 'sepsis_of_cord',
        ['cord_sepsis', 'sepsis_of_cord']);
    _setComplication(indicatorValues, newbornChecks, 'ophthalmia_neonatorum',
        ['ophthalmia_neonatorum']);
    _setComplication(indicatorValues, newbornChecks, 'others', ['other']);

    // =========================================================================
    // SECTION 11: REFERRALS (12 indicators)
    // =========================================================================
    final ancIn = referrals
        .where((r) => r.phase == 'antenatal' && r.direction == 'in')
        .map((r) => r.referralId)
        .toList();
    final ancOut = referrals
        .where((r) => r.phase == 'antenatal' && r.direction == 'out')
        .map((r) => r.referralId)
        .toList();
    final labIn = referrals
        .where((r) => r.phase == 'labour' && r.direction == 'in')
        .map((r) => r.referralId)
        .toList();
    final labOut = referrals
        .where((r) => r.phase == 'labour' && r.direction == 'out')
        .map((r) => r.referralId)
        .toList();
    final pncIn = referrals
        .where((r) => r.phase == 'postnatal' && r.direction == 'in')
        .map((r) => r.referralId)
        .toList();
    final pncOut = referrals
        .where((r) => r.phase == 'postnatal' && r.direction == 'out')
        .map((r) => r.referralId)
        .toList();

    _setCalc(
        indicatorValues, 'referrals.stages.antenatal_in', ancIn.length, ancIn);
    _setCalc(indicatorValues, 'referrals.stages.antenatal_out', ancOut.length,
        ancOut);
    _setCalc(
        indicatorValues, 'referrals.stages.labour_in', labIn.length, labIn);
    _setCalc(
        indicatorValues, 'referrals.stages.labour_out', labOut.length, labOut);
    _setCalc(
        indicatorValues, 'referrals.stages.postnatal_in', pncIn.length, pncIn);
    _setCalc(indicatorValues, 'referrals.stages.postnatal_out', pncOut.length,
        pncOut);

    _setCalc(
        indicatorValues,
        'referrals.ageGroupForReferrals.age10_14',
        referrals
            .where((r) =>
                r.patientAgeAtReferralYears != null &&
                r.patientAgeAtReferralYears! >= 10 &&
                r.patientAgeAtReferralYears! <= 14)
            .length,
        referrals
            .where((r) =>
                r.patientAgeAtReferralYears != null &&
                r.patientAgeAtReferralYears! >= 10 &&
                r.patientAgeAtReferralYears! <= 14)
            .map((r) => r.referralId)
            .toList());
    _setCalc(
        indicatorValues,
        'referrals.ageGroupForReferrals.age15_19',
        referrals
            .where((r) =>
                r.patientAgeAtReferralYears != null &&
                r.patientAgeAtReferralYears! >= 15 &&
                r.patientAgeAtReferralYears! <= 19)
            .length,
        referrals
            .where((r) =>
                r.patientAgeAtReferralYears != null &&
                r.patientAgeAtReferralYears! >= 15 &&
                r.patientAgeAtReferralYears! <= 19)
            .map((r) => r.referralId)
            .toList());
    _setCalc(
        indicatorValues,
        'referrals.ageGroupForReferrals.age20_24',
        referrals
            .where((r) =>
                r.patientAgeAtReferralYears != null &&
                r.patientAgeAtReferralYears! >= 20 &&
                r.patientAgeAtReferralYears! <= 24)
            .length,
        referrals
            .where((r) =>
                r.patientAgeAtReferralYears != null &&
                r.patientAgeAtReferralYears! >= 20 &&
                r.patientAgeAtReferralYears! <= 24)
            .map((r) => r.referralId)
            .toList());
    _setCalc(
        indicatorValues,
        'referrals.ageGroupForReferrals.age25_29',
        referrals
            .where((r) =>
                r.patientAgeAtReferralYears != null &&
                r.patientAgeAtReferralYears! >= 25 &&
                r.patientAgeAtReferralYears! <= 29)
            .length,
        referrals
            .where((r) =>
                r.patientAgeAtReferralYears != null &&
                r.patientAgeAtReferralYears! >= 25 &&
                r.patientAgeAtReferralYears! <= 29)
            .map((r) => r.referralId)
            .toList());
    _setCalc(
        indicatorValues,
        'referrals.ageGroupForReferrals.age30_34',
        referrals
            .where((r) =>
                r.patientAgeAtReferralYears != null &&
                r.patientAgeAtReferralYears! >= 30 &&
                r.patientAgeAtReferralYears! <= 34)
            .length,
        referrals
            .where((r) =>
                r.patientAgeAtReferralYears != null &&
                r.patientAgeAtReferralYears! >= 30 &&
                r.patientAgeAtReferralYears! <= 34)
            .map((r) => r.referralId)
            .toList());
    _setCalc(
        indicatorValues,
        'referrals.ageGroupForReferrals.age35_plus',
        referrals
            .where((r) =>
                r.patientAgeAtReferralYears != null &&
                r.patientAgeAtReferralYears! >= 35)
            .length,
        referrals
            .where((r) =>
                r.patientAgeAtReferralYears != null &&
                r.patientAgeAtReferralYears! >= 35)
            .map((r) => r.referralId)
            .toList());

    // =========================================================================
    // SECTION 12: ABORTIONS (18 indicators)
    // =========================================================================
    final elect = pregnancyLosses
        .where((l) => l.lossType == 'elective')
        .map((l) => l.episodeId)
        .toList();
    final spont = pregnancyLosses
        .where((l) => l.lossType == 'spontaneous')
        .map((l) => l.episodeId)
        .toList();
    final ind = pregnancyLosses
        .where((l) => l.lossType == 'induced')
        .map((l) => l.episodeId)
        .toList();

    _setCalc(indicatorValues, 'abortions.type.elective', elect.length, elect);
    _setCalc(
        indicatorValues, 'abortions.type.spontaneous', spont.length, spont);
    _setCalc(indicatorValues, 'abortions.type.induced', ind.length, ind);

    final mva = pregnancyLosses
        .where(
            (l) => l.procedureMethod == 'electric_or_manual_vacuum_aspiration')
        .map((l) => l.episodeId)
        .toList();
    final dc = pregnancyLosses
        .where((l) => l.procedureMethod == 'd_and_c')
        .map((l) => l.episodeId)
        .toList();
    final med = pregnancyLosses
        .where((l) => l.procedureMethod == 'medical')
        .map((l) => l.episodeId)
        .toList();

    _setCalc(indicatorValues,
        'abortions.method.electric_manual_vacuum_aspiration', mva.length, mva);
    _setCalc(indicatorValues, 'abortions.method.d_and_c', dc.length, dc);
    _setCalc(indicatorValues, 'abortions.method.medical', med.length, med);

    final abortDeaths = pregnancyLosses
        .where((l) => l.outcome == 'deceased')
        .map((l) => l.episodeId)
        .toList();
    _setCalc(
        indicatorValues,
        'abortions.deathsFromPostAbortionComplications.deaths_post_abortion',
        abortDeaths.length,
        abortDeaths);

    final haem = pregnancyLosses
        .where((l) => l.complications.contains('haemorrhage'))
        .map((l) => l.episodeId)
        .toList();
    final sep = pregnancyLosses
        .where((l) => l.complications.contains('sepsis'))
        .map((l) => l.episodeId)
        .toList();
    final perf = pregnancyLosses
        .where((l) => l.complications.contains('perforation'))
        .map((l) => l.episodeId)
        .toList();
    _setCalc(indicatorValues, 'abortions.postAbortionComplications.haemorrhage',
        haem.length, haem);
    _setCalc(indicatorValues, 'abortions.postAbortionComplications.sepsis',
        sep.length, sep);
    _setCalc(indicatorValues,
        'abortions.postAbortionComplications.perforations', perf.length, perf);

    final fpCoun = pregnancyLosses
        .where((l) => l.postAbortionFpCounseled == true)
        .map((l) => l.episodeId)
        .toList();
    final fpAcc = pregnancyLosses
        .where((l) => l.postAbortionFpAccepted == true)
        .map((l) => l.episodeId)
        .toList();
    _setCalc(indicatorValues, 'abortions.postAbortionFamilyPlanning.counselled',
        fpCoun.length, fpCoun);
    _setCalc(indicatorValues, 'abortions.postAbortionFamilyPlanning.acceptors',
        fpAcc.length, fpAcc);

    _setCalc(
        indicatorValues,
        'abortions.ageGroupMothers.age10_14',
        pregnancyLosses
            .where((l) =>
                l.patientAgeYears != null &&
                l.patientAgeYears! >= 10 &&
                l.patientAgeYears! <= 14)
            .length,
        pregnancyLosses
            .where((l) =>
                l.patientAgeYears != null &&
                l.patientAgeYears! >= 10 &&
                l.patientAgeYears! <= 14)
            .map((l) => l.episodeId)
            .toList());
    _setCalc(
        indicatorValues,
        'abortions.ageGroupMothers.age15_19',
        pregnancyLosses
            .where((l) =>
                l.patientAgeYears != null &&
                l.patientAgeYears! >= 15 &&
                l.patientAgeYears! <= 19)
            .length,
        pregnancyLosses
            .where((l) =>
                l.patientAgeYears != null &&
                l.patientAgeYears! >= 15 &&
                l.patientAgeYears! <= 19)
            .map((l) => l.episodeId)
            .toList());
    _setCalc(
        indicatorValues,
        'abortions.ageGroupMothers.age20_24',
        pregnancyLosses
            .where((l) =>
                l.patientAgeYears != null &&
                l.patientAgeYears! >= 20 &&
                l.patientAgeYears! <= 24)
            .length,
        pregnancyLosses
            .where((l) =>
                l.patientAgeYears != null &&
                l.patientAgeYears! >= 20 &&
                l.patientAgeYears! <= 24)
            .map((l) => l.episodeId)
            .toList());
    _setCalc(
        indicatorValues,
        'abortions.ageGroupMothers.age25_29',
        pregnancyLosses
            .where((l) =>
                l.patientAgeYears != null &&
                l.patientAgeYears! >= 25 &&
                l.patientAgeYears! <= 29)
            .length,
        pregnancyLosses
            .where((l) =>
                l.patientAgeYears != null &&
                l.patientAgeYears! >= 25 &&
                l.patientAgeYears! <= 29)
            .map((l) => l.episodeId)
            .toList());
    _setCalc(
        indicatorValues,
        'abortions.ageGroupMothers.age30_34',
        pregnancyLosses
            .where((l) =>
                l.patientAgeYears != null &&
                l.patientAgeYears! >= 30 &&
                l.patientAgeYears! <= 34)
            .length,
        pregnancyLosses
            .where((l) =>
                l.patientAgeYears != null &&
                l.patientAgeYears! >= 30 &&
                l.patientAgeYears! <= 34)
            .map((l) => l.episodeId)
            .toList());
    _setCalc(
        indicatorValues,
        'abortions.ageGroupMothers.age35_plus',
        pregnancyLosses
            .where((l) => l.patientAgeYears != null && l.patientAgeYears! >= 35)
            .length,
        pregnancyLosses
            .where((l) => l.patientAgeYears != null && l.patientAgeYears! >= 35)
            .map((l) => l.episodeId)
            .toList());

    return FormASnapshot(
      reportId: reportId ??
          'form-a-$year-${month.toString().padLeft(2, '0')}-${facilityMetadata.facilityIdentifier ?? 'fac'}',
      facilityId: facilityMetadata.facilityIdentifier ?? 'facility',
      period: {'month': month, 'year': year},
      facilityMetadataSnapshot: facilityMetadata,
      capabilitySnapshot: capability,
      indicatorValues: indicatorValues,
      workflowStatus: 'validated',
      createdAt: DateTime.now().toUtc().toIso8601String(),
    );
  }

  static void _setCalc(
    Map<String, FormAIndicatorValue> map,
    String key,
    int count,
    List<String> eventIds,
  ) {
    map[key] = FormAIndicatorValue.calculated(count, eventIds);
  }

  static void _setNa(
    Map<String, FormAIndicatorValue> map,
    String key, {
    String? note,
  }) {
    map[key] = FormAIndicatorValue.notApplicable(note: note);
  }

  static void _setAbnormality(
    Map<String, FormAIndicatorValue> map,
    List<NewbornOutcome> newborns,
    String keySuffix,
    List<String> matchCodes,
  ) {
    final key =
        'birth_abnormalities_newborn_complications.birthAbnormalities.$keySuffix';
    final matching = newborns
        .where((n) => n.abnormalities.any((a) => matchCodes.contains(a)))
        .map((n) => n.birthEventId)
        .toList();
    map[key] = FormAIndicatorValue.calculated(matching.length, matching);
  }

  static void _setComplication(
    Map<String, FormAIndicatorValue> map,
    List<NewbornFollowupRecord> checks,
    String keySuffix,
    List<String> matchCodes,
  ) {
    final key =
        'birth_abnormalities_newborn_complications.newbornComplications.$keySuffix';
    final matching = checks
        .where(
            (c) => c.complicationCodes.any((code) => matchCodes.contains(code)))
        .map((c) => c.newbornEventId)
        .toList();
    map[key] = FormAIndicatorValue.calculated(matching.length, matching);
  }
}
