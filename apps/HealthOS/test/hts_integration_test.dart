import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_centre_app/src/presentation/screens/services_screen.dart';
import 'package:health_centre_app/src/config/starter_config.dart';
import 'package:health_centre_app/gs_healthos_hts.dart';
import 'package:health_centre_app/src/core/security/clinical_licence_access.dart';

void main() {
  group('Health Centre App HTS Module Integration Tests', () {
    testWidgets('ServicesScreen displays HTS module card and navigates to HtsWorkspaceScreen',
        (WidgetTester tester) async {
      await ClinicalLicenceAccess.instance.setGroupActive('healthos_hiv', true);
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: ServicesScreen(facility: evaluationFacility),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final htsTitle = find.text('HIV');
      expect(htsTitle, findsOneWidget);

      await tester.tap(htsTitle);
      await tester.pumpAndSettle();

      expect(find.byType(HtsWorkspaceScreen), findsOneWidget);
      expect(find.textContaining('Health Centre'), findsOneWidget);
    });

    for (final width in [320.0, 360.0, 375.0, 390.0]) {
      testWidgets('HTS workspace in Health Centre mode renders cleanly at ${width.toInt()}px',
          (WidgetTester tester) async {
        tester.view.physicalSize = Size(width, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(useMaterial3: true),
            home: HtsWorkspaceScreen(
              facilityId: evaluationFacility.id,
              facilityName: evaluationFacility.name,
              isHealthCentre: true,
              canInitiateArt: evaluationFacility.canInitiateArt,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('HIV'), findsOneWidget);
        expect(find.textContaining('Health Centre'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  });
}

