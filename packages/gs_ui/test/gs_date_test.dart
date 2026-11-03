import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gs_ui/gs_ui.dart';

void main() {
  test('DD-MM-YYYY is the only accepted user entry and leap dates are strict', () {
    expect(GsDate.format(DateTime(2026, 11, 3)), '03-11-2026');
    expect(GsDate.parse('29-02-2024'), DateTime(2024, 2, 29));
    expect(GsDate.parse('29-02-2025'), isNull);
    expect(GsDate.parse('2026-11-03'), isNull);
    expect(GsDate.parse('31-04-2026'), isNull);
    expect(GsDate.parse('00-01-2026'), isNull);
    expect(GsDate.parse('31-11-2026'), isNull);
    expect(GsDate.parse('3-11-2026'), isNull);
    expect(GsDate.parse('01/11/2026'), isNull);
  });

  test('age changes only after birthday and never uses an invented DOB', () {
    expect(GsDate.ageInYears(DateTime(1990, 11, 4),
        asOf: DateTime(2026, 11, 3)), 35);
    expect(GsDate.ageInYears(DateTime(1990, 11, 3),
        asOf: DateTime(2026, 11, 3)), 36);
    expect(GsDate.ageInYears(DateTime(2027, 1, 1),
        asOf: DateTime(2026, 11, 3)), isNull);
    expect(GsDate.ageInYears(DateTime(2026, 11, 3),
        asOf: DateTime(2026, 11, 3)), 0);
    expect(GsDate.ageInYears(DateTime(1906, 11, 3),
        asOf: DateTime(2026, 11, 3)), 120);
    expect(GsDate.ageInYears(DateTime(2000, 2, 29),
        asOf: DateTime(2026, 2, 28)), 25);
    expect(GsDate.ageInYears(DateTime(2000, 2, 29),
        asOf: DateTime(2026, 3, 1)), 26);
  });

  testWidgets('manual entry and calendar share DD-MM-YYYY format', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: Form(child: GsDateField(
        controller: controller,
        label: 'Date of birth',
        required: true,
        lastDate: DateTime(2026, 11, 3),
      ))),
    ));
    await tester.enterText(find.byType(TextFormField), '2026-11-03');
    expect(find.text('2026-11-03'), findsOneWidget);
    final state = tester.state<FormState>(find.byType(Form));
    expect(state.validate(), isFalse);
    await tester.enterText(find.byType(TextFormField), '03-11-2026');
    expect(state.validate(), isTrue);
    expect(find.byTooltip('Choose Date of birth from calendar'), findsOneWidget);
    await tester.tap(find.byTooltip('Choose Date of birth from calendar'));
    await tester.pumpAndSettle();
    expect(find.byType(DatePickerDialog), findsOneWidget);
    // DatePickerDialog is a dialog route, not a page with a back button.
    Navigator.of(tester.element(find.byType(DatePickerDialog))).pop();
    await tester.pumpAndSettle();
  });
}
