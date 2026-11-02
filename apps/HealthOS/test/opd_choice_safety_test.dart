import 'package:flutter_test/flutter_test.dart';
import 'package:health_centre_app/src/features/opd/domain/encounter.dart';

void main() {
  test('new encounter clinical choices are not silently supplied', () {
    const tests = PointOfCareTests();
    expect(tests.malariaRdt, 'NOT_DONE');
    expect(tests.urineProtein, 'NOT_DONE');
    expect(
      Encounter.validate(
        chiefComplaint: 'Fever',
        assessment: 'Assessment recorded',
        diagnosis: 'Clinical diagnosis',
        treatment: 'Care plan recorded',
        outcome: '',
      ),
      contains('Encounter outcome must be recorded.'),
    );
    const prescription = PrescribedMedicine(
      medicineName: 'Test medicine',
      dosage: 'As prescribed',
    );
    expect(prescription.isDispensed, isFalse);
  });
}
