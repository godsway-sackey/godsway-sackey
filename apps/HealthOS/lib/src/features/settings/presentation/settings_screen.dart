import 'package:flutter/material.dart';

import '../../../theme/gs_brand.dart';
import '../../../theme/gs_spacing.dart';
import '../../../core/data/health_centre_local_store.dart';
import '../../../core/domain/facility.dart';
import '../../../core/domain/worker.dart';
import '../../../shared/widgets/responsive_scaffold.dart';
import 'settings_tool_screens.dart';
import 'facility_lab_settings_screen.dart';
import 'facility_fp_pricing_settings_screen.dart';
import '../../child_health/presentation/epi_annual_target_form_screen.dart';
import '../../dashboard/presentation/module_activation_dialog.dart';

import 'package:flutter/services.dart';
import 'package:gs_healthos_core/gs_healthos_core.dart';
import 'package:gs_healthos_onboarding/gs_healthos_onboarding.dart';
import '../../../core/data/healthos_backup_manager.dart';
import '../../../shared/utils/file_download_helper.dart';

class SettingsScreen extends StatefulWidget {
  final ValueChanged<HealthCentreWorkspace> onNavigate;
  final VoidCallback onResetData;

  final VoidCallback? onLogout;

  const SettingsScreen({
    super.key,
    required this.onNavigate,
    required this.onResetData,
    this.onLogout,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  Facility? _facility;
  Worker? _worker;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final fac = await HealthCentreLocalStore.instance.facility.getFacility();
    final worker = await HealthCentreLocalStore.instance.workers.getActiveWorker();
    if (mounted) {
      setState(() {
        _facility = fac;
        _worker = worker;
        _loading = false;
      });
    }
  }

  Future<void> _showCloudSafeBackupDialog() async {
    final passCtrl = TextEditingController();
    bool obscure = true;
    bool isUploading = false;
    String? errorText;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.cloud_upload_outlined, color: Colors.blue),
              SizedBox(width: 8),
              Text('Cloud Safe Backup'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Upload an authenticated, encrypted snapshot of the facility database to the Cloud Safe vault.',
                style: TextStyle(fontSize: 13),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: passCtrl,
                obscureText: obscure,
                decoration: InputDecoration(
                  labelText: 'Encryption Passphrase',
                  hintText: 'Enter secure passphrase (min 6 chars)',
                  errorText: errorText,
                  suffixIcon: IconButton(
                    icon:
                        Icon(obscure ? Icons.visibility_off : Icons.visibility),
                    onPressed: () => setDialogState(() => obscure = !obscure),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: isUploading ? null : () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton.icon(
              onPressed: isUploading
                  ? null
                  : () async {
                      final pass = passCtrl.text.trim();
                      if (pass.length < 6) {
                        setDialogState(() => errorText =
                            'Passphrase must be at least 6 characters');
                        return;
                      }
                      setDialogState(() {
                        isUploading = true;
                        errorText = null;
                      });
                      try {
                        final ok =
                            await HealthOsBackupManager.pushCloudSafeBackup(
                                passphrase: pass);
                        await OnboardingService.instance
                            .recordCloudBackupTimestamp();
                        if (ctx.mounted) Navigator.of(ctx).pop();
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(ok
                                  ? 'Cloud Safe backup uploaded and verified successfully.'
                                  : 'Backup encrypted locally and queued (Cloud server offline or unreachable).'),
                              backgroundColor:
                                  ok ? Colors.green : Colors.orange,
                            ),
                          );
                          setState(() {});
                        }
                      } catch (e) {
                        setDialogState(() {
                          isUploading = false;
                          errorText = 'Backup failed: $e';
                        });
                      }
                    },
              icon: isUploading
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.cloud_upload),
              label: const Text('Upload to Cloud Safe'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showCloudSafeRestoreDialog() async {
    final passCtrl = TextEditingController();
    bool obscure = true;
    bool isRestoring = false;
    String? errorText;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.cloud_download_outlined, color: Colors.blue),
              SizedBox(width: 8),
              Text('Restore from Cloud Safe'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Fetch and restore the latest encrypted facility snapshot from central Cloud Safe storage.',
                style: TextStyle(fontSize: 13),
              ),
              const SizedBox(height: 12),
              const Text(
                'Notice: Restoring will merge snapshot records into your local facility storage.',
                style: TextStyle(
                    fontSize: 12,
                    color: Colors.orange,
                    fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: passCtrl,
                obscureText: obscure,
                decoration: InputDecoration(
                  labelText: 'Decryption Passphrase',
                  hintText: 'Enter your vault decryption passphrase',
                  errorText: errorText,
                  suffixIcon: IconButton(
                    icon:
                        Icon(obscure ? Icons.visibility_off : Icons.visibility),
                    onPressed: () => setDialogState(() => obscure = !obscure),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: isRestoring ? null : () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton.icon(
              onPressed: isRestoring
                  ? null
                  : () async {
                      final pass = passCtrl.text.trim();
                      if (pass.isEmpty) {
                        setDialogState(
                            () => errorText = 'Passphrase is required');
                        return;
                      }
                      setDialogState(() {
                        isRestoring = true;
                        errorText = null;
                      });
                      try {
                        final report =
                            await HealthOsBackupManager.restoreFromCloudSafe(
                                passphrase: pass);
                        if (ctx.mounted) Navigator.of(ctx).pop();
                        widget.onResetData();
                        await _loadSettings();
                        if (mounted) {
                          _showRestoreSuccessDialog(report);
                        }
                      } catch (e) {
                        setDialogState(() {
                          isRestoring = false;
                          errorText = '$e'
                              .replaceAll('Exception: ', '')
                              .replaceAll('StateError: ', '');
                        });
                      }
                    },
              icon: isRestoring
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.cloud_download),
              label: const Text('Restore Database'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showExportEncryptedBackupDialog() async {
    final passCtrl = TextEditingController();
    bool obscure = true;
    bool isExporting = false;
    String? errorText;

    final vault = await HealthOsBackupManager.exportVault();

    if (!mounted) return;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.shield_outlined, color: Colors.teal),
              SizedBox(width: 8),
              Text('Export Encrypted Backup'),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Create an authenticated, AES-256 HMAC encrypted backup file (.enc.json) for safe offline storage or facility migration.',
                  style: TextStyle(fontSize: 13),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Facility: ${vault.facilityName}',
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 12)),
                      const SizedBox(height: 4),
                      Text(
                          'Patients: ${vault.summary['patients'] ?? 0} • Encounters: ${vault.summary['encounters'] ?? 0} • Stock items: ${vault.summary['stockItems'] ?? 0}',
                          style: const TextStyle(fontSize: 11)),
                      Text(
                          'Claims: ${vault.summary['claims'] ?? 0} • Diagnostics: ${(vault.summary['diagnosticOrders'] ?? 0) + (vault.summary['diagnosticResults'] ?? 0)}',
                          style: const TextStyle(fontSize: 11)),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: passCtrl,
                  obscureText: obscure,
                  decoration: InputDecoration(
                    labelText: 'Passphrase (min 6 characters)',
                    errorText: errorText,
                    suffixIcon: IconButton(
                      icon: Icon(
                          obscure ? Icons.visibility_off : Icons.visibility),
                      onPressed: () => setDialogState(() => obscure = !obscure),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Keep this passphrase safe. Without it, this backup file cannot be decrypted or restored on any device.',
                  style: TextStyle(fontSize: 11, color: Colors.black54),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: isExporting ? null : () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton.icon(
              onPressed: isExporting
                  ? null
                  : () async {
                      final pass = passCtrl.text.trim();
                      if (pass.length < 6) {
                        setDialogState(() => errorText =
                            'Passphrase must be at least 6 characters');
                        return;
                      }
                      setDialogState(() {
                        isExporting = true;
                        errorText = null;
                      });
                      try {
                        final encryptedJson = await HealthOsBackupManager
                            .exportEncryptedBackupJson(passphrase: pass);
                        final dateStr = DateTime.now()
                            .toUtc()
                            .toIso8601String()
                            .substring(0, 10);
                        final filename =
                            'healthos_backup_${vault.facilityId}_$dateStr.enc.json';

                        await FileDownloadHelper.downloadFile(
                          filename: filename,
                          content: encryptedJson,
                          mimeType: 'application/json',
                        );
                        await Clipboard.setData(
                            ClipboardData(text: encryptedJson));

                        if (ctx.mounted) Navigator.of(ctx).pop();
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                  'Encrypted backup exported to $filename and copied to clipboard!'),
                              backgroundColor: Colors.teal.shade800,
                            ),
                          );
                        }
                      } catch (e) {
                        setDialogState(() {
                          isExporting = false;
                          errorText = 'Export failed: $e';
                        });
                      }
                    },
              icon: isExporting
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.file_download),
              label: const Text('Export & Download'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showImportEncryptedBackupDialog() async {
    final jsonCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    bool obscure = true;
    bool isRestoring = false;
    String? errorText;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.file_upload_outlined, color: Colors.indigo),
              SizedBox(width: 8),
              Text('Import & Restore Backup'),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Restore a previously exported .enc.json backup. Paste the encrypted JSON contents below.',
                  style: TextStyle(fontSize: 13),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Text('Backup Payload:',
                        style: TextStyle(
                            fontWeight: FontWeight.w600, fontSize: 12)),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: () async {
                        final data = await Clipboard.getData('text/plain');
                        if (data?.text != null && data!.text!.isNotEmpty) {
                          setDialogState(() {
                            jsonCtrl.text = data.text!;
                          });
                        }
                      },
                      icon: const Icon(Icons.content_paste, size: 14),
                      label: const Text('Paste from Clipboard',
                          style: TextStyle(fontSize: 12)),
                    ),
                  ],
                ),
                TextField(
                  controller: jsonCtrl,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    hintText:
                        'Paste {"format": "healthos-vault-encrypted-v1", ...} here',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: passCtrl,
                  obscureText: obscure,
                  decoration: InputDecoration(
                    labelText: 'Decryption Passphrase',
                    errorText: errorText,
                    suffixIcon: IconButton(
                      icon: Icon(
                          obscure ? Icons.visibility_off : Icons.visibility),
                      onPressed: () => setDialogState(() => obscure = !obscure),
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: isRestoring ? null : () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton.icon(
              onPressed: isRestoring
                  ? null
                  : () async {
                      final raw = jsonCtrl.text.trim();
                      final pass = passCtrl.text.trim();
                      if (raw.isEmpty) {
                        setDialogState(() =>
                            errorText = 'Please paste the backup JSON payload');
                        return;
                      }
                      if (pass.isEmpty) {
                        setDialogState(() => errorText =
                            'Passphrase is required to decrypt backup');
                        return;
                      }
                      setDialogState(() {
                        isRestoring = true;
                        errorText = null;
                      });
                      try {
                        final report = await HealthOsBackupManager
                            .importAndRestoreEncryptedBackup(
                          raw,
                          passphrase: pass,
                        );
                        if (ctx.mounted) Navigator.of(ctx).pop();
                        widget.onResetData();
                        await _loadSettings();
                        if (mounted) {
                          _showRestoreSuccessDialog(report);
                        }
                      } catch (e) {
                        setDialogState(() {
                          isRestoring = false;
                          errorText = '$e'
                              .replaceAll('Exception: ', '')
                              .replaceAll('StateError: ', '')
                              .replaceAll('ArgumentError: ', '');
                        });
                      }
                    },
              icon: isRestoring
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.restore),
              label: const Text('Decrypt & Restore'),
            ),
          ],
        ),
      ),
    );
  }

  void _showRestoreSuccessDialog(HealthOsRestoreReport report) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.check_circle, color: Colors.green),
            SizedBox(width: 8),
            Text('Database Restored'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
                'Successfully restored ${report.totalRecords} records into ${report.facilityName}.'),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'Patients: ${report.patients}\n'
                'Encounters: ${report.encounters}\n'
                'Stock items: ${report.stockItems}\n'
                'Claims: ${report.claims}\n'
                'Maternal visits: ${report.ancVisits + report.pncVisits + report.deliveries}\n'
                'Vaccine doses: ${report.vaccineDoses}\n'
                'Transactions: ${report.financeTransactions}',
                style: const TextStyle(fontSize: 12, height: 1.4),
              ),
            ),
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  Future<void> _showExportPatientBundleDialog() async {
    final patients =
        await HealthCentreLocalStore.instance.patients.getPatients();
    if (!mounted) return;
    if (patients.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('No registered patients found to export bundle.')),
      );
      return;
    }

    String selectedId = patients.first.id;
    bool isExporting = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.share_outlined, color: Colors.teal),
              SizedBox(width: 8),
              Text('Export Clinical Bundle'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Create a portable, interoperable clinical exchange bundle for inter-facility referral or patient companion app sync.',
                style: TextStyle(fontSize: 13),
              ),
              const SizedBox(height: 16),
              const Text('Select Patient:',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                initialValue: selectedId,
                isExpanded: true,
                items: patients
                    .map((p) => DropdownMenuItem(
                          value: p.id,
                          child: Text('${p.fullName} (${p.folderNumber})',
                              overflow: TextOverflow.ellipsis),
                        ))
                    .toList(),
                onChanged: (val) {
                  if (val != null) setDialogState(() => selectedId = val);
                },
                decoration: const InputDecoration(border: OutlineInputBorder()),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: isExporting ? null : () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton.icon(
              onPressed: isExporting
                  ? null
                  : () async {
                      setDialogState(() => isExporting = true);
                      try {
                        final bundle = await HealthOsBackupManager
                            .exportPatientExchangeBundle(selectedId);
                        final jsonStr = bundle.encode();
                        final filename =
                            'patient_bundle_${selectedId}_${DateTime.now().toUtc().toIso8601String().substring(0, 10)}.json';

                        await FileDownloadHelper.downloadFile(
                          filename: filename,
                          content: jsonStr,
                          mimeType: 'application/json',
                        );
                        await Clipboard.setData(ClipboardData(text: jsonStr));

                        if (ctx.mounted) Navigator.of(ctx).pop();
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                  'Clinical bundle for ${bundle.patient['fullName']} exported and copied to clipboard!'),
                              backgroundColor: Colors.teal.shade800,
                            ),
                          );
                        }
                      } catch (e) {
                        setDialogState(() => isExporting = false);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Export failed: $e')),
                          );
                        }
                      }
                    },
              icon: isExporting
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.download),
              label: const Text('Export Bundle'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showImportPatientBundleDialog() async {
    final bundleCtrl = TextEditingController();
    bool isImporting = false;
    String? errorText;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.input_outlined, color: Colors.teal),
              SizedBox(width: 8),
              Text('Import Clinical Bundle'),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Import a shared clinical bundle received from another facility or the myHealth patient companion app.',
                  style: TextStyle(fontSize: 13),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Text('Bundle JSON:',
                        style: TextStyle(
                            fontWeight: FontWeight.w600, fontSize: 12)),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: () async {
                        final data = await Clipboard.getData('text/plain');
                        if (data?.text != null && data!.text!.isNotEmpty) {
                          setDialogState(() {
                            bundleCtrl.text = data.text!;
                          });
                        }
                      },
                      icon: const Icon(Icons.content_paste, size: 14),
                      label: const Text('Paste from Clipboard',
                          style: TextStyle(fontSize: 12)),
                    ),
                  ],
                ),
                TextField(
                  controller: bundleCtrl,
                  maxLines: 5,
                  decoration: InputDecoration(
                    hintText:
                        'Paste {"format": "healthos-patient-exchange-bundle-v1", ...} here',
                    errorText: errorText,
                    border: const OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: isImporting ? null : () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton.icon(
              onPressed: isImporting
                  ? null
                  : () async {
                      final raw = bundleCtrl.text.trim();
                      if (raw.isEmpty) {
                        setDialogState(() => errorText =
                            'Please enter or paste the bundle JSON');
                        return;
                      }
                      setDialogState(() {
                        isImporting = true;
                        errorText = null;
                      });
                      try {
                        final msg = await HealthOsBackupManager
                            .importPatientExchangeBundle(raw);
                        if (ctx.mounted) Navigator.of(ctx).pop();
                        widget.onResetData();
                        await _loadSettings();
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(msg),
                              backgroundColor: Colors.teal.shade800,
                            ),
                          );
                        }
                      } catch (e) {
                        setDialogState(() {
                          isImporting = false;
                          errorText = '$e'
                              .replaceAll('Exception: ', '')
                              .replaceAll('ArgumentError: ', '');
                        });
                      }
                    },
              icon: isImporting
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.save_alt),
              label: const Text('Import & Merge'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final brand = Theme.of(context).extension<GSBrandExtension>() ??
        GSBrandExtension.godsway;
    return ResponsiveScaffold(
      title: 'Settings',
      activeWorkspace: HealthCentreWorkspace.settings,
      onWorkspaceSelected: widget.onNavigate,
      onLogout: widget.onLogout,
      showBack: true,
      onBack: () => widget.onNavigate(HealthCentreWorkspace.services),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              key: const ValueKey('hc_settings_list'),
              padding: const EdgeInsets.all(GSSpacing.md),
              children: [
                Text(
                  'Facility Settings',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: brand.text,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Facility configuration and system tools',
                  style: TextStyle(color: brand.muted, fontSize: 13),
                ),
                const SizedBox(height: GSSpacing.md),

                // SECTION 1: CLINICAL CONFIGURATION & TARIFFS
                Card(
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(16),
                    leading: const CircleAvatar(
                      radius: 24,
                      child: Icon(Icons.flag_outlined),
                    ),
                    title: const Text('EPI Demographic Annual Targets',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: const Text('Set annual population cohorts and monthly immunisation targets.'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => EpiAnnualTargetFormScreen(
                          targetYear: DateTime.now().year,
                          facility: _facility,
                          worker: _worker,
                          onNavigate: widget.onNavigate,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: GSSpacing.sm),
                Card(
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(16),
                    leading: const CircleAvatar(
                      radius: 24,
                      child: Icon(Icons.science_outlined),
                    ),
                    title: const Text('Lab Tests & Point-of-Care Charges',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: const Text('Configure laboratory test fee schedules and authorized diagnostic panels.'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => FacilityLabSettingsScreen(onNavigate: widget.onNavigate),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: GSSpacing.sm),
                Card(
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(16),
                    leading: const CircleAvatar(
                      radius: 24,
                      child: Icon(Icons.family_restroom_outlined),
                    ),
                    title: const Text('FP Tariffs & Retained Revenue %',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: const Text('Family Planning service charges and retained user-fee percentages.'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => FacilityFpPricingSettingsScreen(onNavigate: widget.onNavigate),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: GSSpacing.sm),
                Card(
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(16),
                    leading: const CircleAvatar(
                      radius: 24,
                      child: Icon(Icons.inventory_2_outlined),
                    ),
                    title: const Text('Seed Standard Essential Commodities',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: const Text('Populate facility store with standard medicines, consumables and FP commodities.'),
                    trailing: const Icon(Icons.download_rounded),
                    onTap: () async {
                      final messenger = ScaffoldMessenger.of(context);
                      await HealthCentreLocalStore.instance.inventory.seedCommodityGroups(groupIds: {'all'});
                      messenger.showSnackBar(
                        const SnackBar(content: Text('Standard Essential Commodities seeded into inventory.')),
                      );
                    },
                  ),
                ),
                const SizedBox(height: GSSpacing.md),

                // SECTION 2: FACILITY GOVERNANCE
                Text(
                  'FACILITY GOVERNANCE',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: brand.muted,
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: GSSpacing.sm),
                Card(
                  key: const Key('settings_governance_0'),
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(16),
                    leading: const CircleAvatar(
                      radius: 24,
                      child: Icon(Icons.local_hospital_outlined),
                    ),
                    title: const Text('Facility Profile',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(
                      '${_facility?.name ?? "Your facility"} · ${_facility?.tierDisplayName ?? "Facility"}\n'
                      '${_facility?.district ?? "District"}, ${_facility?.region ?? "Region"}',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const FacilityAdminWorkspace(initialTab: 0, showNavigation: false),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: GSSpacing.sm),
                Card(
                  key: const Key('settings_governance_1'),
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(16),
                    leading: const CircleAvatar(
                      radius: 24,
                      child: Icon(Icons.people_outline),
                    ),
                    title: const Text('Staff & User Accounts',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: const Text('Manage clinician logins, roles, and 6-digit access PIN credentials.'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const FacilityAdminWorkspace(initialTab: 1, showNavigation: false),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: GSSpacing.sm),
                Card(
                  key: const Key('settings_governance_2'),
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(16),
                    leading: const CircleAvatar(
                      radius: 24,
                      child: Icon(Icons.medical_services_outlined),
                    ),
                    title: const Text('Services & Capabilities',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: const Text('Authorised clinical services and tier capabilities.'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const FacilityAdminWorkspace(initialTab: 3, showNavigation: false),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: GSSpacing.sm),
                Card(
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(16),
                    leading: const CircleAvatar(
                      radius: 24,
                      child: Icon(Icons.key_rounded),
                    ),
                    title: const Text('Licence & Module Activation',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: const Text('Activate clinical groups with 16-digit codes or manage signed licenses.'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => ModuleActivationDialog.show(context),
                  ),
                ),
                const SizedBox(height: GSSpacing.md),

                // SECTION 2: SYSTEM & DATA TOOLS
                Text(
                  'SYSTEM & DATA TOOLS',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: brand.muted,
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: GSSpacing.sm),
                Card(
                  child: ListTile(
                    key: const Key('settings_user_profile'),
                    contentPadding: const EdgeInsets.all(16),
                    leading: const CircleAvatar(
                        radius: 24, child: Icon(Icons.person_outline)),
                    title: const Text('User Profile',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(
                      '${_worker?.displayName ?? "Signed-in user"}\n'
                      '${_worker?.role ?? "Clinical staff"} · '
                      '${_facility?.name ?? "Facility not selected"}',
                    ),
                  ),
                ),
                const SizedBox(height: GSSpacing.sm),
                Card(
                  child: ListTile(
                    key: const Key('settings_data_management'),
                    contentPadding: const EdgeInsets.all(16),
                    leading: const CircleAvatar(
                        radius: 24, child: Icon(Icons.backup_outlined)),
                    title: const Text('Data Management',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: const Text(
                      'Encrypted complete backups, restore, verification and clinical exchange. Keep independent recovery copies.'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => DataManagementScreen(
                          cloudBackup: _showCloudSafeBackupDialog,
                          cloudRestore: _showCloudSafeRestoreDialog,
                          localExport: _showExportEncryptedBackupDialog,
                          localImport: _showImportEncryptedBackupDialog,
                          bundleExport: _showExportPatientBundleDialog,
                          bundleImport: _showImportPatientBundleDialog,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: GSSpacing.sm),
                Card(
                  child: ListTile(
                    key: const Key('settings_training_data'),
                    contentPadding: const EdgeInsets.all(16),
                    leading: const CircleAvatar(
                        radius: 24, child: Icon(Icons.model_training_outlined)),
                    title: const Text('Training & Evaluation Sandbox',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: const Text(
                      'Seed or clear fictional 100-patient clinical evaluation cohort for offline training.'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => TrainingDataScreen(
                          seed: () async {
                            await HealthCentreLocalStore.instance.seedEvaluationData();
                            await HealthCentreLocalStore.instance.reload();
                          },
                          clear: () async {
                            await HealthCentreLocalStore.instance.clearTrainingData();
                            await HealthCentreLocalStore.instance.reload();
                          },
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: GSSpacing.md),
                Text(
                  'Clinical histories remain under facility control. Settings do not allow deleting a facility or changing its authorised identity.',
                  style: TextStyle(color: brand.muted),
                ),
              ],
            ),
    );
  }


}
