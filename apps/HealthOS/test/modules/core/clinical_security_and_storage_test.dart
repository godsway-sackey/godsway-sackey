import 'dart:convert';
import 'package:health_centre_app/gs_healthos_core.dart';
import 'package:test/test.dart';

void main() {
  group('ClinicalStorageEncryption & Key Management', () {
    final salt = utf8.encode('ghana-salt-2026');
    final keyA = ClinicalStorageEncryption.deriveFacilityKey(
      facilityId: 'fac-nkwanta-hc',
      masterSecret: 'secret-key-material-alpha',
      salt: salt,
    );
    final keyB = ClinicalStorageEncryption.deriveFacilityKey(
      facilityId: 'fac-chps-compound-1',
      masterSecret: 'secret-key-material-beta',
      salt: salt,
    );

    test('Derives distinct 256-bit keys for distinct facilities', () {
      expect(keyA.length, 32);
      expect(keyB.length, 32);
      expect(keyA, isNot(equals(keyB)));
    });

    test('Encrypts and decrypts with authenticated envelope', () {
      const payload =
          '{"patient":"Kwame Antwi","age":34,"diagnosis":"Uncomplicated Malaria"}';

      final envelope = ClinicalStorageEncryption.encrypt(
        plaintext: payload,
        facilityId: 'fac-nkwanta-hc',
        derivedKey: keyA,
        classification: ClinicalDataClassification.syntheticEvaluation,
      );

      expect(envelope.facilityId, 'fac-nkwanta-hc');
      expect(envelope.classification,
          ClinicalDataClassification.syntheticEvaluation);
      expect(envelope.ciphertextBase64, isNotEmpty);
      expect(envelope.macBase64, isNotEmpty);

      final decrypted = ClinicalStorageEncryption.decrypt(
        envelope: envelope,
        targetFacilityId: 'fac-nkwanta-hc',
        derivedKey: keyA,
        expectedClassification: ClinicalDataClassification.syntheticEvaluation,
      );

      expect(decrypted, payload);
    });

    test('Enforces facility isolation and rejects cross-facility access', () {
      const payload = '{"secret":"data"}';
      final envelope = ClinicalStorageEncryption.encrypt(
        plaintext: payload,
        facilityId: 'fac-nkwanta-hc',
        derivedKey: keyA,
        classification: ClinicalDataClassification.syntheticEvaluation,
      );

      expect(
        () => ClinicalStorageEncryption.decrypt(
          envelope: envelope,
          targetFacilityId: 'fac-chps-compound-1',
          derivedKey: keyB,
          expectedClassification:
              ClinicalDataClassification.syntheticEvaluation,
        ),
        throwsA(isA<StateError>().having(
          (e) => e.message,
          'message',
          contains('Facility isolation violation'),
        )),
      );
    });

    test(
        'Enforces safety rule: refuses to migrate synthetic records into genuine clinical dataset',
        () {
      const payload = '{"patient":"Synthetic Patient"}';
      final envelope = ClinicalStorageEncryption.encrypt(
        plaintext: payload,
        facilityId: 'fac-nkwanta-hc',
        derivedKey: keyA,
        classification: ClinicalDataClassification.syntheticEvaluation,
      );

      expect(
        () => ClinicalStorageEncryption.decrypt(
          envelope: envelope,
          targetFacilityId: 'fac-nkwanta-hc',
          derivedKey: keyA,
          expectedClassification: ClinicalDataClassification.genuineClinical,
        ),
        throwsA(isA<StateError>().having(
          (e) => e.message,
          'message',
          contains(
              'Synthetic evaluation records cannot be migrated into a genuine clinical dataset'),
        )),
      );
    });

    test('Detects tamper with envelope ciphertext or MAC', () {
      final envelope = ClinicalStorageEncryption.encrypt(
        plaintext: 'authentic data',
        facilityId: 'fac-nkwanta-hc',
        derivedKey: keyA,
        classification: ClinicalDataClassification.syntheticEvaluation,
      );

      // Tampered envelope
      final tampered = EncryptedClinicalEnvelope(
        facilityId: envelope.facilityId,
        classification: envelope.classification,
        ivBase64: envelope.ivBase64,
        ciphertextBase64: base64Encode(utf8.encode('tampered data')),
        macBase64: envelope.macBase64,
        createdAt: envelope.createdAt,
      );

      expect(
        () => ClinicalStorageEncryption.decrypt(
          envelope: tampered,
          targetFacilityId: 'fac-nkwanta-hc',
          derivedKey: keyA,
          expectedClassification:
              ClinicalDataClassification.syntheticEvaluation,
        ),
        throwsA(isA<StateError>().having(
          (e) => e.message,
          'message',
          contains('MAC verification failed'),
        )),
      );
    });
  });

  group('AuditTrailLedger Cryptographic Hash Chaining', () {
    test('Constructs unbroken SHA-256 chain and verifies integrity', () {
      final ledger = AuditTrailLedger();

      final e1 = ledger.record(
        id: 'aud-1',
        facilityId: 'fac-1',
        actorId: 'w-1',
        actorRole: 'Midwife',
        action: 'PATIENT_REGISTERED',
        entityType: 'Patient',
        entityId: 'pat-1',
      );
      expect(e1.previousHash, ClinicalAuditEvent.genesisHash);

      final e2 = ledger.record(
        id: 'aud-2',
        facilityId: 'fac-1',
        actorId: 'w-1',
        actorRole: 'Midwife',
        action: 'ENCOUNTER_RECORDED',
        entityType: 'Encounter',
        entityId: 'enc-1',
      );
      expect(e2.previousHash, e1.hash);

      final e3 = ledger.record(
        id: 'aud-3',
        facilityId: 'fac-1',
        actorId: 'w-2',
        actorRole: 'Physician Assistant',
        action: 'PRESCRIPTION_DISPENSED',
        entityType: 'Prescription',
        entityId: 'rx-1',
      );
      expect(e3.previousHash, e2.hash);

      expect(ledger.verifyIntegrity(), isTrue);
      expect(ledger.events.length, 3);
    });
  });

  group('ProductionSafetyGate & Governance Evaluation', () {
    test(
        'Allows development, testing, and simulation in syntheticEvaluation mode',
        () {
      final gate = const ProductionSafetyGate(
        environment: OperationalEnvironment.syntheticEvaluation,
      );

      final assessment = gate.evaluateReadiness();
      expect(assessment.isLivePermitted, isFalse);
      expect(assessment.activeEnvironment,
          OperationalEnvironment.syntheticEvaluation);
      expect(assessment.statusSummary, contains('SYNTHETIC EVALUATION MODE'));
      expect(assessment.outstandingRequirements, isEmpty);
    });

    test(
        'Reports structured unmet external dependencies when live operation is checked',
        () {
      final gate = const ProductionSafetyGate(
        environment: OperationalEnvironment.approvedClinicalOperation,
      );

      final assessment = gate.evaluateReadiness();
      expect(assessment.isLivePermitted, isFalse);
      expect(assessment.activeEnvironment,
          OperationalEnvironment.approvedClinicalOperation);
      expect(assessment.hasOutstandingRequirements, isTrue);
      expect(assessment.outstandingRequirements.length, 3);

      final hefra = assessment.outstandingRequirements
          .firstWhere((r) => r.id == 'hefra_facility_license');
      expect(
          hefra.governingBody, 'Health Facilities Regulatory Agency (HeFRA)');
      expect(hefra.isApproved, isFalse);

      final deviceEncryption = gate.dependencies
          .firstWhere((r) => r.id == 'device_storage_encryption');
      expect(deviceEncryption.isApproved, isTrue);
      final d1Mpi = gate.dependencies
          .firstWhere((r) => r.id == 'district_d1_mpi_deployment');
      expect(d1Mpi.isApproved, isTrue);
    });
  });

  group('EncryptedClinicalRepository Operations', () {
    test(
        'Durable patient and encounter records with audit logging and facility isolation',
        () async {
      final salt = utf8.encode('salt');
      final key = ClinicalStorageEncryption.deriveFacilityKey(
        facilityId: 'fac-main',
        masterSecret: 'pass123',
        salt: salt,
      );

      final repo = EncryptedClinicalRepository(
        facilityId: 'fac-main',
        derivedKey: key,
        classification: ClinicalDataClassification.syntheticEvaluation,
      );

      final now = DateTime.utc(2026, 10, 14);
      final patient = PatientRecord(
        id: 'pat-101',
        facilityId: 'fac-main',
        givenName: 'Grace',
        familyName: 'Amankwah',
        sexCode: 'female',
        createdAt: now,
      );

      await repo.addPatient(patient);

      final patients = await repo.getPatients('fac-main');
      expect(patients.length, 1);
      expect(patients.first.displayName, 'Grace Amankwah');

      final encounter = EncounterRecord(
        id: 'enc-201',
        facilityId: 'fac-main',
        patientId: 'pat-101',
        occurredAt: now,
        recordedBy: 'prac-1',
      );

      await repo.addEncounter(encounter);

      final encounters = await repo.getEncounters('fac-main', 'pat-101');
      expect(encounters.length, 1);
      expect(encounters.first.id, 'enc-201');

      // Verify audit ledger tracked both operations
      expect(repo.ledger.events.length,
          4); // addPatient, getPatients, addEncounter, getEncounters
      expect(repo.ledger.verifyIntegrity(), isTrue);
    });
  });

  group('CloudSyncRateLimiter Field Testing Budget Guard', () {
    test('Caps cloud operations to 2 per 24 hours per device', () {
      var currentTime = DateTime.utc(2026, 10, 14, 8, 0);
      final limiter = CloudSyncRateLimiter(clock: () => currentTime);

      final check1 = limiter.checkQuota();
      expect(check1.isAllowed, isTrue);
      expect(check1.operationsUsed24h, 0);
      expect(check1.remainingQuota, 2);

      expect(limiter.recordOperation(), isTrue); // 1st op at 08:00

      currentTime = currentTime.add(const Duration(hours: 2)); // 10:00
      expect(limiter.recordOperation(), isTrue); // 2nd op at 10:00

      currentTime = currentTime.add(const Duration(hours: 1)); // 11:00
      final checkBlocked = limiter.checkQuota();
      expect(checkBlocked.isAllowed, isFalse);
      expect(checkBlocked.remainingQuota, 0);
      expect(checkBlocked.operationsUsed24h, 2);
      expect(checkBlocked.statusMessage,
          contains('Daily cloud sync quota reached'));
      expect(limiter.recordOperation(), isFalse); // Blocked!

      // Advance clock past the 24-hour mark from the 1st operation (24h + 1m after 08:00)
      currentTime = DateTime.utc(2026, 10, 15, 8, 1);
      final checkAfter24h = limiter.checkQuota();
      expect(checkAfter24h.isAllowed, isTrue);
      expect(checkAfter24h.remainingQuota,
          1); // 1st op expired, 2nd still in window
      expect(limiter.recordOperation(), isTrue); // Permitted!
    });

    test('Serializes and restores history across app restarts', () {
      final t1 = DateTime.utc(2026, 10, 14, 12, 0);
      final limiter = CloudSyncRateLimiter(
        clock: () => t1,
        initialHistory: [t1],
      );

      final history = limiter.toIsoHistory();
      expect(history.length, 1);

      final restored = CloudSyncRateLimiter.fromIsoHistory(
        history,
        clock: () => t1,
      );
      expect(restored.checkQuota().operationsUsed24h, 1);
      expect(restored.checkQuota().remainingQuota, 1);
    });
  });

  group('Encrypted Offline Exchange & Deduplicated Merging', () {
    final salt = utf8.encode('salt-exchange');
    final key = ClinicalStorageEncryption.deriveFacilityKey(
      facilityId: 'fac-chps-1',
      masterSecret: 'district-secret-2026',
      salt: salt,
    );

    test('EncryptedExchangeEnvelope exports and decrypts exchange JSON', () {
      const bundleJson =
          '{"schema":"v1","patients":[{"id":"pat-1","fullName":"Ama Serwaa"}]}';

      final encryptedString = EncryptedExchangeEnvelope.exportEncrypted(
        plaintextJson: bundleJson,
        facilityId: 'fac-chps-1',
        facilityName: 'Asato CHPS Compound',
        workerId: 'worker-nurse-mary',
        derivedKey: key,
      );

      expect(encryptedString, contains('urn:healthos:exchange:encrypted:v1'));
      expect(encryptedString, contains('Asato CHPS Compound'));

      final decrypted = EncryptedExchangeEnvelope.decryptAndVerify(
        envelopeJsonString: encryptedString,
        derivedKey: key,
        targetFacilityId: 'fac-health-centre-main',
        allowCrossFacilityDistrictExchange: true,
      );

      expect(decrypted, bundleJson);
    });

    test('OfflineExchangeMerger merges records without duplication', () {
      const merger = OfflineExchangeMerger();

      final existingPatients = <Map<String, dynamic>>[
        {
          'id': 'pat-1',
          'universalPersonKey': 'UPK-001',
          'fullName': 'Ama Serwaa',
          'dateOfBirth': '1995-04-12',
          'phone': '0244123456',
          'community': 'Asato',
          'ghanaCard': 'GHA-123456789-0',
        },
      ];

      final existingEncounters = <Map<String, dynamic>>[
        {
          'id': 'enc-1',
          'patientId': 'pat-1',
          'startedAt': '2026-10-10T10:00:00Z',
          'diagnosis': 'Malaria',
        },
      ];

      final incomingPatients = <Map<String, dynamic>>[
        // Duplicate patient: same UPK and Ghana Card, but with added NHIS
        {
          'id': 'pat-1',
          'universalPersonKey': 'UPK-001',
          'fullName': 'Ama Serwaa',
          'dateOfBirth': '1995-04-12',
          'phone': '0244123456',
          'community': 'Asato Central',
          'ghanaCard': 'GHA-123456789-0',
          'nhisNumber': '98765432',
        },
        // Brand new patient
        {
          'id': 'pat-2',
          'universalPersonKey': 'UPK-002',
          'fullName': 'Kofi Mensah',
          'dateOfBirth': '1988-11-20',
          'phone': '0555987654',
          'community': 'Dodi Papase',
        },
      ];

      final incomingEncounters = <Map<String, dynamic>>[
        // Duplicate encounter: same ID
        {
          'id': 'enc-1',
          'patientId': 'pat-1',
          'startedAt': '2026-10-10T10:00:00Z',
        },
        // New encounter
        {
          'id': 'enc-2',
          'patientId': 'pat-2',
          'startedAt': '2026-10-14T09:30:00Z',
          'diagnosis': 'Antenatal Visit 1',
        },
      ];

      final summary = merger.merge(
        existingPatients: existingPatients,
        existingEncounters: existingEncounters,
        incomingPatients: incomingPatients,
        incomingEncounters: incomingEncounters,
      );

      expect(summary.patientsInserted, 1);
      expect(summary.patientsUpdated, 1);
      expect(summary.encountersInserted, 1);
      expect(summary.encountersSkipped, 1);

      // Verify no duplicate patient in list
      expect(existingPatients.length, 2);
      expect(existingPatients.first['nhisNumber'], '98765432');
      expect(existingEncounters.length, 2);
    });

    test(
        'PatientExchangeConsent records patient authorization for myHealth exchange',
        () {
      final consent = PatientExchangeConsent(
        patientId: 'pat-1',
        nationalId: 'GHA-123456789-0',
        consentScope: 'NATIONAL_MYHEALTH_EXCHANGE',
        isGranted: true,
        grantedAt: DateTime.utc(2026, 10, 14),
      );

      final json = consent.toJson();
      expect(json['consentScope'], 'NATIONAL_MYHEALTH_EXCHANGE');
      expect(json['isGranted'], isTrue);

      final restored = PatientExchangeConsent.fromJson(json);
      expect(restored.patientId, 'pat-1');
      expect(restored.isGranted, isTrue);
    });
  });
}
