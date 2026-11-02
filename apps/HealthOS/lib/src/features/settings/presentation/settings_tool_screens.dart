import 'package:flutter/material.dart';
import 'package:gs_healthos_onboarding/gs_healthos_onboarding.dart';

import '../../../shared/widgets/responsive_action_group.dart';
import '../../../theme/gs_brand.dart';
import '../../../theme/gs_spacing.dart';

class DataManagementScreen extends StatelessWidget {
  const DataManagementScreen({
    super.key,
    required this.cloudBackup,
    required this.cloudRestore,
    required this.localExport,
    required this.localImport,
    required this.bundleExport,
    required this.bundleImport,
  });

  final Future<void> Function() cloudBackup,
      cloudRestore,
      localExport,
      localImport,
      bundleExport,
      bundleImport;

  @override
  Widget build(BuildContext context) {
    final brand = Theme.of(context).extension<GSBrandExtension>() ??
        GSBrandExtension.godsway;

    return Scaffold(
      appBar: AppBar(title: const Text('Data Backup, Restore & Exchange')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(GSSpacing.md),
          children: [
            Text(
              'DATA BACKUP, RESTORE & CLINICAL EXCHANGE',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: brand.muted,
                letterSpacing: 0.6,
              ),
            ),
            const SizedBox(height: GSSpacing.sm),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(GSSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: brand.accentGlow,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            Icons.cloud_sync_outlined,
                            color: brand.accent,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Cloud Safe Storage (Backup & Restore)',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Synchronize authenticated encrypted snapshots to the central Cloud Safe vault or restore facility database.',
                                style: TextStyle(fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      children: [
                        FilledButton.icon(
                          key: const Key('btn_settings_cloud_backup'),
                          onPressed: cloudBackup,
                          icon:
                              const Icon(Icons.cloud_upload_outlined, size: 16),
                          label: const Text('Backup to Cloud Safe'),
                        ),
                        OutlinedButton.icon(
                          key: const Key('btn_settings_cloud_restore'),
                          onPressed: cloudRestore,
                          icon: const Icon(
                            Icons.cloud_download_outlined,
                            size: 16,
                          ),
                          label: const Text('Restore from Cloud Safe'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: GSSpacing.xs),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(GSSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: brand.accentGlow,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            Icons.security_outlined,
                            color: brand.accent,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Local Encrypted Backup (.json File)',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Export an encrypted JSON file with passphrase security or restore from a previously saved local backup.',
                                style: TextStyle(fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      children: [
                        FilledButton.tonalIcon(
                          key: const Key('btn_settings_export_backup'),
                          onPressed: localExport,
                          icon: const Icon(
                            Icons.file_download_outlined,
                            size: 16,
                          ),
                          label: const Text('Export Encrypted Backup'),
                        ),
                        OutlinedButton.icon(
                          key: const Key('btn_settings_import_backup'),
                          onPressed: localImport,
                          icon:
                              const Icon(Icons.file_upload_outlined, size: 16),
                          label: const Text('Import & Restore Backup'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: GSSpacing.xs),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(GSSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: brand.accentGlow,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child:
                              Icon(Icons.share_outlined, color: brand.accent),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Portable Clinical Data Sharing (Exchange Bundle)',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Export interoperable clinical bundles for patient referrals or import data shared by other facilities and myHealth companion apps.',
                                style: TextStyle(fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      children: [
                        FilledButton.tonalIcon(
                          key: const Key('btn_settings_export_bundle'),
                          onPressed: bundleExport,
                          icon: const Icon(Icons.share, size: 16),
                          label: const Text('Export Clinical Bundle'),
                        ),
                        OutlinedButton.icon(
                          key: const Key('btn_settings_import_bundle'),
                          onPressed: bundleImport,
                          icon: const Icon(Icons.input_outlined, size: 16),
                          label: const Text('Import Clinical Bundle'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class TrainingDataScreen extends StatelessWidget {
  const TrainingDataScreen({
    super.key,
    required this.seed,
    required this.clear,
  });

  final Future<void> Function() seed, clear;

  @override
  Widget build(BuildContext context) {
    final brand = Theme.of(context).extension<GSBrandExtension>() ??
        GSBrandExtension.godsway;

    return Scaffold(
      appBar: AppBar(title: const Text('Training & Evaluation Sandbox')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(GSSpacing.md),
          children: [
            Text(
              'TRAINING & EVALUATION SANDBOX',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: brand.muted,
                letterSpacing: 0.6,
              ),
            ),
            const SizedBox(height: GSSpacing.sm),
            Material(
              color: brand.cardSolid,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(brand.cardRadius),
                side: BorderSide(color: brand.border),
              ),
              child: Padding(
                padding: const EdgeInsets.all(GSSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: brand.accentGlow,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child:
                              Icon(Icons.school_outlined, color: brand.accent),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Text(
                            'Isolated Training Environment',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Training records allow staff practice and workflow drills. Simulated records are completely isolated and never mixed with real patient care or DHIMS2 reports.',
                      style: TextStyle(fontSize: 12, color: brand.muted),
                    ),
                    const SizedBox(height: GSSpacing.md),
                    Wrap(
                      spacing: 12,
                      runSpacing: 10,
                      children: [
                        FilledButton.icon(
                          key: const Key('btn_seed_training_data'),
                          onPressed: seed,
                          icon: const Icon(Icons.download_done),
                          label: const Text('Seed Training Data'),
                        ),
                        OutlinedButton.icon(
                          key: const Key('btn_clear_training_data'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.red.shade700,
                            side: BorderSide(color: Colors.red.shade300),
                          ),
                          onPressed: clear,
                          icon: const Icon(Icons.delete_sweep_outlined),
                          label: const Text('Clear Training Data'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A device-friendly licensing workspace backed by the persisted facility
/// entitlement. Cloud validation updates that same local record so the app can
/// continue to enforce the last verified licence while offline.
class SoftwareLicensingScreen extends StatefulWidget {
  const SoftwareLicensingScreen({super.key});

  @override
  State<SoftwareLicensingScreen> createState() =>
      _SoftwareLicensingScreenState();
}

class _SoftwareLicensingScreenState extends State<SoftwareLicensingScreen> {
  final _renewalKeyController = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _renewalKeyController.dispose();
    super.dispose();
  }

  SoftwareLicenceConfig get _licence =>
      OnboardingService.instance.softwareLicence;

  Future<void> _applyRenewalKey() async {
    final key = _renewalKeyController.text.trim();
    if (key.isEmpty) {
      _showMessage('Enter the renewal key supplied to this facility.');
      return;
    }

    setState(() => _busy = true);
    final renewed = await OnboardingService.instance.renewSoftwareLicence(
      renewalKey: key,
    );
    if (!mounted) return;
    setState(() => _busy = false);

    if (renewed) {
      _renewalKeyController.clear();
      _showMessage(
        'Licence updated and saved for offline operation.',
        success: true,
      );
    } else {
      _showMessage('This licence key is not recognised. Check it and retry.');
    }
  }

  Future<void> _syncFromCloud() async {
    setState(() => _busy = true);
    final synced = await OnboardingService.instance.syncRemoteLicence();
    if (!mounted) return;
    setState(() => _busy = false);
    _showMessage(
      synced
          ? 'Cloud entitlement verified and saved on this device.'
          : 'Cloud licence could not be refreshed. The saved offline entitlement remains in use.',
      success: synced,
    );
  }

  void _showMessage(String message, {bool success = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: success ? Colors.green : Colors.orange,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final licence = _licence;
    final expired = licence.isExpired;
    final status = expired ? 'Expired' : licence.status;
    final statusColor = expired ? Colors.red : Colors.teal;

    return Scaffold(
      appBar: AppBar(title: const Text('Software Licensing')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Manage the facility software entitlement. A verified entitlement is stored on this device for offline operation.',
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: 20),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Current entitlement',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                        _StatusPill(
                            label: status.toUpperCase(), color: statusColor),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _LicenceDetail(
                        label: 'Product edition', value: licence.edition),
                    _LicenceDetail(
                      label: 'Expiry',
                      value: licence.effectiveExpiresAt,
                    ),
                    _LicenceDetail(
                      label: 'Days remaining',
                      value: '${licence.daysRemaining} days',
                    ),
                    _LicenceDetail(
                      label: 'Authorised offline devices',
                      value: '${licence.allowedDevices} local devices',
                    ),
                    _LicenceDetail(
                      label: 'Last cloud verification',
                      value: _formatTimestamp(licence.lastCloudSyncAt),
                    ),
                    const SizedBox(height: 8),
                    Text(licence.disclaimer),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Renew or verify',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _renewalKeyController,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.vpn_key_outlined),
                labelText: 'Licence renewal key',
                hintText: 'HEALTHOS-LIC-…',
              ),
            ),
            const SizedBox(height: 12),
            ResponsiveActionGroup(
              children: [
                FilledButton.icon(
                  onPressed: _busy ? null : _applyRenewalKey,
                  icon: const Icon(Icons.check_circle_outline),
                  label: const Text('Apply Renewal Key'),
                ),
                OutlinedButton.icon(
                  onPressed: _busy ? null : _syncFromCloud,
                  icon: _busy
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.cloud_sync_outlined),
                  label: const Text('Sync Remote Licence'),
                ),
              ],
            ),
            const SizedBox(height: 20),
            const Card(
              child: ListTile(
                leading: const Icon(Icons.cloud_done_outlined),
                title: const Text('Backups and data recovery'),
                subtitle: const Text(
                  'Cloud Safe and encrypted local backups are managed separately in Data Management.',
                ),
                trailing: const Icon(Icons.info_outline),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatTimestamp(String? timestamp) {
    if (timestamp == null || timestamp.isEmpty) return 'Not yet verified';
    return timestamp.replaceFirst('T', ' ').split('.').first;
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(color: color, fontWeight: FontWeight.w800),
        ),
      );
}

class _LicenceDetail extends StatelessWidget {
  const _LicenceDetail({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 145,
              child: Text(
                label,
                style: TextStyle(color: Theme.of(context).hintColor),
              ),
            ),
            Expanded(
              child: Text(value,
                  style: const TextStyle(fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      );
}
