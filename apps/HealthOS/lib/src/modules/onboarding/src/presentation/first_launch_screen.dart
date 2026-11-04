import 'package:flutter/material.dart';

/// The entry screen is displayed ONLY on a device that has no enrolled local
/// worker. Returning devices go straight to username + offline PIN.
///
/// Both choices are local/offline. An existing facility's staff must import
/// their administrator-issued access package rather than create a new clinic.
class FirstLaunchScreen extends StatelessWidget {
  const FirstLaunchScreen({
    super.key,
    required this.onSetupNewFacility,
    required this.onImportStaffAccess,
  });

  final VoidCallback onSetupNewFacility;
  final VoidCallback onImportStaffAccess;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final primary = scheme.primary;
    final border = scheme.outlineVariant;
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: primary,
        foregroundColor: scheme.onPrimary,
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.local_hospital_outlined),
            SizedBox(width: 10),
            Text('HealthOS'),
          ],
        ),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(Icons.local_hospital_outlined, size: 60, color: primary),
                  const SizedBox(height: 16),
                  Text(
                    'Set up this device',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Choose how this device will join HealthOS. '
                    'You do not need an internet connection.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 30),
                  _OptionCard(
                    key: const Key('first_launch_setup_facility_button'),
                    icon: Icons.add_home_work_outlined,
                    title: 'Set up a facility',
                    subtitle: 'Administrator: create your local account, '
                        'register the facility and prepare staff access.',
                    onTap: onSetupNewFacility,
                    primary: primary,
                    border: border,
                  ),
                  const SizedBox(height: 14),
                  _OptionCard(
                    key: const Key('first_launch_import_staff_button'),
                    icon: Icons.file_download_outlined,
                    title: 'Import staff access file',
                    subtitle: 'Staff: use the encrypted access file issued '
                        'by your facility administrator for this device.',
                    onTap: onImportStaffAccess,
                    primary: primary,
                    border: border,
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Once this device is registered, future access uses '
                    'your username and local PIN.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _OptionCard extends StatelessWidget {
  const _OptionCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    required this.primary,
    required this.border,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Color primary;
  final Color border;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 19, horizontal: 18),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: primary.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: primary, size: 27),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text(subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant)),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: theme.colorScheme.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}
