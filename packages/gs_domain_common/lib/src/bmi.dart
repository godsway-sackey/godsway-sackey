/// Canonical Clinical Body Mass Index (BMI) calculation and classification utility.
///
/// Designed per WHO International Standards with dual-unit normalization
/// (centimeters and meters) to prevent clinical data entry errors across
/// EMR workspaces, companion apps, and clinical registers.
library;

/// Standard WHO Body Mass Index classifications.
enum BmiCategory {
  underweight(
    code: 'underweight',
    label: 'Underweight',
    minBmi: 0.0,
    maxBmi: 18.49,
    clinicalAlert:
        'Underweight (BMI < 18.5) — Nutritional assessment & dietary counseling indicated.',
  ),
  normalWeight(
    code: 'normal',
    label: 'Normal Weight',
    minBmi: 18.5,
    maxBmi: 24.99,
    clinicalAlert:
        'Normal weight (BMI 18.5 - 24.9) — Healthy body weight per WHO international standards.',
  ),
  overweight(
    code: 'overweight',
    label: 'Overweight',
    minBmi: 25.0,
    maxBmi: 29.99,
    clinicalAlert:
        'Overweight (BMI 25.0 - 29.9) — Physical activity and lifestyle guidance indicated.',
  ),
  obesityClass1(
    code: 'obesity_1',
    label: 'Obesity Class I',
    minBmi: 30.0,
    maxBmi: 34.99,
    clinicalAlert:
        'Obesity Class I (BMI 30.0 - 34.9) — Active weight management and metabolic review recommended.',
  ),
  obesityClass2(
    code: 'obesity_2',
    label: 'Obesity Class II',
    minBmi: 35.0,
    maxBmi: 39.99,
    clinicalAlert:
        'Obesity Class II (BMI 35.0 - 39.9) — High risk; cardiovascular and metabolic monitoring indicated.',
  ),
  obesityClass3(
    code: 'obesity_3',
    label: 'Severe / Morbid Obesity',
    minBmi: 40.0,
    maxBmi: double.infinity,
    clinicalAlert:
        'Severe / Morbid Obesity (BMI ≥ 40.0) — High clinical risk; multidisciplinary clinical care indicated.',
  );

  final String code;
  final String label;
  final double minBmi;
  final double maxBmi;
  final String clinicalAlert;

  const BmiCategory({
    required this.code,
    required this.label,
    required this.minBmi,
    required this.maxBmi,
    required this.clinicalAlert,
  });

  /// Resolves the WHO category for a calculated BMI value.
  static BmiCategory fromBmi(double bmi) {
    if (bmi < 18.5) return BmiCategory.underweight;
    if (bmi <= 24.99) return BmiCategory.normalWeight;
    if (bmi <= 29.99) return BmiCategory.overweight;
    if (bmi <= 34.99) return BmiCategory.obesityClass1;
    if (bmi <= 39.99) return BmiCategory.obesityClass2;
    return BmiCategory.obesityClass3;
  }
}

/// Comprehensive clinical BMI assessment result.
class BmiAssessment {
  /// Calculated BMI rounded to 1 decimal place (e.g. 24.2).
  final double bmi;

  /// Patient weight in kilograms.
  final double weightKg;

  /// Normalized patient height in meters (e.g. 1.63).
  final double heightM;

  /// Normalized patient height in centimeters (e.g. 163.0).
  final double heightCm;

  /// WHO classification category.
  final BmiCategory category;

  const BmiAssessment({
    required this.bmi,
    required this.weightKg,
    required this.heightM,
    required this.heightCm,
    required this.category,
  });

  /// Formatted string with 1 decimal place (e.g. "24.2").
  String get formattedBmi => bmi.toStringAsFixed(1);

  /// Standard SI unit.
  String get unit => 'kg/m²';

  /// Standard clinical label with unit (e.g. "24.2 kg/m²").
  String get formattedWithUnit => '$formattedBmi $unit';

  /// Readable category label.
  String get categoryLabel => category.label;

  /// Actionable WHO clinical guidance.
  String get clinicalAlert => category.clinicalAlert;

  /// Full clinical summary (e.g. "BMI: 27.1 kg/m² (Overweight)").
  String get summaryText => 'BMI: $formattedBmi $unit (${category.label})';

  bool get isUnderweight => category == BmiCategory.underweight;
  bool get isNormal => category == BmiCategory.normalWeight;
  bool get isOverweight => category == BmiCategory.overweight;
  bool get isObese =>
      category == BmiCategory.obesityClass1 ||
      category == BmiCategory.obesityClass2 ||
      category == BmiCategory.obesityClass3;

  @override
  String toString() => summaryText;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BmiAssessment &&
          runtimeType == other.runtimeType &&
          bmi == other.bmi &&
          weightKg == other.weightKg &&
          heightCm == other.heightCm &&
          category == other.category;

  @override
  int get hashCode => Object.hash(bmi, weightKg, heightCm, category);
}

/// Canonical BMI Calculator with smart unit normalization.
///
/// Handles clinical inputs provided in either centimeters (e.g., 163) or meters
/// (e.g., 1.63), as well as both numeric and textual inputs from form fields.
abstract final class BmiCalculator {
  /// Safely extracts a numeric double from numeric or text input.
  static double? _parseNumber(dynamic input) {
    if (input == null) return null;
    if (input is num) {
      final v = input.toDouble();
      return (v.isNaN || v.isInfinite) ? null : v;
    }
    if (input is String) {
      final sanitized = input.trim().replaceAll(',', '.');
      if (sanitized.isEmpty) return null;
      final parsed = double.tryParse(sanitized);
      if (parsed == null || parsed.isNaN || parsed.isInfinite) return null;
      return parsed;
    }
    return null;
  }

  /// Normalizes any height input into meters.
  ///
  /// - If [height] > 3.0, it is treated as centimeters (e.g., 163 cm -> 1.63 m).
  /// - If [height] <= 3.0 and > 0.2, it is treated as meters (e.g., 1.63 m -> 1.63 m).
  /// - Returns `null` if the input is non-positive, out of range (< 0.2m or > 3.0m), or invalid.
  static double? normalizeHeightM(dynamic height) {
    final val = _parseNumber(height);
    if (val == null || val <= 0) return null;

    final inMeters = val > 3.0 ? (val / 100.0) : val;
    if (inMeters < 0.2 || inMeters > 3.0) return null;
    return (inMeters * 1000).round() / 1000.0;
  }

  /// Normalizes any height input into centimeters.
  ///
  /// - If [height] > 3.0, it is already in centimeters (e.g., 163 cm -> 163.0 cm).
  /// - If [height] <= 3.0 and > 0.2, it is converted to centimeters (e.g., 1.63 m -> 163.0 cm).
  /// - Returns `null` if the input is non-positive or invalid.
  static double? normalizeHeightCm(dynamic height) {
    final m = normalizeHeightM(height);
    if (m == null) return null;
    return (m * 1000).round() / 10.0;
  }

  /// Calculates Body Mass Index (kg/m²) rounded to 1 decimal place.
  ///
  /// Accepts [weightKg] in kilograms and [height] in either centimeters (e.g., 163)
  /// or meters (e.g., 1.63).
  ///
  /// Returns `null` if either value is missing, non-positive, or clinically invalid.
  static double? calculate({
    required dynamic weightKg,
    required dynamic height,
  }) {
    final w = _parseNumber(weightKg);
    if (w == null || w <= 0 || w < 1.0 || w > 600.0) return null;

    final hM = normalizeHeightM(height);
    if (hM == null) return null;

    final raw = w / (hM * hM);
    if (raw.isNaN || raw.isInfinite || raw <= 0 || raw > 200.0) return null;

    return (raw * 10).round() / 10.0;
  }

  /// Performs a full WHO clinical assessment on weight and height inputs.
  ///
  /// Returns a rich [BmiAssessment] object, or `null` if inputs cannot be parsed.
  static BmiAssessment? assess({
    required dynamic weightKg,
    required dynamic height,
  }) {
    final w = _parseNumber(weightKg);
    final hM = normalizeHeightM(height);
    final hCm = normalizeHeightCm(height);
    final bmi = calculate(weightKg: weightKg, height: height);

    if (w == null || hM == null || hCm == null || bmi == null) {
      return null;
    }

    return BmiAssessment(
      bmi: bmi,
      weightKg: (w * 10).round() / 10.0,
      heightM: hM,
      heightCm: hCm,
      category: BmiCategory.fromBmi(bmi),
    );
  }
}
