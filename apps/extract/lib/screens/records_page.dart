import 'package:flutter/material.dart';
import 'package:gs_brand/gs_brand.dart';
import 'package:gs_ui/gs_ui.dart';
import '../core/extract_store.dart';
import '../core/models.dart';
import 'job_detail_page.dart';
import 'review_page.dart';

class RecordsPage extends StatefulWidget {
  const RecordsPage({super.key, required this.store});
  final ExtractStore store;

  @override
  State<RecordsPage> createState() => _RecordsPageState();
}

class _RecordsPageState extends State<RecordsPage> {
  String _filter = 'all';

  void _confirmDelete(ExtractionJob job) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this extraction?'),
        content: Text('Delete "${job.title}" and its ${job.records.length} records?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              widget.store.deleteJob(job.id);
              Navigator.pop(ctx);
            },
            style: FilledButton.styleFrom(backgroundColor: GsColors.navActiveRed),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final allJobs = widget.store.jobs;
        final filteredJobs = allJobs.where((j) {
          if (_filter == 'needs_review') return j.openCount > 0;
          if (_filter == 'reviewed') return j.isFullyReviewed;
          return true;
        }).toList();

        return Scaffold(
          appBar: AppBar(
            title: const Text('Extracted Records'),
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Filter chips
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    FilterChip(
                      label: Text('All (${allJobs.length})'),
                      selected: _filter == 'all',
                      onSelected: (val) {
                        if (val) setState(() => _filter = 'all');
                      },
                    ),
                    const SizedBox(width: 8),
                    FilterChip(
                      label: Text('Needs Review (${allJobs.where((j) => j.openCount > 0).length})'),
                      selected: _filter == 'needs_review',
                      onSelected: (val) {
                        if (val) setState(() => _filter = 'needs_review');
                      },
                    ),
                    const SizedBox(width: 8),
                    FilterChip(
                      label: Text('Reviewed (${allJobs.where((j) => j.isFullyReviewed).length})'),
                      selected: _filter == 'reviewed',
                      onSelected: (val) {
                        if (val) setState(() => _filter = 'reviewed');
                      },
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              if (filteredJobs.isEmpty)
                GsPanel(
                  padding: const EdgeInsets.all(32),
                  child: Center(
                    child: Column(
                      children: [
                        const Icon(Icons.folder_open_outlined, size: 48, color: GsColors.muted),
                        const SizedBox(height: 12),
                        const Text(
                          'No Document Extractions Found',
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Capture a document photo or enter text to begin extracting data.',
                          style: TextStyle(fontSize: 14, color: GsColors.muted),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                )
              else
                for (final j in filteredJobs) ...[
                  _buildJobCard(j),
                  const SizedBox(height: 12),
                ],

              const SizedBox(height: 32),
              const GsFooter(),
            ],
          ),
        );
      },
    );
  }

  Widget _buildJobCard(ExtractionJob job) {
    Color statusColor;
    String statusText;

    if (job.isFullyReviewed) {
      statusColor = GsColors.emerald;
      statusText = 'Fully Reviewed (${job.acceptedCount} accepted)';
    } else if (job.openCount > 0) {
      statusColor = const Color(0xFFD97706);
      statusText = '${job.openCount} records need review';
    } else {
      statusColor = GsColors.muted;
      statusText = job.state.label;
    }

    return Container(
      decoration: BoxDecoration(
        color: GsColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: GsColors.line),
        boxShadow: const [
          BoxShadow(color: Color(0x0A000000), blurRadius: 4, offset: Offset(0, 2)),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    job.title,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: job.sensitivity == SensitivityLevel.medical
                        ? const Color(0xFFFEF2F2)
                        : GsColors.softTeal,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    job.sensitivity.label,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: job.sensitivity == SensitivityLevel.medical
                          ? GsColors.navActiveRed
                          : GsColors.teal,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Source: ${job.document.sourceLabel} · Template: ${job.profile.label}',
              style: const TextStyle(fontSize: 13, color: GsColors.muted),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: statusColor),
                ),
                const SizedBox(width: 6),
                Text(
                  statusText,
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: statusColor),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(height: 1, color: GsColors.line),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  icon: const Icon(Icons.delete_outline, color: GsColors.muted),
                  tooltip: 'Delete Job',
                  onPressed: () => _confirmDelete(job),
                ),
                Row(
                  children: [
                    OutlinedButton(
                      onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                        builder: (_) => JobDetailPage(store: widget.store, jobId: job.id),
                      )),
                      child: const Text('Details'),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: () {
                        if (job.records.isNotEmpty) {
                          Navigator.of(context).push(MaterialPageRoute<void>(
                            builder: (_) => ReviewPage(store: widget.store, jobId: job.id),
                          ));
                        } else {
                          Navigator.of(context).push(MaterialPageRoute<void>(
                            builder: (_) => JobDetailPage(store: widget.store, jobId: job.id),
                          ));
                        }
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: GsColors.teal,
                        minimumSize: const Size(0, 44),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                      ),
                      child: Text(job.isFullyReviewed ? 'View Records' : 'Review Records'),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
