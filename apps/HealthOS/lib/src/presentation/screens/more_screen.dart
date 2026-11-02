import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:gs_healthos_core/gs_healthos_core.dart';
import 'package:gs_healthos_onboarding/gs_healthos_onboarding.dart';
import 'package:gs_healthos_ui/gs_healthos_ui.dart';
import '../../core/data/health_centre_local_store.dart';
import '../../core/data/healthos_backup_manager.dart';
import '../../core/data/local_storage_adapter.dart';
import '../../core/data/evaluation_fixtures.dart';
import '../../core/domain/worker.dart';
import '../../core/security/facility_oidc_service.dart';
import '../../shared/widgets/responsive_scaffold.dart';
import '../widgets/page_title.dart';
import '../widgets/section_card.dart';

class MoreScreen extends StatefulWidget {
  final FacilityProfile facility;
  final VoidCallback? onLogout;
  final VoidCallback? openSettings;
  final ValueChanged<HealthCentreWorkspace>? onNavigate;

  const MoreScreen({
    super.key,
    required this.facility,
    this.onLogout,
    this.openSettings,
    this.onNavigate,
  });

  @override
  State<MoreScreen> createState() => _MoreScreenState();
}

class _MoreScreenState extends State<MoreScreen> {
  Worker? _worker;
  bool _loading = true;
  bool _syncingClinical = false;

  @override
  void initState() {
    super.initState();
    _loadWorker();
  }

  Future<void> _loadWorker() async {
    final w = await HealthCentreLocalStore.instance.workers.getActiveWorker();
    if (mounted) {
      setState(() {
        _worker = w ??
            (HealthCentreLocalStore.instance.safetyGate.isEvaluation
                ? EvaluationFixtures.sampleWorker
                : null);
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const PageTitle('More', subtitle: 'Facility and system administration'),
        const SizedBox(height: 16),

        // 1. Facility Profile & Readiness
        SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.local_hospital,
                      color: theme.colorScheme.primary, size: 22),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      widget.facility.name,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'HeFRA licence verified: ${widget.facility.hefraLicenceVerified ? 'Yes' : 'No'}',
              ),
              Text(
                'NHIA accreditation verified: ${widget.facility.nhiaAccreditationVerified ? 'Yes' : 'No'}',
              ),
              Text(
                'Software entitlement: ${widget.facility.softwareEntitlementActive ? 'Active' : 'Not configured'}',
              ),
              const SizedBox(height: 6),
              Text(
                'Facility tier: Health Centre Level B1 (${widget.facility.careMode == CareMode.directCare ? "Direct Care" : "Team Care"})',
                style: TextStyle(
                  fontSize: 12,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // 2. Staff / Account Info
        SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.badge_outlined,
                      color: theme.colorScheme.primary, size: 22),
                  const SizedBox(width: 8),
                  Text(
                    'Active Staff Account',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (_loading)
                const LinearProgressIndicator()
              else ...[
                Text(
                  _worker?.displayName ?? 'Emmanuel Boateng, PA',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  _worker?.role ?? 'Physician Assistant (In-Charge)',
                  style: TextStyle(
                    fontSize: 13,
                    color: theme.colorScheme.primary,
                  ),
                ),
                Text(
                  'Username: ${_worker?.username ?? "emmanuel.boateng"}',
                  style: TextStyle(
                    fontSize: 12,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
        // 3. Facility Settings Link
        SectionCard(
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer.withAlpha(80),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(Icons.settings_outlined,
                  color: theme.colorScheme.primary),
            ),
            title: const Text(
              'Facility Settings',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: const Text(
              'Configure delivery capabilities, EPI annual targets, laboratory charges, and preferences.',
              style: TextStyle(fontSize: 12),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              if (widget.openSettings != null) {
                widget.openSettings!();
              } else {
                widget.onNavigate?.call(HealthCentreWorkspace.settings);
              }
            },
          ),
        ),
        const SizedBox(height: 12),

        // 4. Finance & Cash Flow
        SectionCard(
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer.withAlpha(80),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(Icons.account_balance_wallet_outlined,
                  color: theme.colorScheme.primary),
            ),
            title: const Text(
              'Finance & Cash Flow Ledger',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: const Text(
              'Track NHIS reimbursements, IGF user fees, donations, expenses, and download CSV audit reports.',
              style: TextStyle(fontSize: 12),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => widget.onNavigate?.call(HealthCentreWorkspace.finance),
          ),
        ),
        const SizedBox(height: 12),

        // 5. Facility Administration & Governance (Admin-only)
        if ((_worker?.isAdmin ?? false) ||
            (_worker?.permissions.contains(WorkerPermission.facilityManage) ??
                false) ||
            OnboardingService.instance.activeWorker?.isAdmin == true ||
            OnboardingService.instance.activeWorker?.isInitialAdmin == true ||
            OnboardingService.instance.activeWorker?.permissions
                    .contains('facility.write') ==
                true ||
            OnboardingService.instance.activeWorker?.permissions
                    .contains('facility.admin') ==
                true) ...[
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.admin_panel_settings_outlined,
                        color: theme.colorScheme.primary, size: 22),
                    const SizedBox(width: 8),
                    Text(
                      'Facility Administration & Governance',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const Text(
                  'Configure facility identity, staff roles, statutory HeFRA/NHIA licensing, service capabilities, and cloud audit sync.',
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  key: const Key('btn_open_hc_admin'),
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => FacilityAdminWorkspace(
                          onCreateOidcStaffInvitation: (
                              {required facilityId, required role}) async {
                            final session = await FacilityOidcService.shared
                                .ensureAuthenticated();
                            final result = await FacilityOidcService.shared
                                .createStaffInvitation(
                              session: session,
                              facilityId: facilityId,
                              role: role,
                            );
                            final token = result['invitation_token'] as String?;
                            return {
                              ...result,
                              'invitation_url': token == null
                                  ? ''
                                  : 'https://healthos-site.geesackey.workers.dev/pwa/emr/1.0.38/?invitation_token=${Uri.encodeComponent(token)}',
                            };
                          },
                          currentWorker: _worker?.toStaffMember(),
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.admin_panel_settings),
                  label: const Text('Open Facility Administration'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
        const SizedBox(height: 12),

        // 4. Data Portability
        SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.sync_alt,
                      color: theme.colorScheme.primary, size: 22),
                  const SizedBox(width: 8),
                  Text(
                    'Data Portability',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Text(
                'MPI export, NHIS claims batching, and FHIR interoperability packages.',
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                key: const Key('btn_sync_clinical_records'),
                onPressed: _syncingClinical ? null : _syncClinicalRecords,
                icon: _syncingClinical
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.cloud_sync_outlined),
                label: Text(_syncingClinical
                    ? 'Synchronizing clinical records…'
                    : 'Sync clinical records'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // 5. Multi-Device Offline Handover
        SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.devices_other,
                      color: theme.colorScheme.primary, size: 22),
                  const SizedBox(width: 8),
                  Text(
                    'Device Transfer & Offline Handover',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Text(
                'Generate an offline transfer token to enroll and activate secondary tablets or laptops without internet connectivity.',
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                key: const Key('btn_hc_generate_device_token'),
                onPressed: () => _showDeviceTransferDialog(context),
                icon: const Icon(Icons.qr_code_scanner),
                label: const Text('Generate Device Transfer Token'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // 6. Training & Evaluation Sandbox
        SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.model_training_outlined,
                      color: theme.colorScheme.primary, size: 22),
                  const SizedBox(width: 8),
                  Text(
                    'Training & Evaluation Sandbox',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Text(
                'Manage simulated patients and test encounters for staff orientation and training.',
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: () async {
                      await HealthCentreLocalStore.instance
                          .seedEvaluationData();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Evaluation data seeded.'),
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.download),
                    label: const Text('Seed Data'),
                  ),
                  const SizedBox(width: 12),
                  OutlinedButton.icon(
                    onPressed: () async {
                      await HealthCentreLocalStore.instance.clearTrainingData();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                                'Training service records cleared. Accounts and facility setup kept.'),
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('Clear Data'),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // 6. Sign Out Button
        if (widget.onLogout != null)
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              key: const Key('btn_hc_sign_out'),
              style: OutlinedButton.styleFrom(
                foregroundColor: theme.colorScheme.error,
                side: BorderSide(color: theme.colorScheme.error),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              icon: const Icon(Icons.logout),
              label: const Text(
                'Sign Out',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              onPressed: widget.onLogout,
            ),
          ),
      ],
    );
  }

  Future<void> _syncClinicalRecords() async {
    setState(() => _syncingClinical = true);
    try {
      final report = await HealthOsBackupManager.syncClinicalRecords();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Sync complete: ${report.accepted} accepted, ${report.pulled} received${report.conflicts == 0 ? '' : ', ${report.conflicts} conflicts to review'}.',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Clinical sync unavailable: $error')),
      );
    } finally {
      if (mounted) setState(() => _syncingClinical = false);
    }
  }

  void _showDeviceTransferDialog(BuildContext context) {
    final salt = utf8.encode('ghana-healthos-salt-2026');
    final rawKey = LocalStorageAdapter.getFacilityKeyMaterial();
    final facilityKeyBytes = rawKey != null && rawKey.isNotEmpty
        ? (rawKey.length == 44
            ? base64Decode(rawKey)
            : utf8.encode(rawKey.padRight(32).substring(0, 32)))
        : ClinicalStorageEncryption.deriveFacilityKey(
            facilityId: widget.facility.id,
            masterSecret: 'ghs-facility-master-key-2026',
            salt: salt,
          );

    if (_worker == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content:
                Text('No active worker found to issue device transfer token.')),
      );
      return;
    }

    final token = OfflineDeviceTransferToken.issue(
      facilityId: widget.facility.id,
      facilityName: widget.facility.name,
      facilityType: 'HEALTH_CENTRE',
      district: 'Nkwanta North',
      community: 'Nkwanta',
      capabilities: [
        'opd',
        'family_planning',
        'diagnostics',
        'maternal',
        'child_health'
      ],
      workerId: _worker!.id,
      workerName: _worker!.displayName,
      workerUsername: _worker!.username,
      workerPinHash: _worker!.pinHash,
      workerRole: _worker!.role,
      workerPermissions: _worker!.permissions.map((p) => p.name).toList(),
      facilityKeyBytes: facilityKeyBytes,
      saltBytes: salt,
      validity: const Duration(days: 30),
    );

    final tokenString = token.exportToken();

    HealthOsDeviceTokenDialog.show(
      context,
      token: token,
      tokenString: tokenString,
    );
  }
}
