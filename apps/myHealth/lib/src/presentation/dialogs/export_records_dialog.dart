import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/diary_entry.dart';
import '../../models/health_record.dart';
import '../../models/resource_expense.dart';
import '../../services/myhealth_service.dart';
import '../../theme/gs_brand.dart';
import '../../utils/file_download.dart';

/// Modal dialog for exporting myHealth records in CSV or JSON format with
/// explicit personal vs de-identified modes and re-identification warnings (Doc 06 §6.4).
class ExportRecordsDialog extends StatefulWidget {
  final MyHealthService service;

  const ExportRecordsDialog({super.key, required this.service});

  static Future<void> show(BuildContext context, MyHealthService service) {
    return showDialog<void>(
      context: context,
      builder: (_) => ExportRecordsDialog(service: service),
    );
  }

  @override
  State<ExportRecordsDialog> createState() => _ExportRecordsDialogState();
}

class _ExportRecordsDialogState extends State<ExportRecordsDialog> {
  String _format = 'json'; // 'json' or 'csv'
  String _mode = 'personal'; // 'personal' or 'deidentified'

  bool _includeCheckins = true;
  bool _includeExpenses = true;
  bool _includeRecords = true;

  bool _showPreview = false;
  String? _generatedContent;
  String? _generatedFilename;

  List<DiaryEntry> _checkins = [];
  List<ResourceExpense> _expenses = [];
  List<HealthRecord> _records = [];

  @override
  void initState() {
    super.initState();
    _checkins = widget.service.getDiaryEntries();
    _expenses = widget.service.getResourceExpenses();
    _records = widget.service.getRecords();
    _generateExportPayload();
  }

  void _generateExportPayload() {
    final isDeidentified = _mode == 'deidentified';
    final profile = widget.service.getMasterPatientProfile();
    final subjectId = isDeidentified
        ? 'PSEUDO-${(profile?.profileUuid.value ?? "ANON").hashCode.abs().toString().padLeft(6, "0")}'
        : (profile?.profileUuid.value ?? 'SELF');

    if (_format == 'json') {
      final exportData = <String, dynamic>{
        'metadata': {
          'exportType': isDeidentified
              ? 'de-identified-research-export'
              : 'personal-records-export',
          'exportedAt': DateTime.now().toUtc().toIso8601String(),
          'subjectId': subjectId,
          'schemaVersion': 'v1.0',
          if (isDeidentified)
            'reidentificationNotice':
                'Longitudinal personal health series remain distinctive. Masking names or IDs does not guarantee anonymity if matched with external timelines or events (Doc 06 §6.4).',
          if (!isDeidentified && profile != null) ...{
            'patientName': profile.fullName,
            if (profile.phoneNumber != null) 'phoneNumber': profile.phoneNumber,
            'universalHealthId': profile.profileUuid.value,
          },
        },
        if (_includeCheckins)
          'dailyCheckins': _checkins.map((c) {
            return {
              'timestamp': isDeidentified
                  ? c.timestamp.toIso8601String().substring(0, 10) // date only
                  : c.timestamp.toIso8601String(),
              'category': c.category,
              'mood': c.mood,
              'systolicBp': c.systolicBp,
              'diastolicBp': c.diastolicBp,
              'heartRate': c.heartRate,
              'bloodGlucose': c.bloodGlucose,
              'temperature': c.temperature,
              'sleepHours': c.sleepHours,
              'activityMinutes': c.activityMinutes,
              if (!isDeidentified) 'notes': c.notes,
              'isPatientEntered': c.isPatientEntered,
            };
          }).toList(),
        if (_includeExpenses)
          'resourceExpenses': _expenses.map((e) {
            return {
              'recordedAt': isDeidentified
                  ? e.recordedAt.toIso8601String().substring(0, 10)
                  : e.recordedAt.toIso8601String(),
              'category': e.category,
              'quantity': e.quantity,
              'unit': e.unit,
              'currency': e.currency,
              'cashOutlayMinor': e.cashOutlayMinor,
              'costStatus': e.costStatus,
              'payer': e.payer,
              'isEstimate': e.isEstimate,
              'isExplicitZero': e.isExplicitZero,
              if (!isDeidentified) 'notes': e.notes,
            };
          }).toList(),
        if (_includeRecords)
          'clinicalRecords': _records.map((r) {
            return {
              'id': isDeidentified ? 'REC-MASKED' : r.id.value,
              'title': r.title,
              'recordType': r.type.code,
              'recordedAt': isDeidentified
                  ? r.date.toIso8601String().substring(0, 10)
                  : r.date.toIso8601String(),
              'facility': isDeidentified
                  ? 'Masked Facility'
                  : r.provenance.sourceFacilityId,
              if (!isDeidentified) 'details': r.details,
            };
          }).toList(),
      };

      _generatedContent = const JsonEncoder.withIndent('  ').convert(exportData);
      _generatedFilename = isDeidentified
          ? 'myhealth_research_export_${subjectId.toLowerCase()}.json'
          : 'myhealth_personal_records_${DateTime.now().millisecondsSinceEpoch}.json';
    } else {
      // CSV Format
      final buffer = StringBuffer();
      if (isDeidentified) {
        buffer.writeln(
          '# WARNING: Longitudinal health series remain distinctive. Masking names does not guarantee complete anonymity.',
        );
      }

      if (_includeCheckins) {
        buffer.writeln('# DATASET: DAILY_CHECKINS');
        buffer.writeln(
          'timestamp,category,mood,systolicBp,diastolicBp,heartRate,bloodGlucose,temperature,sleepHours,activityMinutes${isDeidentified ? "" : ",notes"}',
        );
        for (final c in _checkins) {
          final ts = isDeidentified
              ? c.timestamp.toIso8601String().substring(0, 10)
              : c.timestamp.toIso8601String();
          final noteCol = isDeidentified
              ? ''
              : ',"${c.notes.replaceAll('"', '""')}"';
          buffer.writeln(
            '$ts,${c.category},${c.mood},${c.systolicBp ?? ""},${c.diastolicBp ?? ""},${c.heartRate ?? ""},${c.bloodGlucose ?? ""},${c.temperature ?? ""},${c.sleepHours ?? ""},${c.activityMinutes ?? ""}$noteCol',
          );
        }
        buffer.writeln();
      }

      if (_includeExpenses) {
        buffer.writeln('# DATASET: RESOURCE_EXPENSES');
        buffer.writeln(
          'recordedAt,category,quantity,unit,currency,cashOutlayMinor,costStatus,payer,isEstimate,isExplicitZero${isDeidentified ? "" : ",notes"}',
        );
        for (final e in _expenses) {
          final ts = isDeidentified
              ? e.recordedAt.toIso8601String().substring(0, 10)
              : e.recordedAt.toIso8601String();
          final noteCol = isDeidentified
              ? ''
              : ',"${e.notes.replaceAll('"', '""')}"';
          buffer.writeln(
            '$ts,${e.category},${e.quantity},${e.unit},${e.currency},${e.cashOutlayMinor},${e.costStatus},${e.payer},${e.isEstimate},${e.isExplicitZero}$noteCol',
          );
        }
        buffer.writeln();
      }

      if (_includeRecords) {
        buffer.writeln('# DATASET: CLINICAL_RECORDS');
        buffer.writeln('recordedAt,title,recordType,sourceFacility');
        for (final r in _records) {
          final ts = isDeidentified
              ? r.date.toIso8601String().substring(0, 10)
              : r.date.toIso8601String();
          final fac = isDeidentified
              ? 'Masked Facility'
              : r.provenance.sourceFacilityId;
          buffer.writeln(
            '$ts,"${r.title.replaceAll('"', '""')}",${r.type.code},"$fac"',
          );
        }
      }

      _generatedContent = buffer.toString();
      _generatedFilename = isDeidentified
          ? 'myhealth_research_export_${subjectId.toLowerCase()}.csv'
          : 'myhealth_personal_records_${DateTime.now().millisecondsSinceEpoch}.csv';
    }
  }

  Future<void> _downloadOrCopy() async {
    final content = _generatedContent;
    final filename = _generatedFilename;
    if (content == null || filename == null) return;

    final downloaded = await downloadJsonFile(filename, content);
    if (!mounted) return;

    if (downloaded) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Saved $filename successfully.'),
          backgroundColor: Colors.teal.shade800,
        ),
      );
    } else {
      await Clipboard.setData(ClipboardData(text: content));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$filename copied to clipboard!'),
          backgroundColor: Colors.teal.shade800,
        ),
      );
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final brand = context.gsBrand;

    return AlertDialog(
      title: Row(
        children: [
          Icon(Icons.file_download_outlined, color: brand.primary),
          const SizedBox(width: 8),
          const Expanded(child: Text('Export Records (CSV / JSON)')),
        ],
      ),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Export your personal medical summaries, observations, and care expenses for data portability or external research sharing.',
                style: TextStyle(fontSize: 13, height: 1.35),
              ),
              const SizedBox(height: 14),

              // Format selector: JSON vs CSV
              const Text(
                'File Format:',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(
                    value: 'json',
                    label: Text('JSON Format'),
                    icon: Icon(Icons.code, size: 16),
                  ),
                  ButtonSegment(
                    value: 'csv',
                    label: Text('CSV Format'),
                    icon: Icon(Icons.table_chart_outlined, size: 16),
                  ),
                ],
                selected: {_format},
                onSelectionChanged: (set) {
                  setState(() {
                    _format = set.first;
                    _generateExportPayload();
                  });
                },
              ),
              const SizedBox(height: 16),

              // Mode selector: Personal vs De-identified
              const Text(
                'Export Privacy Mode:',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(
                    value: 'personal',
                    label: Text('Personal (Full)'),
                    icon: Icon(Icons.person_outline, size: 16),
                  ),
                  ButtonSegment(
                    value: 'deidentified',
                    label: Text('De-identified'),
                    icon: Icon(Icons.security, size: 16),
                  ),
                ],
                selected: {_mode},
                onSelectionChanged: (set) {
                  setState(() {
                    _mode = set.first;
                    _generateExportPayload();
                  });
                },
              ),
              const SizedBox(height: 6),
              Text(
                _mode == 'personal'
                    ? 'Includes full identifiers, personal notes, and exact timestamps for personal backups.'
                    : 'Masks names and IDs, coarsens timestamps, strips free-text notes for study sharing.',
                style: const TextStyle(fontSize: 11.5, color: Colors.grey),
              ),

              // Re-identification Risk Notice (Doc 06 §6.4)
              if (_mode == 'deidentified') ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.amber.shade50,
                    border: Border.all(color: Colors.amber.shade600),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.warning_amber_rounded, size: 20, color: Colors.amber.shade900),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Notice on Re-identification (Doc 06 §6.4): Longitudinal personal health records and observation sequences remain distinctive. Masking your name does not guarantee total anonymity if combined with external records or dates.',
                          style: TextStyle(fontSize: 11.5, color: Colors.amber.shade900, height: 1.35),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),

              // Categories to include
              const Text(
                'Datasets to Include:',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold),
              ),
              CheckboxListTile(
                title: Text('Daily Check-ins & Vitals (${_checkins.length} entries)', style: const TextStyle(fontSize: 12.5)),
                value: _includeCheckins,
                visualDensity: VisualDensity.compact,
                onChanged: (val) {
                  setState(() {
                    _includeCheckins = val ?? true;
                    _generateExportPayload();
                  });
                },
              ),
              CheckboxListTile(
                title: Text('Care Outlays & Resource Expenses (${_expenses.length} records)', style: const TextStyle(fontSize: 12.5)),
                value: _includeExpenses,
                visualDensity: VisualDensity.compact,
                onChanged: (val) {
                  setState(() {
                    _includeExpenses = val ?? true;
                    _generateExportPayload();
                  });
                },
              ),
              CheckboxListTile(
                title: Text('Clinical Records & Screenings (${_records.length} items)', style: const TextStyle(fontSize: 12.5)),
                value: _includeRecords,
                visualDensity: VisualDensity.compact,
                onChanged: (val) {
                  setState(() {
                    _includeRecords = val ?? true;
                    _generateExportPayload();
                  });
                },
              ),

              const SizedBox(height: 10),
              TextButton.icon(
                onPressed: () => setState(() => _showPreview = !_showPreview),
                icon: Icon(_showPreview ? Icons.expand_less : Icons.preview_outlined, size: 18),
                label: Text(_showPreview ? 'Hide Preview' : 'Preview Export Data'),
              ),
              if (_showPreview && _generatedContent != null) ...[
                const SizedBox(height: 8),
                Container(
                  height: 140,
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    border: Border.all(color: Colors.grey.shade400),
                  ),
                  child: SingleChildScrollView(
                    child: Text(
                      _generatedContent!,
                      style: const TextStyle(fontFamily: 'monospace', fontSize: 11),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton.icon(
          onPressed: (_includeCheckins || _includeExpenses || _includeRecords)
              ? _downloadOrCopy
              : null,
          icon: const Icon(Icons.download, size: 18),
          label: const Text('Download / Export'),
        ),
      ],
    );
  }
}
