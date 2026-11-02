import 'package:flutter_test/flutter_test.dart';
import 'package:health_centre_app/src/modules/hts/src/domain/hts_engine.dart';
import 'package:health_centre_app/src/modules/hts/src/domain/hts_models.dart';

void main() {
  group('HTS Algorithm & Clinical Protocol Engine Tests', () {
    const defaultKit = 'Standard Q HIV 1/2';
    const oraKit = 'OraQuick HIV Rapid';
    const abbottKit = 'Abbott / SD Bioline HIV 1/2 3.0';

    HtsAssayAttempt makeAttempt({
      required String id,
      required String position,
      required String result,
      required String kitName,
      required String lotId,
    }) {
      return HtsAssayAttempt(
        id: id,
        episodeId: 'ep-test-1',
        position: position,
        result: result,
        kitName: kitName,
        kitManufacturer: 'Standard Diagnostic',
        lotId: lotId,
        specimenType: 'Capillary whole blood',
        performedBy: 'w-cho-1',
        performedAt: DateTime.now(),
      );
    }

    test('1. Protocol activation gate blocks automatic interpretation when false', () {
      final res = HtsTestingEngine.nextAssay(
        attempts: [],
        protocolActive: false,
      );
      expect(res.blocked, isTrue);
      expect(res.interpretation, HtsInterpretation.pending);
      expect(res.nextAssayPosition, isNull);
      expect(res.clinicalGuidance, contains('CLINICAL ACTIVATION GATE LOCKED'));
    });

    test('2. Safeguard: Known positive clients must not be re-tested on screening', () {
      final res = HtsTestingEngine.nextAssay(
        attempts: [],
        protocolActive: true,
        previouslyPositive: true,
      );
      expect(res.blocked, isFalse);
      expect(res.interpretation, HtsInterpretation.knownPositiveNoRetest);
      expect(res.nextAssayPosition, isNull);
      expect(res.clinicalGuidance, contains('SAFEGUARD ACTIVE'));
    });

    test('3. Safeguard: Child under 18 months requires virological DNA-PCR referral', () {
      final res = HtsTestingEngine.nextAssay(
        attempts: [],
        protocolActive: true,
        ageMonths: 9, // 9 months old infant
      );
      expect(res.blocked, isFalse);
      expect(res.interpretation, HtsInterpretation.referForVirologicalTesting);
      expect(res.nextAssayPosition, isNull);
      expect(res.clinicalGuidance, contains('INFANT SAFEGUARD ACTIVE'));
    });

    test('4. Initial state requires A1 assay', () {
      final res = HtsTestingEngine.nextAssay(
        attempts: [],
        protocolActive: true,
      );
      expect(res.blocked, isFalse);
      expect(res.interpretation, HtsInterpretation.pending);
      expect(res.nextAssayPosition, 'A1');
    });

    test('5. Invalid A1 prompts repeating A1', () {
      final a1Invalid = makeAttempt(
        id: 'att-1',
        position: 'A1',
        result: 'INVALID',
        kitName: defaultKit,
        lotId: 'LOT-SQ-01',
      );
      final res = HtsTestingEngine.nextAssay(
        attempts: [a1Invalid],
        protocolActive: true,
      );
      expect(res.blocked, isFalse);
      expect(res.interpretation, HtsInterpretation.pending);
      expect(res.nextAssayPosition, 'A1');
      expect(res.clinicalGuidance, contains('INVALID'));
    });

    test('6. Non-reactive A1 concludes HIV Negative', () {
      final a1NonReactive = makeAttempt(
        id: 'att-1',
        position: 'A1',
        result: 'NON_REACTIVE',
        kitName: defaultKit,
        lotId: 'LOT-SQ-01',
      );
      final res = HtsTestingEngine.nextAssay(
        attempts: [a1NonReactive],
        protocolActive: true,
      );
      expect(res.blocked, isFalse);
      expect(res.interpretation, HtsInterpretation.hivNegative);
      expect(res.nextAssayPosition, isNull);
      expect(res.clinicalGuidance, contains('HIV NEGATIVE'));
    });

    test('7. Reactive A1 prompts confirmatory assay A2', () {
      final a1Reactive = makeAttempt(
        id: 'att-1',
        position: 'A1',
        result: 'REACTIVE',
        kitName: defaultKit,
        lotId: 'LOT-SQ-01',
      );
      final res = HtsTestingEngine.nextAssay(
        attempts: [a1Reactive],
        protocolActive: true,
      );
      expect(res.blocked, isFalse);
      expect(res.interpretation, HtsInterpretation.pending);
      expect(res.nextAssayPosition, 'A2');
      expect(res.clinicalGuidance, contains('OraQuick'));
    });

    test('8. Reactive A1 and Reactive A2 prompts tie-breaker assay A3', () {
      final a1 = makeAttempt(
        id: 'att-1',
        position: 'A1',
        result: 'REACTIVE',
        kitName: defaultKit,
        lotId: 'LOT-SQ-01',
      );
      final a2 = makeAttempt(
        id: 'att-2',
        position: 'A2',
        result: 'REACTIVE',
        kitName: oraKit,
        lotId: 'LOT-OQ-01',
      );
      final res = HtsTestingEngine.nextAssay(
        attempts: [a1, a2],
        protocolActive: true,
      );
      expect(res.blocked, isFalse);
      expect(res.interpretation, HtsInterpretation.pending);
      expect(res.nextAssayPosition, 'A3');
    });

    test('9. Reactive A1, Reactive A2, Reactive A3 concludes HIV Positive', () {
      final a1 = makeAttempt(
        id: 'att-1',
        position: 'A1',
        result: 'REACTIVE',
        kitName: defaultKit,
        lotId: 'LOT-SQ-01',
      );
      final a2 = makeAttempt(
        id: 'att-2',
        position: 'A2',
        result: 'REACTIVE',
        kitName: oraKit,
        lotId: 'LOT-OQ-01',
      );
      final a3 = makeAttempt(
        id: 'att-3',
        position: 'A3',
        result: 'REACTIVE',
        kitName: abbottKit,
        lotId: 'LOT-AB-01',
      );
      final res = HtsTestingEngine.nextAssay(
        attempts: [a1, a2, a3],
        protocolActive: true,
      );
      expect(res.blocked, isFalse);
      expect(res.interpretation, HtsInterpretation.hivPositive);
      expect(res.nextAssayPosition, isNull);
      expect(res.clinicalGuidance, contains('HIV POSITIVE'));
    });

    test('10. Discordant result (A1 Reactive, A2 Reactive, A3 Non-Reactive) is Inconclusive', () {
      final a1 = makeAttempt(
        id: 'att-1',
        position: 'A1',
        result: 'REACTIVE',
        kitName: defaultKit,
        lotId: 'LOT-SQ-01',
      );
      final a2 = makeAttempt(
        id: 'att-2',
        position: 'A2',
        result: 'REACTIVE',
        kitName: oraKit,
        lotId: 'LOT-OQ-01',
      );
      final a3 = makeAttempt(
        id: 'att-3',
        position: 'A3',
        result: 'NON_REACTIVE',
        kitName: abbottKit,
        lotId: 'LOT-AB-01',
      );
      final res = HtsTestingEngine.nextAssay(
        attempts: [a1, a2, a3],
        protocolActive: true,
      );
      expect(res.blocked, isFalse);
      expect(res.interpretation, HtsInterpretation.inconclusive);
      expect(res.nextAssayPosition, isNull);
      expect(res.clinicalGuidance, contains('INCONCLUSIVE'));
    });
  });
}

