import 'package:health_centre_app/gs_healthos_core.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('HealthOsBackupVault & HealthOsEncryptedEnvelope Tests', () {
    test('HealthOsBackupVault encodes and decodes full facility data payload cleanly', () {
      final sampleData = {
        'facility': {'id': 'fac-atorkor', 'name': 'Atorkor CHPS Compound'},
        'patients': [
          {'id': 'p-1', 'name': 'Kofi Mensah', 'age': 32},
          {'id': 'p-2', 'name': 'Akosua Darko', 'age': 28},
        ],
        'encounters': [
          {'id': 'enc-1', 'patientId': 'p-1', 'diagnosis': 'Uncomplicated Malaria'},
        ],
        'stockItems': [
          {'id': 'm-act', 'name': 'ACT 20/120', 'quantity': 150},
        ],
      };

      final vault = HealthOsBackupVault(
        facilityId: 'fac-atorkor',
        facilityName: 'Atorkor CHPS Compound',
        exportedAt: DateTime.utc(2026, 10, 19, 12, 0),
        appVersion: '1.0.9',
        data: sampleData,
        summary: {'patients': 2, 'encounters': 1, 'stockItems': 1},
      );

      final encoded = vault.encode();
      expect(HealthOsBackupVault.looksLike(encoded), isTrue);

      final decoded = HealthOsBackupVault.tryDecode(encoded);
      expect(decoded, isNotNull);
      expect(decoded!.facilityId, 'fac-atorkor');
      expect(decoded.facilityName, 'Atorkor CHPS Compound');
      expect(decoded.summary['patients'], 2);
      expect((decoded.data['patients'] as List).length, 2);
    });

    test('HealthOsEncryptedEnvelope encrypts and authenticates with passphrase', () {
      const plaintext = '{"facility":"fac-123","secretRecords":["REC-1","REC-2"]}';
      const pass = 'ClinicianSafePin2026!';

      final envelope = HealthOsEncryptedEnvelope.encrypt(
        jsonPayload: plaintext,
        facilityId: 'fac-123',
        facilityName: 'Test Clinic',
        passphrase: pass,
        summary: {'records': 2},
      );

      expect(envelope.contract, 'healthos-encrypted-backup-v1');
      expect(envelope.ciphertextBase64, isNotEmpty);
      expect(envelope.nonceHex.length, 32);
      expect(envelope.mac, isNotEmpty);

      final envelopeJson = envelope.toJson();
      expect(HealthOsEncryptedEnvelope.looksLike(envelope.encode()), isTrue);

      // Decrypt with correct passphrase
      final decrypted = HealthOsEncryptedEnvelope.decrypt(
        envelopeMap: envelopeJson,
        passphrase: pass,
      );
      expect(decrypted, equals(plaintext));

      // Decrypt with incorrect passphrase fails securely
      final failed = HealthOsEncryptedEnvelope.decrypt(
        envelopeMap: envelopeJson,
        passphrase: 'WrongPassword!',
      );
      expect(failed, isNull);
    });

    test('HealthOsExchangeBundle encodes and parses clinical sharing bundle', () {
      final bundle = HealthOsExchangeBundle(
        senderFacilityId: 'fac-atorkor',
        senderFacilityName: 'Atorkor CHPS',
        exportedAt: DateTime.utc(2026, 10, 19, 12, 30),
        purpose: 'referral_summary',
        patient: {'id': 'p-99', 'fullName': 'Ama Serwaa', 'dob': '1998-05-12'},
        encounters: [
          {'id': 'enc-991', 'date': '2026-10-18', 'chiefComplaint': 'Severe fever'},
        ],
        diagnosticResults: [
          {'test': 'Malaria RDT', 'result': 'Positive'},
        ],
      );

      final encoded = bundle.encode();
      expect(HealthOsExchangeBundle.looksLike(encoded), isTrue);

      final decoded = HealthOsExchangeBundle.tryDecode(encoded);
      expect(decoded, isNotNull);
      expect(decoded!.senderFacilityId, 'fac-atorkor');
      expect(decoded.patient['fullName'], 'Ama Serwaa');
      expect(decoded.diagnosticResults.first['result'], 'Positive');
    });

    test('HealthOsRestoreReport calculates total records and human-readable summary', () {
      final report = HealthOsRestoreReport(
        facilityId: 'fac-atorkor',
        facilityName: 'Atorkor CHPS Compound',
        patients: 120,
        encounters: 350,
        ancVisits: 45,
        pncVisits: 20,
        deliveries: 12,
        childRecords: 80,
        vaccineDoses: 190,
        stockItems: 40,
        stockBatches: 65,
        financeTransactions: 15,
        claims: 28,
        restoredAt: DateTime.now(),
      );

      expect(report.totalRecords, 965);
      expect(report.summary, contains('120 patients'));
      expect(report.summary, contains('350 clinical encounters'));
      expect(report.summary, contains('77 maternal visits/deliveries'));
      expect(report.summary, contains('270 child/vaccine records'));
    });
  });
}

