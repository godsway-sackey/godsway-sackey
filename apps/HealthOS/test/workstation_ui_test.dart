import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_centre_app/src/shared/widgets/workstation_ui.dart';
import 'package:health_centre_app/src/theme/gs_brand.dart';
import 'package:health_centre_app/src/theme/gs_brand_theme.dart';

void main() {
  testWidgets('grouped workstation rows keep counts and navigation actionable',
      (tester) async {
    var opened = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: GsBrandTheme.forMode(GSBrandMode.godsway),
        home: Scaffold(
          body: WorkstationGroup(
            children: [
              WorkstationRow(
                key: const Key('workstation_patients'),
                icon: Icons.people_outline,
                title: 'Registered Patients',
                value: '12',
                onTap: () => opened = true,
              ),
              const WorkstationRow(
                icon: Icons.settings_outlined,
                title: 'System Settings',
                subtitle: 'Manage authorised users',
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('Registered Patients'), findsOneWidget);
    expect(find.text('12'), findsOneWidget);
    expect(find.text('Manage authorised users'), findsOneWidget);
    await tester.tap(find.byKey(const Key('workstation_patients')));
    expect(opened, isTrue);
    expect(tester.takeException(), isNull);
  });

  for (final mode in [GSBrandMode.godsway, GSBrandMode.sackey]) {
    testWidgets('circular quick actions respond in ${mode.name} palette',
        (tester) async {
      tester.view.physicalSize = const Size(320, 740);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      var tapped = '';
      await tester.pumpWidget(
        MaterialApp(
          theme: GsBrandTheme.forMode(mode),
          home: Scaffold(
            body: Center(
              child: WorkstationQuickActions(
                actions: [
                  WorkstationShortcut(
                    key: const Key('quick_patients'),
                    icon: Icons.people_outline,
                    label: 'Patients',
                    onTap: () => tapped = 'patients',
                  ),
                  WorkstationShortcut(
                    key: const Key('quick_reports'),
                    icon: Icons.bar_chart_outlined,
                    label: 'Reports',
                    onTap: () => tapped = 'reports',
                  ),
                  WorkstationShortcut(
                    key: const Key('quick_settings'),
                    icon: Icons.settings_outlined,
                    label: 'Settings',
                    onTap: () => tapped = 'settings',
                  ),
                  WorkstationShortcut(
                    key: const Key('quick_services'),
                    icon: Icons.medical_services_outlined,
                    label: 'Services',
                    onTap: () => tapped = 'services',
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Patients'), findsOneWidget);
      await tester.tap(find.byKey(const Key('quick_reports')));
      expect(tapped, 'reports');
      expect(tester.takeException(), isNull);
    });
  }
}
