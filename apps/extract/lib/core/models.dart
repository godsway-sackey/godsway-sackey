import 'dart:typed_data';

import 'job_state.dart';

/// Data sensitivity of a document. Medical blocks remote AI by default.
enum SensitivityLevel {
  standard('Standard'),
  confidential('Confidential'),
  medical('Medical / sensitive');

  const SensitivityLevel(this.label);
  final String label;

  static SensitivityLevel fromWire(String? value) => switch (value) {
        'standard' => SensitivityLevel.standard,
        'medical' => SensitivityLevel.medical,
        _ => SensitivityLevel.confidential,
      };
}

/// How a page is turned into records.
enum ExtractionMode {
  table('Table / register', 'table'),
  keyValue('Form fields', 'key_value'),
  plainText('Plain text / notes', 'plain_text');

  const ExtractionMode(this.label, this.wire);
  final String label;
  final String wire;

  static ExtractionMode fromWire(String? value) => ExtractionMode.values
      .firstWhere((m) => m.wire == value, orElse: () => ExtractionMode.table);
}

enum ColumnType {
  text('Text'),
  integer('Whole number'),
  decimal('Decimal number'),
  date('Date'),
  time('Time'),
  boolean('Yes / No');

  const ColumnType(this.label);
  final String label;

  static ColumnType fromWire(String? value) => ColumnType.values
      .firstWhere((t) => t.name == value, orElse: () => ColumnType.text);
}

/// One ordered, typed output column of an [ExtractionProfile].
class ColumnSpec {
  const ColumnSpec({
    required this.key,
    required this.label,
    this.type = ColumnType.text,
    this.required = false,
    this.aliases = const [],
  });

  final String key;
  final String label;
  final ColumnType type;
  final bool required;
  final List<String> aliases;

  /// Lower-cased names that identify this column in a header or form label.
  Iterable<String> get matchNames sync* {
    yield key.toLowerCase().replaceAll('_', ' ');
    yield label.toLowerCase();
    for (final a in aliases) {
      yield a.toLowerCase();
    }
  }

  Map<String, dynamic> toJson() => {
        'key': key,
        'label': label,
        'type': type.name,
        'required': required,
        'aliases': aliases,
      };

  factory ColumnSpec.fromJson(Map<String, dynamic> json) => ColumnSpec(
        key: json['key'] as String,
        label: json['label'] as String,
        type: ColumnType.fromWire(json['type'] as String?),
        required: (json['required'] as bool?) ?? false,
        aliases: ((json['aliases'] as List?) ?? const []).cast<String>(),
      );
}

/// Reusable extraction template (APP_SPEC §3.3).
class ExtractionProfile {
  const ExtractionProfile({
    required this.id,
    required this.label,
    required this.mode,
    required this.columns,
    this.sensitivity = SensitivityLevel.confidential,
    this.instructions = '',
    this.version = 1,
    this.builtIn = false,
  });

  /// Virtual column used by plain-text profiles.
  static const textColumn = ColumnSpec(key: 'text', label: 'Text');

  final String id;
  final String label;
  final ExtractionMode mode;
  final List<ColumnSpec> columns;
  final SensitivityLevel sensitivity;
  final String instructions;
  final int version;
  final bool builtIn;

  /// Columns that records actually carry, in export order.
  List<ColumnSpec> get outputColumns =>
      mode == ExtractionMode.plainText ? const [textColumn] : columns;

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'mode': mode.wire,
        'sensitivity': sensitivity.name,
        'version': version,
        'instructions': instructions,
        'columns': columns.map((c) => c.toJson()).toList(),
      };

  factory ExtractionProfile.fromJson(Map<String, dynamic> json,
          {bool builtIn = false}) =>
      ExtractionProfile(
        id: json['id'] as String,
        label: json['label'] as String,
        mode: ExtractionMode.fromWire(json['mode'] as String?),
        sensitivity: SensitivityLevel.fromWire(json['sensitivity'] as String?),
        instructions: (json['instructions'] as String?) ?? '',
        version: (json['version'] as int?) ?? 1,
        columns: ((json['columns'] as List?) ?? const [])
            .map((c) => ColumnSpec.fromJson(c as Map<String, dynamic>))
            .toList(),
        builtIn: builtIn,
      );
}

/// Captured source. The original bytes are never modified; rotation is a
/// derivative display/OCR setting only.
class SourceDocument {
  SourceDocument({
    required this.id,
    required this.sourceLabel,
    this.originalBytes,
    this.mimeType,
    required this.createdAt,
  });

  final String id;
  final String sourceLabel; // e.g. "Camera photo", "Typed text"
  final Uint8List? originalBytes;
  final String? mimeType;
  final DateTime createdAt;
  int quarterTurns = 0;

  bool get hasImage => originalBytes != null && originalBytes!.isNotEmpty;
}

enum FieldStatus {
  ok('Read'),
  uncertain('Uncertain'),
  unreadable('Unreadable'),
  missing('Missing');

  const FieldStatus(this.label);
  final String label;
}

/// One cell/field of a record: Stage A raw value plus the resolved value.
class ExtractedField {
  ExtractedField({
    required this.key,
    this.rawValue,
    this.value,
    this.status = FieldStatus.ok,
    List<String>? flags,
  }) : flags = flags ?? [];

  final String key;

  /// Value as produced by OCR / transcription. Never overwritten.
  final String? rawValue;

  /// Value after human review. `null` means unknown / blank.
  String? value;
  FieldStatus status;
  final List<String> flags;

  bool get edited => value != rawValue;
}

enum RecordStatus {
  pending('Needs review'),
  edited('Edited – needs accept'),
  accepted('Accepted'),
  rejected('Rejected');

  const RecordStatus(this.label);
  final String label;
}

class ReviewEvent {
  const ReviewEvent({
    required this.at,
    required this.actor,
    required this.action,
    this.detail = '',
  });

  final DateTime at;
  final String actor;
  final String action;
  final String detail;

  Map<String, dynamic> toJson() => {
        'at': at.toUtc().toIso8601String(),
        'actor': actor,
        'action': action,
        if (detail.isNotEmpty) 'detail': detail,
      };
}

class ExtractedRecord {
  ExtractedRecord({
    required this.id,
    required this.sourceRow,
    required this.fields,
    this.page = 1,
    List<String>? warnings,
  }) : warnings = warnings ?? [];

  final String id;
  final int page;
  final int sourceRow;

  /// Fields keyed by column key, in profile column order.
  final Map<String, ExtractedField> fields;
  final List<String> warnings;
  final List<ReviewEvent> history = [];
  RecordStatus status = RecordStatus.pending;
  DateTime? reviewedAt;
  String? reviewedBy;

  bool get needsAttention => fields.values.any((f) =>
      f.status != FieldStatus.ok || f.flags.isNotEmpty);
}

/// One extraction attempt for a document.
class ExtractionJob {
  ExtractionJob({
    required this.id,
    required this.document,
    required this.profile,
    required this.sensitivity,
    required this.createdAt,
  }) : updatedAt = createdAt;

  final String id;
  final SourceDocument document;

  /// Snapshot of the profile used; later profile edits do not alter jobs.
  ExtractionProfile profile;
  SensitivityLevel sensitivity;
  final DateTime createdAt;
  DateTime updatedAt;
  JobState state = JobState.created;

  /// Engine that produced Stage A text (`manual-transcription` when typed).
  String? ocrEngineId;
  DateTime? ocrAt;
  String transcript = '';
  String? lastError;
  final List<String> jobNotes = [];
  final List<ExtractedRecord> records = [];
  final List<ReviewEvent> history = [];

  int get acceptedCount =>
      records.where((r) => r.status == RecordStatus.accepted).length;
  int get rejectedCount =>
      records.where((r) => r.status == RecordStatus.rejected).length;
  int get openCount => records
      .where((r) =>
          r.status == RecordStatus.pending || r.status == RecordStatus.edited)
      .length;

  /// All records have a final human decision and at least one is accepted.
  bool get isFullyReviewed =>
      records.isNotEmpty && openCount == 0 && acceptedCount > 0;

  String get title {
    final d = createdAt;
    String two(int v) => v.toString().padLeft(2, '0');
    return '${profile.label} · ${two(d.day)}/${two(d.month)} ${two(d.hour)}:${two(d.minute)}';
  }
}

enum ExportFormat {
  csv('CSV spreadsheet', 'csv'),
  json('JSON data', 'json'),
  txt('Plain text', 'txt');

  const ExportFormat(this.label, this.extension);
  final String label;
  final String extension;
}

/// Local audit of a disclosure. Never contains exported content.
class ExportEvent {
  const ExportEvent({
    required this.id,
    required this.jobId,
    required this.format,
    required this.at,
    required this.actor,
    required this.recordCount,
    required this.sensitivity,
    required this.destination,
  });

  final String id;
  final String jobId;
  final ExportFormat format;
  final DateTime at;
  final String actor;
  final int recordCount;
  final SensitivityLevel sensitivity;
  final String destination; // e.g. "Clipboard"
  bool get plaintext => true;
}

