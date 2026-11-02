import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_centre_app/src/core/data/health_centre_local_store.dart';
import 'package:health_centre_app/src/features/maternal/domain/anc_schema_domain_mapper.dart';
import 'package:health_centre_app/src/features/maternal/domain/maternal.dart';
import 'package:health_centre_app/src/features/maternal/presentation/maternal_record_book_screen.dart';
import 'package:health_centre_app/src/features/maternal/presentation/maternal_workspace_screen.dart';
import 'package:health_centre_app/src/features/patients/domain/patient.dart';
import 'package:health_centre_app/src/features/registers_reports/domain/reports.dart';

void main() {
  setUp(() async {
    await HealthCentreLocalStore.instance.seedEvaluationData();
  });

  group('EMR-A Eight-Stage ANC Workflow: AncSchemaDomainMapper & Data Parity',
      () {
    test(
        'projects complete 8-stage schema answers into PregnancyRecord & AncVisit atomically',
        () {
      final basePregnancy = PregnancyRecord(
        id: 'preg-test-8stage-01',
        patientId: 'pat-test-mother-01',
        registeredDate: DateTime(2026, 10, 26),
        lmpDate: '2026-08-03',
        eddDate: '2027-05-10',
        gravida: 1,
        parity: 0,
        abortions: 0,
      );

      final fullSchemaPayload = <String, dynamic>{
        // Stage 1: Family Identification & Transfer
        'page_03': {
          'care_entry': {
            'is_transferred_in':
                'Yes — transferred/referred from another facility',
            'source_facility_name': 'Kpassa Polyclinic',
            'prior_anc_visit_count': 1,
            'transfer_notes': 'Referred for specialist ultrasound review',
          },
          'mother_book_registration': {
            'date_issued': '2026-10-26',
            'spouse_name': 'Kofi Mensah',
            'spouse_telephone': '0241112233',
            'contact_person_name': 'Abena Osei',
            'emergency_phone': '0245556677',
            'emergency_transport_phone': '0249998877',
          },
        },
        // Stage 2: Pregnancy History & Obstetric History
        'page_04': {
          'obstetric_history': {
            'number_pregnancies': 3,
            'number_births': 1,
            'number_abortions_spontaneous': 1,
            'number_abortions_induced': 0,
            'previous_pregnancies': [
              {
                'delivery_or_loss_date': '2023-04-15',
                'place_birth': 'Hospital',
                'gestational_age_at_birth': '39',
                'mode_delivery': 'CS',
                'delivery_outcome': 'Live Birth',
                'child_sex': 'Female',
                'child_birth_weight': '3.2',
                'child_present_health': 'Alive and well',
                'labour_postpartum_complications': 'Previous CS',
              },
            ],
            'major_risk_factors': [
              'Previous CS',
              'Sickle cell disease (SS, SC, CC)',
            ],
            'major_risk_factors_other': 'Severe anaemia in prior pregnancy',
          },
        },
        // Stage 3: Health History & Physical Exam
        'page_05': {
          'infant_feeding': {
            'duration_breastfeeding': '12',
            'exclusively_breastfed_last_child': 'Yes',
          },
          'medical_surgical_history': {
            'hypertension': 'No',
            'sickle_cell_disease': 'Yes - HbSC',
          },
          'family_history': {
            'family_multiple_pregnancies': 'Yes - Twins in maternal family',
          },
          'first_visit_physical_exam': {
            'general_condition': 'Satisfactory, no pallor',
            'breasts': 'Normal, no lumps, everted nipples',
            'heart': 'S1 S2 normal',
            'lung': 'Clear vesicular breath sounds',
            'abdomen': 'Normal, pfannenstiel scar visible',
            'exam_other': 'No pedal oedema',
          },
        },
        // Stage 4: Current Pregnancy Investigations
        'page_06': {
          'current_pregnancy': {
            'lmp_first_day': '2026-08-03',
            'edd': '2027-05-10',
            'edd_basis': 'LMP (Naegele Rule)',
            'height': 163.0,
            'weight_at_anc1': 65.0,
            'bmi_anc1': 24.5,
            'contraception_before_pregnancy': 'Depo Provera',
          },
          'investigations': {
            'investigation_results': [
              {
                'test': 'Haemoglobin (Booking)',
                'date': '2026-10-26',
                'result': '11.5',
              },
              {
                'test': 'Blood group',
                'date': '2026-10-26',
                'result': 'O',
              },
              {
                'test': 'Rhesus factor',
                'date': '2026-10-26',
                'result': 'Positive',
              },
              {
                'test': 'Sickling test',
                'date': '2026-10-26',
                'result': 'SC',
              },
              {
                'test': 'HIV (Booking)',
                'date': '2026-10-26',
                'result': 'NON_REACTIVE',
              },
              {
                'test': 'Syphilis (VDRL / RDT)',
                'date': '2026-10-26',
                'result': 'NON_REACTIVE',
              },
              {
                'test': 'Hepatitis B (HBsAg)',
                'date': '2026-10-26',
                'result': 'NEGATIVE',
              },
              {
                'test': 'Urine protein',
                'date': '2026-10-26',
                'result': 'NIL',
              },
              {
                'test': 'Urine glucose',
                'date': '2026-10-26',
                'result': 'NIL',
              },
              {
                'test': 'BF for Malaria',
                'date': '2026-10-26',
                'result': 'NEGATIVE',
              },
            ],
          },
        },
        // Stage 5: Antenatal Records (Follow-up Contacts)
        'page_07': {
          'antenatal_records': {
            'antenatal_visits': [
              {
                'date': '2026-10-26',
                'weight': 65.0,
                'bp': '115/75',
                'urine_protein': 'NIL',
                'urine_sugar': 'NIL',
                'gest_age_weeks': 12,
                'fundal_height': 12.0,
                'presentation': 'Cephalic',
                'descent': 'Above brim',
                'fetal_heart_rate': '144',
                'ifa_days_supplied': 30,
                'complaints_remarks':
                    'Booking contact. Vitals stable. No danger signs.',
                'name_signature': 'Midwife Beatrice',
                'next_visit_date': '2026-11-23',
              },
            ],
          },
        },
        // Stage 6: Td, Malaria Prevention, IPTp & Deworming
        'page_08': {
          'tetanus_diphtheria': {
            'tetanus_diphtheria_doses': [
              {
                'dose': 'TT1',
                'date_given': '2026-10-26',
                'batch_number': 'TD-9081'
              },
            ],
          },
          'malaria_prevention': {
            'llin_date_supplied': '2026-10-26',
            'g6pd_status': 'Normal',
          },
          'iptp': {
            'iptp_doses': [
              {
                'dose': 'IPTp 1',
                'date_given': '2026-10-26',
                'gest_age_weeks': 16
              },
            ],
          },
          'deworming': {
            'deworming_date': '2026-10-26',
          },
        },
        // Stage 7: Topics for Client Counselling / Nutrition
        'page_09': {
          'topics_client_counselling': {
            'counselling_topic_dates': [
              {
                'trimester': '1st',
                'topic': 'Nutrition and Diet',
                'counselling_date': '2026-10-26'
              },
              {
                'trimester': '1st',
                'topic': 'Danger Signs in Pregnancy',
                'counselling_date': '2026-10-26'
              },
            ],
          },
        },
        // Stage 8: Maternal Health Records – Progress Notes
        'page_10': {
          'progress_notes_anc': {
            'progress_notes':
                'Client booked at 12 weeks. High risk due to previous CS and sickle cell disease SC. Commenced on folic acid and daily multivitamins.',
          },
        },
      };

      // 1. Project into typed PregnancyRecord
      final projected = AncSchemaDomainMapper.projectPregnancyRecord(
        base: basePregnancy,
        schemaData: fullSchemaPayload,
      );

      // Verify Stage 1 projection
      expect(projected.isReferred, isTrue);
      expect(projected.referringFacility, 'Kpassa Polyclinic');
      expect(projected.previousFacilityVisitCount, 1);
      expect(projected.spouseName, 'Kofi Mensah');
      expect(projected.emergencyContactName, 'Abena Osei');

      // Verify Stage 2 projection
      expect(projected.gravida, 3);
      expect(projected.parity, 1);
      expect(projected.abortions, 1);
      expect(projected.spontaneousAbortions, 1);
      expect(projected.pastPregnancies.length, 1);
      expect(projected.pastPregnancies.first.babySex, 'Female');
      expect(projected.pastPregnancies.first.deliveryType, 'CS');
      expect(projected.isHighRisk, isTrue);
      expect(projected.highRiskFactors, contains('Previous CS'));

      // Verify Stage 3 & 4 projection
      expect(projected.lastChildBreastfeedingMonths, 12);
      expect(projected.heightCm, 163.0);
      expect(projected.bookingWeightKg, 65.0);
      expect(projected.bookingBmi, 24.5);
      expect(projected.bookingHb, 11.5);
      expect(projected.bloodGroup, 'O');
      expect(projected.rhFactor, 'Positive');
      expect(projected.sickling, 'SC');
      expect(projected.hivBooking, 'NON_REACTIVE');
      expect(projected.syphilisBooking, 'NON_REACTIVE');
      expect(projected.hbsAg, 'NEGATIVE');

      // Verify Stage 6 & 7 projection
      expect(projected.tdDoses?['TT1'], '2026-10-26');
      expect(projected.llinIssuedDate, '2026-10-26');
      expect(projected.g6pd?.result, 'Normal');
      expect(projected.dewormingDate, '2026-10-26');
      expect(projected.counsellingTopics?['Nutrition and Diet'], '2026-10-26');

      // Verify raw lossless recordBookForms storage
      expect(projected.recordBookForms['gh.mch.anc'], isNotNull);
      final rawData = projected.recordBookForms['gh.mch.anc']['data'] as Map;
      expect(rawData['page_10']['progress_notes_anc']['progress_notes'],
          contains('Client booked at 12 weeks'));

      // 2. Project into typed AncVisit
      final visits = AncSchemaDomainMapper.projectAncVisits(
        pregnancy: projected,
        schemaData: fullSchemaPayload,
        workerId: 'w-midwife-01',
      );

      expect(visits.length, 1);
      final v1 = visits.first;
      // overall visit number = prior (1) + local (1) = 2
      expect(v1.visitNumber, 2);
      expect(v1.gestationalAgeWeeks, 12);
      expect(v1.systolic, 115);
      expect(v1.diastolic, 75);
      expect(v1.fundalHeightCm, 12.0);
      expect(v1.fetalHeartRateBpm, '144');
      expect(v1.ironFolateGiven, isTrue);
      expect(v1.daysSupplied, 30);
      expect(v1.workerId, 'w-midwife-01');

      // 3. Round-trip hydration parity: populateSchemaValues reconstitutes all 8 stages
      final hydrated = AncSchemaDomainMapper.populateSchemaValues(
        pregnancy: projected,
        visits: visits,
      );

      expect(hydrated['page_04.obstetric_history.number_pregnancies'], 3);
      expect(hydrated['page_04.obstetric_history.number_births'], 1);
      expect(
          hydrated[
              'page_04.obstetric_history.previous_pregnancies.0.child_sex'],
          'Female');
      expect(hydrated['page_06.current_pregnancy.weight_at_anc1'], 65.0);
      expect(hydrated['page_07.antenatal_records.antenatal_visits.0.bp'],
          '115/75');
      expect(
          hydrated[
              'page_08.tetanus_diphtheria.tetanus_diphtheria_doses.0.date_given'],
          '2026-10-26');
    });

    test(
        'register and reporting integration: saving 8-stage ANC workflow updates registers and DHIMS2 Form A',
        () async {
      final mother = Patient(
        id: 'pat-integration-mother-8stage',
        folderNumber: 'HC-MCH-8STAGE-01',
        fullName: 'Akua Mansa Integration',
        sex: 'Female',
        dateOfBirth: '1996-05-12',
        education: GhanaEducationCodes.none.label,
        occupation: GhanaOccupationCodes.other.label,
        phone: '0249887766',
        community: 'Kpassa',
        createdAt: DateTime.now(),
        createdBy: 'widget-test',
      );
      await HealthCentreLocalStore.instance.patients.registerPatient(mother);

      // Simulate midwife completing ANC Booking via 8-Stage EMR-A workflow
      final initialPreg = PregnancyRecord(
        id: 'preg-8stage-store-01',
        patientId: mother.id,
        registeredDate: DateTime(2026, 10, 26),
        lmpDate: '2026-08-01',
        eddDate: '2027-05-08',
        gravida: 2,
        parity: 1,
        abortions: 0,
        registrationGestationalAgeWeeks: 12,
      );

      final bookingPayload = <String, dynamic>{
        'page_03': {
          'mother_book_registration': {'spouse_name': 'Kwame Mansa'},
        },
        'page_04': {
          'obstetric_history': {
            'number_pregnancies': 2,
            'number_births': 1,
            'previous_pregnancies': [
              {
                'delivery_or_loss_date': '2024-01-10',
                'place_birth': 'Health Centre',
                'mode_delivery': 'SVD',
                'delivery_outcome': 'Live Birth',
                'child_sex': 'Male',
              },
            ],
          },
        },
        'page_06': {
          'current_pregnancy': {
            'lmp_first_day': '2026-08-01',
            'edd': '2027-05-08',
            'weight_at_anc1': 62.0,
            'height': 160.0,
          },
          'investigations': {
            'investigation_results': [
              {
                'test': 'Haemoglobin (Booking)',
                'date': '2026-10-26',
                'result': '12.0'
              },
              {
                'test': 'HIV (Booking)',
                'date': '2026-10-26',
                'result': 'NON_REACTIVE'
              },
            ],
          },
        },
        'page_07': {
          'antenatal_records': {
            'antenatal_visits': [
              {
                'date': '2026-10-26',
                'weight': 62.0,
                'bp': '110/70',
                'gest_age_weeks': 12,
                'fundal_height': 12.0,
                'ifa_days_supplied': 30,
                'next_visit_date': '2026-11-23',
              },
            ],
          },
        },
        'page_08': {
          'tetanus_diphtheria': {
            'tetanus_diphtheria_doses': [
              {'dose': 'TT1', 'date_given': '2026-10-26'},
            ],
          },
        },
      };

      // Project and save pregnancy
      final projectedPreg = AncSchemaDomainMapper.projectPregnancyRecord(
        base: initialPreg,
        schemaData: bookingPayload,
        patient: mother,
      );
      final savedPreg = await HealthCentreLocalStore.instance.maternal
          .savePregnancy(projectedPreg);
      expect(savedPreg.id, initialPreg.id);

      final activeWorker =
          await HealthCentreLocalStore.instance.workers.getActiveWorker();
      final workerId = activeWorker!.id;

      // Project and record ANC Visit
      final projectedVisits = AncSchemaDomainMapper.projectAncVisits(
        pregnancy: savedPreg,
        schemaData: bookingPayload,
        workerId: workerId,
      );
      for (final v in projectedVisits) {
        await HealthCentreLocalStore.instance.maternal.recordAncVisit(v);
      }

      // 1. Verify Pregnancy appears in HealthCentreLocalStore operational registers
      final pregsInStore = await HealthCentreLocalStore.instance.maternal
          .getPregnancies(patientId: mother.id);
      expect(pregsInStore.length, 1);
      expect(pregsInStore.first.gravida, 2);
      expect(pregsInStore.first.parity, 1);
      expect(pregsInStore.first.bookingHb, 12.0);
      expect(pregsInStore.first.tdDoses?['TT1'], '2026-10-26');

      // 2. Verify ANC Visits appear in HealthCentreLocalStore
      final visitsInStore = await HealthCentreLocalStore.instance.maternal
          .getAncVisits(pregnancyId: savedPreg.id);
      expect(visitsInStore.length, 1);
      expect(visitsInStore.first.visitNumber, 1);
      expect(visitsInStore.first.systolic, 110);
      expect(visitsInStore.first.diastolic, 70);

      // 3. Verify DHIMS2 Form A monthly aggregate report accurately aggregates the schema data
      final formA = GhsMonthlyReportEngine.generateMaternalFormA(
        period: '2026-10',
        workerId: 'w-midwife-01',
        pregnancies: pregsInStore,
        ancVisits: visitsInStore,
        deliveries: const [],
        pncVisits: const [],
      );

      final map = {for (final f in formA.fields) f.key: f.value};
      expect(map['ANC_REGISTRANTS_TOTAL'], 1);
      expect(map['ANC_REGISTRANTS_1ST_TRIMESTER'], 1);

      // 4. Return path: Existing patient returns for ANC Contact 2
      final followUpPayload = Map<String, dynamic>.from(bookingPayload);
      final p07 = Map<String, dynamic>.from(bookingPayload['page_07'] as Map);
      p07['antenatal_records'] = {
        'antenatal_visits': [
          // Contact 1 (historical, preserved)
          bookingPayload['page_07']['antenatal_records']['antenatal_visits'][0],
          // Contact 2 (newly recorded contact)
          {
            'date': '2026-11-23',
            'weight': 64.0,
            'bp': '115/75',
            'gest_age_weeks': 16,
            'fundal_height': 16.0,
            'ifa_days_supplied': 30,
            'complaints_remarks': 'Contact 2. Fetal movements felt.',
            'next_visit_date': '2026-12-21',
          },
        ],
      };
      followUpPayload['page_07'] = p07;

      final updatedVisits = AncSchemaDomainMapper.projectAncVisits(
        pregnancy: savedPreg,
        schemaData: followUpPayload,
        workerId: workerId,
        existingVisits: visitsInStore,
      );

      for (final v in updatedVisits) {
        if (v.visitNumber == 2) {
          await HealthCentreLocalStore.instance.maternal.recordAncVisit(v);
        }
      }

      final allVisitsNow = await HealthCentreLocalStore.instance.maternal
          .getAncVisits(pregnancyId: savedPreg.id);
      expect(allVisitsNow.length, 2);
      expect(allVisitsNow.any((v) => v.visitNumber == 1), isTrue);
      expect(allVisitsNow.any((v) => v.visitNumber == 2), isTrue);
    });
  });

  group('EMR-A Eight-Stage ANC Workflow: Widget UI & Navigation', () {
    testWidgets(
        'renders 8-stage record book in booking mode with stage navigation and Section B tap chips',
        (tester) async {
      tester.view.physicalSize = const Size(1100, 3200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final testMother = Patient(
        id: 'pat-widget-mother-01',
        folderNumber: 'HC-MCH-WIDGET-01',
        fullName: 'Serwaa Akoto',
        sex: 'Female',
        dateOfBirth: '1998-02-14',
        education: GhanaEducationCodes.none.label,
        occupation: GhanaOccupationCodes.other.label,
        phone: '0245001122',
        community: 'Kpassa',
        createdAt: DateTime.now(),
        createdBy: 'widget-test',
      );
      await HealthCentreLocalStore.instance.patients
          .registerPatient(testMother);

      PregnancyRecord? savedRecord;

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(useMaterial3: true),
          home: MaternalRecordBookScreen(
            patient: testMother,
            mode: AncWorkflowMode.booking,
            onSaved: (p) => savedRecord = p,
          ),
        ),
      );
      await tester.pump();
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pumpAndSettle();

      // Stage 1 (Page 3) is displayed on initial booking
      expect(find.text('A. Family Identification'), findsWidgets);
      expect(find.text('MPI client identity — read only'), findsOneWidget);
      expect(find.text('Serwaa Akoto'), findsOneWidget);

      // Select Stage 2 (printed page 4: Pregnancy & Obstetric History).
      final stage2Chip = find.widgetWithText(FilterChip, 'Stage 2');
      expect(stage2Chip, findsOneWidget);
      await tester.tap(stage2Chip);
      await tester.pumpAndSettle();

      expect(find.text('B. Pregnancy Records'), findsOneWidget);
      expect(find.text('Pregnancy counts'), findsOneWidget);
      expect(find.text('Previous pregnancies (including miscarriages)'),
          findsOneWidget);

      // Expand sub-form (collapsed by default)
      await tester
          .tap(find.text('Previous pregnancies (including miscarriages)'));
      await tester.pumpAndSettle();

      // Tap Male/Female tap chips in Section B
      expect(find.text('Male'), findsOneWidget);
      expect(find.text('Female'), findsOneWidget);
      await tester.tap(find.text('Female'));
      await tester.pumpAndSettle();

      // Tap Delivery Mode SVD
      expect(find.text('SVD'), findsOneWidget);
      await tester.tap(find.text('SVD'));
      await tester.pumpAndSettle();

      // Open Major Risk Factors vertical card list
      await tester.tap(find.text('Major risk factors'));
      await tester.pumpAndSettle();

      expect(find.text('Previous CS'), findsOneWidget);
      expect(find.text('Sickle cell disease (SS, SC, CC)'), findsOneWidget);
      await tester.tap(find.text('Previous CS'));
      await tester.pumpAndSettle();

      // Next Page button navigates sequentially
      final nextPageBtn = find.text('Continue to Stage 3 →');
      expect(nextPageBtn, findsOneWidget);
      await tester.tap(nextPageBtn);
      await tester.pumpAndSettle();

      // Should now be on Page 5 (Stage 3)
      expect(
          find.text(
              'Pregnancy history, health history and initial examination'),
          findsOneWidget);

      // Save draft from AppBar
      final saveDraftBtn = find.text('Save draft');
      expect(saveDraftBtn, findsOneWidget);
      await tester.tap(saveDraftBtn);
      await tester.pumpAndSettle();

      expect(savedRecord, isNotNull);
      expect(savedRecord!.patientId, testMother.id);
    });

    testWidgets(
        'renders MaternalWorkspaceScreen booking form with Booklet P. 5 Block C & tap options',
        (tester) async {
      final testMother = Patient(
        id: 'pt-block-c-01',
        fullName: 'Abena Mansa',
        folderNumber: 'MCH-2026-002',
        dateOfBirth: '1996-05-20',
        sex: 'Female',
        education: GhanaEducationCodes.none.label,
        occupation: GhanaOccupationCodes.other.label,
        phone: '0241234567',
        community: 'Adenta',
        nextOfKinName: 'Kofi Mensah',
        nextOfKinPhone: '0249876543',
        nextOfKinRelationship: 'Husband',
        createdAt: DateTime.now(),
        createdBy: 'widget-test',
      );
      await HealthCentreLocalStore.instance.patients
          .registerPatient(testMother);

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(useMaterial3: true),
          home: MaternalWorkspaceScreen(
            onNavigate: (_) {},
            initialPatient: testMother,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Form header
      expect(find.text('A. ANC BOOKING & DATING'), findsOneWidget);

      // Section 1: Pre-populated Spouse details from registration Next-of-Kin
      expect(find.text('Kofi Mensah'), findsWidgets);
      expect(find.text('0249876543'), findsWidgets);

      // Section 2: Referral toggle is reporting-only
      expect(
        find.text(
            'Client referred / transferred from another facility? (Reporting only)'),
        findsOneWidget,
      );

      // Scroll down to Section 5: Health History, Social Risk Factors & Infant Feeding
      await tester.drag(find.byType(ListView), const Offset(0, -1200));
      await tester.pumpAndSettle();

      expect(
        find.text(
            '5. HEALTH HISTORY, SOCIAL RISK FACTORS & INFANT FEEDING (BOOKLET P. 5)'),
        findsOneWidget,
      );
      expect(find.text('Infant Feeding (Last Child)'), findsOneWidget);
      expect(find.text('Medical and Surgical History'), findsOneWidget);
      expect(find.text('Social Risk Factors'), findsOneWidget);
      expect(find.text('Family History'), findsOneWidget);

      // Toggle Hypertension in Medical History
      final hypertensionToggles = find.text('Hypertension');
      expect(hypertensionToggles, findsWidgets);

      // Scroll down to Section 6: Physical Examination at First Visit
      await tester.drag(find.byType(ListView), const Offset(0, -800));
      await tester.pumpAndSettle();

      expect(
        find.text(
            '6. PHYSICAL EXAMINATION AT FIRST VISIT & BOOKING VITALS (BOOKLET P. 5)'),
        findsOneWidget,
      );
      expect(find.text('General condition'), findsOneWidget);
      expect(find.text('Breasts'), findsOneWidget);
      expect(find.text('Abdomen'), findsOneWidget);
      expect(find.text('Heart'), findsOneWidget);
      expect(find.text('Lung'), findsOneWidget);

      // Toggle General condition from Normal to Abnormal
      final abnormalButtons = find.text('Abnormal');
      expect(abnormalButtons, findsWidgets);
      await tester.tap(abnormalButtons.first);
      await tester.pumpAndSettle();

      // Conditional abnormal detail textfield appears
      expect(
        find.text(
            'Describe general condition abnormality (e.g. pallor, jaundice, distress)...'),
        findsOneWidget,
      );

      // Scroll down to Section 7: Baseline Labs & Screening
      await tester.drag(find.byType(ListView), const Offset(0, -1200));
      await tester.pumpAndSettle();

      expect(find.text('Urine protein'), findsOneWidget);
      expect(find.text('Urine sugar'), findsOneWidget);
      expect(find.text('Malaria blood film (BF)'), findsOneWidget);
    });
  });
}
