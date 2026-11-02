import 'package:flutter/material.dart';
import 'package:gs_brand/gs_brand.dart';
import '../data/church_demo_store.dart';

/// Dedicated full-page form for recording an audited reversal of a cashbook entry.
/// Strictly complies with AGENTS.md NO MODAL FORMS rule.
class ReverseEntryPage extends StatefulWidget {
  const ReverseEntryPage({
    super.key,
    required this.store,
    required this.entry,
  });

  final ChurchDemoStore store;
  final CashEntry entry;

  @override
  State<ReverseEntryPage> createState() => _ReverseEntryPageState();
}

class _ReverseEntryPageState extends State<ReverseEntryPage> {
  final _formKey = GlobalKey<FormState>();
  final _reasonCtrl = TextEditingController();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _reasonCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSubmitting = true);
    Navigator.of(context).pop(_reasonCtrl.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final entry = widget.entry;
    final formattedAmount = widget.store.formatCurrency(entry.amountMinor);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Reverse Financial Entry'),
        leading: BackButton(onPressed: () => Navigator.pop(context)),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 580),
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: GsColors.softCrimson,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: GsColors.crimson.withValues(alpha: 0.3)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.warning_amber_rounded, color: GsColors.navActiveRed),
                            SizedBox(width: 8),
                            Text(
                              'Audited Reversal',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 16,
                                color: GsColors.navActiveRed,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'This action creates an audited offsetting counter-entry for ${entry.category} ($formattedAmount) in the permanent ledger. The original entry remains intact.',
                          style: const TextStyle(fontSize: 14, color: GsColors.ink, height: 1.4),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Entry ID: ${entry.id} • Date: ${entry.date.toIso8601String().substring(0, 10)}',
                          style: const TextStyle(fontSize: 12, color: GsColors.muted),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),
                  const Text(
                    'Reversal Reason *',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _reasonCtrl,
                    maxLines: 3,
                    autofocus: true,
                    decoration: const InputDecoration(
                      hintText: 'e.g. Entered wrong amount on receipt #402',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) {
                      final trimmed = (v ?? '').trim();
                      if (trimmed.isEmpty) {
                        return 'Please enter a reason for the audit log.';
                      }
                      if (trimmed.length < 5) {
                        return 'Please provide a clear reason (at least 5 characters).';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 32),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _isSubmitting ? null : () => Navigator.pop(context),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 48),
                            side: const BorderSide(color: GsColors.line),
                          ),
                          child: const Text('Cancel'),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: _isSubmitting ? null : _submit,
                          style: FilledButton.styleFrom(
                            backgroundColor: GsColors.navActiveRed,
                            foregroundColor: Colors.white,
                            minimumSize: const Size(0, 48),
                          ),
                          icon: const Icon(Icons.undo, size: 18),
                          label: const Text('Confirm Reversal'),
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
