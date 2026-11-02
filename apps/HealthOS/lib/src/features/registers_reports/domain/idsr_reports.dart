import 'package:meta/meta.dart';
import '../../opd/domain/encounter.dart';
import '../../patients/domain/patient.dart';
import 'opd_dhims2.dart';

/// Single line item in an IDSR surveillance report.
@immutable
class IdsrRowData {
  final int number;
  final String condition;
  final int suspected;
  final int deaths;
  final int labConfirmed;

  const IdsrRowData({
    required this.number,
    required this.condition,
    this.suspected = 0,
    this.deaths = 0,
    this.labConfirmed = 0,
  });

  IdsrRowData copyWith({
    int? number,
    String? condition,
    int? suspected,
    int? deaths,
    int? labConfirmed,
  }) =>
      IdsrRowData(
        number: number ?? this.number,
        condition: condition ?? this.condition,
        suspected: suspected ?? this.suspected,
        deaths: deaths ?? this.deaths,
        labConfirmed: labConfirmed ?? this.labConfirmed,
      );

  Map<String, dynamic> toJson() => {
        'number': number,
        'condition': condition,
        'suspected': suspected,
        'deaths': deaths,
        'labConfirmed': labConfirmed,
      };

  factory IdsrRowData.fromJson(Map<String, dynamic> json) => IdsrRowData(
        number: json['number'] as int? ?? 0,
        condition: json['condition'] as String? ?? '',
        suspected: json['suspected'] as int? ?? 0,
        deaths: json['deaths'] as int? ?? 0,
        labConfirmed: json['labConfirmed'] as int? ?? 0,
      );
}

/// Compiled weekly IDSR report model.
@immutable
class IdsrWeeklyReport {
  final String facilityName;
  final int epiWeek;
  final int year;
  final DateTime weekStart;
  final DateTime weekEnd;
  final List<IdsrRowData> rows;

  const IdsrWeeklyReport({
    required this.facilityName,
    required this.epiWeek,
    required this.year,
    required this.weekStart,
    required this.weekEnd,
    required this.rows,
  });

  int get totalSuspected => rows.fold(0, (sum, r) => sum + r.suspected);
  int get totalDeaths => rows.fold(0, (sum, r) => sum + r.deaths);
  int get totalLabConfirmed => rows.fold(0, (sum, r) => sum + r.labConfirmed);

  String get epiWeekLabel => 'Week $epiWeek / $year';
}

/// Compiled monthly IDSR report model.
@immutable
class IdsrMonthlyReport {
  final String facilityName;
  final DateTime month;
  final String monthLabel;
  final List<IdsrRowData> rows;

  const IdsrMonthlyReport({
    required this.facilityName,
    required this.month,
    required this.monthLabel,
    required this.rows,
  });

  int get totalSuspected => rows.fold(0, (sum, r) => sum + r.suspected);
  int get totalDeaths => rows.fold(0, (sum, r) => sum + r.deaths);
  int get totalLabConfirmed => rows.fold(0, (sum, r) => sum + r.labConfirmed);
}

/// Authoritative GHS IDSR Notifiable Conditions and Population Engine.
abstract final class IdsrReports {
  /// The 24 official conditions from IDSR Weekly Return (Screenshot authority).
  static const List<String> weeklyConditions = [
    'Acute Flaccid Paralysis (AFP)',
    'Acute hemorrhagic fever syndrome (Ebola, Marburg, Lassa fever, RVF, Crimean-Congo)',
    'Adverse events following immunisation (AEFI)',
    'Anthrax',
    'Cholera',
    'Acute watery diarrhoea in < 5 years',
    'Acute watery diarrhoea in >= 5 years',
    'Dengue fever',
    'Diarrhoea with blood (Shigella)',
    'Dracunculiasis (Guinea Worm)',
    'Influenza-like illness (ILI)',
    'Maternal death',
    'Measles',
    'Meningitis',
    'Neonatal tetanus',
    'Plague',
    'Rabies (Human)',
    'SARS',
    'Smallpox',
    'Yellow fever',
    'Neonatal Deaths',
    'Zika Virus Disease',
    'Coronavirus Disease 2019 (COVID-19)',
    'Public health event of international or national concern',
  ];

  /// The 44 official conditions from Monthly IDSR Report (Screenshot authority).
  static const List<String> monthlyConditions = [
    'Acute Flaccid Paralysis (AFP)',
    'Acute hemorrhagic fever syndrome',
    'Acute viral hepatitis',
    'Adverse events following immunization',
    'HIV/AIDS (New Cases)',
    'Anthrax',
    'Buruli ulcer',
    'Cholera',
    'Dengue fever',
    'Diabetes mellitus (New Cases)',
    'Diarrhoea with blood (Shigella)',
    'Acute watery diarrhoea in < 5 years',
    'Acute watery diarrhoea in >= 5 years',
    'Dracunculiasis (Guinea Worm)',
    'Influenza-like illness (ILI)',
    'Injuries (Road traffic accidents)',
    'Lymphatic filariasis (New Cases)',
    'Hypertension (New Cases)',
    'Malaria (New Cases)',
    'Malnutrition < 5 yrs',
    'Maternal deaths',
    'Neonatal deaths',
    'Measles',
    'Meningitis',
    'Mental health (Epilepsy)',
    'Neonatal tetanus',
    'Newborn with low birth weighs (< 2.5 kg)',
    'Onchocerciasis',
    'Pertussis',
    'Plague',
    'AFP (Poliomyelitis)',
    'Public health events of international or national concern',
    'Human Rabies',
    'SARS',
    'Pneumonia in children < 5 yrs',
    'Sexually transmitted infections',
    'Schistosomiasis',
    'Smallpox',
    'Trachoma',
    'Human Trypanosomiasis',
    'Typhoid fever',
    'Viral hemorrhagic fever',
    'Yellow fever',
    'Yaws',
  ];

  /// Calculates ISO 8601 Epidemiological Week number.
  /// Epi week starts on Sunday and ends on Saturday, with Week 1 containing the first Wednesday.
  static int getEpiWeek(DateTime date) {
    final d = DateTime.utc(date.year, date.month, date.day);
    final sunday = d.subtract(Duration(days: d.weekday % 7));
    final wednesday = sunday.add(const Duration(days: 3));
    final jan4 = DateTime.utc(wednesday.year, 1, 4);
    final firstSunday = jan4.subtract(Duration(days: jan4.weekday % 7));
    return (sunday.difference(firstSunday).inDays / 7).floor() + 1;
  }

  /// Calculates Epidemiological Year (CDC / WHO / GHS standard).
  static int getEpiYear(DateTime date) {
    final d = DateTime.utc(date.year, date.month, date.day);
    final sunday = d.subtract(Duration(days: d.weekday % 7));
    final wednesday = sunday.add(const Duration(days: 3));
    return wednesday.year;
  }

  /// Sunday 00:00:00 of the epidemiological week containing [date].
  static DateTime getStartOfWeek(DateTime date) {
    final d = DateTime(date.year, date.month, date.day);
    return d.subtract(Duration(days: d.weekday % 7));
  }

  /// Saturday 23:59:59.999 of the epidemiological week containing [date].
  static DateTime getEndOfWeek(DateTime date) {
    final start = getStartOfWeek(date);
    return DateTime(start.year, start.month, start.day + 6, 23, 59, 59, 999);
  }

  /// Formats Month/Year label (e.g. "September 2026", "October 2026").
  static String formatMonthYear(DateTime month) {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December'
    ];
    final mIndex = (month.month - 1).clamp(0, 11);
    return '${months[mIndex]} ${month.year}';
  }

  /// Filters completed encounters belonging to the given epidemiological week.
  static List<Encounter> encountersInWeek(
    List<Encounter> encounters,
    DateTime weekStart,
    DateTime weekEnd,
  ) {
    return encounters.where((e) {
      if (e.isDraft) return false;
      return !e.completedAt.isBefore(weekStart) &&
          !e.completedAt.isAfter(weekEnd);
    }).toList();
  }

  /// Compiles the IDSR Weekly Report from OPD encounters.
  static IdsrWeeklyReport compileWeekly({
    required List<Encounter> encounters,
    required Map<String, Patient> patients,
    required String facilityName,
    required DateTime referenceDate,
  }) {
    final weekStart = getStartOfWeek(referenceDate);
    final weekEnd = getEndOfWeek(referenceDate);
    final epiWeek = getEpiWeek(referenceDate);
    final epiYear = getEpiYear(referenceDate);

    final entries = encountersInWeek(encounters, weekStart, weekEnd);

    final suspectedCounts = List<int>.filled(weeklyConditions.length, 0);
    final deathCounts = List<int>.filled(weeklyConditions.length, 0);
    final labCounts = List<int>.filled(weeklyConditions.length, 0);

    for (final encounter in entries) {
      final patient = patients[encounter.patientId];
      final isDeath = _isDeathEncounter(encounter);

      for (var i = 0; i < weeklyConditions.length; i++) {
        final condition = weeklyConditions[i];
        if (_matchesWeeklyCondition(condition, encounter, patient)) {
          suspectedCounts[i]++;
          if (isDeath) {
            deathCounts[i]++;
          }
          if (_isLabConfirmed(condition, encounter)) {
            labCounts[i]++;
          }
        }
      }
    }

    final rows = List<IdsrRowData>.generate(weeklyConditions.length, (i) {
      return IdsrRowData(
        number: i + 1,
        condition: weeklyConditions[i],
        suspected: suspectedCounts[i],
        deaths: deathCounts[i],
        labConfirmed: labCounts[i],
      );
    });

    return IdsrWeeklyReport(
      facilityName: facilityName,
      epiWeek: epiWeek,
      year: epiYear,
      weekStart: weekStart,
      weekEnd: weekEnd,
      rows: rows,
    );
  }

  /// Compiles the Monthly IDSR Report from OPD encounters.
  static IdsrMonthlyReport compileMonthly({
    required List<Encounter> encounters,
    required Map<String, Patient> patients,
    required String facilityName,
    required DateTime month,
  }) {
    final entries = OpdDhims2Reports.completedInMonth(encounters, month);
    final monthLabel = formatMonthYear(month);

    final suspectedCounts = List<int>.filled(monthlyConditions.length, 0);
    final deathCounts = List<int>.filled(monthlyConditions.length, 0);
    final labCounts = List<int>.filled(monthlyConditions.length, 0);

    for (final encounter in entries) {
      final patient = patients[encounter.patientId];
      final isDeath = _isDeathEncounter(encounter);

      for (var i = 0; i < monthlyConditions.length; i++) {
        final condition = monthlyConditions[i];
        if (_matchesMonthlyCondition(condition, encounter, patient)) {
          suspectedCounts[i]++;
          if (isDeath) {
            deathCounts[i]++;
          }
          if (_isLabConfirmed(condition, encounter)) {
            labCounts[i]++;
          }
        }
      }
    }

    final rows = List<IdsrRowData>.generate(monthlyConditions.length, (i) {
      return IdsrRowData(
        number: i + 1,
        condition: monthlyConditions[i],
        suspected: suspectedCounts[i],
        deaths: deathCounts[i],
        labConfirmed: labCounts[i],
      );
    });

    return IdsrMonthlyReport(
      facilityName: facilityName,
      month: month,
      monthLabel: monthLabel,
      rows: rows,
    );
  }

  static bool _isDeathEncounter(Encounter encounter) {
    if (encounter.outcome.toUpperCase() == 'DIED') return true;
    final text = _encounterText(encounter);
    return text.contains('brought in dead') ||
        text.contains('dead on arrival') ||
        text.contains('patient died');
  }

  static String _encounterText(Encounter encounter) {
    final buffer = StringBuffer();
    buffer.write(encounter.diagnosis.toLowerCase());
    buffer.write(' ');
    if (encounter.provisionalDiagnosis != null) {
      buffer.write(encounter.provisionalDiagnosis!.toLowerCase());
      buffer.write(' ');
    }
    buffer.write(encounter.chiefComplaint.toLowerCase());
    buffer.write(' ');
    buffer.write(encounter.assessment.toLowerCase());
    buffer.write(' ');
    if (encounter.clinicalNotes != null) {
      buffer.write(encounter.clinicalNotes!.toLowerCase());
      buffer.write(' ');
    }
    for (final add in encounter.additionalDiagnoses) {
      buffer.write(add.diagnosis.toLowerCase());
      buffer.write(' ');
    }
    return buffer.toString();
  }

  static Set<String> _encounterIcdCodes(Encounter encounter) {
    final set = <String>{};
    if (encounter.icd10Code != null && encounter.icd10Code!.trim().isNotEmpty) {
      set.add(encounter.icd10Code!.trim().toUpperCase());
    }
    for (final add in encounter.additionalDiagnoses) {
      if (add.icd10Code != null && add.icd10Code!.trim().isNotEmpty) {
        set.add(add.icd10Code!.trim().toUpperCase());
      }
    }
    return set;
  }

  static bool _hasIcdPrefix(Set<String> codes, List<String> prefixes) {
    for (final code in codes) {
      for (final prefix in prefixes) {
        if (code.startsWith(prefix.toUpperCase())) return true;
      }
    }
    return false;
  }

  static bool _matchesWeeklyCondition(
    String condition,
    Encounter encounter,
    Patient? patient,
  ) {
    final text = _encounterText(encounter);
    final codes = _encounterIcdCodes(encounter);

    final age = patient != null
        ? OpdDhims2Reports.ageOn(patient.dateOfBirth, encounter.completedAt)
        : -1;
    final days = (patient != null && DateTime.tryParse(patient.dateOfBirth) != null)
        ? encounter.completedAt
            .difference(DateTime.parse(patient.dateOfBirth))
            .inDays
        : -1;
    final isUnder5 = (age >= 0 && age < 5) || (days >= 0 && days < 1826);
    final is5OrOlder = age >= 5 || days >= 1826;
    final isNewborn = (days >= 0 && days < 28) || (age == 0 && days >= 0 && days < 28);

    switch (condition) {
      case 'Acute Flaccid Paralysis (AFP)':
        return _hasIcdPrefix(codes, ['A80']) ||
            text.contains('acute flaccid paralysis') ||
            text.contains('afp') ||
            text.contains('poliomyelitis') ||
            text.contains('polio');

      case 'Acute hemorrhagic fever syndrome (Ebola, Marburg, Lassa fever, RVF, Crimean-Congo)':
        return _hasIcdPrefix(codes, ['A96', 'A98', 'A92.4']) ||
            text.contains('hemorrhagic fever') ||
            text.contains('ebola') ||
            text.contains('marburg') ||
            text.contains('lassa') ||
            text.contains('crimean-congo') ||
            text.contains('rift valley fever') ||
            text.contains('rvf');

      case 'Adverse events following immunisation (AEFI)':
        return _hasIcdPrefix(codes, ['T88.1', 'T88.0']) ||
            text.contains('aefi') ||
            text.contains('adverse event following immun') ||
            text.contains('vaccine adverse') ||
            text.contains('vaccine reaction');

      case 'Anthrax':
        return _hasIcdPrefix(codes, ['A22']) || text.contains('anthrax');

      case 'Cholera':
        return _hasIcdPrefix(codes, ['A00']) || text.contains('cholera');

      case 'Acute watery diarrhoea in < 5 years':
        final isDiarrhoea = _hasIcdPrefix(codes, ['A08', 'A09']) ||
            text.contains('watery diarr') ||
            text.contains('acute diarr') ||
            text.contains('gastroenteritis');
        final isBloody = _hasIcdPrefix(codes, ['A03', 'A06.0']) ||
            text.contains('blood') ||
            text.contains('shigella') ||
            text.contains('dysentery');
        return isDiarrhoea && !isBloody && isUnder5;

      case 'Acute watery diarrhoea in >= 5 years':
        final isDiarrhoea = _hasIcdPrefix(codes, ['A08', 'A09']) ||
            text.contains('watery diarr') ||
            text.contains('acute diarr') ||
            text.contains('gastroenteritis');
        final isBloody = _hasIcdPrefix(codes, ['A03', 'A06.0']) ||
            text.contains('blood') ||
            text.contains('shigella') ||
            text.contains('dysentery');
        return isDiarrhoea && !isBloody && is5OrOlder;

      case 'Dengue fever':
        return _hasIcdPrefix(codes, ['A90']) || text.contains('dengue');

      case 'Diarrhoea with blood (Shigella)':
        return _hasIcdPrefix(codes, ['A03', 'A06.0']) ||
            text.contains('shigella') ||
            text.contains('bloody diarr') ||
            text.contains('diarrhoea with blood') ||
            text.contains('blood in stool') ||
            text.contains('dysentery');

      case 'Dracunculiasis (Guinea Worm)':
        return _hasIcdPrefix(codes, ['B72']) ||
            text.contains('guinea worm') ||
            text.contains('dracunculiasis');

      case 'Influenza-like illness (ILI)':
        return _hasIcdPrefix(codes, ['J10', 'J11']) ||
            text.contains('ili') ||
            text.contains('influenza-like') ||
            text.contains('influenza') ||
            text.contains('flu-like');

      case 'Maternal death':
        final isMaternal = patient?.sex.toLowerCase() == 'female' &&
            (_hasIcdPrefix(codes, ['O']) ||
                text.contains('maternal') ||
                text.contains('pregnancy') ||
                text.contains('delivery') ||
                text.contains('postpartum') ||
                text.contains('obstetric'));
        return (_isDeathEncounter(encounter) && isMaternal) ||
            text.contains('maternal death');

      case 'Measles':
        return _hasIcdPrefix(codes, ['B05']) ||
            text.contains('measles') ||
            text.contains('rubeola');

      case 'Meningitis':
        return _hasIcdPrefix(codes, ['A39', 'G00', 'G03']) ||
            text.contains('meningitis') ||
            text.contains('meningococcal');

      case 'Neonatal tetanus':
        return _hasIcdPrefix(codes, ['A33']) ||
            text.contains('neonatal tetanus') ||
            (text.contains('tetanus') && isNewborn);

      case 'Plague':
        return _hasIcdPrefix(codes, ['A20']) || text.contains('plague');

      case 'Rabies (Human)':
        return _hasIcdPrefix(codes, ['A82']) ||
            text.contains('human rabies') ||
            text.contains('rabies');

      case 'SARS':
        return _hasIcdPrefix(codes, ['U04']) ||
            (text.contains('sars') &&
                !text.contains('sars-cov-2') &&
                !text.contains('covid')) ||
            text.contains('severe acute respiratory syndrome');

      case 'Smallpox':
        return _hasIcdPrefix(codes, ['B03']) ||
            text.contains('smallpox') ||
            text.contains('variola');

      case 'Yellow fever':
        return _hasIcdPrefix(codes, ['A95']) || text.contains('yellow fever');

      case 'Neonatal Deaths':
        return (_isDeathEncounter(encounter) && isNewborn) ||
            text.contains('neonatal death');

      case 'Zika Virus Disease':
        return _hasIcdPrefix(codes, ['U06', 'A92.8']) || text.contains('zika');

      case 'Coronavirus Disease 2019 (COVID-19)':
        return _hasIcdPrefix(codes, ['U07.1', 'U07.2']) ||
            text.contains('covid') ||
            text.contains('sars-cov-2') ||
            text.contains('coronavirus');

      case 'Public health event of international or national concern':
        return text.contains('pheic') ||
            text.contains('public health event') ||
            text.contains('outbreak of unknown') ||
            text.contains('unusual event');

      default:
        return false;
    }
  }

  static bool _matchesMonthlyCondition(
    String condition,
    Encounter encounter,
    Patient? patient,
  ) {
    final text = _encounterText(encounter);
    final codes = _encounterIcdCodes(encounter);

    final age = patient != null
        ? OpdDhims2Reports.ageOn(patient.dateOfBirth, encounter.completedAt)
        : -1;
    final days = (patient != null && DateTime.tryParse(patient.dateOfBirth) != null)
        ? encounter.completedAt
            .difference(DateTime.parse(patient.dateOfBirth))
            .inDays
        : -1;
    final isUnder5 = (age >= 0 && age < 5) || (days >= 0 && days < 1826);
    final is5OrOlder = age >= 5 || days >= 1826;
    final isNewborn = (days >= 0 && days < 28) || (age == 0 && days >= 0 && days < 28);
    final isNewCase = encounter.caseClassification == 'NEW';

    switch (condition) {
      case 'Acute Flaccid Paralysis (AFP)':
      case 'AFP (Poliomyelitis)':
        return _hasIcdPrefix(codes, ['A80']) ||
            text.contains('acute flaccid paralysis') ||
            text.contains('afp') ||
            text.contains('poliomyelitis') ||
            text.contains('polio');

      case 'Acute hemorrhagic fever syndrome':
      case 'Viral hemorrhagic fever':
        return _hasIcdPrefix(codes, ['A96', 'A98', 'A99', 'A92.4']) ||
            text.contains('hemorrhagic fever') ||
            text.contains('haemorrhagic fever') ||
            text.contains('vhf') ||
            text.contains('ebola') ||
            text.contains('marburg') ||
            text.contains('lassa') ||
            text.contains('crimean-congo');

      case 'Acute viral hepatitis':
        return _hasIcdPrefix(codes, ['B15', 'B16', 'B17', 'B18', 'B19']) ||
            text.contains('viral hepatitis') ||
            text.contains('hepatitis a') ||
            text.contains('hepatitis b') ||
            text.contains('hepatitis c') ||
            text.contains('hepatitis e');

      case 'Adverse events following immunization':
        return _hasIcdPrefix(codes, ['T88.1', 'T88.0']) ||
            text.contains('aefi') ||
            text.contains('adverse event following immun') ||
            text.contains('vaccine adverse') ||
            text.contains('vaccine reaction');

      case 'HIV/AIDS (New Cases)':
        return (_hasIcdPrefix(codes, ['B20', 'B21', 'B22', 'B23', 'B24']) ||
                text.contains('hiv') ||
                text.contains('aids')) &&
            isNewCase;

      case 'Anthrax':
        return _hasIcdPrefix(codes, ['A22']) || text.contains('anthrax');

      case 'Buruli ulcer':
        return _hasIcdPrefix(codes, ['A46.1', 'A31.1']) ||
            text.contains('buruli ulcer') ||
            text.contains('mycobacterium ulcerans');

      case 'Cholera':
        return _hasIcdPrefix(codes, ['A00']) || text.contains('cholera');

      case 'Dengue fever':
        return _hasIcdPrefix(codes, ['A90']) || text.contains('dengue');

      case 'Diabetes mellitus (New Cases)':
        return (_hasIcdPrefix(codes, ['E10', 'E11', 'E12', 'E13', 'E14']) ||
                text.contains('diabetes')) &&
            isNewCase;

      case 'Diarrhoea with blood (Shigella)':
        return _hasIcdPrefix(codes, ['A03', 'A06.0']) ||
            text.contains('shigella') ||
            text.contains('bloody diarr') ||
            text.contains('diarrhoea with blood') ||
            text.contains('blood in stool') ||
            text.contains('dysentery');

      case 'Acute watery diarrhoea in < 5 years':
        final isDiarrhoea = _hasIcdPrefix(codes, ['A08', 'A09']) ||
            text.contains('watery diarr') ||
            text.contains('acute diarr') ||
            text.contains('gastroenteritis');
        final isBloody = _hasIcdPrefix(codes, ['A03', 'A06.0']) ||
            text.contains('blood') ||
            text.contains('shigella') ||
            text.contains('dysentery');
        return isDiarrhoea && !isBloody && isUnder5;

      case 'Acute watery diarrhoea in >= 5 years':
        final isDiarrhoea = _hasIcdPrefix(codes, ['A08', 'A09']) ||
            text.contains('watery diarr') ||
            text.contains('acute diarr') ||
            text.contains('gastroenteritis');
        final isBloody = _hasIcdPrefix(codes, ['A03', 'A06.0']) ||
            text.contains('blood') ||
            text.contains('shigella') ||
            text.contains('dysentery');
        return isDiarrhoea && !isBloody && is5OrOlder;

      case 'Dracunculiasis (Guinea Worm)':
        return _hasIcdPrefix(codes, ['B72']) ||
            text.contains('guinea worm') ||
            text.contains('dracunculiasis');

      case 'Influenza-like illness (ILI)':
        return _hasIcdPrefix(codes, ['J10', 'J11']) ||
            text.contains('ili') ||
            text.contains('influenza-like') ||
            text.contains('influenza') ||
            text.contains('flu-like');

      case 'Injuries (Road traffic accidents)':
        return _hasIcdPrefix(codes, ['V']) ||
            text.contains('road traffic') ||
            text.contains('traffic accident') ||
            text.contains('rta') ||
            text.contains('motor vehicle') ||
            text.contains('vehicular accident') ||
            text.contains('knocked down');

      case 'Lymphatic filariasis (New Cases)':
        return (_hasIcdPrefix(codes, ['B74']) ||
                text.contains('lymphatic filariasis') ||
                text.contains('elephantiasis')) &&
            isNewCase;

      case 'Hypertension (New Cases)':
        return (_hasIcdPrefix(codes, ['I10']) ||
                text.contains('hypertension') ||
                text.contains('high blood pressure')) &&
            isNewCase;

      case 'Malaria (New Cases)':
        return (_hasIcdPrefix(codes, ['B50', 'B51', 'B52', 'B53', 'B54']) ||
                text.contains('malaria')) &&
            isNewCase;

      case 'Malnutrition < 5 yrs':
        return (_hasIcdPrefix(codes, [
                  'E40',
                  'E41',
                  'E42',
                  'E43',
                  'E44',
                  'E45',
                  'E46'
                ]) ||
                text.contains('malnutrition') ||
                text.contains('kwashiorkor') ||
                text.contains('marasmus') ||
                text.contains('underweight')) &&
            isUnder5;

      case 'Maternal deaths':
        final isMaternal = patient?.sex.toLowerCase() == 'female' &&
            (_hasIcdPrefix(codes, ['O']) ||
                text.contains('maternal') ||
                text.contains('pregnancy') ||
                text.contains('delivery') ||
                text.contains('postpartum') ||
                text.contains('obstetric'));
        return (_isDeathEncounter(encounter) && isMaternal) ||
            text.contains('maternal death');

      case 'Neonatal deaths':
        return (_isDeathEncounter(encounter) && isNewborn) ||
            text.contains('neonatal death');

      case 'Measles':
        return _hasIcdPrefix(codes, ['B05']) ||
            text.contains('measles') ||
            text.contains('rubeola');

      case 'Meningitis':
        return _hasIcdPrefix(codes, ['A39', 'G00', 'G03']) ||
            text.contains('meningitis') ||
            text.contains('meningococcal');

      case 'Mental health (Epilepsy)':
        return _hasIcdPrefix(codes, ['G40']) ||
            text.contains('epilepsy') ||
            text.contains('seizure disorder');

      case 'Neonatal tetanus':
        return _hasIcdPrefix(codes, ['A33']) ||
            text.contains('neonatal tetanus') ||
            (text.contains('tetanus') && isNewborn);

      case 'Newborn with low birth weighs (< 2.5 kg)':
        final hasLowWeight = isNewborn &&
            encounter.observations.weightKg != null &&
            encounter.observations.weightKg! > 0 &&
            encounter.observations.weightKg! < 2.5;
        return hasLowWeight ||
            text.contains('low birth weight') ||
            text.contains('low birth weigh') ||
            text.contains('lbw');

      case 'Onchocerciasis':
        return _hasIcdPrefix(codes, ['B73']) ||
            text.contains('onchocerciasis') ||
            text.contains('river blindness');

      case 'Pertussis':
        return _hasIcdPrefix(codes, ['A37']) ||
            text.contains('pertussis') ||
            text.contains('whooping cough');

      case 'Plague':
        return _hasIcdPrefix(codes, ['A20']) || text.contains('plague');

      case 'Public health events of international or national concern':
        return text.contains('pheic') ||
            text.contains('public health event') ||
            text.contains('outbreak of unknown') ||
            text.contains('unusual event');

      case 'Human Rabies':
        return _hasIcdPrefix(codes, ['A82']) ||
            text.contains('human rabies') ||
            text.contains('rabies');

      case 'SARS':
        return _hasIcdPrefix(codes, ['U04']) ||
            (text.contains('sars') &&
                !text.contains('sars-cov-2') &&
                !text.contains('covid')) ||
            text.contains('severe acute respiratory syndrome');

      case 'Pneumonia in children < 5 yrs':
        return (_hasIcdPrefix(
                    codes, ['J12', 'J13', 'J14', 'J15', 'J16', 'J17', 'J18']) ||
                text.contains('pneumonia') ||
                text.contains('bronchopneumonia')) &&
            isUnder5;

      case 'Sexually transmitted infections':
        return _hasIcdPrefix(codes, [
              'A50',
              'A51',
              'A52',
              'A53',
              'A54',
              'A55',
              'A56',
              'A57',
              'A58',
              'A59',
              'A60',
              'A63',
              'A64',
              'N34.1',
              'N76.0'
            ]) ||
            text.contains('sti') ||
            text.contains('sexually transmitted') ||
            text.contains('gonorrhoea') ||
            text.contains('gonorrhea') ||
            text.contains('syphilis') ||
            text.contains('chlamydia') ||
            text.contains('genital ulcer') ||
            text.contains('urethral discharge') ||
            text.contains('vaginal discharge') ||
            text.contains('trichomoniasis');

      case 'Schistosomiasis':
        return _hasIcdPrefix(codes, ['B65']) ||
            text.contains('schistosomiasis') ||
            text.contains('bilharzia') ||
            text.contains('bilhazia');

      case 'Smallpox':
        return _hasIcdPrefix(codes, ['B03']) ||
            text.contains('smallpox') ||
            text.contains('variola');

      case 'Trachoma':
        return _hasIcdPrefix(codes, ['A71']) ||
            text.contains('trachoma') ||
            text.contains('chlamydia trachomatis');

      case 'Human Trypanosomiasis':
        return _hasIcdPrefix(codes, ['B56']) ||
            text.contains('trypanosomiasis') ||
            text.contains('sleeping sickness');

      case 'Typhoid fever':
        return _hasIcdPrefix(codes, ['A01.0']) || text.contains('typhoid');

      case 'Yellow fever':
        return _hasIcdPrefix(codes, ['A95']) || text.contains('yellow fever');

      case 'Yaws':
        return _hasIcdPrefix(codes, ['A66']) ||
            text.contains('yaws') ||
            text.contains('treponema pertenue');

      default:
        return false;
    }
  }

  static bool _isLabConfirmed(String condition, Encounter encounter) {
    // 1. Point of care tests
    if (condition.toLowerCase().contains('malaria')) {
      if (encounter.pointOfCare.malariaRdt == 'POSITIVE') return true;
    }

    // 2. Structured investigations
    for (final inv in encounter.investigations) {
      if (inv.status.toUpperCase() == 'RESULTED' && inv.result != null) {
        final res = inv.result!.toUpperCase();
        final isPositive = (res.contains('POS') ||
                res.contains('DETECTED') ||
                res.contains('REACTIVE') ||
                res.contains('CONFIRMED')) &&
            !res.contains('NEG') &&
            !res.contains('NOT');

        if (isPositive) {
          final invName = inv.investigation.toLowerCase();
          final condLower = condition.toLowerCase();
          if (condLower.contains('malaria') &&
              (invName.contains('malaria') ||
                  invName.contains('rdt') ||
                  invName.contains('blood film') ||
                  invName.contains('bf'))) {
            return true;
          }
          if (condLower.contains('cholera') &&
              (invName.contains('cholera') || invName.contains('stool'))) {
            return true;
          }
          if (condLower.contains('covid') &&
              (invName.contains('covid') ||
                  invName.contains('sars') ||
                  invName.contains('pcr'))) {
            return true;
          }
          if (condLower.contains('hepatitis') && invName.contains('hep')) {
            return true;
          }
          if (condLower.contains('hiv') && invName.contains('hiv')) {
            return true;
          }
          if (condLower.contains('typhoid') &&
              (invName.contains('widal') ||
                  invName.contains('typhoid') ||
                  invName.contains('blood culture'))) {
            return true;
          }
          if (condLower.contains('sexually transmitted') &&
              (invName.contains('vdrl') ||
                  invName.contains('rpr') ||
                  invName.contains('syphilis') ||
                  invName.contains('hvs') ||
                  invName.contains('gram'))) {
            return true;
          }
          if (condLower.contains('yellow fever') && invName.contains('yellow')) {
            return true;
          }
          if (condLower.contains('influenza') &&
              (invName.contains('flu') || invName.contains('ili'))) {
            return true;
          }
        }
      }
    }

    // 3. Explicit clinical note / diagnosis designation
    final text = _encounterText(encounter);
    if (text.contains('lab-confirmed') ||
        text.contains('lab confirmed') ||
        text.contains('laboratory confirmed') ||
        text.contains('confirmed by rdt') ||
        text.contains('confirmed by lab') ||
        text.contains('positive rdt')) {
      return true;
    }

    return false;
  }
}
