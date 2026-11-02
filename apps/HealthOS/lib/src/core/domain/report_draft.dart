import 'package:meta/meta.dart';

enum ReportStatus {
  draft('DRAFT'),
  needsReview('NEEDS_REVIEW'),
  reviewed('REVIEWED'),
  exported('EXPORTED');

  final String code;
  const ReportStatus(this.code);
}

@immutable
class ReportField {
  final String key;
  final String label;
  final dynamic value;
  final bool isVerified;
  final String? warning;
  final String? sourceRegister;

  const ReportField({
    required this.key,
    required this.label,
    required this.value,
    this.isVerified = true,
    this.warning,
    this.sourceRegister,
  });

  Map<String, dynamic> toJson() => {
        'key': key,
        'label': label,
        'value': value,
        'isVerified': isVerified,
        if (warning != null) 'warning': warning,
        if (sourceRegister != null) 'sourceRegister': sourceRegister,
      };

  factory ReportField.fromJson(Map<String, dynamic> json) => ReportField(
        key: json['key'] as String,
        label: json['label'] as String,
        value: json['value'],
        isVerified: json['isVerified'] as bool? ?? true,
        warning: json['warning'] as String?,
        sourceRegister: json['sourceRegister'] as String?,
      );
}

@immutable
class ReportDraft {
  final String id;
  final String title;
  final String formCode;
  final String period; // e.g. "2026-10"
  final DateTime generatedAt;
  final String generatedByWorkerId;
  final ReportStatus status;
  final List<ReportField> fields;
  final List<String> unmappedGaps;

  const ReportDraft({
    required this.id,
    required this.title,
    required this.formCode,
    required this.period,
    required this.generatedAt,
    required this.generatedByWorkerId,
    this.status = ReportStatus.draft,
    required this.fields,
    this.unmappedGaps = const [],
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'formCode': formCode,
        'period': period,
        'generatedAt': generatedAt.toIso8601String(),
        'generatedByWorkerId': generatedByWorkerId,
        'status': status.code,
        'fields': fields.map((f) => f.toJson()).toList(),
        'unmappedGaps': unmappedGaps,
      };

  factory ReportDraft.fromJson(Map<String, dynamic> json) => ReportDraft(
        id: json['id'] as String,
        title: json['title'] as String,
        formCode: json['formCode'] as String,
        period: json['period'] as String,
        generatedAt: DateTime.tryParse(json['generatedAt'] as String? ?? '') ??
            DateTime.now(),
        generatedByWorkerId: json['generatedByWorkerId'] as String,
        status: ReportStatus.values.firstWhere(
          (s) => s.code == json['status'],
          orElse: () => ReportStatus.draft,
        ),
        fields: (json['fields'] as List<dynamic>? ?? [])
            .map((f) => ReportField.fromJson(Map<String, dynamic>.from(f as Map)))
            .toList(),
        unmappedGaps: (json['unmappedGaps'] as List<dynamic>? ?? [])
            .map((g) => g.toString())
            .toList(),
      );
}

