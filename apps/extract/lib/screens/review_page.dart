import 'package:flutter/material.dart';
import 'package:gs_brand/gs_brand.dart';
import 'package:gs_ui/gs_ui.dart';
import '../core/extract_store.dart';
import '../core/models.dart';
import 'edit_field_page.dart';
import 'exports_page.dart';

class ReviewPage extends StatefulWidget {
  const ReviewPage({super.key, required this.store, required this.jobId});
  final ExtractStore store;
  final String jobId;

  @override
  State<ReviewPage> createState() => _ReviewPageState();
}

class _ReviewPageState extends State<ReviewPage> {
  ExtractionJob get _job => widget.store.job(widget.jobId);

  void _editField(ExtractedRecord record, ColumnSpec column) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => EditFieldPage(
          store: widget.store,
          jobId: widget.jobId,
          record: record,
          column: column,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final job = _job;
        final columns = job.profile.outputColumns;

        return Scaffold(
          appBar: AppBar(
            title: Text(
              'Review: ${job.profile.label}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            actions: [
              if (job.isFullyReviewed)
                TextButton.icon(
                  icon: const Icon(Icons.share_outlined, color: GsColors.teal),
                  label: const Text(
                    'Export',
                    style: TextStyle(fontWeight: FontWeight.w700, color: GsColors.teal),
                  ),
                  onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                    builder: (_) => ExportsPage(store: widget.store, initialJobId: job.id),
                  )),
                ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Progress banner
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: job.isFullyReviewed ? const Color(0xFFECFDF5) : GsColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: job.isFullyReviewed ? GsColors.emerald : GsColors.line,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          job.isFullyReviewed
                              ? 'All Records Reviewed'
                              : 'Review Every Record',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: job.isFullyReviewed ? GsColors.emerald : GsColors.ink,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: GsColors.softTeal,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Text(
                            job.sensitivity.label,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: GsColors.teal,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${job.acceptedCount} accepted · ${job.rejectedCount} rejected · ${job.openCount} pending review',
                      style: const TextStyle(fontSize: 14, color: GsColors.muted),
                    ),
                    if (job.isFullyReviewed) ...[
                      const SizedBox(height: 10),
                      FilledButton.icon(
                        icon: const Icon(Icons.download_outlined, size: 20),
                        label: const Text('Export Verified Records Now'),
                        style: FilledButton.styleFrom(
                          backgroundColor: GsColors.emerald,
                          minimumSize: const Size.fromHeight(44),
                        ),
                        onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                          builder: (_) => ExportsPage(store: widget.store, initialJobId: job.id),
                        )),
                      ),
                    ],
                  ],
                ),
              ),

              if (job.jobNotes.isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFBEB),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFFCD34D)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Reconstruction Notes:',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFFB45309),
                        ),
                      ),
                      const SizedBox(height: 4),
                      for (final note in job.jobNotes)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 2),
                          child: Text(
                            '• $note',
                            style: const TextStyle(fontSize: 12, color: Color(0xFF92400E)),
                          ),
                        ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 16),
              const GsSectionTitle('Extracted Records'),
              const SizedBox(height: 8),

              if (job.records.isEmpty)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Text(
                      'No records found. Please check Stage A text.',
                      style: TextStyle(color: GsColors.muted, fontSize: 15),
                    ),
                  ),
                )
              else
                for (var i = 0; i < job.records.length; i++)
                  _buildRecordCard(job.records[i], columns, i + 1),

              const SizedBox(height: 16),
              OutlinedButton.icon(
                icon: const Icon(Icons.add, color: GsColors.teal),
                label: const Text(
                  'Add Missing Record',
                  style: TextStyle(fontWeight: FontWeight.w700, color: GsColors.teal),
                ),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(50),
                  side: const BorderSide(color: GsColors.teal),
                ),
                onPressed: () {
                  final newRec = widget.store.addRecord(widget.jobId);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Added new row #${newRec.sourceRow}')),
                  );
                },
              ),
              const SizedBox(height: 32),
            ],
          ),
        );
      },
    );
  }

  Widget _buildRecordCard(ExtractedRecord record, List<ColumnSpec> columns, int displayIndex) {
    Color cardBorder;
    Color statusBg;
    Color statusFg;
    String statusLabel;

    switch (record.status) {
      case RecordStatus.accepted:
        cardBorder = GsColors.emerald;
        statusBg = const Color(0xFFECFDF5);
        statusFg = GsColors.emerald;
        statusLabel = 'Accepted';
        break;
      case RecordStatus.rejected:
        cardBorder = GsColors.line;
        statusBg = const Color(0xFFF1F5F9);
        statusFg = GsColors.muted;
        statusLabel = 'Rejected';
        break;
      case RecordStatus.edited:
        cardBorder = GsColors.blue;
        statusBg = const Color(0xFFEFF6FF);
        statusFg = GsColors.blue;
        statusLabel = 'Edited';
        break;
      case RecordStatus.pending:
        cardBorder = const Color(0xFFF59E0B);
        statusBg = const Color(0xFFFFFBEB);
        statusFg = const Color(0xFFD97706);
        statusLabel = 'Needs Review';
        break;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: GsColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: cardBorder, width: record.status == RecordStatus.accepted ? 2 : 1),
        boxShadow: const [
          BoxShadow(color: Color(0x0A000000), blurRadius: 4, offset: Offset(0, 2)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Row header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: GsColors.canvas,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(11)),
              border: const Border(bottom: BorderSide(color: GsColors.line)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Row #$displayIndex (Source: ${record.sourceRow})',
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: statusBg,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    statusLabel,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: statusFg,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Warnings if any
          if (record.warnings.isNotEmpty)
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFBEB),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: const Color(0xFFFCD34D)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final w in record.warnings)
                    Text('⚠️ $w', style: const TextStyle(fontSize: 12, color: Color(0xFFB45309))),
                ],
              ),
            ),

          // Fields list
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final col in columns) ...[
                  _buildFieldTile(record, col),
                  if (col != columns.last) const Divider(height: 12, color: GsColors.line),
                ],
              ],
            ),
          ),

          // Action row
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: GsColors.line)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (record.status == RecordStatus.accepted || record.status == RecordStatus.rejected) ...[
                  TextButton.icon(
                    icon: const Icon(Icons.refresh, size: 16),
                    label: const Text('Reopen'),
                    onPressed: () => widget.store.reopenRecord(widget.jobId, record.id),
                  ),
                ] else ...[
                  OutlinedButton.icon(
                    icon: const Icon(Icons.close, size: 16, color: GsColors.muted),
                    label: const Text('Reject', style: TextStyle(color: GsColors.muted)),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: GsColors.line),
                      minimumSize: const Size(90, 38),
                    ),
                    onPressed: () => widget.store.rejectRecord(widget.jobId, record.id),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    icon: const Icon(Icons.check, size: 16),
                    label: const Text('Accept'),
                    style: FilledButton.styleFrom(
                      backgroundColor: GsColors.emerald,
                      minimumSize: const Size(96, 38),
                    ),
                    onPressed: () => widget.store.acceptRecord(widget.jobId, record.id),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFieldTile(ExtractedRecord record, ColumnSpec col) {
    final field = record.fields[col.key];
    final value = field?.value;
    final isUnreadable = field?.status == FieldStatus.unreadable;
    final isUncertain = field?.status == FieldStatus.uncertain;
    final isMissing = field?.status == FieldStatus.missing;

    return InkWell(
      onTap: () => _editField(record, col),
      borderRadius: BorderRadius.circular(6),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 110,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    col.label,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: GsColors.muted,
                    ),
                  ),
                  Text(
                    col.type.label,
                    style: const TextStyle(fontSize: 10, color: GsColors.muted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (isUnreadable)
                    const Text(
                      '[Illegible / Unreadable]',
                      style: TextStyle(
                        fontSize: 14,
                        fontStyle: FontStyle.italic,
                        color: GsColors.navActiveRed,
                        fontWeight: FontWeight.w600,
                      ),
                    )
                  else if (isMissing)
                    const Text(
                      '[Empty / Missing]',
                      style: TextStyle(
                        fontSize: 14,
                        fontStyle: FontStyle.italic,
                        color: GsColors.muted,
                      ),
                    )
                  else
                    Text(
                      value ?? '',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: isUncertain ? const Color(0xFFD97706) : GsColors.ink,
                      ),
                    ),
                  if (field?.flags != null && field!.flags.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        field.flags.join(', '),
                        style: const TextStyle(fontSize: 11, color: Color(0xFFD97706)),
                      ),
                    ),
                  if (field?.rawValue != null && field!.rawValue != field.value)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        'Raw: "${field.rawValue}"',
                        style: const TextStyle(fontSize: 11, color: GsColors.muted),
                      ),
                    ),
                ],
              ),
            ),
            const Icon(Icons.edit_outlined, size: 18, color: GsColors.teal),
          ],
        ),
      ),
    );
  }
}

