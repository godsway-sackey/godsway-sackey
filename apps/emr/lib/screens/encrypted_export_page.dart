import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:gs_brand/gs_brand.dart';
import 'package:gs_data_exchange/gs_data_exchange.dart';
import 'package:share_plus/share_plus.dart';

import '../data/emr_store.dart';
import '../data/models.dart';
import '../services/sync_service.dart';

/// A full-page, local-only form for preparing a portable encrypted JSON file.
/// QR codes are NEVER used to transmit clinical records or long JSON strings.
class EncryptedExportPage extends StatefulWidget {
  const EncryptedExportPage({
    super.key,
    required this.store,
    this.purpose = 'share',
  });

  final EmrStore store;
  final String purpose;

  @override
  State<EncryptedExportPage> createState() => _EncryptedExportPageState();
}

class _EncryptedExportPageState extends State<EncryptedExportPage> {
  final _pass = TextEditingController();
  final _confirm = TextEditingController();
  final Set<String> _selectedPatients = {};
  bool _all = true;
  bool _busy = false;
  String? _message;

  @override
  void dispose() {
    _pass.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _export() async {
    if (_busy) return;
    if (_pass.text.trim().length < 12 ||
        _pass.text != _confirm.text) {
      setState(() => _message =
          'Use a matching recovery passphrase of at least 12 characters.');
      return;
    }
    final full = widget.purpose == 'backup' || _all;
    final patients = full
        ? widget.store.allPatients
        : widget.store.allPatients
            .where((patient) => _selectedPatients.contains(patient.id)).toList();
    if (!full && patients.isEmpty) {
      setState(() => _message = 'Choose at least one patient to share.');
      return;
    }
    final entries = full ? widget.store.allEntries : widget.store.allEntries
        .where((entry) => entry.patientId != null &&
            _selectedPatients.contains(entry.patientId)).toList();
    final registers = full ? widget.store.registers : widget.store.registers
        .where((register) => entries.any(
            (entry) => entry.registerId == register.id)).toList();

    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final clear = SyncService.exportSyncJson(
        deviceId: 'emr-local-export',
        facility: widget.store.facility,
        patients: patients,
        registers: registers,
        entries: entries,
      );
      final encrypted = await GsEncryptedExchange.encrypt(
        json: clear,
        passphrase: _pass.text,
        appId: 'gs-emr',
        facilityId: widget.store.facility.id,
        purpose: widget.purpose,
      );
      final filename = 'emr_${widget.purpose}_'
          '${DateTime.now().toUtc().toIso8601String().substring(0, 10)}.enc.json';
      await SharePlus.instance.share(ShareParams(
        files: [XFile.fromData(
          Uint8List.fromList(utf8.encode(encrypted)),
          name: filename,
          mimeType: 'application/json',
        )],
        text: 'Encrypted EMR ${widget.purpose} file. '
            'Send the recovery passphrase separately through a trusted channel.',
        fileNameOverrides: [filename],
      ));
      if (!mounted) return;
      setState(() {
        _message = 'Encrypted file prepared. Check that it was saved or sent '
            'before leaving this page. Store your recovery passphrase safely.';
      });
    } catch (error) {
      if (mounted) {
        setState(() => _message =
            'Could not prepare or share the encrypted file: $error');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isBackup = widget.purpose == 'backup';
    final patients = widget.store.patients;
    return Scaffold(
      appBar: AppBar(
        title: Text(isBackup ? 'Encrypted backup' : 'Send records'),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 32),
              children: [
                Text(isBackup
                    ? 'Save an encrypted copy of all facility records.'
                    : 'Choose what to share. Records are saved in an encrypted JSON file, not QR frames.'),
                const SizedBox(height: 16),
                if (!isBackup) ...[
                  SwitchListTile.adaptive(
                    key: const Key('emr_share_all'),
                    title: const Text('Share everything'),
                    subtitle: const Text(
                      'All patients, register definitions and entries'),
                    value: _all,
                    onChanged: (value) => setState(() => _all = value),
                  ),
                  if (!_all) ...[
                    const SizedBox(height: 8),
                    const Text('Choose patients',
                      style: TextStyle(fontWeight: FontWeight.w700)),
                    const Text(
                      'Linked clinical entries and their register definitions '
                      'will be included for each selected patient.',
                      style: TextStyle(fontSize: 12),
                    ),
                    for (final patient in patients)
                      CheckboxListTile(
                        key: Key('emr_share_patient_${patient.id}'),
                        title: Text(patient.fullName),
                        subtitle: Text(patient.patientCode),
                        value: _selectedPatients.contains(patient.id),
                        onChanged: (value) => setState(() {
                          if (value == true) {
                            _selectedPatients.add(patient.id);
                          } else {
                            _selectedPatients.remove(patient.id);
                          }
                        }),
                      ),
                  ],
                ],
                const SizedBox(height: 18),
                TextField(
                  key: const Key('emr_export_passphrase'),
                  controller: _pass,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Recovery passphrase (12+ characters) *',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _confirm,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Confirm recovery passphrase *',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'This file contains confidential information. Share it only '
                  'with an authorised recipient. Send the passphrase separately. '
                  'If the passphrase is lost, the encrypted file cannot be restored.',
                  style: TextStyle(fontSize: 12),
                ),
                if (_message != null) ...[
                  const SizedBox(height: 12),
                  Text(_message!, key: const Key('emr_export_message')),
                ],
                const SizedBox(height: 18),
                FilledButton.icon(
                  key: const Key('emr_create_encrypted_file'),
                  onPressed: _busy ? null : _export,
                  style: FilledButton.styleFrom(
                    backgroundColor: GsColors.crimson,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(52),
                  ),
                  icon: const Icon(Icons.lock_outline),
                  label: Text(_busy ? 'Encrypting...' : 'Save or share encrypted file'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
