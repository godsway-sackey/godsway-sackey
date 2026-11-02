import 'package:flutter_test/flutter_test.dart';
import 'package:health_centre_app/src/core/data/health_centre_local_store.dart';
import 'package:health_centre_app/src/core/data/local_storage_adapter.dart';
import 'package:health_centre_app/src/core/domain/facility.dart';
import 'package:health_centre_app/src/features/patients/domain/patient.dart';
import 'package:health_centre_app/src/features/exchange/domain/myhealth_exchange_service.dart';
import 'package:health_centre_app/src/features/opd/domain/encounter.dart';

void main() {
  setUp(() async {
    await LocalStorageAdapter.clear();
    await HealthCentreLocalStore.instance.init();
  });

  group('myHealth ↔ HealthOS Bidirectional Exchange Tests', () {
    test('Importing myHealth patient payload registers patient with 13-char MPI and queues appointment', () async {
      const myHealthPayload = '''
{
  "contract": "myhealth-share-token/v1",
  "patient": {
    "fullName": "Abena Serwaa Mensah",
    "dateOfBirth": "1994-06-18",
    "gender": "Female",
    "phone": "0244123456",
    "community": "East Legon, Accra",
    "nhisNumber": "88419204",
    "ghanaCard": "GHA-719284019-2",
    "bloodGroup": "O+",
    "allergies": "Penicillin",
    "mpiId": "GH26ACCM94001"
  },
  "purpose": "Routine Antenatal & Fever check"
}
''';

      final result = await MyHealthExchangeService.instance.importPatientPayload(
        myHealthPayload,
        workerId: 'nurse.mensah',
      );

      expect(result.patient.fullName, 'Abena Serwaa Mensah');
      expect(result.patient.sex, 'Female');
      expect(result.patient.mpiId, 'GH26ACCM94001');
      expect(result.patient.nhisNumber, '88419204');
      expect(result.patient.bloodGroup, 'O+');
      expect(result.patient.allergies, 'Penicillin');
      expect(result.isNewPatient, isTrue);
      expect(result.appointmentQueuedId, isNotNull);

      // Verify patient was persisted in HealthOS store
      final loadedPatients = await HealthCentreLocalStore.instance.patients.getPatients();
      expect(loadedPatients.length, 1);
      expect(loadedPatients.first.fullName, 'Abena Serwaa Mensah');

      // Verify appointment was queued
      final loadedAppointments = await HealthCentreLocalStore.instance.appointments.getAppointments();
      expect(loadedAppointments.length, 1);
      expect(loadedAppointments.first.patientName, 'Abena Serwaa Mensah');
      expect(loadedAppointments.first.service, 'OPD Triage');
    });

    test('Exporting HealthOS encounter creates compliant myHealth continuity bundle', () {
      final now = DateTime.utc(2026, 11, 1, 10, 30);
      final facility = Facility(
        id: 'fac-acc-01',
        name: 'St. Raphael Specialist Hospital',
        district: 'Ayawaso West',
        region: 'Greater Accra',
        community: 'East Legon',
        createdAt: now,
      );

      final encounter = Encounter(
        id: 'enc-001',
        patientId: 'pat-001',
        startedAt: now,
        completedAt: now.add(const Duration(minutes: 25)),
        workerId: 'dr.boateng',
        chiefComplaint: 'Headache and fever for 2 days',
        observations: const Observations(
          temperatureC: 38.4,
          pulseBpm: 88,
          systolic: 120,
          diastolic: 80,
          weightKg: 64.5,
          heightCm: 165.0,
        ),
        assessment: 'Uncomplicated malaria with mild pyrexia',
        provisionalDiagnosis: 'Uncomplicated Malaria',
        diagnosis: 'B54 Uncomplicated Malaria',
        caseClassification: 'NEW',
        treatment: 'Coartem stat',
        pointOfCare: const PointOfCareTests(malariaRdt: 'POSITIVE'),
        prescribedMedicines: const [
          PrescribedMedicine(
            medicineName: 'Artemether-Lumefantrine 20/120mg',
            dosage: '4 tabs stat, then 4 tabs at 8h, then bd x 2 days',
            quantity: 24,
          ),
          PrescribedMedicine(
            medicineName: 'Paracetamol 500mg',
            dosage: '2 tabs tds x 3 days',
            quantity: 18,
          ),
        ],
        investigations: const [
          InvestigationResult(investigation: 'Malaria RDT', status: 'RESULTED', result: 'POSITIVE'),
        ],
        outcome: 'COMPLETED',
        isDraft: false,
      );

      // Create a dummy patient
      final p = Patient(
        id: 'pat-001',
        folderNumber: 'OPD-2026-0042',
        fullName: 'Kwame Asante',
        dateOfBirth: '1988-03-12',
        sex: 'Male',
        maritalStatus: 'Married',
        education: 'Tertiary',
        occupation: 'Teacher',
        mpiId: 'GH26ACCM88042',
        bloodGroup: 'B+',
        createdAt: now,
        createdBy: 'dr.boateng',
      );

      final bundle = MyHealthExchangeService.instance.createMyHealthExportBundle(
        facility: facility,
        patient: p,
        encounter: encounter,
        clinicianName: 'Dr. Emmanuel Boateng',
        nextAppointmentDate: now.add(const Duration(days: 7)),
        instructions: 'Complete the full course of Coartem. Rest and drink plenty of fluids.',
      );

      expect(bundle['contract'], 'myhealth-share-token/v1');
      expect(bundle['facility']['name'], 'St. Raphael Specialist Hospital');
      expect(bundle['patient']['fullName'], 'Kwame Asante');
      expect(bundle['patient']['mpiId'], 'GH26ACCM88042');

      final visit = bundle['visit_summary'] as Map<String, dynamic>;
      expect(visit['clinician'], 'Dr. Emmanuel Boateng');
      expect(visit['primary_diagnosis'], 'Uncomplicated Malaria');
      expect(visit['triage_vitals']['temperature'], 38.4);
      expect(visit['triage_vitals']['systolicBp'], 120);
      expect(visit['triage_vitals']['diastolicBp'], 80);
      expect((visit['prescriptions'] as List).length, 2);
      expect(visit['next_appointment'], '2026-11-08');
    });
  });
}
