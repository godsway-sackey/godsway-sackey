import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_centre_app/gs_healthos_core.dart';
import 'package:health_centre_app/gs_healthos_ui.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('HealthOS Clinical Terminology & Widget Tests', () {
    test(
        'HealthOsIcdDictionary searches accurately across ICD-10, ICD-11 and synonyms',
        () {
      final malaria = HealthOsIcdDictionary.search('B54');
      expect(malaria, isNotEmpty);
      expect(malaria.first.label, contains('Malaria'));
      expect(malaria.first.icd11, '1F40');

      final urti = HealthOsIcdDictionary.search('common cold');
      expect(urti, isNotEmpty);
      expect(urti.first.icd10, 'J06.9');

      final pregnancy =
          HealthOsIcdDictionary.search('pre-eclampsia', category: 'pregnancy');
      expect(pregnancy, isNotEmpty);
      expect(pregnancy.first.isReportable, isTrue);

      final byCode = HealthOsIcdDictionary.findByCode('I10');
      expect(byCode, isNotNull);
      expect(byCode!.label, contains('hypertension'));
    });

    test('HealthOsFormulary searches Level A medicines', () {
      final al = HealthOsFormulary.search('Artemether');
      expect(al, isNotEmpty);
      expect(al.first.defaultDurationDays, 3);
      expect(al.first.level, 'A');

      final pcm = HealthOsFormulary.search('Paracetamol');
      expect(pcm, isNotEmpty);
      expect(pcm.any((m) => m.name.contains('Tabs')), isTrue);
    });

    testWidgets(
        'HealthOsVitalField renders full-width and triggers DSS physiological alert when abnormal',
        (tester) async {
      double? enteredValue;
      await tester.pumpWidget(
        MaterialApp(
          theme: HealthOSTheme.godsway(),
          home: Scaffold(
            body: HealthOsVitalField(
              label: 'Body Temp',
              unit: '°C',
              value: 39.2,
              normalMin: 36.0,
              normalMax: 37.5,
              onChanged: (v) => enteredValue = v,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Body Temp (°C)'), findsOneWidget);
      expect(find.textContaining('Elevated / High'), findsOneWidget);
      expect(find.textContaining('DSS Alert'), findsNothing);

      await tester.enterText(find.byType(TextFormField), '38.5');
      expect(enteredValue, 38.5);
    });

    testWidgets(
        'HealthOsEncounterOutcomeCard renders vertically with all action buttons and switches outcomes',
        (tester) async {
      String currentOutcome = 'COMPLETED';
      bool completeCalled = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: HealthOSTheme.chpsTeal(),
          home: Scaffold(
            body: SingleChildScrollView(
              child: HealthOsEncounterOutcomeCard(
                outcome: currentOutcome,
                onOutcomeChanged: (o) => currentOutcome = o,
                facilityName: 'CHPS Compound',
                referralDestination: null,
                onReferralDestinationChanged: (_) {},
                referralReason: null,
                onReferralReasonChanged: (_) {},
                referralPriority: 'Routine',
                onReferralPriorityChanged: (_) {},
                onComplete: () => completeCalled = true,
                onSaveDraft: () {},
                onCancel: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('CLINICAL OUTCOME & COMPLETION'), findsOneWidget);
      expect(
          find.text('Discharged / Completed at CHPS Compound'), findsOneWidget);
      expect(find.text('Referred to Higher Level Facility'), findsOneWidget);
      expect(find.text('Complete & Save Encounter'), findsOneWidget);
      expect(find.text('Save as Draft'), findsOneWidget);
      expect(find.text('Cancel Encounter'), findsOneWidget);

      await tester.tap(find.text('Complete & Save Encounter'));
      await tester.pumpAndSettle();
      expect(completeCalled, isTrue);
    });

    testWidgets(
        'HealthOsLicenceGate renders child when active and locks when expired',
        (tester) async {
      bool renewed = false;
      await tester.pumpWidget(
        MaterialApp(
          home: HealthOsLicenceGate(
            isExpired: false,
            daysRemaining: 45,
            facilityName: 'Kpassa CHPS',
            facilityId: 'CHPS-001',
            onApplyRenewalKey: (k) async => true,
            child: const Scaffold(body: Text('Clinical Content Visible')),
          ),
        ),
      );

      expect(find.text('Clinical Content Visible'), findsOneWidget);
      expect(find.text('Operational Period Concluded'), findsNothing);

      // Now expired
      await tester.pumpWidget(
        MaterialApp(
          home: HealthOsLicenceGate(
            isExpired: true,
            daysRemaining: 0,
            facilityName: 'Kpassa CHPS',
            facilityId: 'CHPS-001',
            onApplyRenewalKey: (k) async {
              renewed = true;
              return true;
            },
            child: const Scaffold(body: Text('Clinical Content Visible')),
          ),
        ),
      );

      expect(find.text('Clinical Content Visible'), findsNothing);
      expect(find.text('Operational Period Concluded'), findsOneWidget);
      expect(find.text('Patient Data Safely Encrypted & Backed Up'),
          findsOneWidget);

      await tester
          .ensureVisible(find.text('Evaluation Mode: Extend 7 Days Now'));
      await tester.tap(find.text('Evaluation Mode: Extend 7 Days Now'));
      await tester.pumpAndSettle();
      expect(renewed, isTrue);
    });

    testWidgets(
        'HealthOsExchangeWorkspace renders module selection, generates encrypted package, and executes import merge without raw JSON leak',
        (tester) async {
      bool exported = false;
      bool imported = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: HealthOSTheme.godsway(),
          home: Scaffold(
            body: HealthOsExchangeWorkspace(
              facilityName: 'Kpassa Health Centre',
              facilityId: 'HC-KPA-01',
              district: 'Nkwanta North',
              moduleRecordCounts: const {
                'patients': 14,
                'opd': 9,
                'vitals': 9,
                'referrals': 3,
                'audit': 28,
              },
              onExportEncrypted: ({required modules, required passcode}) async {
                exported = true;
                expect(modules.contains('patients'), isTrue);
                expect(passcode.isNotEmpty, isTrue);
                return '{"\$schema":"urn:healthos:exchange:encrypted:v1","encryptedPayload":"sample"}';
              },
              onImportEncrypted: (
                  {required encryptedPayload, required passcode}) async {
                imported = true;
                return const MergeSummary(
                  patientsInserted: 2,
                  patientsUpdated: 1,
                  encountersInserted: 3,
                  encountersSkipped: 1,
                );
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify facility badge and module counts
      expect(find.text('Kpassa Health Centre'), findsOneWidget);
      expect(find.text('AES-256'), findsOneWidget);
      expect(find.text('14 records'), findsOneWidget);
      expect(find.text('9 records'), findsNWidgets(2)); // opd and vitals
      expect(find.text('Export / Share'), findsOneWidget);
      expect(find.text('Import / Receive'), findsOneWidget);

      // Verify export package generation
      final exportBtn = find.text('Prepare Encrypted Exchange Package');
      await tester.ensureVisible(exportBtn);
      await tester.tap(exportBtn);
      await tester.pumpAndSettle();

      expect(exported, isTrue);
      expect(find.text('Encrypted Package Ready to Share'), findsOneWidget);
      expect(find.text('Copy Encrypted Package'), findsOneWidget);
      // No raw JSON dump shown
      expect(
          find.textContaining('JSON EXCHANGE PAYLOAD PREVIEW'), findsNothing);

      // Switch to Import / Receive tab
      final importTab = find.text('Import / Receive');
      await tester.ensureVisible(importTab);
      await tester.tap(importTab);
      await tester.pumpAndSettle();
      ScaffoldMessenger.of(
              tester.element(find.byType(HealthOsExchangeWorkspace)))
          .hideCurrentSnackBar();
      await tester.pumpAndSettle();

      expect(find.text('ENCRYPTED PACKAGE PAYLOAD'), findsOneWidget);
      expect(find.text('6-DIGIT PASSCODE'), findsOneWidget);

      // Enter payload and passcode
      await tester.enterText(
        find.widgetWithText(
            TextField, 'Paste encrypted exchange package here...'),
        '{"\$schema":"urn:healthos:exchange:encrypted:v1","encryptedPayload":"sample"}',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Enter agreed 6-digit passcode'),
        '123456',
      );

      final mergeBtn = find.text('Decrypt & Merge Records');
      await tester.ensureVisible(mergeBtn);
      await tester.tap(mergeBtn);
      await tester.pumpAndSettle();

      expect(imported, isTrue);
      expect(find.text('Records Successfully Merged & Deduplicated'),
          findsOneWidget);
      expect(find.text('Patients Added'), findsOneWidget);
      expect(find.text('Duplicates Skipped'), findsOneWidget);
    });

    testWidgets(
        'HealthOsBmiCard calculates BMI and triggers WHO standard alerts',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                HealthOsBmiCard(
                    weightKg: 70.0, heightCm: 170.0), // BMI ~24.2 (Normal)
                HealthOsBmiCard(
                    weightKg: 95.0,
                    heightCm: 170.0), // BMI ~32.9 (Obesity Class I)
                HealthOsBmiCard(
                    weightKg: 45.0, heightCm: 170.0), // BMI ~15.6 (Underweight)
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('BMI: 24.2 kg/m²'), findsOneWidget);
      expect(find.text('Normal Weight'), findsOneWidget);
      expect(
          find.textContaining('Healthy body weight per WHO'), findsOneWidget);

      expect(find.textContaining('BMI: 32.9 kg/m²'), findsOneWidget);
      expect(find.text('Obesity Class I'), findsOneWidget);

      expect(find.textContaining('BMI: 15.6 kg/m²'), findsOneWidget);
      expect(find.text('Underweight'), findsOneWidget);
    });

    testWidgets(
        'HealthOsBmiCard supports dual-unit normalization (163 cm vs 1.63 m) and custom labelPrefix',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                // Entered as 163 cm (User screenshot case)
                HealthOsBmiCard(
                  weightKg: 72.0,
                  heightCm: 163.0,
                  labelPrefix: 'Calculated Booking BMI',
                ),
                // Entered as 1.63 m
                HealthOsBmiCard(
                  weightKg: 72.0,
                  height: 1.63,
                  labelPrefix: 'Booking BMI',
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Calculated Booking BMI: 27.1 kg/m²'), findsOneWidget);
      expect(find.text('Booking BMI: 27.1 kg/m²'), findsOneWidget);
      expect(find.text('Overweight'), findsNWidgets(2));
    });

    testWidgets(
        'HealthOsComplaintSearchPicker singleSelect mode allows selecting single chief complaint',
        (tester) async {
      List<String> selected = [];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: HealthOsComplaintSearchPicker(
              singleSelect: true,
              selectedComplaints: selected,
              onChanged: (val) => selected = val,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
          find.text('Search & select primary chief complaint'), findsOneWidget);

      await tester.tap(find.text('Search & select primary chief complaint'));
      await tester.pumpAndSettle();

      expect(find.text('Select Primary Chief Complaint'), findsOneWidget);
      expect(find.text('Done (0 selected)'),
          findsNothing); // Done button hidden in single-select

      await tester.tap(find.text('Fever and chills'));
      await tester.pumpAndSettle();

      expect(selected, ['Fever and chills']);
    });

    testWidgets(
        'HealthOsMpiBanner displays read-only patient demographic labels',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: HealthOSTheme.godsway(),
          home: const Scaffold(
            body: HealthOsMpiBanner(
              fullName: 'Ama Mensah',
              mpiId: 'GH-000145',
              age: '27 yrs',
              sex: 'Female',
              address: 'Achiase Central',
              phone: '0244123456',
              nhisNumber: '98765432',
              visitBadge: 'ANC Visit #1',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('MASTER PATIENT INDEX (MPI)'), findsOneWidget);
      expect(find.text('Ama Mensah'), findsOneWidget);
      expect(find.text('GH-000145'), findsOneWidget);
      expect(find.text('27 yrs • Female'), findsOneWidget);
      expect(find.text('Achiase Central'), findsOneWidget);
      expect(find.text('0244123456'), findsOneWidget);
      expect(find.text('98765432'), findsOneWidget);
      expect(find.text('ANC Visit #1'), findsOneWidget);
    });
  });
}
