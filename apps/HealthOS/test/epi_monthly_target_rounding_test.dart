import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_centre_app/src/features/child_health/domain/epi_management.dart';
import 'package:health_centre_app/src/features/child_health/presentation/epi_annual_target_form_screen.dart';

void main() {
  group('EPI Monthly Target Rounding Forward (Ceil) Tests', () {
    test('EpiAnnualTargetInputs rounds monthly targets forward to nearest whole integer', () {
      // Example 250 / 12 = 20.8333... should round forward to 21
      const inputs = EpiAnnualTargetInputs(
        totalPopulation: 1000,
        infants011AnnualTarget: 250,
        expectedPregnancy: 250,
        children1223AnnualTarget: 250,
      );

      expect(inputs.infants011MonthlyTarget, equals(21));
      expect(inputs.expectedPregnancyMonthlyTarget, equals(21));
      expect(inputs.children1223MonthlyTarget, equals(21));

      // Exact multiples of 12 should remain exact whole integers
      const exactInputs = EpiAnnualTargetInputs(
        infants011AnnualTarget: 120,
        expectedPregnancy: 120,
        children1223AnnualTarget: 120,
      );
      expect(exactInputs.infants011MonthlyTarget, equals(10));
      expect(exactInputs.expectedPregnancyMonthlyTarget, equals(10));
      expect(exactInputs.children1223MonthlyTarget, equals(10));

      // Any fractional excess (e.g. 121 / 12 = 10.0833) rounds forward to 11
      const fractionalInputs = EpiAnnualTargetInputs(
        infants011AnnualTarget: 121,
        expectedPregnancy: 121,
        children1223AnnualTarget: 121,
      );
      expect(fractionalInputs.infants011MonthlyTarget, equals(11));
      expect(fractionalInputs.expectedPregnancyMonthlyTarget, equals(11));
      expect(fractionalInputs.children1223MonthlyTarget, equals(11));

      // Planned Vaccination Sessions (Annual / 12)
      const sessionInputs = EpiAnnualTargetInputs(
        plannedFixedSessionsAnnual: 48,
        plannedOutreachSessionsAnnual: 24,
        plannedSchoolSessionsAnnual: 12,
      );
      expect(sessionInputs.plannedFixedSessionsMonthly, equals(4));
      expect(sessionInputs.plannedOutreachSessionsMonthly, equals(2));
      expect(sessionInputs.plannedSchoolSessionsMonthly, equals(1));
    });

    testWidgets('EpiAnnualTargetFormScreen auto-calculates and rounds monthly targets forward', (tester) async {
      tester.view.physicalSize = const Size(1200, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        const MaterialApp(
          home: EpiAnnualTargetFormScreen(
            targetYear: 2026,
            targetsCountForYear: 0,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Find the annual infants text field and enter 250
      final infantsNumberField = find.ancestor(
        of: find.text('B: Infants 0–11 Months (Annual)'),
        matching: find.byType(Column),
      ).first;
      final infantsTextField = find.descendant(
        of: infantsNumberField,
        matching: find.byType(TextFormField),
      );
      expect(infantsTextField, findsOneWidget);

      await tester.enterText(infantsTextField, '250');
      await tester.pumpAndSettle();

      // The monthly target field should display 21 (rounded forward from 20.8333)
      final monthlyNumberField = find.ancestor(
        of: find.text('C: Infants 0–11 Months (Monthly)'),
        matching: find.byType(Column),
      ).first;
      final monthlyTextFieldFinder = find.descendant(
        of: monthlyNumberField,
        matching: find.byType(TextFormField),
      );
      expect(monthlyTextFieldFinder, findsOneWidget);
      final TextFormField monthlyTextField = tester.widget(monthlyTextFieldFinder);
      expect(monthlyTextField.controller?.text, equals('21'));
    });
  });
}
