import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_centre_app/gs_healthos_onboarding.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
      'Facility Administrator can access FacilityAdminWorkspace without restriction',
      (tester) async {
    final admin = StaffMember(
      id: 'staff-admin',
      name: 'Gee',
      username: 'admin',
      pin: '123456',
      professionalRole: 'Facility Administrator',
      permissions:
          StandardRoles.defaultPermissionsFor('Facility Administrator'),
      isInitialAdmin: true,
      isActive: true,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: FacilityAdminWorkspace(currentWorker: admin),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Access Restricted'), findsNothing);
    expect(find.text('Facility Administration & Governance'), findsOneWidget);
    expect(find.text('Facility Profile'), findsOneWidget);
    expect(find.text('Staff & Accounts'), findsOneWidget);
  });

  testWidgets('Non-admin staff without facility permissions is restricted',
      (tester) async {
    final nurse = const StaffMember(
      id: 'staff-nurse',
      name: 'Nurse Joyce',
      username: 'joyce',
      pin: '123456',
      professionalRole: 'Staff Nurse',
      permissions: {'patient.read', 'patient.write'},
      isInitialAdmin: false,
      isActive: true,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: FacilityAdminWorkspace(currentWorker: nurse),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Access Restricted'), findsOneWidget);
    expect(
      find.text(
          'Your account does not have permission to manage facility settings.'),
      findsOneWidget,
    );
    expect(find.text('Facility Profile'), findsNothing);
  });
}
