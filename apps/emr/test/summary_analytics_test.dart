import 'package:flutter_test/flutter_test.dart';
import 'package:soos_emr/data/models.dart';
import 'package:soos_emr/services/summary_analytics.dart';

void main() {
  final register = RegisterDef(
    id: 'reg_sample',
    name: 'Sample Register',
    patientLinked: true,
    programTag: 'General',
    fields: [],
  );

  test('time filters count only included non-deleted local records', () {
    final entries = [
      RegisterEntry(
        registerId: 'reg_sample',
        programTag: 'General',
        patientId: 'p1',
        timestamp: DateTime(2026, 11, 1),
      ),
      RegisterEntry(
        registerId: 'reg_sample',
        programTag: 'General',
        patientId: 'p1',
        timestamp: DateTime(2026, 10, 29),
      ),
      RegisterEntry(
        registerId: 'reg_sample',
        programTag: 'General',
        patientId: 'p2',
        timestamp: DateTime(2026, 11, 2),
        isDeleted: true,
      ),
    ];
    final current = SummarySnapshot.fromData(
      entries: entries, registers: [register],
      period: SummaryPeriod.thisMonth, now: DateTime(2026, 11, 3),
    );
    final previous = SummarySnapshot.fromData(
      entries: entries, registers: [register],
      period: SummaryPeriod.previousMonth, now: DateTime(2026, 11, 3),
    );
    final all = SummarySnapshot.fromData(
      entries: entries, registers: [register],
      period: SummaryPeriod.allTime, now: DateTime(2026, 11, 3),
    );
    expect(current.entryCount, 1);
    expect(previous.entryCount, 1);
    expect(all.entryCount, 2);
    expect(current.distinctPatientCount, 1);
    expect(current.programCounts['General'], 1);
    expect(current.registerCounts['reg_sample'], 1);
  });

  test('CSV contains generic aggregated counts and no patient identifiers', () {
    final snapshot = SummarySnapshot.fromData(
      entries: [
        RegisterEntry(
          registerId: 'reg_sample',
          programTag: 'General',
          patientId: 'private-patient-id',
          timestamp: DateTime(2026, 11, 2),
        ),
      ],
      registers: [register],
      period: SummaryPeriod.allTime,
    );
    final csv = snapshot.toCsv([register]);
    expect(csv.contains('TOTAL_ENTRIES,1'), isTrue);
    expect(csv.contains('Sample Register'), isTrue);
    expect(csv.contains('private-patient-id'), isFalse);
    expect(csv.contains('not a certified or regulatory report'), isTrue);
  });
}
