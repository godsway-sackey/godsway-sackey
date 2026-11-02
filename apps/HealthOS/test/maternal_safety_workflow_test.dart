import 'package:flutter_test/flutter_test.dart';
import 'package:health_centre_app/src/core/data/evaluation_fixtures.dart';
import 'package:health_centre_app/src/core/data/health_centre_local_store.dart';
import 'package:health_centre_app/src/core/domain/worker.dart';
import 'package:health_centre_app/src/features/maternal/domain/maternal.dart';

void main() {
  final store = HealthCentreLocalStore.instance;

  setUp(() async {
    await store.seedEvaluationData();
  });

  Future<PregnancyRecord> saveSyntheticPregnancy({String id = 'preg-safe'}) {
    final mother = EvaluationFixtures.samplePatients.firstWhere(
        (patient) => patient.sex == 'Female' && patient.ageYears >= 10);
    return store.maternal.savePregnancy(
      PregnancyRecord(
        id: id,
        patientId: mother.id,
        registeredDate: DateTime(2026, 10, 13),
        lmpDate: '2026-03-01',
        eddDate: '2026-12-06',
        gravida: 2,
        parity: 1,
        abortions: 0,
      ),
    );
  }

  test('persists ANC only against its linked pregnancy and prevents duplicates',
      () async {
    final pregnancy = await saveSyntheticPregnancy();
    await expectLater(
      saveSyntheticPregnancy(id: 'preg-duplicate'),
      throwsA(isA<StateError>()),
    );

    final visit = AncVisit(
      id: 'anc-safe',
      patientId: pregnancy.patientId,
      pregnancyId: pregnancy.id,
      visitNumber: 1,
      visitDate: DateTime(2026, 10, 13),
      workerId: EvaluationFixtures.sampleWorker.id,
      gestationalAgeWeeks: 20,
      ironFolateGiven: false,
      llinGiven: false,
      diagnosis: 'Synthetic test diagnosis',
    );
    await store.maternal.recordAncVisit(visit);

    expect(
      (await store.maternal.getAncVisits(pregnancyId: pregnancy.id)).single.id,
      visit.id,
    );
    await expectLater(
      store.maternal.recordAncVisit(
        AncVisit(
          id: 'anc-safe-duplicate',
          patientId: pregnancy.patientId,
          pregnancyId: pregnancy.id,
          visitNumber: 1,
          visitDate: DateTime(2026, 10, 13),
          workerId: EvaluationFixtures.sampleWorker.id,
          gestationalAgeWeeks: 20,
          ironFolateGiven: false,
          llinGiven: false,
          diagnosis: 'Synthetic test diagnosis',
        ),
      ),
      throwsA(isA<StateError>()),
    );
  });

  test('persists authorised delivery and mother PNC with the same pregnancy',
      () async {
    final pregnancy = await saveSyntheticPregnancy();
    final delivery = DeliveryRecord(
      id: 'delivery-safe',
      patientId: pregnancy.patientId,
      pregnancyId: pregnancy.id,
      deliveryDate: DateTime(2026, 10, 13),
      deliveryTime: '10:30',
      workerId: EvaluationFixtures.sampleWorker.id,
      deliveryMode: 'Synthetic delivery mode',
      outcome: 'Synthetic outcome',
      babySex: 'Female',
      birthWeightKg: 3.0,
      apgarScore1Min: 7,
      apgarScore5Min: 9,
      perinealStatus: 'Synthetic observation',
      placentaDelivered: 'COMPLETE',
      bloodLossMl: 0,
      oxytocinGiven: false,
      diagnosis: 'Synthetic test diagnosis',
    );
    await store.maternal.recordDelivery(delivery);

    final pnc = PncVisit(
      id: 'pnc-safe',
      patientId: pregnancy.patientId,
      pregnancyId: pregnancy.id,
      target: 'MOTHER',
      timing: 'Synthetic contact',
      visitDate: DateTime(2026, 10, 13),
      workerId: EvaluationFixtures.sampleWorker.id,
      lochia: 'Synthetic observation',
      diagnosis: 'Synthetic test diagnosis',
    );
    await store.maternal.recordPncVisit(pnc);

    expect(
      (await store.maternal.getDeliveries(pregnancyId: pregnancy.id)).single.id,
      delivery.id,
    );
    expect(
      (await store.maternal.getPncVisits(pregnancyId: pregnancy.id)).single.id,
      pnc.id,
    );
  });

  test(
      'an active worker can record a facility delivery at CHPS when the legacy facility flag is off',
      () async {
    final currentFacility = await store.facility.getFacility();
    await store.facility.saveFacility(currentFacility!.copyWith(
      facilityType: 'CHPS_COMPOUND',
      capabilities: currentFacility.capabilities.copyWith(
        authorisedDelivery: false,
      ),
    ));
    final midwife = Worker(
      id: 'clinical-worker-no-legacy-flag',
      displayName: 'Synthetic CHPS Clinical Worker',
      username: 'clinical.worker.no.flag',
      pinHash: Worker.hashPin('123456'),
      permissions: const [WorkerPermission.maternalWrite],
      role: 'Community Health Officer',
    );
    await store.workers.saveWorker(midwife);
    await store.workers.setActiveWorker(midwife);
    final pregnancy = await saveSyntheticPregnancy(id: 'preg-midwife-access');

    final saved = await store.maternal.recordDelivery(DeliveryRecord(
      id: 'delivery-midwife-access',
      patientId: pregnancy.patientId,
      pregnancyId: pregnancy.id,
      deliveryDate: DateTime(2026, 10, 13),
      deliveryTime: '10:30',
      workerId: midwife.id,
      deliveryMode: 'Synthetic delivery mode',
      outcome: 'Synthetic outcome',
      babySex: 'Female',
      birthWeightKg: 3.0,
      apgarScore1Min: 7,
      apgarScore5Min: 9,
      perinealStatus: 'Synthetic observation',
      placentaDelivered: 'COMPLETE',
      bloodLossMl: 0,
      oxytocinGiven: false,
      diagnosis: 'Synthetic test diagnosis',
    ));

    expect(saved.id, 'delivery-midwife-access');
  });

  test(
      'enforces maternal access and rejects newborn PNC without identity linkage',
      () async {
    await store.workers.setActiveWorker(
      Worker(
        id: 'restricted',
        displayName: 'Restricted synthetic worker',
        username: 'restricted',
        pinHash: Worker.hashPin('000000'),
        permissions: const [WorkerPermission.patientRead],
      ),
    );
    await expectLater(saveSyntheticPregnancy(), throwsA(isA<StateError>()));

    await store.workers.setActiveWorker(EvaluationFixtures.sampleWorker);
    final pregnancy = await saveSyntheticPregnancy();
    await expectLater(
      store.maternal.recordPncVisit(
        PncVisit(
          id: 'pnc-child-blocked',
          patientId: pregnancy.patientId,
          pregnancyId: pregnancy.id,
          target: 'CHILD',
          timing: 'Synthetic contact',
          visitDate: DateTime(2026, 10, 13),
          workerId: EvaluationFixtures.sampleWorker.id,
          diagnosis: 'Synthetic test diagnosis',
        ),
      ),
      throwsA(isA<UnsupportedError>()),
    );
  });
}
