import 'package:csv/csv.dart';
import '../data/models.dart';

class ExportService {
  /// External sharing only. No names, patient identifiers, exact dates,
  /// location, contact information, notes or free-text fields leave the app.
  /// This is a de-identified line list, NOT a guarantee of anonymity:
  /// users must still review disclosure risk and obtain required approval.
  static String exportDeidentifiedLineList(List<Patient> patients,
      {DateTime? asOf}) {
    final active = patients.where((p) => !p.isDeleted).toList();
    if (active.length < 5) {
      throw StateError(
        'At least five records are required for an external line list. '
        'Small datasets can identify patients.');
    }
    final referenceDate = asOf ?? DateTime.now();
    String ageBand(Patient p) {
      final age = p.dob == null
          ? p.estimatedAge
          : _fullYears(p.dob!, referenceDate);
      if (age == null || age < 0) return 'Not recorded';
      if (age < 5) return '0-4';
      if (age < 18) return '5-17';
      if (age < 40) return '18-39';
      if (age < 65) return '40-64';
      return '65+';
    }
    final rows = <List<dynamic>>[
      ['Row', 'Sex', 'Age band'],
    ];
    for (var i = 0; i < active.length; i++) {
      final p = active[i];
      // Reject injected values and only allow the expected categorical sex.
      final sex = (p.sex == 'Male' || p.sex == 'Female')
          ? p.sex : 'Not recorded';
      rows.add([i + 1, sex, ageBand(p)]);
    }
    return const ListToCsvConverter().convert(rows);
  }

  static int _fullYears(DateTime birth, DateTime onDate) {
    var years = onDate.year - birth.year;
    if (onDate.month < birth.month ||
        (onDate.month == birth.month && onDate.day < birth.day)) {
      years--;
    }
    return years;
  }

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
    ];
    rows.add(headers);

    for (final p in patients) {
      if (p.isDeleted) continue;
      final row = [
        p.patientCode,
        p.fullName,
        p.sex,
        p.dob?.toIso8601String().substring(0, 10) ?? '',
        p.estimatedAge ?? '',
        p.phone ?? '',
        p.community ?? '',
        p.nextOfKinName ?? '',
        p.nextOfKinPhone ?? '',
        p.nhisNumber ?? '',
        p.pregnancyStatus,
        ...customFields.map((c) => p.customFields[c.key] ?? ''),
        p.createdAt.toIso8601String().substring(0, 19),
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

