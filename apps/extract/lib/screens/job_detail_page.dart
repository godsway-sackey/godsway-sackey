import 'package:flutter/material.dart';
import 'package:gs_brand/gs_brand.dart';
import 'package:gs_ui/gs_ui.dart';
import '../core/extract_store.dart';
import '../core/models.dart';
import 'manual_transcription_page.dart';
import 'review_page.dart';

class JobDetailPage extends StatefulWidget {
  const JobDetailPage({super.key, required this.store, required this.jobId});
  final ExtractStore store;
  final String jobId;

  @override
  State<JobDetailPage> createState() => _JobDetailPageState();
}

class _JobDetailPageState extends State<JobDetailPage> {
  ExtractionJob get _job => widget.store.job(widget.jobId);
  bool _isRunningOcr = false;

  void _runOcr() async {
    setState(() => _isRunningOcr = true);
    final error = await widget.store.runOcr(widget.jobId);
    if (!mounted) return;
    setState(() => _isRunningOcr = false);

    if (error != null) {
      showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Direct Text Entry'),
          content: Text(error),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('OK'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(ctx);
                _showTranscriptionDialog();
              },
              style: FilledButton.styleFrom(backgroundColor: GsColors.teal),
              child: const Text('Type Text Instead'),
            ),
          ],
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('On-device OCR complete. Ready for review.'),
          backgroundColor: GsColors.emerald,
        ),
      );
    }
  }

  void _showTranscriptionDialog() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ManualTranscriptionPage(
          store: widget.store,
          job: _job,
        ),
      ),
    );
  }

  void _confirmDelete() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Discard this job?'),
        content: const Text('This will delete this job and any unexported records.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Keep Job'),
          ),
          FilledButton(
            onPressed: () {
              widget.store.deleteJob(widget.jobId);
              Navigator.pop(ctx);
              Navigator.pop(context);
            },
            style: FilledButton.styleFrom(backgroundColor: GsColors.navActiveRed),
            child: const Text('Discard'),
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
        final job = _job;
        final doc = job.document;
        final hasImage = doc.hasImage;
        final aiDecision = widget.store.aiDecisionFor(job);

        return Scaffold(
          appBar: AppBar(
            title: Text(job.title, maxLines: 1, overflow: TextOverflow.ellipsis),
            actions: [
              IconButton(
                tooltip: 'Discard Job',
                icon: const Icon(Icons.delete_outline, color: GsColors.muted),
                onPressed: _confirmDelete,
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // State and Sensitivity header card
              GsPanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Status: ${job.state.label}',
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: job.sensitivity == SensitivityLevel.medical
                                ? const Color(0xFFFEF2F2)
                                : GsColors.softTeal,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: job.sensitivity == SensitivityLevel.medical
                                  ? const Color(0xFFFCA5A5)
                                  : GsColors.teal,
                            ),
                          ),
                          child: Text(
                            job.sensitivity.label,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: job.sensitivity == SensitivityLevel.medical
                                  ? GsColors.navActiveRed
                                  : GsColors.teal,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: job.profile.id,
                      decoration: InputDecoration(
                        labelText: 'Extraction Template',
                        filled: true,
                        fillColor: GsColors.canvas,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      items: [
                        for (final p in widget.store.profiles)
                          DropdownMenuItem(value: p.id, child: Text(p.label)),
                      ],
                      onChanged: (id) {
                        if (id != null) widget.store.setProfile(widget.jobId, id);
                      },
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Image / Evidence Preview
              if (hasImage) ...[
                const GsSectionTitle('Document Image Evidence'),
                const SizedBox(height: 8),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.black87,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  height: 240,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      RotatedBox(
                        quarterTurns: doc.quarterTurns,
                        child: Image.memory(
                          doc.originalBytes!,
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) => const Center(
                            child: Icon(Icons.broken_image, color: Colors.white54, size: 48),
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: 8,
                        right: 8,
                        child: FilledButton.tonalIcon(
                          icon: const Icon(Icons.rotate_right, size: 18),
                          label: Text('Rotate (${doc.quarterTurns * 90}°)'),
                          onPressed: () => widget.store.rotateImage(widget.jobId),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Original image bytes are stored unmodified as audit evidence. Rotation is derivative.',
                  style: TextStyle(fontSize: 11, color: GsColors.muted),
                ),
                const SizedBox(height: 16),
              ],

              // Stage A: On-device OCR / Raw Text
              const GsSectionTitle('Stage A: On-Device Text Recognition'),
              const SizedBox(height: 8),

              GsPanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_isRunningOcr) ...[
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.all(20),
                          child: CircularProgressIndicator(color: GsColors.teal),
                        ),
                      ),
                    ] else ...[
                      if (hasImage) ...[
                        FilledButton.icon(
                          icon: const Icon(Icons.document_scanner),
                          label: const Text('Read Text with On-Device OCR'),
                          style: FilledButton.styleFrom(
                            backgroundColor: GsColors.teal,
                            minimumSize: const Size.fromHeight(50),
                          ),
                          onPressed: _runOcr,
                        ),
                        const SizedBox(height: 10),
                      ],
                      OutlinedButton.icon(
                        icon: const Icon(Icons.edit_note, color: GsColors.teal),
                        label: Text(
                          job.transcript.isEmpty ? 'Type / Paste Text Directly' : 'Edit Transcription Text',
                          style: const TextStyle(fontWeight: FontWeight.w700, color: GsColors.teal),
                        ),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                          side: const BorderSide(color: GsColors.teal),
                        ),
                        onPressed: _showTranscriptionDialog,
                      ),
                    ],
                    if (job.transcript.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      const Text(
                        'Extracted / Typed Text:',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: GsColors.muted),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: GsColors.canvas,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: GsColors.line),
                        ),
                        constraints: const BoxConstraints(maxHeight: 140),
                        child: SingleChildScrollView(
                          child: SelectableText(
                            job.transcript,
                            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Stage B: AI Suggestion Gate Notice
              const GsSectionTitle('Stage B: AI Structuring Gate'),
              const SizedBox(height: 8),

              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: GsColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: GsColors.line),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.shield_outlined, color: GsColors.teal, size: 24),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'AI Suggestions: Disabled (Offline Default)',
                            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            aiDecision.userMessage,
                            style: const TextStyle(fontSize: 12, color: GsColors.muted),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Review action
              if (job.records.isNotEmpty) ...[
                FilledButton.icon(
                  icon: const Icon(Icons.fact_check_outlined, size: 22),
                  label: Text('Proceed to Review (${job.records.length} records)'),
                  style: FilledButton.styleFrom(
                    backgroundColor: GsColors.teal,
                    minimumSize: const Size.fromHeight(56),
                  ),
                  onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                    builder: (_) => ReviewPage(store: widget.store, jobId: widget.jobId),
                  )),
                ),
              ],

              const SizedBox(height: 32),
            ],
          ),
        );
      },
    );
  }
}
