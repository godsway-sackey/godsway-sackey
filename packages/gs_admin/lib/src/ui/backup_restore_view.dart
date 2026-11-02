import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gs_brand/gs_brand.dart';
import 'package:gs_storage/gs_storage.dart';
import 'package:gs_ui/gs_ui.dart';
import '../services/backup_service.dart';

class GsBackupRestoreView extends StatefulWidget {
  const GsBackupRestoreView({
    super.key,
    required this.appId,
    required this.onGenerateBackupPayload,
    required this.onGetSummaryCounts,
    required this.onApplyRestore,
    this.appDisplayName,
  });

  final String appId;
  final String? appDisplayName;
  final Map<String, dynamic> Function() onGenerateBackupPayload;
  final Map<String, int> Function() onGetSummaryCounts;
  final Future<void> Function(Map<String, dynamic> payload) onApplyRestore;

  @override
  State<GsBackupRestoreView> createState() => _GsBackupRestoreViewState();
}

class _GsBackupRestoreViewState extends State<GsBackupRestoreView> {
  final TextEditingController _exportPassphraseCtrl = TextEditingController();
  final TextEditingController _restorePassphraseCtrl = TextEditingController();
  final TextEditingController _restoreJsonCtrl = TextEditingController();

  GsBackupInspectionResult? _inspectionResult;
  String? _generatedBackup;
  String? _generatedFilename;
  String? _exportError;
  bool _isGenerating = false;
  bool _isInspecting = false;
  bool _isRestoring = false;
  bool _obscureExportPass = true;
  bool _obscureRestorePass = true;

  @override
  void dispose() {
    _exportPassphraseCtrl.dispose();
    _restorePassphraseCtrl.dispose();
    _restoreJsonCtrl.dispose();
    super.dispose();
  }

  Future<void> _generateEncryptedBackup() async {
    final pass = _exportPassphraseCtrl.text.trim();
    if (pass.length < 8) {
      setState(() {
        _exportError =
            'Enter a backup passphrase of at least 8 characters to encrypt sensitive records.';
      });
      return;
    }
    setState(() {
      _exportError = null;
      _isGenerating = true;
    });
    try {
      final data = widget.onGenerateBackupPayload();
      final counts = widget.onGetSummaryCounts();
      final jsonString = await GsBackupService.createEncryptedBackupArchive(
        appId: widget.appId,
        data: data,
        passphrase: pass,
        summaryCounts: counts,
      );
      final datePart = DateTime.now().toIso8601String().split('T').first;
      final filename = '${widget.appId}-backup-$datePart.gsbackup.json';
      final downloaded = GsFileIO.downloadTextFile(
        filename: filename,
        content: jsonString,
      );
      if (mounted) {
        setState(() {
          _generatedBackup = jsonString;
          _generatedFilename = filename;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: GsColors.emerald,
            content: Text(
              downloaded
                  ? 'Encrypted backup downloaded ($filename).'
                  : 'Encrypted backup archive generated.',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _exportError = 'Failed to create encrypted backup: $e');
      }
    } finally {
      if (mounted) setState(() => _isGenerating = false);
    }
  }

  Future<void> _pickBackupFile() async {
    final picked = await GsFileIO.pickTextFile(
      accept: '.json,.gsbackup.json,application/json',
    );
    if (picked == null || !mounted) return;
    setState(() {
      _restoreJsonCtrl.text = picked.content;
      _inspectionResult = null;
    });
    await _inspectRestore();
  }

  Future<void> _inspectRestore() async {
    final text = _restoreJsonCtrl.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Choose a .gsbackup.json file or paste backup archive JSON first.'),
        ),
      );
      return;
    }
    setState(() => _isInspecting = true);
    try {
      final result = await GsBackupService.preflightInspectAsync(
        backupJsonString: text,
        expectedAppId: widget.appId,
        passphrase: _restorePassphraseCtrl.text,
      );
      if (mounted) {
        setState(() => _inspectionResult = result);
      }
    } finally {
      if (mounted) setState(() => _isInspecting = false);
    }
  }

  Future<void> _executeRestore() async {
    if (_inspectionResult == null ||
        !_inspectionResult!.isValid ||
        _inspectionResult!.payload == null) {
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirm Database Restore?'),
        content: const Text(
          'Restoring this archive replaces current local records with the verified backup contents. '
          'A pre-restore safety snapshot will be captured automatically so changes roll back if an error occurs.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: GsColors.navActiveRed),
            onPressed: () => Navigator.pop(ctx, true),
            icon: const Icon(Icons.restore, size: 18),
            label: const Text('Confirm & Restore'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      setState(() => _isRestoring = true);
      final rollbackSnapshot = widget.onGenerateBackupPayload();
      try {
        await widget.onApplyRestore(_inspectionResult!.payload!);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              backgroundColor: GsColors.emerald,
              content: Text('Database restored and verified successfully.'),
            ),
          );
          Navigator.pop(context);
        }
      } catch (e) {
        var rolledBack = false;
        try {
          await widget.onApplyRestore(rollbackSnapshot);
          rolledBack = true;
        } catch (_) {}
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              backgroundColor: GsColors.navActiveRed,
              content: Text(
                rolledBack
                    ? 'Restore failed ($e). Rolled back safely to previous local state.'
                    : 'Restore error: $e',
              ),
            ),
          );
        }
      } finally {
        if (mounted) setState(() => _isRestoring = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final label = widget.appDisplayName ?? widget.appId;
    return Scaffold(
      appBar: AppBar(title: const Text('Encrypted Backup & Recovery')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          GsPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.enhanced_encryption_outlined, color: GsColors.teal),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Create Encrypted Backup (AES-256-GCM)',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: GsColors.ink,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Exports an AES-256-GCM encrypted, SHA-256 integrity-verified archive for $label. '
                  'Sensitive data is never exported as plaintext backup by default.',
                  style: const TextStyle(fontSize: 14, color: GsColors.muted),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _exportPassphraseCtrl,
                  obscureText: _obscureExportPass,
                  decoration: InputDecoration(
                    labelText: 'Backup Encryption Passphrase (min 8 chars) *',
                    hintText: 'Choose a strong passphrase you will remember',
                    border: const OutlineInputBorder(),
                    prefixIcon: const Icon(Icons.key_outlined),
                    suffixIcon: IconButton(
                      tooltip: _obscureExportPass
                          ? 'Show passphrase'
                          : 'Hide passphrase',
                      icon: Icon(
                        _obscureExportPass
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                      ),
                      onPressed: () =>
                          setState(() => _obscureExportPass = !_obscureExportPass),
                    ),
                  ),
                ),
                if (_exportError != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    _exportError!,
                    style: const TextStyle(
                      color: GsColors.navActiveRed,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                FilledButton.icon(
                  onPressed: _isGenerating ? null : _generateEncryptedBackup,
                  icon: const Icon(Icons.download_outlined, size: 20),
                  label: Text(
                    _isGenerating
                        ? 'Encrypting Archive...'
                        : 'Encrypt & Download Backup File',
                  ),
                ),
                if (_generatedBackup != null) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: GsColors.canvas,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: GsColors.line),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'Encrypted Archive Ready',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: GsColors.emerald,
                                ),
                              ),
                            ),
                            if (GsFileIO.supportsBrowserFileDownload &&
                                _generatedFilename != null)
                              TextButton.icon(
                                onPressed: () {
                                  GsFileIO.downloadTextFile(
                                    filename: _generatedFilename!,
                                    content: _generatedBackup!,
                                  );
                                },
                                icon: const Icon(Icons.file_download_outlined, size: 16),
                                label: const Text('Save Again'),
                              ),
                            TextButton.icon(
                              onPressed: () {
                                Clipboard.setData(
                                  ClipboardData(text: _generatedBackup!),
                                );
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Encrypted backup archive copied to clipboard.',
                                    ),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.copy, size: 16),
                              label: const Text('Copy Ciphertext'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${_generatedBackup!.length} bytes • Schema v2 • AES-256-GCM + SHA-256',
                          style: const TextStyle(fontSize: 12, color: GsColors.muted),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),
          GsPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.restore, color: GsColors.blue),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Preflight Validate & Restore',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: GsColors.ink,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  'Select a .gsbackup.json archive file (or paste archive JSON), enter its passphrase, and inspect the preflight preview before applying.',
                  style: TextStyle(fontSize: 14, color: GsColors.muted),
                ),
                const SizedBox(height: 12),
                if (GsFileIO.supportsBrowserFileDownload) ...[
                  OutlinedButton.icon(
                    onPressed: _pickBackupFile,
                    icon: const Icon(Icons.folder_open_outlined, size: 20),
                    label: const Text('Choose .gsbackup.json File'),
                  ),
                  const SizedBox(height: 12),
                ],
                TextField(
                  controller: _restorePassphraseCtrl,
                  obscureText: _obscureRestorePass,
                  decoration: InputDecoration(
                    labelText: 'Backup Passphrase (for encrypted archives)',
                    border: const OutlineInputBorder(),
                    prefixIcon: const Icon(Icons.lock_open_outlined),
                    suffixIcon: IconButton(
                      tooltip: _obscureRestorePass
                          ? 'Show passphrase'
                          : 'Hide passphrase',
                      icon: Icon(
                        _obscureRestorePass
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                      ),
                      onPressed: () => setState(
                        () => _obscureRestorePass = !_obscureRestorePass,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _restoreJsonCtrl,
                  maxLines: 4,
                  decoration: InputDecoration(
                    labelText: 'Backup Archive Content',
                    hintText: 'Selected file contents appear here, or paste JSON...',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    contentPadding: const EdgeInsets.all(12),
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _isInspecting ? null : _inspectRestore,
                  icon: const Icon(Icons.verified_outlined, size: 20),
                  label: Text(
                    _isInspecting
                        ? 'Validating Archive...'
                        : 'Preflight Validate Archive',
                  ),
                ),
                if (_inspectionResult != null) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: _inspectionResult!.isValid
                          ? Colors.green.shade50
                          : Colors.red.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: _inspectionResult!.isValid
                            ? Colors.green.shade300
                            : Colors.red.shade300,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              _inspectionResult!.isValid
                                  ? Icons.verified
                                  : Icons.error_outline,
                              color: _inspectionResult!.isValid
                                  ? GsColors.emerald
                                  : GsColors.navActiveRed,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _inspectionResult!.isValid
                                    ? 'Archive Integrity & Schema Verified'
                                    : 'Preflight Validation Stopped',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: _inspectionResult!.isValid
                                      ? Colors.green.shade900
                                      : Colors.red.shade900,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        if (!_inspectionResult!.isValid)
                          Text(
                            _inspectionResult!.error ?? 'Unknown validation error',
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.red.shade900,
                            ),
                          )
                        else ...[
                          Text(
                            'Application: ${_inspectionResult!.appId} • ${_inspectionResult!.isEncrypted ? "AES-256-GCM Encrypted" : "Legacy v1 Unencrypted"}',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            'Schema: v${_inspectionResult!.schemaVersion} • Created: ${_inspectionResult!.createdAt?.toLocal().toString().split(".")[0] ?? "Unknown"}',
                            style: const TextStyle(fontSize: 13),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Preflight Record Preview:',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          ..._inspectionResult!.summaryCounts.entries.map(
                            (e) => Text(
                              '• ${e.key}: ${e.value} records',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                          const SizedBox(height: 12),
                          FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: GsColors.navActiveRed,
                            ),
                            onPressed: _isRestoring ? null : _executeRestore,
                            icon: const Icon(
                              Icons.warning_amber_rounded,
                              size: 20,
                            ),
                            label: Text(
                              _isRestoring
                                  ? 'Restoring...'
                                  : 'Apply Restore (With Auto-Rollback)',
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// Backward compatibility aliases
typedef SoosBackupRestoreView = GsBackupRestoreView;
