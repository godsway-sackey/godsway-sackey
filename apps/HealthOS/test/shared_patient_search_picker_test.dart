import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_centre_app/gs_healthos_ui.dart';

void main() {
  testWidgets('Search picker requires explicit selection and filters locally', (
    tester,
  ) async {
    String? selected;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HealthOsSearchPicker<String>(
            items: const ['Ama Mensah | 101/26 | 0241234567',
              'Kofi Darko | 102/26 | 0207654321'],
            selected: null,
            onSelected: (value) => selected = value,
            label: 'Search patient *',
            idOf: (s) => s,
            titleOf: (s) => s.split(' | ').first,
            subtitleOf: (s) => s.split(' | ')[1],
            searchTextOf: (s) => s,
          ),
        ),
      ),
    );
    expect(selected, isNull);
    await tester.tap(find.textContaining('Search by name').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '0241234567');
    await tester.pumpAndSettle();
    expect(find.text('Ama Mensah'), findsOneWidget);
    expect(find.text('Kofi Darko'), findsNothing);
    await tester.tap(find.text('Ama Mensah'));
    await tester.pumpAndSettle();
    expect(selected, 'Ama Mensah | 101/26 | 0241234567');
  });
}
