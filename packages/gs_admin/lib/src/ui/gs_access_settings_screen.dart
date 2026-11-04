import 'package:flutter/material.dart';
import 'package:gs_ui/gs_ui.dart';

/// Common, storage-agnostic local-access Settings shell.
///
/// The app owns the authenticated identity, encrypted storage and permission
/// checks. In particular, this widget must never create a parallel GsAuthService
/// for an app that already has an authoritative staff repository.
class GsAccessSettingsScreen extends StatelessWidget {
  const GsAccessSettingsScreen({
    super.key,
    required this.appName,
    required this.displayName,
    required this.roleName,
    required this.onOpenProfile,
    required this.onSignOut,
    this.onOpenUserManagement,
    this.userCount,
    this.onOpenFacilitySettings,
    this.onOpenDataTools,
    this.onOpenTraining,
    this.primaryColor,
  });

  final String appName;
  final String displayName;
  final String roleName;
  final VoidCallback onOpenProfile;
  final VoidCallback? onOpenUserManagement;
  final int? userCount;
  final VoidCallback onSignOut;
  final VoidCallback? onOpenFacilitySettings;
  final VoidCallback? onOpenDataTools;
  final VoidCallback? onOpenTraining;
  final Color? primaryColor;

  @override
  Widget build(BuildContext context) {
    final color = primaryColor ?? Theme.of(context).colorScheme.primary;
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                GsPanel(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 25,
                        backgroundColor: color.withValues(alpha: 0.12),
                        child: Icon(Icons.person_outline, color: color),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(displayName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w700)),
                            const SizedBox(height: 4),
                            Text(roleName,
                              style: Theme.of(context).textTheme.bodySmall),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        key: const Key('gs_access_profile_action'),
                        tooltip: 'Profile',
                        icon: Icon(Icons.edit_outlined, color: color),
                        onPressed: onOpenProfile,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                const GsSectionTitle('Access Control & Staff'),
                GsPanel(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      ListTile(
                        key: const Key('gs_access_profile_tile'),
                        leading: Icon(Icons.account_circle_outlined, color: color),
                        title: const Text('Profile Manager'),
                        subtitle: const Text('Update your name and local PIN'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: onOpenProfile,
                      ),
                      if (onOpenUserManagement != null) ...[
                        const Divider(height: 1),
                        ListTile(
                          key: const Key('gs_access_users_tile'),
                          leading: Icon(Icons.group_outlined, color: color),
                          title: const Text('User Management'),
                          subtitle: Text(userCount == null
                              ? 'Manage authorised local accounts'
                              : '$userCount local accounts'),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: onOpenUserManagement,
                        ),
                      ],
                    ],
                  ),
                ),
                if (onOpenFacilitySettings != null ||
                    onOpenDataTools != null || onOpenTraining != null) ...[
                  const SizedBox(height: 22),
                  const GsSectionTitle('Facility & Data'),
                  GsPanel(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        if (onOpenFacilitySettings != null)
                          ListTile(
                            key: const Key('gs_access_facility_settings'),
                            leading: Icon(Icons.local_hospital_outlined,
                                color: color),
                            title: const Text('Facility Settings'),
                            subtitle: const Text(
                                'Clinical configuration, targets, tariffs and stock'),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: onOpenFacilitySettings,
                          ),
                        if (onOpenDataTools != null) ...[
                          if (onOpenFacilitySettings != null)
                            const Divider(height: 1),
                          ListTile(
                            key: const Key('gs_access_data_tools'),
                            leading: Icon(Icons.security_outlined,
                                color: color),
                            title: const Text('Data Management'),
                            subtitle: const Text(
                                'Encrypted backups, restore and data exchange'),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: onOpenDataTools,
                          ),
                        ],
                        if (onOpenTraining != null) ...[
                          if (onOpenDataTools != null ||
                              onOpenFacilitySettings != null)
                            const Divider(height: 1),
                          ListTile(
                            key: const Key('gs_access_training'),
                            leading: Icon(Icons.model_training_outlined,
                                color: color),
                            title: const Text('Training & Evaluation'),
                            subtitle: const Text(
                                'Manage separately labelled synthetic data'),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: onOpenTraining,
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 22),
                OutlinedButton.icon(
                  key: const Key('gs_access_sign_out'),
                  onPressed: onSignOut,
                  icon: const Icon(Icons.logout_outlined),
                  label: const Text('Sign out'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
