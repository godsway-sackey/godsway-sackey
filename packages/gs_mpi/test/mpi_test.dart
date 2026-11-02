import 'package:flutter_test/flutter_test.dart';
import 'package:gs_mpi/gs_mpi.dart';

void main() {
  group('EntityId Tests', () {
    test('generates valid RFC 4122 v4 UUID', () {
      final id1 = EntityId.generate();
      final id2 = EntityId.generate();
      expect(id1, isNot(equals(id2)));
      expect(id1.value.length, 36);
    });

    test('equality and string representation', () {
      const idStr = '123e4567-e89b-12d3-a456-426614174000';
      final id1 = EntityId(idStr);
      final id2 = EntityId.fromString(idStr);
      expect(id1, equals(id2));
      expect(id1.toString(), idStr);
    });
  });

  group('Result Tests', () {
    test('success wraps value', () {
      const result = Success<int, String>(42);
      expect(result.isSuccess, isTrue);
      expect(result.isFailure, isFalse);
      expect(result.valueOrNull, 42);
      expect(result.errorOrNull, isNull);
    });

    test('failure wraps error', () {
      const result = Failure<int, String>('Something went wrong');
      expect(result.isSuccess, isFalse);
      expect(result.isFailure, isTrue);
      expect(result.valueOrNull, isNull);
      expect(result.errorOrNull, 'Something went wrong');
    });
  });

  group('PatientIdGenerator Tests', () {
    test('generates 13-character code with valid checksum', () {
      final code = PatientIdGenerator.generateWithCodes(
        facilityCode: 'AB',
        regionCode: 'GA',
        year: 2026,
        patientName: 'Kofi Mensah',
        sequenceNumber: 1001,
      );
      expect(code.length, 13);
      expect(code.startsWith('ABGA261001KM'), isTrue);
      expect(PatientIdGenerator.validate(code), isTrue);
    });

    test('detects tampered code', () {
      final code = PatientIdGenerator.generateWithCodes(
        facilityCode: 'AB',
        regionCode: 'GA',
        year: 2026,
        patientName: 'Kofi Mensah',
        sequenceNumber: 1001,
      );
      final tampered = '${code.substring(0, 12)}0';
      if (tampered != code) {
        expect(PatientIdGenerator.validate(tampered), isFalse);
      }
    });
  });

  group('MpiIdentityQrPayload Tests', () {
    test('encodes and decodes QR payload cleanly', () {
      final key = EntityId.generate();
      final payload = MpiIdentityQrPayload(
        universalPersonKey: key,
        issuedAt: DateTime.utc(2026, 11, 1, 10, 0),
        sourceApp: 'myHealth',
        displayName: 'Ama Serwaa',
        emergency: const MpiEmergencySummary(
          bloodGroup: 'O+',
          allergies: 'Penicillin',
          emergencyContact: 'Kojo Serwaa',
          emergencyContactPhone: '0244111222',
        ),
      );

      final qr = payload.encodeQr();
      final decoded = MpiIdentityQrPayload.tryDecode(qr);

      expect(decoded, isNotNull);
      expect(decoded!.universalPersonKey, key);
      expect(decoded.displayName, 'Ama Serwaa');
      expect(decoded.emergency?.bloodGroup, 'O+');
      expect(decoded.emergency?.allergies, 'Penicillin');
    });
  });

  group('PatientRegistrationFields Contract Tests', () {
    test('losslessly round-trips between EMR Patient and myHealth Profile', () {
      const original = PatientRegistrationFields(
        patientCode: 'ABGA261001AS5',
        fullName: 'Ama Serwaa',
        givenName: 'Ama',
        familyName: 'Serwaa',
        sex: 'Female',
        phoneNumber: '0244123456',
        community: 'Aboabo Zone B',
        nextOfKinName: 'Kojo Serwaa',
        nextOfKinPhone: '0244999888',
        nhisNumber: '99887766',
        pregnancyStatus: 'Pregnant (ANC)',
        nationalId: 'GHA-123456789-0',
        bloodGroup: 'O+',
        allergies: 'None',
      );

      final emrMap = original.toEmrMap();
      final fromEmr = PatientRegistrationFields.fromEmrMap(emrMap);
      expect(fromEmr.fullName, 'Ama Serwaa');
      expect(fromEmr.sex, 'Female');
      expect(fromEmr.patientCode, 'ABGA261001AS5');
      expect(fromEmr.phoneNumber, '0244123456');

      final myHealthMap = original.toMyHealthMap();
      final fromMyHealth = PatientRegistrationFields.fromMyHealthMap(myHealthMap);
      expect(fromMyHealth.givenName, 'Ama');
      expect(fromMyHealth.familyName, 'Serwaa');
      expect(fromMyHealth.myHealthGender, 'female');
      expect(fromMyHealth.patientCode, 'ABGA261001AS5');
    });
  });
}

