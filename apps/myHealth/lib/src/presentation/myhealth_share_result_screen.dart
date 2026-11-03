import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:gs_data_exchange/gs_data_exchange.dart';
import 'package:share_plus/share_plus.dart';

import '../models/myhealth_share.dart';
import '../theme/gs_spacing.dart';

/// Full-screen review of selected records. Clinical contents are never shown
/// in QR frames or copied as plaintext to the device clipboard.
class MyHealthShareResultScreen extends StatefulWidget {
  const MyHealthShareResultScreen({super.key, required this.bundle});
  final MyHealthShareBundle bundle;

  @override
  State<MyHealthShareResultScreen> createState() =>
      _MyHealthShareResultScreenState();
}

class _MyHealthShareResultScreenState extends State<MyHealthShareResultScreen> {
  final _pass = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;
  String? _message;

  @override
  void dispose() {
    _pass.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _shareEncrypted() async {
    if (_busy) return;
    if (widget.bundle.destination.facilityId?.isNotEmpty != true) {
      setState(() => _message =
          'A verified destination facility ID is needed to prepare this file.');
      return;
    }
    if (_pass.text.trim().length < 12 || _pass.text != _confirm.text) {
      setState(() => _message =
          'Use the same recovery passphrase of at least 12 characters in both fields.');
      return;
    }
    setState(() { _busy = true; _message = null; });
    try {
      final encrypted = await GsEncryptedExchange.encrypt(
        json: widget.bundle.encodePayload(),
        passphrase: _pass.text,
        appId: 'gs-myhealth',
        facilityId: widget.bundle.destination.facilityId!,
        purpose: 'share',
      );
      final filename = 'myhealth_share_'
          '${DateTime.now().toUtc().toIso8601String().substring(0, 10)}.enc.json';
      await SharePlus.instance.share(ShareParams(
        files: [XFile.fromData(
          Uint8List.fromList(utf8.encode(encrypted)),
          mimeType: 'application/json',
          name: filename,
        )],
        text: 'Encrypted myHealth share. Communicate the recovery passphrase '
            'through a separate trusted channel.',
        fileNameOverrides: [filename],
      ));
      if (mounted) setState(() => _message =
          'Encrypted file prepared. Confirm it was saved or sent. The '
          'receiving clinic must support the GS encrypted-exchange format.');
    } catch (error) {
      if (mounted) setState(() => _message =
          'Encrypted sharing could not be completed: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final target = widget.bundle.destination;
    return Scaffold(
      appBar: AppBar(title: const Text('Share records')),
      body: SafeArea(child: Center(child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: ListView(
          padding: const EdgeInsets.symmetric(
            horizontal: GSSpacing.phonePagePadding, vertical: 20),
          children: [
            Text('Your selection is ready',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            const Text('Only the information you selected will be included. '
                'Share an encrypted JSON file; no clinical records are placed in QR codes.'),
            const SizedBox(height: 18),
            Card(child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Destination', style: TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  Text(target.facilityName),
                  const SizedBox(height: 10),
                  Text('${widget.bundle.profile.length} profile fields • '
                    '${widget.bundle.recordCount} records • '
                    '${widget.bundle.diaryCount} check-ins'),
                ],
              ),
            )),
            const SizedBox(height: 18),
            TextField(
              key: const Key('myhealth_share_passphrase'),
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
            const Text('Give the file only to the intended authorised clinic '
                'and share the passphrase separately. Existing clinic software '
                'may need a compatible encrypted-file importer.',
                style: TextStyle(fontSize: 12)),
            if (_message != null) ...[
              const SizedBox(height: 14),
              Text(_message!, key: const Key('myhealth_share_result')),
            ],
            const SizedBox(height: 20),
            FilledButton.icon(
              key: const Key('myhealth_share_encrypted_file'),
              onPressed: _busy ? null : _shareEncrypted,
              icon: const Icon(Icons.lock_outline),
              label: Text(_busy ? 'Encrypting...' : 'Save or share encrypted file'),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Return to selection'),
            ),
          ],
        ),
      ))),
    );
  }
}
