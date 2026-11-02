import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_centre_app/src/shared/widgets/vital_card.dart';
import 'package:health_centre_app/src/theme/gs_brand_theme.dart';

void main() {
  testWidgets('vital field is a labelled numeric input with its unit',
      (tester) async {
    double? recordedValue;

    await tester.pumpWidget(
      MaterialApp(
        theme: GsBrandTheme.godsway(),
        home: Scaffold(
          body: SizedBox(
            width: 360,
            child: VitalFieldInput(
              label: 'Temp',
              unit: '°C',
              value: null,
              onChanged: (value) => recordedValue = value,
            ),
          ),
        ),
      ),
    );

    expect(find.byType(TextFormField), findsOneWidget);
    expect(find.text('Temp'), findsOneWidget);
    expect(find.text('°C'), findsOneWidget);
    expect(find.byIcon(Icons.thermostat_outlined), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), '37.2');
    expect(recordedValue, 37.2);

    await tester.enterText(find.byType(TextFormField), '');
    expect(recordedValue, isNull);
  });
}
