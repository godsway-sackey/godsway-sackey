import 'package:flutter/material.dart';
import 'package:gs_brand/gs_brand.dart';
import '../data/emr_store.dart';
import '../data/models.dart';
import '../services/clinical_rules.dart';

class RegisterEntryFormPage extends StatefulWidget {
  final EmrStore store;
  final RegisterDef register;
  final String? preselectedPatientId;

  const RegisterEntryFormPage({
    super.key,
    required this.store,
    required this.register,
    this.preselectedPatientId,
  });

  @override
  State<RegisterEntryFormPage> createState() => _RegisterEntryFormPageState();
}

class _RegisterEntryFormPageState extends State<RegisterEntryFormPage> {
  final _formKey = GlobalKey<FormState>();
  final Map<String, dynamic> _values = {};
  String? _selectedPatientId;
  List<ClinicalRuleResult> _alerts = [];

  @override
  void initState() {
    super.initState();
    _selectedPatientId = widget.preselectedPatientId;

    // Initialize defaults
    for (final f in widget.register.fields) {
      if (f.defaultValue != null && f.defaultValue!.isNotEmpty) {
        _values[f.fieldKey] = f.defaultValue;
      } else if (f.type == FieldType.boolean) {
        _values[f.fieldKey] = 'false';
      } else if (f.type == FieldType.select && f.options.isNotEmpty) {
        _values[f.fieldKey] = f.options.first;
      }
    }
  }

  void _onFieldChanged(String key, dynamic value) {
    setState(() {
      _values[key] = value;
      _alerts = ClinicalRulesService.evaluate(_values);
    });
  }

  @override
  Widget build(BuildContext context) {
    final reg = widget.register;
    final patients = widget.store.patients;

    return Scaffold(
      backgroundColor: GsColors.canvas,
      appBar: AppBar(
        title: Text(reg.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Register header badge
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: GsColors.crimson.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        reg.programTag,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: GsColors.crimson),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        reg.patientLinked ? 'Patient-Linked Register' : 'Non-Patient Facility Line List',
                        style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: Colors.grey.shade700),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Clinical Alerts Banner
              if (_alerts.isNotEmpty) ...[
                for (final alert in _alerts) ...[
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: alert.isDanger ? Colors.red.shade50 : Colors.amber.shade50,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: alert.isDanger ? Colors.red.shade300 : Colors.amber.shade400,
                        width: 1.5,
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          alert.isDanger ? Icons.warning_rounded : Icons.info_outline_rounded,
                          color: alert.isDanger ? Colors.red.shade700 : Colors.amber.shade900,
                          size: 24,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            alert.message,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: alert.isDanger ? Colors.red.shade900 : Colors.amber.shade900,
                              height: 1.3,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],

              // Patient Selection (if patient-linked)
              if (reg.patientLinked) ...[
                if (widget.preselectedPatientId != null) ...[
                  Builder(
                    builder: (ctx) {
                      final p = widget.store.getPatientById(widget.preselectedPatientId!);
                      return Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.blue.shade50,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.blue.shade200),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.person, color: GsColors.blue, size: 20),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Patient: ${p?.fullName ?? widget.preselectedPatientId} (${p?.patientCode ?? ""})',
                                style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blue.shade900),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ] else ...[
                  DropdownButtonFormField<String>(
                    value: _selectedPatientId,
                    decoration: const InputDecoration(
                      labelText: 'Select Registered Patient *',
                      border: OutlineInputBorder(),
                      filled: true,
                      fillColor: Colors.white,
                    ),
                    items: [
                      const DropdownMenuItem(value: null, child: Text('-- Choose Patient --')),
                      for (final p in patients)
                        DropdownMenuItem(
                          value: p.id,
                          child: Text('${p.fullName} (${p.patientCode} - ${p.community ?? ""})'),
                        ),
                    ],
                    validator: (v) => v == null ? 'Please select a patient' : null,
                    onChanged: (val) => setState(() => _selectedPatientId = val),
                  ),
                ],
                const SizedBox(height: 16),
              ],

              // Dynamic Fields
              for (final field in reg.fields) ...[
                _buildFieldInput(field),
                const SizedBox(height: 14),
              ],

              // Save Button
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.save_rounded, size: 20),
                  label: const Text('Add Entry (Preview)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: GsColors.crimson,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () {
                    if (_formKey.currentState?.validate() ?? false) {
                      if (reg.patientLinked && _selectedPatientId == null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Please choose a patient first.')),
                        );
                        return;
                      }

                      widget.store.addEntry(
                        registerId: reg.id,
                        patientId: _selectedPatientId,
                        values: _values,
                      );

                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Added to this session only. Data may be lost on reload.')),
                      );
                    }
                  },
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFieldInput(RegisterField field) {
    final reqLabel = field.required ? '${field.label} *' : field.label;

    switch (field.type) {
      case FieldType.select:
        return DropdownButtonFormField<String>(
          value: _values[field.fieldKey]?.toString(),
          decoration: InputDecoration(
            labelText: reqLabel,
            border: const OutlineInputBorder(),
            filled: true,
            fillColor: Colors.white,
          ),
          items: [
            for (final opt in field.options)
              DropdownMenuItem(value: opt, child: Text(opt)),
          ],
          validator: (v) => (field.required && (v == null || v.isEmpty)) ? 'Field is required' : null,
          onChanged: (val) => _onFieldChanged(field.fieldKey, val),
        );

      case FieldType.boolean:
        return DropdownButtonFormField<String>(
          value: (_values[field.fieldKey] == 'true' || _values[field.fieldKey] == true) ? 'true' : 'false',
          decoration: InputDecoration(
            labelText: reqLabel,
            border: const OutlineInputBorder(),
            filled: true,
            fillColor: Colors.white,
          ),
          items: const [
            DropdownMenuItem(value: 'false', child: Text('No')),
            DropdownMenuItem(value: 'true', child: Text('Yes')),
          ],
          onChanged: (val) => _onFieldChanged(field.fieldKey, val),
        );

      case FieldType.number:
        return TextFormField(
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: reqLabel,
            border: const OutlineInputBorder(),
            filled: true,
            fillColor: Colors.white,
          ),
          validator: (v) => (field.required && (v == null || v.trim().isEmpty)) ? 'Field is required' : null,
          onChanged: (val) => _onFieldChanged(field.fieldKey, val),
        );

      case FieldType.date:
        return TextFormField(
          keyboardType: TextInputType.datetime,
          initialValue: _values[field.fieldKey] ?? DateTime.now().toIso8601String().substring(0, 10),
          decoration: InputDecoration(
            labelText: reqLabel,
            hintText: 'YYYY-MM-DD',
            border: const OutlineInputBorder(),
            filled: true,
            fillColor: Colors.white,
          ),
          validator: (v) => (field.required && (v == null || v.trim().isEmpty)) ? 'Field is required' : null,
          onChanged: (val) => _onFieldChanged(field.fieldKey, val),
        );

      case FieldType.text:
        return TextFormField(
          decoration: InputDecoration(
            labelText: reqLabel,
            border: const OutlineInputBorder(),
            filled: true,
            fillColor: Colors.white,
          ),
          validator: (v) => (field.required && (v == null || v.trim().isEmpty)) ? 'Field is required' : null,
          onChanged: (val) => _onFieldChanged(field.fieldKey, val),
        );
    }
  }
}
