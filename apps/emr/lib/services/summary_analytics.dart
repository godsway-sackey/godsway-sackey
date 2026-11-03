import 'package:csv/csv.dart';
import '../data/models.dart';

/// Generic descriptive summaries of the records currently available locally.
/// No statutory reporting, clinical interpretation or completeness guarantee.
enum SummaryPeriod { thisMonth, previousMonth, allTime }

extension SummaryPeriodLabel on SummaryPeriod {
  String get label => switch (this) {
    SummaryPeriod.thisMonth => 'This month',
    SummaryPeriod.previousMonth => 'Previous month',
    SummaryPeriod.allTime => 'All available data',
  };
}

class SummarySnapshot {
  const SummarySnapshot({
    required this.period,
    required this.entries,
    required this.registers,
    required this.programCounts,
    required this.registerCounts,
    required this.distinctPatientCount,
  });

  final SummaryPeriod period;
  final List<RegisterEntry> entries;
  final int registers;
  final Map<String, int> programCounts;
  final Map<String, int> registerCounts;
  final int distinctPatientCount;
  int get entryCount => entries.length;

  static SummarySnapshot fromData({
    required List<RegisterEntry> entries,
    required List<RegisterDef> registers,
    required SummaryPeriod period,
    DateTime? now,
  }) {
    final today = now ?? DateTime.now();
    DateTime? start;
    DateTime? end;
    if (period == SummaryPeriod.thisMonth) {
      start = DateTime(today.year, today.month);
      end = DateTime(today.year, today.month + 1);
    } else if (period == SummaryPeriod.previousMonth) {
      start = DateTime(today.year, today.month - 1);
      end = DateTime(today.year, today.month);
    }
    final included = entries.where((e) {
      if (e.isDeleted) return false;
      if (start != null && e.timestamp.isBefore(start)) return false;
      if (end != null && !e.timestamp.isBefore(end)) return false;
      return true;
    }).toList();
    final programCounts = <String, int>{};
    final registerCounts = <String, int>{};
    for (final entry in included) {
      final program = entry.programTag.isEmpty ? 'General' : entry.programTag;
      programCounts[program] = (programCounts[program] ?? 0) + 1;
      registerCounts[entry.registerId] =
          (registerCounts[entry.registerId] ?? 0) + 1;
    }
    final patientIds = included
        .map((e) => e.patientId?.trim())
        .whereType<String>()
        .where((id) => id.isNotEmpty)
        .toSet();
    return SummarySnapshot(
      period: period,
      entries: List.unmodifiable(included),
      registers: registers.length,
      programCounts: Map.unmodifiable(programCounts),
      registerCounts: Map.unmodifiable(registerCounts),
      distinctPatientCount: patientIds.length,
    );
  }

  String toCsv(List<RegisterDef> registers) {
    final rows = <List<dynamic>>[
      ['REPORT', 'Register activity summary'],
      ['PERIOD', period.label],
      ['TOTAL_ENTRIES', entryCount],
      ['DISTINCT_LINKED_PATIENTS', distinctPatientCount],
      ['CONFIGURED_REGISTERS', this.registers],
      [],
      ['PROGRAM', 'ENTRIES'],
      for (final entry in programCounts.entries.toList()
          ..sort((a, b) => a.key.compareTo(b.key)))
        [entry.key, entry.value],
      [],
      ['REGISTER', 'ENTRIES'],
      for (final register in registers)
        [register.name, registerCounts[register.id] ?? 0],
      [],
      ['NOTICE', 'Descriptive local-data summary; not a certified or regulatory report.'],
    ];
    return const ListToCsvConverter().convert(rows);
  }
}
