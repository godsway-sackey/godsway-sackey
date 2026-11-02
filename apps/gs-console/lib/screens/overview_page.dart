import 'package:flutter/material.dart';
import 'package:gs_ui/gs_ui.dart';
import '../data/console_store.dart';
import '../data/models.dart';
import '../theme/profile_theme.dart';

class OverviewPage extends StatelessWidget {
  const OverviewPage({
    super.key,
    required this.store,
    required this.onNavigateToTab,
  });

  final ConsoleStore store;
  final ValueChanged<int> onNavigateToTab;

  @override
  Widget build(BuildContext context) {
    final p = store.palette;
    final filtered = store.filteredLicences;
    final activeCount = filtered.where((l) => l['status'] == 'active').length;
    final trialCount = filtered.where((l) => l['status'] == 'trial' || l['crm_stage'] == 'trial').length;
    final awaitingRenewals = store.filteredRenewals.where((r) => r['status'] == 'requested').length;
    final openRequests = store.filteredServiceRequests
        .where((r) => r['status'] != 'completed' && r['status'] != 'cancelled')
        .length;

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      children: [
        // 1. Sleek Command Header & Quick Actions Toolbar (No repetitive card)
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Portfolio Command Center',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: p.textMain,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: p.statusGreen,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        store.isOfflineWorkspace
                            ? 'On-The-Go CRM Active'
                            : 'Live Cloudflare D1 Sync',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: p.textMuted,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                OutlinedButton.icon(
                  onPressed: () => onNavigateToTab(2),
                  icon: const Icon(Icons.vpn_key_outlined, size: 16),
                  label: const Text('Codes'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton.icon(
                  onPressed: () => onNavigateToTab(1),
                  icon: const Icon(Icons.person_add_alt_1_outlined, size: 16),
                  label: const Text('Add Client'),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                ),
              ],
            ),
          ],
        ),

        const SizedBox(height: 20),

        // 2. KPI Metrics (Equal width, full length on mobile)
        LayoutBuilder(
          builder: (context, constraints) {
            final isMobile = constraints.maxWidth < 640;
            return GridView.count(
              crossAxisCount: isMobile ? 1 : 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: isMobile ? 3.2 : 2.5,
              children: [
                _MetricCard(
                  label: 'Customers / facilities',
                  value: '${filtered.length}',
                  subtitle: '$trialCount in evaluation / trial',
                  icon: Icons.business_outlined,
                  palette: p,
                  onTap: () => onNavigateToTab(1),
                ),
                _MetricCard(
                  label: 'Authorised facilities',
                  value: '$activeCount',
                  subtitle: 'Signed active entitlements',
                  icon: Icons.verified_outlined,
                  palette: p,
                  accentColor: p.statusGreen,
                  onTap: () => onNavigateToTab(1),
                ),
                _MetricCard(
                  label: 'Active license value',
                  value: formatGhsPesewas(store.totalContractValuePesewas),
                  subtitle: 'Pipeline: ${formatGhsPesewas(store.pipelineValuePesewas)}',
                  icon: Icons.payments_outlined,
                  palette: p,
                  onTap: () => onNavigateToTab(2),
                ),
                _MetricCard(
                  label: 'Open service requests',
                  value: '$openRequests',
                  subtitle: '$awaitingRenewals renewal requests',
                  icon: Icons.inbox_outlined,
                  palette: p,
                  accentColor: openRequests > 0 ? p.warningAmber : p.textMuted,
                  onTap: () => onNavigateToTab(3),
                ),
              ],
            );
          },
        ),

        const SizedBox(height: 24),

        // 3. Flagship Commercial Spotlight: HealthOS (Completely For Sale)
        ProfileSectionHeader(
          title: 'HealthOS Commercial Licensing Spotlight',
          subtitle: 'HealthOS is completely for sale — manage full hospital/clinic licenses, trials, and premium modules on the go.',
          palette: p,
        ),
        const SizedBox(height: 8),
        _buildHealthOsCommercialSpotlight(context, p),

        const SizedBox(height: 24),

        // 4. Universal Portfolio Applications Matrix
        ProfileSectionHeader(
          title: 'Universal Application Portfolio',
          subtitle: 'Tap any application to filter clients, issue 16-digit activation codes, or configure module entitlements.',
          palette: p,
        ),
        const SizedBox(height: 8),
        ...PortfolioAppDef.catalog.map((app) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _buildPortfolioAppRow(context, app, p),
            )),

        const SizedBox(height: 24),

        // 5. Security Boundary Notice
        ProfileCard(
          palette: p,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.shield_outlined, color: p.primary, size: 22),
                  const SizedBox(width: 8),
                  Text(
                    'Owner security boundary',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: p.textMain,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'This console accepts only a platform_owner principal. Organisation administrators receive 403 from every owner route. Private clinical, congregation, research, and shop records remain strictly isolated inside their respective applications.',
                style: TextStyle(fontSize: 14, color: p.textMuted, height: 1.45),
              ),
            ],
          ),
        ),

        const GsFooter(
          customText: 'Godsway Sackey — Universal App Management, Licensing & CRM Console.',
        ),
      ],
    );
  }

  Widget _buildHealthOsCommercialSpotlight(BuildContext context, ProfilePalette p) {
    final healthOsApp = PortfolioAppDef.byId('healthos');
    final healthOsClients = store.licences
        .where((l) => (l['app_id'] ?? 'healthos') == 'healthos')
        .toList();
    final activePaid = healthOsClients.where((l) => l['status'] == 'active').length;
    final trials = healthOsClients.where((l) => l['status'] == 'trial' || l['crm_stage'] == 'trial').length;

    return ProfileCard(
      palette: p,
      borderColor: p.primary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: p.primary,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.local_hospital_rounded, color: Colors.white, size: 26),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'HealthOS Commercial Edition',
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                            color: p.textMain,
                          ),
                        ),
                        const SizedBox(width: 8),
                        ProfileStatusBadge(
                          label: 'FOR SALE',
                          color: p.statusGreen,
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Free Core Default (Registration, Referrals, Appointments, Setup) • 8 Paid Clinical Groups (Standard Registers & Reports free per group) • $activePaid Active • $trials Trials',
                      style: TextStyle(fontSize: 13, color: p.textMuted, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: healthOsApp.modules.map((m) {
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: p.bgCanvas,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: p.border),
                ),
                child: Text(
                  '${m.title} (${formatGhsPesewas(m.pricePesewas)})',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: p.textMain),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              FilledButton.icon(
                onPressed: () {
                  store.setSelectedAppFilter('healthos');
                  onNavigateToTab(1);
                },
                icon: const Icon(Icons.business_center_outlined, size: 18),
                label: const Text('Manage HealthOS Clients'),
              ),
              OutlinedButton.icon(
                onPressed: () {
                  store.setSelectedAppFilter('healthos');
                  onNavigateToTab(2);
                },
                icon: const Icon(Icons.vpn_key_outlined, size: 18),
                label: const Text('Issue HealthOS Activation Code'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPortfolioAppRow(BuildContext context, PortfolioAppDef app, ProfilePalette p) {
    final appClients = store.licences
        .where((l) => (l['app_id'] ?? 'healthos') == app.id)
        .toList();
    final activeClients = appClients.where((l) => l['status'] == 'active').length;

    return ProfileCard(
      palette: p,
      padding: const EdgeInsets.all(16),
      onTap: () {
        store.setSelectedAppFilter(app.id);
        onNavigateToTab(1);
      },
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: app.accentColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(app.icon, color: app.accentColor, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      app.name,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: p.textMain,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: app.isCommercialSale
                            ? p.statusGreen.withValues(alpha: 0.14)
                            : p.bgCanvas,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: app.isCommercialSale ? p.statusGreen : p.border,
                        ),
                      ),
                      child: Text(
                        app.commercialModel,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: app.isCommercialSale ? p.statusGreen : p.textMuted,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  '${app.tagline} • ${app.modules.length} modules • $activeClients/${appClients.length} active clients',
                  style: TextStyle(fontSize: 13, color: p.textMuted),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: p.textMuted),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.palette,
    this.accentColor,
    this.onTap,
  });

  final String label;
  final String value;
  final String subtitle;
  final IconData icon;
  final ProfilePalette palette;
  final Color? accentColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final effectiveAccent = accentColor ?? palette.primary;
    return ProfileCard(
      palette: palette,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: effectiveAccent.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: effectiveAccent, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: palette.textMain,
                  ),
                ),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: palette.textMain,
                  ),
                ),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: palette.textMuted,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

