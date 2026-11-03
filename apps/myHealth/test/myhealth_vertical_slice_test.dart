import 'dart:io';

import 'package:gs_mpi/gs_mpi.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:myhealth/main.dart';
import 'package:myhealth/src/models/myhealth_share.dart';
import 'package:myhealth/src/models/paired_destination.dart';
import 'package:myhealth/src/presentation/myhealth_diary_entry_screen.dart';
import 'package:myhealth/src/presentation/myhealth_pairing_screen.dart';
import 'package:myhealth/src/presentation/myhealth_profile_form_screen.dart';
import 'package:myhealth/src/presentation/myhealth_services_screen.dart';
import 'package:myhealth/src/presentation/myhealth_share_result_screen.dart';
import 'package:myhealth/src/presentation/myhealth_share_screen.dart';
import 'package:myhealth/src/services/myhealth_local_store.dart';
import 'package:myhealth/src/services/myhealth_service.dart';
import 'package:myhealth/src/theme/gs_brand.dart';

void main() {
  final now = DateTime.utc(2026, 9, 5, 12, 0, 0);
  final participantKey = EntityId('PER-GH-555');
  final screeningFacId = EntityId('FAC-SCREEN-01');
  final hospitalFacId = EntityId('FAC-HOSP-01');

  final tempDbFile = File('${Directory.systemTemp.path}/myhealth_e2e_slice.db');

  setUp(() {
    if (tempDbFile.existsSync()) {
      tempDbFile.deleteSync();
    }
  });

  tearDown(() {
    if (tempDbFile.existsSync()) {
      tempDbFile.deleteSync();
    }
  });

  group('myHealth vertical slice & UI overhaul', () {
    test('alternate palette preserves the canonical component geometry', () {
      expect(
        GSBrandExtension.sackey.cardRadius,
        GSBrandExtension.godsway.cardRadius,
      );
      expect(
        GSBrandExtension.sackey.buttonRadius,
        GSBrandExtension.godsway.buttonRadius,
      );
      expect(
        GSBrandExtension.sackey.bodyFont,
        GSBrandExtension.godsway.bodyFont,
      );
      expect(GSBrandExtension.sackey.shadow.length, 2);
      expect(
        GSBrandExtension.sackey.shadow.first.blurRadius,
        GSBrandExtension.godsway.shadow.first.blurRadius,
      );
    });

    test(
      'Complete persistence slice: install -> claim screening -> receive ClinicOS records -> verify provenance -> restart offline',
      () {
        // Step 1: Install / initialize local store on disk
        var store = MyHealthLocalStore.openFile(tempDbFile.path);
        var service = MyHealthService(store: store);

        // Step 2: Claim authorized screening record
        final screeningPackage = ScreeningDeliveryPackage(
          eventId: EntityId('SCREEN-EV-888'),
          programmeId: EntityId('PROG-NCD-ADULT'),
          participantKey: participantKey,
          facilityId: screeningFacId,
          eventDate: now,
          observations: [
            {'code': '85354-9', 'display': 'BP', 'value': 122, 'unit': 'mmHg'},
            {
              'code': '2339-0',
              'display': 'Glucose',
              'value': 5.4,
              'unit': 'mmol/L',
            },
          ],
          outcome: {'assessment': 'Normal blood pressure and glucose'},
          provenance: ProvenanceMetadata(
            sourceFacilityId: screeningFacId.value,
            recordedByUserId: 'USER-SCREENER-1',
            recordedAt: now,
            sourceAppName: 'ScreeningPassport',
            appVersion: '1.0.0',
          ),
          claimCode: 'SP-AB12-CD34',
        );

        final claimResult = service.claimScreeningRecord(screeningPackage);
        expect(claimResult.isSuccess, isTrue);

        // Step 3: Receive authorized ClinicOS encounter record
        final clinicosResult = service.receiveClinicOSEncounter(
          encounterId: EntityId('ENC-CLINIC-999'),
          title: 'Outpatient General Consultation',
          clinicalSummary:
              'Treated for mild allergic rhinitis. Prescribed Cetirizine 10mg.',
          encounterDate: now.add(const Duration(days: 1)),
          provenance: ProvenanceMetadata(
            sourceFacilityId: hospitalFacId.value,
            recordedByUserId: 'DR-MENSAH-01',
            recordedAt: now.add(const Duration(days: 1)),
            sourceAppName: 'ClinicOS',
            appVersion: '1.0.0',
          ),
          clinicalDetails: {
            'diagnosis': 'Allergic rhinitis',
            'medications': ['Cetirizine 10mg daily'],
          },
        );
        expect(clinicosResult.isSuccess, isTrue);

        // Step 4: Verify records & provenance
        final records = service.getRecords();
        expect(records.length, equals(2));

        final screeningRecord = records.firstWhere(
          (r) => r.id.value == 'SCREEN-EV-888',
        );
        expect(
          screeningRecord.provenance.sourceAppName,
          equals('ScreeningPassport'),
        );
        expect(
          screeningRecord.provenance.sourceFacilityId,
          equals(screeningFacId.value),
        );

        final clinicosRecord = records.firstWhere(
          (r) => r.id.value == 'ENC-CLINIC-999',
        );
        expect(clinicosRecord.provenance.sourceAppName, equals('ClinicOS'));
        expect(
          clinicosRecord.provenance.sourceFacilityId,
          equals(hospitalFacId.value),
        );

        // Step 5: Add patient diary entry (PGHD) offline
        final diaryResult = service.addDiaryEntry(
          mood: 'Good',
          systolicBp: 120,
          diastolicBp: 78,
          bloodGlucose: 5.2,
          notes: 'Morning self check-in before exercise.',
        );
        expect(diaryResult.isSuccess, isTrue);
        expect(service.getDiaryEntries().length, equals(1));
        expect(service.getDiaryEntries().first.isPatientEntered, isTrue);

        // Step 6: Simulate offline shutdown and restart
        store.close();

        // Reopen fresh session from disk
        final restartedStore = MyHealthLocalStore.openFile(tempDbFile.path);
        final restartedService = MyHealthService(store: restartedStore);

        // Verify records and diary entries are completely preserved offline
        final restartedRecords = restartedService.getRecords();
        expect(restartedRecords.length, equals(2));

        final restartedDiary = restartedService.getDiaryEntries();
        expect(restartedDiary.length, equals(1));
        expect(restartedDiary.first.mood, equals('Good'));
        expect(restartedDiary.first.systolicBp, equals(120));
        expect(
          restartedDiary.first.notes,
          equals('Morning self check-in before exercise.'),
        );

        restartedStore.close();
      },
    );

    test('Grouped conversational diary check-ins and safe DSS responses', () {
      final store = MyHealthLocalStore.inMemory();
      final service = MyHealthService(store: store);

      // 1. Vitals check-in
      final vitalsResult = service.addCategorizedDiaryEntry(
        category: 'vitals',
        systolicBp: 124,
        diastolicBp: 82,
        heartRate: 72,
        bloodGlucose: 5.5,
        temperature: 36.6,
        notes: 'Feeling well after resting.',
      );
      expect(vitalsResult.isSuccess, isTrue);
      final vitalsEntry = vitalsResult.valueOrNull!;
      expect(vitalsEntry.category, equals('vitals'));
      expect(vitalsEntry.systolicBp, equals(124));
      expect(vitalsEntry.heartRate, equals(72));
      expect(vitalsEntry.dssResponse, isNotNull);
      // Safe DSS checks: mentions readings, does NOT invent diagnoses or treatment
      expect(vitalsEntry.dssResponse, contains('124/82 mmHg'));
      expect(vitalsEntry.dssResponse, contains('72 bpm'));
      expect(vitalsEntry.dssResponse, isNot(contains('hypertension')));
      expect(vitalsEntry.dssResponse, isNot(contains('prescribe')));

      // 2. Mental wellbeing check-in
      final mentalResult = service.addCategorizedDiaryEntry(
        category: 'mental_wellbeing',
        mood: 'Calm',
        notes: 'Quiet evening reading.',
        extraDetails: {'stressLevel': 'Low'},
      );
      expect(mentalResult.isSuccess, isTrue);
      final mentalEntry = mentalResult.valueOrNull!;
      expect(mentalEntry.category, equals('mental_wellbeing'));
      expect(mentalEntry.dssResponse, contains('"Calm"'));

      // 3. Symptoms check-in
      final symptomResult = service.addCategorizedDiaryEntry(
        category: 'symptoms',
        notes: 'Mild tension behind temple.',
        extraDetails: {'symptomName': 'Tension headache', 'severity': 'Mild'},
      );
      expect(symptomResult.isSuccess, isTrue);
      final symptomEntry = symptomResult.valueOrNull!;
      expect(symptomEntry.category, equals('symptoms'));
      expect(symptomEntry.dssResponse, contains('Tension headache'));

      // 4. Activity & sleep check-in
      final sleepResult = service.addCategorizedDiaryEntry(
        category: 'activity_sleep',
        sleepHours: 8.0,
        activityMinutes: 45,
        notes: 'Brisk evening walk.',
      );
      expect(sleepResult.isSuccess, isTrue);
      final sleepEntry = sleepResult.valueOrNull!;
      expect(sleepEntry.category, equals('activity_sleep'));
      expect(sleepEntry.sleepHours, equals(8.0));
      expect(sleepEntry.dssResponse, contains('8.0 hours of sleep'));

      store.close();
    });

    test('HealthPath body measurements reuse the shared offline timeline', () {
      final store = MyHealthLocalStore.inMemory();
      final service = MyHealthService(store: store);

      expect(
        service.addBodyMeasurement(heightCm: 170, weightKg: 70).isSuccess,
        isTrue,
      );
      expect(service.addBodyMeasurement(weightKg: 72).isSuccess, isTrue);
      expect(service.latestHeightCm(), equals(170));
      final entries = service.getDiaryEntries();
      expect(entries, hasLength(2));
      expect(
        entries.every((entry) => entry.category == 'body_measurements'),
        isTrue,
      );
      expect(entries.first.extraDetails['origin'], equals('self-reported'));
      store.close();
    });

    test(
      'HealthPath journeys require consent and preserve a single timeline',
      () {
        final store = MyHealthLocalStore.inMemory();
        final service = MyHealthService(store: store);
        final blocked = service.createHealthPathJourney(
          goal: 'Understand afternoon energy',
          measure: 'Energy rating',
          approach: 'Observational diary',
          baselineDays: 7,
          reminderDays: 1,
        );
        expect(blocked.isFailure, isTrue);

        service.recordHealthPathResearchConsent(
          version: 'healthpath-research/v1',
        );
        final created = service.createHealthPathJourney(
          goal: 'Understand afternoon energy',
          measure: 'Energy rating',
          approach: 'Observational diary',
          baselineDays: 7,
          reminderDays: 1,
        );
        expect(created.isSuccess, isTrue);
        expect(service.activeHealthPathJourney?.id, created.valueOrNull?.id);
        service.updateHealthPathJourneyStatus(
          created.valueOrNull!.id,
          'completed',
        );
        expect(service.activeHealthPathJourney, isNull);
        expect(service.getHealthPathJourneys(), hasLength(1));
        store.close();
      },
    );

    test(
      'QR-based destination pairing, local storage, and exchange blocking',
      () {
        final store = MyHealthLocalStore.inMemory();
        final service = MyHealthService(store: store);

        // Create profile first
        service.createMasterPatientProfile(
          givenName: 'Kwame',
          familyName: 'Mensah',
        );

        // Exchange is blocked without pairing
        final unverifiedDest = const ShareDestination(
          facilityName: 'Unpaired Fake Clinic',
          facilityId: 'FAC-UNKNOWN-99',
        );
        final blockedResult = service.createShareBundle(
          destination: unverifiedDest,
          purpose: 'create_patient_record',
          profileFields: {'givenName', 'familyName'},
          requireVerifiedPairing: true,
        );
        expect(blockedResult.isFailure, isTrue);
        expect(
          blockedResult.errorOrNull,
          contains('Production exchange is blocked'),
        );

        // Pair with local development fixture
        final devFixture = PairedDestination(
          id: EntityId.generate('PAIR'),
          facilityName: 'Ridge Regional Hospital',
          facilityId: 'FAC-RIDGE-01',
          contactHint: 'Dr. Mensah — Records Office',
          pairingType: 'facility',
          pairedAt: DateTime.now().toUtc(),
          pairingToken: 'MYHEALTH:RIDGE-2026-PASS-9988',
          isVerified: true,
        );
        service.savePairedDestination(devFixture);

        // Verify saved in store
        final saved = service.getPairedDestinations();
        expect(saved.length, equals(1));
        expect(saved.first.facilityName, equals('Ridge Regional Hospital'));
        expect(saved.first.isVerified, isTrue);

        // Now create share bundle with verified paired destination
        final shareResult = service.createShareBundle(
          destination: devFixture.toShareDestination(),
          purpose: 'create_patient_record',
          profileFields: {'givenName', 'familyName'},
          requireVerifiedPairing: true,
        );
        expect(shareResult.isSuccess, isTrue);
        final bundle = shareResult.valueOrNull!;
        expect(
          bundle.destination.facilityName,
          equals('Ridge Regional Hospital'),
        );
        expect(bundle.profile['givenName'], equals('Kwame'));

        // Delete paired destination
        service.deletePairedDestination(devFixture.id);
        expect(service.getPairedDestinations().isEmpty, isTrue);

        store.close();
      },
    );

    testWidgets(
      'myHealth UI renders canonical Godsway branding, 4 prototype tabs, and accessible navigation',
      (tester) async {
        final store = MyHealthLocalStore.inMemory();
        final service = MyHealthService(store: store);

        service.receiveClinicOSEncounter(
          encounterId: EntityId('ENC-DEMO-1'),
          title: 'Routine Check-up',
          clinicalSummary: 'General health good.',
          encounterDate: now,
          provenance: ProvenanceMetadata(
            sourceFacilityId: 'FAC-HOSP-01',
            recordedByUserId: 'DOC-1',
            recordedAt: now,
            sourceAppName: 'ClinicOS',
          ),
        );

        service.addCategorizedDiaryEntry(
          category: 'vitals',
          systolicBp: 118,
          diastolicBp: 76,
          notes: 'Feeling energetic today.',
        );

        await tester.pumpWidget(
          MyHealthApp(
            service: service,
            initialAuthenticated: true,
            checkForUpdates: false,
          ),
        );
        await tester.pumpAndSettle();

        // 1. App Title is simply 'myHealth'
        expect(find.text('myHealth'), findsAtLeastNWidgets(1));
        expect(find.text('Your health records, within reach'), findsOneWidget);

        // 2. Tab 0: Home tab is active by default with 2x2 grid and tracking
        expect(find.text('My Records'), findsOneWidget);
        expect(find.text('My Family'), findsOneWidget);
        expect(find.text('My Facilities'), findsOneWidget);
        expect(find.text('My NHIS'), findsOneWidget);
        expect(find.text('My Health Tracking'), findsOneWidget);
        expect(find.text('Open Discover'), findsNothing);
        expect(find.text('Open HealthPath'), findsNothing);
        expect(find.text('HealthPath'), findsNothing);
        expect(find.text('ClinicOS'), findsNothing);
        expect(find.text('DiagnosticsOS'), findsNothing);
        expect(find.text('PharmacyOS'), findsNothing);

        // 3. Tab 1: Records holds professional clinical records.
        await tester.tap(find.text('Records'));
        await tester.pumpAndSettle();
        expect(find.text('Routine Check-up'), findsOneWidget);

        // 4. Tab 2: Family holds dependant management
        await tester.tap(find.text('Family'));
        await tester.pumpAndSettle();
        expect(find.text('My Family'), findsOneWidget);

        // 5. Tab 3: More holds settings, NHIS, facilities, security
        await tester.tap(find.text('More'));
        await tester.pumpAndSettle();
        expect(find.text('More & Settings'), findsOneWidget);
        expect(find.text('My Profile & Demographics'), findsOneWidget);

        // 6. Profile is accessed from the home header avatar
        await tester.tap(find.text('Home').first);
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Profile & Settings'));
        await tester.pumpAndSettle();
        expect(find.text('Your account'), findsOneWidget);
        expect(find.text('1. My Profile'), findsOneWidget);
        expect(find.text('2. Security'), findsOneWidget);
        expect(find.text('3. Data Management'), findsOneWidget);
        expect(find.text('4. Set Up Family'), findsOneWidget);

        store.close();
      },
    );

    testWidgets('Full-screen profile form flow and editing', (tester) async {
      final store = MyHealthLocalStore.inMemory();
      final service = MyHealthService(store: store);

      await tester.pumpWidget(
        MyHealthApp(
          service: service,
          initialAuthenticated: true,
          checkForUpdates: false,
        ),
      );
      await tester.pumpAndSettle();

      // Profile and settings are reached from the header avatar.
      await tester.tap(find.byTooltip('Profile & Settings'));
      await tester.pumpAndSettle();

      // Tap Create Master Profile (opens full-screen MyHealthProfileFormScreen)
      await tester.tap(find.text('Create Master Profile'));
      await tester.pumpAndSettle();

      expect(find.byType(MyHealthProfileFormScreen), findsOneWidget);
      expect(find.text('Private & Stored on Your Phone'), findsOneWidget);
      expect(find.text('Step 1 of 9'), findsOneWidget);

      // Step 1: Enter first name
      await tester.enterText(find.byType(TextFormField), 'Ama');
      await tester.pumpAndSettle();

      // Tap Next to move to Step 2 (Family name)
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();

      expect(find.text('Step 2 of 9'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField), 'Osei');
      await tester.pumpAndSettle();

      // Tap quick-save Create Profile button
      final createBtn = find.text('Create Profile');
      await tester.ensureVisible(createBtn);
      await tester.tap(createBtn);
      await tester.pumpAndSettle();

      // Profile form pops and profile screen shows master profile
      expect(find.byType(MyHealthProfileFormScreen), findsNothing);
      expect(find.text('Ama Osei'), findsOneWidget);
      expect(find.text('Edit Profile Details'), findsOneWidget);

      store.close();
    });

    testWidgets(
      'Grouped diary check-in conversational flow & safe DSS response',
      (tester) async {
        final store = MyHealthLocalStore.inMemory();
        final service = MyHealthService(store: store);
        await tester.pumpWidget(
          MaterialApp(
            home: MyHealthDiaryEntryScreen(
              service: service,
              category: 'vitals',
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(MyHealthDiaryEntryScreen), findsOneWidget);
        expect(find.text('Question 1 of 6'), findsOneWidget);
        expect(
          find.text('What is your Systolic Blood Pressure (top number)?'),
          findsOneWidget,
        );

        store.close();
      },
    );

    testWidgets(
      'Inline HealthOS EMR pairing & share bundle flow on the same screen',
      (tester) async {
        final store = MyHealthLocalStore.inMemory();
        final service = MyHealthService(store: store);

        service.createMasterPatientProfile(
          givenName: 'Kofi',
          familyName: 'Badu',
        );

        await tester.pumpWidget(
          MyHealthApp(
            service: service,
            initialAuthenticated: true,
            checkForUpdates: false,
          ),
        );
        await tester.pumpAndSettle();

        // Switch to Records tab where share action is located
        await tester.tap(find.text('Records'));
        await tester.pumpAndSettle();

        // Sharing always opens a consent/review screen; it does not transmit directly.
        await tester.tap(find.byIcon(Icons.share_outlined).first);
        await tester.pumpAndSettle();

        // Inline pairing is displayed directly on the Share screen
        expect(find.text('Pair with HealthOS EMR'), findsOneWidget);
        expect(find.text('Scan HealthOS EMR QR Code'), findsOneWidget);

        // Enter HealthOS EMR pairing code directly on the same screen
        await tester.enterText(
          find.byType(TextFormField).first,
          'HOS:FAC-RIDGE-01:Ridge Regional Hospital',
        );
        await tester.pumpAndSettle();

        final pairBtn = find.text('Pair Facility');
        await tester.ensureVisible(pairBtn);
        await tester.tap(pairBtn);
        await tester.pump();
        ScaffoldMessenger.of(
          tester.element(find.byType(MyHealthShareScreen)),
        ).clearSnackBars();
        await tester.pumpAndSettle();

        // Now Share shows the paired HealthOS EMR facility on the same screen
        expect(find.text('Ridge Regional Hospital'), findsOneWidget);
        expect(find.text('Selected'), findsOneWidget);

        // Check a profile field to share
        final fieldFinder = find.text('First name(s)');
        await tester.ensureVisible(fieldFinder);
        await tester.tap(fieldFinder);
        await tester.pumpAndSettle();

        // Tap Create Share Bundle
        final createBundleBtn = find.widgetWithText(
          FilledButton,
          'Create Share Bundle',
        );
        await tester.ensureVisible(createBundleBtn);
        await tester.tap(createBundleBtn);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Confirm'));
        await tester.pumpAndSettle();

        // Full-screen result screen is shown
        expect(find.byType(MyHealthShareResultScreen), findsOneWidget);
        expect(find.text('Share Bundle Ready'), findsOneWidget);
        expect(find.byKey(const Key('myhealth_share_encrypted_file')), findsOneWidget);
        expect(find.text('Copy Share Payload'), findsNothing);

        store.close();
      },
    );

    testWidgets(
      'First-entry account creation (10-digit phone + KV backup) and 6-digit PIN gate',
      (tester) async {
        final store = MyHealthLocalStore.inMemory();
        final service = MyHealthService(store: store);

        // App starts unauthenticated by default
        await tester.pumpWidget(
          MyHealthApp(service: service, checkForUpdates: false),
        );
        await tester.pumpAndSettle();

        // Expect auth registration screen
        expect(
          find.text('Create your personal health companion account'),
          findsOneWidget,
        );
        expect(find.text('First Name *'), findsOneWidget);
        expect(find.text('Surname *'), findsOneWidget);
        expect(find.text('Phone Number (10 digits) *'), findsOneWidget);
        expect(find.text('6-Digit Security PIN *'), findsOneWidget);
        expect(find.text('Back up account for another device'), findsOneWidget);

        // Enter details (10-digit phone number)
        await tester.enterText(
          find.widgetWithText(TextFormField, 'First Name *'),
          'Kojo',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Surname *'),
          'Mensah',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Phone Number (10 digits) *'),
          '0244123456',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, '6-Digit Security PIN *'),
          '123456',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Confirm 6-Digit PIN *'),
          '123456',
        );
        await tester.pumpAndSettle();

        // Uncheck KV backup so test doesn't make live HTTP call
        final backupToggle = find.text('Back up account for another device');
        await tester.ensureVisible(backupToggle);
        await tester.tap(backupToggle);
        await tester.pumpAndSettle();
        expect(find.textContaining('Risk of No Backup:'), findsOneWidget);

        // Submit registration
        final submitBtn = find.widgetWithText(
          FilledButton,
          'Create Account & Enter',
        );
        await tester.ensureVisible(submitBtn);
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();

        // Home screen should now be unlocked!
        expect(find.text('My Records'), findsOneWidget);

        store.close();
      },
    );

    testWidgets(
      'Live gs-health-exchange:v1 QR payload ingestion and vault JSON export',
      (tester) async {
        final store = MyHealthLocalStore.inMemory();
        final service = MyHealthService(store: store);

        await tester.pumpWidget(
          MaterialApp(home: MyHealthPairingScreen(service: service)),
        );
        await tester.pumpAndSettle();

        // Check camera scan button and code field exist
        expect(find.text('Scan Clinic QR Code'), findsOneWidget);
        expect(
          find.text('Enter or Paste Exchange Code / JSON'),
          findsOneWidget,
        );

        // Construct standard gs-health-exchange:v1 payload
        final exchangePayload = '''
{
  "format": "gs-health-exchange:v1",
  "type": "encounter_share",
  "facility": {
    "id": "FAC-KORLE-BU",
    "name": "Korle Bu Teaching Hospital",
    "contact": "Records Unit — OPD Block B"
  },
  "provenance": {
    "sourceFacilityId": "FAC-KORLE-BU",
    "recordedByUserId": "DOC-KORLE-01",
    "recordedAt": "2026-09-29T10:00:00.000Z",
    "signature": "SIG-LIVE-TEST-123"
  },
  "encounters": [
    {
      "id": "ENC-LIVE-001",
      "title": "Hypertension Review",
      "summary": "BP stabilized on Amlodipine 5mg daily. Review in 3 months.",
      "date": "2026-09-29T10:00:00.000Z"
    }
  ],
  "prescriptions": [
    {
      "id": "RX-LIVE-001",
      "drugName": "Amlodipine",
      "dosage": "5mg once daily",
      "instructions": "Take in the morning with water",
      "date": "2026-09-29T10:00:00.000Z"
    }
  ]
}
''';

        // Enter the payload
        await tester.enterText(
          find.byType(TextFormField).first,
          exchangePayload,
        );
        await tester.pumpAndSettle();

        // Tap Verify & Save Pairing
        final verifyBtn = find.widgetWithText(
          FilledButton,
          'Verify & Save Pairing',
        );
        await tester.ensureVisible(verifyBtn);
        await tester.tap(verifyBtn);
        await tester.pumpAndSettle();

        // Verify facility pairing
        final paired = service.getPairedDestinations();
        expect(paired.length, equals(1));
        expect(paired.first.facilityName, equals('Korle Bu Teaching Hospital'));
        expect(paired.first.facilityId, equals('FAC-KORLE-BU'));
        expect(paired.first.isVerified, isTrue);

        // Verify encounters & prescriptions ingestion with provenance
        final records = service.getRecords();
        expect(records.length, equals(2));

        final encRecord = records.firstWhere(
          (r) => r.id.value == 'ENC-LIVE-001',
        );
        expect(encRecord.title, equals('Hypertension Review'));
        expect(encRecord.provenance.sourceFacilityId, equals('FAC-KORLE-BU'));
        expect(encRecord.provenance.signature, equals('SIG-LIVE-TEST-123'));
        expect(encRecord.provenance.recordedByUserId, equals('DOC-KORLE-01'));

        final rxRecord = records.firstWhere((r) => r.id.value == 'RX-LIVE-001');
        expect(rxRecord.title, equals('Prescription: Amlodipine'));
        expect(rxRecord.provenance.sourceFacilityId, equals('FAC-KORLE-BU'));
        expect(rxRecord.provenance.signature, equals('SIG-LIVE-TEST-123'));

        // Verify vault JSON export contains the ingested records
        final exportPayload = service.exportVaultPayload();
        expect(exportPayload, contains('myhealth-vault-backup'));
        expect(exportPayload, contains('ENC-LIVE-001'));
        expect(exportPayload, contains('RX-LIVE-001'));
        expect(exportPayload, contains('FAC-KORLE-BU'));

        store.close();
      },
    );

    testWidgets(
      'Services screen shows 2-column wellness grid and inline HealthOS EMR facility pairing',
      (tester) async {
        final store = MyHealthLocalStore.inMemory();
        final service = MyHealthService(store: store);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(body: MyHealthServicesScreen(service: service)),
          ),
        );
        await tester.pumpAndSettle();

        // 1. Wellness services grid is shown cleanly without "Conversational Health Diary"
        expect(find.text('Health & Wellness Services'), findsOneWidget);
        expect(find.text('Conversational Health Diary'), findsNothing);
        expect(find.text('Vital Signs'), findsOneWidget);
        expect(find.text('Wellbeing & Mood'), findsOneWidget);

        // Scroll down to inline HealthOS EMR pairing section
        await tester.scrollUntilVisible(
          find.text('Connected HealthOS EMR Facilities'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Connected HealthOS EMR Facilities'), findsOneWidget);
        expect(find.text('Pair with HealthOS EMR'), findsOneWidget);
        expect(find.text('Scan HealthOS EMR QR Code'), findsOneWidget);

        // Legacy suite references do NOT exist
        expect(find.text('Ecosystem Suite'), findsNothing);
        expect(find.text('ClinicOS Clinical Care'), findsNothing);
        expect(find.text('PharmacyOS Dispensary'), findsNothing);
        expect(find.text('DiagnosticsOS Lab & Imaging'), findsNothing);

        // 2. Connect a facility
        service.savePairedDestination(
          PairedDestination(
            id: EntityId('PAIR-DEMO-01'),
            facilityName: 'Ridge Regional Hospital',
            facilityId: 'FAC-RIDGE-01',
            contactHint: 'Dr. Mensah — Records Office',
            pairingType: 'facility',
            pairedAt: DateTime.now().toUtc(),
          ),
        );

        // Re-mount to load updated destinations
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: MyHealthServicesScreen(
                key: const Key('paired'),
                service: service,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.text('Ridge Regional Hospital'),
          200,
          scrollable: find.byType(Scrollable).first,
        );

        // Connected HealthOS EMR facility card is displayed on the same screen
        expect(find.text('Ridge Regional Hospital'), findsOneWidget);
        expect(find.text('HealthOS EMR'), findsOneWidget);
        expect(find.text('Share Records'), findsOneWidget);

        store.close();
      },
    );
  });
}
