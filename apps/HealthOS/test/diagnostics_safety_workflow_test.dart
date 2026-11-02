import 'package:flutter_test/flutter_test.dart';
import 'package:health_centre_app/src/core/data/evaluation_fixtures.dart';
import 'package:health_centre_app/src/core/data/health_centre_local_store.dart';
import 'package:health_centre_app/src/core/domain/worker.dart';
import 'package:health_centre_app/src/features/diagnostics/domain/diagnostics.dart';

void main() {
  final store = HealthCentreLocalStore.instance;

  setUp(() async {
    await store.seedEvaluationData();
  });

  Future<DiagnosticOrder> linkedOrder({String id = 'diag-safety-1'}) async {
    final patient = EvaluationFixtures.samplePatients.first;
    final encounter =
        (await store.encounters.getEncounters(patientId: patient.id)).first;
    return DiagnosticOrder(
      id: id,
      encounterId: encounter.id,
      patientId: patient.id,
      patientName: patient.fullName,
      patientFolderNumber: patient.folderNumber,
      patientAge: patient.ageYears,
      patientGender: patient.sex,
      tests: [hcLabTestCatalog.first],
      orderedBy: EvaluationFixtures.sampleWorker.displayName,
      orderedAt: DateTime(2026, 10, 13, 9),
      clinicalIndication: 'Synthetic test indication',
    );
  }

  test('requires a saved encounter belonging to the selected patient',
      () async {
    final patient = EvaluationFixtures.samplePatients.first;
    final order = DiagnosticOrder(
      id: 'diag-unlinked',
      patientId: patient.id,
      patientName: patient.fullName,
      patientFolderNumber: patient.folderNumber,
      patientAge: patient.ageYears,
      patientGender: patient.sex,
      tests: [hcLabTestCatalog.first],
      orderedBy: EvaluationFixtures.sampleWorker.displayName,
      orderedAt: DateTime(2026, 10, 13, 9),
    );

    await expectLater(
      store.diagnostics.saveOrder(order),
      throwsA(isA<FormatException>()),
    );
  });

  test('requires an explicit result, then a separate verification', () async {
    final order = await linkedOrder();
    await store.diagnostics.saveOrder(order);
    await store.diagnostics.updateOrderStatus(
      order.id,
      LabOrderStatus.sampleCollected,
      accessionNumber: 'SYN-ACC-001',
      collectedAt: DateTime(2026, 10, 13, 9, 5),
    );

    final blank = DiagnosticResult(
      id: 'result-blank',
      orderId: order.id,
      encounterId: order.encounterId,
      patientId: order.patientId,
      patientName: order.patientName,
      patientFolderNumber: order.patientFolderNumber,
      technicianName: EvaluationFixtures.sampleWorker.displayName,
      processedAt: DateTime(2026, 10, 13, 9, 10),
      items: [
        LabResultItem(
          testCode: hcLabTestCatalog.first.code,
          testName: hcLabTestCatalog.first.shortLabel,
          loincCode: hcLabTestCatalog.first.code,
          resultValue: '',
          refRange: hcLabTestCatalog.first.refRange,
        ),
      ],
    );
    await expectLater(
      store.diagnostics.saveResult(blank),
      throwsA(isA<FormatException>()),
    );

    final result = DiagnosticResult(
      id: 'result-complete',
      orderId: order.id,
      encounterId: order.encounterId,
      patientId: order.patientId,
      patientName: order.patientName,
      patientFolderNumber: order.patientFolderNumber,
      technicianName: EvaluationFixtures.sampleWorker.displayName,
      processedAt: DateTime(2026, 10, 13, 9, 10),
      items: [
        LabResultItem(
          testCode: hcLabTestCatalog.first.code,
          testName: hcLabTestCatalog.first.shortLabel,
          loincCode: hcLabTestCatalog.first.code,
          resultValue: 'Synthetic observed result',
          refRange: hcLabTestCatalog.first.refRange,
        ),
      ],
    );

    await store.diagnostics.saveResult(result);
    expect((await store.diagnostics.getOrderById(order.id))!.status,
        LabOrderStatus.completed);

    final verified = await store.diagnostics
        .verifyResult(result.id, EvaluationFixtures.sampleWorker.displayName);
    expect(verified.isVerified, isTrue);
    expect((await store.diagnostics.getOrderById(order.id))!.status,
        LabOrderStatus.verified);
  });

  test('enforces facility capability and active-worker diagnostic permission',
      () async {
    final order = await linkedOrder(id: 'diag-authorisation');
    await store.workers.setActiveWorker(
      Worker(
        id: 'restricted',
        displayName: 'Restricted synthetic worker',
        username: 'restricted',
        pinHash: Worker.hashPin('000000'),
        permissions: const [WorkerPermission.patientRead],
      ),
    );
    await expectLater(
      store.diagnostics.saveOrder(order),
      throwsA(isA<StateError>()),
    );

    await store.workers.setActiveWorker(EvaluationFixtures.sampleWorker);
    final facility = await store.facility.getFacility();
    await store.facility.saveFacility(
      facility!.copyWith(
        capabilities: facility.capabilities.copyWith(diagnostics: false),
      ),
    );
    await expectLater(
      store.diagnostics.saveOrder(order),
      throwsA(isA<StateError>()),
    );
  });
}
