import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:gs_ui/gs_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/emr_store.dart';
import '../services/export_service.dart';
import 'encrypted_export_page.dart';
import 'import_sync_json_page.dart';

/// A deliberate choice of safe data operations. Never render hundreds of
/// QR frames of clinical records or simulate a successful cloud upload.
class SyncPage extends StatelessWidget {
  const SyncPage({super.key, required this.store});
  final EmrStore store;

  void _open(BuildContext context, Widget child) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => child),
    );
  }

  Future<void> _shareExternalCsv(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final csv = ExportService.exportDeidentifiedLineList(store.patients);
      const filename = 'emr_deidentified_external_line_list.csv';
      await SharePlus.instance.share(ShareParams(files: [
        XFile.fromData(
          Uint8List.fromList(utf8.encode(csv)),
          mimeType: 'text/csv',
          name: filename,
        ),
      ], fileNameOverrides: const [filename]));
      messenger.showSnackBar(const SnackBar(
        content: Text('Review the recipient and confirm that sharing was completed.'),
      ));
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(
        'External CSV not created: $error',
      )));
    }
  }

  Future<void> _requestCloudBackup(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final uri = Uri.https('wa.me', '/233269609634', {
      'text': 'Hello, I would like to discuss optional private cloud backup for the EMR application.',
    });
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened) {
        messenger.showSnackBar(const SnackBar(
          content: Text('Unable to open WhatsApp on this device.'),
        ));
      }
    } catch (_) {
      messenger.showSnackBar(const SnackBar(
        content: Text('Unable to open WhatsApp on this device.'),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final pending = store.unsyncedRecordsCount;
    return Scaffold(
      appBar: AppBar(title: const Text('Data management')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
              children: [
                Text('Keep your records safe',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  )),
                const SizedBox(height: 8),
                Text('$pending local records are not yet confirmed on another device. '
                    'Saving a file does not mean records have synchronised.'),
                const SizedBox(height: 18),
                GsWorkstationGroup(children: [
                  GsWorkstationRow(
                    key: const Key('emr_data_send'),
                    icon: Icons.send_to_mobile_outlined,
                    label: 'Send records',
                    description: 'Share everything or selected patients in an encrypted JSON file',
                    onTap: () => _open(context,
                      EncryptedExportPage(store: store, purpose: 'share')),
                  ),
                  GsWorkstationRow(
                    key: const Key('emr_data_receive'),
                    icon: Icons.file_open_outlined,
                    label: 'Receive records',
                    description: 'Choose encrypted file, enter passphrase, review and merge',
                    onTap: () => _open(context,
                      ImportSyncJsonPage(store: store, purpose: 'share')),
                  ),
                ]),
                const SizedBox(height: 22),
                Text('Backup and restore',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700)),
                const SizedBox(height: 10),
                GsWorkstationGroup(children: [
                  GsWorkstationRow(
                    key: const Key('emr_data_backup'),
                    icon: Icons.lock_outline,
                    label: 'Backup this device',
                    description: 'Save a full encrypted .enc.json file',
                    onTap: () => _open(context,
                      EncryptedExportPage(store: store, purpose: 'backup')),
                  ),
                  GsWorkstationRow(
                    key: const Key('emr_data_restore'),
                    icon: Icons.settings_backup_restore_outlined,
                    label: 'Restore from file',
                    description: 'Review and merge a matching encrypted backup',
                    onTap: () => _open(context,
                      ImportSyncJsonPage(store: store, purpose: 'backup')),
                  ),
                ]),
                const SizedBox(height: 22),
                Text('Other ways to share',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700)),
                const SizedBox(height: 10),
                GsWorkstationGroup(children: [
                  GsWorkstationRow(
                    key: const Key('emr_data_qr'),
                    icon: Icons.qr_code_2_outlined,
                    label: 'Facility reference QR',
                    description: 'Reference only — not a pairing code or patient record',
                    onTap: () => _open(context,
                      _FacilityReferenceScreen(reference: store.facility.id)),
                  ),
                  GsWorkstationRow(
                    key: const Key('emr_data_external_csv'),
                    icon: Icons.table_chart_outlined,
                    label: 'External CSV line list',
                    description: 'De-identified sex and broad age bands only',
                    onTap: () => _shareExternalCsv(context),
                  ),
                ]),
                const SizedBox(height: 22),
                GsWorkstationGroup(children: [
                  GsWorkstationRow(
                    key: const Key('emr_data_cloud_contact'),
                    icon: Icons.cloud_outlined,
                    label: 'Request private cloud backup',
                    description: 'Optional paid service; no cloud sync is enabled in this app',
                    onTap: () => _requestCloudBackup(context),
                  ),
                ]),
                const SizedBox(height: 12),
                const Text(
                  'A facility reference QR never grants access to records. '
                  'Secure LAN pairing requires verified device identities and '
                  'authorised membership. Cloud backup is not automatically configured.',
                  style: TextStyle(fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FacilityReferenceScreen extends StatelessWidget {
  const _FacilityReferenceScreen({required this.reference});
  final String reference;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Facility reference')),
    body: SafeArea(child: Center(child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        SizedBox(width: 210, height: 210,
          child: QrImageView(data: 'gs-facility-ref/v1:$reference')),
        const SizedBox(height: 18),
        SelectableText(reference),
        const SizedBox(height: 12),
        const Text(
          'This QR contains only a facility reference. It is not a secure '
          'pairing token or an authorisation to access patient data.',
          textAlign: TextAlign.center,
        ),
      ]),
    ))),
  );
}
