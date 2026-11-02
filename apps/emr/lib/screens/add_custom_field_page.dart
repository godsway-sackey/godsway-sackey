import 'package:flutter/material.dart';
import 'package:gs_brand/gs_brand.dart';
import '../data/models.dart';

/// Dedicated routed full-page form to configure a new custom demographic field.
/// Complies with AGENTS.md NO MODAL FORMS rule.
class AddCustomFieldPage extends StatefulWidget {
  const AddCustomFieldPage({super.key});

  @override
  State<AddCustomFieldPage> createState() => _AddCustomFieldPageState();
}

class _AddCustomFieldPageState extends State<AddCustomFieldPage> {
  final _formKey = GlobalKey<FormState>();
  final _labelCtrl = TextEditingController();
  final _keyCtrl = TextEditingController();

  @override
  void dispose() {
    _labelCtrl.dispose();
    _keyCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop(
      CustomFieldDef(
        key: _keyCtrl.text.trim(),
        label: _labelCtrl.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Custom Demographic Field'),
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
                    'Define a facility-level custom demographic or identity field to capture during patient registration.',
                    style: TextStyle(fontSize: 14, color: GsColors.muted),
                  ),
                  const SizedBox(height: 24),
                  const Text('Field Label *', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _labelCtrl,
                    decoration: const InputDecoration(
                      hintText: 'e.g. Health Insurance Plan Type',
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
                      hintText: 'e.g. plan_type',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) => (v ?? '').trim().isEmpty ? 'Please enter an internal key' : null,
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

