import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:health_centre_app/src/core/data/health_centre_local_store.dart';
import 'package:health_centre_app/src/core/data/local_storage_adapter.dart';
import 'package:health_centre_app/src/core/security/clinical_licence_access.dart';
import 'package:health_centre_app/src/core/domain/facility.dart';
import 'package:health_centre_app/src/core/domain/worker.dart';
import 'package:health_centre_app/src/features/patients/domain/patient.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('first-screen boot reads identities without eagerly parsing clinical records',
      () async {
    final policy = ClinicalLicenceAccess.instance;
    policy.configureForTesting(enforce: false);
    addTearDown(policy.resetForTesting);
    final store = HealthCentreLocalStore.instance;
    final keys = [
      'health_centre_app_facility',
      'health_centre_app_workers',
      'health_centre_app_active_worker',
      'health_centre_app_patients',
      'health_centre_app_operational_env',
    ];
    final previous = <String, String?>{};
    for (final key in keys) {
      previous[key] = await LocalStorageAdapter.getString(key);
    }
    addTearDown(() async {
      for (final key in keys) {
        final prior = previous[key];
        if (prior == null) {
          LocalStorageAdapter.removeItem(key);
        } else {
          await LocalStorageAdapter.setString(key, prior);
        }
      }
    });

    final facility = Facility(
      id: 'qa-fast-site',
      name: 'Synthetic Test Clinic',
      district: 'Synthetic District',
      community: 'Synthetic Community',
      createdAt: DateTime.utc(2026, 11, 4),
    );
    final worker = Worker(
      id: 'qa-fast-worker',
      displayName: 'Synthetic Tester',
      username: 'qa.tester',
      pinHash: Worker.hashPin('472619'),
      permissions: const [WorkerPermission.patientRead],
    );
    final records = List.generate(
      160,
      (i) => Patient(
        id: 'qa-fast-patient-$i',
        folderNumber: 'SYN-$i',
        fullName: 'Synthetic Patient $i',
        dateOfBirth: '1998-02-13',
        sex: 'Female',
        education: 'Primary',
        occupation: 'Trader',
        createdAt: DateTime.utc(2026, 11, 4),
        createdBy: 'qa-fast-worker',
      ).toJson(),
    );
    final rawClinicalData = jsonEncode(records);
    await LocalStorageAdapter.setString(
        'health_centre_app_facility', jsonEncode(facility.toJson()));
    await LocalStorageAdapter.setString(
        'health_centre_app_workers', jsonEncode([worker.toJson()]));
    await LocalStorageAdapter.setString(
        'health_centre_app_active_worker', worker.id);
    await LocalStorageAdapter.setString(
        'health_centre_app_patients', rawClinicalData);

    await store.initForLaunch();

    expect((await store.facility.getFacility())?.id, facility.id);
    expect((await store.workers.getWorkers()).single.username, worker.username);
    expect((await store.workers.getActiveWorker())?.id, worker.id);
    // The clinical payload exists on disk but is deliberately not decoded
    // before an authenticated worker opens the clinical workspace.
    expect(await store.patients.getPatients(), isEmpty);
    expect(
      await LocalStorageAdapter.getString('health_centre_app_patients'),
      rawClinicalData,
    );

    // A verified PIN unlock calls init(), which must restore everything.
    await store.init();
    final patients = await store.patients.getPatients();
    expect(patients, hasLength(160));
    expect(patients.last.id, 'qa-fast-patient-159');
    expect(
      await LocalStorageAdapter.getString('health_centre_app_patients'),
      rawClinicalData,
    );
  });
}
