import 'governed_submission.dart';

enum DataQualityCheck {
  completeness,
  validity,
  consistency,
  duplicate,
  outlier,
}

class DataQualityFinding {
  const DataQualityFinding({required this.check, required this.message});
  final DataQualityCheck check;
  final String message;
}

class VersionedIndicatorDefinition {
  const VersionedIndicatorDefinition({
    required this.code,
    required this.version,
    required this.numeratorVariable,
    this.denominatorVariable,
    required this.period,
    required this.aggregationMethod,
  });
  final String code;
  final String version;
  final String numeratorVariable;
  final String? denominatorVariable;
  final String period;
  final String aggregationMethod;
}

class GovernedReportingEngine {
  const GovernedReportingEngine._();

  static List<DataQualityFinding> evaluate(
    AggregateReportingSubmission submission,
  ) {
    final findings = <DataQualityFinding>[];
    if (submission.domains.isEmpty) {
      findings.add(
        const DataQualityFinding(
          check: DataQualityCheck.completeness,
          message: 'No aggregate domain was supplied',
        ),
      );
    }
    final values = _values(submission);
    if (values.values.any((value) => value < 0)) {
      findings.add(
        const DataQualityFinding(
          check: DataQualityCheck.validity,
          message: 'Negative aggregate value',
        ),
      );
    }
    if ((values['admissions'] ?? 0) >
        (values['opd_attendance'] ?? double.infinity)) {
      findings.add(
        const DataQualityFinding(
          check: DataQualityCheck.consistency,
          message: 'Admissions exceed OPD attendance',
        ),
      );
    }
    if (values.values.any((value) => value > 1000000)) {
      findings.add(
        const DataQualityFinding(
          check: DataQualityCheck.outlier,
          message: 'Aggregate value exceeds configured plausibility ceiling',
        ),
      );
    }
    return findings;
  }

  static num calculate(
    VersionedIndicatorDefinition definition,
    Iterable<AggregateReportingSubmission> submissions,
  ) {
    num sum(String variable) => submissions.fold<num>(
      0,
      (total, item) => total + (_values(item)[variable] ?? 0),
    );
    final numerator = sum(definition.numeratorVariable);
    if (definition.denominatorVariable == null) return numerator;
    final denominator = sum(definition.denominatorVariable!);
    return denominator == 0 ? 0 : numerator / denominator * 100;
  }

  static Map<String, num> _values(AggregateReportingSubmission submission) => {
    for (final domain in submission.domains.values) ...domain,
  };
}
