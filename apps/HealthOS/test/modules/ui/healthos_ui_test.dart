import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_centre_app/gs_healthos_ui.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('HealthOS UI Primitives & Dual-Theme Tests', () {
    test(
      'HealthOSBrandExtension provides correct Godsway and CHPS Teal tokens',
      () {
        final godsway = HealthOSBrandExtension.godsway;
        expect(godsway.accent, const Color(0xFFF4511E));
        expect(godsway.primary, const Color(0xFF111827));
        expect(godsway.background, const Color(0xFFF9FAFB));

        final teal = HealthOSBrandExtension.chpsTeal;
        expect(teal.accent, const Color(0xFF0D9488));
        expect(teal.primary, const Color(0xFF27231D));
        expect(teal.background, const Color(0xFFF4F1EA));
      },
    );

    testWidgets(
      'HealthOSFormIntro renders with theme accent color in both themes',
      (tester) async {
        // Test Godsway
        await tester.pumpWidget(
          MaterialApp(
            theme: HealthOSTheme.godsway(),
            home: const Scaffold(
              body: HealthOSFormIntro(
                message: 'Patient Registration Form',
                icon: Icons.person_add,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Patient Registration Form'), findsOneWidget);
        expect(find.byIcon(Icons.person_add), findsOneWidget);

        final iconWidgetGodsway = tester.widget<Icon>(
          find.byIcon(Icons.person_add),
        );
        expect(iconWidgetGodsway.color, const Color(0xFFF4511E));

        // Test CHPS Teal
        await tester.pumpWidget(
          MaterialApp(
            theme: HealthOSTheme.chpsTeal(),
            home: const Scaffold(
              body: HealthOSFormIntro(
                message: 'Patient Registration Form',
                icon: Icons.person_add,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final iconWidgetTeal = tester.widget<Icon>(
          find.byIcon(Icons.person_add),
        );
        expect(iconWidgetTeal.color, const Color(0xFF0D9488));
      },
    );

    testWidgets(
      'HealthOSSectionHeader and HealthOSCard render without overflow',
      (tester) async {
        for (final width in [320.0, 360.0, 375.0, 768.0]) {
          tester.view.physicalSize = Size(width, 600);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(() => tester.view.resetPhysicalSize());

          await tester.pumpWidget(
            MaterialApp(
              theme: HealthOSTheme.chpsTeal(),
              home: const Scaffold(
                body: SingleChildScrollView(
                  child: Column(
                    children: [
                      HealthOSSectionHeader(
                        title: '1. DEMOGRAPHIC IDENTIFIERS',
                        subtitle: 'Ghana CHPS Standard MPI Registration',
                      ),
                      HealthOSCard(child: Text('Card Content')),
                    ],
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.text('1. DEMOGRAPHIC IDENTIFIERS'), findsOneWidget);
          expect(find.text('Card Content'), findsOneWidget);
        }
      },
    );

    testWidgets(
      'HealthOSFormActions handles primary, secondary and loading states',
      (tester) async {
        bool primaryTapped = false;
        bool secondaryTapped = false;

        await tester.pumpWidget(
          MaterialApp(
            theme: HealthOSTheme.godsway(),
            home: Scaffold(
              body: HealthOSFormActions(
                primaryLabel: 'Save Record',
                onPrimary: () => primaryTapped = true,
                secondaryLabel: 'Cancel',
                onSecondary: () => secondaryTapped = true,
                loading: false,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Save Record'), findsOneWidget);
        expect(find.text('Cancel'), findsOneWidget);

        await tester.tap(find.text('Save Record'));
        await tester.pumpAndSettle();
        expect(primaryTapped, isTrue);

        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        expect(secondaryTapped, isTrue);

        // Loading state
        await tester.pumpWidget(
          MaterialApp(
            theme: HealthOSTheme.godsway(),
            home: Scaffold(
              body: HealthOSFormActions(
                primaryLabel: 'Save Record',
                onPrimary: () {},
                loading: true,
              ),
            ),
          ),
        );
        await tester.pump();
        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        expect(find.text('Save Record'), findsNothing);
      },
    );

    testWidgets(
      'quick choice fields stay full-width without overflow on phones',
      (tester) async {
        tester.view.physicalSize = const Size(320, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          MaterialApp(
            theme: HealthOSTheme.chpsTeal(),
            home: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: HealthOSQuickChoiceGroup<String>(
                  label: 'Prior modern family planning use',
                  value: 'no',
                  options: const ['no', 'yes', 'unknown'],
                  optionLabel: (value) => value,
                  onChanged: (_) {},
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byType(FilledButton), findsOneWidget);
        expect(find.byType(OutlinedButton), findsNWidgets(2));
      },
    );

    testWidgets(
      'healthOSBrand fallback detects teal ColorScheme without orange bleed',
      (tester) async {
        // Create a MaterialApp using only ColorScheme with primary = 0xFF0D9488 (no HealthOSBrandExtension)
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(
              colorScheme: const ColorScheme.light(primary: Color(0xFF0D9488)),
            ),
            home: Builder(
              builder: (context) {
                final brand = context.healthOSBrand;
                expect(brand.accent, const Color(0xFF0D9488));
                return const SizedBox();
              },
            ),
          ),
        );
        await tester.pumpAndSettle();
      },
    );
  });
}
