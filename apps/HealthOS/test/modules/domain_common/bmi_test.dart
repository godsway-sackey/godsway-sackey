import 'package:health_centre_app/gs_domain_common.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('BmiCalculator & Dual-Unit Normalization', () {
    test('Normalizes height in centimeters and meters interchangeably', () {
      // 163 cm entered as integer or decimal
      expect(BmiCalculator.normalizeHeightM(163), equals(1.63));
      expect(BmiCalculator.normalizeHeightCm(163), equals(163.0));

      // 1.63 m entered as decimal
      expect(BmiCalculator.normalizeHeightM(1.63), equals(1.63));
      expect(BmiCalculator.normalizeHeightCm(1.63), equals(163.0));

      // String inputs
      expect(BmiCalculator.normalizeHeightM('163'), equals(1.63));
      expect(BmiCalculator.normalizeHeightM('1.63'), equals(1.63));
      expect(BmiCalculator.normalizeHeightM('1,63'), equals(1.63));
      expect(BmiCalculator.normalizeHeightCm(' 175.5 '), equals(175.5));
    });

    test('Rejects invalid or out-of-range heights safely', () {
      expect(BmiCalculator.normalizeHeightM(null), isNull);
      expect(BmiCalculator.normalizeHeightM(0), isNull);
      expect(BmiCalculator.normalizeHeightM(-150), isNull);
      expect(BmiCalculator.normalizeHeightM(0.1), isNull); // 10 cm - clinically implausible
      expect(BmiCalculator.normalizeHeightM(350), isNull); // 3.5 m - clinically implausible
      expect(BmiCalculator.normalizeHeightM('not-a-number'), isNull);
    });

    test('Calculates accurate BMI for User Screenshot Case (72 kg, 163 cm)', () {
      // Height entered as 163 (centimeters)
      final bmiCm = BmiCalculator.calculate(weightKg: 72, height: 163);
      expect(bmiCm, equals(27.1));

      // Height entered as 1.63 (meters)
      final bmiM = BmiCalculator.calculate(weightKg: 72, height: 1.63);
      expect(bmiM, equals(27.1));

      // Strings from TextEditingController
      final bmiStr = BmiCalculator.calculate(weightKg: '72', height: '163');
      expect(bmiStr, equals(27.1));
    });

    test('Assesses WHO categories and clinical alert guidelines accurately', () {
      // Underweight (< 18.5)
      final under = BmiCalculator.assess(weightKg: 45, height: 170)!;
      expect(under.bmi, equals(15.6));
      expect(under.category, equals(BmiCategory.underweight));
      expect(under.isUnderweight, isTrue);
      expect(under.clinicalAlert, contains('Underweight (BMI < 18.5)'));

      // Normal weight (18.5 - 24.9)
      final normal = BmiCalculator.assess(weightKg: 65, height: 168)!;
      expect(normal.bmi, equals(23.0));
      expect(normal.category, equals(BmiCategory.normalWeight));
      expect(normal.isNormal, isTrue);
      expect(normal.clinicalAlert, contains('Healthy body weight per WHO'));

      // Overweight (25.0 - 29.9)
      final over = BmiCalculator.assess(weightKg: 72, height: 163)!;
      expect(over.bmi, equals(27.1));
      expect(over.category, equals(BmiCategory.overweight));
      expect(over.isOverweight, isTrue);
      expect(over.clinicalAlert, contains('Overweight (BMI 25.0 - 29.9)'));

      // Obesity Class I (30.0 - 34.9)
      final ob1 = BmiCalculator.assess(weightKg: 85, height: 160)!;
      expect(ob1.bmi, equals(33.2));
      expect(ob1.category, equals(BmiCategory.obesityClass1));
      expect(ob1.isObese, isTrue);

      // Obesity Class II (35.0 - 39.9)
      final ob2 = BmiCalculator.assess(weightKg: 98, height: 160)!;
      expect(ob2.bmi, equals(38.3));
      expect(ob2.category, equals(BmiCategory.obesityClass2));
      expect(ob2.isObese, isTrue);

      // Obesity Class III (>= 40.0)
      final ob3 = BmiCalculator.assess(weightKg: 120, height: 160)!;
      expect(ob3.bmi, equals(46.9));
      expect(ob3.category, equals(BmiCategory.obesityClass3));
      expect(ob3.isObese, isTrue);
    });

    test('BmiAssessment provides formatted output and summary text', () {
      final assessment = BmiCalculator.assess(weightKg: 72, height: 163)!;
      expect(assessment.formattedBmi, equals('27.1'));
      expect(assessment.unit, equals('kg/m²'));
      expect(assessment.formattedWithUnit, equals('27.1 kg/m²'));
      expect(assessment.summaryText, equals('BMI: 27.1 kg/m² (Overweight)'));
    });
  });
}

