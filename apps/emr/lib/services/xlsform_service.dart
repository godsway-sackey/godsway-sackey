import 'dart:convert';
import 'package:csv/csv.dart';
import '../data/models.dart';

class XlsFormService {
  /// Converts a [RegisterDef] into standard XLSForm-compatible CSV string.
  static String exportToCsv(RegisterDef reg) {
    final rows = <List<dynamic>>[];

    // Survey Sheet Header
    rows.add([
      'type',
      'name',
      'label',
      'required',
      'calculation',
      'validation_rule',
      'choices',
    ]);

    for (final field in reg.fields) {
      String typeStr = field.type.name;
      if (field.type == FieldType.select) {
        typeStr = 'select_one ${field.fieldKey}_choices';
      }

      rows.add([
        typeStr,
        field.fieldKey,
        field.label,
        field.required ? 'yes' : 'no',
        field.calculatedFormula ?? '',
        field.validationRule ?? '',
        field.options.join('|'),
      ]);
    }

    return const ListToCsvConverter().convert(rows);
  }

  /// Converts a [RegisterDef] into a JSON representation for export.
  static String exportToJson(RegisterDef reg) {
    return const JsonEncoder.withIndent('  ').convert(reg.toMap());
  }

  /// Imports a [RegisterDef] from CSV string.
  static RegisterDef importFromCsv(String csvContent, {String? registerName, String? programTag}) {
    final rows = const CsvToListConverter().convert(csvContent);
    if (rows.isEmpty) {
      throw const FormatException('Empty CSV content');
    }

    final headers = rows.first.map((e) => e.toString().trim().toLowerCase()).toList();
    final typeIdx = headers.indexOf('type');
    final nameIdx = headers.indexOf('name');
    final labelIdx = headers.indexOf('label');
    final reqIdx = headers.indexOf('required');
    final calcIdx = headers.indexOf('calculation');
    final valIdx = headers.indexOf('validation_rule');
    final choiceIdx = headers.indexOf('choices');

    if (nameIdx == -1 || labelIdx == -1) {
      throw const FormatException('CSV missing mandatory "name" or "label" columns');
    }

    final fields = <RegisterField>[];
    final regId = 'reg_${DateTime.now().millisecondsSinceEpoch}';

    for (int i = 1; i < rows.length; i++) {
      final row = rows[i];
      if (row.isEmpty) continue;

      final key = row[nameIdx].toString().trim();
      final label = row[labelIdx].toString().trim();
      if (key.isEmpty || label.isEmpty) continue;

      String rawType = typeIdx != -1 && typeIdx < row.length ? row[typeIdx].toString().trim().toLowerCase() : 'text';
      FieldType fType = FieldType.text;
      List<String> options = [];

      if (rawType.startsWith('select_one') || rawType.startsWith('select')) {
        fType = FieldType.select;
      } else if (rawType.contains('int') || rawType.contains('dec') || rawType.contains('num')) {
        fType = FieldType.number;
      } else if (rawType.contains('date')) {
        fType = FieldType.date;
      } else if (rawType.contains('bool') || rawType.contains('yesno')) {
        fType = FieldType.boolean;
      }

      if (choiceIdx != -1 && choiceIdx < row.length) {
        final optStr = row[choiceIdx].toString().trim();
        if (optStr.isNotEmpty) {
          options = optStr.split('|').map((s) => s.trim()).where((s) => s.isNotEmpty).toList();
        }
      }

      final required = reqIdx != -1 && reqIdx < row.length
          ? (row[reqIdx].toString().toLowerCase() == 'yes' || row[reqIdx].toString() == '1' || row[reqIdx].toString().toLowerCase() == 'true')
          : false;

      final formula = calcIdx != -1 && calcIdx < row.length ? row[calcIdx].toString().trim() : null;
      final valRule = valIdx != -1 && valIdx < row.length ? row[valIdx].toString().trim() : null;

      fields.add(RegisterField(
        registerId: regId,
        fieldKey: key,
        label: label,
        type: fType,
        required: required,
        options: options,
        calculatedFormula: formula?.isEmpty == true ? null : formula,
        validationRule: valRule?.isEmpty == true ? null : valRule,
        sortOrder: i - 1,
      ));
    }

    return RegisterDef(
      id: regId,
      name: registerName ?? 'Imported Register',
      programTag: programTag ?? 'CUSTOM',
      patientLinked: true,
      fields: fields,
    );
  }

  /// Imports a [RegisterDef] from JSON string.
  static RegisterDef importFromJson(String jsonString) {
    final Map<String, dynamic> data = jsonDecode(jsonString) as Map<String, dynamic>;
    return RegisterDef.fromMap(data);
  }
}

