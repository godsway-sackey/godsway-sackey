import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_centre_app/gs_healthos_rch.dart';

void main() {
  group('Family Planning Models & Schemas', () {
    test('commodity choices are constrained to the client sex', () {
      final maleMethods = FpCommodityRow.availableForClientSex('male');
      final femaleMethods = FpCommodityRow.availableForClientSex('female');

      expect(maleMethods, contains(FpCommodityRow.maleCondomLatex));
      expect(maleMethods, contains(FpCommodityRow.vasectomy));
      expect(maleMethods, isNot(contains(FpCommodityRow.dmpaScProviderAdmin)));
      expect(femaleMethods, contains(FpCommodityRow.dmpaScProviderAdmin));
      expect(femaleMethods, isNot(contains(FpCommodityRow.vasectomy)));
    });

    test('FpClientEnrollment serializes and deserializes cleanly', () {
      final enrollment = FpClientEnrollment(
        enrollmentId: 'fp-enroll-01',
        patientId: 'pat-01',
        facilityId: 'fac-chps',
        fpRegistrationNumber: 'FP-101/26',
        firstRegistrationDate: '2026-10-10',
        registerBookYear: 2026,
        patientSnapshot: const FpPatientSnapshot(
          displayName: 'Akosua Mensah',
          nhisNumber: 'NHIS-12345',
          sexAtRegistration: 'female',
          ageYearsAtRegistration: 26,
          maritalStatus: 'married',
          parity: 2,
        ),
        fpHistory: const FpHistory(
          priorModernMethodUse: 'no',
          firstEverAttestation: 'confirmed_first_ever',
          currentMethod: FpCodedConcept(
            system: 'ghs-fp-methods',
            code: 'dmpa_sc_provider_admin',
            display: 'Sayana Press',
          ),
        ),
        registeredByWorkerId: 'worker-cho-1',
        createdAt: '2026-10-10T08:30:00Z',
      );

      final json = enrollment.toJson();
      expect(json['enrollmentId'], 'fp-enroll-01');
      expect(json['fpRegistrationNumber'], 'FP-101/26');
      expect(json['schemaVersion'], '1.0.0');

      final reconstructed = FpClientEnrollment.fromJson(json);
      expect(reconstructed.patientSnapshot.displayName, 'Akosua Mensah');
      expect(
          reconstructed.fpHistory.firstEverAttestation, 'confirmed_first_ever');
      expect(reconstructed.registerBookYear, 2026);
    });

    test(
        'FpServiceContact serializes and deserializes cleanly (including counselling-only with null enrollmentId)',
        () {
      final contact = FpServiceContact(
        contactId: 'fp-contact-01',
        encounterId: 'enc-01',
        enrollmentId: null, // Null for counselling-only
        patientId: 'pat-02',
        facilityId: 'fac-chps',
        occurredAt: '2026-10-10T11:00:00Z',
        localServiceDate: '2026-10-10',
        workerId: 'worker-cho-1',
        visitReason: const ['counselling_only'],
        historyAtContact: const FpHistoryAtContact(
          modernFpEverBeforeToday: 'unknown',
          priorQualifyingAcceptorContactThisYear: 'unknown',
        ),
        sourceClassification: 'counselling_only',
        counsellingProvided: true,
        ageYearsAtContact: 22,
        idempotencyKey: 'idemp-counsel-01',
      );

      final json = contact.toJson();
      expect(json['enrollmentId'], isNull);
      expect(json['sourceClassification'], 'counselling_only');

      final reconstructed = FpServiceContact.fromJson(json);
      expect(reconstructed.contactId, 'fp-contact-01');
      expect(reconstructed.enrollmentId, isNull);
      expect(reconstructed.counsellingProvided, isTrue);
    });
  });

  group('GHS FP Classification Engine', () {
    test('Rule 1: Counselling-only contact is classified as counselling_only',
        () {
      final res = FpClassificationEngine.classifyContact(
        counsellingOnlyVisit: true,
        modernFpEverBeforeToday: 'no',
        hasPriorQualifyingContactThisYear: false,
        hasCommodityIssued: false,
        hasModernMethodAcceptedOrActive: false,
        isRemovalOrReviewOnly: false,
      );
      expect(res.type, FpClassificationType.counsellingOnly);
      expect(res.basis, contains('counselling only'));
    });

    test('Rule 2: Unknown prior history is classified as unresolved', () {
      final res = FpClassificationEngine.classifyContact(
        counsellingOnlyVisit: false,
        modernFpEverBeforeToday: 'unknown',
        hasPriorQualifyingContactThisYear: false,
        hasCommodityIssued: true,
        hasModernMethodAcceptedOrActive: true,
        isRemovalOrReviewOnly: false,
      );
      expect(res.type, FpClassificationType.unresolved);
    });

    test(
        'Rule 3: First-ever modern method accepted is classified as new_acceptor_first_ever',
        () {
      final res = FpClassificationEngine.classifyContact(
        counsellingOnlyVisit: false,
        modernFpEverBeforeToday: 'no',
        hasPriorQualifyingContactThisYear: false,
        hasCommodityIssued: true,
        hasModernMethodAcceptedOrActive: true,
        isRemovalOrReviewOnly: false,
      );
      expect(res.type, FpClassificationType.newAcceptorFirstEver);
    });

    test(
        'Rule 4a: Prior user first visit in year with commodities is continuing_acceptor_with_commodities',
        () {
      final res = FpClassificationEngine.classifyContact(
        counsellingOnlyVisit: false,
        modernFpEverBeforeToday: 'yes',
        hasPriorQualifyingContactThisYear: false,
        hasCommodityIssued: true,
        hasModernMethodAcceptedOrActive: true,
        isRemovalOrReviewOnly: false,
      );
      expect(res.type, FpClassificationType.continuingAcceptorWithCommodities);
    });

    test(
        'Rule 4b: Prior user first visit in year without commodities is continuing_acceptor_without_commodities',
        () {
      final res = FpClassificationEngine.classifyContact(
        counsellingOnlyVisit: false,
        modernFpEverBeforeToday: 'yes',
        hasPriorQualifyingContactThisYear: false,
        hasCommodityIssued: false,
        hasModernMethodAcceptedOrActive: true,
        isRemovalOrReviewOnly: false,
      );
      expect(
          res.type, FpClassificationType.continuingAcceptorWithoutCommodities);
    });

    test(
        'Rule 5a: Subsequent visit in year with commodities is fp_visit_with_commodities',
        () {
      final res = FpClassificationEngine.classifyContact(
        counsellingOnlyVisit: false,
        modernFpEverBeforeToday: 'yes',
        hasPriorQualifyingContactThisYear: true,
        hasCommodityIssued: true,
        hasModernMethodAcceptedOrActive: true,
        isRemovalOrReviewOnly: false,
      );
      expect(res.type, FpClassificationType.fpVisitWithCommodities);
    });

    test(
        'Rule 5b: Subsequent visit in year without commodities is fp_visit_without_commodities',
        () {
      final res = FpClassificationEngine.classifyContact(
        counsellingOnlyVisit: false,
        modernFpEverBeforeToday: 'yes',
        hasPriorQualifyingContactThisYear: true,
        hasCommodityIssued: false,
        hasModernMethodAcceptedOrActive: true,
        isRemovalOrReviewOnly: true,
      );
      expect(res.type, FpClassificationType.fpVisitWithoutCommodities);
    });

    test('Age calculation and age banding adheres to GHS specifications', () {
      expect(
          FpClassificationEngine.calculateAge('2014-05-10', '2026-10-10'), 12);
      expect(FpAgeBand.fromAge(12), FpAgeBand.age10To14);

      expect(
          FpClassificationEngine.calculateAge('2009-02-15', '2026-10-10'), 17);
      expect(FpAgeBand.fromAge(17), FpAgeBand.age15To19);

      expect(
          FpClassificationEngine.calculateAge('2004-07-20', '2026-10-10'), 22);
      expect(FpAgeBand.fromAge(22), FpAgeBand.age20To24);

      expect(
          FpClassificationEngine.calculateAge('1999-11-01', '2026-10-10'), 26);
      expect(FpAgeBand.fromAge(26), FpAgeBand.age25To29);

      expect(
          FpClassificationEngine.calculateAge('1994-01-30', '2026-10-10'), 32);
      expect(FpAgeBand.fromAge(32), FpAgeBand.age30To34);

      expect(
          FpClassificationEngine.calculateAge('1988-08-14', '2026-10-10'), 38);
      expect(FpAgeBand.fromAge(38), FpAgeBand.age35Plus);
    });
  });

  group('Stores FEFO Inventory Allocation', () {
    test('does not create an assumed stock balance for a new repository',
        () async {
      final repo = MemoryFpRepository();

      expect(await repo.getStockBatches(), isEmpty);
    });

    test(
        'Allocates from earliest expiry batch first and reduces stock remaining',
        () async {
      final repo = MemoryFpRepository(
        initialBatches: [
          const FpStockBatch(
            id: 'batch-later',
            commodityRowId: FpCommodityRow.maleCondomLatex,
            batchNumber: 'MC-2028-12',
            expiryDate: '2028-12-31',
            quantityRemaining: 100,
          ),
          const FpStockBatch(
            id: 'batch-earlier',
            commodityRowId: FpCommodityRow.maleCondomLatex,
            batchNumber: 'MC-2027-04',
            expiryDate: '2027-04-30',
            quantityRemaining: 50,
          ),
        ],
      );

      final alloc = await repo.allocateFefo(
        commodityRowId: FpCommodityRow.maleCondomLatex,
        quantity: 20,
        workerId: 'worker-01',
        patientId: 'pat-01',
      );

      expect(alloc.length, 1);
      expect(alloc.first.batchNumber, 'MC-2027-04'); // Earliest expiry chosen!
      expect(alloc.first.quantityAllocated, 20);

      final batchesAfter = await repo.getStockBatches(
          commodityRowId: FpCommodityRow.maleCondomLatex);
      final earlierBatch =
          batchesAfter.firstWhere((b) => b.id == 'batch-earlier');
      expect(earlierBatch.quantityRemaining, 30);
    });

    test(
        'Splits allocation across multiple batches when single batch is insufficient',
        () async {
      final repo = MemoryFpRepository(
        initialBatches: [
          const FpStockBatch(
            id: 'b1',
            commodityRowId: FpCommodityRow.dmpaScProviderAdmin,
            batchNumber: 'SAY-EXP-EARLY',
            expiryDate: '2027-01-31',
            quantityRemaining: 5,
          ),
          const FpStockBatch(
            id: 'b2',
            commodityRowId: FpCommodityRow.dmpaScProviderAdmin,
            batchNumber: 'SAY-EXP-LATER',
            expiryDate: '2027-10-31',
            quantityRemaining: 10,
          ),
        ],
      );

      final allocs = await repo.allocateFefo(
        commodityRowId: FpCommodityRow.dmpaScProviderAdmin,
        quantity: 8,
        workerId: 'worker-01',
        patientId: 'pat-01',
      );

      expect(allocs.length, 2);
      expect(allocs[0].batchNumber, 'SAY-EXP-EARLY');
      expect(allocs[0].quantityAllocated, 5);
      expect(allocs[1].batchNumber, 'SAY-EXP-LATER');
      expect(allocs[1].quantityAllocated, 3);

      final batches = await repo.getStockBatches(
          commodityRowId: FpCommodityRow.dmpaScProviderAdmin);
      expect(batches.firstWhere((b) => b.id == 'b1').quantityRemaining, 0);
      expect(batches.firstWhere((b) => b.id == 'b2').quantityRemaining, 7);
    });

    test('Throws StateError if total in-date stock is insufficient', () async {
      final repo = MemoryFpRepository(
        initialBatches: [
          const FpStockBatch(
            id: 'b1',
            commodityRowId: FpCommodityRow.copperTcu380aIud,
            batchNumber: 'IUD-01',
            expiryDate: '2029-01-31',
            quantityRemaining: 2,
          ),
        ],
      );

      expect(
        () => repo.allocateFefo(
          commodityRowId: FpCommodityRow.copperTcu380aIud,
          quantity: 10,
          workerId: 'worker-01',
          patientId: 'pat-01',
        ),
        throwsA(isA<StateError>()),
      );
    });
  });

  group('FP service entry safety', () {
    testWidgets(
        'requires explicit patient selection and does not invent a client',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: FpWorkspaceScreen(
            facilityMetadata: const FacilityMetadataSnapshot(
              facilityName: 'Test CHPS',
              subDistrict: 'Test sub-district',
              district: 'Test district',
              region: 'Test region',
              facilityIdentifier: 'facility-test',
              facilityType: 'CHPS',
            ),
            currentWorkerId: 'worker-test',
            repository: MemoryFpRepository(),
            initialPatients: const [
              FpPatientSummary(
                id: 'patient-1',
                displayName: 'Known Client',
                ageYears: 19,
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Akosua Mensah'), findsNothing);
      await tester.tap(find.text('Record family planning visit'));
      await tester.pumpAndSettle();

      final patientPicker =
          tester.widget<DropdownButtonFormField<FpPatientSummary>>(
        find.byWidgetPredicate(
          (widget) => widget is DropdownButtonFormField<FpPatientSummary>,
        ),
      );
      expect(patientPicker.initialValue, isNull);
      expect(find.textContaining('Phone:'), findsNothing);
    });
  });

  group('FP Reporting & Projections', () {
    late MemoryFpRepository repo;

    setUp(() {
      repo = MemoryFpRepository();
    });

    test(
        'FP Client Register and Daily Logbook generate automatically without duplicate entry',
        () async {
      final enrollment = FpClientEnrollment(
        enrollmentId: 'enroll-01',
        patientId: 'pat-01',
        facilityId: 'fac-01',
        fpRegistrationNumber: 'FP-101/26',
        firstRegistrationDate: '2026-10-10',
        registerBookYear: 2026,
        patientSnapshot: const FpPatientSnapshot(
          displayName: 'Demo Client',
          ageYearsAtRegistration: 26,
          maritalStatus: 'married',
        ),
        fpHistory: const FpHistory(
          priorModernMethodUse: 'no',
          firstEverAttestation: 'confirmed_first_ever',
          currentMethod: FpCodedConcept(
            system: 'ghs',
            code: 'dmpa_sc_provider_admin',
            display: 'Sayana Press',
          ),
        ),
        registeredByWorkerId: 'worker-01',
        createdAt: '2026-10-10T09:00:00Z',
      );

      final contactDay1 = FpServiceContact(
        contactId: 'contact-01',
        encounterId: 'enc-01',
        enrollmentId: 'enroll-01',
        patientId: 'pat-01',
        facilityId: 'fac-01',
        occurredAt: '2026-10-10T09:00:00Z',
        localServiceDate: '2026-10-10',
        workerId: 'worker-01',
        visitReason: const ['method_initiation'],
        historyAtContact: const FpHistoryAtContact(
          modernFpEverBeforeToday: 'no',
          priorQualifyingAcceptorContactThisYear: 'no',
        ),
        sourceClassification: 'new_acceptor_first_ever',
        methodEvents: const [
          FpMethodEvent(
            methodCode: FpCodedConcept(
                system: 'ghs',
                code: 'dmpa_sc_provider_admin',
                display: 'Sayana Press'),
            action: 'initiated',
            performed: true,
          ),
        ],
        actualCommodityIssues: const [
          FpCommodityIssue(
            catalogItemId: 'dmpa_sc_provider_admin',
            quantityActuallyIssued: 1,
            unit: 'dose',
          ),
        ],
        counsellingProvided: true,
        ageYearsAtContact: 26,
        idempotencyKey: 'idemp-01',
      );

      final contactMonth11 = FpServiceContact(
        contactId: 'contact-02',
        encounterId: 'enc-02',
        enrollmentId: 'enroll-01',
        patientId: 'pat-01',
        facilityId: 'fac-01',
        occurredAt: '2026-11-12T10:00:00Z',
        localServiceDate: '2026-11-12',
        workerId: 'worker-01',
        visitReason: const ['resupply'],
        historyAtContact: const FpHistoryAtContact(
          modernFpEverBeforeToday: 'yes',
          priorQualifyingAcceptorContactThisYear: 'yes',
        ),
        sourceClassification: 'fp_visit_with_commodities',
        methodEvents: const [
          FpMethodEvent(
            methodCode: FpCodedConcept(
                system: 'ghs',
                code: 'dmpa_sc_provider_admin',
                display: 'Sayana Press'),
            action: 'resupplied',
            performed: true,
          ),
        ],
        actualCommodityIssues: const [
          FpCommodityIssue(
            catalogItemId: 'dmpa_sc_provider_admin',
            quantityActuallyIssued: 1,
            unit: 'dose',
          ),
        ],
        counsellingProvided: true,
        ageYearsAtContact: 26,
        idempotencyKey: 'idemp-02',
      );

      await repo.saveEnrollment(enrollment);
      await repo.saveContact(contactDay1);
      await repo.saveContact(contactMonth11);

      // 1. Generate Client Register
      final registerRows = FpReportingEngine.compileClientRegister(
        enrollments: [enrollment],
        contacts: [contactDay1, contactMonth11],
        reportYear: 2026,
      );

      expect(registerRows.length, 1);
      final rRow = registerRows.first;
      expect(rRow.fpRegistrationNumber, 'FP-101/26');
      expect(rRow.newAcceptorYn, 'Y');
      expect(rRow.monthlyMarks.oct.length, 1); // 10th month mark
      expect(rRow.monthlyMarks.oct.first.notation, 'Sayana Press');
      expect(rRow.monthlyMarks.nov.length, 1); // 11th month mark
      expect(rRow.monthlyMarks.nov.first.notation, 'Sayana Press');

      // 2. Generate Daily Logbook
      final logbookRows = FpReportingEngine.compileDailyLogbook(
        contacts: [contactDay1, contactMonth11],
        enrollmentsById: {'enroll-01': enrollment},
      );

      expect(logbookRows.length, 2);
      expect(
          logbookRows.any((l) => l.statusClassification == '1st Ever'), isTrue);
      expect(logbookRows.any((l) => l.statusClassification == 'Visit'), isTrue);
    });

    test(
        'Form B Page 1 Commodity Returns reconciles stock balances and payments',
        () {
      final contacts = [
        FpServiceContact(
          contactId: 'c1',
          encounterId: 'e1',
          enrollmentId: 'en1',
          patientId: 'p1',
          facilityId: 'f1',
          occurredAt: '2026-10-05T09:00:00Z',
          localServiceDate: '2026-10-05',
          workerId: 'w1',
          visitReason: const ['resupply'],
          historyAtContact: const FpHistoryAtContact(
            modernFpEverBeforeToday: 'yes',
            priorQualifyingAcceptorContactThisYear: 'no',
          ),
          sourceClassification: 'continuing_acceptor_with_commodities',
          actualCommodityIssues: const [
            FpCommodityIssue(
              catalogItemId: FpCommodityRow.maleCondomLatex,
              quantityActuallyIssued: 10,
              unit: 'pieces',
              issueSource: 'ghs',
            ),
          ],
          counsellingProvided: true,
          ageYearsAtContact: 25,
          idempotencyKey: 'k1',
        ),
      ];

      final page1 = FpReportingEngine.compileFormBPage1(
        monthContacts: contacts,
        openingBalances: {FpCommodityRow.maleCondomLatex: 100},
        receiptsGhs: {FpCommodityRow.maleCondomLatex: 50},
        lossesExpired: {FpCommodityRow.maleCondomLatex: 5},
        unitPrices: {FpCommodityRow.maleCondomLatex: 2.0},
      );

      final condomRow = page1.firstWhere(
          (r) => r.commodityRowId == FpCommodityRow.maleCondomLatex);
      expect(condomRow.beginningBalance, 100);
      expect(condomRow.totalReceived, 50);
      expect(condomRow.totalIssued, 10);
      expect(condomRow.lostDemonstrationExpired, 5);
      expect(condomRow.endingBalance, 135); // 100 + 50 - 10 - 5 = 135
      expect(condomRow.unitPriceCedis, 2.0);
      expect(condomRow.cedisCollected, 20.0); // 10 issued * 2.0
      expect(condomRow.cedisRetained, 10.0); // 50% retained
    });

    test('Form B Page 2 demographic matrix stratifies by method and age band',
        () {
      final contacts = [
        // 1st Ever Acceptor, 26 yrs (band 25-29) -> Sayana Press
        FpServiceContact(
          contactId: 'c1',
          encounterId: 'e1',
          enrollmentId: 'en1',
          patientId: 'p1',
          facilityId: 'f1',
          occurredAt: '2026-10-05T09:00:00Z',
          localServiceDate: '2026-10-05',
          workerId: 'w1',
          visitReason: const ['method_initiation'],
          historyAtContact: const FpHistoryAtContact(
            modernFpEverBeforeToday: 'no',
            priorQualifyingAcceptorContactThisYear: 'no',
          ),
          sourceClassification: 'new_acceptor_first_ever',
          methodEvents: const [
            FpMethodEvent(
              methodCode: FpCodedConcept(
                  system: 'ghs',
                  code: 'dmpa_sc_provider_admin',
                  display: 'Sayana'),
              action: 'initiated',
              performed: true,
            ),
          ],
          counsellingProvided: true,
          maritalStatusAtContact: 'married',
          ageYearsAtContact: 26,
          idempotencyKey: 'k1',
        ),
        // Counselling Only, 16 yrs (band 15-19)
        FpServiceContact(
          contactId: 'c2',
          encounterId: 'e2',
          enrollmentId: null,
          patientId: 'p2',
          facilityId: 'f1',
          occurredAt: '2026-10-06T10:00:00Z',
          localServiceDate: '2026-10-06',
          workerId: 'w1',
          visitReason: const ['counselling_only'],
          historyAtContact: const FpHistoryAtContact(
            modernFpEverBeforeToday: 'unknown',
            priorQualifyingAcceptorContactThisYear: 'unknown',
          ),
          sourceClassification: 'counselling_only',
          counsellingProvided: true,
          maritalStatusAtContact: 'never_married',
          ageYearsAtContact: 16,
          idempotencyKey: 'k2',
        ),
      ];

      final page2 =
          FpReportingEngine.compileFormBPage2(monthContacts: contacts);
      final sayanaRow = page2.methodRows.firstWhere(
          (r) => r.commodityRowId == FpCommodityRow.dmpaScProviderAdmin);

      expect(sayanaRow.newAcceptors.age25To29, 1);
      expect(sayanaRow.newAcceptors.total, 1);

      // Check marital / counselling counts
      final band15To19 =
          page2.maritalRows.firstWhere((m) => m.ageBand == FpAgeBand.age15To19);
      expect(band15To19.counselledOnly, 1);

      final band25To29 =
          page2.maritalRows.firstWhere((m) => m.ageBand == FpAgeBand.age25To29);
      expect(band25To29.married, 1);
    });

    test(
        'Form B2 compiles method statistics and separate removals / other statistics',
        () {
      final contacts = [
        // Continuing client with IUD removal
        FpServiceContact(
          contactId: 'c1',
          encounterId: 'e1',
          enrollmentId: 'en1',
          patientId: 'p1',
          facilityId: 'f1',
          occurredAt: '2026-10-08T09:00:00Z',
          localServiceDate: '2026-10-08',
          workerId: 'w1',
          visitReason: const ['removal'],
          historyAtContact: const FpHistoryAtContact(
            modernFpEverBeforeToday: 'yes',
            priorQualifyingAcceptorContactThisYear: 'yes',
          ),
          sourceClassification: 'fp_visit_without_commodities',
          methodEvents: const [
            FpMethodEvent(
              methodCode: FpCodedConcept(
                  system: 'ghs', code: 'copper_tcu380a_iud', display: 'IUD'),
              action: 'removed',
              performed: true,
            ),
          ],
          counsellingProvided: true,
          ageYearsAtContact: 30,
          idempotencyKey: 'k1',
        ),
        // 1st Ever Acceptor with Norigynon (Row O)
        FpServiceContact(
          contactId: 'c2',
          encounterId: 'e2',
          enrollmentId: 'en2',
          patientId: 'p2',
          facilityId: 'f1',
          occurredAt: '2026-10-09T09:00:00Z',
          localServiceDate: '2026-10-09',
          workerId: 'w1',
          visitReason: const ['method_initiation'],
          historyAtContact: const FpHistoryAtContact(
            modernFpEverBeforeToday: 'no',
            priorQualifyingAcceptorContactThisYear: 'no',
          ),
          sourceClassification: 'new_acceptor_first_ever',
          actualCommodityIssues: const [
            FpCommodityIssue(
              catalogItemId: FpCommodityRow.cicNorigynon,
              quantityActuallyIssued: 1,
              unit: 'dose',
            ),
          ],
          counsellingProvided: true,
          ageYearsAtContact: 24,
          idempotencyKey: 'k2',
        ),
      ];

      final b2Rows = FpReportingEngine.compileFormB2(monthContacts: contacts);

      // Check Norigynon (Row O)
      final norigynonRow =
          b2Rows.firstWhere((r) => r.rowId == FpFormB2Row.oNorigynon);
      expect(norigynonRow.firstEver, 1);

      // Check Other Statistics: IUD Removals
      final removalRow =
          b2Rows.firstWhere((r) => r.rowId == FpFormB2Row.otherIudRemovals);
      expect(removalRow.continuing, 1);

      // Verify C and D Female Condom are preserved as distinct rows from source
      expect(b2Rows.any((r) => r.rowId == FpFormB2Row.cFemaleCondom), isTrue);
      expect(b2Rows.any((r) => r.rowId == FpFormB2Row.dFemaleCondom), isTrue);
    });

    test('Print layout HTML renders valid HTML documents without error', () {
      final registerHtml = FpPrintLayouts.renderClientRegisterHtml(
        facilityName: 'Tetegu CHPS Compound',
        district: 'Weija-Gbawe',
        region: 'Greater Accra',
        reportYear: 2026,
        rows: const [],
      );
      expect(registerHtml, contains('FAMILY PLANNING CLIENT REGISTER'));
      expect(registerHtml, contains('Tetegu CHPS Compound'));

      final logbookHtml = FpPrintLayouts.renderDailyLogbookHtml(
        facilityName: 'Tetegu CHPS Compound',
        district: 'Weija-Gbawe',
        region: 'Greater Accra',
        periodLabel: '10/2026',
        rows: const [],
      );
      expect(logbookHtml, contains('FAMILY PLANNING DAILY LOG BOOK'));

      final formBHtml = FpPrintLayouts.renderFormBHtml(
        facilityName: 'Tetegu CHPS Compound',
        district: 'Weija-Gbawe',
        region: 'Greater Accra',
        month: 10,
        year: 2026,
        page1Rows: const [],
        page2Data: const FormBPage2Result(methodRows: [], maritalRows: []),
      );
      expect(formBHtml, contains('FORM B — FAMILY PLANNING RETURNS'));
      expect(formBHtml, contains('Page 1 — Commodity Returns'));
      expect(
          formBHtml, contains('Page 2 — Types of Clients by Method and Age'));

      final formB2Html = FpPrintLayouts.renderFormB2Html(
        facilityName: 'Tetegu CHPS Compound',
        district: 'Weija-Gbawe',
        region: 'Greater Accra',
        month: 10,
        year: 2026,
        rows: const [],
      );
      expect(formB2Html,
          contains('FORM B2: MONTHLY FAMILY PLANNING SERVICES STATISTICS'));
    });
  });
}
