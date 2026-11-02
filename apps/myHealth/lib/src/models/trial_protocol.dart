import 'package:gs_mpi/gs_mpi.dart';

/// Personal discovery N-of-1 trial protocol model (Doc 07).
/// Implements pre-specified goals, interventions, baseline, periods,
/// washout, outcome measures, and separate adherence and expense tracking.
class TrialInterventionArm {
  final String arm; // 'A', 'B', 'C'
  final String description;

  const TrialInterventionArm({required this.arm, required this.description});

  Map<String, dynamic> toJson() => {'arm': arm, 'description': description};

  factory TrialInterventionArm.fromJson(Map<String, dynamic> json) =>
      TrialInterventionArm(
        arm: json['arm'] as String? ?? 'A',
        description: json['description'] as String? ?? '',
      );
}
class TrialPeriod {
  final String arm;
  final int days;

  const TrialPeriod({required this.arm, required this.days});

  Map<String, dynamic> toJson() => {'arm': arm, 'days': days};

  factory TrialPeriod.fromJson(Map<String, dynamic> json) => TrialPeriod(
        arm: json['arm'] as String? ?? 'A',
        days: json['days'] as int? ?? 7,
      );
}

class TrialProtocol {
  final EntityId id;
  final String subjectId;
  final String type; // 'observational_pattern', 'a_b_comparison', 'repeated_crossover_abab', 'multi_treatment_abc'
  final String goal;
  final List<TrialInterventionArm> interventions;
  final String primaryMetric;
  final String primaryUnit;
  final String direction; // 'higher_is_better', 'lower_is_better', 'target_range'
  final int baselineDays;
  final List<TrialPeriod> periods;
  final bool washoutRequired;
  final String washoutRationale;
  final int washoutDays;
  final bool preRegistered;
  final bool adaptive;
  final String analysisStatus; // 'descriptive_only', 'bayesian_pre_registered', 'insufficient_evidence'
  final String careActivityRecording; // 'actual_yes_no_partial_and_when'
  final String costPerspective; // 'user_out_of_pocket', 'household', 'societal'
  final String safetyReview;
  final DateTime createdAt;

  const TrialProtocol({
    required this.id,
    required this.subjectId,
    required this.type,
    required this.goal,
    required this.interventions,
    required this.primaryMetric,
    required this.primaryUnit,
    this.direction = 'higher_is_better',
    this.baselineDays = 7,
    required this.periods,
    this.washoutRequired = false,
    this.washoutRationale = 'No washout required for low-risk routine comparison',
    this.washoutDays = 0,
    this.preRegistered = false,
    this.adaptive = false,
    this.analysisStatus = 'descriptive_only',
    this.careActivityRecording = 'actual_yes_no_partial_and_when',
    this.costPerspective = 'user_out_of_pocket',
    this.safetyReview = 'synthetic_example_not_clinically_approved',
    required this.createdAt,
  });

  int get totalPlannedDays {
    final periodSum = periods.fold<int>(0, (sum, p) => sum + p.days);
    return baselineDays + periodSum + (washoutRequired ? washoutDays : 0);
  }

  Map<String, dynamic> toJson() => {
    'protocolId': id.value,
    'subjectId': subjectId,
    'type': type,
    'goal': goal,
    'interventions': interventions.map((i) => i.toJson()).toList(),
    'primaryOutcome': {
      'metric': primaryMetric,
      'unit': primaryUnit,
      'direction': direction,
    },
    'baselineDays': baselineDays,
    'periods': periods.map((p) => p.toJson()).toList(),
    'washout': {
      'required': washoutRequired,
      'rationale': washoutRationale,
      'days': washoutDays,
    },
    'preRegistered': preRegistered,
    'adaptive': adaptive,
    'analysisStatus': analysisStatus,
    'careActivityRecording': careActivityRecording,
    'costPerspective': costPerspective,
    'safetyReview': safetyReview,
    'createdAt': createdAt.toUtc().toIso8601String(),
  };

  factory TrialProtocol.fromJson(Map<String, dynamic> json) {
    final po = json['primaryOutcome'] as Map<String, dynamic>? ?? {};
    final wo = json['washout'] as Map<String, dynamic>? ?? {};

    return TrialProtocol(
      id: EntityId(json['protocolId'] as String? ?? json['id'] as String? ?? EntityId.generate('TRIAL').value),
      subjectId: json['subjectId'] as String? ?? 'SELF',
      type: json['type'] as String? ?? 'observational_pattern',
      goal: json['goal'] as String? ?? '',
      interventions: (json['interventions'] as List<dynamic>?)
              ?.map((i) => TrialInterventionArm.fromJson(i as Map<String, dynamic>))
              .toList() ??
          const [],
      primaryMetric: po['metric'] as String? ?? 'general_outcome',
      primaryUnit: po['unit'] as String? ?? 'score',
      direction: po['direction'] as String? ?? 'higher_is_better',
      baselineDays: json['baselineDays'] as int? ?? 7,
      periods: (json['periods'] as List<dynamic>?)
              ?.map((p) => TrialPeriod.fromJson(p as Map<String, dynamic>))
              .toList() ??
          const [],
      washoutRequired: wo['required'] as bool? ?? false,
      washoutRationale: wo['rationale'] as String? ?? '',
      washoutDays: wo['days'] as int? ?? 0,
      preRegistered: json['preRegistered'] as bool? ?? false,
      adaptive: json['adaptive'] as bool? ?? false,
      analysisStatus: json['analysisStatus'] as String? ?? 'descriptive_only',
      careActivityRecording: json['careActivityRecording'] as String? ?? 'actual_yes_no_partial_and_when',
      costPerspective: json['costPerspective'] as String? ?? 'user_out_of_pocket',
      safetyReview: json['safetyReview'] as String? ?? 'synthetic_example_not_clinically_approved',
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'] as String).toUtc()
          : DateTime.now().toUtc(),
    );
  }
}
