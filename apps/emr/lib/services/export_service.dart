import 'package:csv/csv.dart';
import '../data/models.dart';
import 'patient_age.dart';

class ExportService {
  /// Converts the Master Patient Index to CSV string.
  static String exportMpiCsv(List<Patient> patients, [List<CustomFieldDef> customFields = const []]) {
    final rows = <List<dynamic>>[];

    final headers = [
      'Patient ID',
      'Full Name',
      'Sex',
      'Date of Birth',
      'Estimated Age',
      'Phone Number',
      'Community / Zone',
      'Next of Kin',
      'Next of Kin Phone',
      'Coverage Number',
      'Pregnancy Status',
      ...customFields.map((c) => 'Custom: ${c.label}'),
      'Registered At',
      // Append so existing CSV column positions remain backward-compatible.
      'Age (years)',
    ];
    rows.add(headers);

    for (final p in patients) {
      if (p.isDeleted) continue;
      final row = [
        p.patientCode,
        p.fullName,
        p.sex,
        p.dob?.toIso8601String().substring(0, 10) ?? '',
        p.dob == null ? (p.estimatedAge ?? '') : '',
        p.phone ?? '',
        p.community ?? '',
        p.nextOfKinName ?? '',
        p.nextOfKinPhone ?? '',
        p.nhisNumber ?? '',
        p.pregnancyStatus,
        ...customFields.map((c) => p.customFields[c.key] ?? ''),
        p.createdAt.toIso8601String().substring(0, 19),
        PatientAge.years(p) ?? '',
      ];
      rows.add(row);
    }

    return const ListToCsvConverter().convert(rows);
  }

  /// Converts a single register's entries into an analytical line list CSV.
  static String exportRegisterLineList(
    RegisterDef reg,
    List<RegisterEntry> entries,
    Map<String, Patient> patientMap,
  ) {
    final rows = <List<dynamic>>[];

    // Headers
    final headers = <dynamic>[
      'Entry ID',
      'Timestamp',
      'Register Name',
      'Program',
      if (reg.patientLinked) ...[
        'Patient ID',
        'Patient Name',
        'Sex',
        'Community',
      ],
      ...reg.fields.map((f) => f.label),
    ];
    rows.add(headers);

    for (final en in entries) {
      if (en.isDeleted) continue;
      final p = en.patientId != null ? patientMap[en.patientId] : null;

      final row = <dynamic>[
        en.id,
        en.timestamp.toIso8601String().substring(0, 19),
        en.registerName.isNotEmpty ? en.registerName : reg.name,
        en.programTag,
        if (reg.patientLinked) ...[
          p?.patientCode ?? en.patientId ?? 'N/A',
          p?.fullName ?? 'Unknown',
          p?.sex ?? '',
          p?.community ?? '',
        ],
        ...reg.fields.map((f) {
          final val = en.values[f.fieldKey];
          return val?.toString() ?? '';
        }),
      ];
      rows.add(row);
    }

    return const ListToCsvConverter().convert(rows);
  }

  /// Converts all entries across all registers to a unified CSV.
  static String exportAllEntriesCsv(
    List<RegisterEntry> entries,
    Map<String, RegisterDef> regMap,
    Map<String, Patient> patientMap,
  ) {
    final rows = <List<dynamic>>[];

    rows.add([
      'Entry ID',
      'Timestamp',
      'Register ID',
      'Register Name',
      'Program Tag',
      'Patient ID',
      'Patient Name',
      'Data Payload (JSON/Key-Values)',
    ]);

    for (final en in entries) {
      if (en.isDeleted) continue;
      final reg = regMap[en.registerId];
      final p = en.patientId != null ? patientMap[en.patientId] : null;

      final dataStr = en.values.entries.map((e) => '${e.key}=${e.value}').join('; ');

      rows.add([
        en.id,
        en.timestamp.toIso8601String().substring(0, 19),
        en.registerId,
        reg?.name ?? en.registerName,
        en.programTag,
        p?.patientCode ?? en.patientId ?? 'N/A',
        p?.fullName ?? 'Unknown',
        dataStr,
      ]);
    }

    return const ListToCsvConverter().convert(rows);
  }
}

