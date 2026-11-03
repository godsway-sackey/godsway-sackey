import 'package:flutter/material.dart';
import 'package:gs_brand/gs_brand.dart';
import '../services/xlsform_service.dart';

/// Dedicated routed full-page form to import XLSForm CSV representations.
/// Complies with AGENTS.md NO MODAL FORMS rule.
class ImportXlsFormPage extends StatefulWidget {
  const ImportXlsFormPage({super.key});

  @override
  State<ImportXlsFormPage> createState() => _ImportXlsFormPageState();
}

class _ImportXlsFormPageState extends State<ImportXlsFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _importCtrl = TextEditingController();
  bool _isImporting = false;

  @override
  void dispose() {
    _importCtrl.dispose();
    super.dispose();
  }

  void _import() {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isImporting = true);
    try {
      final imported = XlsFormService.importFromCsv(_importCtrl.text);
      Navigator.of(context).pop(imported.fields);
    } catch (e) {
      setState(() => _isImporting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(backgroundColor: GsColors.navActiveRed, content: Text('Import failed: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Import XLSForm CSV'),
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
                    'Paste a survey-sheet CSV with type, name and label columns. Inline comma-separated choices are supported here; a separate XLSForm choices sheet, external files and skip logic are not imported by this preview.',
                    style: TextStyle(fontSize: 14, color: GsColors.muted),
                  ),
                  const SizedBox(height: 20),
                  TextFormField(
                    controller: _importCtrl,
                    maxLines: 12,
                    autofocus: true,
                    style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
                    decoration: const InputDecoration(
                      hintText: 'type,name,label,required,choices\ntext,patient_id,Patient ID,yes,\nselect_one gender_choices,gender,Gender,yes,"Male, Female"',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) => (v ?? '').trim().isEmpty ? 'Please paste CSV content' : null,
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
                          onPressed: _isImporting ? null : _import,
                          style: FilledButton.styleFrom(
                            backgroundColor: GsColors.crimson,
                            foregroundColor: Colors.white,
                            minimumSize: const Size(0, 48),
                          ),
                          child: _isImporting
                              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                              : const Text('Import Fields'),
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
