import 'dart:convert';

import 'package:health_centre_app/gs_domain_common.dart';

import 'reporting_package.dart';

/// Adapter to parse and transform ClinicOS export packages (`dg-clinicos-orgsuite-data`
/// or `gs-clinicos-orgsuite-data`) into typed [ReportingPackage] instances for HealthOS Manager.
class ClinicOsReportAdapter {
  const ClinicOsReportAdapter._();

  /// Parse a JSON string or map exported by ClinicOS into a [ReportingPackage].
  static Result<ReportingPackage, String> parse({
    required dynamic input,
    required EntityId networkId,
    String reportType = 'OPD_MONTHLY',
  }) {
    Map<String, dynamic> data;
    if (input is String) {
      try {
        final decoded = jsonDecode(input);
        if (decoded is! Map<String, dynamic>) {
          return const Failure('Decoded payload is not a valid JSON object');
        }
        data = decoded;
      } catch (e) {
        return Failure('Failed to parse JSON string: $e');
      }
    } else if (input is Map<String, dynamic>) {
      data = input;
    } else if (input is Map) {
      data = Map<String, dynamic>.from(input);
    } else {
      return const Failure('Input must be a JSON string or Map');
    }

    // Check if it is already a direct ReportingPackage JSON payload
    if (data.containsKey('facilityId') &&
        data.containsKey('networkId') &&
        data.containsKey('values')) {
      try {
        final pkg = ReportingPackage.fromJson(data);
        return Success(pkg);
      } catch (e) {
        return Failure('Failed to construct ReportingPackage from JSON: $e');
      }
    }

    // Verify format signature from ClinicOS
    final format = data['format'] as String?;
    final isClinicOsFormat =
        format == 'dg-clinicos-orgsuite-data' ||
        format == 'gs-clinicos-orgsuite-data';

    if (!isClinicOsFormat) {
      return Failure(
        'Unsupported report format "$format". Expected "dg-clinicos-orgsuite-data" or "gs-clinicos-orgsuite-data".',
      );
    }

    // Extract facility identity
    final facilityMap = data['facility'];
    if (facilityMap is! Map) {
      return const Failure(
        'Missing "facility" metadata block in ClinicOS report',
      );
    }

    final facilityCode =
        facilityMap['code']?.toString() ??
        facilityMap['id']?.toString() ??
        facilityMap['name']?.toString();

    if (facilityCode == null || facilityCode.trim().isEmpty) {
      return const Failure(
        'ClinicOS report lacks a valid facility identifier or code',
      );
    }

    // Extract reporting period (e.g. "2026-09")
    final periodStr = data['reportingPeriod']?.toString() ?? '';
    DateTime periodStart;
    DateTime periodEnd;

    try {
      if (periodStr.contains('-')) {
        final parts = periodStr.split('-');
        final year = int.parse(parts[0]);
        final month = int.parse(parts[1]);
        periodStart = DateTime.utc(year, month, 1);
        // Last day of month
        final nextMonth = month == 12 ? 1 : month + 1;
        final nextYear = month == 12 ? year + 1 : year;
        periodEnd = DateTime.utc(nextYear, nextMonth, 0, 23, 59, 59);
      } else {
        final now = DateTime.now().toUtc();
        periodStart = DateTime.utc(now.year, now.month, 1);
        periodEnd = now;
      }
    } catch (_) {
      final now = DateTime.now().toUtc();
      periodStart = DateTime.utc(now.year, now.month, 1);
      periodEnd = now;
    }

    // Extract exported timestamp
    final exportedAtStr = data['exportedAt']?.toString();
    final exportedAt = exportedAtStr != null
        ? (DateTime.tryParse(exportedAtStr)?.toUtc() ?? DateTime.now().toUtc())
        : DateTime.now().toUtc();

    // Extract metrics dictionary
    final rawMetrics = data['metrics'];
    if (rawMetrics is! Map) {
      return const Failure('Missing "metrics" object in ClinicOS report');
    }

    final values = <String, num>{};

    num toNum(dynamic val) {
      if (val is num) return val;
      if (val is String) return num.tryParse(val) ?? 0;
      return 0;
    }

    // Map standardized keys for HealthOS Manager indicators
    if (rawMetrics.containsKey('opdAttendance')) {
      values['opd_attendance'] = toNum(rawMetrics['opdAttendance']);
    }
    if (rawMetrics.containsKey('malariaCases')) {
      values['malaria_cases'] = toNum(rawMetrics['malariaCases']);
    }
    if (rawMetrics.containsKey('admissions')) {
      values['admissions_count'] = toNum(rawMetrics['admissions']);
    }
    if (rawMetrics.containsKey('ancBookings')) {
      values['anc_bookings'] = toNum(rawMetrics['ancBookings']);
    }
    if (rawMetrics.containsKey('stockoutItems')) {
      values['stockout_items'] = toNum(rawMetrics['stockoutItems']);
    }
    if (rawMetrics.containsKey('registeredPatients')) {
      values['registered_patients'] = toNum(rawMetrics['registeredPatients']);
    }
    if (rawMetrics.containsKey('clinicalRecords')) {
      values['clinical_records'] = toNum(rawMetrics['clinicalRecords']);
    }

    // Also preserve any additional dynamic metric keys passed by custom registers
    for (final entry in rawMetrics.entries) {
      final key = entry.key.toString();
      if (!values.containsKey(key)) {
        values[key] = toNum(entry.value);
      }
    }

    // Generate deterministic or random Package ID
    final pkgId = EntityId(
      'PKG-CLINICOS-${facilityCode.trim().replaceAll(' ', '_')}-${periodStr.replaceAll('-', '')}',
    );

    final package = ReportingPackage(
      id: pkgId,
      facilityId: EntityId(facilityCode.trim()),
      networkId: networkId,
      reportType: reportType,
      periodStart: periodStart,
      periodEnd: periodEnd,
      values: values,
      submittedAt: exportedAt,
      submittedByUserId: const EntityId('CLINICOS-CLIENT'),
      provenance: ProvenanceMetadata(
        sourceFacilityId: facilityCode.trim(),
        recordedByUserId: 'CLINICOS-OFFICER',
        recordedAt: exportedAt,
        sourceAppName: 'ClinicOS',
      ),
    );

    return Success(package);
  }
}
