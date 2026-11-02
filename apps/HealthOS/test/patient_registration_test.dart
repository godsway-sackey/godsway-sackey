import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_centre_app/src/core/data/health_centre_local_store.dart';
import 'package:health_centre_app/src/features/patients/presentation/patient_register_screen.dart';
import 'package:health_centre_app/src/shared/widgets/occupation_search_field.dart';

void main() {
  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await HealthCentreLocalStore.instance.seedEvaluationData();
  });

  group('Ghana ISCO 2010 Offline Reference Service Tests', () {
    test('Loads bundled Ghana ISCO dataset and indexes offline', () async {
      final list = await GhanaIscoReferenceService.ensureInitialized();
      expect(list, isNotEmpty);
      expect(GhanaIscoReferenceService.isLoaded, isTrue);
      expect(GhanaIscoReferenceService.datasetVersion, '2010-08');

      // Find by code
      final entry = GhanaIscoReferenceService.findByCode('5211');
      expect(entry, isNotNull);
      expect(entry!.display, contains('salesperson'));

      // Search by keyword
      final farmers =
          GhanaIscoReferenceService.search(list, 'farmer', limit: 5);
      expect(farmers, isNotEmpty);

      // Search by code prefix
      final healthCodes =
          GhanaIscoReferenceService.search(list, '22', limit: 5);
      expect(healthCodes, isNotEmpty);
    });
  });

  group('Shared Patient Registration UI & Layout Tests', () {
    testWidgets(
        'Renders single-column registration form without stuck ISCO loading', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(useMaterial3: true),
          home: Scaffold(
            body: PatientRegisterScreen(
              onNavigate: (_) {},
              onRegistered: (_) {},
              onCancel: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Form Header & Single-column fields
      expect(find.text('New Patient Registration'), findsOneWidget);
      expect(find.text('Full Name (Given names + Surname) *'), findsOneWidget);
      expect(find.text('Date of Birth (DD-MM-YYYY) *'), findsOneWidget);
      expect(find.text('Biological Sex *'), findsOneWidget);

      // Occupation Selector is present and NEVER stuck on "Loading Ghana ISCO..."
      expect(find.text('Loading Ghana ISCO...'), findsNothing);
      expect(
        find.text('Primary Economic Occupation (Ghana ISCO 2010)'),
        findsOneWidget,
      );

      // NHIS conditional visibility
      // By default sponsor is NHIS, so NHIS Number field should be visible
      final nhisFinder = find.text('NHIS Membership Number (HIN) *');
      await tester.scrollUntilVisible(
        nhisFinder,
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(nhisFinder, findsOneWidget);
    });
  });
}
