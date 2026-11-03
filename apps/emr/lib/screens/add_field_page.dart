import 'package:flutter/material.dart';
import 'package:gs_brand/gs_brand.dart';
import '../data/models.dart';
import '../services/field_key_service.dart';
import '../services/xlsform_field_types.dart';

/// Dedicated, routed field editor. Internal keys are always generated and
/// remain stable after the field is created; users never edit schema keys.
class AddRegisterFieldPage extends StatefulWidget {
  const AddRegisterFieldPage({
    super.key,
    required this.registerId,
    required this.fieldOrder,
    this.existingKeys = const [],
    this.initialType = FieldType.text,
  });

  final String registerId;
  final int fieldOrder;
  final List<String> existingKeys;
  final FieldType initialType;

  @override
  State<AddRegisterFieldPage> createState() => _AddRegisterFieldPageState();
}

class _AddRegisterFieldPageState extends State<AddRegisterFieldPage> {
  final _formKey = GlobalKey<FormState>();
  final _labelCtrl = TextEditingController();
  final _optionsCtrl = TextEditingController();
  final _sourceCtrl = TextEditingController();
  late FieldType _type;
  bool _required = false;

  @override
  void initState() {
    super.initState();
    _type = widget.initialType;
  }

  @override
  void dispose() {
    _labelCtrl.dispose();
    _optionsCtrl.dispose();
    _sourceCtrl.dispose();
    super.dispose();
  }

  List<String> _parseOptions(String input) => input
      .split(',')
      .map((value) => value.trim())
      .where((value) => value.isNotEmpty)
      .toList();

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final options = _type.needsOptions
        ? _parseOptions(_optionsCtrl.text)
        : <String>[];
    final field = RegisterField(
      registerId: widget.registerId,
      fieldKey: FieldKeyService.create(
        _labelCtrl.text,
        existingKeys: widget.existingKeys,
        fallbackOrder: widget.fieldOrder,
      ),
      label: _labelCtrl.text.trim(),
      type: _type,
      required: _required,
      options: options,
      typeArgument: _sourceCtrl.text.trim().isEmpty
          ? null : _sourceCtrl.text.trim(),
      sortOrder: widget.fieldOrder,
    );
    Navigator.of(context).pop(field);
  }

  @override
  Widget build(BuildContext context) {
    const previewMessage =
        'This advanced XLSForm type is preserved in the register definition '
        'but does not yet have a safe local data-entry widget. '
        'Registers containing it cannot submit entries until its runtime support is added.';

    return Scaffold(
      appBar: AppBar(title: const Text('Add Form Field')),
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
                    'Give this field a clear label and choose its data type. '
                    'An internal field key is generated automatically.',
                    style: TextStyle(fontSize: 14, color: GsColors.muted),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'Field Label *',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    key: const Key('emr_field_label'),
                    controller: _labelCtrl,
                    decoration: const InputDecoration(
                      hintText: 'e.g. Device type',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) => (value ?? '').trim().isEmpty
                        ? 'Please enter a field label'
                        : null,
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Data Type *',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<FieldType>(
                    key: const Key('emr_field_data_type'),
                    value: _type,
                    isExpanded: true,
                    decoration: const InputDecoration(border: OutlineInputBorder()),
                    items: [
                      for (final type in FieldType.values)
                        DropdownMenuItem(
                          value: type,
                          child: Text(
                            '${type.displayName}${type.entrySupported ? '' : ' · XLSForm only'}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (value) {
                      if (value != null) setState(() => _type = value);
                    },
                  ),
                  if (!_type.entrySupported) ...[
                    const SizedBox(height: 12),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 2),
                      child: Text(
                        previewMessage,
                        key: Key('emr_advanced_type_notice'),
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF9B5A16),
                        ),
                      ),
                    ),
                  ],
                  if (_type == FieldType.selectOneFromFile ||
                      _type == FieldType.selectMultipleFromFile ||
                      _type == FieldType.xmlExternal ||
                      _type == FieldType.customXlsForm) ...[
                    const SizedBox(height: 20),
                    Text(
                      _type == FieldType.customXlsForm
                        ? 'Exact XLSForm type declaration *'
                        : 'External source file (including extension) *',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 14),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      key: const Key('emr_field_source'),
                      controller: _sourceCtrl,
                      decoration: InputDecoration(
                        hintText: _type == FieldType.customXlsForm
                          ? 'e.g. provider_custom_type'
                          : 'e.g. facilities.csv',
                        border: const OutlineInputBorder(),
                      ),
                      validator: (value) => (value ?? '').trim().isEmpty
                        ? 'An exact XLSForm type or filename is required'
                        : null,
                    ),
                  ],
                  if (_type.needsOptions) ...[
                    const SizedBox(height: 20),
                    const Text(
                      'Options (separated by commas) *',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      key: const Key('emr_field_options'),
                      controller: _optionsCtrl,
                      decoration: const InputDecoration(
                        hintText: 'Option A, Option B, Option C',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        final options = _parseOptions(value ?? '');
                        if (options.length < 2) {
                          return 'Provide at least two comma-separated options';
                        }
                        if (options.toSet().length != options.length) {
                          return 'Options must not be duplicated';
                        }
                        return null;
                      },
                    ),
                  ],
                  const SizedBox(height: 20),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Required Field',
                        style: TextStyle(fontWeight: FontWeight.w600)),
                    value: _required,
                    activeColor: GsColors.crimson,
                    onChanged: (value) => setState(() => _required = value),
                  ),
                  const SizedBox(height: 32),
                  Row(children: [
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
                  ]),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
