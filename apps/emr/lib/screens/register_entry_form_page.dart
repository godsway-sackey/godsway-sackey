import 'package:flutter/material.dart';
import 'package:gs_brand/gs_brand.dart';
import 'package:gs_ui/gs_ui.dart';
import '../data/emr_store.dart';
import '../data/models.dart';
import '../services/clinical_rules.dart';
import '../services/register_date_codec.dart';
import '../services/xlsform_field_types.dart';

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
  final Map<String, TextEditingController> _dateControllers = {};
  String? _selectedPatientId;
  List<ClinicalRuleResult> _alerts = [];

  @override
  void initState() {
    super.initState();
    _selectedPatientId = widget.preselectedPatientId;

    // Initialize defaults
    for (final f in widget.register.fields) {
      if (f.defaultValue != null && f.defaultValue!.isNotEmpty) {
        _values[f.fieldKey] = f.type == FieldType.date
            ? RegisterDateCodec.normalizeDefault(f.defaultValue!)
            : f.defaultValue;
      } else if (f.type == FieldType.boolean) {
        _values[f.fieldKey] = 'false';
      } else if (f.type == FieldType.select && f.options.isNotEmpty) {
        _values[f.fieldKey] = f.options.first;
      }
      if (f.type == FieldType.date) {
        _dateControllers[f.fieldKey] = TextEditingController(
          text: RegisterDateCodec.display(_values[f.fieldKey]?.toString()),
        );
      }
    }
  }

  @override
  void dispose() {
    for (final controller in _dateControllers.values) {
      controller.dispose();
    }
    super.dispose();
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
    final unsupported = reg.fields.where((field) => !field.type.entrySupported).toList();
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

              if (unsupported.isNotEmpty) ...[
                Card(
                  color: const Color(0xFFFFF3E0),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Text(
                      'Data entry is disabled: ${unsupported.map((field) => field.type.displayName).toSet().join(', ')} requires a dedicated supported capture widget. The schema is preserved for XLSForm export.',
                      key: const Key('emr_unsupported_capture'),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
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
                  onPressed: unsupported.isNotEmpty ? null : () {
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
    InputDecoration decor([String? hint]) => InputDecoration(
      labelText: reqLabel,
      hintText: hint,
      border: const OutlineInputBorder(),
      filled: true,
      fillColor: Colors.white,
    );
    String? requiredValue(String? value) =>
        field.required && (value == null || value.trim().isEmpty)
            ? 'Field is required' : null;

    switch (field.type) {
      case FieldType.select:
        return DropdownButtonFormField<String>(
          isExpanded: true,
          value: _values[field.fieldKey]?.toString(),
          decoration: decor(),
          items: [
            for (final option in field.options)
              DropdownMenuItem(value: option, child: Text(
                option, overflow: TextOverflow.ellipsis)),
          ],
          validator: requiredValue,
          onChanged: (value) => _onFieldChanged(field.fieldKey, value),
        );

      case FieldType.selectMultiple:
        return FormField<List<String>>(
          initialValue: const [],
          validator: (values) => field.required && (values?.isEmpty ?? true)
              ? 'Select at least one option' : null,
          builder: (state) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(reqLabel,
                style: const TextStyle(fontWeight: FontWeight.w600)),
              for (final option in field.options)
                CheckboxListTile(
                  dense: true,
                  title: Text(option),
                  value: state.value?.contains(option) ?? false,
                  onChanged: (selected) {
                    final next = List<String>.from(state.value ?? const []);
                    if (selected == true && !next.contains(option)) {
                      next.add(option);
                    } else if (selected == false) {
                      next.remove(option);
                    }
                    state.didChange(next);
                    _onFieldChanged(field.fieldKey, next);
                  },
                ),
              if (state.hasError)
                Text(state.errorText!, style: const TextStyle(color: Colors.red)),
            ],
          ),
        );

      case FieldType.boolean:
        return DropdownButtonFormField<String>(
          value: (_values[field.fieldKey] == 'true' ||
                  _values[field.fieldKey] == true) ? 'true' : 'false',
          decoration: decor(),
          items: const [
            DropdownMenuItem(value: 'false', child: Text('No')),
            DropdownMenuItem(value: 'true', child: Text('Yes')),
          ],
          onChanged: (value) => _onFieldChanged(field.fieldKey, value),
        );

      case FieldType.acknowledge:
        return FormField<bool>(
          initialValue: false,
          validator: (value) =>
              field.required && value != true ? 'Acknowledgement required' : null,
          builder: (state) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CheckboxListTile(
                title: Text(reqLabel),
                value: state.value ?? false,
                onChanged: (value) {
                  final checked = value ?? false;
                  state.didChange(checked);
                  _onFieldChanged(field.fieldKey, checked ? 'OK' : '');
                },
              ),
              if (state.hasError)
                Text(state.errorText!, style: const TextStyle(color: Colors.red)),
            ],
          ),
        );

      case FieldType.number:
      case FieldType.decimal:
      case FieldType.integer:
      case FieldType.percentage:
        return TextFormField(
          keyboardType: TextInputType.numberWithOptions(
            signed: true,
            decimal: field.type == FieldType.number ||
                field.type == FieldType.decimal),
          decoration: decor(),
          validator: (value) {
            final requiredError = requiredValue(value);
            if (requiredError != null || (value?.trim().isEmpty ?? true)) {
              return requiredError;
            }
            final number = double.tryParse(value!.trim());
            if (number == null || !number.isFinite) return 'Enter a valid number';
            if (field.type == FieldType.integer && int.tryParse(value.trim()) == null) {
              return 'Enter a whole number';
            }
            if (field.type == FieldType.percentage &&
                (int.tryParse(value.trim()) == null || number < 0 || number > 100)) {
              return 'Enter a whole number from 0 to 100';
            }
            return null;
          },
          onChanged: (value) => _onFieldChanged(field.fieldKey, value),
        );

      case FieldType.date:
        // Store a calendar date as ISO, not a timezone-dependent instant.
        // The visible form is consistently DD-MM-YYYY with a calendar button.
        return GsDateField(
          key: Key('emr_register_date_${field.fieldKey}'),
          controller: _dateControllers[field.fieldKey]!,
          label: field.label,
          required: field.required,
          onChanged: (text) => _onFieldChanged(
            field.fieldKey,
            RegisterDateCodec.toStored(text),
          ),
        );

      case FieldType.time:
        return TextFormField(
          keyboardType: TextInputType.datetime,
          decoration: decor('HH:MM (24-hour)'),
          validator: (value) {
            final error = requiredValue(value);
            if (error != null || (value?.trim().isEmpty ?? true)) return error;
            return RegExp(r'^([01]\d|2[0-3]):[0-5]\d$').hasMatch(value!.trim())
                ? null : 'Use 24-hour HH:MM';
          },
          onChanged: (value) => _onFieldChanged(field.fieldKey, value),
        );

      case FieldType.dateTime:
        return TextFormField(
          keyboardType: TextInputType.datetime,
          decoration: decor('YYYY-MM-DD HH:MM'),
          validator: (value) {
            final error = requiredValue(value);
            if (error != null || (value?.trim().isEmpty ?? true)) return error;
            final text = value!.trim().replaceFirst(' ', 'T');
            return DateTime.tryParse(text) != null
                ? null : 'Enter a valid date and time';
          },
          onChanged: (value) => _onFieldChanged(field.fieldKey, value),
        );

      case FieldType.note:
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(field.label,
            style: const TextStyle(fontSize: 14, fontStyle: FontStyle.italic)),
        );

      case FieldType.text:
        return TextFormField(
          decoration: decor(),
          validator: requiredValue,
          onChanged: (value) => _onFieldChanged(field.fieldKey, value),
        );

      case FieldType.rank:
      case FieldType.range:
      case FieldType.geopoint:
      case FieldType.geotrace:
      case FieldType.geoshape:
      case FieldType.image:
      case FieldType.audio:
      case FieldType.backgroundAudio:
      case FieldType.video:
      case FieldType.file:
      case FieldType.barcode:
      case FieldType.calculate:
      case FieldType.hidden:
      case FieldType.xmlExternal:
      case FieldType.selectOneFromFile:
      case FieldType.selectMultipleFromFile:
      case FieldType.trigger:
      case FieldType.beginGroup:
      case FieldType.endGroup:
      case FieldType.beginRepeat:
      case FieldType.endRepeat:
      case FieldType.start:
      case FieldType.end:
      case FieldType.today:
      case FieldType.deviceId:
      case FieldType.username:
      case FieldType.email:
      case FieldType.phoneNumber:
      case FieldType.audit:
      case FieldType.selectOneExternal:
      case FieldType.selectMultipleExternal:
      case FieldType.osm:
      case FieldType.subscriberId:
      case FieldType.simSerial:
      case FieldType.serverAudit:
      case FieldType.lastSaved:
      case FieldType.customXlsForm:
        return ListTile(
          leading: const Icon(Icons.info_outline_rounded),
          title: Text(field.label.isEmpty ? field.type.displayName : field.label),
          subtitle: const Text(
            'XLSForm definition only; data entry is not supported in this preview.'),
        );
    }
  }
}
