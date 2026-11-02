import 'package:flutter_test/flutter_test.dart';
import 'package:soos_emr/services/clinical_rules.dart';

void main() {
  group('ClinicalRulesService', () {
    test('triggers fever alert at temperature >= 37.5C and danger at >= 39.0C', () {
      final normal = ClinicalRulesService.evaluate({'temp': '36.8'});
      expect(normal.any((a) => a.hasAlert), isFalse);

      final fever = ClinicalRulesService.evaluate({'temp': '37.8'});
      expect(fever.any((a) => a.hasAlert && !a.isDanger), isTrue);
      expect(fever.first.message.contains('FEVER ALERT'), isTrue);

      final severe = ClinicalRulesService.evaluate({'temp': '39.4'});
      expect(severe.any((a) => a.isDanger), isTrue);
      expect(severe.first.message.contains('CRITICAL HIGH FEVER'), isTrue);
    });

    test('triggers hypertension alert at systolic >= 140 or diastolic >= 90', () {
      final normalBp = ClinicalRulesService.evaluate({'sys_bp': '120', 'dia_bp': '80'});
      expect(normalBp.any((a) => a.hasAlert), isFalse);

      final stage1 = ClinicalRulesService.evaluate({'sys_bp': '142', 'dia_bp': '88'});
      expect(stage1.any((a) => a.hasAlert), isTrue);
      expect(stage1.first.message.contains('HYPERTENSION ALERT'), isTrue);

      final severeBp = ClinicalRulesService.evaluate({'sys_bp': '165', 'dia_bp': '112'});
      expect(severeBp.any((a) => a.isDanger), isTrue);
      expect(severeBp.first.message.contains('SEVERE HYPERTENSION'), isTrue);
    });

    test('triggers acute malnutrition alert for child MUAC < 11.5cm', () {
      final healthy = ClinicalRulesService.evaluate({'muac_cm': '13.5'});
      expect(healthy.isEmpty, isTrue);

      final moderate = ClinicalRulesService.evaluate({'muac_cm': '12.0'});
      expect(moderate.any((a) => a.message.contains('MODERATE ACUTE MALNUTRITION')), isTrue);

      final sam = ClinicalRulesService.evaluate({'muac_cm': '11.0'});
      expect(sam.any((a) => a.isDanger && a.message.contains('SEVERE ACUTE MALNUTRITION')), isTrue);
    });
  });
}

