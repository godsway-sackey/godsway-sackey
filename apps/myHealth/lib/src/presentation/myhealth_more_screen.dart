import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../models/patient_profile.dart';
import '../services/myhealth_service.dart';
import '../theme/gs_brand.dart';
import '../theme/gs_spacing.dart';
import '../utils/file_download.dart';
import '../utils/secure_vault_crypto.dart';
import 'myhealth_facilities_screen.dart';
import 'myhealth_feedback_screen.dart';
import 'myhealth_nhis_screen.dart';
import 'myhealth_profile_screen.dart';
import 'myhealth_firebase_account_screen.dart';
import 'myhealth_share_screen.dart';
import 'myhealth_tracking_screen.dart';

/// More / Settings Screen (Bottom Navigation Tab 3).
///
/// Features:
/// - Quick profile header with completion and avatar.
/// - Simple, structured categories: Profile, NHIS, Facilities, Tracking.
/// - Cryptographic local backup and restore.
/// - Theme toggle.
/// - About myHealth with privacy and offline guarantee.
class MyHealthMoreScreen extends StatefulWidget {
  final MyHealthService service;
  final VoidCallback onProfileUpdated;

  const MyHealthMoreScreen({
    super.key,
    required this.service,
    required this.onProfileUpdated,
  });

  @override
  State<MyHealthMoreScreen> createState() => _MyHealthMoreScreenState();
}

class _MyHealthMoreScreenState extends State<MyHealthMoreScreen> {
  PatientProfile? _profile;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  void _refresh() {
    if (!mounted) return;
    setState(() {
      _profile = widget.service.getMasterPatientProfile();
    });
  }

  void _openProfile() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MyHealthProfileScreen(service: widget.service),
      ),
    );
    _refresh();
    widget.onProfileUpdated();
  }

  void _openNhis() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MyHealthNhisScreen(service: widget.service),
      ),
    );
    _refresh();
  }

  void _openFacilities() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MyHealthFacilitiesScreen(service: widget.service),
      ),
    );
    _refresh();
  }

  void _openTracking() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MyHealthTrackingScreen(service: widget.service),
      ),
    );
    _refresh();
  }

  void _openFeedback() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MyHealthFeedbackScreen(service: widget.service),
      ),
    );
  }

  void _openShareBundle() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MyHealthShareScreen(service: widget.service),
      ),
    );
  }

  Future<void> _exportEncryptedBackup() async {
    final messenger = ScaffoldMessenger.of(context);
    final backup = widget.service.exportVault();
    final plainVaultJson = jsonEncode(backup.toJson());

    final passCtrl = TextEditingController(text: 'myhealth-${DateTime.now().year}');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Export Encrypted Backup'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Set a passphrase to encrypt your health records before saving the backup file.',
              style: TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: passCtrl,
              decoration: const InputDecoration(
                labelText: 'Encryption Passphrase',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final passphrase = passCtrl.text.trim();
              if (passphrase.length < 4) {
                messenger.showSnackBar(
                  const SnackBar(content: Text('Passphrase must be at least 4 characters.')),
                );
                return;
              }
              Navigator.of(ctx).pop();

              try {
                final encrypted = await SecureVaultCrypto.encryptVault(
                  plainVaultJson: plainVaultJson,
                  passphrase: passphrase,
                );
                final filename =
                    'myhealth_backup_${DateTime.now().toUtc().toIso8601String().substring(0, 10)}.enc.json';
                final downloaded = await downloadJsonFile(filename, encrypted);
                if (downloaded) {
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text('Exported backup: $filename'),
                      backgroundColor: Colors.teal.shade800,
                    ),
                  );
                }
              } catch (e) {
                messenger.showSnackBar(
                  SnackBar(content: Text('Export failed: $e')),
                );
              }
            },
            child: const Text('Download Encrypted File'),
          ),
        ],
      ),
    );
  }

  Future<void> _importBackup() async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );
      if (result.isEmpty) return;

      final bytes = await result.first.readAsBytes();
      final content = utf8.decode(bytes);

      if (content.contains('"iv"') && content.contains('"ciphertext"')) {
        // Encrypted file
        final passCtrl = TextEditingController();
        if (!mounted) return;
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: const Text('Enter Passphrase'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('This file is encrypted. Enter the passphrase used during export:'),
                const SizedBox(height: 12),
                TextField(
                  controller: passCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Passphrase',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
              FilledButton(
                onPressed: () async {
                  final pass = passCtrl.text.trim();
                  Navigator.of(ctx).pop();
                  try {
                    final decResult = await SecureVaultCrypto.decryptVault(
                      encryptedJson: content,
                      passphrase: pass,
                    );
                    if (decResult.isFailure) {
                      messenger.showSnackBar(
                        SnackBar(content: Text(decResult.errorOrNull ?? 'Decryption failed')),
                      );
                      return;
                    }
                    final res = widget.service.importVault(decResult.valueOrNull!);
                    if (res.isSuccess) {
                      messenger.showSnackBar(
                        SnackBar(
                          content: Text('Restored ${res.valueOrNull?.records ?? 0} records successfully!'),
                          backgroundColor: Colors.teal.shade800,
                        ),
                      );
                      _refresh();
                      widget.onProfileUpdated();
                    } else {
                      messenger.showSnackBar(
                        SnackBar(content: Text(res.errorOrNull ?? 'Failed to restore')),
                      );
                    }
                  } catch (e) {
                    messenger.showSnackBar(
                      const SnackBar(content: Text('Decryption failed: Incorrect passphrase.')),
                    );
                  }
                },
                child: const Text('Decrypt & Restore'),
              ),
            ],
          ),
        );
      } else {
        // Plain json
        final res = widget.service.importVault(content);
        if (res.isSuccess) {
          messenger.showSnackBar(
            SnackBar(
              content: Text('Restored ${res.valueOrNull?.records ?? 0} records successfully!'),
              backgroundColor: Colors.teal.shade800,
            ),
          );
          _refresh();
          widget.onProfileUpdated();
        } else {
          messenger.showSnackBar(
            SnackBar(content: Text(res.errorOrNull ?? 'Failed to restore backup.')),
          );
        }
      }
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  void _showAboutDialog() {
    showAboutDialog(
      context: context,
      applicationName: 'myHealth',
      applicationVersion: '1.0.6 (HealthOS Interoperable)',
      applicationIcon: const Icon(Icons.favorite_rounded, color: Colors.teal, size: 36),
      children: const [
        SizedBox(height: 12),
        Text(
          'myHealth is a personal and family health record application designed for individual privacy and offline autonomy.\n\n'
          '• 100% Offline-First: All records, measurements, and family profiles stay securely on your physical device.\n'
          '• Interoperable: Directly receive authenticated records from HealthOS EMR at clinics and hospitals.\n'
          '• Zero Data Harvesting: No trackers, third-party analytics, or silent cloud sync.',
          style: TextStyle(fontSize: 13, height: 1.4),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brand = context.gsBrand;
    final profile = _profile;

    final name = profile?.fullName.isNotEmpty == true ? profile!.fullName : 'Account Profile';
    final phone = profile?.phoneNumber ?? 'No phone recorded';

    return Scaffold(
      backgroundColor: brand.background,
      appBar: AppBar(
        title: const Text('More & Settings'),
        backgroundColor: brand.background,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(GSSpacing.phonePagePadding),
        children: [
          // Profile Header Card
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
            child: InkWell(
              onTap: _openProfile,
              borderRadius: BorderRadius.circular(18),
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 28,
                      backgroundColor: brand.accent,
                      child: Text(
                        profile?.givenName.isNotEmpty == true
                            ? profile!.givenName[0].toUpperCase()
                            : 'M',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                              fontSize: 18,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            phone,
                            style: TextStyle(color: brand.muted, fontSize: 13),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Icon(Icons.shield_outlined, size: 14, color: brand.accent),
                              const SizedBox(width: 4),
                              Text(
                                profile?.nhisNumber != null ? 'NHIS Added' : 'No NHIS set',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: brand.accent,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right, color: Colors.grey),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Category 1: Health & Care Management
          Text(
            'Health & Care',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: brand.muted,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 8),
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.person_outline),
                  title: const Text('My Profile & Demographics'),
                  subtitle: const Text('Legal identity, residence and emergency contact'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _openProfile,
                ),
                Divider(height: 1, indent: 56, color: brand.border.withValues(alpha: 0.5)),
                ListTile(
                  leading: const Icon(Icons.shield_outlined),
                  title: const Text('My NHIS Membership'),
                  subtitle: const Text('Card number, status and renewal reminder'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _openNhis,
                ),
                Divider(height: 1, indent: 56, color: brand.border.withValues(alpha: 0.5)),
                ListTile(
                  leading: const Icon(Icons.local_hospital_outlined),
                  title: const Text('My Facilities'),
                  subtitle: const Text('Connected clinics, hospitals and pairing codes'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _openFacilities,
                ),
                Divider(height: 1, indent: 56, color: brand.border.withValues(alpha: 0.5)),
                ListTile(
                  leading: const Icon(Icons.monitor_heart_outlined),
                  title: const Text('Health Tracking Settings'),
                  subtitle: const Text('Configure blood pressure, glucose, weight, symptoms'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _openTracking,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Category 2: Data Portability & Backup
          Text(
            'Data Portability & Security',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: brand.muted,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 8),
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.verified_user_outlined),
                  title: const Text('HealthOS Account (Optional)'),
                  subtitle: const Text(
                    'Connect a verified Firebase email without sharing your health vault'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => const MyHealthFirebaseAccountScreen())),
                ),
                Divider(height: 1, indent: 56,
                  color: brand.border.withValues(alpha: 0.5)),
                ListTile(
                  leading: const Icon(Icons.share_outlined),
                  title: const Text('Share Records via QR Bundle'),
                  subtitle: const Text('Generate least-data share QR for your care team'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _openShareBundle,
                ),
                Divider(height: 1, indent: 56, color: brand.border.withValues(alpha: 0.5)),
                ListTile(
                  leading: const Icon(Icons.download_rounded),
                  title: const Text('Export Encrypted Backup'),
                  subtitle: const Text('Save encrypted .enc.json file to your device'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _exportEncryptedBackup,
                ),
                Divider(height: 1, indent: 56, color: brand.border.withValues(alpha: 0.5)),
                ListTile(
                  leading: const Icon(Icons.upload_rounded),
                  title: const Text('Import & Restore Backup'),
                  subtitle: const Text('Restore previous backup from file'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _importBackup,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Category 3: Preferences & System
          Text(
            'System & Preferences',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: brand.muted,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 8),
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.lightbulb_outline_rounded),
                  title: const Text('Ideas & Feedback'),
                  subtitle: const Text('Submit suggestions or bug reports'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _openFeedback,
                ),
                Divider(height: 1, indent: 56, color: brand.border.withValues(alpha: 0.5)),
                ListTile(
                  leading: const Icon(Icons.info_outline),
                  title: const Text('About myHealth'),
                  subtitle: const Text('Version 1.0.6 • Offline-first guarantee'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _showAboutDialog,
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
        ],
      ),
    );
  }
}
