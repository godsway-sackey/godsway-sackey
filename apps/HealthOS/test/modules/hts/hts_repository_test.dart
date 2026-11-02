import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:health_centre_app/gs_healthos_hts.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('HTS Repository, Logistics & Idempotency Tests', () {
    late HtsEvaluationRepository repository;
    const testFacilityId = 'fac-chps-test-01';

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      repository = HtsEvaluationRepository(
        storageNamespace: 'test_hts_${DateTime.now().millisecondsSinceEpoch}',
        enableDiskPersistence: false,
        autoSeedFixtures: true,
      );
      await repository.init(testFacilityId);
    });

    test('1. Repository initialises with seed fixtures', () async {
      final patients = await repository.getPatients();
      expect(patients.length, greaterThanOrEqualTo(4));

      final lots = await repository.getKitLots(facilityId: testFacilityId);
      expect(lots.length, greaterThanOrEqualTo(4));

      final episodes = await repository.getEpisodes(facilityId: testFacilityId);
      expect(episodes.length, greaterThanOrEqualTo(2));

      final referrals =
          await repository.getReferrals(facilityId: testFacilityId);
      expect(referrals.length, greaterThanOrEqualTo(1));
    });

    test('2. FEFO lot selection picks earliest non-expired lot with stock',
        () async {
      final lots = await repository.getKitLots(facilityId: testFacilityId);
      final bestA1 = HtsFefoSelector.selectBestLot(lots, 'STANDARD_Q_HIV');
      expect(bestA1, isNotNull);
      expect(
          bestA1!.lotNumber, 'SQ-26A-0104'); // Expires 2027-04-30 vs 2027-08-31
    });

    test(
        '3. Saving testing episode automatically records stock transaction and decrements lot stock',
        () async {
      final initialLots =
          await repository.getKitLots(facilityId: testFacilityId);
      final sqLot =
          initialLots.firstWhere((l) => l.catalogueId == 'STANDARD_Q_HIV');
      final initialQty = sqLot.quantityOnHand;

      final episodeId =
          'ep-test-decrement-${DateTime.now().millisecondsSinceEpoch}';
      final attemptId = 'att-test-01';

      final episode = HtsEpisode(
        id: episodeId,
        facilityId: testFacilityId,
        patientId: 'pt-hts-001',
        protocolId: 'ghana-hts-algorithm-2022',
        visitDate: DateTime.now(),
        workflowState: 'closed',
        protocolStatus: 'approved_active',
        counselling: CounsellingRecord(
          informedConsent: true,
          preTestInformationProvided: true,
          dateCounselled: DateTime.now(),
          providerId: 'CHO Staff',
        ),
        attempts: [
          HtsAssayAttempt(
            id: attemptId,
            episodeId: episodeId,
            position: 'A1',
            result: 'NON_REACTIVE',
            kitName: sqLot.displayName,
            kitManufacturer: 'SD Biosensor',
            lotId: sqLot.id,
            specimenType: 'Capillary whole blood',
            performedBy: 'CHO Staff',
            performedAt: DateTime.now(),
          ),
        ],
        registerRow: const HtcRegisterRow2025(
          dateOfVisit: '10/10/2026',
          clientName: 'Kofi Mensah Addo',
          registrationNumber: 'KP-26-0142',
          sex: 'Male',
          dateOfBirthOrAge: '28',
          maritalStatus: '1 Married',
          entryPoint: '4 Provider Initiated',
          serviceLocation: '1 Health Facility',
          testingPoint: '1  OPD',
          testingModality: '1  OPD',
          clientType: '10 Other Population (Specify)',
          assay1StandardQ: 'Non Reactive',
          finalTestResult: 'Negative',
          serviceProviderName: 'CHO Staff',
          organisation: '1  Health Facility',
        ),
        finalInterpretation: 'HIV_NEGATIVE',
        createdBy: 'CHO Staff',
        createdAt: DateTime.now(),
      );

      await repository.saveEpisode(episode);

      final updatedLots =
          await repository.getKitLots(facilityId: testFacilityId);
      final updatedSqLot = updatedLots.firstWhere((l) => l.id == sqLot.id);
      expect(updatedSqLot.quantityOnHand, equals(initialQty - 1));

      // Idempotency: saving the same episode again must NOT decrement stock a second time
      await repository.saveEpisode(episode);
      final reloadedLots =
          await repository.getKitLots(facilityId: testFacilityId);
      final reloadedSqLot = reloadedLots.firstWhere((l) => l.id == sqLot.id);
      expect(reloadedSqLot.quantityOnHand, equals(initialQty - 1));
    });

    test('4. Monthly consumption register calculates discrepancy accurately',
        () async {
      final itemMatching = const HtsMonthlyConsumptionItem(
        productId: 'STANDARD_Q_HIV',
        displayName: 'Standard Q',
        beginningBalance: 100,
        received: 50,
        used: 30,
        transfersOut: 10,
        wastedDamagedExpired: 5,
        endingBalance: 105, // 100 + 50 - 30 - 10 - 5 = 105
      );
      expect(itemMatching.calculatedBalance, 105);
      expect(itemMatching.discrepancy, 0);
      expect(itemMatching.hasDiscrepancy, isFalse);

      final itemDiscrepant = const HtsMonthlyConsumptionItem(
        productId: 'ORAQUICK_HIV',
        displayName: 'OraQuick',
        beginningBalance: 50,
        received: 0,
        used: 10,
        endingBalance:
            35, // 50 - 10 = 40, but physical count is 35 -> discrepancy 5
      );
      expect(itemDiscrepant.calculatedBalance, 40);
      expect(itemDiscrepant.discrepancy, 5);
      expect(itemDiscrepant.hasDiscrepancy, isTrue);
    });
  });
}
