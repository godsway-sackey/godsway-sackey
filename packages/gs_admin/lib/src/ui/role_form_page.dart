import 'package:flutter/material.dart';
import 'package:gs_brand/gs_brand.dart';
import '../models/user_role.dart';
import '../services/auth_service.dart';

/// Dedicated full-page form for creating or editing custom roles.
/// Strictly enforces AGENTS.md NO MODAL FORMS rule.
class GsRoleFormPage extends StatefulWidget {
  const GsRoleFormPage({
    super.key,
    required this.authService,
    required this.availableModules,
    this.existing,
  });

  final GsAuthService authService;
  final Map<String, String> availableModules;
  final GsRole? existing;

  bool get isEdit => existing != null;

  @override
  State<GsRoleFormPage> createState() => _GsRoleFormPageState();
}

class _GsRoleFormPageState extends State<GsRoleFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _descCtrl;
  late final Set<String> _selectedModules;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.existing?.name ?? '');
    _descCtrl = TextEditingController(text: widget.existing?.description ?? '');
    _selectedModules = Set<String>.from(
      widget.existing?.modules ??
          (widget.availableModules.isNotEmpty ? widget.availableModules.keys.toSet() : <String>{}),
    );
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedModules.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: GsColors.navActiveRed,
          content: Text('Please select at least one permitted module for this role.'),
        ),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      if (widget.isEdit) {
        final updated = widget.existing!.copyWith(
          name: _nameCtrl.text.trim(),
          description: _descCtrl.text.trim(),
          modules: _selectedModules,
        );
        widget.authService.updateRole(updated);
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: GsColors.emerald,
            content: Text('Role "${widget.existing!.name}" updated successfully!'),
          ),
        );
      } else {
        widget.authService.createRole(
          name: _nameCtrl.text.trim(),
          description: _descCtrl.text.trim(),
          modules: _selectedModules,
        );
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: GsColors.emerald,
            content: Text('Role "${_nameCtrl.text.trim()}" created successfully!'),
          ),
        );
      }
    } catch (e) {
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(backgroundColor: GsColors.navActiveRed, content: Text('Error: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.isEdit ? 'Edit Role "${widget.existing!.name}"' : 'Create Custom Role';

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        leading: BackButton(onPressed: () => Navigator.pop(context)),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  const Text(
                    'Configure role identifier, description, and module access permissions.',
                    style: TextStyle(fontSize: 14, color: GsColors.muted),
                  ),
                  const SizedBox(height: 24),
                  const Text('Role Name *', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _nameCtrl,
                    decoration: const InputDecoration(
                      hintText: 'e.g. Sales Associate',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) => (v ?? '').trim().isEmpty ? 'Enter role name' : null,
                  ),
                  const SizedBox(height: 20),
                  const Text('Description (Optional)', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _descCtrl,
                    decoration: const InputDecoration(
                      hintText: 'What permissions this role grants',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Permitted Modules *',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: GsColors.ink),
                      ),
                      Row(
                        children: [
                          TextButton(
                            style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                            onPressed: () => setState(() {
                              _selectedModules.addAll(widget.availableModules.keys);
                            }),
                            child: const Text('Select All'),
                          ),
                          TextButton(
                            style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                            onPressed: () => setState(() {
                              _selectedModules.clear();
                            }),
                            child: const Text('Clear All'),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const Divider(height: 16),
                  ...widget.availableModules.entries.map((entry) {
                    final isChecked = _selectedModules.contains(entry.key);
                    return CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(entry.value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                      value: isChecked,
                      activeColor: GsColors.teal,
                      onChanged: (val) {
                        setState(() {
                          if (val == true) {
                            _selectedModules.add(entry.key);
                          } else {
                            _selectedModules.remove(entry.key);
                          }
                        });
                      },
                    );
                  }),
                  const SizedBox(height: 32),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _isSaving ? null : () => Navigator.pop(context),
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
                          onPressed: _isSaving ? null : _save,
                          style: FilledButton.styleFrom(
                            backgroundColor: GsColors.teal,
                            foregroundColor: Colors.white,
                            minimumSize: const Size(0, 48),
                          ),
                          child: _isSaving
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                )
                              : Text(widget.isEdit ? 'Save Changes' : 'Create Role'),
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
