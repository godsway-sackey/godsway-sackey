import 'dart:math' as math;

import 'who_growth_reference_data.dart';

/// A calculated WHO 2006 weight-for-length/height screening result.
///
/// This is an anthropometry screening interpretation only. It must not be
/// presented as a diagnosis or replace clinical assessment, including oedema,
/// feeding history and a repeat measurement when indicated.
enum WhoGrowthStatus { normal, moderate, severe, needsReview }

extension WhoGrowthStatusLabel on WhoGrowthStatus {
  String get storageValue => switch (this) {
    WhoGrowthStatus.normal => 'NORMAL',
    WhoGrowthStatus.moderate => 'MAM',
    WhoGrowthStatus.severe => 'SAM',
    WhoGrowthStatus.needsReview => 'NEEDS_REVIEW',
  };

  String get label => switch (this) {
    WhoGrowthStatus.normal => 'Within reference range',
    WhoGrowthStatus.moderate => 'Moderate wasting screen',
    WhoGrowthStatus.severe => 'Severe wasting screen',
    WhoGrowthStatus.needsReview => 'Needs measurement review',
  };
}

enum WhoGrowthReference { weightForLength, weightForHeight }

extension WhoGrowthReferenceLabel on WhoGrowthReference {
  String get code => switch (this) {
    WhoGrowthReference.weightForLength => 'WHO 2006 WFL 0–2 years',
    WhoGrowthReference.weightForHeight => 'WHO 2006 WFH 2–5 years',
  };
}

class WhoGrowthAssessment {
  final WhoGrowthStatus status;
  final WhoGrowthReference? reference;
  final double? zScore;
  final String? reason;

  const WhoGrowthAssessment({
    required this.status,
    this.reference,
    this.zScore,
    this.reason,
  });

  bool get isCalculated => status != WhoGrowthStatus.needsReview;
}

/// WHO 2006 weight-for-length (birth to under 2 years) and weight-for-height
/// (2 to under 5 years), derived directly from the supplied LMS workbooks.
///
/// - Wasting screening: z < -3 is severe, -3 <= z < -2 is moderate, and
///   z >= -2 is within reference range.
/// - No result is generated for an unrecorded/unsupported sex, invalid DOB,
///   or a length/height outside the applicable WHO table.
abstract final class WhoGrowthCalculator {
  static const sourceDescription =
      'WHO Child Growth Standards 2006 LMS tables: WFL boys/girls 0–2 years; '
      'WFH boys/girls 2–5 years.';

  static WhoGrowthAssessment assess({
    required String sex,
    required DateTime dateOfBirth,
    required DateTime visitDate,
    required double weightKg,
    required double lengthOrHeightCm,
  }) {
    if (visitDate.isBefore(dateOfBirth)) {
      return const WhoGrowthAssessment(
        status: WhoGrowthStatus.needsReview,
        reason: 'Visit date cannot be before date of birth.',
      );
    }
    if (!weightKg.isFinite || weightKg <= 0 || !lengthOrHeightCm.isFinite) {
      return const WhoGrowthAssessment(
        status: WhoGrowthStatus.needsReview,
        reason: 'Record a valid positive weight and length or height.',
      );
    }

    final normalizedSex = sex.trim().toLowerCase();
    final isBoy = normalizedSex.startsWith('m');
    final isGirl = normalizedSex.startsWith('f');
    if (!isBoy && !isGirl) {
      return const WhoGrowthAssessment(
        status: WhoGrowthStatus.needsReview,
        reason: 'A recorded male or female sex is required for the WHO chart.',
      );
    }

    final secondBirthday = DateTime(
      dateOfBirth.year + 2,
      dateOfBirth.month,
      dateOfBirth.day,
    );
    final fifthBirthday = DateTime(
      dateOfBirth.year + 5,
      dateOfBirth.month,
      dateOfBirth.day,
    );
    if (!visitDate.isBefore(fifthBirthday)) {
      return const WhoGrowthAssessment(
        status: WhoGrowthStatus.needsReview,
        reason: 'WHO 0–5-year reference is not applicable at this age.',
      );
    }
    final reference = visitDate.isBefore(secondBirthday)
        ? WhoGrowthReference.weightForLength
        : WhoGrowthReference.weightForHeight;
    final table = switch ((reference, isBoy)) {
      (WhoGrowthReference.weightForLength, true) => whoWflBoys0To2,
      (WhoGrowthReference.weightForLength, false) => whoWflGirls0To2,
      (WhoGrowthReference.weightForHeight, true) => whoWfhBoys2To5,
      (WhoGrowthReference.weightForHeight, false) => whoWfhGirls2To5,
    };
    final point = _interpolate(table, lengthOrHeightCm);
    if (point == null) {
      final measure = reference == WhoGrowthReference.weightForLength
          ? 'length'
          : 'height';
      return WhoGrowthAssessment(
        status: WhoGrowthStatus.needsReview,
        reference: reference,
        reason: 'Recorded $measure is outside the WHO reference table.',
      );
    }

    final zScore =
        (math.pow(weightKg / point.m, point.l).toDouble() - 1) /
        (point.l * point.s);
    if (!zScore.isFinite) {
      return const WhoGrowthAssessment(
        status: WhoGrowthStatus.needsReview,
        reason: 'The measurement could not be interpreted.',
      );
    }
    return WhoGrowthAssessment(
      status: zScore < -3
          ? WhoGrowthStatus.severe
          : zScore < -2
          ? WhoGrowthStatus.moderate
          : WhoGrowthStatus.normal,
      reference: reference,
      zScore: zScore,
    );
  }

  static List<WhoGrowthChartPoint> chartPoints({
    required String sex,
    required WhoGrowthReference reference,
  }) {
    final normalizedSex = sex.trim().toLowerCase();
    final isBoy = normalizedSex.startsWith('m');
    final isGirl = normalizedSex.startsWith('f');
    if (!isBoy && !isGirl) return const [];
    final table = switch ((reference, isBoy)) {
      (WhoGrowthReference.weightForLength, true) => whoWflBoys0To2,
      (WhoGrowthReference.weightForLength, false) => whoWflGirls0To2,
      (WhoGrowthReference.weightForHeight, true) => whoWfhBoys2To5,
      (WhoGrowthReference.weightForHeight, false) => whoWfhGirls2To5,
    };
    return table
        .map(
          (point) => WhoGrowthChartPoint(
            lengthOrHeightCm: point.lengthOrHeightCm,
            minus3: _weightForZ(point, -3),
            minus2: _weightForZ(point, -2),
            median: _weightForZ(point, 0),
            plus2: _weightForZ(point, 2),
            plus3: _weightForZ(point, 3),
          ),
        )
        .toList(growable: false);
  }

  static WhoLmsPoint? _interpolate(List<WhoLmsPoint> table, double input) {
    if (input < table.first.lengthOrHeightCm ||
        input > table.last.lengthOrHeightCm) {
      return null;
    }
    for (var index = 1; index < table.length; index++) {
      final upper = table[index];
      if (input <= upper.lengthOrHeightCm) {
        final lower = table[index - 1];
        final range = upper.lengthOrHeightCm - lower.lengthOrHeightCm;
        final ratio = range == 0 ? 0 : (input - lower.lengthOrHeightCm) / range;
        return WhoLmsPoint(
          input,
          lower.l + (upper.l - lower.l) * ratio,
          lower.m + (upper.m - lower.m) * ratio,
          lower.s + (upper.s - lower.s) * ratio,
        );
      }
    }
    return table.last;
  }

  static double _weightForZ(WhoLmsPoint point, double z) =>
      point.m * math.pow(1 + point.l * point.s * z, 1 / point.l).toDouble();
}

class WhoGrowthChartPoint {
  final double lengthOrHeightCm;
  final double minus3;
  final double minus2;
  final double median;
  final double plus2;
  final double plus3;

  const WhoGrowthChartPoint({
    required this.lengthOrHeightCm,
    required this.minus3,
    required this.minus2,
    required this.median,
    required this.plus2,
    required this.plus3,
  });
}
