import 'package:flutter/material.dart';
import 'package:gs_brand/gs_brand.dart';
import '../data/models.dart';

/// Dedicated routed full-page form to configure a new register form field.
/// Complies with AGENTS.md NO MODAL FORMS rule.
class AddRegisterFieldPage extends StatefulWidget {
  const AddRegisterFieldPage({
    super.key,
    required this.registerId,
    required this.fieldOrder,
  });

  final String registerId;
  final int fieldOrder;

  @override
  State<AddRegisterFieldPage> createState() => _AddRegisterFieldPageState();
}

class _AddRegisterFieldPageState extends State<AddRegisterFieldPage> {
  final _formKey = GlobalKey<FormState>();
  final _keyCtrl = TextEditingController();
  final _labelCtrl = TextEditingController();
  final _optionsCtrl = TextEditingController();
  FieldType _type = FieldType.text;
  bool _required = false;

  @override
  void dispose() {
    _keyCtrl.dispose();
    _labelCtrl.dispose();
    _optionsCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    final opts = _optionsCtrl.text
        .split('|')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    final field = RegisterField(
      registerId: widget.registerId,
      fieldKey: _keyCtrl.text.trim(),
      label: _labelCtrl.text.trim(),
      type: _type,
      required: _required,
      options: opts,
      sortOrder: widget.fieldOrder,
    );

    Navigator.of(context).pop(field);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Form Field'),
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
                  const Text(
                    'Configure demographic, clinical, or epidemiological field attributes for this register.',
                    style: TextStyle(fontSize: 14, color: GsColors.muted),
                  ),
                  const SizedBox(height: 24),
                  const Text('Field Label *', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _labelCtrl,
                    decoration: const InputDecoration(
                      hintText: 'e.g. Blood Glucose (mg/dL)',
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (v) {
                      if (_keyCtrl.text.isEmpty) {
                        _keyCtrl.text = v.trim().toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '_');
                        setState(() {});
                      }
                    },
                    validator: (v) => (v ?? '').trim().isEmpty ? 'Please enter a field label' : null,
                  ),
                  const SizedBox(height: 20),
                  const Text('Internal Key *', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _keyCtrl,
                    decoration: const InputDecoration(
                      hintText: 'e.g. blood_glucose',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) => (v ?? '').trim().isEmpty ? 'Please enter an internal key' : null,
                  ),
                  const SizedBox(height: 20),
                  const Text('Data Type *', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<FieldType>(
                    value: _type,
                    decoration: const InputDecoration(border: OutlineInputBorder()),
                    items: FieldType.values
                        .map((t) => DropdownMenuItem(value: t, child: Text(t.name.toUpperCase())))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _type = val);
                    },
                  ),
                  if (_type == FieldType.select) ...[
                    const SizedBox(height: 20),
                    const Text('Options (Separated by |) *', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _optionsCtrl,
                      decoration: const InputDecoration(
                        hintText: 'Option A | Option B | Option C',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) => (v ?? '').trim().isEmpty ? 'Please provide selection options' : null,
                    ),
                  ],
                  const SizedBox(height: 20),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Required Field', style: TextStyle(fontWeight: FontWeight.w600)),
                    value: _required,
                    activeColor: GsColors.crimson,
                    onChanged: (v) => setState(() => _required = v),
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
                          onPressed: _submit,
                          style: FilledButton.styleFrom(
                            backgroundColor: GsColors.crimson,
                            foregroundColor: Colors.white,
                            minimumSize: const Size(0, 48),
                          ),
                          child: const Text('Add Field'),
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
