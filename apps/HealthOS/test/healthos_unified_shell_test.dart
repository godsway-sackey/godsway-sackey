import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_centre_app/src/core/domain/facility.dart';
import 'package:health_centre_app/src/core/domain/worker.dart';
import 'package:health_centre_app/src/features/auth/presentation/healthos_pin_pad.dart';

void main() {
  testWidgets('HealthOS keypad operates locally and enforces six digits',
      (tester) async {
    final pin = TextEditingController();
    addTearDown(pin.dispose);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: HealthOsPinPad(controller: pin),
        ),
      ),
    ));
    for (final digit in ['1', '2', '3', '4', '5', '6']) {
      await tester.tap(find.byKey(Key('healthos_keypad_$digit')));
      await tester.pump();
    }
    expect(pin.text, '123456');
    await tester.tap(find.byKey(const Key('healthos_keypad_7')));
    expect(pin.text, '123456');
    await tester.tap(find.byKey(const Key('healthos_keypad_delete')));
    expect(pin.text, '12345');
  });

  test('Administrator needs role permission and matching access scope', () {
    final hash = Worker.hashPin('246810');
    final admin = Worker(
      id: 'admin', displayName: 'Admin', username: 'owner',
      pinHash: hash, role: 'Facility Administrator',
      permissions: WorkerPermission.values,
    );
    expect(admin.canAccessAdministration, isTrue);
    expect(admin.canAccessClinical, isTrue);
    final restricted = Worker(
      id: 'restricted', displayName: 'Restricted', username: 'restricted',
      pinHash: hash, role: 'Facility Administrator',
      permissions: WorkerPermission.values, accessScope: 'clinical_only',
    );
    expect(restricted.canAccessAdministration, isFalse);
    expect(restricted.canAccessClinical, isTrue);
    final nurse = Worker(
      id: 'nurse', displayName: 'Nurse', username: 'nurse',
      pinHash: hash, role: 'Staff Nurse',
      permissions: const [WorkerPermission.patientRead],
    );
    expect(nurse.canAccessAdministration, isFalse);
    expect(nurse.canAccessClinical, isTrue);
    final noClinical = Worker(
      id: 'admin-only', displayName: 'Admin only', username: 'adminonly',
      pinHash: hash, role: 'Facility Administrator',
      permissions: WorkerPermission.values, accessScope: 'admin_only',
    );
    expect(noClinical.canAccessAdministration, isTrue);
    expect(noClinical.canAccessClinical, isFalse);
  });

  test('Unrecognized stored entitlements never grant patient access', () {
    final worker = Worker.fromJson({
      'id': 'w-1', 'displayName': 'Test', 'username': 'test',
      'pinHash': Worker.hashPin('123456'), 'role': 'Staff Nurse',
      'permissions': ['future.unknown.permission'],
    });
    expect(worker.permissions, isEmpty);
    expect(worker.hasPermission(WorkerPermission.patientRead), isFalse);
    expect(() => WorkerPermission.fromValue('unknown'),
      throwsFormatException);
  });

  test('Facility editing retains ID, location, and clinical metadata', () {
    final initial = Facility(
      id: 'facility-one',
      name: 'Health Centre',
      district: 'Achiase',
      community: 'Achiase',
      createdAt: DateTime(2026, 11, 4),
    );
    final changed = initial.copyWith(
      community: 'South Achiase',
      locationDescription: 'Main clinic near market',
    );
    final decoded = Facility.fromJson(changed.toJson());
    expect(decoded.id, initial.id);
    expect(decoded.community, 'South Achiase');
    expect(decoded.locationDescription, 'Main clinic near market');
    expect(decoded.capabilities.toJson(), initial.capabilities.toJson());
    expect(decoded.createdAt, initial.createdAt);
  });
}
