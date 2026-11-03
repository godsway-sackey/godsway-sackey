import 'package:flutter_test/flutter_test.dart';
import 'package:soos_emr/data/emr_store.dart';
import 'package:soos_emr/data/models.dart';
import 'package:soos_emr/data/standard_reports.dart';
import 'package:soos_emr/services/export_service.dart';

void main() {
  group('EmrStore Unit & Integration Tests', () {
    test('initializes with 22 starter registers and 9 summary templates', () {
      final store = EmrStore();
      expect(store.registers.length, 22);
      expect(store.standardReports.length, 9);
      expect(store.patients.length, greaterThanOrEqualTo(3));
      expect(store.entries.length, greaterThanOrEqualTo(3));
    });

    test('registers patient with an internal 13-character code', () {
      final store = EmrStore();
      final initialCount = store.patients.length;

      final p = store.registerPatient(
        fullName: 'Abena Mansa',
        sex: 'Female',
        dob: DateTime(1995, 5, 20),
        estimatedAge: 31,
        phone: '024 111 2233',
        community: 'Zone C - Asuoya',
        nextOfKinName: 'Kwesi Mansa',
        nextOfKinPhone: '024 999 8877',
        nhisNumber: '99887766',
        pregnancyStatus: 'Pregnant (ANC)',
      );

      expect(store.patients.length, initialCount + 1);
      expect(p.patientCode.length, 13);
      expect(p.patientCode.startsWith('DMZZ'), isTrue);

      final found = store.getPatientById(p.id);
      expect(found?.fullName, 'Abena Mansa');
      expect(found?.pregnancyStatus, 'Pregnant (ANC)');
    });

    test('soft-deletes patient while preserving historical records', () {
      final store = EmrStore();
      final p = store.patients.first;
      final initialActiveCount = store.patients.length;

      store.deletePatient(p.id);
      expect(store.patients.length, initialActiveCount - 1);
      expect(store.allPatients.firstWhere((x) => x.id == p.id).isDeleted, isTrue);
    });

    test('records encounter and computes descriptive report metrics', () {
      final store = EmrStore();
      final patient = store.patients.first;

      // Add a malaria encounter in OPD register
      store.addEntry(
        registerId: 'reg_opd_encounter',
        patientId: patient.id,
        values: {
          'visit_type': 'New Attendance',
          'temp': '38.5',
          'sys_bp': '120',
          'dia_bp': '80',
          'malaria_rdt': 'Positive',
          'primary_diagnosis': 'Uncomplicated Malaria',
          'act_given': 'true',
          'outcome': 'Treated & Discharged',
        },
      );

      // Verify OPD report
      final opdReport = store.standardReports.firstWhere((r) => r.id == 'rep_opd_malaria');
      final metrics = StandardReportsCatalog.computeMetrics(opdReport, store.entries);

      expect(metrics['Total Outpatient Attendance'], greaterThanOrEqualTo(1));
      expect(metrics['Malaria RDT Positive Cases'], greaterThanOrEqualTo(1));
      expect(metrics['Cases Treated with ACT'], greaterThanOrEqualTo(1));
    });

    test('enforces read-only permissions for Supervisor role', () {
      final store = EmrStore();
      store.switchRole(UserRole.supervisor);

      expect(store.isReadOnly, isTrue);

      expect(
        () => store.registerPatient(
          fullName: 'Test Blocked',
          sex: 'Male',
        ),
        throwsException,
      );

      expect(
        () => store.addEntry(
          registerId: 'reg_opd_encounter',
          values: {},
        ),
        throwsException,
      );
    });

    test('register schema editing is restricted to administrator role', () {
      final store = EmrStore();
      final definition = RegisterDef(
        id: 'reg_demo_custom',
        name: 'Custom Demo',
        programTag: 'General',
        patientLinked: false,
        fields: [],
      );
      expect(() => store.addRegister(definition), throwsException);
      store.switchRole(UserRole.admin);
      store.addRegister(definition);
      expect(store.getRegisterById('reg_demo_custom'), isNotNull);
    });

    test('exports analytical CSV line lists', () {
      final store = EmrStore();
      final mpiCsv = ExportService.exportMpiCsv(store.patients);
      expect(mpiCsv.contains('Patient ID'), isTrue);
      expect(mpiCsv.contains('Demo Patient One'), isTrue);

      final opdReg = store.getRegisterById('reg_opd_encounter')!;
      final entries = store.getEntriesForRegister('reg_opd_encounter');
      final pMap = {for (final p in store.allPatients) p.id: p};
      final regCsv = ExportService.exportRegisterLineList(opdReg, entries, pMap);
      expect(regCsv.contains('Axillary Temperature'), isTrue);
      expect(regCsv.contains('Entry ID'), isTrue);
    });

    test('offline sync payload exports and merges with UUID deduplication', () {
      final store = EmrStore();

      final payload = {
        'deviceId': 'TEST_DEVICE_02',
        'exportedAt': DateTime.now().toIso8601String(),
        'patients': [
          {
            'id': 'pat_peer_01',
            'patient_code': 'DMZZ269999KTC',
            'full_name': 'Kwame Tawiah',
            'sex': 'Male',
            'community': 'Zone D',
            'created_at': DateTime.now().toIso8601String(),
            'updated_at': DateTime.now().toIso8601String(),
          }
        ],
        'entries': [
          {
            'id': 'ent_peer_01',
            'register_id': 'reg_opd_encounter',
            'register_name': 'OPD Consulting Room Register',
            'program_tag': 'OPD',
            'patient_id': 'pat_peer_01',
            'timestamp': DateTime.now().toIso8601String(),
            'values': {'visit_type': 'New Attendance', 'temp': '37.1'},
          }
        ]
      };

      final mergeResult = store.mergeSyncPayload(payload);
      expect(mergeResult.patientsAdded, 1);
      expect(mergeResult.entriesAdded, 1);
      expect(store.getPatientById('pat_peer_01')?.fullName, 'Kwame Tawiah');
    });
  });
}

