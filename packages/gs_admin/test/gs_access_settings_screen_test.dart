import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gs_admin/gs_admin.dart';

void main() {
  testWidgets('shared settings exposes profile, users and sign out',
      (tester) async {
    var profile = 0;
    var users = 0;
    var signOut = 0;

    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0D9488)),
      ),
      home: GsAccessSettingsScreen(
        appName: 'HealthOS',
        displayName: 'Facility Administrator',
        roleName: 'Administrator',
        userCount: 2,
        onOpenProfile: () => profile++,
        onOpenUserManagement: () => users++,
        onSignOut: () => signOut++,
      ),
    ));

    expect(find.text('Settings & Administration'), findsOneWidget);
    expect(find.text('2 local accounts'), findsOneWidget);
    await tester.tap(find.byKey(const Key('gs_access_profile_tile')));
    await tester.tap(find.byKey(const Key('gs_access_users_tile')));
    await tester.tap(find.byKey(const Key('gs_access_sign_out')));
    expect(profile, 1);
    expect(users, 1);
    expect(signOut, 1);
  });

  testWidgets('non-admin settings omit user management', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: GsAccessSettingsScreen(
        appName: 'HealthOS',
        displayName: 'Staff Member',
        roleName: 'Nurse',
        onOpenProfile: () {},
        onSignOut: () {},
      ),
    ));
    expect(find.byKey(const Key('gs_access_profile_tile')), findsOneWidget);
    expect(find.byKey(const Key('gs_access_users_tile')), findsNothing);
  });
}
