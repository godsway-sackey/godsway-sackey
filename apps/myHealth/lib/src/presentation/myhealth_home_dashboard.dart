import 'package:flutter/material.dart';

import '../models/health_record.dart';
import '../models/patient_profile.dart';
import '../services/myhealth_service.dart';
import '../theme/gs_brand.dart';
import '../theme/gs_spacing.dart';
import '../theme/theme_controller.dart';

/// Home Dashboard matching the simplified, mobile-first design.
///
/// Features:
/// - Top header with myHealth brand, tagline, and profile avatar button.
/// - Dynamic time-of-day greeting personalized with patient name (e.g. "Good morning, Akua").
/// - 2x2 Quick Cards grid: My Records, My Family, My Facilities, My NHIS.
/// - Wide card: My Health Tracking with "Optional" badge.
/// - Dynamic Recent Activity & Notifications (backed by real records, strictly zero hardcoded demo data).
class MyHealthHomeDashboard extends StatefulWidget {
  final MyHealthService service;
  final VoidCallback onOpenRecords;
  final VoidCallback onOpenFamily;
  final VoidCallback onOpenFacilities;
  final VoidCallback onOpenNhis;
  final VoidCallback onOpenTracking;
  final VoidCallback onOpenProfile;
  final VoidCallback? onOpenShare;

  const MyHealthHomeDashboard({
    super.key,
    required this.service,
    required this.onOpenRecords,
    required this.onOpenFamily,
    required this.onOpenFacilities,
    required this.onOpenNhis,
    required this.onOpenTracking,
    required this.onOpenProfile,
    this.onOpenShare,
  });

  @override
  State<MyHealthHomeDashboard> createState() => _MyHealthHomeDashboardState();
}

class _MyHealthHomeDashboardState extends State<MyHealthHomeDashboard> {
  PatientProfile? _profile;
  List<HealthRecord> _recentRecords = [];

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  @override
  void didUpdateWidget(covariant MyHealthHomeDashboard oldWidget) {
    super.didUpdateWidget(oldWidget);
    _refresh();
  }

  void _refresh() {
    if (!mounted) return;
    setState(() {
      _profile = widget.service.getMasterPatientProfile();
      _recentRecords = widget.service.getRecords();
    });
  }

  String _getTimeGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  String _getDisplayName() {
    if (widget.service.isManagingDependant) {
      final active = widget.service.getActiveDependant();
      if (active != null) {
        final given = active.givenName.trim();
        if (given.isNotEmpty) return given;
        final first = active.fullName.trim().split(' ').firstWhere(
          (s) => s.isNotEmpty,
          orElse: () => '',
        );
        if (first.isNotEmpty) return first;
      }
    }
    final profile = widget.service.getMasterPatientProfile() ?? _profile;
    if (profile == null) return '';
    final given = profile.givenName.trim();
    if (given.isNotEmpty) return given;
    final first = profile.fullName.trim().split(' ').firstWhere(
      (s) => s.isNotEmpty,
      orElse: () => '',
    );
    return first;
  }

  String _getHeadline() {
    final timeGreeting = _getTimeGreeting();
    final name = _getDisplayName();
    if (name.isNotEmpty) {
      return '$timeGreeting, $name';
    }
    return timeGreeting;
  }

  Widget _buildAvatarChild(GSBrandExtension brand) {
    final name = _getDisplayName();
    if (name.isNotEmpty) {
      return Text(
        name[0].toUpperCase(),
        style: TextStyle(
          color: brand.accent,
          fontSize: 14,
          fontWeight: FontWeight.bold,
        ),
      );
    }
    return Icon(
      Icons.person_outline,
      color: brand.accent,
      size: 18,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brand = context.gsBrand;
    final headline = _getHeadline();
    final isManagingDependant = widget.service.isManagingDependant;
    final activeDependant = widget.service.getActiveDependant();

    return RefreshIndicator(
      onRefresh: () async => _refresh(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          GSSpacing.phonePagePadding,
          GSSpacing.sm,
          GSSpacing.phonePagePadding,
          GSSpacing.huge,
        ),
        children: [
          // 1. Top Header Bar (Logo, Tagline, Profile Avatar)
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: brand.accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.monitor_heart_outlined,
                  color: brand.accent,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'myHealth',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        fontSize: 18,
                        color: brand.text,
                        letterSpacing: -0.3,
                      ),
                    ),
                    Text(
                      'Your health records, within reach',
                      style: TextStyle(
                        fontSize: 12,
                        color: brand.muted,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Toggle Theme Palette',
                icon: Icon(
                  ThemeController.instance.isGodsway
                      ? Icons.palette_outlined
                      : Icons.palette,
                  color: brand.primary,
                ),
                onPressed: () => ThemeController.instance.togglePalette(),
              ),
              const SizedBox(width: 4),
              IconButton(
                icon: CircleAvatar(
                  radius: 17,
                  backgroundColor: brand.accent.withValues(alpha: 0.15),
                  child: _buildAvatarChild(brand),
                ),
                tooltip: 'Profile & Settings',
                onPressed: widget.onOpenProfile,
              ),
            ],
          ),

          // Active Dependant Notice (if managing for family member)
          if (isManagingDependant && activeDependant != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.teal.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.teal.withValues(alpha: 0.25)),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      const Icon(Icons.people_outline, color: Colors.teal, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Managing records for: ${activeDependant.fullName} (${activeDependant.relationship})',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: Colors.teal,
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: () {
                          widget.service.setActiveSubject(null);
                          _refresh();
                        },
                        child: const Text(
                          'Switch to Self',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            decoration: TextDecoration.underline,
                            color: Colors.teal,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.teal,
                            side: BorderSide(color: Colors.teal.withValues(alpha: 0.4)),
                            padding: const EdgeInsets.symmetric(vertical: 8),
                          ),
                          icon: const Icon(Icons.link, size: 16),
                          label: const Text('Link Facility', style: TextStyle(fontSize: 12)),
                          onPressed: widget.onOpenFacilities,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.teal,
                            side: BorderSide(color: Colors.teal.withValues(alpha: 0.4)),
                            padding: const EdgeInsets.symmetric(vertical: 8),
                          ),
                          icon: const Icon(Icons.qr_code_2_rounded, size: 16),
                          label: const Text('Share Records', style: TextStyle(fontSize: 12)),
                          onPressed: widget.onOpenShare,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 24),

          // 2. Greeting Section
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                headline,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  fontSize: 24,
                  letterSpacing: -0.5,
                  color: brand.text,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Keep your health information together and share it when you need care.',
                style: TextStyle(
                  fontSize: 14,
                  color: brand.muted,
                  height: 1.4,
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),

          // 3. 2x2 Grid of Quick Cards
          Row(
            children: [
              Expanded(
                child: _buildQuickCard(
                  brand: brand,
                  icon: Icons.folder_outlined,
                  title: isManagingDependant && activeDependant != null
                      ? '${activeDependant.givenName}\'s Records'
                      : 'My Records',
                  subtitle: 'View health history',
                  onTap: widget.onOpenRecords,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: isManagingDependant
                    ? _buildQuickCard(
                        brand: brand,
                        icon: Icons.qr_code_2_rounded,
                        title: 'Share Records',
                        subtitle: 'Receive & share',
                        onTap: widget.onOpenShare ?? () {},
                      )
                    : _buildQuickCard(
                        brand: brand,
                        icon: Icons.people_outline,
                        title: 'My Family',
                        subtitle: 'Manage loved ones',
                        onTap: widget.onOpenFamily,
                      ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildQuickCard(
                  brand: brand,
                  icon: Icons.local_hospital_outlined,
                  title: isManagingDependant ? 'Link Facility' : 'My Facilities',
                  subtitle: 'Connect & share',
                  onTap: widget.onOpenFacilities,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildQuickCard(
                  brand: brand,
                  icon: Icons.shield_outlined,
                  title: isManagingDependant && activeDependant != null
                      ? '${activeDependant.givenName}\'s NHIS'
                      : 'My NHIS',
                  subtitle: 'Membership details',
                  onTap: widget.onOpenNhis,
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // 4. Wide Card: My Health Tracking (Optional)
          _buildTrackingWideCard(brand),

          const SizedBox(height: 28),

          // 5. Recent Records & Notifications
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Recent Health Records',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  fontSize: 17,
                  letterSpacing: -0.2,
                ),
              ),
              if (_recentRecords.isNotEmpty)
                TextButton(
                  onPressed: widget.onOpenRecords,
                  child: const Text('View All'),
                ),
            ],
          ),
          const SizedBox(height: 12),

          if (_recentRecords.isEmpty)
            Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Icon(
                      Icons.shield_outlined,
                      size: 42,
                      color: brand.muted,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'No health records yet',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Your received clinical visits, prescriptions, and test results will appear here once connected with a facility.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: brand.muted, fontSize: 13, height: 1.4),
                    ),
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.qr_code_scanner, size: 18),
                      label: const Text('Connect a Facility'),
                      onPressed: widget.onOpenFacilities,
                    ),
                  ],
                ),
              ),
            )
          else
            ..._recentRecords.take(4).map((record) {
              final date = record.date.toLocal();
              final dateStr = '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

              IconData icon = Icons.assignment_outlined;
              Color iconColor = brand.accent;
              if (record.type == HealthRecordType.prescription) {
                icon = Icons.medication_outlined;
                iconColor = Colors.teal;
              } else if (record.type == HealthRecordType.labResult) {
                icon = Icons.science_outlined;
                iconColor = Colors.indigo;
              } else if (record.type == HealthRecordType.maternalCare) {
                icon = Icons.child_care_outlined;
                iconColor = Colors.pink;
              }

              return Card(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  onTap: widget.onOpenRecords,
                  leading: CircleAvatar(
                    backgroundColor: iconColor.withValues(alpha: 0.12),
                    child: Icon(icon, color: iconColor, size: 20),
                  ),
                  title: Text(
                    record.title,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                  ),
                  subtitle: Text(
                    '${record.provenance.sourceFacilityId} • $dateStr',
                    style: TextStyle(color: brand.muted, fontSize: 12),
                  ),
                  trailing: const Icon(Icons.chevron_right, size: 18, color: Colors.grey),
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildQuickCard({
    required GSBrandExtension brand,
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 0,
      color: brand.cardSolid,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: brand.border.withValues(alpha: 0.8),
          width: 1.2,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 26, color: brand.text),
              const SizedBox(height: 14),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.2,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 12,
                  color: brand.muted,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTrackingWideCard(GSBrandExtension brand) {
    return Card(
      elevation: 0,
      color: brand.cardSolid,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: brand.border.withValues(alpha: 0.8),
          width: 1.2,
        ),
      ),
      child: InkWell(
        onTap: widget.onOpenTracking,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(Icons.monitor_heart_outlined, size: 22, color: brand.text),
                      const SizedBox(width: 8),
                      const Text(
                        'My Health Tracking',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: brand.muted.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'Optional',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: brand.muted,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Track only the health information you choose, such as blood pressure, weight or blood sugar.',
                style: TextStyle(
                  fontSize: 13,
                  color: brand.muted,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
