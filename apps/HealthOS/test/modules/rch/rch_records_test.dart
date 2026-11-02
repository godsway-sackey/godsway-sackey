import 'package:flutter_test/flutter_test.dart';
import 'package:health_centre_app/gs_healthos_rch.dart';

RchRecord sample({
  required String id,
  required String kind,
  required String patientId,
  String? parentId,
  Map<String, dynamic> values = const {},
  String facilityId = 'health-centre-test',
  String occurredOn = '2026-10-09',
}) =>
    RchRecord(
      id: id,
      facilityId: facilityId,
      workerId: 'synthetic-midwife',
      kind: kind,
      patientId: patientId,
      parentId: parentId,
      occurredOn: occurredOn,
      recordedAt: '2026-10-09T12:00:00Z',
      values: values,
      sourceFormId: 'source-reference',
    );

void main() {
  test('ANC follow up requires matching pregnancy, patient and facility',
      () async {
    final repo = MemoryRchRecordRepository();
    final anc =
        sample(id: 'preg-1', kind: 'anc_registration', patientId: 'demo-1');
    final visit = sample(
        id: 'visit-1',
        kind: 'anc_visit',
        patientId: 'demo-1',
        parentId: 'preg-1',
        values: {'visitNo': 2});
    await repo.append(anc);
    final existing = await repo.list(facilityId: 'health-centre-test');
    RchRecordValidator.validateLink(visit, existing);
    await repo.append(visit);
    expect((await repo.list(facilityId: 'health-centre-test')).length, 2);
    final wrong = sample(
        id: 'visit-2',
        kind: 'anc_visit',
        patientId: 'demo-2',
        parentId: 'preg-1',
        values: {'visitNo': 3});
    expect(() => RchRecordValidator.validateLink(wrong, existing),
        throwsFormatException);
  });

  test('prevents duplicate ANC follow-up number per pregnancy', () {
    final existing = [
      sample(id: 'preg-1', kind: 'anc_registration', patientId: 'demo-1'),
      sample(
          id: 'visit-1',
          kind: 'anc_visit',
          patientId: 'demo-1',
          parentId: 'preg-1',
          values: {'visitNo': 2}),
    ];
    expect(
        () => RchRecordValidator.validateLink(
            sample(
                id: 'visit-2',
                kind: 'anc_visit',
                patientId: 'demo-1',
                parentId: 'preg-1',
                values: {'visitNo': 2}),
            existing),
        throwsFormatException);
  });

  test('FP contacts require a client registration and a single status', () {
    final client =
        sample(id: 'fp-1', kind: 'fp_registration', patientId: 'demo-1');
    final visit = sample(
        id: 'fpvisit-1',
        kind: 'fp_contact',
        patientId: 'demo-1',
        parentId: 'fp-1',
        values: {'status': 'counsellingOnly'});
    RchRecordValidator.validateLink(visit, [client]);
    expect(
        () => RchRecordValidator.validateLink(
            sample(
                id: 'fpvisit-2',
                kind: 'fp_contact',
                patientId: 'demo-1',
                parentId: 'fp-1',
                values: {'status': 'invented'}),
            [client]),
        throwsFormatException);
  });

  test('record JSON round trip preserves original source field values', () {
    final event = sample(
        id: 'fp-1',
        kind: 'fp_contact',
        patientId: 'demo-1',
        values: {
          'commoditiesGiven.microgynon': 2,
          'maleInvolvement': false,
          'status': 'visit'
        });
    final round = decodeRchRecords(encodeRchRecords([event]));
    expect(round.single.values, event.values);
    expect(round.single.sourceFormId, 'source-reference');
  });

  test('facility scoped repository isolates records', () async {
    final repo = MemoryRchRecordRepository();
    await repo
        .append(sample(id: 'a', kind: 'anc_registration', patientId: 'p1'));
    await repo.append(sample(
        id: 'b',
        kind: 'anc_registration',
        patientId: 'p2',
        facilityId: 'facility-other'));
    expect((await repo.list(facilityId: 'health-centre-test')).length, 1);
    expect((await repo.list(facilityId: 'facility-other')).length, 1);
  });

  group('maternal continuity workflow', () {
    final pregnancy = sample(
      id: 'anc-1',
      kind: 'anc_registration',
      patientId: 'mother-1',
      parentId: 'preg-1',
      occurredOn: '2026-10-01',
    );
    final delivery = sample(
      id: 'delivery-1',
      kind: 'maternal_delivery_event',
      patientId: 'mother-1',
      parentId: 'preg-1',
      occurredOn: '2026-10-10',
      values: {
        'status': 'completed',
        'newborns': [
          {'birthEventId': 'birth-1'},
        ],
      },
    );

    test('requires an existing pregnancy before delivery and PNC', () {
      expect(
        () => RchRecordValidator.validateLink(delivery, const []),
        throwsFormatException,
      );
      final pnc = sample(
        id: 'pnc-1',
        kind: 'maternal_pnc_visit',
        patientId: 'mother-1',
        parentId: 'preg-1',
        occurredOn: '2026-10-11',
        values: {'visitNumber': 1, 'postpartumDaysAtVisit': 1},
      );
      expect(
        () => RchRecordValidator.validateLink(pnc, [pregnancy]),
        throwsFormatException,
      );
    });

    test('requires sequential, date-consistent PNC visits after delivery', () {
      final pnc1 = sample(
        id: 'pnc-1',
        kind: 'maternal_pnc_visit',
        patientId: 'mother-1',
        parentId: 'preg-1',
        occurredOn: '2026-10-11',
        values: {
          'visitNumber': 1,
          'deliveryEventId': 'delivery-1',
          'deliveryDate': '2026-10-10',
          'postpartumDaysAtVisit': 1,
        },
      );
      expect(
        () => RchRecordValidator.validateLink(pnc1, [pregnancy, delivery]),
        returnsNormally,
      );
      final outOfSequence = sample(
        id: 'pnc-3',
        kind: 'maternal_pnc_visit',
        patientId: 'mother-1',
        parentId: 'preg-1',
        occurredOn: '2026-10-13',
        values: {'visitNumber': 3, 'postpartumDaysAtVisit': 3},
      );
      expect(
        () => RchRecordValidator.validateLink(
            outOfSequence, [pregnancy, delivery, pnc1]),
        throwsFormatException,
      );
      final incorrectDays = sample(
        id: 'pnc-2',
        kind: 'maternal_pnc_visit',
        patientId: 'mother-1',
        parentId: 'preg-1',
        occurredOn: '2026-10-12',
        values: {'visitNumber': 2, 'postpartumDaysAtVisit': 1},
      );
      expect(
        () => RchRecordValidator.validateLink(
            incorrectDays, [pregnancy, delivery, pnc1]),
        throwsFormatException,
      );
    });

    test('links newborn follow-up to its actual delivery outcome', () {
      final check = sample(
        id: 'newborn-check-1',
        kind: 'newborn_followup_event',
        patientId: 'newborn-1',
        parentId: 'preg-1',
        occurredOn: '2026-10-17',
        values: {'motherPatientId': 'mother-1', 'birthEventId': 'birth-1'},
      );
      expect(
        () => RchRecordValidator.validateLink(check, [pregnancy, delivery]),
        returnsNormally,
      );
      final wrongBirth = sample(
        id: 'newborn-check-2',
        kind: 'newborn_followup_event',
        patientId: 'newborn-2',
        parentId: 'preg-1',
        occurredOn: '2026-10-17',
        values: {
          'motherPatientId': 'mother-1',
          'birthEventId': 'invented-birth'
        },
      );
      expect(
        () =>
            RchRecordValidator.validateLink(wrongBirth, [pregnancy, delivery]),
        throwsFormatException,
      );
    });

    test('memory repository applies the same cross-event guard', () async {
      final repo = MemoryRchRecordRepository();
      await repo.append(pregnancy);
      await repo.append(delivery);
      await expectLater(
        repo.append(sample(
          id: 'duplicate-delivery',
          kind: 'maternal_delivery_event',
          patientId: 'mother-1',
          parentId: 'preg-1',
          occurredOn: '2026-10-10',
          values: {
            'status': 'completed',
            'newborns': [
              {'birthEventId': 'birth-2'},
            ],
          },
        )),
        throwsFormatException,
      );
    });
  });
}
