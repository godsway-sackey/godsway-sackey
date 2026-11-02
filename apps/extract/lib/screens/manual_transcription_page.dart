import 'package:flutter/material.dart';
import 'package:gs_brand/gs_brand.dart';
import '../core/extract_store.dart';
import '../core/models.dart';
import 'review_page.dart';

/// Dedicated routed full-page form to manually edit or paste raw transcript lines for a job.
/// Complies with AGENTS.md NO MODAL FORMS rule.
class ManualTranscriptionPage extends StatefulWidget {
  const ManualTranscriptionPage({
    super.key,
    required this.store,
    required this.job,
  });

  final ExtractStore store;
  final ExtractionJob job;

  @override
  State<ManualTranscriptionPage> createState() => _ManualTranscriptionPageState();
}

class _ManualTranscriptionPageState extends State<ManualTranscriptionPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _textCtrl;
  bool _isApplying = false;

  @override
  void initState() {
    super.initState();
    _textCtrl = TextEditingController(text: widget.job.transcript);
  }

  @override
  void dispose() {
    _textCtrl.dispose();
    super.dispose();
  }

  void _apply() {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isApplying = true);
    final text = _textCtrl.text;
    widget.store.applyTranscription(widget.job.id, text);

    Navigator.of(context).pushReplacement(MaterialPageRoute<void>(
      builder: (_) => ReviewPage(store: widget.store, jobId: widget.job.id),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Manual Transcription'),
        leading: BackButton(onPressed: () => Navigator.pop(context)),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  const Text(
                    'Type or paste lines from the document. Separate columns with vertical bar (|) or tab characters.',
                    style: TextStyle(fontSize: 14, color: GsColors.muted),
                  ),
                  const SizedBox(height: 20),
                  const Text('Document Transcript *', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _textCtrl,
                    maxLines: 14,
                    autofocus: true,
                    style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
                    decoration: const InputDecoration(
                      hintText: 'e.g. 001 | Ama Mensah | 12/10/2026 | 15.50',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) => (v ?? '').trim().isEmpty ? 'Please enter transcription lines' : null,
                  ),
                  const SizedBox(height: 32),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(context),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 48),
                            side: const BorderSide(color: GsColors.line),
                          ),
                          child: const Text('Cancel'),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: FilledButton(
                          onPressed: _isApplying ? null : _apply,
                          style: FilledButton.styleFrom(
                            backgroundColor: GsColors.teal,
                            foregroundColor: Colors.white,
                            minimumSize: const Size(0, 48),
                          ),
                          child: _isApplying
                              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                              : const Text('Apply & Review'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
