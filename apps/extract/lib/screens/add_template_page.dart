import 'package:flutter/material.dart';
import 'package:gs_brand/gs_brand.dart';
import '../core/extract_store.dart';
import '../core/models.dart';
import '../features/profiles/profile_repository.dart';

/// Dedicated routed full-page form to configure and save a new Extraction Template.
/// Strictly enforces AGENTS.md NO MODAL FORMS rule.
class AddTemplatePage extends StatefulWidget {
  const AddTemplatePage({super.key, required this.store});

  final ExtractStore store;

  @override
  State<AddTemplatePage> createState() => _AddTemplatePageState();
}

class _AddTemplatePageState extends State<AddTemplatePage> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _colNameCtrl = TextEditingController();
  ExtractionMode _selectedMode = ExtractionMode.table;
  SensitivityLevel _selectedSensitivity = SensitivityLevel.confidential;
  ColumnType _newColType = ColumnType.text;
  bool _isAddingColumn = false;

  final List<ColumnSpec> _columns = [
    const ColumnSpec(key: 'col_1', label: 'Item Name', type: ColumnType.text),
    const ColumnSpec(key: 'col_2', label: 'Quantity', type: ColumnType.integer),
  ];

  @override
  void dispose() {
    _nameCtrl.dispose();
    _colNameCtrl.dispose();
    super.dispose();
  }

  void _addColumn() {
    final label = _colNameCtrl.text.trim();
    if (label.isEmpty) return;
    final key = ProfileRepository.keyFromLabel(label);
    setState(() {
      _columns.add(ColumnSpec(key: key, label: label, type: _newColType));
      _colNameCtrl.clear();
      _newColType = ColumnType.text;
      _isAddingColumn = false;
    });
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;

    final errors = widget.store.addProfile(
      label: _nameCtrl.text.trim(),
      mode: _selectedMode,
      columns: _columns,
      sensitivity: _selectedSensitivity,
    );

    if (errors.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(backgroundColor: GsColors.navActiveRed, content: Text(errors.first)),
      );
    } else {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Template created successfully.'),
          backgroundColor: GsColors.emerald,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Extraction Template'),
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
                    'Define extraction schema, columnar layouts, and privacy sensitivity levels for structured batch processing.',
                    style: TextStyle(fontSize: 14, color: GsColors.muted),
                  ),
                  const SizedBox(height: 24),
                  const Text('Template Name *', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _nameCtrl,
                    decoration: const InputDecoration(
                      hintText: 'e.g. Inventory Count Sheet',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) => (v ?? '').trim().isEmpty ? 'Please enter a template name' : null,
                  ),
                  const SizedBox(height: 20),
                  const Text('Extraction Mode *', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<ExtractionMode>(
                    initialValue: _selectedMode,
                    decoration: const InputDecoration(border: OutlineInputBorder()),
                    items: [
                      for (final m in ExtractionMode.values)
                        DropdownMenuItem(value: m, child: Text(m.label)),
                    ],
                    onChanged: (m) {
                      if (m != null) setState(() => _selectedMode = m);
                    },
                  ),
                  const SizedBox(height: 20),
                  const Text('Data Sensitivity Level *', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<SensitivityLevel>(
                    initialValue: _selectedSensitivity,
                    decoration: const InputDecoration(border: OutlineInputBorder()),
                    items: [
                      for (final s in SensitivityLevel.values)
                        DropdownMenuItem(value: s, child: Text(s.label)),
                    ],
                    onChanged: (s) {
                      if (s != null) setState(() => _selectedSensitivity = s);
                    },
                  ),
                  if (_selectedMode != ExtractionMode.plainText) ...[
                    const SizedBox(height: 28),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Columns (${_columns.length}) *',
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                        ),
                        if (!_isAddingColumn)
                          TextButton.icon(
                            icon: const Icon(Icons.add, size: 18),
                            label: const Text('Add Column'),
                            onPressed: () => setState(() => _isAddingColumn = true),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (_isAddingColumn)
                      Container(
                        padding: const EdgeInsets.all(16),
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          color: GsColors.surface,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: GsColors.teal),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('New Column Details', style: TextStyle(fontWeight: FontWeight.w700)),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _colNameCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Column Label *',
                                hintText: 'e.g. Unit Cost',
                                border: OutlineInputBorder(),
                              ),
                            ),
                            const SizedBox(height: 12),
                            DropdownButtonFormField<ColumnType>(
                              initialValue: _newColType,
                              decoration: const InputDecoration(
                                labelText: 'Data Type',
                                border: OutlineInputBorder(),
                              ),
                              items: [
                                for (final t in ColumnType.values)
                                  DropdownMenuItem(value: t, child: Text(t.label)),
                              ],
                              onChanged: (t) {
                                if (t != null) setState(() => _newColType = t);
                              },
                            ),
                            const SizedBox(height: 16),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                TextButton(
                                  onPressed: () => setState(() {
                                    _isAddingColumn = false;
                                    _colNameCtrl.clear();
                                  }),
                                  child: const Text('Cancel'),
                                ),
                                const SizedBox(width: 8),
                                FilledButton(
                                  onPressed: _addColumn,
                                  style: FilledButton.styleFrom(backgroundColor: GsColors.teal),
                                  child: const Text('Save Column'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    for (var i = 0; i < _columns.length; i++)
                      Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                          side: const BorderSide(color: GsColors.line),
                        ),
                        child: ListTile(
                          title: Text(_columns[i].label, style: const TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: Text('Key: ${_columns[i].key} · Type: ${_columns[i].type.label}'),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline, size: 20),
                            onPressed: () => setState(() => _columns.removeAt(i)),
                          ),
                        ),
                      ),
                  ],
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
                          onPressed: _save,
                          style: FilledButton.styleFrom(
                            backgroundColor: GsColors.teal,
                            foregroundColor: Colors.white,
                            minimumSize: const Size(0, 48),
                          ),
                          child: const Text('Save Template'),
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
