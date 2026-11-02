import 'package:flutter/material.dart';

/// HealthOS First Launch Screen
///
/// Displayed on first startup before a device is enrolled or a facility is configured.
/// Enrolled devices bypass this screen and navigate directly to facility sign-in.
class FirstLaunchScreen extends StatelessWidget {
  final VoidCallback onSignIn;
  final VoidCallback onJoinFacility;
  final VoidCallback onSetupNewFacility;

  const FirstLaunchScreen({
    super.key,
    required this.onSignIn,
    required this.onJoinFacility,
    required this.onSetupNewFacility,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final backgroundColor =
        isDark ? const Color(0xFF0F1115) : const Color(0xFFF7F9FC);
    final cardColor = isDark ? const Color(0xFF16191E) : Colors.white;
    final borderColor = isDark
        ? Colors.white.withValues(alpha: 0.10)
        : Colors.black.withValues(alpha: 0.08);

    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // App Brand Icon
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.06)
                          : theme.colorScheme.primary.withValues(alpha: 0.08),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Icon(
                        Icons.monitor_heart_outlined,
                        size: 32,
                        color:
                            isDark ? Colors.white : theme.colorScheme.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Brand Title & Subtitle
                  Text(
                    'HealthOS',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: isDark ? Colors.white : const Color(0xFF1E293B),
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Facility health information system',
                    style: TextStyle(
                      fontSize: 14,
                      color: isDark ? Colors.white60 : const Color(0xFF64748B),
                    ),
                  ),
                  const SizedBox(height: 32),

                  // Three First-Launch Options Container
                  Container(
                    decoration: BoxDecoration(
                      color: cardColor,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: borderColor),
                    ),
                    child: Column(
                      children: [
                        _buildOptionTile(
                          key: const Key('first_launch_sign_in_button'),
                          context: context,
                          icon: Icons.login_outlined,
                          title: 'Sign in',
                          subtitle: 'For staff already registered at a facility',
                          isDark: isDark,
                          onTap: onSignIn,
                        ),
                        Divider(height: 1, thickness: 1, color: borderColor),
                        _buildOptionTile(
                          key: const Key('first_launch_join_facility_button'),
                          context: context,
                          icon: Icons.qr_code_scanner_outlined,
                          title: 'Join a Facility',
                          subtitle:
                              'Open an invitation link or enter a one-time token',
                          isDark: isDark,
                          onTap: onJoinFacility,
                        ),
                        Divider(height: 1, thickness: 1, color: borderColor),
                        _buildOptionTile(
                          key: const Key('first_launch_setup_facility_button'),
                          context: context,
                          icon: Icons.domain_outlined,
                          title: 'Set Up a New Facility',
                          subtitle:
                              'For first-time authorised facility administrators',
                          isDark: isDark,
                          onTap: onSetupNewFacility,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Architectural Explanatory Footer
                  Text(
                    'Access requires a verified identity or authorised facility invitation. Enrolled devices can use local offline sign-in.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark ? Colors.white38 : const Color(0xFF94A3B8),
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOptionTile({
    required Key key,
    required BuildContext context,
    required IconData icon,
    required String title,
    required String subtitle,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: key,
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          child: Row(
            children: [
              Icon(
                icon,
                size: 22,
                color: isDark ? Colors.white70 : const Color(0xFF475569),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: isDark ? Colors.white : const Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12.5,
                        color:
                            isDark ? Colors.white54 : const Color(0xFF64748B),
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.chevron_right,
                size: 18,
                color: isDark ? Colors.white30 : const Color(0xFF94A3B8),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
