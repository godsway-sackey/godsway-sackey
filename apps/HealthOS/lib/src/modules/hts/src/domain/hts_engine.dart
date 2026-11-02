import 'hts_models.dart';

enum HtsInterpretation {
  pending,
  hivNegative,
  hivPositive,
  inconclusive,
  referForVirologicalTesting,
  knownPositiveNoRetest,
}

extension HtsInterpretationX on HtsInterpretation {
  String get code {
    switch (this) {
      case HtsInterpretation.pending:
        return 'PENDING';
      case HtsInterpretation.hivNegative:
        return 'HIV_NEGATIVE';
      case HtsInterpretation.hivPositive:
        return 'HIV_POSITIVE';
      case HtsInterpretation.inconclusive:
        return 'INCONCLUSIVE';
      case HtsInterpretation.referForVirologicalTesting:
        return 'REFER_FOR_VIROLOGICAL_TESTING';
      case HtsInterpretation.knownPositiveNoRetest:
        return 'KNOWN_POSITIVE_NO_RETEST';
    }
  }

  String get userLabel {
    switch (this) {
      case HtsInterpretation.pending:
        return 'Testing in Progress / Pending Algorithm';
      case HtsInterpretation.hivNegative:
        return 'HIV Negative (Non-Reactive)';
      case HtsInterpretation.hivPositive:
        return 'HIV Positive (Reactive on Algorithm)';
      case HtsInterpretation.inconclusive:
        return 'Inconclusive / Discrepant (Requires Retest / Referral)';
      case HtsInterpretation.referForVirologicalTesting:
        return 'Refer for Infant Virological DNA PCR Testing (<18 months)';
      case HtsInterpretation.knownPositiveNoRetest:
        return 'Previously Known Positive (No Retest - Link to Care/Viral Load)';
    }
  }

  static HtsInterpretation fromCode(String code) {
    switch (code) {
      case 'HIV_NEGATIVE':
        return HtsInterpretation.hivNegative;
      case 'HIV_POSITIVE':
        return HtsInterpretation.hivPositive;
      case 'INCONCLUSIVE':
        return HtsInterpretation.inconclusive;
      case 'REFER_FOR_VIROLOGICAL_TESTING':
        return HtsInterpretation.referForVirologicalTesting;
      case 'KNOWN_POSITIVE_NO_RETEST':
        return HtsInterpretation.knownPositiveNoRetest;
      case 'PENDING':
      default:
        return HtsInterpretation.pending;
    }
  }
}

class HtsEngineResult {
  final String? nextAssayPosition; // 'A1', 'A2', 'A3', or null
  final HtsInterpretation interpretation;
  final bool blocked;
  final String clinicalGuidance;

  const HtsEngineResult({
    required this.nextAssayPosition,
    required this.interpretation,
    required this.blocked,
    required this.clinicalGuidance,
  });
}

/// Port of the canonical HealthOS HTS state machine (`backend/src/modules/hts/engine.ts`).
/// Enforces Ghana conditional 3-assay serial algorithm, infant safeguards,
/// known-positive no-retest rules, and the clinical protocol activation gate.
class HtsTestingEngine {
  const HtsTestingEngine._();

  /// Evaluates the current state of assay attempts according to Ghana serial algorithm.
  ///
  /// CRITICAL: If [protocolActive] is false, final interpretation is blocked
  /// and remains PENDING per the national clinical safety gate.
  static HtsEngineResult nextAssay({
    required List<HtsAssayAttempt> attempts,
    required bool protocolActive,
    int? ageMonths,
    bool? previouslyPositive,
  }) {
    // Clinical activation gate: Terra's backend restriction
    if (!protocolActive) {
      return const HtsEngineResult(
        nextAssayPosition: null,
        interpretation: HtsInterpretation.pending,
        blocked: true,
        clinicalGuidance:
            'CLINICAL ACTIVATION GATE LOCKED: National HIV testing algorithm has not been activated with approved SOP. Final positive interpretation disabled.',
      );
    }

    // Safeguard 1: Known positive clients must not be re-tested on screening algorithm
    if (previouslyPositive == true) {
      return const HtsEngineResult(
        nextAssayPosition: null,
        interpretation: HtsInterpretation.knownPositiveNoRetest,
        blocked: false,
        clinicalGuidance:
            'SAFEGUARD ACTIVE: Client has previously documented HIV positive diagnosis. Retesting on screening algorithm is not indicated. Link directly to ART adherence support or viral load monitoring.',
      );
    }

    // Safeguard 2: Infants under 18 months have maternal antibodies; require DNA-PCR
    if (ageMonths != null && ageMonths < 18) {
      return HtsEngineResult(
        nextAssayPosition: null,
        interpretation: HtsInterpretation.referForVirologicalTesting,
        blocked: false,
        clinicalGuidance:
            'INFANT SAFEGUARD ACTIVE: Child is under 18 months old ($ageMonths months). Rapid antibody test may reflect maternal antibodies. Refer for virological testing (EID / DNA-PCR dried blood spot).',
      );
    }

    // Find latest valid attempts for each assay position
    // (If invalid, we repeat the same position)
    final a1 = _latestAttemptFor(attempts, 'A1');
    final a2 = _latestAttemptFor(attempts, 'A2');
    final a3 = _latestAttemptFor(attempts, 'A3');

    // 1. First Assay (A1 - Standard Q / First Response)
    if (a1 == null) {
      return const HtsEngineResult(
        nextAssayPosition: 'A1',
        interpretation: HtsInterpretation.pending,
        blocked: false,
        clinicalGuidance:
            'Perform initial screening assay (A1 - Standard Q HIV 1/2 or approved alternative).',
      );
    }

    if (a1.result == 'INVALID') {
      return const HtsEngineResult(
        nextAssayPosition: 'A1',
        interpretation: HtsInterpretation.pending,
        blocked: false,
        clinicalGuidance:
            'A1 assay test was INVALID. Check buffer and test control line, and repeat A1 with a new test kit.',
      );
    }

    if (a1.result == 'NON_REACTIVE') {
      return const HtsEngineResult(
        nextAssayPosition: null,
        interpretation: HtsInterpretation.hivNegative,
        blocked: false,
        clinicalGuidance:
            'A1 is NON-REACTIVE. Final interpretation: HIV NEGATIVE. Offer post-test counselling and linkage to prevention services (PrEP, condoms, STI screening).',
      );
    }

    // A1 is REACTIVE -> Proceed to Assay 2 (A2 - OraQuick)
    if (a2 == null) {
      return const HtsEngineResult(
        nextAssayPosition: 'A2',
        interpretation: HtsInterpretation.pending,
        blocked: false,
        clinicalGuidance:
            'A1 is REACTIVE. Proceed immediately to confirmatory assay A2 (OraQuick HIV Rapid) using a separate test kit.',
      );
    }

    if (a2.result == 'INVALID') {
      return const HtsEngineResult(
        nextAssayPosition: 'A2',
        interpretation: HtsInterpretation.pending,
        blocked: false,
        clinicalGuidance:
            'A2 assay was INVALID. Repeat A2 with a new test kit.',
      );
    }

    if (a2.result == 'NON_REACTIVE') {
      // Discordant A1 Reactive, A2 Non-Reactive
      // National algorithm specifies tie-breaker A3 (or inconclusive per SOP)
      if (a3 == null) {
        return const HtsEngineResult(
          nextAssayPosition: 'A3',
          interpretation: HtsInterpretation.pending,
          blocked: false,
          clinicalGuidance:
            'DISCORDANT RESULT (A1 Reactive, A2 Non-Reactive). Perform tie-breaker assay A3 (Abbott / SD Bioline HIV 1/2 3.0) to resolve discrepancy.',
        );
      }
      if (a3.result == 'INVALID') {
        return const HtsEngineResult(
          nextAssayPosition: 'A3',
          interpretation: HtsInterpretation.pending,
          blocked: false,
          clinicalGuidance: 'A3 tie-breaker assay was INVALID. Repeat A3 with a new test kit.',
        );
      }
      if (a3.result == 'REACTIVE') {
        return const HtsEngineResult(
          nextAssayPosition: null,
          interpretation: HtsInterpretation.inconclusive,
          blocked: false,
          clinicalGuidance:
              'DISCREPANT RESULT (A1 Reactive, A2 Non-Reactive, A3 Reactive). Interpretation: INCONCLUSIVE. Refer client confidentially to Health Centre / District Lab for retesting in 14 days.',
        );
      } else {
        return const HtsEngineResult(
          nextAssayPosition: null,
          interpretation: HtsInterpretation.hivNegative,
          blocked: false,
          clinicalGuidance:
              'A1 Reactive, A2 Non-Reactive, A3 Non-Reactive. Interpretation: HIV NEGATIVE (2 of 3 non-reactive). Advise re-testing in 3 months if high risk exposure.',
        );
      }
    }

    // Both A1 and A2 are REACTIVE -> Confirm with Assay 3 (A3 - Abbott Bioline)
    if (a3 == null) {
      return const HtsEngineResult(
        nextAssayPosition: 'A3',
        interpretation: HtsInterpretation.pending,
        blocked: false,
        clinicalGuidance:
            'Both A1 and A2 are REACTIVE. Proceed to Assay 3 (A3 - Abbott / SD Bioline) to finalize reactive algorithm.',
      );
    }

    if (a3.result == 'INVALID') {
      return const HtsEngineResult(
        nextAssayPosition: 'A3',
        interpretation: HtsInterpretation.pending,
        blocked: false,
        clinicalGuidance:
            'A3 assay was INVALID. Repeat A3 with a new test kit.',
      );
    }

    if (a3.result == 'REACTIVE') {
      return const HtsEngineResult(
        nextAssayPosition: null,
        interpretation: HtsInterpretation.hivPositive,
        blocked: false,
        clinicalGuidance:
            'A1, A2, and A3 are all REACTIVE. Algorithm complete: HIV POSITIVE. Provide post-test counselling, assess partner/index contacts, and initiate confidential linkage to HIV care.',
      );
    } else {
      return const HtsEngineResult(
        nextAssayPosition: null,
        interpretation: HtsInterpretation.inconclusive,
        blocked: false,
        clinicalGuidance:
            'A1 and A2 were Reactive, but A3 is Non-Reactive. Interpretation: INCONCLUSIVE. Do NOT diagnose positive. Refer to Health Centre for independent laboratory verification.',
      );
    }
  }

  static HtsAssayAttempt? _latestAttemptFor(
      List<HtsAssayAttempt> attempts, String position) {
    final matching = attempts.where((a) => a.position == position).toList();
    if (matching.isEmpty) return null;
    matching.sort((a, b) => b.performedAt.compareTo(a.performedAt));
    return matching.first;
  }
}
