/// Clinical health metrics utilities including BMI calculation.
class BmiCalculator {
  /// Calculates Body Mass Index (kg/m^2).
  ///
  /// Automatically detects if [height] is given in centimeters (> 3.0) or meters.
  static double? calculate({double? weightKg, double? height}) {
    if (weightKg == null || height == null || height <= 0 || weightKg <= 0) {
      return null;
    }
    final heightM = height > 3.0 ? height / 100.0 : height;
    return weightKg / (heightM * heightM);
  }
}

