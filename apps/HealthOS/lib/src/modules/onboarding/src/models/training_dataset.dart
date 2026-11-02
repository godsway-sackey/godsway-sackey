import 'package:flutter/foundation.dart';

/// Metadata for an explicitly activated, non-production training partition.
/// Clinical payloads stay in the owning app's canonical model store.
@immutable
class TrainingDatasetStatus {
  final String version;
  final bool isLoaded;
  final int patientCount;
  final Map<String, int> coverage;

  const TrainingDatasetStatus({
    required this.version,
    required this.isLoaded,
    required this.patientCount,
    required this.coverage,
  });

  const TrainingDatasetStatus.empty()
      : version = '2026.10',
        isLoaded = false,
        patientCount = 0,
        coverage = const {};

  Map<String, dynamic> toJson() => {
        'version': version,
        'isLoaded': isLoaded,
        'patientCount': patientCount,
        'coverage': coverage,
      };

  factory TrainingDatasetStatus.fromJson(Map<String, dynamic> json) =>
      TrainingDatasetStatus(
        version: json['version'] as String? ?? '2026.10',
        isLoaded: json['isLoaded'] as bool? ?? false,
        patientCount: json['patientCount'] as int? ?? 0,
        coverage: Map<String, int>.from(json['coverage'] as Map? ?? const {}),
      );
}
