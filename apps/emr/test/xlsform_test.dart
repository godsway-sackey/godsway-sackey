import 'package:flutter_test/flutter_test.dart';
import 'package:soos_emr/data/models.dart';
import 'package:soos_emr/services/xlsform_service.dart';

void main() {
  group('XlsFormService', () {
    test('exports RegisterDef to XLSForm CSV and imports it back', () {
      final reg = RegisterDef(
        id: 'reg_custom_ncd',
        name: 'Hypertension & NCD Clinic',
        programTag: 'OPD',
        fields: [
          RegisterField(
            registerId: 'reg_custom_ncd',
            fieldKey: 'visit_date',
            label: 'Visit Date',
            type: FieldType.date,
            required: true,
          ),
          RegisterField(
            registerId: 'reg_custom_ncd',
            fieldKey: 'blood_pressure',
            label: 'Blood Pressure Category',
            type: FieldType.select,
            required: true,
            options: ['Normal', 'Pre-Hypertension', 'Stage 1', 'Stage 2'],
          ),
          RegisterField(
            registerId: 'reg_custom_ncd',
            fieldKey: 'counselled',
            label: 'Dietary Counselling Provided',
            type: FieldType.boolean,
            required: false,
          ),
        ],
      );

      final csv = XlsFormService.exportToCsv(reg);
      expect(csv.contains('visit_date'), isTrue);
      expect(csv.contains('blood_pressure'), isTrue);
      expect(csv.contains('Pre-Hypertension'), isTrue);

      final imported = XlsFormService.importFromCsv(csv, registerName: 'Imported NCD');
      expect(imported.fields.length, 3);
      expect(imported.fields[0].fieldKey, 'visit_date');
      expect(imported.fields[0].type, FieldType.date);
      expect(imported.fields[1].fieldKey, 'blood_pressure');
      expect(imported.fields[1].type, FieldType.select);
      expect(imported.fields[1].options.length, 4);
    });
  });
}

