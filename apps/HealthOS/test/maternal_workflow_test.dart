import 'package:health_centre_app/src/features/registers_reports/domain/reports.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_centre_app/gs_healthos_ui.dart';
import 'package:health_centre_app/src/features/maternal/domain/maternal.dart';
import 'package:health_centre_app/src/features/maternal/presentation/maternal_workspace_screen.dart';
import 'package:health_centre_app/src/core/data/health_centre_local_store.dart';
import 'package:health_centre_app/src/features/patients/domain/patient.dart';
import 'package:health_centre_app/src/shared/widgets/tap_chip_group.dart';

void main() {
  setUp(() async {
    await HealthCentreLocalStore.instance.seedEvaluationData();
  });

  group('Maternal Health Domain Model Tests (Health Centre & ClinicOS Parity)',
      () {
    test(
        'PregnancyRecord computes obstetricScore accurately and serializes JSON',
        () {
      final preg = PregnancyRecord(
        id: 'preg-test-01',
        patientId: 'pat-01',
        registeredDate: DateTime.parse('2026-10-12T10:00:00Z'),
        gravida: 4,
        parity: 2,
        abortions: 1,
        lmpDate: '2026-06-01',
        eddDate: '2027-03-08',
        calculatedEdd: '2027-03-08',
        eddOverridden: false,
        gestationWeeks: '18 weeks',
        isHighRisk: false,
      );

      expect(preg.obstetricScore, 'G4 P2+1');
      expect(preg.eddOverridden, isFalse);

      final json = preg.toJson();
      final restored = PregnancyRecord.fromJson(json);

      expect(restored.id, 'preg-test-01');
      expect(restored.gravida, 4);
      expect(restored.parity, 2);
      expect(restored.abortions, 1);
      expect(restored.obstetricScore, 'G4 P2+1');
      expect(restored.calculatedEdd, '2027-03-08');
    });

    test('AncVisit serializes and preserves clinical fields', () {
      final visit = AncVisit(
        id: 'anc-hc-01',
        pregnancyId: 'preg-test-01',
        patientId: 'pat-01',
        workerId: 'w-hc-01',
        visitNumber: 2,
        visitDate: DateTime.parse('2026-10-12T10:30:00Z'),
        gestationalAgeWeeks: 20,
        weightKg: 64.0,
        systolic: 118,
        diastolic: 76,
        fundalHeightCm: 20.0,
        fetalHeartRateBpm: '144',
        fetalLie: 'Longitudinal (Cephalic)',
        isHighRisk: false,
        tetanusDose: 'TT2',
        iptpDose: 2,
        ironFolateGiven: true,
        llinGiven: true,
        syphilisTestResult: 'NON_REACTIVE',
        diagnosis: 'Z34.90',
        notes: 'Routine second trimester consultation',
      );

      final json = visit.toJson();
      final restored = AncVisit.fromJson(json);

      expect(restored.visitNumber, 2);
      expect(restored.fetalLie, 'Longitudinal (Cephalic)');
      expect(restored.syphilisTestResult, 'NON_REACTIVE');
      expect(restored.diagnosis, 'Z34.90');
    });

    test(
        'GHS ANC Standards: G6PD, Checkpoints, Obstetric Score with living children, and Encounter IDs',
        () {
      const g6pd = G6pdInvestigation(
        status: 'COMPLETED',
        method: 'RDT',
        result: 'Normal',
        testDate: '2026-10-12',
        remarks: 'Normal G6PD activity, safe for oxidative drugs',
      );
      final checkpoints = createDefaultInvestigationCheckpoints();

      final preg = PregnancyRecord(
        id: 'preg-ghs-01',
        patientId: 'pat-01',
        registeredDate: DateTime.parse('2026-10-12T10:00:00Z'),
        gravida: 3,
        parity: 2,
        livingChildren: 2,
        abortions: 0,
        lmpDate: '2026-05-01',
        eddDate: '2027-02-05',
        datingMethod: 'LMP (Naegele Rule)',
        isReferred: true,
        referringFacility: 'Kokofu Health Centre',
        previousFacilityVisitCount: 3,
        referralSourceDocument: 'Maternal Health Record Book (MHC Book)',
        g6pd: g6pd,
        checkpoints: checkpoints,
      );

      expect(preg.obstetricScore, 'G3 P2+0 (2 living)');
      expect(preg.datingMethod, 'LMP (Naegele Rule)');
      expect(preg.isReferred, isTrue);
      expect(preg.previousFacilityVisitCount, 3);
      expect(preg.g6pd?.result, 'Normal');
      expect(preg.checkpoints.length, 4);

      final pJson = preg.toJson();
      final pRestored = PregnancyRecord.fromJson(pJson);
      expect(pRestored.livingChildren, 2);
      expect(pRestored.referringFacility, 'Kokofu Health Centre');
      expect(pRestored.g6pd?.method, 'RDT');

      final visit = AncVisit(
        id: 'anc-ghs-01',
        encounterId: 'enc-anc-12345',
        pregnancyId: preg.id,
        patientId: preg.patientId,
        workerId: 'w-01',
        visitNumber: 4,
        localVisitNumber: 1,
        visitDate: DateTime.parse('2026-10-12T11:00:00Z'),
        gestationalAgeWeeks: 23,
        weightKg: 65.0,
        systolic: 110,
        diastolic: 70,
        tetanusDose: 'TT5',
        tetanusRemarks: 'Card verified, fully immunized',
        iptpDose: 2,
        iptpStatus: 'DOT (Directly Observed Therapy)',
        iptpRemarks: 'Tolerated without nausea',
        ironFolateGiven: true,
        ironSupplied: 'YES',
        folicAcidSupplied: 'YES',
        supplementFormulation: 'Combined IFA',
        tabletsSupplied: 30,
        daysSupplied: 30,
        supplementRemarks: 'Instructed to take with citrus or water',
        g6pd: g6pd,
        diagnosis: 'Z34.90',
      );

      expect(visit.encounterId, 'enc-anc-12345');
      expect(visit.visitNumber, 4);
      expect(visit.localVisitNumber, 1);
      expect(visit.iptpStatus, 'DOT (Directly Observed Therapy)');
      expect(visit.supplementFormulation, 'Combined IFA');
      expect(visit.tabletsSupplied, 30);

      final vJson = visit.toJson();
      final vRestored = AncVisit.fromJson(vJson);
      expect(vRestored.encounterId, 'enc-anc-12345');
      expect(vRestored.localVisitNumber, 1);
      expect(vRestored.iptpStatus, 'DOT (Directly Observed Therapy)');
      expect(vRestored.g6pd?.status, 'COMPLETED');
    });

    test('DeliveryRecord serializes Level B1 intrapartum care and AMTSL', () {
      final del = DeliveryRecord(
        id: 'del-hc-01',
        pregnancyId: 'preg-test-01',
        patientId: 'pat-01',
        workerId: 'w-hc-01',
        deliveryDate: DateTime.parse('2027-03-05T07:00:00Z'),
        deliveryTime: '06:15',
        deliveryMode: 'Spontaneous Vertex Delivery (SVD)',
        outcome: 'Live Birth (Singleton)',
        babySex: 'Male',
        birthWeightKg: 3.5,
        apgarScore1Min: 9,
        apgarScore5Min: 10,
        perinealStatus: 'Intact (No tear)',
        bloodLossMl: 220,
        oxytocinGiven: true,
        placentaDelivered: 'COMPLETE',
        diagnosis: 'O80',
        notes: 'HeFRA Level B1 maternity delivery successfully managed',
      );

      final json = del.toJson();
      final restored = DeliveryRecord.fromJson(json);

      expect(restored.deliveryMode, 'Spontaneous Vertex Delivery (SVD)');
      expect(restored.apgarScore1Min, 9);
      expect(restored.apgarScore5Min, 10);
      expect(restored.oxytocinGiven, isTrue);
      expect(restored.diagnosis, 'O80');
    });

    test('PncVisit serializes both Mother and Child specific checkups', () {
      final pncMother = PncVisit(
        id: 'pnc-hc-m-01',
        patientId: 'pat-01',
        pregnancyId: 'preg-test-01',
        workerId: 'w-hc-01',
        visitDate: DateTime.parse('2027-03-06T10:00:00Z'),
        target: 'MOTHER',
        timing: 'Contact 1: First 24 Hours Postpartum',
        maternalSys: 118,
        maternalDia: 74,
        maternalTemp: 36.7,
        fundalInvolution: 'Well-contracted, 2 finger breadths below umbilicus',
        lochia: 'Lochia Rubra, normal volume, no foul odor',
        breastLactation: 'Colostrum flowing, latching well',
        perineumStatus: 'Intact, healing cleanly',
        familyPlanningCounseling: 'Exclusive Breastfeeding / LAM',
        diagnosis: 'Z39.2',
      );

      final pncChild = PncVisit(
        id: 'pnc-hc-c-01',
        patientId: 'pat-01',
        pregnancyId: 'preg-test-01',
        workerId: 'w-hc-01',
        visitDate: DateTime.parse('2027-03-06T10:15:00Z'),
        target: 'CHILD',
        timing: 'Contact 1: First 24 Hours Postpartum',
        newbornWeightKg: 3.5,
        newbornTemp: 36.8,
        feedingStatus: 'Exclusive breastfeeding',
        cordStatus: 'Clean and dry, 7.1% Chlorhexidine gel applied',
        jaundiceStatus: 'No clinical jaundice (Kramer Zone 0)',
        birthImmunizationsGiven: true,
        diagnosis: 'Z76.2',
      );

      final mRestored = PncVisit.fromJson(pncMother.toJson());
      final cRestored = PncVisit.fromJson(pncChild.toJson());

      expect(mRestored.target, 'MOTHER');
      expect(mRestored.fundalInvolution, contains('Well-contracted'));
      expect(cRestored.target, 'CHILD');
      expect(cRestored.cordStatus, contains('7.1% Chlorhexidine'));
      expect(cRestored.birthImmunizationsGiven, isTrue);
    });
  });

  test('PregnancyRecord serializes comprehensive GHS MCH Booklet fields', () {
    final preg = PregnancyRecord(
      id: 'preg-full-01',
      patientId: 'pat-01',
      registeredDate: DateTime.parse('2026-10-12T10:00:00Z'),
      gravida: 4,
      parity: 2,
      livingChildren: 2,
      abortions: 1,
      spontaneousAbortions: 1,
      inducedAbortions: 0,
      lmpDate: '2026-06-01',
      eddDate: '2027-03-08',
      calculatedEdd: '2027-03-08',
      eddOverridden: false,
      gestationWeeks: '18 weeks',
      heightCm: 162.0,
      bookingWeightKg: 64.5,
      bookingBmi: 24.6,
      priorContraceptionMethod: 'Depo-Provera (Injectable)',
      contraceptionStoppedDate: '2026-01-15',
      spouseName: 'Kwame Mensah',
      spousePhone: '0244123456',
      emergencyContactName: 'Ama Mensah',
      emergencyContactPhone: '0200987654',
      emergencyContactRelationship: 'Sister',
      emergencyTransportPlan: 'Arranged community taxi',
      medicalHistory: 'Hypertension in family, no chronic personal illness',
      surgicalHistory: 'None',
      familyHistory: 'Twins (maternal grandmother)',
      allergies: 'Penicillin (rash)',
      lastChildExclusiveMonths: 6,
      lastChildBreastfeedingMonths: 18,
      baselineGeneralCondition: 'Good, no pallor',
      baselineBreasts: 'Normal, nipples prominent, no lumps',
      baselineCvsResp: 'S1, S2 normal, chest clear',
      baselineAbdomen: 'Soft, nontender, fundus at 18cm',
      baselinePedalOedema: 'ABSENT',
      bloodGroup: 'O',
      rhFactor: 'POSITIVE',
      sickling: 'NEGATIVE',
      genotype: 'AA',
      hbsAg: 'NEGATIVE',
      syphilisBooking: 'NON_REACTIVE',
      syphilisTreatment: null,
      hivBooking: 'NON_REACTIVE',
      arvTreatment: null,
      hivRetest: 'NON_REACTIVE',
      hivRetestDate: '2027-01-10',
      tbScreening: 'SCREENED_NEGATIVE',
      tbDiagnosed: 'NO',
      bookingHb: 12.2,
      bookingUrineProtein: 'NIL',
      bookingUrineSugar: 'NIL',
      malariaBf: 'NEGATIVE',
      scanBefore20w: '14w viable singleton, normal liquor',
      scanAfter32w: 'Cephalic presentation, adequate liquor',
      td5PlusHistory: false,
      llinIssuedDate: '2026-10-12',
      dewormingDate: '2026-11-05',
      dewormingMedication: 'Mebendazole 500mg stat',
      pastPregnancies: [
        const PastPregnancyEntry(
          year: '2022',
          gestationalAge: '39',
          ancReceived: 'Yes',
          deliveryPlace: 'Health Centre',
          deliveryType: 'SVD',
          deliveryAttendant: 'Midwife',
          outcome: 'Live birth',
          birthWeightKg: 3.2,
          babySex: 'Male',
          babyCondition: 'Alive and well',
          puerperiumComplications: 'None',
        ),
      ],
    );

    final json = preg.toJson();
    final restored = PregnancyRecord.fromJson(json);

    expect(restored.spontaneousAbortions, 1);
    expect(restored.inducedAbortions, 0);
    expect(restored.bookingBmi, 24.6);
    expect(restored.spouseName, 'Kwame Mensah');
    expect(restored.malariaBf, 'NEGATIVE');
    expect(restored.pastPregnancies.length, 1);
    expect(restored.pastPregnancies.first.birthWeightKg, 3.2);
  });

  test('AncVisit allows visit sequencing beyond 8 without clamping', () {
    final visits = List.generate(
      15,
      (i) => AncVisit(
        id: 'anc-seq-${i + 1}',
        pregnancyId: 'preg-seq-01',
        patientId: 'pat-01',
        workerId: 'w-01',
        visitNumber: i + 1,
        localVisitNumber: i + 1,
        visitDate: DateTime.now().subtract(Duration(days: (15 - i) * 14)),
        gestationalAgeWeeks: 12 + (i * 2),
        weightKg: 60.0 + (i * 0.5),
        systolic: 110,
        diastolic: 70,
        fundalHeightCm: (12 + (i * 2)).toDouble(),
        fetalHeartRateBpm: '140',
        fetalLie: 'Longitudinal',
        fetalPresentation: i > 8 ? 'CEPHALIC' : null,
        fetalDescent: i > 12 ? 'TWO_FIFTHS' : 'FIVE_FIFTHS',
        urineProtein: 'NIL',
        urineSugar: 'NIL',
        ironFolateGiven: true,
        tabletsSupplied: 30,
        llinGiven: i == 0,
      ),
    );

    expect(visits.length, 15);
    expect(visits.last.visitNumber, 15);
    expect(visits.last.fetalPresentation, 'CEPHALIC');
    expect(visits.last.fetalDescent, 'TWO_FIFTHS');
  });

  test(
      'DeliveryRecord serializes external delivery and maternal discharge fields',
      () {
    final extDel = DeliveryRecord(
      id: 'del-ext-01',
      pregnancyId: 'preg-test-01',
      patientId: 'pat-01',
      workerId: 'w-01',
      deliveryDate: DateTime.parse('2027-03-05T07:00:00Z'),
      isExternalDelivery: true,
      placeOfDelivery: 'District Hospital',
      facilityName: 'Adidome District Hospital',
      attendantName: 'Staff Midwife',
      deliveryMode: 'Spontaneous Vertex Delivery (SVD)',
      outcome: 'Live Birth (Singleton)',
      babySex: 'Male',
      birthWeightKg: 3.4,
      apgarScore1Min: 9,
      apgarScore5Min: 10,
      perinealStatus: 'Intact (No tear)',
      maternalDischargeDate: '2027-03-06',
      maternalDischargeSys: 118,
      maternalDischargeDia: 76,
      maternalDischargePulse: 72,
      maternalDischargeTemp: 36.5,
      uterusCondition: 'Well contracted at 2FB below umbilicus',
      lochiaColour: 'Rubra',
      lochiaOdour: 'Normal',
      incisionPerineumStatus: 'Intact, healing cleanly',
      breastCondition: 'Soft, colostrum expressed easily',
      dischargeIfaDaysSupplied: 30,
      plannedPnc1Date: '2027-03-07',
      plannedPnc2Date: '2027-03-12',
      plannedPnc3Date: '2027-04-16',
    );

    final json = extDel.toJson();
    final restored = DeliveryRecord.fromJson(json);

    expect(restored.isExternalDelivery, isTrue);
    expect(restored.placeOfDelivery, 'District Hospital');
    expect(restored.facilityName, 'Adidome District Hospital');
    expect(restored.dischargeIfaDaysSupplied, 30);
    expect(restored.plannedPnc1Date, '2027-03-07');
  });

  test(
      'PncVisit serializes maternal mental health screening and postpartum labs',
      () {
    final pnc = PncVisit(
      id: 'pnc-mental-01',
      patientId: 'pat-01',
      pregnancyId: 'preg-test-01',
      workerId: 'w-01',
      visitDate: DateTime.parse('2027-03-08T10:00:00Z'),
      target: 'MOTHER',
      timing: 'Contact 2: Day 3 to 7 Postpartum',
      moodChangesObserved: false,
      moodChangesNotes:
          'Mother is cheerful, good bonding with baby, no depressive affect',
      postpartumHb: 12.0,
      hivRetestOffered: true,
      hivRetestResult: 'NON_REACTIVE',
      ifaDaysSupplied: 30,
      fpMethodOfChoice: 'Lactational Amenorrhoea Method (LAM)',
    );

    final json = pnc.toJson();
    final restored = PncVisit.fromJson(json);

    expect(restored.moodChangesObserved, isFalse);
    expect(restored.moodChangesNotes, contains('good bonding'));
    expect(restored.postpartumHb, 12.0);
    expect(restored.fpMethodOfChoice, contains('LAM'));
  });

  test(
      'generateMaternalFormA separates facility vs external deliveries and avoids double-counting',
      () {
    final ancVisits = [
      AncVisit(
        id: 'v1',
        pregnancyId: 'p1',
        patientId: 'pt1',
        workerId: 'w1',
        visitNumber: 1,
        localVisitNumber: 1,
        visitDate: DateTime(2026, 10, 5),
        gestationalAgeWeeks: 10,
        weightKg: 55,
        systolic: 110,
        diastolic: 70,
        fundalHeightCm: 10,
        fetalHeartRateBpm: '140',
        iptpDose: 3,
        llinGiven: true,
        syphilisTestResult: 'NON_REACTIVE',
      ),
      AncVisit(
        id: 'v2',
        pregnancyId: 'p1',
        patientId: 'pt1',
        workerId: 'w1',
        visitNumber: 2,
        localVisitNumber: 2,
        visitDate: DateTime(2026, 10, 20),
        gestationalAgeWeeks: 12,
        weightKg: 56,
        systolic: 112,
        diastolic: 72,
        fundalHeightCm: 12,
        fetalHeartRateBpm: '140',
      ),
    ];

    final deliveries = [
      DeliveryRecord(
        id: 'd1',
        pregnancyId: 'p1',
        patientId: 'pt1',
        workerId: 'w1',
        deliveryDate: DateTime(2026, 10, 15),
        isExternalDelivery: false,
        deliveryMode: 'Spontaneous Vertex Delivery (SVD)',
        outcome: 'Live Birth (Singleton)',
        babySex: 'Female',
        birthWeightKg: 3.1,
        apgarScore1Min: 9,
        apgarScore5Min: 10,
      ),
      DeliveryRecord(
        id: 'd2',
        pregnancyId: 'p2',
        patientId: 'pt2',
        workerId: 'w1',
        deliveryDate: DateTime(2026, 10, 18),
        isExternalDelivery: true,
        deliveryMode: 'Emergency Caesarean Section (Referral)',
        outcome: 'Live Birth (Singleton)',
        babySex: 'Male',
        birthWeightKg: 3.5,
        apgarScore1Min: 8,
        apgarScore5Min: 9,
      ),
    ];

    final pncVisits = [
      PncVisit(
        id: 'pnc-m',
        patientId: 'pt1',
        pregnancyId: 'p1',
        workerId: 'w1',
        target: 'MOTHER',
        timing: '48 Hours Postpartum',
        visitDate: DateTime(2026, 10, 17),
      ),
      PncVisit(
        id: 'pnc-c',
        patientId: 'child1',
        pregnancyId: 'p1',
        workerId: 'w1',
        target: 'CHILD',
        timing: '48 Hours Postpartum',
        visitDate: DateTime(2026, 10, 17),
      ),
    ];

    final formA = GhsMonthlyReportEngine.generateMaternalFormA(
      period: '2026-10',
      workerId: 'w1',
      pregnancies: [],
      ancVisits: ancVisits,
      deliveries: deliveries,
      pncVisits: pncVisits,
    );

    final map = {for (final f in formA.fields) f.key: f.value};

    expect(map['ANC_REGISTRANTS_TOTAL'], 1);
    expect(map['ANC_REGISTRANTS_1ST_TRIMESTER'], 1);
    expect(map['DELIVERIES_FACILITY'], 1);
    expect(map['DELIVERIES_EXTERNAL'], 1);
    expect(map['DELIVERIES_TOTAL'], 2);
    expect(map['DELIVERIES_SVD'], 1);
    expect(map['DELIVERIES_CS'], 1);
    expect(map['PNC_EARLY_VISITS_48H'], 1);
  });

  test(
      'GhsMonthlyReportEngine: Form A strictly distinguishes true 34-week HIV retest from first-ever test at >=34 weeks',
      () {
    final preg1 = PregnancyRecord(
      id: 'preg-retest-01',
      patientId: 'pt-retest-01',
      registeredDate: DateTime(2026, 9, 1),
      lmpDate: '2026-05-25',
      eddDate: '2027-03-01',
      gravida: 2,
      parity: 1,
      registrationGestationalAgeWeeks: 14,
      hivBooking: 'NON_REACTIVE',
    );

    final pregLate = PregnancyRecord(
      id: 'preg-late-02',
      patientId: 'pt-late-02',
      registeredDate: DateTime(2026, 10, 10),
      lmpDate: '2026-02-05',
      eddDate: '2026-11-12',
      gravida: 1,
      parity: 0,
      registrationGestationalAgeWeeks: 35,
      hivBooking: null, // First test performed at ANC consultation at 35 weeks
    );

    final visits = [
      // Woman 1 has a true 34w retest (negative at booking at 14w, retested at 34w)
      AncVisit(
        id: 'v-retest-01',
        pregnancyId: 'preg-retest-01',
        patientId: 'pt-retest-01',
        workerId: 'w1',
        visitNumber: 4,
        localVisitNumber: 4,
        visitDate: DateTime(2026, 10, 12),
        gestationalAgeWeeks: 34,
        weightKg: 68,
        systolic: 110,
        diastolic: 70,
        fundalHeightCm: 34,
        fetalHeartRateBpm: '142',
        repeatHivResult: 'NON_REACTIVE',
        isFirstTestAt34Plus: false,
      ),
      // Woman 2 has her first ever test at 35w (late registration, primary test NOT a retest)
      AncVisit(
        id: 'v-late-02',
        pregnancyId: 'preg-late-02',
        patientId: 'pt-late-02',
        workerId: 'w1',
        visitNumber: 1,
        localVisitNumber: 1,
        visitDate: DateTime(2026, 10, 14),
        gestationalAgeWeeks: 35,
        weightKg: 72,
        systolic: 120,
        diastolic: 80,
        fundalHeightCm: 35,
        fetalHeartRateBpm: '138',
        repeatHivResult: 'NON_REACTIVE',
        isFirstTestAt34Plus: true, // Marked as primary test at >=34w
      ),
    ];

    final formA = GhsMonthlyReportEngine.generateMaternalFormA(
      period: '2026-10',
      workerId: 'w1',
      pregnancies: [preg1, pregLate],
      ancVisits: visits,
      deliveries: [],
      pncVisits: [],
    );

    final map = {for (final f in formA.fields) f.key: f.value};

    // Only Woman 1 must be counted under ANC_HIV_RETESTED
    expect(map['ANC_HIV_RETESTED'], 1);
    expect(map['ANC_HIV_RETEST_REACTIVE'], 0);
  });

  group('Health Centre MaternalWorkspaceScreen Widget Tests', () {
    testWidgets(
        'Renders Maternal Dossier and opens ANC booking form with obstetric dating',
        (tester) async {
      tester.view.physicalSize = const Size(1600, 2000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final unbookedMother = Patient(
        id: 'pat-dating-test-unbooked',
        folderNumber: 'HC-MCH-DATING-01',
        fullName: 'Abena Dating Test',
        sex: 'Female',
        dateOfBirth: '1999-04-12',
        education: GhanaEducationCodes.none.label,
        occupation: GhanaOccupationCodes.other.label,
        phone: '0240998877',
        community: 'Kpassa',
        createdAt: DateTime.now(),
        createdBy: 'widget-test',
      );
      await HealthCentreLocalStore.instance.patients
          .registerPatient(unbookedMother);

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(useMaterial3: true),
          home: MaternalWorkspaceScreen(
            onNavigate: (_) {},
            initialPatient: unbookedMother,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('A. ANC BOOKING & DATING'), findsOneWidget);

      final partnerDetails =
          find.text('2. PARTNER & EMERGENCY CONTACT DETAILS (BOOKLET P. 3)');
      final obstetricHistory =
          find.text('3. OBSTETRIC HISTORY & SCORE (BOOKLET P. 4)');
      expect(partnerDetails, findsOneWidget);
      expect(obstetricHistory, findsOneWidget);
      expect(
        tester.getTopLeft(partnerDetails).dy,
        lessThan(tester.getTopLeft(obstetricHistory).dy),
        reason: 'Page-3 partner and emergency details follow MPI before '
            'pregnancy history.',
      );
      expect(
          find.text('4. GESTATIONAL DATING & EDD CALCULATION'), findsOneWidget);
      expect(find.text('Last Menstrual Period (LMP) Date (DD-MM-YYYY)'),
          findsOneWidget);
      expect(find.text('Expected Delivery Date (EDD) *'), findsOneWidget);
    });

    testWidgets(
        'ANC booking form calculates BMI dynamically using canonical BmiCalculator and dual-unit normalization',
        (tester) async {
      tester.view.physicalSize = const Size(1200, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final unbookedMother = Patient(
        id: 'pat-anc-bmi-mother',
        folderNumber: 'HC-MCH-BMI-01',
        fullName: 'Ama BMI Test',
        sex: 'Female',
        dateOfBirth: '1998-05-20',
        education: GhanaEducationCodes.none.label,
        occupation: GhanaOccupationCodes.other.label,
        phone: '0240998811',
        community: 'Kpassa',
        createdAt: DateTime.now(),
        createdBy: 'widget-test',
      );
      await HealthCentreLocalStore.instance.patients
          .registerPatient(unbookedMother);

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(useMaterial3: true),
          home: MaternalWorkspaceScreen(
            onNavigate: (_) {},
            initialPatient: unbookedMother,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('A. ANC BOOKING & DATING'), findsOneWidget);

      await tester.drag(find.byType(ListView), const Offset(0, -900));
      await tester.pumpAndSettle();

      // Find height and weight text fields
      final heightField = find.byWidgetPredicate(
        (w) =>
            w is TextField &&
            w.decoration?.labelText?.contains('Height') == true,
      );
      final weightField = find.byWidgetPredicate(
        (w) =>
            w is TextField &&
            w.decoration?.labelText?.contains('Booking Weight') == true,
      );
      expect(heightField, findsOneWidget);
      expect(weightField, findsOneWidget);

      // Enter 163 cm and 72 kg (the exact screenshot case)
      await tester.enterText(heightField, '163');
      await tester.enterText(weightField, '72');
      await tester.pumpAndSettle();

      // Verify dynamic calculated Booking BMI card
      expect(find.textContaining('Calculated Booking BMI: 27.1 kg/m²'),
          findsOneWidget);
      expect(find.text('Overweight'), findsOneWidget);

      // Now enter 1.63 m (meters) and verify same accurate result
      await tester.enterText(heightField, '1.63');
      await tester.pumpAndSettle();

      expect(find.textContaining('Calculated Booking BMI: 27.1 kg/m²'),
          findsOneWidget);
      expect(find.text('Overweight'), findsOneWidget);
    });

    testWidgets(
        'Postnatal Care keeps newborn capture unavailable until identity linkage exists',
        (tester) async {
      tester.view.physicalSize = const Size(1600, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final mother = Patient(
        id: 'pat-pnc-test-mother',
        folderNumber: 'HC-MCH-PNC-01',
        fullName: 'Akosua PNC Test',
        sex: 'Female',
        dateOfBirth: '1995-02-10',
        education: GhanaEducationCodes.none.label,
        occupation: GhanaOccupationCodes.other.label,
        phone: '0240112233',
        community: 'Kpassa',
        createdAt: DateTime.now(),
        createdBy: 'widget-test',
      );
      await HealthCentreLocalStore.instance.patients.registerPatient(mother);
      await HealthCentreLocalStore.instance.maternal.savePregnancy(
        PregnancyRecord(
          id: 'preg-pnc-test-01',
          patientId: mother.id,
          registeredDate: DateTime(2026, 1, 1),
          lmpDate: '2025-05-01',
          eddDate: '2026-02-05',
          gravida: 1,
          parity: 0,
          abortions: 0,
        ),
      );
      final worker =
          await HealthCentreLocalStore.instance.workers.getActiveWorker();
      await HealthCentreLocalStore.instance.maternal.recordDelivery(
        DeliveryRecord(
          id: 'del-pnc-test-01',
          patientId: mother.id,
          pregnancyId: 'preg-pnc-test-01',
          deliveryDate: DateTime(2026, 2, 5),
          deliveryTime: '10:00',
          deliveryMode: 'Spontaneous Vertex Delivery (SVD)',
          outcome: 'Live Birth (Singleton)',
          babySex: 'Male',
          birthWeightKg: 3.2,
          workerId: worker!.id,
          isExternalDelivery: false,
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(useMaterial3: true),
          home: MaternalWorkspaceScreen(
            onNavigate: (_) {},
            initialPatient: mother,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap on dynamic action button: "Record PNC Visit"
      final pncBtn = find.textContaining('Record PNC Visit');
      expect(pncBtn, findsOneWidget);
      await tester.tap(pncBtn);
      await tester.pumpAndSettle();

      expect(find.text('PNC Mother Checkup'), findsOneWidget);
      expect(find.text('PNC Newborn (identity link pending)'), findsOneWidget);
      expect(find.text('2. MATERNAL RECOVERY & EXAMINATION'), findsOneWidget);
      expect(find.text('Newborn PNC temporarily unavailable'), findsOneWidget);
    });

    for (final width in [360.0, 390.0]) {
      testWidgets(
          'Maternal workspace in Health Centre renders cleanly at ${width.toInt()}px without overflow',
          (tester) async {
        tester.view.physicalSize = Size(width, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(useMaterial3: true),
            home: MaternalWorkspaceScreen(onNavigate: (_) {}),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(MaternalWorkspaceScreen), findsOneWidget);
      });
    }

    testWidgets(
        'Registered ANC clients list renders client cards and Offer Next Visit navigates to consultation',
        (tester) async {
      final patients =
          await HealthCentreLocalStore.instance.patients.getPatients();
      final mother =
          patients.firstWhere((p) => p.sex == 'Female' && p.ageYears >= 10);
      await HealthCentreLocalStore.instance.maternal.savePregnancy(
        PregnancyRecord(
          id: 'preg-test-widget-01',
          patientId: mother.id,
          registeredDate: DateTime(2026, 10, 13),
          lmpDate: '2026-03-01',
          eddDate: '2026-12-06',
          gravida: 2,
          parity: 1,
          abortions: 0,
        ),
      );

      tester.view.physicalSize = const Size(1200, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(useMaterial3: true),
          home: MaternalWorkspaceScreen(onNavigate: (_) {}),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Search Maternal Client'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is TextField &&
              w.decoration?.hintText?.contains('Search female client') == true,
        ),
        findsOneWidget,
      );

      // Search for the mother to find her in the registry
      await tester.enterText(
        find.byWidgetPredicate(
          (w) =>
              w is TextField &&
              w.decoration?.hintText?.contains('Search female client') == true,
        ),
        mother.fullName,
      );
      await tester.pumpAndSettle();

      // Tap on the mother's tile in the search results
      await tester.tap(find.textContaining(mother.folderNumber).first);
      await tester.pumpAndSettle();

      // Client Dossier is now shown with dynamic Next Contact action
      final offerVisitBtn = find.textContaining('Offer Next ANC Contact');
      expect(offerVisitBtn, findsOneWidget);

      await tester.tap(offerVisitBtn);
      await tester.pumpAndSettle();

      expect(
        find.text('2. CONSULTATION VITALS & FETAL ASSESSMENT'),
        findsOneWidget,
      );
    });

    testWidgets('Registered ANC client uses one consolidated maternal workflow',
        (tester) async {
      final patients =
          await HealthCentreLocalStore.instance.patients.getPatients();
      final mother =
          patients.firstWhere((p) => p.sex == 'Female' && p.ageYears >= 10);
      await HealthCentreLocalStore.instance.maternal.savePregnancy(
        PregnancyRecord(
          id: 'preg-complete-mch-book',
          patientId: mother.id,
          registeredDate: DateTime(2026, 10, 13),
          lmpDate: '2026-03-01',
          eddDate: '2026-12-06',
          gravida: 2,
          parity: 1,
          abortions: 0,
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(useMaterial3: true),
          home: MaternalWorkspaceScreen(onNavigate: (_) {}),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byWidgetPredicate(
          (w) =>
              w is TextField &&
              w.decoration?.hintText?.contains('Search female client') == true,
        ),
        mother.fullName,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining(mother.folderNumber).first);
      await tester.pumpAndSettle();

      expect(find.text('8-Stage ANC Record Book (EMR-A)'), findsNothing);
      expect(find.text('Open complete MCH record book (A–H)'), findsNothing);
      expect(find.text('1 Visit'), findsOneWidget);
      expect(find.text('Offer Next ANC Contact (Visit 2)'), findsOneWidget);
      expect(find.text('Record Labor & Delivery'), findsOneWidget);
    });

    testWidgets(
        'ANC booking form shows dynamic syphilis & HIV treatment fields only when reactive, with 34w retest reminder when HIV non-reactive',
        (tester) async {
      tester.view.physicalSize = const Size(1400, 3200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final unbookedMother = Patient(
        id: 'pat-dynamic-pmtct-mother',
        folderNumber: 'HC-MCH-PMTCT-01',
        fullName: 'Esi PMTCT Test',
        sex: 'Female',
        dateOfBirth: '1997-08-14',
        education: GhanaEducationCodes.none.label,
        occupation: GhanaOccupationCodes.other.label,
        phone: '0240123456',
        community: 'Kpassa',
        createdAt: DateTime.now(),
        createdBy: 'widget-test',
      );
      await HealthCentreLocalStore.instance.patients
          .registerPatient(unbookedMother);

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(useMaterial3: true),
          home: MaternalWorkspaceScreen(
            onNavigate: (_) {},
            initialPatient: unbookedMother,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('A. ANC BOOKING & DATING'), findsOneWidget);

      // Initially, treatment fields must not appear.
      expect(find.text('Syphilis treatment given *'), findsNothing);
      expect(find.text('ARV treatment started *'), findsNothing);

      // Drag down to reach Section 6: Laboratory investigations
      await tester.drag(find.byType(ListView), const Offset(0, -1800));
      await tester.pumpAndSettle();

      final syphilisChoices = find.byWidgetPredicate((widget) =>
          widget is TapChipGroup<String> &&
          widget.label == 'Syphilis (VDRL / RDT)');
      expect(syphilisChoices, findsOneWidget);

      // Select Syphilis Reactive
      tester
          .widget<TapChipGroup<String>>(syphilisChoices)
          .onChanged('REACTIVE');
      await tester.pumpAndSettle();

      // Treatment choices and alert now must appear
      expect(find.text('Syphilis treatment given *'), findsOneWidget);
      expect(
        find.textContaining(
            'Syphilis Reactive: Administer Benzathine Penicillin G'),
        findsOneWidget,
      );

      // Select Syphilis Non-Reactive
      tester
          .widget<TapChipGroup<String>>(syphilisChoices)
          .onChanged('NON_REACTIVE');
      await tester.pumpAndSettle();

      // Syphilis treatment choices must disappear
      expect(find.text('Syphilis treatment given *'), findsNothing);

      final hivChoices = find.byWidgetPredicate((widget) =>
          widget is TapChipGroup<String> &&
          widget.label == 'HIV at registration (PMTCT)');
      expect(hivChoices, findsOneWidget);

      // Select HIV Non-Reactive
      tester.widget<TapChipGroup<String>>(hivChoices).onChanged('NON_REACTIVE');
      await tester.pumpAndSettle();

      // ARV Treatment must NOT appear, but 34w reminder banner must appear
      expect(find.text('ARV treatment started *'), findsNothing);
      expect(
        find.textContaining(
            'PMTCT Protocol Reminder: Client tested Non-Reactive at booking. Re-testing is scheduled at 34 weeks'),
        findsOneWidget,
      );

      // Change HIV to Reactive
      tester.widget<TapChipGroup<String>>(hivChoices).onChanged('REACTIVE');
      await tester.pumpAndSettle();

      // ARV Treatment and alert must appear
      expect(find.text('ARV treatment started *'), findsOneWidget);
      expect(
        find.textContaining('HIV Reactive: Initiate immediate Lifelong ART'),
        findsOneWidget,
      );
    });

    testWidgets(
        'ANC consultation displays 34-Week PMTCT Alert when client had negative booking test and is at 34+ weeks',
        (tester) async {
      tester.view.physicalSize = const Size(1400, 3200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final mother = Patient(
        id: 'pat-retest-alert-mother',
        folderNumber: 'HC-MCH-RETEST-34W',
        fullName: 'Yaa Retest Alert Mother',
        sex: 'Female',
        dateOfBirth: '1996-03-22',
        education: GhanaEducationCodes.none.label,
        occupation: GhanaOccupationCodes.other.label,
        phone: '0240991122',
        community: 'Kpassa',
        createdAt: DateTime.now(),
        createdBy: 'widget-test',
      );
      await HealthCentreLocalStore.instance.patients.registerPatient(mother);

      // Set LMP so gestational age is exactly 34 weeks today (ISO format YYYY-MM-DD)
      final lmp34w = DateTime.now().subtract(const Duration(days: 34 * 7 + 1));
      final lmpStr =
          '${lmp34w.year}-${lmp34w.month.toString().padLeft(2, '0')}-${lmp34w.day.toString().padLeft(2, '0')}';

      final preg = PregnancyRecord(
        id: 'preg-retest-34w-01',
        patientId: mother.id,
        registeredDate: DateTime.now().subtract(const Duration(days: 20 * 7)),
        lmpDate: lmpStr,
        eddDate: '2027-01-01',
        gravida: 2,
        parity: 1,
        registrationGestationalAgeWeeks: 14,
        hivBooking: 'NON_REACTIVE',
        syphilisBooking: 'NON_REACTIVE',
      );
      await HealthCentreLocalStore.instance.maternal.savePregnancy(preg);

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(useMaterial3: true),
          home: MaternalWorkspaceScreen(
            onNavigate: (_) {},
            initialPatient: mother,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final offerVisitBtn = find.textContaining('Offer Next ANC Contact');
      expect(offerVisitBtn, findsOneWidget);
      await tester.tap(offerVisitBtn);
      await tester.pumpAndSettle();

      // Ensure 34-Week alert is visible in ANC Consultation
      await tester.ensureVisible(
        find.textContaining(
            '34-Week PMTCT Alert: HIV Re-testing Due Before Delivery'),
      );
      await tester.pumpAndSettle();

      // Check alert banner is rendered
      expect(
        find.textContaining(
            '34-Week PMTCT Alert: HIV Re-testing Due Before Delivery'),
        findsOneWidget,
      );
      expect(
        find.textContaining(
            'Client tested Non-Reactive at booking (<34w). Per GHS & WHO protocol, re-testing at 34 weeks before delivery is required'),
        findsOneWidget,
      );
      expect(
        find.text('Repeat HIV Test Result (at / before 34w) *'),
        findsOneWidget,
      );
    });

    testWidgets(
        'Selecting TT2 at registration documents prior TT1 and saving returns to ANC home screen',
        (tester) async {
      tester.view.physicalSize = const Size(1400, 3200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final mother = Patient(
        id: 'pat-tt2-registration-mother',
        folderNumber: 'HC-MCH-TT2-01',
        fullName: 'Esi TT2 Mother',
        sex: 'Female',
        dateOfBirth: '1998-04-10',
        education: GhanaEducationCodes.none.label,
        occupation: GhanaOccupationCodes.other.label,
        phone: '0240993344',
        community: 'Kpassa',
        createdAt: DateTime.now(),
        createdBy: 'widget-test',
      );
      await HealthCentreLocalStore.instance.patients.registerPatient(mother);

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(useMaterial3: true),
          home: MaternalWorkspaceScreen(
            onNavigate: (_) {},
            initialPatient: mother,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('A. ANC BOOKING & DATING'), findsOneWidget);

      // Enter Obstetric History: Gravida 2, Parity 1
      final gravidaField = find.byWidgetPredicate((w) =>
          w is TextField &&
          w.decoration?.labelText?.contains('Gravida') == true);
      final parityField = find.byWidgetPredicate((w) =>
          w is TextField &&
          w.decoration?.labelText?.contains('Parity') == true);
      await tester.enterText(gravidaField, '2');
      await tester.enterText(parityField, '1');

      // Select LMP Date via HealthOSDatePickerField
      final lmpPicker = find.widgetWithText(
        HealthOSDatePickerField,
        'Last Menstrual Period (LMP) Date (DD-MM-YYYY)',
      );
      await tester.ensureVisible(lmpPicker);
      await tester.tap(lmpPicker);
      await tester.pumpAndSettle();
      final prevMonth = find.byTooltip('Previous month');
      if (prevMonth.evaluate().isNotEmpty) {
        await tester.tap(prevMonth);
        await tester.pumpAndSettle();
        await tester.tap(prevMonth);
        await tester.pumpAndSettle();
        await tester.tap(find.text('15').first);
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      // Scroll until Td 2 chip is visible
      await tester.scrollUntilVisible(
        find.text('Td 2'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();

      // Select TT2 at registration
      await tester.tap(find.text('Td 2'));
      await tester.pumpAndSettle();

      // Verify prior TT1 documentation note is displayed
      expect(
        find.textContaining(
            'Client has prior TT1 documented (received in previous contact/pregnancy). Td 2 administered/recorded at registration.'),
        findsOneWidget,
      );

      // Scroll until Save button is visible and tap it
      final saveBtn = find.text('Register Pregnancy in ANC Register');
      await tester.scrollUntilVisible(
        saveBtn,
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(saveBtn);
      await tester.pumpAndSettle();

      // Verify that after saving, user is navigated back to the ANC Module Home screen
      expect(find.text('Maternal Care'), findsOneWidget);
      expect(find.text('Active Pregnancies'), findsOneWidget);

      // Verify that the saved pregnancy record contains TT1 and TT2 in tdDoses
      final pregs =
          await HealthCentreLocalStore.instance.maternal.getPregnancies();
      final savedPreg = pregs.firstWhere((p) => p.patientId == mother.id);
      expect(savedPreg.tdDoses?['TT1'], 'Documented Prior Dose');
      expect(savedPreg.tdDoses?['TT2'], isNotNull);
    });

    testWidgets(
        'Saving ANC visit record returns to ANC home screen and displays documented Td history',
        (tester) async {
      tester.view.physicalSize = const Size(1400, 3200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final mother = Patient(
        id: 'pat-visit-nav-mother',
        folderNumber: 'HC-MCH-VISIT-01',
        fullName: 'Adwoa Visit Nav Mother',
        sex: 'Female',
        dateOfBirth: '1995-09-15',
        education: GhanaEducationCodes.none.label,
        occupation: GhanaOccupationCodes.other.label,
        phone: '0240994455',
        community: 'Kpassa',
        createdAt: DateTime.now(),
        createdBy: 'widget-test',
      );
      await HealthCentreLocalStore.instance.patients.registerPatient(mother);

      final lmp20w = DateTime.now().subtract(const Duration(days: 20 * 7));
      final lmpStr =
          '${lmp20w.year}-${lmp20w.month.toString().padLeft(2, '0')}-${lmp20w.day.toString().padLeft(2, '0')}';

      final preg = PregnancyRecord(
        id: 'preg-visit-nav-01',
        patientId: mother.id,
        registeredDate: DateTime.now().subtract(const Duration(days: 10 * 7)),
        lmpDate: lmpStr,
        eddDate: '2027-02-01',
        gravida: 2,
        parity: 1,
        registrationGestationalAgeWeeks: 10,
        tdDoses: const {
          'TT1': 'Documented Prior Dose',
          'TT2': '12-08-2026',
        },
      );
      await HealthCentreLocalStore.instance.maternal.savePregnancy(preg);

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(useMaterial3: true),
          home: MaternalWorkspaceScreen(
            onNavigate: (_) {},
            initialPatient: mother,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final offerVisitBtn = find.textContaining('Offer Next ANC Contact');
      expect(offerVisitBtn, findsOneWidget);
      await tester.tap(offerVisitBtn);
      await tester.pumpAndSettle();

      // Verify Documented Td History indicator is visible in ANC Visit
      await tester.ensureVisible(find.textContaining('Documented Td History'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining(
            'Documented Td History: TT1 (Documented Prior Dose) • TT2 (12-08-2026)'),
        findsOneWidget,
      );

      // Save the visit record
      final saveVisitBtn = find.text('Save ANC Visit Record');
      await tester.ensureVisible(saveVisitBtn);
      await tester.pumpAndSettle();
      await tester.tap(saveVisitBtn);
      await tester.pumpAndSettle();

      // Verify that after saving visit, user is navigated back to the ANC Module Home screen
      expect(find.text('Maternal Care'), findsOneWidget);
      expect(find.text('Active Pregnancies'), findsOneWidget);
    });

    testWidgets(
        'Referred patient auto-populates referral in ANC booking form directly',
        (tester) async {
      tester.view.physicalSize = const Size(1200, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final referredMother = Patient(
        id: 'pat-referred-mother-01',
        folderNumber: 'HC-MCH-REF-01',
        fullName: 'Esi Referred Test',
        sex: 'Female',
        dateOfBirth: '1997-04-12',
        education: GhanaEducationCodes.none.label,
        occupation: GhanaOccupationCodes.other.label,
        phone: '0240112233',
        community: 'Adenta',
        createdAt: DateTime.now(),
        createdBy: 'widget-test',
        isExternalFacilityPatient: true,
        externalFacilityName: 'Ho Municipal Hospital',
      );
      await HealthCentreLocalStore.instance.patients
          .registerPatient(referredMother);

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(useMaterial3: true),
          home: MaternalWorkspaceScreen(
            onNavigate: (_) {},
            initialPatient: referredMother,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Directly opens ANC booking form without intermediate intake screen
      expect(find.text('A. ANC BOOKING & DATING'), findsOneWidget);

      await tester.ensureVisible(find.text('Referring Facility Name *'));
      await tester.pumpAndSettle();

      expect(find.text('Referring Facility Name *'), findsOneWidget);
      expect(find.text('Ho Municipal Hospital'), findsOneWidget);
    });
  });
}
