import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gs_brand/gs_brand.dart';
import 'package:gs_storage/gs_storage.dart';
import 'package:gs_ui/gs_ui.dart';
import '../services/data_portability_service.dart';

class DataExportSection {
  const DataExportSection({
    required this.title,
    required this.description,
    required this.onExportCsv,
    this.filenameSlug,
  });

  final String title;
  final String description;
  final String Function() onExportCsv;
  final String? filenameSlug;
}

class GsDataPortabilityView extends StatefulWidget {
  const GsDataPortabilityView({
    super.key,
    required this.exportSections,
    this.onImportMembersCsv,
    this.overviewDescription =
        'Export authorized records into standard CSV files for offline reporting, or preview and validate CSV imports before committing.',
    this.importTitle = 'Import People (CSV)',
    this.importInstructions =
        'Choose a UTF-8 CSV file or paste CSV content with headers: Name, Phone, Address, Type',
    this.importHint =
        'Name,Phone,Address,Type\nKwame Mensah,024 478 9900,Accra Central,Member',
    this.entityPluralLabel = 'People',
    this.onDetectDuplicates,
    this.previewRowFormatter,
  });

  final List<DataExportSection> exportSections;
  final int Function(List<Map<String, String>> rows)? onImportMembersCsv;
  final String overviewDescription;
  final String importTitle;
  final String importInstructions;
  final String importHint;
  final String entityPluralLabel;
  final List<String> Function(List<Map<String, String>> rows)? onDetectDuplicates;
  final String Function(Map<String, String> row)? previewRowFormatter;

  @override
  State<GsDataPortabilityView> createState() => _GsDataPortabilityViewState();
}

class _GsDataPortabilityViewState extends State<GsDataPortabilityView> {
  final TextEditingController _importCtrl = TextEditingController();
  List<Map<String, String>>? _parsedImport;
  List<String> _duplicateWarnings = const [];
  String? _importError;
  int? _importSuccessCount;

  @override
  void dispose() {
    _importCtrl.dispose();
    super.dispose();
  }

  String _slugify(String input) => input
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
      .replaceAll(RegExp(r'^-+|-+$'), '');

  void _downloadCsv(DataExportSection section) {
    final csv = section.onExportCsv();
    final date = DateTime.now().toIso8601String().split('T').first;
    final slug = section.filenameSlug ?? _slugify(section.title);
    final filename = '$slug-$date.csv';
    final downloaded = GsFileIO.downloadTextFile(
      filename: filename,
      content: csv,
      mimeType: 'text/csv;charset=utf-8',
    );
    if (!downloaded) {
      Clipboard.setData(ClipboardData(text: csv));
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: GsColors.emerald,
        content: Text(
          downloaded
              ? 'Downloaded $filename'
              : '${section.title} copied to clipboard as CSV.',
        ),
      ),
    );
  }

  Future<void> _pickCsvFile() async {
    final picked = await GsFileIO.pickTextFile(accept: '.csv,text/csv,.txt');
    if (picked == null || !mounted) return;
    setState(() {
      _importCtrl.text = picked.content;
      _importError = null;
    });
    _parseImport();
  }

  void _parseImport() {
    final text = _importCtrl.text.trim();
    if (text.isEmpty) {
      setState(() {
        _importError = 'Choose a CSV file or paste CSV rows with a header line.';
        _parsedImport = null;
      });
      return;
    }
    final rows = GsDataPortabilityService.parseCsv(text);
    if (rows.isEmpty) {
      setState(() {
        _importError =
            'No data rows found. Ensure line 1 has column headers and line 2+ has values.';
        _parsedImport = null;
      });
      return;
    }
    final duplicates =
        widget.onDetectDuplicates?.call(rows) ?? const <String>[];
    setState(() {
      _importError = null;
      _parsedImport = rows;
      _duplicateWarnings = duplicates;
      _importSuccessCount = null;
    });
  }

  void _cancelImportPreview() {
    setState(() {
      _parsedImport = null;
      _duplicateWarnings = const [];
      _importError = null;
    });
  }

  void _applyImport() {
    if (_parsedImport == null ||
        _parsedImport!.isEmpty ||
        widget.onImportMembersCsv == null) {
      return;
    }
    final count = widget.onImportMembersCsv!(_parsedImport!);
    setState(() {
      _importSuccessCount = count;
      _parsedImport = null;
      _duplicateWarnings = const [];
      _importCtrl.clear();
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: GsColors.emerald,
        content: Text(
          'Imported $count ${widget.entityPluralLabel.toLowerCase()} records.',
        ),
      ),
    );
  }

  String _defaultFormatRow(Map<String, String> row) {
    if (widget.previewRowFormatter != null) {
      return widget.previewRowFormatter!(row);
    }
    final entries = row.entries
        .where((e) => e.value.trim().isNotEmpty)
        .take(4)
        .map((e) => '${e.key}: ${e.value}')
        .join(' · ');
    return entries.isEmpty ? '(Empty row)' : entries;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Data Import & Export')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          GsPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.upload_file, color: GsColors.teal),
                    SizedBox(width: 8),
                    Text(
                      'Data Portability',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: GsColors.ink,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  widget.overviewDescription,
                  style: const TextStyle(fontSize: 14, color: GsColors.muted),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Available Exports (CSV)',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: GsColors.ink,
            ),
          ),
          const SizedBox(height: 8),
          ...widget.exportSections.map(
            (section) => Container(
              margin: const EdgeInsets.only(bottom: 12),
              child: GsPanel(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    const CircleAvatar(
                      backgroundColor: GsColors.softTeal,
                      foregroundColor: GsColors.teal,
                      child: Icon(Icons.table_chart_outlined, size: 20),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            section.title,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: GsColors.ink,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            section.description,
                            style: const TextStyle(
                              fontSize: 12,
                              color: GsColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (GsFileIO.supportsBrowserFileDownload)
                      IconButton(
                        tooltip: 'Download CSV File',
                        icon: const Icon(
                          Icons.file_download_outlined,
                          color: GsColors.teal,
                        ),
                        onPressed: () => _downloadCsv(section),
                      ),
                    IconButton(
                      tooltip: 'Copy CSV to Clipboard',
                      icon: const Icon(Icons.copy, color: GsColors.teal),
                      onPressed: () {
                        final csv = section.onExportCsv();
                        Clipboard.setData(ClipboardData(text: csv));
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              '${section.title} copied to clipboard as CSV.',
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (widget.onImportMembersCsv != null) ...[
            const SizedBox(height: 16),
            Text(
              widget.importTitle,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: GsColors.ink,
              ),
            ),
            const SizedBox(height: 8),
            GsPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.importInstructions,
                    style: const TextStyle(fontSize: 13, color: GsColors.muted),
                  ),
                  const SizedBox(height: 10),
                  if (GsFileIO.supportsBrowserFileDownload) ...[
                    OutlinedButton.icon(
                      onPressed: _pickCsvFile,
                      icon: const Icon(Icons.folder_open_outlined, size: 18),
                      label: const Text('Select CSV File'),
                    ),
                    const SizedBox(height: 10),
                  ],
                  TextField(
                    controller: _importCtrl,
                    maxLines: 4,
                    decoration: InputDecoration(
                      hintText: widget.importHint,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      contentPadding: const EdgeInsets.all(12),
                    ),
                  ),
                  if (_importError != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      _importError!,
                      style: const TextStyle(
                        color: GsColors.navActiveRed,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: _parseImport,
                    icon: const Icon(Icons.preview_outlined, size: 18),
                    label: const Text('Preview & Check Duplicates'),
                  ),
                  if (_parsedImport != null) ...[
                    const SizedBox(height: 14),
                    Text(
                      'Detected columns: ${_parsedImport!.first.keys.join(", ")}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: GsColors.muted,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Parsed ${_parsedImport!.length} rows for review:',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    ..._parsedImport!.take(5).map(
                          (row) => Text(
                            '• ${_defaultFormatRow(row)}',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                    if (_parsedImport!.length > 5)
                      Text(
                        '...and ${_parsedImport!.length - 5} more rows',
                        style: const TextStyle(
                          fontSize: 12,
                          color: GsColors.muted,
                        ),
                      ),
                    if (_duplicateWarnings.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFFBEB),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFFFCD34D)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Duplicate notice (${_duplicateWarnings.length} potential matches will be skipped):',
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF92400E),
                              ),
                            ),
                            const SizedBox(height: 4),
                            ..._duplicateWarnings.take(4).map(
                                  (w) => Text(
                                    '• $w',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Color(0xFF92400E),
                                    ),
                                  ),
                                ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 12,
                      runSpacing: 8,
                      children: [
                        FilledButton.icon(
                          onPressed: _applyImport,
                          icon: const Icon(Icons.check, size: 18),
                          label: Text(
                            'Confirm Import (${_parsedImport!.length} ${widget.entityPluralLabel})',
                          ),
                        ),
                        OutlinedButton(
                          onPressed: _cancelImportPreview,
                          child: const Text('Cancel Import'),
                        ),
                      ],
                    ),
                  ],
                  if (_importSuccessCount != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      '✓ Added $_importSuccessCount new ${widget.entityPluralLabel.toLowerCase()} records.',
                      style: const TextStyle(
                        color: GsColors.emerald,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// Backward compatibility aliases
typedef SoosDataPortabilityView = GsDataPortabilityView;
