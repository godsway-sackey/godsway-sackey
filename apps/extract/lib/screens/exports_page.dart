import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gs_brand/gs_brand.dart';
import 'package:gs_ui/gs_ui.dart';
import '../core/extract_store.dart';
import '../core/models.dart';
import '../features/export/export_service.dart';

class ExportsPage extends StatefulWidget {
  const ExportsPage({super.key, required this.store, this.initialJobId});
  final ExtractStore store;
  final String? initialJobId;

  @override
  State<ExportsPage> createState() => _ExportsPageState();
}

class _ExportsPageState extends State<ExportsPage> {
  String? _selectedJobId;
  ExportFormat _selectedFormat = ExportFormat.csv;
  String? _previewContent;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _selectedJobId = widget.initialJobId;
    _updateSelection();
  }

  void _updateSelection() {
    final exportable = widget.store.exportableJobs;
    if (_selectedJobId == null || !exportable.any((j) => j.id == _selectedJobId)) {
      _selectedJobId = exportable.isNotEmpty ? exportable.first.id : null;
    }

    if (_selectedJobId != null) {
      final job = widget.store.job(_selectedJobId!);
      final validFormats = ExportService.formatsFor(job.profile.mode);
      if (!validFormats.contains(_selectedFormat)) {
        _selectedFormat = validFormats.first;
      }
      try {
        _previewContent = widget.store.buildExport(_selectedJobId!, _selectedFormat);
        _errorMessage = null;
      } catch (e) {
        _previewContent = null;
        _errorMessage = e.toString();
      }
    } else {
      _previewContent = null;
      _errorMessage = null;
    }
  }

  void _copyToClipboard() {
    if (_selectedJobId == null || _previewContent == null) return;
    final job = widget.store.job(_selectedJobId!);

    Clipboard.setData(ClipboardData(text: _previewContent!));
    widget.store.recordExport(
      _selectedJobId!,
      _selectedFormat,
      destination: 'Clipboard',
    );

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Copied ${job.acceptedCount} records (${_selectedFormat.label}) to Clipboard.',
        ),
        backgroundColor: GsColors.emerald,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        _updateSelection();
        final exportable = widget.store.exportableJobs;
        final events = widget.store.exportEvents;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Data Exports'),
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (exportable.isEmpty) ...[
                GsPanel(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      const Icon(Icons.inventory_2_outlined, size: 48, color: GsColors.muted),
                      const SizedBox(height: 12),
                      const Text(
                        'No Reviewed Jobs Ready to Export',
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Only jobs with all records reviewed (accepted or rejected) can be exported. Capture or review records first.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 14, color: GsColors.muted),
                      ),
                    ],
                  ),
                ),
              ] else ...[
                // Job selection card
                GsPanel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Select Reviewed Job to Export:',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: GsColors.muted),
                      ),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        initialValue: _selectedJobId,
                        isExpanded: true,
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: GsColors.canvas,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: const BorderSide(color: GsColors.line),
                          ),
                        ),
                        items: [
                          for (final j in exportable)
                            DropdownMenuItem(
                              value: j.id,
                              child: Text(
                                '${j.profile.label} (${j.acceptedCount} accepted) - ${j.title}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: (id) {
                          setState(() {
                            _selectedJobId = id;
                            _updateSelection();
                          });
                        },
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Export Format:',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: GsColors.muted),
                      ),
                      const SizedBox(height: 8),
                      if (_selectedJobId != null) ...[
                        Wrap(
                          spacing: 8,
                          children: [
                            for (final fmt in ExportService.formatsFor(widget.store.job(_selectedJobId!).profile.mode))
                              ChoiceChip(
                                label: Text(fmt.label),
                                selected: _selectedFormat == fmt,
                                onSelected: (val) {
                                  if (val) {
                                    setState(() {
                                      _selectedFormat = fmt;
                                      _updateSelection();
                                    });
                                  }
                                },
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: 14),

                // Plaintext disclosure warning
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF2F2),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFFECACA)),
                  ),
                  child: const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.warning_amber_rounded, color: GsColors.navActiveRed, size: 20),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Plaintext Disclosure Boundary: Plaintext files leave the vault and are not encrypted on disk. Ensure your export destination is safe and authorized.',
                          style: TextStyle(fontSize: 12, color: Color(0xFF991B1B)),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // Live Preview
                const GsSectionTitle('Output Preview'),
                const SizedBox(height: 8),

                if (_errorMessage != null)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(_errorMessage!, style: const TextStyle(color: GsColors.navActiveRed)),
                  )
                else if (_previewContent != null) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: GsColors.surface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: GsColors.line),
                    ),
                    constraints: const BoxConstraints(maxHeight: 240),
                    child: SingleChildScrollView(
                      child: SelectableText(
                        _previewContent!,
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 12,
                          color: GsColors.ink,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    icon: const Icon(Icons.copy_outlined, size: 20),
                    label: Text('Copy ${_selectedFormat.label} to Clipboard'),
                    style: FilledButton.styleFrom(
                      backgroundColor: GsColors.teal,
                      minimumSize: const Size.fromHeight(52),
                    ),
                    onPressed: _copyToClipboard,
                  ),
                ],
              ],

              const SizedBox(height: 28),

              // Export Audit Trail
              const GsSectionTitle('Export Audit History'),
              const SizedBox(height: 8),

              if (events.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Text('No export events recorded yet in this session.', style: TextStyle(color: GsColors.muted)),
                )
              else
                GsPanel(
                  padding: EdgeInsets.zero,
                  child: ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: events.length,
                    separatorBuilder: (_, __) => const Divider(height: 1, color: GsColors.line),
                    itemBuilder: (context, i) {
                      final ev = events[i];
                      return ListTile(
                        dense: true,
                        leading: const Icon(Icons.history_edu_outlined, color: GsColors.teal),
                        title: Text(
                          '${ev.format.extension.toUpperCase()} Export (${ev.recordCount} records)',
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                        ),
                        subtitle: Text(
                          'Dest: ${ev.destination} · ${ev.at.toLocal().toString().split(".")[0]} · By: ${ev.actor}',
                          style: const TextStyle(fontSize: 11, color: GsColors.muted),
                        ),
                      );
                    },
                  ),
                ),

              const SizedBox(height: 32),
              const GsFooter(),
            ],
          ),
        );
      },
    );
  }
}
