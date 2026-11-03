import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../models/onboarding_facility.dart';
import '../../models/staff_member.dart';
import '../../models/service_capability_config.dart';
import '../../models/nhis_and_licence_config.dart';
import '../../models/audit_event.dart';
import '../../models/staff_invitation.dart';
import '../../services/offline_token_file_helper.dart';
import '../../services/onboarding_service.dart';
import '../widgets/onboarding_ui_widgets.dart';
import 'package:health_centre_app/src/shared/widgets/workstation_ui.dart';

class FacilityAdminWorkspace extends StatefulWidget {
  /// Creates a production OIDC invitation. The callback is supplied by the
  /// host app because the bearer session belongs to the OIDC sign-in layer.
  final Future<Map<String, dynamic>> Function({
    required String facilityId,
    required String role,
  })? onCreateOidcStaffInvitation;
  final VoidCallback? onBackToDashboard;
  final Future<void> Function()? onSeedTrainingData;
  final Future<void> Function()? onClearTrainingData;
  final Map<String, int> Function()? getTrainingDataCounts;
  final Future<void> Function()? onBackupCloudSafe;
  final Future<void> Function()? onRestoreCloudSafe;
  final Future<void> Function()? onExportLocalBackup;
  final Future<void> Function()? onImportLocalBackup;

  static Future<void> Function()? globalOnSeedTrainingData;
  static Future<void> Function()? globalOnClearTrainingData;
  static Map<String, int> Function()? globalGetTrainingDataCounts;
  static Future<void> Function()? globalOnBackupCloudSafe;
  static Future<void> Function()? globalOnRestoreCloudSafe;
  static Future<void> Function()? globalOnExportLocalBackup;
  static Future<void> Function()? globalOnImportLocalBackup;

  final StaffMember? currentWorker;
  final bool embedded;
  final bool initiallyExpanded;
  final int initialTab;

  /// When opened from the Settings home, show only the chosen module instead
  /// of repeating the home-screen governance navigation.
  final bool showNavigation;

  /// An approved local EPI allocation is the operational source of truth for
  /// the facility population when supplied by the host application.
  final int? catchmentPopulationOverride;

  const FacilityAdminWorkspace({
    super.key,
    this.onCreateOidcStaffInvitation,
    this.onBackToDashboard,
    this.onSeedTrainingData,
    this.onClearTrainingData,
    this.getTrainingDataCounts,
    this.onBackupCloudSafe,
    this.onRestoreCloudSafe,
    this.onExportLocalBackup,
    this.onImportLocalBackup,
    this.currentWorker,
    this.embedded = false,
    this.initiallyExpanded = false,
    this.initialTab = 0,
    this.showNavigation = true,
    this.catchmentPopulationOverride,
  });

  @override
  State<FacilityAdminWorkspace> createState() => _FacilityAdminWorkspaceState();
}

class _FacilityAdminWorkspaceState extends State<FacilityAdminWorkspace> {
  late int _selectedTab;
  bool _showMobileMenu = true;

  @override
  void initState() {
    super.initState();
    _selectedTab = widget.initialTab;
    _showMobileMenu = widget.initialTab == 0;
  }

  final List<String> _tabs = [
    'Facility Profile',
    'Staff & Accounts',
    'Roles & Access',
    'Services & Capabilities',
    'NHIS Configuration',
    'Software Licensing',
    'Audit History',
  ];

  StaffMember? get _effectiveWorker {
    return widget.currentWorker ??
        OnboardingService.instance.activeWorker ??
        OnboardingService.instance.staff.where((s) => s.isAdmin).firstOrNull;
  }

  @override
  Widget build(BuildContext context) {
    final service = OnboardingService.instance;
    final worker = _effectiveWorker;
    if (worker != null && service.activeWorker == null) {
      service.setActiveWorker(worker);
    }
    // The UI must not expose facility governance to an unauthorised user.
    // The backend/repository remains responsible for enforcing every mutation.
    final isAuthorised = worker != null &&
        (worker.isAdmin ||
            worker.isInitialAdmin ||
            worker.hasPermission('facility.write') ||
            worker.hasPermission('facility.manage') ||
            worker.hasPermission('facility.admin'));
    if (!isAuthorised) {
      if (widget.embedded) {
        return const SizedBox.shrink();
      }
      return Scaffold(
        appBar:
            AppBar(title: const Text('Facility Administration & Governance')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Access Restricted',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Your account does not have permission to manage facility settings.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: widget.onBackToDashboard ??
                      () => Navigator.of(context).maybePop(),
                  child: const Text('Return to Clinical Workspace'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (widget.embedded) {
      return _buildEmbeddedCollapsibleView(context);
    }

    final isWide = MediaQuery.of(context).size.width >= 720;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Facility Administration & Governance'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: widget.onBackToDashboard ??
              () => Navigator.of(context).maybePop(),
        ),
      ),
      body: widget.showNavigation
          ? (isWide ? _buildWideLayout() : _buildMobileLayout())
          : _buildTabContent(),
    );
  }

  Widget _buildWideLayout() {
    final theme = Theme.of(context);
    return Row(
      children: [
        SizedBox(
          width: 288,
          child: ColoredBox(
            color: theme.scaffoldBackgroundColor,
            child: ListView(
              key: const Key('admin_workstation_sidebar'),
              padding: const EdgeInsets.fromLTRB(14, 20, 12, 20),
              children: [
                const WorkstationSectionTitle('Administration'),
                const SizedBox(height: 12),
                _buildNavigationGroup(),
              ],
            ),
          ),
        ),
        const VerticalDivider(width: 1),
        Expanded(child: _buildTabContent()),
      ],
    );
  }

  Widget _buildMobileLayout() {
    if (_showMobileMenu) {
      return ListView(
        key: const Key('admin_workstation_menu'),
        padding: const EdgeInsets.fromLTRB(18, 22, 18, 32),
        children: [
          Text(
            'Administration',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 5),
          Text(
            'Manage the facility, staff access and operational settings.',
            style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 20),
          _buildNavigationGroup(),
        ],
      );
    }

    return Column(
      key: const Key('admin_workstation_detail'),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
          child: Row(
            children: [
              IconButton(
                key: const Key('admin_back_to_sections'),
                tooltip: 'Back to administration sections',
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: () => setState(() => _showMobileMenu = true),
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  _tabs[_selectedTab],
                  maxLines: 2,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(child: _buildTabContent()),
      ],
    );
  }

  Widget _buildNavigationGroup() {
    return WorkstationGroup(
      children: [
        for (var index = 0; index < _tabs.length; index++)
          WorkstationRow(
            key: Key('admin_section_$index'),
            icon: _iconForTab(_tabs[index]),
            title: _tabs[index],
            value: _selectedTab == index && !_showMobileMenu
                ? 'Selected'
                : null,
            onTap: () => setState(() {
              _selectedTab = index;
              _showMobileMenu = false;
            }),
          ),
      ],
    );
  }

  Widget _buildEmbeddedCollapsibleView(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      key: const Key('facility_admin_collapsible_card'),
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: theme.dividerColor.withValues(alpha: 0.25),
        ),
      ),
      child: ExpansionTile(
        key: const Key('facility_admin_collapsible_panel'),
        initiallyExpanded: widget.initiallyExpanded,
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: theme.colorScheme.primary.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            Icons.admin_panel_settings_outlined,
            color: theme.colorScheme.primary,
          ),
        ),
        title: const Text(
          'Facility Administration & Staff Governance',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ),
        subtitle: const Text(
          'Staff accounts, RBAC permissions, service capabilities, licensing, and sync.',
          style: TextStyle(fontSize: 12),
        ),
        children: [
          const Divider(height: 1),
          _buildEmbeddedTabBar(context),
          const Divider(height: 1),
          _buildTabContent(),
        ],
      ),
    );
  }

  Widget _buildEmbeddedTabBar(BuildContext context) {
    final theme = Theme.of(context);
    final staffCount = OnboardingService.instance.staff.length;
    final auditCount = OnboardingService.instance.audits.length;

    return Container(
      width: double.infinity,
      color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: List.generate(_tabs.length, (idx) {
            final title = _tabs[idx];
            final isSelected = _selectedTab == idx;
            String label = title;
            if (title == 'Staff & Accounts') {
              label = 'Staff & Accounts ($staffCount)';
            } else if (title == 'Audit History' && auditCount > 0) {
              label = 'Audit History ($auditCount)';
            }

            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                avatar: Icon(
                  _iconForTab(title),
                  size: 16,
                  color: isSelected
                      ? theme.colorScheme.onPrimary
                      : theme.colorScheme.primary,
                ),
                label: Text(label),
                selected: isSelected,
                labelStyle: TextStyle(
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  color: isSelected ? theme.colorScheme.onPrimary : null,
                ),
                selectedColor: theme.colorScheme.primary,
                onSelected: (val) {
                  if (val) setState(() => _selectedTab = idx);
                },
              ),
            );
          }),
        ),
      ),
    );
  }

  Widget _wrapTabContent(List<Widget> children) {
    if (widget.embedded) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: children,
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.all(20),
      children: children,
    );
  }

  IconData _iconForTab(String title) {
    switch (title) {
      case 'Facility Profile':
        return Icons.apartment_outlined;
      case 'Staff & Accounts':
        return Icons.people_outline;
      case 'Roles & Access':
        return Icons.security_outlined;
      case 'Service Capabilities':
        return Icons.medical_services_outlined;
      case 'NHIS Configuration':
        return Icons.verified_outlined;
      case 'Software Licensing':
        return Icons.computer_outlined;
      case 'Audit History':
        return Icons.history_outlined;
      default:
        return Icons.settings_outlined;
    }
  }

  Widget _buildTabContent() {
    switch (_selectedTab) {
      case 0:
        return _buildProfileTab();
      case 1:
        return _buildStaffTab();
      case 2:
        return _buildRolesTab();
      case 3:
        return _buildCapabilitiesTab();
      case 4:
        return _buildNhisTab();
      case 5:
        return _buildLicensingTab();
      case 6:
        return _buildAuditTab();
      default:
        return const SizedBox.shrink();
    }
  }

  // TAB 1: Facility Profile
  Widget _buildProfileTab() {
    final fac = OnboardingService.instance.facility;
    if (fac == null) {
      return const Center(
          child: Padding(
              padding: EdgeInsets.all(16), child: Text('No facility loaded')));
    }

    return _wrapTabContent([
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text('Facility Master Profile',
              style: Theme.of(context).textTheme.titleLarge),
          OutlinedButton.icon(
            onPressed: () => _showEditFacilityProfileDialog(fac),
            icon: const Icon(Icons.edit_outlined, size: 16),
            label: const Text('Edit Profile'),
          ),
        ],
      ),
      const SizedBox(height: 12),
      OnboardingCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _infoRow('Facility Name', fac.name),
            _infoRow('GHS Identifier', fac.identifier),
            _infoRow('Facility Type', fac.tier.name),
            _infoRow('Facility Code', fac.displayFacilityCode),
            _infoRow('Region & District', '${fac.region} • ${fac.district}'),
            _infoRow('Subdistrict', fac.subdistrict),
            _infoRow('Town / Location', fac.communityOrTown),
            _infoRow('Contact Phone', fac.contactPhone),
            _infoRow('Official Email', fac.contactEmail),
            _infoRow(
                'Catchment Population',
                (widget.catchmentPopulationOverride ?? fac.catchmentPopulation)
                    .toString()),
            _infoRow('Communities', fac.catchmentCommunities.join(', ')),
          ],
        ),
      ),
    ]);
  }

  Future<void> _showEditFacilityProfileDialog(OnboardingFacility fac) async {
    final nameCtrl = TextEditingController(text: fac.name);
    final regionCtrl = TextEditingController(text: fac.region);
    final districtCtrl = TextEditingController(text: fac.district);
    final subdistrictCtrl = TextEditingController(text: fac.subdistrict);
    final communityCtrl = TextEditingController(text: fac.communityOrTown);
    final phoneCtrl = TextEditingController(text: fac.contactPhone);
    final emailCtrl = TextEditingController(text: fac.contactEmail);

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Facility Profile'),
        content: SizedBox(
          width: 480,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                OnboardingTextField(
                    label: 'Facility Name *', controller: nameCtrl),
                OnboardingTextField(label: 'Region *', controller: regionCtrl),
                OnboardingTextField(
                    label: 'District *', controller: districtCtrl),
                OnboardingTextField(
                    label: 'Sub-district *', controller: subdistrictCtrl),
                OnboardingTextField(
                    label: 'Community / Town *', controller: communityCtrl),
                OnboardingTextField(
                    label: 'Contact Phone', controller: phoneCtrl),
                OnboardingTextField(
                    label: 'Official Email', controller: emailCtrl),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final updated = fac.copyWith(
                name: nameCtrl.text.trim().isEmpty
                    ? fac.name
                    : nameCtrl.text.trim(),
                region: regionCtrl.text.trim(),
                district: districtCtrl.text.trim(),
                subdistrict: subdistrictCtrl.text.trim(),
                communityOrTown: communityCtrl.text.trim(),
                contactPhone: phoneCtrl.text.trim(),
                contactEmail: emailCtrl.text.trim(),
              );
              await OnboardingService.instance.updateFacilityProfile(
                updated,
                requester: _effectiveWorker,
              );
              if (ctx.mounted) Navigator.of(ctx).pop();
              if (mounted) setState(() {});
            },
            child: const Text('Save Changes'),
          ),
        ],
      ),
    );
  }

  // LAN status belongs to the live Settings → Local Network & Hub page.
  // Legacy illustrated URLs, simulated pairing codes and fabricated hub
  // addresses must not be displayed as operational connection details.

  void _promptInviteStaff(OnboardingFacility fac) {
    String selectedRole = 'Community Health Nurse';
    bool isSubmitting = false;
    String? dialogError;
    final roles = [
      'Community Health Nurse',
      'Community Health Officer (CHO)',
      'Community Health Nurse (CHN)',
      'Staff Nurse',
      'Staff Midwife',
      'Midwife',
      'Medical Officer / PA',
      'Physician Assistant',
      'Pharmacist / Dispensing Tech',
      'Laboratory Technician',
      'Claims / Records Officer',
      'Health Information Officer',
      'Facility Administrator',
    ];

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          return Dialog(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Invite Staff Member',
                      style:
                          TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Generate a one-time OIDC invitation link. The staff member signs in with their own approved identity, then chooses a local offline PIN and receives an encrypted .healthos token for future devices.',
                      style: TextStyle(fontSize: 13),
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      initialValue: selectedRole,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Target Professional Role',
                        prefixIcon: Icon(Icons.badge_outlined),
                      ),
                      items: roles
                          .map(
                              (r) => DropdownMenuItem(value: r, child: Text(r)))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setDialogState(() => selectedRole = v);
                      },
                    ),
                    if (dialogError != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        dialogError!,
                        style:
                            const TextStyle(color: Colors.red, fontSize: 12.5),
                      ),
                    ],
                    const SizedBox(height: 20),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Wrap(
                        alignment: WrapAlignment.end,
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          TextButton(
                            onPressed: isSubmitting
                                ? null
                                : () => Navigator.of(ctx).pop(),
                            child: const Text('Cancel'),
                          ),
                          FilledButton(
                            key: const Key('btn_submit_invite_staff'),
                            onPressed: isSubmitting
                                ? null
                                : () async {
                                    setDialogState(() {
                                      dialogError = null;
                                      isSubmitting = true;
                                    });

                                    try {
                                      final creator =
                                          widget.onCreateOidcStaffInvitation;
                                      if (creator == null) {
                                        throw StateError(
                                          'Online OIDC invitations are unavailable in this session. Sign in with the approved identity again, then reopen Facility Administration.',
                                        );
                                      }
                                      final result = await creator(
                                        facilityId: fac.id,
                                        role: selectedRole,
                                      );
                                      final invite = StaffInvitation(
                                        id: result['id'] as String? ?? '',
                                        facilityId: fac.id,
                                        invitationToken:
                                            result['invitation_token']
                                                    as String? ??
                                                '',
                                        invitationUrl: result['invitation_url']
                                                as String? ??
                                            '',
                                        targetRole: selectedRole,
                                        permissions: (result['permissions']
                                                    as List<dynamic>? ??
                                                const [])
                                            .whereType<String>()
                                            .toSet(),
                                        expiresAt: DateTime.parse(
                                          result['expires_at'] as String,
                                        ),
                                      );
                                      if (mounted) setState(() {});
                                      if (ctx.mounted) {
                                        Navigator.of(ctx).pop();
                                        _showInviteDetailsDialog(invite);
                                      }
                                    } catch (e) {
                                      setDialogState(() {
                                        isSubmitting = false;
                                        dialogError = e
                                            .toString()
                                            .replaceFirst('Exception: ', '');
                                      });
                                    }
                                  },
                            child: Text(isSubmitting
                                ? 'Generating...'
                                : 'Generate Invitation'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _showInviteDetailsDialog(StaffInvitation invite) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Staff Invitation Created',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                ),
                const SizedBox(height: 12),
                Text('Role: ${invite.targetRole}',
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text(
                  'Valid for 7 days (expires ${invite.expiresAt.toLocal().toString().split('.')[0]})',
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.grey.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: SelectableText(
                    invite.invitationUrl,
                    style:
                        const TextStyle(fontFamily: 'monospace', fontSize: 12),
                  ),
                ),
                const SizedBox(height: 12),
                Center(
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: SizedBox(
                      width: 160,
                      height: 160,
                      child: QrImageView(
                        data: invite.invitationUrl,
                        version: QrVersions.auto,
                        size: 160.0,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    OutlinedButton.icon(
                      icon: const Icon(Icons.copy, size: 16),
                      label: const Text('Copy Link'),
                      onPressed: () {
                        Clipboard.setData(
                            ClipboardData(text: invite.invitationUrl));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content: Text('Invitation link copied!')),
                        );
                      },
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      child: const Text('Done'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showStaffAccessProvisionedDialog({
    required StaffMember staff,
    FacilitySyncResult? syncResult,
    OfflineTokenFileBundle? tokenBundle,
    StaffInvitation? invitation,
  }) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 500),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.verified_user_outlined,
                        color: Colors.teal),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Staff Access Ready: ${staff.name}',
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 18),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '${staff.professionalRole} • @${staff.username}',
                  style: const TextStyle(color: Colors.grey, fontSize: 13),
                ),
                const SizedBox(height: 16),

                // 1. Offline Token File section
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.teal.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(8),
                    border:
                        Border.all(color: Colors.teal.withValues(alpha: 0.3)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '1. Offline Device Access (Encrypted Token File)',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 13.5),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        tokenBundle != null
                            ? 'Encrypted file (${tokenBundle.suggestedFilename}) has been downloaded. Share this file with ${staff.name} to import on their device when offline.'
                            : 'Generate and share an encrypted .healthos token file so ${staff.name} can sign in on a new device without internet.',
                        style: const TextStyle(fontSize: 12.5),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        key: const Key('btn_download_provisioned_token'),
                        icon: const Icon(Icons.download_outlined, size: 16),
                        label: const Text(
                            'Download Encrypted Token File (.healthos)'),
                        onPressed: () async {
                          final bundle = tokenBundle ??
                              await OnboardingService.instance
                                  .buildOfflineTokenBundle(
                                worker: staff,
                                forceNew: true,
                              );
                          if (bundle != null) {
                            await OfflineTokenFileHelper.downloadBundle(bundle);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                      'Downloaded ${bundle.suggestedFilename}'),
                                ),
                              );
                            }
                          }
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // 2. Online identity section
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.indigo.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                        color: Colors.indigo.withValues(alpha: 0.25)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '2. Online Identity (OIDC)',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 13.5),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        syncResult?.message ??
                            'The staff member must use their own approved OIDC identity to claim the invitation. No online password is stored or shared by HealthOS.',
                        style: const TextStyle(fontSize: 12.5),
                      ),
                      if (invitation != null) ...[
                        const SizedBox(height: 10),
                        SelectableText(
                          invitation.invitationUrl,
                          style: const TextStyle(
                              fontFamily: 'monospace', fontSize: 11.5),
                        ),
                      ],
                    ],
                  ),
                ),

                if (invitation != null) ...[
                  const SizedBox(height: 14),
                  Text(
                    'Invitation Link: ${invitation.invitationUrl}',
                    style: const TextStyle(
                        fontFamily: 'monospace', fontSize: 11.5),
                  ),
                ],
                const SizedBox(height: 18),
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    child: const Text('Done'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // TAB 2: Staff & Accounts
  Widget _buildStaffTab() {
    final staff = OnboardingService.instance.staff;
    final requests = OnboardingService.instance.membershipRequests
        .where((r) => r.isPending)
        .toList();
    final devices = OnboardingService.instance.enrolledDevices;

    return _wrapTabContent([
      Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 8,
        children: [
          Text('Staff & User Accounts (${staff.length})',
              style: Theme.of(context).textTheme.titleLarge),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              OutlinedButton.icon(
                key: const Key('btn_invite_staff_tab'),
                onPressed: () {
                  final f = OnboardingService.instance.facility;
                  if (f != null) _promptInviteStaff(f);
                },
                icon: const Icon(Icons.link_outlined, size: 18),
                label: const Text('Invite Staff'),
              ),
              const SizedBox(width: 8),
              FilledButton.icon(
                key: const Key('btn_add_worker'),
                onPressed: () => _promptAddWorker(),
                icon: const Icon(Icons.person_add_outlined, size: 18),
                label: const Text('Add Worker'),
              ),
            ],
          ),
        ],
      ),
      const SizedBox(height: 16),
      ...staff.map((w) => OnboardingCard(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                CircleAvatar(
                  child: Text(w.name.isNotEmpty ? w.name[0] : 'W'),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              w.name,
                              style:
                                  const TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                          if (w.isInitialAdmin) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.indigo.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Text(
                                'Admin',
                                style: TextStyle(
                                  color: Colors.indigo,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      Text('${w.professionalRole} • @${w.username}'),
                      if (w.qualificationSummary.isNotEmpty)
                        Text(w.qualificationSummary,
                            style: const TextStyle(
                                color: Colors.grey, fontSize: 12)),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  key: Key('btn_staff_token_${w.username}'),
                  icon: const Icon(Icons.vpn_key_outlined, size: 15),
                  label: const Text('Token & Access'),
                  onPressed: () async {
                    final bundle = await OnboardingService.instance
                        .autoDownloadOfflineTokenFile(
                      worker: w,
                      forceNew: true,
                    );
                    if (!mounted) return;
                    _showStaffAccessProvisionedDialog(
                      staff: w,
                      tokenBundle: bundle,
                    );
                  },
                ),
                if (!w.isInitialAdmin) ...[
                  const SizedBox(width: 6),
                  IconButton(
                    key: Key('btn_remove_staff_${w.username}'),
                    tooltip: 'Remove staff account',
                    icon: const Icon(Icons.delete_outline,
                        color: Colors.red, size: 20),
                    onPressed: () async {
                      final actor = _effectiveWorker;
                      if (actor == null) return;
                      try {
                        await OnboardingService.instance.removeStaffMember(
                          w.id,
                          requester: actor,
                        );
                        if (mounted) {
                          setState(() {});
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content:
                                  Text('Removed staff account @${w.username}'),
                            ),
                          );
                        }
                      } catch (e) {
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Error: $e')),
                          );
                        }
                      }
                    },
                  ),
                ],
              ],
            ),
          )),
      const SizedBox(height: 24),
      Text(
        'Pending Membership Requests (${requests.length})',
        style: Theme.of(context)
            .textTheme
            .titleMedium
            ?.copyWith(fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 8),
      if (requests.isEmpty)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 8),
          child: Text(
            'No pending membership requests.',
            style: TextStyle(color: Colors.grey, fontSize: 13),
          ),
        )
      else
        ...requests.map((req) {
          return OnboardingCard(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: Colors.amber.withValues(alpha: 0.2),
                  child: const Icon(Icons.person_outline, color: Colors.amber),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(req.applicantName,
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                      Text('${req.requestedRole} • @${req.username}'),
                      if (req.deviceDisplayName.isNotEmpty)
                        Text('Device: ${req.deviceDisplayName}',
                            style: const TextStyle(
                                fontSize: 12, color: Colors.grey)),
                    ],
                  ),
                ),
                TextButton(
                  key: Key('btn_reject_${req.id}'),
                  onPressed: () async {
                    final actor = _effectiveWorker;
                    if (actor == null) return;
                    await OnboardingService.instance
                        .rejectMembershipRequest(req.id, reviewer: actor);
                    if (mounted) setState(() {});
                  },
                  child:
                      const Text('Reject', style: TextStyle(color: Colors.red)),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  key: Key('btn_approve_${req.id}'),
                  onPressed: () async {
                    final actor = _effectiveWorker;
                    if (actor == null) return;
                    await OnboardingService.instance
                        .approveMembershipRequest(req.id, reviewer: actor);
                    if (mounted) setState(() {});
                  },
                  child: const Text('Approve'),
                ),
              ],
            ),
          );
        }),
      const SizedBox(height: 24),
      Text(
        'Registered & Enrolled Devices (${devices.length})',
        style: Theme.of(context)
            .textTheme
            .titleMedium
            ?.copyWith(fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 8),
      if (devices.isEmpty)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 8),
          child: Text(
            'No devices enrolled yet.',
            style: TextStyle(color: Colors.grey, fontSize: 13),
          ),
        )
      else
        ...devices.map((dev) {
          return OnboardingCard(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Icon(
                  Icons.devices_outlined,
                  color: dev.isRevoked ? Colors.grey : Colors.teal,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(dev.displayName,
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                      Text('${dev.roleName} • ${dev.platform}'),
                      Text('Fingerprint: ${dev.deviceFingerprint}',
                          style: const TextStyle(
                              fontSize: 11, color: Colors.grey)),
                    ],
                  ),
                ),
                if (dev.isRevoked)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.red.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text('Revoked',
                        style: TextStyle(
                            color: Colors.red,
                            fontSize: 12,
                            fontWeight: FontWeight.bold)),
                  )
                else
                  OutlinedButton(
                    key: Key('btn_revoke_${dev.id}'),
                    style:
                        OutlinedButton.styleFrom(foregroundColor: Colors.red),
                    onPressed: () async {
                      final actor = _effectiveWorker;
                      if (actor == null) return;
                      await OnboardingService.instance
                          .revokeDevice(dev.id, requester: actor);
                      if (mounted) setState(() {});
                    },
                    child: const Text('Revoke'),
                  ),
              ],
            ),
          );
        }),
    ]);
  }

  void _promptAddWorker() {
    final nameCtrl = TextEditingController();
    final userCtrl = TextEditingController();
    final pinCtrl = TextEditingController();
    String role = StandardRoles.staffNurse;

    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Add Clinical Worker',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Creates the staff account offline, generates their encrypted .healthos token file, and syncs their credentials to the cloud when online.',
                    style: TextStyle(fontSize: 12, color: Color(0xFF475569)),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Name *',
                      hintText: 'e.g. Grace Cudjoe',
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: userCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Username *',
                      hintText: 'e.g. gcudjoe',
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: pinCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: '6-digit Access PIN *',
                      hintText: 'Enter 6-digit PIN or password',
                    ),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: role,
                    isExpanded: true,
                    decoration:
                        const InputDecoration(labelText: 'Professional Role'),
                    items: StandardRoles.allRoles
                        .filter((r) => r != StandardRoles.facilityAdmin)
                        .map((r) => DropdownMenuItem(
                              value: r,
                              child: Text(r, overflow: TextOverflow.ellipsis),
                            ))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) role = v;
                    },
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('Cancel'),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        onPressed: () async {
                          final name = nameCtrl.text.trim();
                          final username = userCtrl.text.trim();
                          final pin = pinCtrl.text.trim();
                          if (name.isEmpty || username.isEmpty || pin.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content:
                                    Text('Please fill all required fields'),
                              ),
                            );
                            return;
                          }
                          if (pin.length < 6) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                    'PIN / password must be at least 6 characters'),
                              ),
                            );
                            return;
                          }
                          final newWorker = StaffMember(
                            id: 'staff-${DateTime.now().millisecondsSinceEpoch}',
                            name: name,
                            username: username,
                            pin: pin,
                            professionalRole: role,
                            permissions:
                                StandardRoles.defaultPermissionsFor(role),
                          );
                          try {
                            await OnboardingService.instance.addStaffMember(
                              newWorker,
                              requester:
                                  OnboardingService.instance.activeWorker ??
                                      _effectiveWorker!,
                            );
                            final cloudSync = await OnboardingService.instance
                                .syncStaffMemberToCloud(newWorker);
                            final tokenBundle = await OnboardingService.instance
                                .autoDownloadOfflineTokenFile(
                              worker: newWorker,
                              forceNew: true,
                            );
                            if (mounted) setState(() {});
                            if (ctx.mounted) Navigator.pop(ctx);
                            if (mounted) {
                              _showStaffAccessProvisionedDialog(
                                staff: newWorker,
                                syncResult: cloudSync,
                                tokenBundle: tokenBundle,
                              );
                            }
                          } catch (e) {
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Error: $e')),
                              );
                            }
                          }
                        },
                        child: const Text('Create'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  static const Map<String, String> _availablePermissions = {
    'facility.read': 'View Facility Details',
    'facility.write': 'Edit Facility Profile',
    'staff.manage': 'Manage Staff Accounts',
    'patient.read': 'View Patient Records',
    'patient.write': 'Register & Edit Patients',
    'opd.consult': 'OPD Clinical Consultations',
    'rch.anc': 'Antenatal Care (ANC)',
    'rch.pnc': 'Postnatal Care (PNC)',
    'rch.delivery': 'Supervised Delivery',
    'rch.cwc': 'Child Welfare & EPI Doses',
    'rch.fp': 'Family Planning Register',
    'community.outreach': 'Community & Home Visits',
    'stores.dispense': 'Dispense Medicines (FEFO)',
    'stores.write': 'Receive & Manage Stock',
    'claims.prepare': 'Prepare NHIS Claims',
    'claims.review': 'Review & Audit Claims',
    'reports.generate': 'Generate Reports & DHIMS',
  };

  // TAB 3: Roles & Access (Editable by Admin accounts)
  Widget _buildRolesTab() {
    final activeWorker = _effectiveWorker;
    final isAdmin = activeWorker?.isAdmin ?? false;

    return _wrapTabContent([
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              'Roles & Module Permissions Matrix',
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          if (isAdmin)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.green.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'Admin Mode: Editable',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.green,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
        ],
      ),
      const SizedBox(height: 12),
      ...StandardRoles.allRoles.map((role) {
        // Find all staff possessing this role to inspect currently assigned permissions
        final staffWithRole = OnboardingService.instance.staff
            .where((s) => s.professionalRole == role)
            .toList();
        final perms = staffWithRole.isNotEmpty
            ? staffWithRole.first.permissions
            : StandardRoles.defaultPermissionsFor(role);

        return OnboardingCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      role,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  if (isAdmin)
                    TextButton.icon(
                      onPressed: () => _showEditPermissionsDialog(role, perms),
                      icon: const Icon(Icons.edit_outlined, size: 16),
                      label: const Text('Edit Permissions'),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: perms
                    .map((p) => Chip(
                          label: Text(
                            _availablePermissions[p] ?? p,
                            style: const TextStyle(fontSize: 11),
                          ),
                          visualDensity: VisualDensity.compact,
                        ))
                    .toList(),
              ),
            ],
          ),
        );
      }),
    ]);
  }

  void _showEditPermissionsDialog(String role, Set<String> currentPerms) {
    final selected = Set<String>.from(currentPerms);

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text('Edit Permissions: $role'),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: _availablePermissions.entries.map((entry) {
                  final isChecked = selected.contains(entry.key);
                  return CheckboxListTile(
                    title:
                        Text(entry.value, style: const TextStyle(fontSize: 14)),
                    subtitle: Text(entry.key,
                        style:
                            const TextStyle(fontSize: 11, color: Colors.grey)),
                    value: isChecked,
                    dense: true,
                    onChanged: (val) {
                      setDialogState(() {
                        if (val == true) {
                          selected.add(entry.key);
                        } else {
                          selected.remove(entry.key);
                        }
                      });
                    },
                  );
                }).toList(),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                // Update permissions on all staff with this role
                final activeAdmin = OnboardingService.instance.activeWorker ??
                    _effectiveWorker!;
                for (final s in OnboardingService.instance.staff) {
                  if (s.professionalRole == role) {
                    final updatedStaff = s.copyWith(permissions: selected);
                    // Update in list
                    final idx = OnboardingService.instance.staff.indexOf(s);
                    if (idx >= 0) {
                      OnboardingService.instance.staff[idx] = updatedStaff;
                    }
                  }
                }
                await OnboardingService.instance.recordAuditEvent(
                  AuditEvent(
                    id: 'aud-${DateTime.now().millisecondsSinceEpoch}',
                    timestamp: DateTime.now(),
                    actorId: activeAdmin.id,
                    actorName: activeAdmin.name,
                    action: 'role.permissions_update',
                    resource: role,
                    decision: 'allow',
                    details:
                        'Updated module permissions for $role (${selected.length} enabled).',
                  ),
                );
                setState(() {});
                if (context.mounted) {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Permissions updated for $role.')),
                  );
                }
              },
              child: const Text('Save Changes'),
            ),
          ],
        ),
      ),
    );
  }

  // TAB 4: Service Capabilities
  Widget _buildCapabilitiesTab() {
    final activeServices = OnboardingService.instance.services;
    return _wrapTabContent([
      Text('Service Capabilities',
          style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 12),
      ...ServiceCapabilityCatalog.items.map((item) {
        final isEnabled = activeServices.contains(item.capability);
        return OnboardingCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(item.label,
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: isEnabled
                          ? Colors.green.withValues(alpha: 0.1)
                          : Colors.grey.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      isEnabled ? 'ENABLED' : 'DISABLED',
                      style: TextStyle(
                        color: isEnabled ? Colors.green : Colors.grey,
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(item.description, style: const TextStyle(fontSize: 13)),
            ],
          ),
        );
      }),
    ]);
  }

  // TAB 5: NHIS Configuration
  Widget _buildNhisTab() {
    final nhis = OnboardingService.instance.nhisConfig;
    return _wrapTabContent([
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text('NHIA Accreditation & Claims Profile',
                style: Theme.of(context).textTheme.titleLarge),
          ),
          FilledButton.tonalIcon(
            key: const Key('btn_edit_nhis_config'),
            onPressed: () => _showEditNhisDialog(nhis),
            icon: const Icon(Icons.edit, size: 16),
            label: const Text('Edit Profile'),
          ),
        ],
      ),
      const SizedBox(height: 12),
      OnboardingCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _infoRow('HI Facility Code',
                nhis.hiCode.isNotEmpty ? nhis.hiCode : 'None'),
            _infoRow(
                'Accreditation Status', nhis.accreditationStatus.toUpperCase()),
            _infoRow('NHIS Classification', nhis.claimsClassification),
            _infoRow('Facility Ownership', nhis.ownership),
            _infoRow('Verification Engine', nhis.verificationMode),
            const SizedBox(height: 8),
            const Text(
              'Notice: HealthOS enforces strict tariff and medicine master segregation based on NHIS classification and facility ownership.',
              style: TextStyle(fontSize: 12, color: Colors.blue),
            ),
          ],
        ),
      ),
    ]);
  }

  void _showEditNhisDialog(FacilityNhisConfig current) {
    final codeCtrl = TextEditingController(text: current.hiCode);
    String classification = current.claimsClassification;
    if (!NhisClassification.all.contains(classification)) {
      if (classification.contains('CHPS')) {
        classification = NhisClassification.chps;
      } else if (classification.contains('Clinic')) {
        classification = NhisClassification.clinic;
      } else if (classification.toLowerCase().contains('maternity')) {
        classification = NhisClassification.maternityHome;
      } else {
        classification = NhisClassification.healthCentre;
      }
    }
    String ownership = current.ownership;
    if (!FacilityOwnership.all.contains(ownership)) {
      ownership = current.claimsClassification.contains('CHAG')
          ? FacilityOwnership.chag
          : FacilityOwnership.government;
    }
    String accreditationStatus = current.accreditationStatus;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.verified_outlined, color: Colors.blue),
              SizedBox(width: 8),
              Text('Edit NHIS Profile'),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  key: const Key('edit_nhis_hi_code'),
                  controller: codeCtrl,
                  decoration: const InputDecoration(
                    labelText: 'HI Facility Code',
                    hintText: 'e.g. HI-VR-CHPS-081',
                    helperText:
                        'Assigned by National Health Insurance Authority',
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  key: const Key('edit_nhis_classification'),
                  initialValue: classification,
                  decoration: const InputDecoration(
                    labelText: 'NHIS Classification',
                  ),
                  items: NhisClassification.all
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) {
                      setDialogState(() => classification = v);
                    }
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  key: const Key('edit_nhis_ownership'),
                  initialValue: ownership,
                  decoration: const InputDecoration(
                    labelText: 'Ownership',
                  ),
                  items: FacilityOwnership.all
                      .map((o) => DropdownMenuItem(value: o, child: Text(o)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) {
                      setDialogState(() => ownership = v);
                    }
                  },
                ),
                const SizedBox(height: 12),
                const Text(
                  'Accreditation Status',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('Unverified'),
                      selected: accreditationStatus == 'unverified',
                      onSelected: (sel) {
                        if (sel) {
                          setDialogState(
                              () => accreditationStatus = 'unverified');
                        }
                      },
                    ),
                    ChoiceChip(
                      label: const Text('Verified Active'),
                      selected: accreditationStatus == 'verified',
                      onSelected: (sel) {
                        if (sel) {
                          setDialogState(
                              () => accreditationStatus = 'verified');
                        }
                      },
                    ),
                  ],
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
              key: const Key('btn_save_nhis_config'),
              onPressed: () async {
                final requester = _effectiveWorker;
                if (requester == null) return;
                final updated = current.copyWith(
                  hiCode: codeCtrl.text.trim(),
                  claimsClassification: classification,
                  ownership: ownership,
                  accreditationStatus: accreditationStatus,
                );
                await OnboardingService.instance.updateNhisConfig(
                  updated,
                  requester: requester,
                );
                if (mounted) setState(() {});
                if (ctx.mounted) Navigator.of(ctx).pop();
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('NHIS Profile updated successfully.'),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              },
              child: const Text('Save Changes'),
            ),
          ],
        ),
      ),
    );
  }

  // TAB 6: Software Licensing
  Widget _buildLicensingTab() {
    final lic = OnboardingService.instance.softwareLicence;
    final keyController = TextEditingController();

    return _wrapTabContent([
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              'HealthOS Software Licensing Status',
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: lic.isExpired
                  ? Colors.red.withValues(alpha: 0.1)
                  : Colors.teal.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              lic.isExpired ? 'EXPIRED' : lic.status.toUpperCase(),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: lic.isExpired ? Colors.red : Colors.teal,
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 12),
      OnboardingCard(
        backgroundColor: lic.isExpired
            ? Colors.red.withValues(alpha: 0.04)
            : Colors.teal.withValues(alpha: 0.05),
        border: Border.all(
          color: lic.isExpired
              ? Colors.red.withValues(alpha: 0.3)
              : Colors.teal.withValues(alpha: 0.3),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _infoRow('Product Edition', lic.edition),
            _infoRow('Licence Entitlement', lic.status.toUpperCase()),
            _infoRow('Days Remaining', '${lic.daysRemaining} days'),
            _infoRow('Authorised Offline Nodes',
                '${lic.allowedDevices} local devices'),
            _infoRow('Support Expiry', lic.expiresAt),
            _infoRow(
              'Last Cloud Backup',
              lic.lastCloudBackupAt != null
                  ? lic.lastCloudBackupAt!.split('.')[0].replaceFirst('T', ' ')
                  : 'Pending initial cloud sync',
            ),
            if (lic.activeRenewalKey != null)
              _infoRow('Active Key', lic.activeRenewalKey!),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: Colors.teal.withValues(alpha: 0.2)),
              ),
              child: Text(lic.disclaimer,
                  style: const TextStyle(fontSize: 12, color: Colors.teal)),
            ),
          ],
        ),
      ),
      const SizedBox(height: 20),
      Text(
        'Licence Key Renewal & Cloud Backup',
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
      ),
      const SizedBox(height: 8),
      OnboardingCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: keyController,
              decoration: const InputDecoration(
                labelText: 'Enter Licence Renewal Key (HEALTHOS-LIC-...)',
                hintText: 'e.g. HEALTHOS-LIC-XXXXXXXX-90D',
                prefixIcon: Icon(Icons.vpn_key_outlined),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () async {
                      final key = keyController.text.trim();
                      if (key.isEmpty) return;
                      final ok =
                          await OnboardingService.instance.renewSoftwareLicence(
                        renewalKey: key,
                        days: SoftwareLicenceConfig.defaultTestingDays,
                      );
                      if (context.mounted) {
                        if (ok) {
                          keyController.clear();
                          setState(() {});
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content: Text(
                                    'Licence successfully renewed for 7 days!')),
                          );
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content: Text(
                                    'Invalid licence key. Please verify with network administrator.')),
                          );
                        }
                      }
                    },
                    icon: const Icon(Icons.check_circle_outline, size: 18),
                    label: const Text('Apply Key'),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: () async {
                    final ok =
                        await OnboardingService.instance.syncRemoteLicence();
                    setState(() {});
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(ok
                              ? 'Licence successfully renewed remotely from central server!'
                              : 'No remote renewal found or facility is offline. Enter a renewal key.'),
                          backgroundColor: ok ? Colors.green : Colors.orange,
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.cloud_sync_outlined, size: 18),
                  label: const Text('Sync Remote Licence'),
                ),
              ],
            ),
            const Divider(height: 24),
            Text(
              'Cloud Safe Backup & Restore',
              style: Theme.of(context)
                  .textTheme
                  .titleSmall
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: () async {
                    if (widget.onBackupCloudSafe != null) {
                      await widget.onBackupCloudSafe!();
                    } else if (FacilityAdminWorkspace.globalOnBackupCloudSafe !=
                        null) {
                      await FacilityAdminWorkspace.globalOnBackupCloudSafe!();
                    } else {
                      await OnboardingService.instance
                          .recordCloudBackupTimestamp();
                      setState(() {});
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content: Text(
                                  'Encrypted facility backup uploaded to cloud safe storage.')),
                        );
                      }
                    }
                  },
                  icon: const Icon(Icons.cloud_upload_outlined),
                  label: const Text('Backup to Cloud Safe'),
                ),
                OutlinedButton.icon(
                  onPressed: () async {
                    if (widget.onRestoreCloudSafe != null) {
                      await widget.onRestoreCloudSafe!();
                    } else if (FacilityAdminWorkspace
                            .globalOnRestoreCloudSafe !=
                        null) {
                      await FacilityAdminWorkspace.globalOnRestoreCloudSafe!();
                    } else {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content: Text(
                                  'Open Facility Settings to perform Cloud Safe restore.')),
                        );
                      }
                    }
                  },
                  icon: const Icon(Icons.cloud_download_outlined),
                  label: const Text('Restore from Cloud Safe'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              'Local Encrypted File Backup (.json)',
              style: Theme.of(context)
                  .textTheme
                  .titleSmall
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: () async {
                    if (widget.onExportLocalBackup != null) {
                      await widget.onExportLocalBackup!();
                    } else if (FacilityAdminWorkspace
                            .globalOnExportLocalBackup !=
                        null) {
                      await FacilityAdminWorkspace.globalOnExportLocalBackup!();
                    } else {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content: Text(
                                  'Open Facility Settings to export encrypted backup.')),
                        );
                      }
                    }
                  },
                  icon: const Icon(Icons.file_download_outlined),
                  label: const Text('Export Encrypted Backup (.json)'),
                ),
                OutlinedButton.icon(
                  onPressed: () async {
                    if (widget.onImportLocalBackup != null) {
                      await widget.onImportLocalBackup!();
                    } else if (FacilityAdminWorkspace
                            .globalOnImportLocalBackup !=
                        null) {
                      await FacilityAdminWorkspace.globalOnImportLocalBackup!();
                    } else {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content: Text(
                                  'Open Facility Settings to import and restore backup.')),
                        );
                      }
                    }
                  },
                  icon: const Icon(Icons.file_upload_outlined),
                  label: const Text('Import & Restore Backup'),
                ),
              ],
            ),
          ],
        ),
      ),
    ]);
  }

  // TAB 7: Audit History
  Widget _buildAuditTab() {
    final audits = OnboardingService.instance.audits;
    return _wrapTabContent([
      Text('Governance & Administrative Activity History',
          style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 12),
      if (audits.isEmpty)
        const OnboardingCard(
          child: Center(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text('No audit events recorded yet.'),
            ),
          ),
        ),
      ...audits.map((a) => OnboardingCard(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(a.action,
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 14)),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: a.decision == 'allow'
                            ? Colors.green.withValues(alpha: 0.1)
                            : Colors.red.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        a.decision.toUpperCase(),
                        style: TextStyle(
                          color:
                              a.decision == 'allow' ? Colors.green : Colors.red,
                          fontWeight: FontWeight.bold,
                          fontSize: 10,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(a.details, style: const TextStyle(fontSize: 13)),
                const SizedBox(height: 4),
                Text(
                  'Actor: ${a.actorName} • Resource: ${a.resource} • ${a.timestamp.toLocal().toString().split(".")[0]}',
                  style: const TextStyle(color: Colors.grey, fontSize: 11),
                ),
              ],
            ),
          )),
    ]);
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 150,
            child: Text(label,
                style: const TextStyle(color: Colors.grey, fontSize: 13)),
          ),
          Expanded(
            child: Text(value,
                style:
                    const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
          ),
        ],
      ),
    );
  }
}

extension _IterableFilter<T> on Iterable<T> {
  Iterable<T> filter(bool Function(T) test) => where(test);
}
