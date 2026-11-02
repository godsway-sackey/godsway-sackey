import 'package:flutter_test/flutter_test.dart';
import 'package:health_centre_app/gs_healthos_core.dart';

void main() {
  group('Ghana Phone Formatting & Validation', () {
    test('formatGhanaPhone formats 10 raw digits to 024 456 7890', () {
      expect(formatGhanaPhone('0244567890'), '024 456 7890');
      expect(formatGhanaPhone('0551234567'), '055 123 4567');
      expect(formatGhanaPhone('0205554321'), '020 555 4321');
    });

    test('formatGhanaPhone normalizes +233 and 233 numbers to 024 456 7890', () {
      expect(formatGhanaPhone('+233244567890'), '024 456 7890');
      expect(formatGhanaPhone('233244567890'), '024 456 7890');
      expect(formatGhanaPhone('+233 24 456 7890'), '024 456 7890');
    });

    test('formatGhanaPhone normalizes 9-digit numbers without leading zero', () {
      expect(formatGhanaPhone('244567890'), '024 456 7890');
    });

    test('formatGhanaPhone caps at 10 digits', () {
      expect(formatGhanaPhone('0244567890123'), '024 456 7890');
    });

    test('formatGhanaPhone returns empty string if not starting with 0', () {
      expect(formatGhanaPhone('1234567890'), '');
      expect(formatGhanaPhone('abc'), '');
      expect(formatGhanaPhone(''), '');
      expect(formatGhanaPhone(null), '');
    });

    test('cleanGhanaPhoneDigits extracts exactly 10 raw digits', () {
      expect(cleanGhanaPhoneDigits('024 456 7890'), '0244567890');
      expect(cleanGhanaPhoneDigits('+233244567890'), '0244567890');
      expect(cleanGhanaPhoneDigits('244567890'), '0244567890');
    });

    test('isValidGhanaPhoneNumber checks valid Ghana mobile/landline prefixes', () {
      expect(isValidGhanaPhoneNumber('024 456 7890'), isTrue);
      expect(isValidGhanaPhoneNumber('055 123 4567'), isTrue);
      expect(isValidGhanaPhoneNumber('030 212 3456'), isTrue);
      expect(isValidGhanaPhoneNumber('0244567890'), isTrue);
      expect(isValidGhanaPhoneNumber('+233244567890'), isTrue);
      expect(isValidGhanaPhoneNumber('012 345 6789'), isFalse); // Invalid prefix (01)
      expect(isValidGhanaPhoneNumber('024 456 789'), isFalse); // Only 9 digits
      expect(isValidGhanaPhoneNumber('024 456 78901'), isTrue); // Capped at 10
    });
  });
}

