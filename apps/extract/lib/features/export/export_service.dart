import 'dart:convert';

import '../../core/models.dart';

class ExportNotAllowed implements Exception {
  const ExportNotAllowed(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Plaintext export builders (APP_SPEC §9). Only **accepted** records are
/// exported. Output is built in memory; writing/sharing is a separate,
/// explicit user action.
class ExportService {
  const ExportService();

  static const schemaVersion = '1.0';
  static const appId = 'soos.open_extract';

  /// Formats that make sense for a job's mode.
  static List<ExportFormat> formatsFor(ExtractionMode mode) => switch (mode) {
        ExtractionMode.plainText => const [ExportFormat.txt, ExportFormat.json],
        _ => const [ExportFormat.csv, ExportFormat.json],
      };

  String build(ExtractionJob job, ExportFormat format, {DateTime? now}) {
    if (!job.isFullyReviewed) {
      throw const ExportNotAllowed(
          'Review every record first. Accept or reject each one before exporting.');
    }
    if (!formatsFor(job.profile.mode).contains(format)) {
      throw ExportNotAllowed('${format.label} is not available for ${job.profile.mode.label}.');
    }
    return switch (format) {
      ExportFormat.csv => toCsv(job),
      ExportFormat.json => toJson(job, now: now ?? DateTime.now()),
      ExportFormat.txt => toTxt(job),
    };
  }

  List<ExtractedRecord> _accepted(ExtractionJob job) =>
      job.records.where((r) => r.status == RecordStatus.accepted).toList();

  // -------------------------------------------------------------------- CSV

  /// RFC 4180 CSV, UTF-8, CRLF line endings, fixed column order.
  String toCsv(ExtractionJob job) {
    final cols = job.profile.outputColumns;
    final lines = <String>[
      cols.map((c) => csvCell(c.label, ColumnType.text)).join(','),
      for (final r in _accepted(job))
        cols.map((c) => csvCell(r.fields[c.key]?.value ?? '', c.type)).join(','),
    ];
    return '${lines.join('\r\n')}\r\n';
  }

  static final _numeric = RegExp(r'^[+-]?\d+(\.\d+)?$');

  /// Escapes one cell and neutralises spreadsheet formula injection: text
  /// starting with `= + - @`, tab or CR is prefixed with an apostrophe.
  /// Plain numbers in numeric columns (e.g. `-5.00`) are left intact.
  static String csvCell(String value, ColumnType type) {
    var v = value;
    final numericOk = (type == ColumnType.decimal || type == ColumnType.integer) &&
        _numeric.hasMatch(v);
    if (v.isNotEmpty && !numericOk && '=+-@\t\r'.contains(v[0])) {
      v = "'$v";
    }
    final needsQuotes = v.contains(RegExp(r'[",\r\n]')) || v.startsWith(' ') || v.endsWith(' ');
    return needsQuotes ? '"${v.replaceAll('"', '""')}"' : v;
  }

  // ------------------------------------------------------------------- JSON

  String toJson(ExtractionJob job, {required DateTime now}) {
    final cols = job.profile.outputColumns;
    final data = {
      'schema_version': schemaVersion,
      'app': appId,
      'exported_at': now.toUtc().toIso8601String(),
      'data_sensitivity': job.sensitivity.name,
      'job': {
        'id': job.id,
        'document_id': job.document.id,
        'profile_id': job.profile.id,
        'profile_version': job.profile.version,
        'mode': job.profile.mode.wire,
        'ocr_engine': job.ocrEngineId,
        'ai_used': false,
        'review_status': 'reviewed',
      },
      'columns': [
        for (final c in cols) {'key': c.key, 'label': c.label, 'type': c.type.name},
      ],
      'records': [
        for (final r in _accepted(job))
          {
            'id': r.id,
            'page': r.page,
            'source_row': r.sourceRow,
            'status': 'accepted',
            'reviewed_at': r.reviewedAt?.toUtc().toIso8601String(),
            'fields': {
              for (final c in cols) c.key: r.fields[c.key]?.value,
            },
            'field_status': {
              for (final c in cols)
                if ((r.fields[c.key]?.status ?? FieldStatus.ok) != FieldStatus.ok)
                  c.key: r.fields[c.key]!.status.name,
            },
            'warnings': [
              ...r.warnings,
              for (final f in r.fields.values) ...f.flags.map((x) => '${f.key}: $x'),
            ],
          },
      ],
      'security_note':
          'Plaintext export. This file is not encrypted once it leaves openExtract.',
    };
    return const JsonEncoder.withIndent('  ').convert(data);
  }

  // -------------------------------------------------------------------- TXT

  /// Reviewed transcription only, paragraphs separated by a blank line.
  /// Line breaks inside a paragraph are preserved.
  String toTxt(ExtractionJob job) {
    final key = ExtractionProfile.textColumn.key;
    final paragraphs = _accepted(job)
        .map((r) => r.fields[key]?.value ?? '')
        .where((t) => t.trim().isNotEmpty)
        .toList();
    return '${paragraphs.join('\n\n')}\n';
  }

  /// Generic default file name; no personal data in names.
  static String suggestedFileName(ExtractionJob job, ExportFormat format) {
    final d = job.createdAt;
    String two(int v) => v.toString().padLeft(2, '0');
    return 'openextract_${d.year}${two(d.month)}${two(d.day)}_${two(d.hour)}${two(d.minute)}.${format.extension}';
  }
}

