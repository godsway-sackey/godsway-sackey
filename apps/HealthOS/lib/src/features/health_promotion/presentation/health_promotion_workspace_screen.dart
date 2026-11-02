import 'package:flutter/material.dart';
import 'package:gs_healthos_health_promotion/gs_healthos_health_promotion.dart';
import 'package:gs_healthos_onboarding/gs_healthos_onboarding.dart';

import '../../../theme/gs_brand.dart';
import '../../../theme/gs_spacing.dart';
import '../../../core/data/health_centre_local_store.dart';
import '../../../core/domain/report_draft.dart';
import '../../../shared/widgets/responsive_scaffold.dart';
import '../../registers_reports/presentation/reports_workspace_screen.dart';

/// Dedicated Health Promotion Workspace for Health Centre.
/// Features a clear dashboard (metrics + recent activities) with direct actions
/// to the full-page service form, register, and monthly statutory report.
class HealthPromotionWorkspaceScreen extends StatefulWidget {
  final ValueChanged<HealthCentreWorkspace> onNavigate;

  const HealthPromotionWorkspaceScreen({super.key, required this.onNavigate});

  @override
  State<HealthPromotionWorkspaceScreen> createState() =>
      _HealthPromotionWorkspaceScreenState();
}

class _HealthPromotionWorkspaceScreenState
    extends State<HealthPromotionWorkspaceScreen> {
  final HealthPromotionStore _store = HealthPromotionStore.instance;
  late String _currentMonth;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _currentMonth = '${now.year}-${now.month.toString().padLeft(2, '0')}';
    _initStore();
  }

  Future<void> _initStore() async {
    await _store.initialize();
    if (mounted) {
      setState(() => _loading = false);
    }
  }

  void _openSessionForm() {
    final fac = OnboardingService.instance.facility;
    final worker = HealthCentreLocalStore.instance.currentFacility;
    Navigator.of(context)
        .push(
          MaterialPageRoute(
            builder: (_) => HealthPromotionSessionFormScreen(
              store: _store,
              facilityId: fac?.id ?? 'fac_hc_01',
              workerId: worker?.name ?? 'w_hc_1',
              initialCommunity: fac?.subdistrict ?? 'Kpassa',
            ),
          ),
        )
        .then((_) => setState(() {}));
  }

  void _openRegister() {
    final fac = OnboardingService.instance.facility;
    Navigator.of(context)
        .push(
          MaterialPageRoute(
            builder: (_) => ListenableBuilder(
              listenable: _store,
              builder: (context, _) {
                final sessions = _store.getSessions(month: _currentMonth);
                return Scaffold(
                  appBar: AppBar(
                    title: const Text('Health Promotion Register'),
                    leading: const BackButton(),
                    actions: [
                      IconButton(
                        icon: const Icon(Icons.add_circle_outline),
                        tooltip: 'Record Session',
                        onPressed: _openSessionForm,
                      ),
                    ],
                  ),
                  body: HealthPromotionRegisterView(
                    sessions: sessions,
                    facilitySnapshot: {
                      'facilityName': fac?.name ?? 'Kpassa Health Centre',
                      'subdistrict': fac?.subdistrict ?? 'Kpassa',
                      'district': fac?.district ?? 'Nkwanta North',
                      'region': fac?.region ?? 'Oti Region',
                    },
                    reportingMonth: _currentMonth,
                    onRecordNewSession: _openSessionForm,
                  ),
                );
              },
            ),
          ),
        )
        .then((_) => setState(() {}));
  }

  void _openMonthlyReport() {
    final worker = HealthCentreLocalStore.instance.activeWorker;
    final draft = ReportDraft(
      id: 'draft-hp-$_currentMonth',
      title: 'Monthly Health Promotion Activities Return',
      formCode: 'GHS-HP-M01',
      period: _currentMonth,
      generatedAt: DateTime.now(),
      generatedByWorkerId: worker?.id ?? 'w-hp-1',
      fields: const [],
    );
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => StandardReportViewerScreen(
          title: 'Monthly Health Promotion Activities Return',
          draft: draft,
          onBack: () => Navigator.of(context).pop(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final brand = Theme.of(context).extension<GSBrandExtension>() ??
        GSBrandExtension.godsway;

    return ResponsiveScaffold(
      title: 'Health Promotion',
      activeWorkspace: HealthCentreWorkspace.healthPromotion,
      onWorkspaceSelected: widget.onNavigate,
      showBack: true,
      onBack: () => widget.onNavigate(HealthCentreWorkspace.services),
      actions: [
        IconButton(
          icon: const Icon(Icons.refresh),
          tooltip: 'Refresh',
          onPressed: () => setState(() {}),
        ),
      ],
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListenableBuilder(
              listenable: _store,
              builder: (context, _) {
                final sessions = _store.getSessions(month: _currentMonth);
                final totalPeople = sessions.fold<int>(
                  0,
                  (sum, s) => sum + s.attendance.totalParticipants,
                );
                final totalMale = sessions.fold<int>(
                  0,
                  (sum, s) => sum + s.attendance.effectiveMaleTotal,
                );
                final totalFemale = sessions.fold<int>(
                  0,
                  (sum, s) => sum + s.attendance.effectiveFemaleTotal,
                );

                return ListView(
                  padding: const EdgeInsets.all(GSSpacing.md),
                  children: [
                    // Header Card
                    Container(
                      padding: const EdgeInsets.all(GSSpacing.md),
                      decoration: BoxDecoration(
                        color: brand.cardSolid,
                        borderRadius: BorderRadius.circular(brand.cardRadius),
                        border: Border.all(color: brand.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.campaign_outlined,
                                size: 28,
                                color: brand.primary,
                              ),
                              const SizedBox(width: GSSpacing.sm),
                              Expanded(
                                child: Text(
                                  'GHS Health Promotion & Education',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.copyWith(
                                        fontWeight: FontWeight.w800,
                                      ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: brand.background,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: brand.border),
                                ),
                                child: Text(
                                  'Month: $_currentMonth',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Facility & community health education, advocacy, and social mobilization per GHS statutory guidelines.',
                            style: TextStyle(
                              fontSize: 13,
                              color: brand.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: GSSpacing.md),

                    // Metrics Dashboard
                    Text(
                      'MONTHLY SUMMARY METRICS',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: brand.muted,
                        letterSpacing: 0.6,
                      ),
                    ),
                    const SizedBox(height: GSSpacing.xs),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        if (constraints.maxWidth >= 600) {
                          return Row(
                            children: [
                              Expanded(
                                child: _metricTile(
                                  brand,
                                  'Total Sessions',
                                  '${sessions.length}',
                                  Icons.event_available_outlined,
                                  Colors.indigo,
                                ),
                              ),
                              const SizedBox(width: GSSpacing.sm),
                              Expanded(
                                child: _metricTile(
                                  brand,
                                  'People Reached',
                                  '$totalPeople',
                                  Icons.groups_outlined,
                                  Colors.teal,
                                ),
                              ),
                              const SizedBox(width: GSSpacing.sm),
                              Expanded(
                                child: _metricTile(
                                  brand,
                                  'Male / Female',
                                  '$totalMale M / $totalFemale F',
                                  Icons.people_outline,
                                  Colors.purple,
                                ),
                              ),
                            ],
                          );
                        } else {
                          return Column(
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: _metricTile(
                                      brand,
                                      'Total Sessions',
                                      '${sessions.length}',
                                      Icons.event_available_outlined,
                                      Colors.indigo,
                                    ),
                                  ),
                                  const SizedBox(width: GSSpacing.sm),
                                  Expanded(
                                    child: _metricTile(
                                      brand,
                                      'People Reached',
                                      '$totalPeople',
                                      Icons.groups_outlined,
                                      Colors.teal,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: GSSpacing.sm),
                              _metricTile(
                                brand,
                                'Male / Female',
                                '$totalMale M / $totalFemale F',
                                Icons.people_outline,
                                Colors.purple,
                              ),
                            ],
                          );
                        }
                      },
                    ),
                    const SizedBox(height: GSSpacing.lg),

                    // Primary Action Buttons
                    Text(
                      'ACTIONS & REGISTERS',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: brand.muted,
                        letterSpacing: 0.6,
                      ),
                    ),
                    const SizedBox(height: GSSpacing.xs),

                    // 1. Record Session Button
                    _actionCard(
                      context: context,
                      brand: brand,
                      title: 'Record Health Promotion Session',
                      subtitle:
                          'Full-length form for health education, advocacy, durbar, or outreach meeting.',
                      icon: Icons.add_circle_outline,
                      color: const Color(0xFF0D766E),
                      onTap: _openSessionForm,
                    ),
                    const SizedBox(height: GSSpacing.sm),
                    _actionCard(
                      context: context,
                      brand: brand,
                      title: 'Health Promotion Register',
                      subtitle:
                          'View recorded sessions line list and generate two-spread register preview.',
                      icon: Icons.menu_book_outlined,
                      color: Colors.blue.shade700,
                      onTap: _openRegister,
                    ),
                    const SizedBox(height: GSSpacing.sm),
                    _actionCard(
                      context: context,
                      brand: brand,
                      title: 'Monthly Statutory Return (GHS-HP-M01)',
                      subtitle:
                          'Official A4 landscape report generated from verified session inputs.',
                      icon: Icons.assessment_outlined,
                      color: Colors.amber.shade900,
                      onTap: _openMonthlyReport,
                    ),
                    const SizedBox(height: GSSpacing.lg),

                    // Recent Sessions
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'RECENT SESSIONS (${sessions.length})',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: brand.muted,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: GSSpacing.xs),
                    if (sessions.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(GSSpacing.lg),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: brand.cardSolid,
                          borderRadius: BorderRadius.circular(brand.cardRadius),
                          border: Border.all(color: brand.border),
                        ),
                        child: Text(
                          'No health promotion sessions recorded for this month.\nTap "Record Health Promotion Session" above to add.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: brand.muted, fontSize: 13),
                        ),
                      )
                    else
                      ...sessions.take(10).map((s) {
                        return Container(
                          margin: const EdgeInsets.only(bottom: GSSpacing.sm),
                          padding: const EdgeInsets.all(GSSpacing.md),
                          decoration: BoxDecoration(
                            color: brand.cardSolid,
                            borderRadius:
                                BorderRadius.circular(brand.cardRadius),
                            border: Border.all(color: brand.border),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: brand.background,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Icon(
                                  s.sessionType == 'advocacy'
                                      ? Icons.campaign_outlined
                                      : Icons.school_outlined,
                                  color: brand.primary,
                                  size: 22,
                                ),
                              ),
                              const SizedBox(width: GSSpacing.md),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      s.topicCodes.join(', '),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 14,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${s.actualDate} • ${s.communityDisplay ?? "Facility"} • ${s.channel.replaceAll('_', ' ')}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: brand.muted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF0D766E)
                                      .withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  '${s.attendance.totalParticipants} reached',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12,
                                    color: Color(0xFF0D766E),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                  ],
                );
              },
            ),
    );
  }

  Widget _metricTile(
    GSBrandExtension brand,
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: GSSpacing.md,
        vertical: GSSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: brand.cardSolid,
        borderRadius: BorderRadius.circular(brand.cardRadius),
        border: Border.all(color: brand.border),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(width: GSSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  label,
                  style: TextStyle(fontSize: 11, color: brand.muted),
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: brand.textPrimary,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionCard({
    required BuildContext context,
    required GSBrandExtension brand,
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: brand.cardSolid,
      borderRadius: BorderRadius.circular(brand.cardRadius),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(brand.cardRadius),
        child: Container(
          padding: const EdgeInsets.all(GSSpacing.md),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(brand.cardRadius),
            border: Border.all(color: brand.border),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 26),
              ),
              const SizedBox(width: GSSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: TextStyle(fontSize: 12, color: brand.muted),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: Colors.grey),
            ],
          ),
        ),
      ),
    );
  }
}
