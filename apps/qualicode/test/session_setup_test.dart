import 'package:flutter_test/flutter_test.dart';
import 'package:soos_openqual/domain/project.dart';
import 'package:soos_openqual/domain/session_setup.dart';

void main() {
  group('administrator setup validation', () {
    test('requires a non-empty name and a six digit PIN', () {
      expect(validateAdministratorName('  '), isNotNull);
      expect(validateSixDigitPin('12345'), isNotNull);
      expect(validateSixDigitPin('123456'), isNull);
      expect(validateMatchingPin('123456', '654321'), isNotNull);
      expect(validateMatchingPin('123456', '123456'), isNull);
    });
  });

  test('project title cannot be blank', () {
    expect(validateProjectTitle(''), isNotNull);
    expect(validateProjectTitle('Community interviews'), isNull);
  });
}
