import 'dart:convert';

import 'package:health_centre_app/gs_reporting_engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('catalog includes ClinicOS OPD and surveillance returns', () {
    final ids = HealthReportingCatalog.entries.map((item) => item.id).toSet();
    expect(
      ids,
      containsAll([
        'outpatient_statement',
        'monthly_morbidity',
        'idsr_weekly',
        'idsr_monthly',
        'nhis_claims',
      ]),
    );
  });

  test('Reports Home catalogue excludes continuous registers', () {
    expect(
      HealthReportingCatalog.reports.every(
        (entry) => entry.category != ReportCategory.register,
      ),
      isTrue,
    );
    expect(HealthReportingCatalog.registers, isNotEmpty);
  });

  test('district summary is aggregate-only JSON', () {
    final definition = HealthReportingCatalog.entries.first;
    final summary =
        jsonDecode(
              ReportExport.districtSummaryJson(
                definition: definition,
                facilityId: 'facility-synthetic',
                period: '2026-10',
                values: const {'attendance': 3},
                generatedAt: DateTime.utc(2026, 10, 11),
              ),
            )
            as Map<String, dynamic>;
    expect(summary['schema'], 'healthos-district-report-summary/v1');
    expect(summary['values'], {'attendance': 3});
    expect(summary.containsKey('patient'), isFalse);
  });

  test('CSV quotes commas and quotes safely', () {
    expect(
      ReportExport.csv([
        {'name': 'A, B', 'note': 'said "ok"'},
      ]),
      '"name","note"\n"A, B","said ""ok"""',
    );
  });
}
