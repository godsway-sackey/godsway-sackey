import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_centre_app/gs_healthos_rch.dart';

void main() {
  group('GHS Family Planning Registers & Attendance Tests', () {
    late MemoryFpRepository repo;

    setUp(() {
      repo = MemoryFpRepository();
    });

    testWidgets(
        'Renders Daily Log Book and Client Register tabs with source columns',
        (tester) async {
      final enrollment = const FpClientEnrollment(
        enrollmentId: 'enroll-01',
        patientId: 'pat-01',
        facilityId: 'fac-01',
        fpRegistrationNumber: 'FP-101/26',
        firstRegistrationDate: '2026-10-10',
        registerBookYear: 2026,
        patientSnapshot: FpPatientSnapshot(
          displayName: 'Ama Serwaa',
          nhisNumber: 'NHIS-998877',
          phoneE164: '0241234567',
          address: 'Kpassa Zongo',
          ageYearsAtRegistration: 24,
          maritalStatus: 'married',
          parity: 2,
        ),
        fpHistory: FpHistory(
          priorModernMethodUse: 'yes',
          firstEverAttestation: 'not_first_ever',
          currentMethod: FpCodedConcept(
            system: 'ghs',
            code: 'dmpa_sc_provider_admin',
            display: 'Sayana Press',
          ),
        ),
        registeredByWorkerId: 'cho-01',
        createdAt: '2026-10-10T08:30:00Z',
      );

      final contact = const FpServiceContact(
        contactId: 'contact-01',
        encounterId: 'enc-01',
        enrollmentId: 'enroll-01',
        patientId: 'pat-01',
        facilityId: 'fac-01',
        occurredAt: '2026-10-10T09:00:00Z',
        localServiceDate: '2026-10-10',
        workerId: 'cho-01',
        visitReason: ['resupply'],
        historyAtContact: FpHistoryAtContact(
          modernFpEverBeforeToday: 'yes',
          priorQualifyingAcceptorContactThisYear: 'yes',
        ),
        sourceClassification: 'fp_visit_with_commodities',
        methodEvents: [
          FpMethodEvent(
            methodCode: FpCodedConcept(
              system: 'ghs',
              code: 'dmpa_sc_provider_admin',
              display: 'Sayana Press',
            ),
            action: 'resupplied',
            performed: true,
          ),
        ],
        actualCommodityIssues: [
          FpCommodityIssue(
            catalogItemId: 'dmpa_sc_provider_admin',
            quantityActuallyIssued: 1,
            unit: 'dose',
          ),
        ],
        counsellingProvided: true,
        maleInvolvement: true,
        ageYearsAtContact: 24,
        idempotencyKey: 'idem-01',
        remarks: 'Client tolerated well',
      );

      await repo.saveEnrollment(enrollment);
      await repo.saveContact(contact);

      await tester.pumpWidget(
        MaterialApp(
          home: FpWorkspaceScreen(
            facilityMetadata: const FacilityMetadataSnapshot(
              facilityName: 'Kpassa CHPS',
              subDistrict: 'Kpassa',
              district: 'Nkwanta North',
              region: 'Oti Region',
              facilityIdentifier: 'fac-01',
              facilityType: 'CHPS',
            ),
            currentWorkerId: 'cho-01',
            repository: repo,
            initialPatients: const [
              FpPatientSummary(
                id: 'pat-01',
                displayName: 'Ama Serwaa (FP-101/26)',
                nhisNumber: 'NHIS-998877',
                phone: '0241234567',
                address: 'Kpassa Zongo',
                ageYears: 24,
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Fixture contacts were recorded in October 2026. Select their source
      // period explicitly; opening the current month silently shows no rows.
      final currentMonthLabel = 'Month ${DateTime.now().month}';
      if (currentMonthLabel != 'Month 10') {
        await tester.tap(find.text(currentMonthLabel).first);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Month 10').last);
        await tester.pumpAndSettle();
      }
      // The fixture year is fixed too, so keep the test independent of today.
      if (DateTime.now().year != 2026) {
        await tester.tap(find.text('${DateTime.now().year}').first);
        await tester.pumpAndSettle();
        await tester.tap(find.text('2026').last);
        await tester.pumpAndSettle();
      }

      // 1. Verify Daily Log Book Tab is default active tab
      expect(find.text('GHANA HEALTH SERVICE — FP DAILY LOG BOOK'),
          findsOneWidget);
      expect(find.text('Record family planning visit'), findsOneWidget);
      expect(find.text('View / Print Daily Logbook'), findsOneWidget);

      // Verify Daily Log table columns
      expect(find.text('Client Reg No'), findsOneWidget);
      expect(find.text('NHIS Number'), findsOneWidget);
      expect(find.text('Client Name'), findsOneWidget);
      expect(find.text('Male Involv.'), findsOneWidget);
      expect(find.text('Commodities Dispensed'), findsOneWidget);

      // Verify row data in Daily Log
      expect(find.text('FP-101/26'), findsOneWidget);
      expect(find.text('Ama Serwaa'), findsOneWidget);
      expect(find.text('NHIS-998877'), findsOneWidget);

      // 2. Switch to New Acceptors / Client Register Tab
      await tester.tap(find.text('New Acceptors (Register)'));
      await tester.pumpAndSettle();

      expect(find.text('GHANA HEALTH SERVICE — FP CLIENT REGISTER'),
          findsOneWidget);
      expect(find.text('Register New Acceptor'), findsOneWidget);
      expect(find.text('View / Print GHS Register'), findsOneWidget);

      // Verify Client Register table columns
      expect(find.text('FP Reg No'), findsOneWidget);
      expect(find.text('Reg. Date'), findsOneWidget);
      expect(find.text('NHIS Card'), findsOneWidget);
      expect(find.text('Client Name'), findsOneWidget);
      expect(find.text('Current Method'), findsOneWidget);
      expect(find.text('PP FP'), findsOneWidget);
      expect(find.text('Oct'), findsOneWidget);

      // Verify row data in Client Register
      expect(find.text('Ama Serwaa'), findsOneWidget);
      expect(find.text('Kpassa Zongo'), findsOneWidget);
      expect(find.text('0241234567'), findsOneWidget);

      // 3. Switch to Monthly Reports Tab
      await tester.tap(find.text('Reports (Form B & B2)'));
      await tester.pumpAndSettle();

      expect(find.text('Recompile Reports'), findsOneWidget);
      expect(find.text('View / Print Form B (2-Page A4)'), findsOneWidget);
      expect(find.text('View / Print Form B2 (Portrait)'), findsOneWidget);
    });
  });
}
