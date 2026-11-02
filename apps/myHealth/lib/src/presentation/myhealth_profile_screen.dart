import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/consent_grant.dart';
import '../models/myhealth_family.dart';
import '../models/myhealth_preferences.dart';
import '../models/patient_profile.dart';
import '../services/myhealth_service.dart';
import '../theme/gs_brand.dart';
import '../theme/gs_spacing.dart';
import '../theme/theme_controller.dart';
import '../utils/app_build_info.dart';
import '../utils/file_download.dart';
import '../utils/secure_vault_crypto.dart';
import 'daily_check_in_setup_screen.dart';
import 'dialogs/export_records_dialog.dart';
import 'myhealth_feedback_screen.dart';
import 'myhealth_profile_form_screen.dart';
import 'myhealth_share_screen.dart';
import 'widgets/myhealth_ui.dart';

/// "More / Profile" screen modelled on the prototype:
/// 1. Master Patient Profile details (UUID, demographics, edit)
/// 2. Linked Dependants (Master/Sub UUID family vaults for children/elderly parents)
/// 3. Offline Data Portability (Share via QR/BLE, Export Data Vault, Restore Vault)
/// 4. Privacy, Research & AI Guardian Preferences (DCT trial matcher, data leasing, heatmaps, AI guardian)
class MyHealthProfileScreen extends StatefulWidget {
  final MyHealthService service;

  const MyHealthProfileScreen({super.key, required this.service});

  @override
  State<MyHealthProfileScreen> createState() => _MyHealthProfileScreenState();
}

class _MyHealthProfileScreenState extends State<MyHealthProfileScreen> {
  PatientProfile? _profile;
  List<MyHealthDependant> _dependants = [];
  late MyHealthPreferences _preferences;
  bool _copied = false;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  void _refresh() {
    setState(() {
      _profile = widget.service.getMasterPatientProfile();
      _dependants = widget.service.getDependants();
      _preferences = widget.service.getPreferences();
    });
  }

  Future<void> _copyUuid() async {
    final profile = _profile;
    if (profile == null) return;
    await Clipboard.setData(ClipboardData(text: profile.profileUuid.value));
    if (!mounted) return;
    setState(() => _copied = true);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Universal Health ID copied to clipboard'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  Future<void> _openEditProfile(BuildContext context) async {
    final updated = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => MyHealthProfileFormScreen(
          service: widget.service,
          profile: _profile,
        ),
      ),
    );
    if (updated == true && mounted) {
      _refresh();
    }
  }

  Future<void> _showAddDependantDialog() async {
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => _AddDependantSurveyScreen(service: widget.service),
      ),
    );
    if (created == true && mounted) {
      _refresh();
    }
  }

  void _exportDataVault() {
    final backup = widget.service.exportVault();
    final plainVaultJson = backup.encode();

    final recoveryKey = SecureVaultCrypto.generateRecoveryKey();
    final passCtrl = TextEditingController(text: recoveryKey);
    bool isCustom = false;
    bool isGenerating = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Row(
            children: [
              const Icon(Icons.shield_outlined, color: Colors.teal),
              const SizedBox(width: 8),
              const Expanded(child: Text('Export Encrypted Backup')),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Your backup will be encrypted with authenticated AES-256-GCM. It contains ${backup.totalItems} local items (profile, records, diary, dependants, emergency contacts).',
                  style: const TextStyle(fontSize: 13.5),
                ),
                const SizedBox(height: 14),
                const Text(
                  'High-Entropy Recovery Key (Keep this safe!):',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: passCtrl,
                  readOnly: !isCustom,
                  style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.bold),
                  decoration: InputDecoration(
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.copy_rounded, size: 18),
                      tooltip: 'Copy Key',
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: passCtrl.text.trim()));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Recovery key copied to clipboard!')),
                        );
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    TextButton(
                      onPressed: () {
                        setDialogState(() {
                          isCustom = !isCustom;
                          if (!isCustom) passCtrl.text = recoveryKey;
                        });
                      },
                      child: Text(isCustom ? 'Use Auto Key' : 'Set Custom Passphrase'),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const Text(
                  'Caution: Do not lose your recovery key. Without it, this backup file cannot be decrypted or restored on any device.',
                  style: TextStyle(fontSize: 12, color: Colors.orange, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton.icon(
              icon: isGenerating
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.download_rounded, size: 18),
              label: const Text('Save Encrypted Backup File'),
              onPressed: isGenerating
                  ? null
                  : () async {
                      final messenger = ScaffoldMessenger.of(context);
                      final navigator = Navigator.of(ctx);
                      final passphrase = passCtrl.text.trim();
                      if (passphrase.length < 6) {
                        messenger.showSnackBar(
                          const SnackBar(content: Text('Key must be at least 6 characters.')),
                        );
                        return;
                      }

                      setDialogState(() => isGenerating = true);
                      try {
                        final encryptedContent = await SecureVaultCrypto.encryptVault(
                          plainVaultJson: plainVaultJson,
                          passphrase: passphrase,
                        );

                        final filename =
                            'myhealth_vault_backup_${DateTime.now().toUtc().toIso8601String().substring(0, 10)}.enc.json';
                        final downloaded = await downloadJsonFile(filename, encryptedContent);

                        if (ctx.mounted) navigator.pop();
                        if (!mounted) return;

                        if (downloaded) {
                          messenger.showSnackBar(
                            SnackBar(
                              content: Text('Exported encrypted file $filename successfully!'),
                              backgroundColor: Colors.teal.shade800,
                            ),
                          );
                        } else {
                          await Clipboard.setData(ClipboardData(text: encryptedContent));
                          if (!mounted) return;
                          messenger.showSnackBar(
                            const SnackBar(
                              content: Text('Encrypted backup copied to clipboard! Save to files.'),
                            ),
                          );
                        }
                      } catch (e) {
                        setDialogState(() => isGenerating = false);
                        messenger.showSnackBar(
                          SnackBar(content: Text('Encryption error: $e')),
                        );
                      }
                    },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _restoreDataVault() async {
    String? rawBackupContent;

    // First attempt native/web file picker
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );
      if (result.isNotEmpty) {
        final bytes = await result.first.readAsBytes();
        rawBackupContent = utf8.decode(bytes);
      }
    } catch (_) {
      // Fallback to manual text input if file picker unavailable
    }

    if (!mounted) return;

    final passCtrl = TextEditingController();
    final manualTextCtrl = TextEditingController(text: rawBackupContent ?? '');
    bool isProcessing = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Import & Restore Backup'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Restore from an authenticated encrypted backup file or paste your backup envelope below.',
                  style: TextStyle(fontSize: 13.5),
                ),
                const SizedBox(height: 12),
                if (rawBackupContent != null)
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.teal.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.teal.shade200),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.check_circle_outline, color: Colors.teal, size: 20),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'Backup file loaded successfully.',
                            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  TextField(
                    controller: manualTextCtrl,
                    maxLines: 4,
                    decoration: const InputDecoration(
                      labelText: 'Encrypted Backup JSON',
                      hintText: 'Paste backup JSON here if file was not picked...',
                      border: OutlineInputBorder(),
                    ),
                  ),
                const SizedBox(height: 12),
                TextField(
                  controller: passCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Recovery Key or Passphrase',
                    hintText: 'Enter the key used when exporting',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: isProcessing
                  ? null
                  : () async {
                      final messenger = ScaffoldMessenger.of(context);
                      final navigator = Navigator.of(ctx);
                      final inputJson = rawBackupContent ?? manualTextCtrl.text.trim();
                      final passphrase = passCtrl.text.trim();
                      if (inputJson.isEmpty) {
                        messenger.showSnackBar(
                          const SnackBar(content: Text('Please select or paste a backup file.')),
                        );
                        return;
                      }

                      setDialogState(() => isProcessing = true);

                      // 1. Try decrypting if it is an encrypted envelope
                      String clearTextVault = inputJson;
                      if (inputJson.contains('gs-myhealth-vault-encrypted-v2')) {
                        final decResult = await SecureVaultCrypto.decryptVault(
                          encryptedJson: inputJson,
                          passphrase: passphrase,
                        );
                        if (decResult.isFailure) {
                          setDialogState(() => isProcessing = false);
                          messenger.showSnackBar(
                            SnackBar(content: Text(decResult.errorOrNull!)),
                          );
                          return;
                        }
                        clearTextVault = decResult.valueOrNull!;
                      }

                      // 2. Import into vault service with preview & conflict-free merge
                      final result = widget.service.importVault(clearTextVault);
                      if (ctx.mounted) navigator.pop();
                      _refresh();

                      if (result.isSuccess) {
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text('Restored successfully: ${result.valueOrNull!.summary}'),
                            backgroundColor: Colors.teal.shade800,
                          ),
                        );
                      } else {
                        messenger.showSnackBar(
                          SnackBar(content: Text('Restore failed: ${result.errorOrNull}')),
                        );
                      }
                    },
              child: isProcessing
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Text('Decrypt & Restore'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brand = context.gsBrand;

    return Scaffold(
      backgroundColor: brand.background,
      appBar: AppBar(
        title: const Text('Profile'),
        backgroundColor: brand.background,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          GSSpacing.phonePagePadding,
          GSSpacing.base,
          GSSpacing.phonePagePadding,
          GSSpacing.huge,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Your account',
              style: theme.textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w800,
                fontSize: 26,
                letterSpacing: -0.5,
                color: brand.text,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Manage your identity, local data, family access and check-ins.',
              style: theme.textTheme.bodyMedium?.copyWith(color: brand.muted),
            ),
            const SizedBox(height: GSSpacing.lg),

            const MyHealthSectionHeader(
              title: '1. My Profile',
              subtitle: 'Your identity and emergency details',
            ),
            if (_profile == null)
              _buildEmptyProfile(theme, brand)
            else
              _buildProfileCard(theme, brand),
            const SizedBox(height: GSSpacing.lg),

            const MyHealthSectionHeader(
              title: '2. Security',
              subtitle: 'PIN and encrypted local vault',
            ),
            _buildSecurityCard(brand),
            const SizedBox(height: GSSpacing.lg),

            const MyHealthSectionHeader(
              title: '3. Data Management',
              subtitle: 'Link a facility, share, import, export and recover',
            ),
            _buildDataManagementCard(brand),
            const SizedBox(height: GSSpacing.lg),

            MyHealthSectionHeader(
              title: '4. Set Up Family',
              subtitle: _dependants.isEmpty
                  ? 'Add a family member only when you are authorised to help'
                  : '${_dependants.length} family member${_dependants.length == 1 ? '' : 's'} set up',
              trailing: TextButton.icon(
                onPressed: _showAddDependantDialog,
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Add'),
              ),
            ),
            _buildFamilyCard(brand),
            const SizedBox(height: GSSpacing.lg),

            const MyHealthSectionHeader(
              title: '5. Health Tracking Preferences',
              subtitle: 'Choose what health measurements you want to track at home',
            ),
            _buildCheckInSetupCard(brand),
            const SizedBox(height: GSSpacing.lg),

            const MyHealthSectionHeader(
              title: '6. Notifications & Reminders',
              subtitle: 'Choose reminders and care updates',
            ),
            _buildNotificationsCard(brand),
          ],
        ),
      ),
    );
  }

  Widget _buildDataManagementCard(GSBrandExtension brand) {
    return Card(
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      color: brand.cardSolid,
      child: Column(
        children: [
          ListTile(
            leading: Icon(Icons.link_outlined, color: brand.primary),
            title: const Text('Facility linkage and sharing'),
            subtitle: const Text('Review exactly what you share with a paired facility.'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => MyHealthShareScreen(service: widget.service)),
            ),
          ),
          const Divider(height: 1),
          ListTile(
            leading: Icon(Icons.file_download_outlined, color: brand.primary),
            title: const Text('Export records (CSV / JSON)'),
            subtitle: const Text('Export personal records in portable CSV or JSON format.'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => ExportRecordsDialog.show(context, widget.service),
          ),
          const Divider(height: 1),
          _buildConsentGrantsSection(brand),
          const Divider(height: 1),
          _buildBackupRestoreCard(brand),
          const Divider(height: 1),
          _buildAdvancedSharingCard(brand),
        ],
      ),
    );
  }

  Widget _buildConsentGrantsSection(GSBrandExtension brand) {
    final List<ConsentGrant> grants = widget.service.getConsentGrants();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.verified_user_outlined, size: 20, color: brand.primary),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Scoped Permissions & Legal Consent (Doc 06)',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Self-monitoring is never conditioned on research or facility uploads. Independent opt-ins are OFF by default.',
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),
          const SizedBox(height: 8),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: const Text('Routine Facility Clinical Record Sync', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            subtitle: const Text('Allow verified paired facilities to send updated clinical records to your device.', style: TextStyle(fontSize: 11.5)),
            value: _preferences.routineFacilityUpload,
            onChanged: (val) {
              widget.service.updatePreferences(routineFacilityUpload: val);
              _refresh();
            },
          ),
          const Divider(height: 1),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: const Text('Routine Facility PGHD Background Upload', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            subtitle: const Text('Automatically synchronize daily check-ins with your verified paired facility.', style: TextStyle(fontSize: 11.5)),
            value: _preferences.routineFacilityUpload,
            onChanged: (val) {
              widget.service.updatePreferences(routineFacilityUpload: val);
              _refresh();
            },
          ),
          const Divider(height: 1),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: const Text('Public Health Heatmaps & Outbreak Monitoring', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            subtitle: const Text('Contribute anonymized symptom trends to local public health surveillance.', style: TextStyle(fontSize: 11.5)),
            value: _preferences.publicHealthHeatmaps,
            onChanged: (val) {
              widget.service.updatePreferences(publicHealthHeatmaps: val);
              _refresh();
            },
          ),
          const SizedBox(height: 12),
          Text(
            'Active Authorized Data Grants (${grants.length}):',
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          if (grants.isEmpty)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: brand.background,
                border: Border.all(color: brand.border),
              ),
              child: const Text(
                'No active external sharing grants. All observations remain encrypted in your local offline vault.',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
            )
          else
            ...grants.map((g) {
              final isRevoked = g.status == 'revoked';
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isRevoked ? Colors.grey.shade100 : brand.background,
                  border: Border.all(
                    color: isRevoked ? Colors.grey.shade400 : brand.border,
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      isRevoked ? Icons.block : Icons.check_circle_outline,
                      size: 20,
                      color: isRevoked ? Colors.grey : Colors.teal,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            g.recipientName,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              decoration: isRevoked ? TextDecoration.lineThrough : null,
                            ),
                          ),
                          Text(
                            'Purpose: ${g.purpose}',
                            style: const TextStyle(fontSize: 11.5),
                          ),
                          Text(
                            'Categories: ${g.dataCategories.join(", ")}',
                            style: const TextStyle(fontSize: 11, color: Colors.grey),
                          ),
                          Text(
                            'Status: ${g.status.toUpperCase()} • Basis: ${g.legalBasis}',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              color: isRevoked ? Colors.red : Colors.teal.shade800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!isRevoked)
                      TextButton(
                        onPressed: () {
                          widget.service.revokeConsentGrant(g.id.value);
                          _refresh();
                        },
                        child: const Text('Revoke', style: TextStyle(color: Colors.red, fontSize: 12)),
                      ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildFamilyCard(GSBrandExtension brand) {
    return Card(
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      color: brand.cardSolid,
      child: _dependants.isEmpty
          ? ListTile(
              leading: Icon(Icons.family_restroom_outlined, color: brand.primary),
              title: const Text('No family members yet'),
              subtitle: const Text('Adding someone does not create a clinic record or share their data.'),
              trailing: const Icon(Icons.chevron_right),
              onTap: _showAddDependantDialog,
            )
          : Column(
              children: _dependants
                  .map(
                    (dep) => MyHealthListRow(
                      icon: Icons.person_outline_rounded,
                      title: '${dep.fullName} (${dep.relationship})',
                      subtitle: 'Age: ${dep.ageLabel} • Local family vault',
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline, size: 20),
                        tooltip: 'Remove family member',
                        onPressed: () {
                          widget.service.deleteDependant(dep.dependantId);
                          _refresh();
                        },
                      ),
                    ),
                  )
                  .toList(),
            ),
    );
  }

  Widget _buildCheckInSetupCard(GSBrandExtension brand) {
    final selected = _preferences.trackedMeasurementIds;
    return Card(
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      color: brand.cardSolid,
      child: ListTile(
        leading: Icon(Icons.checklist_rtl_outlined, color: brand.primary),
        title: const Text('Daily check-in'),
        subtitle: Text(
          selected.isEmpty
              ? 'No items selected yet.'
              : '${selected.length} item${selected.length == 1 ? '' : 's'} selected for your check-in.',
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () async {
          await Navigator.of(context).push<bool>(
            MaterialPageRoute(
              builder: (_) => DailyCheckInSetupScreen(service: widget.service),
            ),
          );
          if (mounted) _refresh();
        },
      ),
    );
  }

  Widget _buildEmptyProfile(ThemeData theme, GSBrandExtension brand) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: brand.cardSolid,
        borderRadius: BorderRadius.circular(brand.cardRadius),
        border: Border.all(color: brand.border),
      ),
      child: Column(
        children: [
          Icon(Icons.person_outline_rounded, size: 48, color: brand.primary),
          const SizedBox(height: 12),
          Text(
            'No Master Profile Yet',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
              fontSize: 18,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Create your master profile to store emergency medical details and generate your universal health ID.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: brand.muted),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () => _openEditProfile(context),
            child: const Text('Create Master Profile'),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileCard(ThemeData theme, GSBrandExtension brand) {
    final profile = _profile!;

    return Container(
      padding: const EdgeInsets.all(GSSpacing.base),
      decoration: BoxDecoration(
        color: brand.cardSolid,
        borderRadius: BorderRadius.circular(brand.cardRadius),
        border: Border.all(color: brand.border, width: 1.2),
        boxShadow: brand.shadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: brand.accentGlow,
                child: Text(
                  profile.fullName.isNotEmpty
                      ? profile.fullName[0].toUpperCase()
                      : '?',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: brand.accent,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profile.fullName,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: brand.text,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _copied
                          ? 'ID Copied!'
                          : 'ID: ${profile.profileUuid.value}',
                      style: TextStyle(
                        fontSize: 13,
                        color: _copied ? brand.accent : brand.muted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.copy_rounded, size: 20),
                tooltip: 'Copy ID',
                onPressed: _copyUuid,
              ),
            ],
          ),
          const Divider(height: 24),
          _profileRow('Blood Group', profile.bloodGroup ?? 'Unknown', brand),
          _profileRow('Allergies', profile.allergies ?? 'None recorded', brand),
          _profileRow('Phone', profile.phoneNumber ?? 'Not recorded', brand),
          _profileRow(
            'Emergency Contact',
            profile.emergencyContact ?? 'Not recorded',
            brand,
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(double.infinity, 44),
            ),
            onPressed: () => _openEditProfile(context),
            icon: const Icon(Icons.edit_outlined, size: 18),
            label: const Text('Edit Profile Details'),
          ),
        ],
      ),
    );
  }

  Widget _profileRow(String label, String value, GSBrandExtension brand) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontSize: 13, color: brand.muted)),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: brand.text,
            ),
          ),
        ],
      ),
    );
  }



  // Retained for the separate consent route while the trial wizard is migrated.
  // ignore: unused_element
  Widget _buildPrivacyResearchCard(GSBrandExtension brand) {
    return Card(
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      color: brand.cardSolid,
      child: Column(
        children: [
          ListTile(
            title: const Text(
              'Personal Discovery Research Permission',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
            ),
            subtitle: Text(
              _preferences.healthPathResearchConsentedAt == null ||
                      _preferences.healthPathResearchWithdrawnAt != null
                  ? 'Not active. The discovery wizard asks separately before starting a research journey.'
                  : 'Agreed to ${_preferences.healthPathResearchConsentVersion} on ${_preferences.healthPathResearchConsentedAt!.toLocal().toString().split(' ').first}.',
              style: const TextStyle(fontSize: 12),
            ),
            trailing:
                _preferences.healthPathResearchConsentedAt != null &&
                    _preferences.healthPathResearchWithdrawnAt == null
                ? TextButton(
                    onPressed: () {
                      widget.service.withdrawHealthPathResearchConsent();
                      _refresh();
                    },
                    child: const Text('Withdraw'),
                  )
                : null,
          ),
            const Divider(height: 1),
            SwitchListTile.adaptive(
              title: const Text(
                'Decentralized Clinical Trials (DCT)',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              ),
              subtitle: const Text(
                'Anonymously match your health records against approved medical research studies.',
                style: TextStyle(fontSize: 12),
              ),
              value: _preferences.researchMatching,
              onChanged: (val) {
                widget.service.updatePreferences(researchMatching: val);
                _refresh();
              },
            ),
            const Divider(height: 1),
            SwitchListTile.adaptive(
              title: const Text(
                'Anonymized Data Leasing',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              ),
              subtitle: const Text(
                'License anonymized health trends to research bodies to subsidize clinic visits.',
                style: TextStyle(fontSize: 12),
              ),
              value: _preferences.anonymisedDataLeasing,
              onChanged: (val) {
                widget.service.updatePreferences(anonymisedDataLeasing: val);
                _refresh();
              },
            ),
            const Divider(height: 1),
            SwitchListTile.adaptive(
              title: const Text(
                'Public Health Heatmaps',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              ),
              subtitle: const Text(
                'Contribute anonymized symptom trends to local outbreak tracking.',
                style: TextStyle(fontSize: 12),
              ),
              value: _preferences.publicHealthHeatmaps,
              onChanged: (val) {
                widget.service.updatePreferences(publicHealthHeatmaps: val);
                _refresh();
              },
            ),
          ],
        ),
      );
  }

  Widget _buildSecurityCard(GSBrandExtension brand) {
    final hasPin = _profile?.pinHash != null && _profile!.pinHash!.isNotEmpty;
    return Card(
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      color: brand.cardSolid,
      child: Column(
        children: [
          ListTile(
            leading: Icon(Icons.pin_outlined, color: brand.primary),
            title: const Text(
              '6-Digit Master PIN',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
            ),
            subtitle: Text(
              hasPin ? 'Active and protecting your local medical vault.' : 'Not configured.',
              style: const TextStyle(fontSize: 12),
            ),
            trailing: OutlinedButton(
              style: OutlinedButton.styleFrom(
                shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
              ),
              onPressed: _showChangePinDialog,
              child: Text(hasPin ? 'Change PIN' : 'Set PIN'),
            ),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.lock_clock_outlined, color: Colors.teal),
            title: const Text(
              'Offline Vault Encryption',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
            ),
            subtitle: const Text(
              'AES-256-GCM authenticated cipher with PBKDF2 key derivation (100,000 iterations).',
              style: TextStyle(fontSize: 12),
            ),
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.teal.withValues(alpha: 0.15),
                borderRadius: BorderRadius.zero,
                border: Border.all(color: Colors.teal.shade700),
              ),
              child: const Text(
                'SECURE',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Colors.teal),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBackupRestoreCard(GSBrandExtension brand) {
    return Card(
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      color: brand.cardSolid,
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.cloud_off_outlined, color: Color(0xFFB45309)),
            title: const Text(
              'Legacy Cloud Backup (Disabled)',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
            ),
            subtitle: const Text(
              'Legacy XOR cloud backup derived from a 6-digit PIN has been deactivated for security. Cloudflare storage backups are quarantined.',
              style: TextStyle(fontSize: 12, color: Color(0xFFB45309)),
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Encrypted Local File Vault',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Export or restore an authenticated AES-256-GCM encrypted envelope. Use your 24-character high-entropy recovery key.',
                  style: TextStyle(fontSize: 12),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
                        ),
                        onPressed: _exportDataVault,
                        icon: const Icon(Icons.file_download_outlined, size: 18),
                        label: const Text('Export Backup'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
                        ),
                        onPressed: _restoreDataVault,
                        icon: const Icon(Icons.file_upload_outlined, size: 18),
                        label: const Text('Restore Backup'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Appearance now lives in the global header, not the profile hub.
  // ignore: unused_element
  Widget _buildAppearanceCard(GSBrandExtension brand) {
    return Card(
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      color: brand.cardSolid,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Color Palette Theme',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            const Text(
              'Switch between Godsway Warm and Sackey Teal palettes.',
              style: TextStyle(fontSize: 12),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _buildThemeChoiceChip(
                    brand: brand,
                    label: 'Godsway Warm',
                    selected: ThemeController.mode == GSBrandMode.godsway,
                    dotColor: const Color(0xFFF4511E),
                    onTap: () {
                      ThemeController.setMode(GSBrandMode.godsway);
                      _refresh();
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildThemeChoiceChip(
                    brand: brand,
                    label: 'Sackey Teal',
                    selected: ThemeController.mode == GSBrandMode.sackey,
                    dotColor: const Color(0xFF10B981),
                    onTap: () {
                      ThemeController.setMode(GSBrandMode.sackey);
                      _refresh();
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNotificationsCard(GSBrandExtension brand) {
    return Card(
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      color: brand.cardSolid,
      child: Column(
        children: [
          SwitchListTile.adaptive(
            title: const Text(
              'AI Guardian Conflict Alerts',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
            ),
            subtitle: const Text(
              'Cross-check prescriptions against laboratory results and active medications in real-time.',
              style: TextStyle(fontSize: 12),
            ),
            value: _preferences.guardianCrossChecks,
            onChanged: (val) {
              widget.service.updatePreferences(guardianCrossChecks: val);
              _refresh();
            },
          ),
          const Divider(height: 1),
          SwitchListTile.adaptive(
            title: const Text(
              'Daily Check-in Reminders',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
            ),
            subtitle: const Text(
              'Local notification prompts for scheduled daily check-ins.',
              style: TextStyle(fontSize: 12),
            ),
            value: true,
            onChanged: (val) {},
          ),
          const Divider(height: 1),
          SwitchListTile.adaptive(
            title: const Text(
              'Clinical Care Advisories',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
            ),
            subtitle: const Text(
              'Alerts when screening follow-ups or updated encounters arrive.',
              style: TextStyle(fontSize: 12),
            ),
            value: true,
            onChanged: (val) {},
          ),
        ],
      ),
    );
  }

  Widget _buildAdvancedSharingCard(GSBrandExtension brand) {
    return Card(
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      color: brand.cardSolid,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SwitchListTile.adaptive(
            title: const Text(
              'Emergency Details in Patient ID QR',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
            ),
            subtitle: const Text(
              'Include blood group and allergies in the standard patient scan code.',
              style: TextStyle(fontSize: 12),
            ),
            value: _preferences.emergencyDetailsInIdQr,
            onChanged: (val) {
              widget.service.updatePreferences(emergencyDetailsInIdQr: val);
              _refresh();
            },
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Offline Share Token Retention (TTL)',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  'Generated tokens expire after ${_preferences.shareTtlHours} hours. Tap to select:',
                  style: const TextStyle(fontSize: 12),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [12, 24, 48, 72].map((hours) {
                    final selected = _preferences.shareTtlHours == hours;
                    return Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(right: hours == 72 ? 0 : 8),
                        child: InkWell(
                          borderRadius: BorderRadius.zero,
                          onTap: () {
                            widget.service.updatePreferences(shareTtlHours: hours);
                            _refresh();
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 160),
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            decoration: BoxDecoration(
                              color: selected
                                  ? brand.primary.withValues(alpha: 0.16)
                                  : brand.cardSolid,
                              borderRadius: BorderRadius.zero,
                              border: Border.all(
                                color: selected ? brand.primary : brand.border,
                                width: selected ? 2.2 : 1.2,
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                if (selected) ...[
                                  Icon(Icons.check_circle_rounded, size: 16, color: brand.primary),
                                  const SizedBox(width: 4),
                                ],
                                Text(
                                  '${hours}h',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    color: selected ? brand.primary : brand.text,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Ideas now lives in the global header and Home, not the profile hub.
  // ignore: unused_element
  Widget _buildFeedbackCard(GSBrandExtension brand) {
    return Card(
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      color: brand.cardSolid,
      child: ListTile(
        leading: Icon(Icons.lightbulb_outline_rounded, color: brand.accent),
        title: const Text(
          'Share Ideas & Report Issues',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        ),
        subtitle: const Text(
          'Submit feedback, suggestions, and facility experience ratings locally.',
          style: TextStyle(fontSize: 12),
        ),
        trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => MyHealthFeedbackScreen(service: widget.service),
            ),
          );
        },
      ),
    );
  }

  // ignore: unused_element
  Widget _buildAboutCard(GSBrandExtension brand) {
    return Card(
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      color: brand.cardSolid,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.health_and_safety_outlined, color: brand.primary, size: 28),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppBuildInfo.appName,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                    ),
                    Text(
                      'v${AppBuildInfo.version}+${AppBuildInfo.buildNumber}',
                      style: TextStyle(fontSize: 13, color: brand.muted, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 14),
            _aboutRow('Git Commit', AppBuildInfo.gitCommit, brand),
            _aboutRow('Build Date', AppBuildInfo.buildDate, brand),
            _aboutRow('Architecture', 'Offline-First Vault + Personal Discovery', brand),
            _aboutRow('Exchange Protocol', 'gs-health-exchange:v1', brand),
            _aboutRow('Licence', 'Free Forever Patient Companion', brand),
            _aboutRow('Facility Connection', 'Optional • HealthOS EMR Ready', brand),
            const SizedBox(height: 10),
            Text(
              'myHealth is a free forever personal patient companion. It requires no commercial licence, subscription, or mandatory healthcare facility connection. Your health data is owned and stored entirely on this device.',
              style: TextStyle(fontSize: 11.5, color: brand.muted, height: 1.35),
            ),
          ],
        ),
      ),
    );
  }

  Widget _aboutRow(String label, String value, GSBrandExtension brand) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontSize: 12.5, color: brand.muted)),
          Text(
            value,
            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, fontFamily: 'monospace'),
          ),
        ],
      ),
    );
  }

  void _showChangePinDialog() {
    final hasPin = _profile?.pinHash != null && _profile!.pinHash!.isNotEmpty;
    final currentPinCtrl = TextEditingController();
    final newPinCtrl = TextEditingController();
    final confirmPinCtrl = TextEditingController();
    String? pinError;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
          title: Text(hasPin ? 'Change 6-Digit PIN' : 'Set 6-Digit PIN'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (hasPin) ...[
                  TextField(
                    controller: currentPinCtrl,
                    keyboardType: TextInputType.number,
                    obscureText: true,
                    maxLength: 6,
                    decoration: const InputDecoration(
                      labelText: 'Current PIN',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                TextField(
                  controller: newPinCtrl,
                  keyboardType: TextInputType.number,
                  obscureText: true,
                  maxLength: 6,
                  decoration: const InputDecoration(
                    labelText: 'New 6-Digit PIN',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: confirmPinCtrl,
                  keyboardType: TextInputType.number,
                  obscureText: true,
                  maxLength: 6,
                  decoration: const InputDecoration(
                    labelText: 'Confirm New PIN',
                    border: OutlineInputBorder(),
                  ),
                ),
                if (pinError != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    pinError!,
                    style: const TextStyle(color: Colors.red, fontSize: 12),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
              ),
              onPressed: () {
                final currentPin = currentPinCtrl.text.trim();
                final newPin = newPinCtrl.text.trim();
                final confirmPin = confirmPinCtrl.text.trim();

                if (hasPin && !widget.service.verifyMasterPin(currentPin)) {
                  setDialogState(() => pinError = 'Current PIN is incorrect.');
                  return;
                }
                if (newPin.length != 6 || int.tryParse(newPin) == null) {
                  setDialogState(() => pinError = 'New PIN must be exactly 6 digits.');
                  return;
                }
                if (newPin != confirmPin) {
                  setDialogState(() => pinError = 'New PINs do not match.');
                  return;
                }

                widget.service.updateMasterPatientProfile(newPin: newPin);
                Navigator.of(ctx).pop();
                _refresh();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('PIN updated successfully.')),
                );
              },
              child: const Text('Save PIN'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildThemeChoiceChip({
    required GSBrandExtension brand,
    required String label,
    required bool selected,
    required Color dotColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: selected
              ? brand.primary.withValues(alpha: 0.16)
              : brand.cardSolid,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? brand.primary : brand.border,
            width: selected ? 2.2 : 1.2,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: selected ? brand.primary : brand.text,
                ),
              ),
            ),
            Icon(
              selected ? Icons.check_circle_rounded : Icons.circle_outlined,
              size: 18,
              color: selected ? brand.primary : brand.muted,
            ),
          ],
        ),
      ),
    );
  }
}

class _AddDependantSurveyScreen extends StatefulWidget {
  final MyHealthService service;

  const _AddDependantSurveyScreen({required this.service});

  @override
  State<_AddDependantSurveyScreen> createState() =>
      _AddDependantSurveyScreenState();
}

class _AddDependantSurveyScreenState extends State<_AddDependantSurveyScreen> {
  final _givenNameCtrl = TextEditingController();
  final _familyNameCtrl = TextEditingController();
  final _allergiesCtrl = TextEditingController();
  final Set<String> _selectedAllergies = {'None known'};
  String _selectedRelationship = 'Child';
  String _authorityBasis = 'Parent / Legal Guardian (Minor Child)';
  bool _confirmedProxyNotice = false;
  int _currentStep = 0;
  String? _error;

  static const int _totalSteps = 5;

  static const List<String> _commonAllergies = [
    'None known',
    'Penicillin',
    'Sulfa drugs',
    'Aspirin / NSAIDs',
    'Peanuts / Seafood',
  ];

  @override
  void dispose() {
    _givenNameCtrl.dispose();
    _familyNameCtrl.dispose();
    _allergiesCtrl.dispose();
    super.dispose();
  }

  void _nextStep() {
    if (_currentStep == 0 && _givenNameCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Please enter their first name to continue.');
      return;
    }
    if (_currentStep == 4 && !_confirmedProxyNotice) {
      setState(() => _error = 'Please confirm that you have proxy authority to continue.');
      return;
    }
    setState(() => _error = null);
    if (_currentStep < _totalSteps - 1) {
      setState(() => _currentStep++);
    } else {
      _submit();
    }
  }

  void _prevStep() {
    setState(() => _error = null);
    if (_currentStep > 0) {
      setState(() => _currentStep--);
    }
  }

  void _autoAdvance() {
    Future.delayed(const Duration(milliseconds: 280), () {
      if (!mounted) return;
      _nextStep();
    });
  }

  void _toggleAllergy(String item) {
    setState(() {
      if (item == 'None known') {
        _selectedAllergies
          ..clear()
          ..add('None known');
      } else {
        _selectedAllergies.remove('None known');
        if (_selectedAllergies.contains(item)) {
          _selectedAllergies.remove(item);
        } else {
          _selectedAllergies.add(item);
        }
      }
    });
  }

  void _submit() {
    if (_givenNameCtrl.text.trim().isEmpty) {
      setState(() {
        _currentStep = 0;
        _error = 'Please enter their first name.';
      });
      return;
    }
    final items = <String>[
      ..._selectedAllergies.where((e) => e != 'None known'),
      if (_allergiesCtrl.text.trim().isNotEmpty) _allergiesCtrl.text.trim(),
    ];
    final combinedAllergies = items.isEmpty ? null : items.join(', ');
    widget.service.addDependant(
      givenName: _givenNameCtrl.text.trim(),
      familyName: _familyNameCtrl.text.trim(),
      relationship: '$_selectedRelationship ($_authorityBasis)',
      allergies: combinedAllergies,
    );
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brand = context.gsBrand;
    final progress = (_currentStep + 1) / _totalSteps;
    final isLastStep = _currentStep == _totalSteps - 1;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Linked Dependant'),
        leading: IconButton(
          icon: const Icon(Icons.close_rounded, size: 28),
          tooltip: 'Cancel',
          onPressed: () => Navigator.of(context).pop(false),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Progress header
            Container(
              padding: const EdgeInsets.fromLTRB(
                GSSpacing.phonePagePadding,
                GSSpacing.sm,
                GSSpacing.phonePagePadding,
                GSSpacing.sm,
              ),
              decoration: BoxDecoration(
                color: brand.cardSolid,
                border: Border(bottom: BorderSide(color: brand.border)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Question ${_currentStep + 1} of $_totalSteps',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: brand.primary,
                        ),
                      ),
                      Text(
                        '${(progress * 100).round()}% Done',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: brand.muted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 8,
                      backgroundColor: brand.border,
                      valueColor: AlwaysStoppedAnimation<Color>(brand.primary),
                    ),
                  ),
                ],
              ),
            ),

            if (_error != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  GSSpacing.phonePagePadding,
                  GSSpacing.sm,
                  GSSpacing.phonePagePadding,
                  0,
                ),
                child: MyHealthInfoBanner(
                  icon: Icons.error_outline,
                  message: _error!,
                  attention: true,
                ),
              ),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(GSSpacing.phonePagePadding),
                child: _buildCurrentStep(theme, brand),
              ),
            ),

            // Bottom Prev / Next bar
            Container(
              padding: const EdgeInsets.fromLTRB(
                GSSpacing.phonePagePadding,
                GSSpacing.sm,
                GSSpacing.phonePagePadding,
                GSSpacing.sm,
              ),
              decoration: BoxDecoration(
                color: brand.cardSolid,
                border: Border(top: BorderSide(color: brand.border)),
              ),
              child: Row(
                children: [
                  if (_currentStep > 0) ...[
                    Expanded(
                      flex: 2,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 56),
                          side: BorderSide(color: brand.border, width: 1.5),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        onPressed: _prevStep,
                        icon: const Icon(Icons.arrow_back_rounded, size: 22),
                        label: const Text(
                          'Previous',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    flex: 3,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 56),
                        backgroundColor: brand.primary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: _nextStep,
                      icon: Icon(
                        isLastStep
                            ? Icons.check_circle_rounded
                            : Icons.arrow_forward_rounded,
                        size: 22,
                      ),
                      label: Text(
                        isLastStep ? 'Add Dependant' : 'Next',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCurrentStep(ThemeData theme, GSBrandExtension brand) {
    switch (_currentStep) {
      case 0:
        return _buildStepCard(
          brand: brand,
          icon: Icons.child_care_rounded,
          title: 'What is their first (given) name?',
          subtitle:
              'A separate offline health vault ID will be created for them.',
          child: TextField(
            controller: _givenNameCtrl,
            textInputAction: TextInputAction.next,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            onSubmitted: (_) => _nextStep(),
            decoration: const InputDecoration(
              labelText: 'First / Given Name *',
              hintText: 'e.g. Kwesi',
              prefixIcon: Icon(Icons.badge_outlined),
              border: OutlineInputBorder(),
            ),
          ),
        );
      case 1:
        return _buildStepCard(
          brand: brand,
          icon: Icons.family_restroom_rounded,
          title: 'What is their family (last) name?',
          subtitle: 'Enter their surname as used at the clinic.',
          child: TextField(
            controller: _familyNameCtrl,
            textInputAction: TextInputAction.next,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            onSubmitted: (_) => _nextStep(),
            decoration: const InputDecoration(
              labelText: 'Last / Family Name',
              hintText: 'e.g. Mensah',
              prefixIcon: Icon(Icons.people_outline_rounded),
              border: OutlineInputBorder(),
            ),
          ),
        );
      case 2:
        final icons = <String, IconData>{
          'Child': Icons.child_friendly_rounded,
          'Parent': Icons.elderly_rounded,
          'Spouse': Icons.favorite_outline_rounded,
          'Sibling': Icons.people_outline_rounded,
          'Dependent': Icons.person_outline_rounded,
        };
        return _buildStepCard(
          brand: brand,
          icon: Icons.diversity_1_rounded,
          title: 'How are they related to you?',
          subtitle:
              'Tap one option below — it highlights and advances automatically.',
          child: LayoutBuilder(
            builder: (context, constraints) {
              final tileWidth = (constraints.maxWidth - 10) / 2;
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: MyHealthDependant.relationships.map((rel) {
                  final selected = _selectedRelationship == rel;
                  return SizedBox(
                    width: tileWidth,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () {
                        setState(() => _selectedRelationship = rel);
                        _autoAdvance();
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: selected
                              ? brand.primary.withValues(alpha: 0.16)
                              : brand.cardSolid,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: selected ? brand.primary : brand.border,
                            width: selected ? 2.5 : 1.4,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? brand.primary
                                        : brand.primary.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Icon(
                                    icons[rel] ?? Icons.person_outline_rounded,
                                    size: 22,
                                    color: selected
                                        ? Colors.white
                                        : brand.primary,
                                  ),
                                ),
                                Icon(
                                  selected
                                      ? Icons.check_circle_rounded
                                      : Icons.circle_outlined,
                                  size: 24,
                                  color: selected ? brand.primary : brand.muted,
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              rel,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: selected ? brand.primary : brand.text,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              );
            },
          ),
        );
      case 3:
        return _buildStepCard(
          brand: brand,
          icon: Icons.warning_amber_rounded,
          title: 'Do they have any known allergies?',
          subtitle: 'Check all that apply, or add another allergy below.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LayoutBuilder(
                builder: (context, constraints) {
                  final tileWidth = (constraints.maxWidth - 10) / 2;
                  return Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: _commonAllergies.map((item) {
                      final checked = _selectedAllergies.contains(item);
                      return SizedBox(
                        width: tileWidth,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () => _toggleAllergy(item),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 160),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: checked
                                  ? brand.primary.withValues(alpha: 0.14)
                                  : brand.cardSolid,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: checked ? brand.primary : brand.border,
                                width: checked ? 2.2 : 1.3,
                              ),
                            ),
                            child: Row(
                              children: [
                                Checkbox(
                                  value: checked,
                                  activeColor: brand.primary,
                                  visualDensity: VisualDensity.compact,
                                  onChanged: (_) => _toggleAllergy(item),
                                ),
                                Expanded(
                                  child: Text(
                                    item,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                      color: checked
                                          ? brand.primary
                                          : brand.text,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _allergiesCtrl,
                textInputAction: TextInputAction.next,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
                onSubmitted: (_) => _nextStep(),
                decoration: const InputDecoration(
                  labelText: 'Other Allergies (optional)',
                  hintText: 'e.g. Latex, Dust',
                  prefixIcon: Icon(Icons.medical_information_outlined),
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        );
      case 4:
      default:
        return _buildStepCard(
          brand: brand,
          icon: Icons.gavel_rounded,
          title: 'Proxy Authority & Scope (Doc 06 §6.5)',
          subtitle:
              'A local family profile isolates records in a separate sub-vault. It does NOT automatically register an official clinic Master Patient Index (MPI) record.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Basis of Representation Authority:',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: _authorityBasis,
                decoration: const InputDecoration(border: OutlineInputBorder()),
                items: const [
                  DropdownMenuItem(
                    value: 'Parent / Legal Guardian (Minor Child)',
                    child: Text('Parent / Legal Guardian (Minor Child)'),
                  ),
                  DropdownMenuItem(
                    value: 'Medical Power of Attorney',
                    child: Text('Medical Power of Attorney'),
                  ),
                  DropdownMenuItem(
                    value: 'Voluntary Elder Proxy (Competent adult consent)',
                    child: Text('Voluntary Elder Proxy (Competent adult)'),
                  ),
                  DropdownMenuItem(
                    value: 'Informal Family Caregiver (Logging assistance only)',
                    child: Text('Informal Family Caregiver (Logging only)'),
                  ),
                ],
                onChanged: (val) {
                  if (val != null) setState(() => _authorityBasis = val);
                },
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.teal.shade50,
                  border: Border.all(color: Colors.teal.shade300),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.shield_outlined,
                      size: 20,
                      color: Colors.teal.shade800,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Governance Notice: Older adults or competent dependents can withdraw proxy access at any time. Separate clinical or legal documentation is required for hospital decision-making.',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.teal.shade900,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: _confirmedProxyNotice,
                title: const Text(
                  'I confirm I have legitimate authority to record health observations on behalf of this family member.',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold),
                ),
                onChanged: (val) {
                  setState(() => _confirmedProxyNotice = val ?? false);
                },
              ),
            ],
          ),
        );
    }
  }

  Widget _buildStepCard({
    required GSBrandExtension brand,
    required IconData icon,
    required String title,
    required String subtitle,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: brand.cardSolid,
        borderRadius: BorderRadius.circular(brand.cardRadius),
        border: Border.all(color: brand.border, width: 1.4),
        boxShadow: brand.shadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: brand.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, size: 26, color: brand.primary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Family Vault Setup',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: brand.accent,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            title,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: brand.text,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: TextStyle(fontSize: 14, color: brand.muted, height: 1.35),
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}
