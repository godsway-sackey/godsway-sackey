import 'reporting_package.dart';

/// Calculation engine for public health and programmatic network indicators.
class IndicatorEngine {
  /// Calculate reporting completeness percentage for a network:
  /// (distinct submitting facilities / total facilities in network) * 100
  static double calculateCompletenessPercentage({
    required int totalFacilitiesInNetwork,
    required List<ReportingPackage> submissions,
  }) {
    if (totalFacilitiesInNetwork <= 0) return 0.0;
    final distinctFacilities = submissions
        .map((s) => s.facilityId.value)
        .toSet()
        .length;
    return (distinctFacilities / totalFacilitiesInNetwork) * 100.0;
  }

  /// Sum a numeric indicator variable across all submitted packages in the period.
  static num sumMetric({
    required List<ReportingPackage> submissions,
    required String metricKey,
  }) {
    num total = 0;
    for (final pkg in submissions) {
      if (pkg.values.containsKey(metricKey)) {
        total += pkg.values[metricKey]!;
      }
    }
    return total;
  }

  /// Calculate referral rate: (referred_count / screened_count) * 100
  static double calculateReferralRate({
    required List<ReportingPackage> submissions,
    String screenedKey = 'screened_count',
    String referredKey = 'referred_count',
  }) {
    final totalScreened = sumMetric(
      submissions: submissions,
      metricKey: screenedKey,
    );
    final totalReferred = sumMetric(
      submissions: submissions,
      metricKey: referredKey,
    );

    if (totalScreened <= 0) return 0.0;
    return (totalReferred / totalScreened) * 100.0;
  }
}
