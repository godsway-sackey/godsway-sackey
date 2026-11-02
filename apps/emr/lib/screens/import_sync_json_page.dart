import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:gs_brand/gs_brand.dart';
import '../data/emr_store.dart';

/// Dedicated routed full-page form to import and merge Sync Backup JSON.
/// Complies with AGENTS.md NO MODAL FORMS rule.
class ImportSyncJsonPage extends StatefulWidget {
  const ImportSyncJsonPage({super.key, required this.store});

  final EmrStore store;

  @override
  State<ImportSyncJsonPage> createState() => _ImportSyncJsonPageState();
}

class _ImportSyncJsonPageState extends State<ImportSyncJsonPage> {
  final _formKey = GlobalKey<FormState>();
  final _jsonCtrl = TextEditingController();
  bool _isImporting = false;

  @override
  void dispose() {
    _jsonCtrl.dispose();
    super.dispose();
  }

  void _import() {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isImporting = true);
    try {
      final map = jsonDecode(_jsonCtrl.text.trim()) as Map<String, dynamic>;
      final res = widget.store.mergeSyncPayload(map);
      Navigator.of(context).pop(res.summary);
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
        title: const Text('Import Sync Backup JSON'),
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
                    'Paste an authenticated Sync Backup JSON payload exported from another workstation or cloud backup.',
                    style: TextStyle(fontSize: 14, color: GsColors.muted),
                  ),
                  const SizedBox(height: 20),
                  TextFormField(
                    controller: _jsonCtrl,
                    maxLines: 12,
                    autofocus: true,
                    style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
                    decoration: const InputDecoration(
                      hintText: '{\n  "version": 1,\n  "patients": [...],\n  "registers": [...]\n}',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) {
                      final trimmed = (v ?? '').trim();
                      if (trimmed.isEmpty) return 'Please paste JSON payload';
                      try {
                        jsonDecode(trimmed);
                        return null;
                      } catch (e) {
                        return 'Invalid JSON format: $e';
                      }
                    },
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
                              : const Text('Import & Merge'),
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

