import 'dart:convert';

import 'report_catalog.dart';

/// Pure serialization helpers for user-initiated reporting exports.
/// Callers must only pass authorised line-list columns and aggregate values.
abstract final class ReportExport {
  static String csv(List<Map<String, Object?>> rows) {
    if (rows.isEmpty) return '';
    final columns = rows.expand((row) => row.keys).toSet().toList()..sort();
    String escape(Object? value) {
      final text = value?.toString() ?? '';
      return '"${text.replaceAll('"', '""')}"';
    }

    return [
      columns.map(escape).join(','),
      ...rows.map(
        (row) => columns.map((column) => escape(row[column])).join(','),
      ),
    ].join('\n');
  }

  static String districtSummaryJson({
    required ReportDefinition definition,
    required String facilityId,
    required String period,
    required Map<String, num> values,
    required DateTime generatedAt,
  }) => jsonEncode({
    'schema': 'healthos-district-report-summary/v1',
    'reportId': definition.id,
    'formCode': definition.formCode,
    'facilityId': facilityId,
    'period': period,
    'generatedAt': generatedAt.toUtc().toIso8601String(),
    'values': values,
  });
}
