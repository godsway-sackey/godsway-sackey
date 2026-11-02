import 'package:gs_mpi/gs_mpi.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:myhealth/src/models/tracking_definition.dart';
import 'package:myhealth/src/presentation/dynamic_check_in_screen.dart';
import 'package:myhealth/src/presentation/healthpath_screen.dart';
import 'package:myhealth/src/presentation/myhealth_feedback_screen.dart';
import 'package:myhealth/src/presentation/myhealth_workspace_screen.dart';
import 'package:myhealth/src/services/myhealth_local_store.dart';
import 'package:myhealth/src/services/myhealth_service.dart';
import 'package:myhealth/src/utils/secure_vault_crypto.dart';

void main() {
  group('Cryptographic Security & Authenticated Vault Backup (AES-256-GCM)', () {
    test('SecureVaultCrypto generates 24-char high-entropy recovery key', () {
      final key1 = SecureVaultCrypto.generateRecoveryKey();
      final key2 = SecureVaultCrypto.generateRecoveryKey();
      expect(key1.replaceAll('-', '').length, equals(24));
      expect(key2.replaceAll('-', '').length, equals(24));
      expect(key1.split('-').length, equals(6));
      expect(key1, isNot(equals(key2)));
    });

    test(
      'AES-256-GCM encrypts and decrypts vault roundtrip with correct key',
      () async {
        const plainVault =
            '{"version":1,"records":[{"id":"REC-1","title":"Lab Results"}],"items":1}';
        final recoveryKey = SecureVaultCrypto.generateRecoveryKey();

        final encryptedJson = await SecureVaultCrypto.encryptVault(
          plainVaultJson: plainVault,
          passphrase: recoveryKey,
        );

        expect(
          encryptedJson,
          contains('"format": "gs-myhealth-vault-encrypted-v2"'),
        );
        expect(encryptedJson, contains('"algorithm": "AES-256-GCM"'));
        expect(encryptedJson, contains('"algorithm": "PBKDF2-HMAC-SHA256"'));
        expect(encryptedJson, contains('"iterations": 100000'));
        expect(encryptedJson, isNot(contains('Lab Results')));

        // Decrypt with correct key
        final decResult = await SecureVaultCrypto.decryptVault(
          encryptedJson: encryptedJson,
          passphrase: recoveryKey,
        );
        expect(decResult.isSuccess, isTrue);
        expect(decResult.valueOrNull, equals(plainVault));
      },
    );

    test('AES-256-GCM rejects decryption with wrong passphrase', () async {
      const plainVault = '{"secret":"confidential health data"}';
      final recoveryKey = SecureVaultCrypto.generateRecoveryKey();

      final encryptedJson = await SecureVaultCrypto.encryptVault(
        plainVaultJson: plainVault,
        passphrase: recoveryKey,
      );

      final decResult = await SecureVaultCrypto.decryptVault(
        encryptedJson: encryptedJson,
        passphrase: 'wrong-passphrase-attempt',
      );
      expect(decResult.isFailure, isTrue);
      expect(decResult.errorOrNull, contains('Decryption failed'));
    });

    test('AES-256-GCM rejects tampered ciphertext payload', () async {
      const plainVault = '{"data":"safe"}';
      final recoveryKey = SecureVaultCrypto.generateRecoveryKey();

      final encryptedJson = await SecureVaultCrypto.encryptVault(
        plainVaultJson: plainVault,
        passphrase: recoveryKey,
      );

      // Tamper ciphertext
      final tampered = encryptedJson.replaceFirst(
        '"ciphertext": "',
        '"ciphertext": "AABB',
      );
      final decResult = await SecureVaultCrypto.decryptVault(
        encryptedJson: tampered,
        passphrase: recoveryKey,
      );
      expect(decResult.isFailure, isTrue);
    });
  });

  group('Authorization Boundaries & Strict Separation', () {
    test('Prohibits proxy N-of-1 research journeys for dependants', () {
      final store = MyHealthLocalStore.inMemory();
      final service = MyHealthService(store: store);

      // Create master profile
      service.createMasterPatientProfile(
        givenName: 'Akosua',
        familyName: 'Mensah',
      );

      // Add a dependant
      final depResult = service.addDependant(
        givenName: 'Junior',
        familyName: 'Mensah',
        relationship: 'Child',
      );
      expect(depResult.isSuccess, isTrue);
      final dep = depResult.valueOrNull!;

      // Consent to research as master
      service.recordHealthPathResearchConsent(version: 'v1.0');

      // Attempting to create an N-of-1 journey for a dependant MUST be blocked
      final proxyAttempt = service.createHealthPathJourney(
        goal: 'Improve child sleep quality',
        measure: 'Sleep duration',
        approach: 'N-of-1 trial',
        baselineDays: 7,
        reminderDays: 7,
        targetSubjectId: dep.dependantId,
      );

      expect(proxyAttempt.isFailure, isTrue);
      expect(
        proxyAttempt.errorOrNull,
        contains(
          'Ethical & Governance Boundary: N-of-1 personal research journeys cannot be initiated for family members or dependants',
        ),
      );

      // Confirm no journey was saved
      expect(service.getHealthPathJourneys(), isEmpty);

      // Valid journey for the master subject succeeds
      final masterProfile = service.getMasterPatientProfile()!;
      final masterJourney = service.createHealthPathJourney(
        goal: 'Reduce resting heart rate',
        measure: 'Resting pulse',
        approach: 'Daily morning measurement',
        baselineDays: 14,
        reminderDays: 14,
        targetSubjectId: masterProfile.profileUuid,
      );

      expect(masterJourney.isSuccess, isTrue);
      expect(service.getHealthPathJourneys().length, equals(1));

      store.close();
    });

    test(
      'Zero data loss: Existing clinical records are preserved on profile re-save',
      () {
        final store = MyHealthLocalStore.inMemory();
        final service = MyHealthService(store: store);

        // Add an existing clinical record
        service.receiveClinicOSEncounter(
          encounterId: EntityId('ENC-HIST-1'),
          title: 'Initial Consultation',
          clinicalSummary: 'Allergy history documented.',
          encounterDate: DateTime(2026, 1, 15),
          provenance: ProvenanceMetadata(
            sourceFacilityId: 'FAC-01',
            recordedByUserId: 'DOC-1',
            recordedAt: DateTime(2026, 1, 15),
          ),
        );

        expect(service.getRecords().length, equals(1));

        // Create/update profile (simulating onboarding completion)
        service.createMasterPatientProfile(
          givenName: 'Kwesi',
          familyName: 'Appiah',
          bloodGroup: 'O+',
        );

        // Record must still be present!
        final recordsAfter = service.getRecords();
        expect(recordsAfter.length, equals(1));
        expect(recordsAfter.first.title, equals('Initial Consultation'));

        store.close();
      },
    );
  });

  group('HealthPath 8-Category Tracking Catalogue', () {
    test(
      'Catalogue exposes all 8 canonical categories with full validation',
      () {
        expect(trackingCatalogue.length, greaterThanOrEqualTo(8));

        final categories = trackingCatalogue.map((d) => d.category).toSet();
        expect(categories, contains(TrackingCategories.anthropometry));
        expect(categories, contains(TrackingCategories.cardiometabolic));
        expect(categories, contains(TrackingCategories.respiratoryTemp));
        expect(categories, contains(TrackingCategories.nutritionHydration));
        expect(categories, contains(TrackingCategories.activitySleep));
        expect(categories, contains(TrackingCategories.mentalWellbeing));
        expect(categories, contains(TrackingCategories.symptomsGeneral));
        expect(categories, contains(TrackingCategories.skinPersonalCare));

        // Validate blood pressure definition
        final bp = trackingCatalogue.firstWhere(
          (d) => d.id == 'blood_pressure',
        );
        expect(bp.unit, equals('mmHg'));
        expect(bp.type, equals('compound'));
      },
    );

    testWidgets(
      'DynamicCheckInScreen advances 1 question at a time and logs observations',
      (tester) async {
        final store = MyHealthLocalStore.inMemory();
        final service = MyHealthService(store: store);

        // Set user tracking selection to Blood Pressure & Mood
        service.updatePreferences(
          trackedMeasurementIds: {'blood_pressure', 'mood'},
        );

        await tester.pumpWidget(
          MaterialApp(home: DynamicCheckInScreen(service: service)),
        );
        await tester.pumpAndSettle();

        // Question 1: Blood Pressure
        expect(find.text('Blood Pressure'), findsOneWidget);
        expect(find.text('Item 1 of 2'), findsOneWidget);

        // Enter systolic and diastolic reading
        final bpField = find.byType(TextField);
        expect(bpField, findsOneWidget);
        await tester.enterText(bpField, '120/80');
        await tester.pumpAndSettle();

        // Tap Next
        await tester.tap(find.widgetWithText(FilledButton, 'Next'));
        await tester.pumpAndSettle();

        // Question 2: Mood & Emotional State
        expect(find.text('Mood & Emotional State'), findsOneWidget);
        expect(find.text('Item 2 of 2'), findsOneWidget);

        // Select 'Good'
        await tester.tap(find.text('Good'));
        await tester.pumpAndSettle();

        // Review, then explicitly confirm the local save.
        await tester.tap(find.widgetWithText(FilledButton, 'Review answers'));
        await tester.pumpAndSettle();
        expect(find.text('Review your answers'), findsOneWidget);
        expect(find.text('120/80 mmHg'), findsOneWidget);
        expect(find.text('Good'), findsOneWidget);

        await tester.tap(find.widgetWithText(FilledButton, 'Confirm & save'));
        await tester.pumpAndSettle();

        // Observations should be logged in the diary
        final diary = service.getDiaryEntries();
        expect(diary.isNotEmpty, isTrue);

        store.close();
      },
    );

    testWidgets(
      'Personal baseline dialog updates height and weight safely without layout overflow or framework assertion errors',
      (tester) async {
        final store = MyHealthLocalStore.inMemory();
        final service = MyHealthService(store: store);
        service.updatePreferences(healthPathEnabled: true);

        await tester.pumpWidget(
          MaterialApp(home: Scaffold(body: HealthPathScreen(service: service))),
        );
        await tester.pumpAndSettle();

        tester.view.physicalSize = const Size(800, 1400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        // Open Settings & Baseline modal
        final settingsBtn = find.byTooltip('Settings & Baseline');
        if (settingsBtn.evaluate().isNotEmpty) {
          await tester.tap(settingsBtn);
          await tester.pumpAndSettle();
        }

        // Tap Set baseline in the opened modal
        final btn = find.text('Set baseline').last;
        await tester.ensureVisible(btn);
        await tester.tap(btn);
        await tester.pumpAndSettle();

        // Verify Personal baseline dialog appears with scrollable content
        expect(find.text('Personal baseline'), findsOneWidget);
        final textFields = find.byType(TextField);
        expect(textFields, findsNWidgets(2));

        await tester.enterText(textFields.first, '175');
        await tester.enterText(textFields.last, '72');
        await tester.pumpAndSettle();

        // Tap Save
        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();

        // Verify baseline was recorded in local store
        final entries = service.getDiaryEntries();
        final baseline = entries.firstWhere(
          (e) => e.extraDetails['baseline'] == true,
        );
        expect(baseline.extraDetails['heightCm'], equals(175.0));
        expect(baseline.extraDetails['weightKg'], equals(72.0));

        store.close();
      },
    );
  });

  group('myHealth Workspace & Clinical Ingestion', () {
    testWidgets(
      'Workspace displays records, search filters, and facility pairing',
      (tester) async {
        final store = MyHealthLocalStore.inMemory();
        final service = MyHealthService(store: store);

        // Ingest an encounter
        service.receiveClinicOSEncounter(
          encounterId: EntityId('ENC-CARDIO'),
          title: 'Cardiology Review',
          clinicalSummary: 'ECG normal, sinus rhythm.',
          encounterDate: DateTime(2026, 3, 10),
          provenance: ProvenanceMetadata(
            sourceFacilityId: 'FAC-KATH',
            recordedByUserId: 'DR-BOATENG',
            recordedAt: DateTime(2026, 3, 10),
            sourceAppName: 'HealthOS EMR',
          ),
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(body: MyHealthWorkspaceScreen(service: service)),
          ),
        );
        await tester.pumpAndSettle();

        // Workspace directly shows the clinical records
        expect(find.text('Health Records'), findsOneWidget);
        expect(find.text('Cardiology Review'), findsOneWidget);

        // Search filtering
        await tester.enterText(find.byType(TextField), 'Neurology');
        await tester.pumpAndSettle();
        expect(find.text('Cardiology Review'), findsNothing);

        await tester.enterText(find.byType(TextField), 'Cardio');
        await tester.pumpAndSettle();
        expect(find.text('Cardiology Review'), findsOneWidget);

        store.close();
      },
    );
  });

  group('Ideas & Feedback Offline System', () {
    testWidgets('Submits feedback locally and renders history', (tester) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final store = MyHealthLocalStore.inMemory();
      final service = MyHealthService(store: store);

      await tester.pumpWidget(
        MaterialApp(home: MyHealthFeedbackScreen(service: service)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Ideas & Feedback'), findsOneWidget);

      // Enter subject and message
      final textFields = find.byType(TextField);
      await tester.enterText(textFields.first, 'Add dark mode contrast toggle');
      await tester.enterText(
        textFields.last,
        'Would love higher contrast for outdoor use.',
      );
      await tester.pumpAndSettle();

      // Tap Save Feedback Offline
      final submitButton = find.widgetWithText(
        FilledButton,
        'Save Feedback Offline',
      );
      await tester.ensureVisible(submitButton);
      await tester.tap(submitButton);
      await tester.pumpAndSettle();

      // Verify saved in service diary
      final feedbackEntries = service
          .getDiaryEntries()
          .where((e) => e.category == 'user_feedback')
          .toList();
      expect(feedbackEntries.length, equals(1));
      expect(
        feedbackEntries.first.notes,
        equals('Add dark mode contrast toggle'),
      );
      expect(
        feedbackEntries.first.extraDetails['category'],
        equals('Suggestion'),
      );

      // Verify rendered in recent list
      expect(find.text('Add dark mode contrast toggle'), findsOneWidget);

      store.close();
    });
  });
}
