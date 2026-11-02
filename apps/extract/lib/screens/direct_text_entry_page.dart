import 'package:flutter/material.dart';
import 'package:gs_brand/gs_brand.dart';
import '../core/extract_store.dart';
import '../core/models.dart';
import 'review_page.dart';

/// Dedicated routed full-page form to directly type or paste document text for extraction.
/// Complies with AGENTS.md NO MODAL FORMS rule.
class DirectTextEntryPage extends StatefulWidget {
  const DirectTextEntryPage({
    super.key,
    required this.store,
    required this.selectedProfileId,
    required this.selectedSensitivity,
  });

  final ExtractStore store;
  final String selectedProfileId;
  final SensitivityLevel selectedSensitivity;

  @override
  State<DirectTextEntryPage> createState() => _DirectTextEntryPageState();
}

class _DirectTextEntryPageState extends State<DirectTextEntryPage> {
  final _formKey = GlobalKey<FormState>();
  final _textCtrl = TextEditingController();
  bool _isProcessing = false;

  @override
  void dispose() {
    _textCtrl.dispose();
    super.dispose();
  }

  void _process() {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isProcessing = true);
    final text = _textCtrl.text.trim();

    final job = widget.store.createJob(
      sourceLabel: 'Typed text',
      profileId: widget.selectedProfileId,
      sensitivity: widget.selectedSensitivity,
    );
    widget.store.applyTranscription(job.id, text);

    Navigator.of(context).pushReplacement(MaterialPageRoute<void>(
      builder: (_) => ReviewPage(store: widget.store, jobId: job.id),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Enter Document Text'),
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
                    'Type or paste text directly from the document. Lines will be structured based on your selected extraction template.',
                    style: TextStyle(fontSize: 14, color: GsColors.muted),
                  ),
                  const SizedBox(height: 20),
                  const Text('Document Text *', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _textCtrl,
                    maxLines: 12,
                    autofocus: true,
                    style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
                    decoration: const InputDecoration(
                      hintText: 'e.g. 001 | Ama Mensah | 12/10/2026 | 15.50\n002 | Kwame Osei | 14/10/2026 | 42.00',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) => (v ?? '').trim().isEmpty ? 'Please enter or paste document text' : null,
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
                          onPressed: _isProcessing ? null : _process,
                          style: FilledButton.styleFrom(
                            backgroundColor: GsColors.teal,
                            foregroundColor: Colors.white,
                            minimumSize: const Size(0, 48),
                          ),
                          child: _isProcessing
                              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                              : const Text('Process & Review'),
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
