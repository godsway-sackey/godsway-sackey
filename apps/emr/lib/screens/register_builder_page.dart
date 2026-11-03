import 'package:flutter/material.dart';
import 'package:gs_brand/gs_brand.dart';
import '../data/emr_store.dart';
import '../data/models.dart';
import '../services/xlsform_service.dart';
import 'add_field_page.dart';
import 'import_xlsform_page.dart';

class RegisterBuilderPage extends StatefulWidget {
  final EmrStore store;
  final RegisterDef? initialRegister;

  const RegisterBuilderPage({
    super.key,
    required this.store,
    this.initialRegister,
  });

  @override
  State<RegisterBuilderPage> createState() => _RegisterBuilderPageState();
}

class _RegisterBuilderPageState extends State<RegisterBuilderPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  String _programTag = 'CUSTOM';
  bool _patientLinked = true;
  List<RegisterField> _fields = [];

  final List<String> _programTags = [
    'OPD',
    'MCH',
    'EPI',
    'Nutrition',
    'FP',
    'HTC',
    'ART',
    'TB',
    'Malaria',
    'NTD',
    'Lab',
    'Pharmacy',
    'Coverage',
    'Referrals',
    'CHO',
    'Surveillance',
    'Logistics',
    'CUSTOM',
  ];

  @override
  void initState() {
    super.initState();
    if (widget.initialRegister != null) {
      final r = widget.initialRegister!;
      _nameCtrl.text = r.name;
      _descCtrl.text = r.description ?? '';
      _programTag = r.programTag;
      _patientLinked = r.patientLinked;
      _fields = List.from(r.fields);
    } else {
      _fields = [
        RegisterField(
          registerId: 'temp',
          fieldKey: 'visit_date',
          label: 'Visit Date',
          type: FieldType.date,
          required: true,
          sortOrder: 0,
        ),
        RegisterField(
          registerId: 'temp',
          fieldKey: 'clinical_notes',
          label: 'Clinical Notes',
          type: FieldType.text,
          required: false,
          sortOrder: 1,
        ),
      ];
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.initialRegister != null;

    return Scaffold(
      backgroundColor: GsColors.canvas,
      appBar: AppBar(
        title: Text(isEditing ? 'Edit Register' : 'Register Studio Builder', style: const TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: const Icon(Icons.file_upload_outlined),
            tooltip: 'Import XLSForm CSV',
            onPressed: _showImportDialog,
          ),
          IconButton(
            icon: const Icon(Icons.file_download_outlined),
            tooltip: 'Export XLSForm CSV',
            onPressed: _showExportDialog,
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Register Meta Card
              Material(
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  side: BorderSide(color: Colors.grey.shade200),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                    TextFormField(
                      controller: _nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Register Name *',
                        hintText: 'e.g. Hypertension & Diabetes Register',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'Name is required' : null,
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _descCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Description / Clinical Purpose',
                        hintText: 'e.g. Monthly NCD screening, glucose monitoring, and medication review.',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            value: _programTag,
                            decoration: const InputDecoration(
                              labelText: 'Program Tag',
                              border: OutlineInputBorder(),
                            ),
                            items: _programTags.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
                            onChanged: (val) {
                              if (val != null) setState(() => _programTag = val);
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Patient Linked', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                            value: _patientLinked,
                            activeColor: GsColors.crimson,
                            onChanged: (val) => setState(() => _patientLinked = val),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
              const SizedBox(height: 20),

              // Fields Section Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Form Fields (${_fields.length})',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: GsColors.ink),
                  ),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Add Field'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: GsColors.crimson,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    ),
                    onPressed: _showAddFieldDialog,
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Fields List
              if (_fields.isEmpty)
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: const Center(child: Text('No fields added yet. Tap "Add Field" to define form inputs.')),
                )
              else
                ReorderableListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _fields.length,
                  onReorder: (oldIndex, newIndex) {
                    setState(() {
                      if (newIndex > oldIndex) newIndex--;
                      final item = _fields.removeAt(oldIndex);
                      _fields.insert(newIndex, item);
                    });
                  },
                  itemBuilder: (context, idx) {
                    final f = _fields[idx];
                    return Material(
                      key: ValueKey(f.fieldKey + idx.toString()),
                      color: Colors.white,
                      shape: RoundedRectangleBorder(
                        side: BorderSide(color: Colors.grey.shade200),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: ListTile(
                        leading: const Icon(Icons.drag_indicator_rounded, color: Colors.grey),
                        title: Text(f.label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                        subtitle: Text(
                          'Type: ${f.type.name} • ${f.required ? "Required" : "Optional"}${f.options.isNotEmpty ? " • (${f.options.length} options)" : ""}',
                          style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline, color: Colors.red, size: 20),
                          onPressed: () {
                            setState(() => _fields.removeAt(idx));
                          },
                        ),
                      ),
                    );
                  },
                ),
              const SizedBox(height: 24),

              // Save Register Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.check_circle_outline_rounded, size: 20),
                  label: Text(
                    isEditing ? 'Save Changes' : 'Create Register',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: GsColors.crimson,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: _saveRegister,
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showAddFieldDialog() async {
    final field = await Navigator.of(context).push<RegisterField>(
      MaterialPageRoute<RegisterField>(
        builder: (_) => AddRegisterFieldPage(
          registerId: widget.initialRegister?.id ?? 'custom',
          fieldOrder: _fields.length,
          existingKeys: _fields.map((field) => field.fieldKey).toList(),
        ),
      ),
    );
    if (field != null) {
      setState(() {
        _fields.add(field);
      });
    }
  }

  void _showExportDialog() {
    final reg = RegisterDef(
      id: widget.initialRegister?.id ?? 'reg_${DateTime.now().millisecondsSinceEpoch}',
      name: _nameCtrl.text.isEmpty ? 'Untitled Register' : _nameCtrl.text,
      description: _descCtrl.text,
      programTag: _programTag,
      patientLinked: _patientLinked,
      fields: _fields,
    );

    final csv = XlsFormService.exportToCsv(reg);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('XLSForm CSV Representation'),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: SelectableText(csv, style: const TextStyle(fontFamily: 'monospace', fontSize: 11)),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
        ],
      ),
    );
  }

  Future<void> _showImportDialog() async {
    final fields = await Navigator.of(context).push<List<RegisterField>>(
      MaterialPageRoute<List<RegisterField>>(
        builder: (_) => const ImportXlsFormPage(),
      ),
    );
    if (fields != null) {
      setState(() {
        _fields = fields;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Imported ${fields.length} fields from CSV.')),
        );
      }
    }
  }

  void _saveRegister() {
    if (_formKey.currentState?.validate() ?? false) {
      if (_fields.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please add at least one field.')),
        );
        return;
      }

      if (widget.initialRegister != null) {
        final updated = widget.initialRegister!.copyWith(
          name: _nameCtrl.text.trim(),
          description: _descCtrl.text.trim(),
          programTag: _programTag,
          patientLinked: _patientLinked,
          fields: _fields,
        );
        widget.store.updateRegister(updated);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Updated ${updated.name}')),
        );
      } else {
        final newReg = RegisterDef(
          id: 'reg_${_nameCtrl.text.trim().toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '_')}',
          name: _nameCtrl.text.trim(),
          description: _descCtrl.text.trim(),
          programTag: _programTag,
          patientLinked: _patientLinked,
          fields: _fields,
        );
        widget.store.addRegister(newReg);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Created ${newReg.name}')),
        );
      }

      Navigator.pop(context);
    }
  }
}
