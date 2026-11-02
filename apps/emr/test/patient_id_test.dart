import 'package:flutter_test/flutter_test.dart';
import 'package:soos_emr/data/models.dart';
import 'package:soos_emr/services/patient_id.dart';

void main() {
  group('PatientIdGenerator (13-Character FFRRYYNNXXC)', () {
    final facility = Facility(
      name: 'Aboabo CHPS Compound',
      type: 'CHPS',
      region: 'Greater Accra',
      district: 'Ga South',
      facilityCode: 'AB',
      regionCode: 'GA',
    );

    test('generates exactly 13 characters with valid checksum', () {
      final id = PatientIdGenerator.generate(facility, 'Akosua Mensah', sequenceNumber: 1001);
      expect(id.length, 13);
      expect(id.startsWith('ABGA'), isTrue);
      expect(PatientIdGenerator.validate(id), isTrue);
    });

    test('detects tampered codes via checksum', () {
      final valid = PatientIdGenerator.generate(facility, 'Kofi Badu', sequenceNumber: 1002);
      expect(PatientIdGenerator.validate(valid), isTrue);

      // Mutate a character in the middle
      final chars = valid.split('');
      chars[6] = chars[6] == '9' ? '0' : '9';
      final tampered = chars.join();

      expect(PatientIdGenerator.validate(tampered), isFalse);
    });

    test('handles single name and special characters gracefully', () {
      final id1 = PatientIdGenerator.generate(facility, 'Kwame', sequenceNumber: 1003);
      expect(id1.length, 13);
      expect(PatientIdGenerator.validate(id1), isTrue);

      final id2 = PatientIdGenerator.generate(facility, 'Mary-Ann O\'Connor', sequenceNumber: 1004);
      expect(id2.length, 13);
      expect(PatientIdGenerator.validate(id2), isTrue);
    });
  });
}

