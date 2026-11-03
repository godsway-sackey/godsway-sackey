import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:gs_brand/gs_brand.dart';
import 'package:gs_data_exchange/gs_data_exchange.dart';

import '../data/emr_store.dart';
import '../data/models.dart';

/// Opens a user-selected encrypted JSON file. Plaintext JSON is never merged
/// through this screen and imports are always facility-bound.
class ImportSyncJsonPage extends StatefulWidget {
  const ImportSyncJsonPage({
    super.key,
    required this.store,
    this.purpose = 'share',
  });

  final EmrStore store;
  final String purpose;

  @override
  State<ImportSyncJsonPage> createState() => _ImportSyncJsonPageState();
}

class _ImportSyncJsonPageState extends State<ImportSyncJsonPage> {
  final _passCtrl = TextEditingController();
  String? _fileName;
  String? _encrypted;
  Map<String, dynamic>? _reviewed;
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['json'],
        withData: true,
      );
      if (result == null || result.files.isEmpty) return;
      final file = result.files.single;
      if (file.bytes == null) {
        throw const FormatException(
          'Unable to read this file. Choose a locally available .enc.json file.');
      }
      if (file.bytes!.length > 75000000) {
        throw const FormatException('File is too large for device import.');
      }
      setState(() {
        _fileName = file.name;
        _encrypted = utf8.decode(file.bytes!);
        _reviewed = null;
        _error = null;
      });
    } catch (error) {
      if (mounted) setState(() => _error = 'Could not open file: $error');
    }
  }

  Future<void> _review() async {
    if (_busy || _encrypted == null) return;
    setState(() { _busy = true; _error = null; _reviewed = null; });
    try {
      final raw = await GsEncryptedExchange.decrypt(
        encryptedJson: _encrypted!,
        passphrase: _passCtrl.text,
        expectedAppId: 'gs-emr',
        expectedFacilityId: widget.store.facility.id,
      );
      final map = jsonDecode(raw);
      if (map is! Map<String, dynamic>) {
        throw const FormatException('Invalid exchange data.');
      }
      final facility = map['facility'];
      if (facility is! Map ||
          facility['id'] != widget.store.facility.id) {
        throw const FormatException(
          'Records belong to a different facility. Import is blocked.');
      }
      for (final collection in ['patients', 'registers', 'entries']) {
        if (map[collection] is! List) {
          throw FormatException('Missing $collection in exchange.');
        }
      }
      // No silent overwrite: the old repository uses timestamp-based merges.
      // Existing records must be independently reviewed before any
      // conflicting version can replace them.
      for (final value in map['patients'] as List) {
        if (value is! Map<String, dynamic>) {
          throw const FormatException('Invalid patient entry.');
        }
        final incoming = Patient.fromMap(value);
        if (incoming.facilityId != null &&
            incoming.facilityId != widget.store.facility.id) {
          throw const FormatException(
            'A patient belongs to another facility. Import is blocked.');
        }
        final existing = widget.store.allPatients.where(
          (p) => p.id == incoming.id || p.patientCode == incoming.patientCode);
        if (existing.isNotEmpty) {
          final record = existing.first;
          if (record.fullName != incoming.fullName ||
              record.sex != incoming.sex ||
              record.dob?.toIso8601String() != incoming.dob?.toIso8601String() ||
              record.phone != incoming.phone ||
              record.community != incoming.community) {
            throw const FormatException(
              'Conflicting patient found. No records were imported. '
              'Use a supervised reconciliation process.');
          }
        }
      }
      for (final value in map['entries'] as List) {
        if (value is! Map<String, dynamic>) {
          throw const FormatException('Invalid register entry.');
        }
        final incoming = RegisterEntry.fromMap(value);
        if (incoming.facilityId != null &&
            incoming.facilityId != widget.store.facility.id) {
          throw const FormatException(
            'A clinical entry belongs to another facility. Import is blocked.');
        }
        final existing = widget.store.allEntries.where(
          (entry) => entry.id == incoming.id);
        if (existing.isNotEmpty &&
            jsonEncode(existing.first.values) != jsonEncode(incoming.values)) {
          throw const FormatException(
            'Conflicting clinical entry found. No records were imported.');
        }
      }
      // Parse and validate all register definitions before allowing a merge.
      // This keeps malformed records from triggering a partial import.
      for (final value in map['registers'] as List) {
        if (value is! Map<String, dynamic>) {
          throw const FormatException('Invalid register definition.');
        }
        final register = RegisterDef.fromMap(value);
        if (register.id.isEmpty || register.name.isEmpty) {
          throw const FormatException('Missing register identifier or name.');
        }
      }
      if (!mounted) return;
      setState(() => _reviewed = map);
    } catch (error) {
      if (mounted) setState(() => _error =
          'Cannot review encrypted file: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _import() {
    if (_reviewed == null || _busy) return;
    setState(() { _busy = true; _error = null; });
    try {
      final result = widget.store.mergeSyncPayload(_reviewed!);
      Navigator.of(context).pop(result.summary);
    } catch (error) {
      if (mounted) setState(() {
        _busy = false;
        _error = 'Import stopped: $error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final restoring = widget.purpose == 'backup';
    return Scaffold(
      appBar: AppBar(title: Text(restoring ? 'Restore backup' : 'Receive records')),
      body: SafeArea(child: Center(child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 700),
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(restoring
              ? 'Choose a facility backup encrypted as a .enc.json file.'
              : 'Choose an encrypted .enc.json file from another authorised device.'),
            const SizedBox(height: 10),
            const Text(
              'No internet is required. The file and passphrase must come '
              'from a trusted source. Back up this device before merging '
              'clinical records. Conflicting versions are blocked.',
              style: TextStyle(fontSize: 12),
            ),
            const SizedBox(height: 18),
            OutlinedButton.icon(
              key: const Key('emr_pick_encrypted_file'),
              onPressed: _busy ? null : _pick,
              icon: const Icon(Icons.folder_open_outlined),
              label: Text(_fileName ?? 'Choose encrypted JSON file'),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('emr_import_passphrase'),
              controller: _passCtrl,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Recovery passphrase *',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 14),
            FilledButton(
              key: const Key('emr_review_encrypted_file'),
              onPressed: _busy || _encrypted == null ? null : _review,
              child: const Text('Decrypt and review'),
            ),
            if (_reviewed != null) ...[
              const SizedBox(height: 20),
              Text('Ready to merge: '
                '${(_reviewed!['patients'] as List).length} patients, '
                '${(_reviewed!['entries'] as List).length} entries, '
                '${(_reviewed!['registers'] as List).length} registers.'),
              const SizedBox(height: 8),
              const Text(
                'Duplicates with a different clinical version will not '
                'be silently overwritten.',
                style: TextStyle(fontSize: 12),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                key: const Key('emr_confirm_encrypted_import'),
                onPressed: _busy ? null : _import,
                style: FilledButton.styleFrom(
                  backgroundColor: GsColors.crimson,
                  foregroundColor: Colors.white,
                ),
                icon: const Icon(Icons.merge_outlined),
                label: const Text('Confirm merge'),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 16),
              Text(_error!, style: const TextStyle(color: Colors.red)),
            ],
          ],
        ),
      ))),
    );
  }
}
