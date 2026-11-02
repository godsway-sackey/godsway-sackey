import 'package:flutter/material.dart';
import 'package:gs_brand/gs_brand.dart';
import '../core/extract_store.dart';
import '../core/models.dart';

/// Dedicated routed full-page form to inspect and edit an extracted table field.
/// Replaces the prohibited modal bottom sheet per AGENTS.md rule 1.
class EditFieldPage extends StatefulWidget {
  const EditFieldPage({
    super.key,
    required this.store,
    required this.jobId,
    required this.record,
    required this.column,
  });

  final ExtractStore store;
  final String jobId;
  final ExtractedRecord record;
  final ColumnSpec column;

  @override
  State<EditFieldPage> createState() => _EditFieldPageState();
}

class _EditFieldPageState extends State<EditFieldPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _valueCtrl;
  late FieldStatus _selectedStatus;

  @override
  void initState() {
    super.initState();
    final field = widget.record.fields[widget.column.key];
    _valueCtrl = TextEditingController(text: field?.value ?? '');
    _selectedStatus = field?.status ?? FieldStatus.ok;
  }

  @override
  void dispose() {
    _valueCtrl.dispose();
    super.dispose();
  }

  void _save() {
    widget.store.updateField(
      widget.jobId,
      widget.record.id,
      widget.column.key,
      _valueCtrl.text,
      status: _selectedStatus,
    );
    Navigator.of(context).pop();
  }

  void _markUnreadable() {
    widget.store.markUnreadable(widget.jobId, widget.record.id, widget.column.key);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final field = widget.record.fields[widget.column.key];

    return Scaffold(
      appBar: AppBar(
        title: Text('Edit ${widget.column.label}'),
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
                  Text(
                    'Row #${widget.record.sourceRow} · Column: ${widget.column.label} (${widget.column.type.label})',
                    style: const TextStyle(fontSize: 14, color: GsColors.muted),
                  ),
                  if (field?.rawValue != null && field!.rawValue!.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: GsColors.surface,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: GsColors.line),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Raw Stage A OCR / Input:',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: GsColors.muted,
                            ),
                          ),
                          const SizedBox(height: 4),
                          SelectableText(
                            field.rawValue!,
                            style: const TextStyle(
                              fontSize: 13,
                              fontFamily: 'monospace',
                              color: GsColors.ink,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  const Text('Reviewed Value', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _valueCtrl,
                    maxLines: widget.column.key == ExtractionProfile.textColumn.key ? 5 : 1,
                    keyboardType: widget.column.type == ColumnType.decimal || widget.column.type == ColumnType.integer
                        ? const TextInputType.numberWithOptions(decimal: true, signed: true)
                        : TextInputType.text,
                    decoration: const InputDecoration(
                      hintText: 'Enter verified value or leave blank for null',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text('Mark Field Status:', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('Normal (Read)'),
                        selected: _selectedStatus == FieldStatus.ok,
                        onSelected: (val) {
                          if (val) setState(() => _selectedStatus = FieldStatus.ok);
                        },
                      ),
                      ChoiceChip(
                        label: const Text('Uncertain [?]'),
                        selected: _selectedStatus == FieldStatus.uncertain,
                        onSelected: (val) {
                          if (val) setState(() => _selectedStatus = FieldStatus.uncertain);
                        },
                      ),
                      ChoiceChip(
                        label: const Text('Illegible / Unreadable'),
                        selected: _selectedStatus == FieldStatus.unreadable,
                        onSelected: (val) {
                          if (val) setState(() => _selectedStatus = FieldStatus.unreadable);
                        },
                      ),
                      ChoiceChip(
                        label: const Text('Missing'),
                        selected: _selectedStatus == FieldStatus.missing,
                        onSelected: (val) {
                          if (val) setState(() => _selectedStatus = FieldStatus.missing);
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 32),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _markUnreadable,
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 48),
                            side: const BorderSide(color: GsColors.navActiveRed),
                            foregroundColor: GsColors.navActiveRed,
                          ),
                          child: const Text('Set Unreadable'),
                        ),
                      ),
                      const SizedBox(width: 12),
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
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton(
                          onPressed: _save,
                          style: FilledButton.styleFrom(
                            backgroundColor: GsColors.teal,
                            foregroundColor: Colors.white,
                            minimumSize: const Size(0, 48),
                          ),
                          child: const Text('Save Field'),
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
