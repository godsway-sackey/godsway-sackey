import 'package:flutter/material.dart';
import '../../../shared/widgets/responsive_scaffold.dart';
import '../../../core/security/clinical_licence_access.dart';

class ServicesHubScreen extends StatefulWidget {
  final ValueChanged<HealthCentreWorkspace> onNavigate;

  const ServicesHubScreen({super.key, required this.onNavigate});

  @override
  State<ServicesHubScreen> createState() => _ServicesHubScreenState();
}

class _ServicesHubScreenState extends State<ServicesHubScreen> {
  final List<
      ({
        IconData icon,
        String title,
        HealthCentreWorkspace workspace,
        String groupId,
        Color color,
        String summary,
      })> _services = [
    (
      icon: Icons.medical_services_outlined,
      title: 'OPD',
      workspace: HealthCentreWorkspace.opd,
      groupId: 'healthos_opd',
      color: const Color(0xFF0284C7),
      summary: 'Triage, vital signs, clinical consultation & ICD-10 diagnosis',
    ),
    (
      icon: Icons.biotech_outlined,
      title: 'Diagnostics',
      workspace: HealthCentreWorkspace.diagnostics,
      groupId: 'healthos_opd',
      color: const Color(0xFF0284C7),
      summary: 'Lab orders, point-of-care diagnostics & specimen tracking',
    ),
    (
      icon: Icons.pregnant_woman,
      title: 'Maternal Care',
      workspace: HealthCentreWorkspace.maternal,
      groupId: 'healthos_maternal',
      color: const Color(0xFFE11D48),
      summary: 'Antenatal care (ANC Blocks A–C), delivery, labour & PNC',
    ),
    (
      icon: Icons.child_care,
      title: 'Child Health and Immunisation',
      workspace: HealthCentreWorkspace.childHealth,
      groupId: 'healthos_child',
      color: const Color(0xFFD97706),
      summary: 'Child Welfare Clinic (CWC), EPI vaccines & WHO growth charts',
    ),
    (
      icon: Icons.favorite_border,
      title: 'Family Planning',
      workspace: HealthCentreWorkspace.familyPlanning,
      groupId: 'healthos_maternal',
      color: const Color(0xFFDB2777),
      summary: 'FP counseling, methods, commodity tracking & returns',
    ),
    (
      icon: Icons.health_and_safety_outlined,
      title: 'TB',
      workspace: HealthCentreWorkspace.screening,
      groupId: 'healthos_tb',
      color: const Color(0xFFEA580C),
      summary: 'Presumptive screening, sputum lab tracking & DOTS treatment',
    ),
    (
      icon: Icons.bloodtype_outlined,
      title: 'HIV',
      workspace: HealthCentreWorkspace.hts,
      groupId: 'healthos_hiv',
      color: const Color(0xFF7C3AED),
      summary: 'HIV Testing Services (HTS), PrEP/PEP & ART cohort linkage',
    ),
    (
      icon: Icons.home_outlined,
      title: 'Community Health',
      workspace: HealthCentreWorkspace.homeVisits,
      groupId: 'healthos_core_free',
      color: const Color(0xFF16A34A),
      summary: 'CHPS zone household visits, health promotion & outreach',
    ),
    (
      icon: Icons.campaign_outlined,
      title: 'Health Promotion',
      workspace: HealthCentreWorkspace.healthPromotion,
      groupId: 'healthos_health_promotion',
      color: const Color(0xFF059669),
      summary: 'GHS community health promotion topics & monthly returns',
    ),
    (
      icon: Icons.inventory_2_outlined,
      title: 'Medicines and Stores',
      workspace: HealthCentreWorkspace.stores,
      groupId: 'healthos_opd',
      color: const Color(0xFF4F46E5),
      summary: 'Essential commodities, stock inventory & pharmacy dispensing',
    ),
    (
      icon: Icons.swap_horiz_outlined,
      title: 'Referrals',
      workspace: HealthCentreWorkspace.referrals,
      groupId: 'healthos_core_free',
      color: const Color(0xFF0D9488),
      summary: 'Inbound and outbound patient referral coordination (Core Free)',
    ),
    (
      icon: Icons.event_available_outlined,
      title: 'Appointments',
      workspace: HealthCentreWorkspace.appointments,
      groupId: 'healthos_core_free',
      color: const Color(0xFF2563EB),
      summary: 'Daily triage queue, scheduling & calendar management (Core Free)',
    ),
    (
      icon: Icons.receipt_long_outlined,
      title: 'NHIS Claims',
      workspace: HealthCentreWorkspace.nhis,
      groupId: 'healthos_nhis',
      color: const Color(0xFF4338CA),
      summary: 'Eligibility checking, G-DRG tariffs & XML/CSV claim bundles',
    ),
    (
      icon: Icons.account_balance_wallet_outlined,
      title: 'Finance',
      workspace: HealthCentreWorkspace.finance,
      groupId: 'healthos_core_free',
      color: const Color(0xFF047857),
      summary: 'Shift cash tally, fee schedules & receipts',
    ),
    (
      icon: Icons.menu_book_outlined,
      title: 'Standard Registers',
      workspace: HealthCentreWorkspace.reports,
      groupId: 'healthos_core_free',
      color: const Color(0xFF0F172A),
      summary: 'Statutory registers (included FREE with each active group)',
    ),
    (
      icon: Icons.assessment_outlined,
      title: 'Monthly Reports',
      workspace: HealthCentreWorkspace.monthlyReports,
      groupId: 'healthos_core_free',
      color: const Color(0xFF1E293B),
      summary: 'DHIMS2 returns & statements (included FREE with each group)',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final policy = ClinicalLicenceAccess.instance;
    final visibleServices = _services
        .where((item) => policy.isGroupActive(item.groupId))
        .toList();

    return ResponsiveScaffold(
      title: 'Clinical Hub',
      activeWorkspace: HealthCentreWorkspace.services,
      onWorkspaceSelected: widget.onNavigate,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isDesktop = constraints.maxWidth >= 840;

          return ListView(
            key: const ValueKey('hc_services_list'),
            padding: const EdgeInsets.all(20),
            children: [
              // Header Banner
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF1E293B), Color(0xFF0F172A)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.local_hospital_rounded, color: Colors.white, size: 32),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Clinical Services & Modular Licensing',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Free Core Suite (Patient Registry, Referrals, Appointments & Settings) is permanently active. '
                            'Activate additional clinical groups with 16-digit codes from GS Console.',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.8),
                              fontSize: 13,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 4,
                children: [
                  Text(
                    'Clinical and operational workspaces',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                  Text(
                    '${visibleServices.length} workspaces available',
                    style: TextStyle(color: theme.hintColor, fontSize: 13),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Responsive Grid on Desktop/Laptop vs List on Mobile
              if (isDesktop)
                LayoutBuilder(
                  builder: (context, constraints) {
                    final crossAxisCount =
                        (constraints.maxWidth / 300).floor().clamp(1, 3);
                    final rows = <Widget>[];
                    for (int i = 0; i < visibleServices.length; i += crossAxisCount) {
                      final chunk =
                          visibleServices.skip(i).take(crossAxisCount).toList();
                      rows.add(
                        Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              for (int j = 0; j < crossAxisCount; j++)
                                Expanded(
                                  child: j < chunk.length
                                      ? Padding(
                                          padding: EdgeInsets.only(
                                            right:
                                                j < crossAxisCount - 1 ? 14 : 0,
                                          ),
                                          child: _buildServiceCard(
                                              chunk[j], policy, theme),
                                        )
                                      : const SizedBox.shrink(),
                                ),
                            ],
                          ),
                        ),
                      );
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: rows,
                    );
                  },
                )
              else
                ...visibleServices.map((item) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _buildServiceCard(item, policy, theme),
                  );
                }),
            ],
          );
        },
      ),
    );
  }

  Widget _buildServiceCard(
    ({
      Color color,
      String groupId,
      IconData icon,
      String summary,
      String title,
      HealthCentreWorkspace workspace,
    }) item,
    ClinicalLicenceAccess policy,
    ThemeData theme,
  ) {
    final bool isActive = policy.isGroupActive(item.groupId);

    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isActive ? Colors.grey.shade200 : Colors.amber.shade200,
          width: 1,
        ),
      ),
      child: InkWell(
        key: ValueKey('hc_service_${item.workspace.name}'),
        borderRadius: BorderRadius.circular(12),
        onTap: () => widget.onNavigate(item.workspace),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: item.color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(item.icon, color: item.color, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            item.title,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: isActive
                                ? const Color(0xFFECFDF5)
                                : const Color(0xFFFEF3C7),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: isActive
                                  ? const Color(0xFFA7F3D0)
                                  : const Color(0xFFFDE68A),
                            ),
                          ),
                          child: Text(
                            isActive ? (item.groupId == 'healthos_core_free' ? 'FREE' : 'ACTIVE') : 'INCLUDED',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: isActive
                                  ? const Color(0xFF065F46)
                                  : const Color(0xFF0D9488),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      item.summary,
                      style: TextStyle(
                        fontSize: 12,
                        color: theme.hintColor,
                        height: 1.3,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(
                          isActive ? Icons.check_circle_outline : Icons.lock_outline_rounded,
                          size: 13,
                          color: isActive ? Colors.teal : Colors.amber.shade800,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            isActive ? 'Standard Register & Reports Included' : 'Enter 16-digit code to unlock',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: isActive ? Colors.teal : Colors.amber.shade900,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
