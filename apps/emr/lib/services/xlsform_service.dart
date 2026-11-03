import 'dart:convert';
import 'package:csv/csv.dart';
import '../data/models.dart';
import 'field_key_service.dart';
import 'xlsform_field_types.dart';

/// A survey-CSV representation of XLSForm definitions, plus a separate
/// choices-sheet CSV. This is NOT a complete XLSX importer/exporter: skip
/// logic, images, appearances and external files require a full XLSForm engine.
class XlsFormService {
  static const _surveyColumns = [
    'type', 'name', 'label', 'required', 'calculation',
    'constraint', 'appearance', 'choices',
  ];

  static String exportToCsv(RegisterDef reg) {
    final rows = <List<dynamic>>[_surveyColumns];
    for (final field in reg.fields) {
      final type = field.type == FieldType.customXlsForm
          ? (field.typeArgument ?? 'unknown')
          : field.type.xlsformType;
      final isChoice = field.type.needsOptions;
      final source = field.typeArgument?.trim();
      final listName = isChoice ? (source?.isNotEmpty == true
          ? source! : '${field.fieldKey}_choices') : null;
      final argument = field.type == FieldType.customXlsForm
          ? null
          : isChoice
          ? listName
          : field.type == FieldType.selectOneFromFile ||
                  field.type == FieldType.selectMultipleFromFile ||
                  field.type == FieldType.xmlExternal
              ? source : null;
      rows.add([
        argument != null && argument.isNotEmpty ? '$type $argument' : type,
        field.fieldKey,
        field.label,
        field.required ? 'yes' : 'no',
        field.calculatedFormula ?? '',
        field.validationRule ?? '',
        '',
        field.options.join(', '), // Convenience field, not a standard sheet.
      ]);
    }
    return const ListToCsvConverter().convert(rows);
  }

  /// XLSForm choices-sheet CSV. For a full XLSForm workbook, put this data
  /// in a `choices` sheet and the survey CSV in a `survey` sheet.
  static String exportChoicesToCsv(RegisterDef reg) {
    final rows = <List<dynamic>>[
      ['list_name', 'name', 'label'],
    ];
    for (final field in reg.fields.where((f) => f.type.needsOptions)) {
      final listName = field.typeArgument?.isNotEmpty == true
          ? field.typeArgument! : '${field.fieldKey}_choices';
      final used = <String>[];
      for (final label in field.options) {
        final key = FieldKeyService.create(label, existingKeys: used);
        used.add(key);
        rows.add([listName, key, label]);
      }
    }
    return const ListToCsvConverter().convert(rows);
  }

  static String exportToJson(RegisterDef reg) =>
      const JsonEncoder.withIndent('  ').convert(reg.toMap());

  static RegisterDef importFromCsv(
    String csvContent, {
    String? registerName,
    String? programTag,
  }) {
    // XLSForm CSV may arrive with LF, CRLF or CR line endings.
    final normalized = csvContent.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
    final rows = const CsvToListConverter(eol: '\n').convert(normalized);
    if (rows.isEmpty) throw const FormatException('Empty CSV content');
    final headers = rows.first
        .map((value) => value.toString().trim().toLowerCase())
        .toList();
    int col(String name) => headers.indexOf(name);
    if (col('type') < 0 || col('name') < 0 || col('label') < 0) {
      throw const FormatException('Survey CSV requires type, name and label columns');
    }
    String value(List<dynamic> row, String name) {
      final index = col(name);
      return index < 0 || index >= row.length ? '' : row[index].toString().trim();
    }

    final registerId = 'reg_${DateTime.now().millisecondsSinceEpoch}';
    final fields = <RegisterField>[];
    for (var i = 1; i < rows.length; i++) {
      final row = rows[i];
      if (row.isEmpty || row.every((item) => item.toString().trim().isEmpty)) {
        continue;
      }
      final rawType = value(row, 'type');
      if (rawType.isEmpty) throw FormatException('Row ${i + 1} has no type');
      final type = XlsFormFieldType.parse(rawType);
      final label = value(row, 'label');
      final key = value(row, 'name');
      final isEndMarker = type == FieldType.endGroup ||
          type == FieldType.endRepeat;
      if (key.isEmpty && !isEndMarker) {
        throw FormatException('Row ${i + 1} has no name');
      }
      if (label.isEmpty && type.entrySupported &&
          type != FieldType.note) {
        throw FormatException('Row ${i + 1} has no label');
      }
      final argumentParts = rawType.trim().split(RegExp(r'\s+'));
      final arg = argumentParts.length > 1
          ? argumentParts.skip(1).join(' ')
          : '';
      final choices = value(row, 'choices');
      final options = choices.isEmpty
          ? <String>[]
          : choices.split(choices.contains('|') ? '|' : ',')
              .map((item) => item.trim())
              .where((item) => item.isNotEmpty).toList();
      final isRequired = value(row, 'required').toLowerCase();
      final formula = value(row, 'calculation');
      final constraint = value(row, 'constraint').isNotEmpty
          ? value(row, 'constraint') : value(row, 'validation_rule');
      fields.add(RegisterField(
        registerId: registerId,
        fieldKey: key.isEmpty ? 'end_${i}' : key,
        label: label,
        type: type,
        required: isRequired == 'yes' ||
            isRequired == 'true' || isRequired == 'true()' ||
            isRequired == '1',
        options: options,
        typeArgument: type == FieldType.customXlsForm
            ? rawType : arg.isEmpty ? null : arg,
        calculatedFormula: formula.isEmpty ? null : formula,
        validationRule: constraint.isEmpty ? null : constraint,
        sortOrder: fields.length,
      ));
    }

    return RegisterDef(
      id: registerId,
      name: registerName ?? 'Imported Register',
      programTag: programTag ?? 'CUSTOM',
      patientLinked: true,
      fields: fields,
    );
  }

  static RegisterDef importFromJson(String jsonString) {
    final data = jsonDecode(jsonString) as Map<String, dynamic>;
    return RegisterDef.fromMap(data);
  }
}
