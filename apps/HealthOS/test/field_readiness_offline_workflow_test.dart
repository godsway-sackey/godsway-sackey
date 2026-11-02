import 'package:flutter_test/flutter_test.dart';
import 'package:health_centre_app/src/core/data/evaluation_fixtures.dart';
import 'package:health_centre_app/src/core/data/health_centre_local_store.dart';
import 'package:health_centre_app/src/features/opd/domain/encounter.dart';
import 'package:health_centre_app/src/features/patients/domain/patient.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('offline patient creation survives reload and appears in OPD report',
      () async {
    final store = HealthCentreLocalStore.instance;
    await store.clearAll();
    await store.facility.saveFacility(EvaluationFixtures.sampleFacility);
    await store.workers.saveWorker(EvaluationFixtures.sampleWorker);
    await store.workers.setActiveWorker(EvaluationFixtures.sampleWorker);

    final patient = Patient(
      id: 'synthetic-field-patient-1',
      folderNumber: 'FIELD/001/26',
      fullName: 'Synthetic Field Client',
      dateOfBirth: '1992-05-18',
      sex: 'Female',
      maritalStatus: 'Married',
      education: 'JHS / Middle School',
      occupation: 'Farmer',
      occupationCode: 'ISCO-6111-GH',
      community: 'Synthetic Village',
      sponsorType: 'NHIS',
      nhisNumber: 'SYNTH-NHIS-001',
      createdAt: DateTime(2026, 10, 29),
      createdBy: EvaluationFixtures.sampleWorker.id,
    );
    await store.patients.registerPatient(patient);
    await store.encounters.saveEncounter(
      Encounter(
        id: 'synthetic-field-encounter-1',
        patientId: patient.id,
        startedAt: DateTime(2026, 10, 29, 9),
        completedAt: DateTime(2026, 10, 29, 9, 20),
        workerId: EvaluationFixtures.sampleWorker.id,
        chiefComplaint: 'Fever and chills',
        assessment: 'Uncomplicated malaria',
        diagnosis: 'Uncomplicated Malaria',
        icd10Code: 'B54',
        treatment: 'Artemether-Lumefantrine',
      ),
    );

    await store.reload();
    final reopened = await store.patients.getPatients();
    expect(reopened.any((item) => item.id == patient.id), isTrue);

    final report = await store.reports.generateOpdReport(
      '2026-10',
      EvaluationFixtures.sampleWorker.id,
    );
    final attendance = report.fields
        .firstWhere((field) => field.key == 'OPD_TOTAL_ATTENDANCE')
        .value;
    expect(attendance, 1);
  });
}
