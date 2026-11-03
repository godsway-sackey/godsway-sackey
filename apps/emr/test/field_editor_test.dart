import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:soos_emr/data/models.dart';
import 'package:soos_emr/screens/add_field_page.dart';
import 'package:soos_emr/services/field_key_service.dart';
import 'package:soos_emr/services/xlsform_field_types.dart';
import 'package:soos_emr/services/xlsform_service.dart';

void main() {
  test('generated field keys are valid, unique and stable for labels', () {
    expect(FieldKeyService.create('Device type'), 'device_type');
    expect(
      FieldKeyService.create('Device type', existingKeys: ['device_type']),
      'device_type_2',
    );
    expect(
      FieldKeyService.create('Device type',
          existingKeys: ['device_type', 'device_type_2']),
      'device_type_3',
    );
    expect(FieldKeyService.create('123 RPM'), 'field_123_rpm');
    expect(FieldKeyService.create('😃', fallbackOrder: 4), 'field_5');
    expect(FieldKeyService.create('Size (cm²)'), 'size_cm');
  });

  test('catalog preserves XLSForm types without coercing advanced fields to text', () {
    final tokens = {
      'text': FieldType.text,
      'integer': FieldType.integer,
      'decimal': FieldType.decimal,
      'range': FieldType.range,
      'select_one options': FieldType.select,
      'select_multiple choices': FieldType.selectMultiple,
      'rank ranks': FieldType.rank,
      'note': FieldType.note,
      'geopoint': FieldType.geopoint,
      'geotrace': FieldType.geotrace,
      'geoshape': FieldType.geoshape,
      'date': FieldType.date,
      'time': FieldType.time,
      'dateTime': FieldType.dateTime,
      'image': FieldType.image,
      'audio': FieldType.audio,
      'background-audio': FieldType.backgroundAudio,
      'video': FieldType.video,
      'file': FieldType.file,
      'barcode': FieldType.barcode,
      'calculate': FieldType.calculate,
      'acknowledge': FieldType.acknowledge,
      'hidden': FieldType.hidden,
      'xml-external files.xml': FieldType.xmlExternal,
      'select_one_from_file facilities.csv': FieldType.selectOneFromFile,
      'select_multiple_from_file facilities.csv': FieldType.selectMultipleFromFile,
      'begin_group': FieldType.beginGroup,
      'end_group': FieldType.endGroup,
      'begin_repeat': FieldType.beginRepeat,
      'end_repeat': FieldType.endRepeat,
      'start': FieldType.start,
      'end': FieldType.end,
      'today': FieldType.today,
      'deviceid': FieldType.deviceId,
      'username': FieldType.username,
      'email': FieldType.email,
      'phonenumber': FieldType.phoneNumber,
      'audit': FieldType.audit,
      'percentage': FieldType.percentage,
      'osm': FieldType.osm,
    };
    for (final entry in tokens.entries) {
      expect(XlsFormFieldType.parse(entry.key), entry.value, reason: entry.key);
    }
    expect(FieldType.geopoint.entrySupported, isFalse);
    expect(FieldType.selectMultiple.entrySupported, isTrue);
    expect(XlsFormFieldType.parse('vendor_new_type'), FieldType.customXlsForm);
  });

  test('import and export retain choice and advanced type declarations', () {
    const survey = 'type,name,label,required,choices\n'
        'select_multiple methods,method,Methods,yes,"Tablet, Phone, Paper"\n'
        'select_one_from_file facilities.csv,facility,Facility,no,\n'
        'geopoint,site_gps,Site GPS,no,\n'
        'vendor_new_type,custom,Custom field,no,\n';
    final reg = XlsFormService.importFromCsv(survey);
    expect(reg.fields.length, 4);
    expect(reg.fields[0].type, FieldType.selectMultiple);
    expect(reg.fields[0].options, ['Tablet', 'Phone', 'Paper']);
    expect(reg.fields[1].type, FieldType.selectOneFromFile);
    expect(reg.fields[1].typeArgument, 'facilities.csv');
    expect(reg.fields[2].type, FieldType.geopoint);
    expect(reg.fields[3].type, FieldType.customXlsForm);
    expect(reg.fields[3].typeArgument, 'vendor_new_type');

    final exported = XlsFormService.exportToCsv(reg);
    expect(exported.contains('select_multiple methods'), isTrue);
    expect(exported.contains('select_one_from_file facilities.csv'), isTrue);
    expect(exported.contains('vendor_new_type'), isTrue);
    final choices = XlsFormService.exportChoicesToCsv(reg);
    expect(choices.contains('methods,tablet,Tablet'), isTrue);

    final importedAgain = XlsFormService.importFromCsv(exported);
    expect(importedAgain.fields[0].options, ['Tablet', 'Phone', 'Paper']);
    expect(importedAgain.fields[3].typeArgument, 'vendor_new_type');
  });

  testWidgets('field editor hides internal key and parses comma options',
      (tester) async {
    RegisterField? created;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Builder(builder: (context) => TextButton(
          onPressed: () async {
            created = await Navigator.of(context).push<RegisterField>(
              MaterialPageRoute(
                builder: (_) => const AddRegisterFieldPage(
                  registerId: 'reg_test',
                  fieldOrder: 2,
                  existingKeys: ['device_type'],
                  initialType: FieldType.select,
                ),
              ),
            );
          },
          child: const Text('Open editor'),
        )),
      ),
    ));
    await tester.tap(find.text('Open editor'));
    await tester.pumpAndSettle();

    expect(find.text('Internal Key *'), findsNothing);
    await tester.enterText(
      find.byKey(const Key('emr_field_label')), 'Device type');
    await tester.enterText(
      find.byKey(const Key('emr_field_options')), 'Phone, Tablet, Paper');
    await tester.tap(find.text('Add Field'));
    await tester.pumpAndSettle();

    expect(created?.fieldKey, 'device_type_2');
    expect(created?.options, ['Phone', 'Tablet', 'Paper']);
    expect(created?.type, FieldType.select);
  });
}
