import 'package:flutter/material.dart';

import '../../../theme/gs_brand.dart';
import '../../../theme/gs_spacing.dart';
import '../../../core/data/health_centre_local_store.dart';
import '../../../core/domain/facility.dart';
import '../../../shared/widgets/responsive_scaffold.dart';

class DashboardScreen extends StatefulWidget {
  final ValueChanged<HealthCentreWorkspace> onNavigate;
  final VoidCallback? onLogout;

  const DashboardScreen({super.key, required this.onNavigate, this.onLogout});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _patientCount = 0;
  int _encounterCount = 0;
  int _labOrderCount = 0;
  int _deliveryCount = 0;
  int _stockItemCount = 0;
  int _claimDraftCount = 0;
  Facility? _facility;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
  }

  Future<void> _loadDashboardData() async {
    final store = HealthCentreLocalStore.instance;
    final fac = await store.facility.getFacility();
    final p = await store.patients.getPatients();
    final e = await store.encounters.getEncounters();
    final orders = await store.diagnostics.getOrders();
    final dels = await store.maternal.getDeliveries();
    final items = await store.inventory.getStockItems();
    final claims = await store.nhisClaims.getClaimDrafts();

    if (mounted) {
      setState(() {
        _facility = fac;
        _patientCount = p.length;
        _encounterCount = e.length;
        _labOrderCount = orders.length;
        _deliveryCount = dels.length;
        _stockItemCount = items.length;
        _claimDraftCount = claims.length;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final brand = Theme.of(context).extension<GSBrandExtension>() ??
        GSBrandExtension.godsway;

    return ResponsiveScaffold(
      title: _facility?.tierAndLevelDisplayName ?? 'HealthOS EMR',
      activeWorkspace: HealthCentreWorkspace.dashboard,
      onWorkspaceSelected: widget.onNavigate,
      onLogout: widget.onLogout,
      actions: [
        IconButton(
          icon: const Icon(Icons.refresh),
          tooltip: 'Refresh data',
          onPressed: () {
            setState(() => _loading = true);
            _loadDashboardData();
          },
        ),
      ],
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadDashboardData,
              child: ListView(
                padding: const EdgeInsets.all(GSSpacing.md),
                children: [
                  // Title matching standard tests
                  Text(
                    'Today at ${_facility?.tierDisplayName ?? 'your facility'}',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: brand.text,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Direct or team-based care, using one connected patient record.',
                    style: TextStyle(color: brand.muted, fontSize: 13),
                  ),
                  const SizedBox(height: 14),

                  // Facility Card
                  Container(
                    padding: const EdgeInsets.all(GSSpacing.md),
                    decoration: BoxDecoration(
                      color: brand.cardSolid,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: brand.divider),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: brand.primary,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.local_hospital,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _facility?.name ?? 'Your facility',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                  Text(
                                    _facility?.isChps == true
                                        ? 'Facility tier: CHPS Compound'
                                        : 'Facility tier: Health Centre / Clinic (Level B1)',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: brand.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            Chip(
                              label: Text(
                                _facility?.tierDisplayName ?? 'Facility',
                              ),
                              visualDensity: VisualDensity.compact,
                            ),
                            if (_facility?.isChps != true)
                              Chip(
                                label: const Text('HeFRA Level B1 Licensed'),
                                backgroundColor: Colors.teal.shade50,
                                labelStyle: TextStyle(
                                  color: Colors.teal.shade900,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 11,
                                ),
                                visualDensity: VisualDensity.compact,
                              ),
                            if (_facility?.capabilities.nhisClaims == true)
                              Chip(
                                label: const Text('NHIS Accredited'),
                                backgroundColor: Colors.blue.shade50,
                                labelStyle: TextStyle(
                                  color: Colors.blue.shade900,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 11,
                                ),
                                visualDensity: VisualDensity.compact,
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Clean, full-width metrics matching CHPS layout
                  _buildMetricTile(
                    context,
                    label: 'Enrolled Clients',
                    value: '$_patientCount',
                    icon: Icons.people_outline,
                    color: const Color(0xFF2563EB),
                    onTap: () =>
                        widget.onNavigate(HealthCentreWorkspace.patients),
                  ),
                  const SizedBox(height: 12),
                  _buildMetricTile(
                    context,
                    label: 'OPD Encounters',
                    value: '$_encounterCount',
                    icon: Icons.medical_services_outlined,
                    color: brand.accent,
                    onTap: () => widget.onNavigate(HealthCentreWorkspace.opd),
                  ),
                  const SizedBox(height: 12),
                  _buildMetricTile(
                    context,
                    label: 'Diagnostics',
                    value: '$_labOrderCount',
                    icon: Icons.biotech_outlined,
                    color: const Color(0xFF7C3AED),
                    onTap: () =>
                        widget.onNavigate(HealthCentreWorkspace.diagnostics),
                  ),
                  const SizedBox(height: 12),
                  _buildMetricTile(
                    context,
                    label: 'Maternity Deliveries',
                    value: '$_deliveryCount',
                    icon: Icons.pregnant_woman,
                    color: const Color(0xFF059669),
                    onTap: () =>
                        widget.onNavigate(HealthCentreWorkspace.maternal),
                  ),
                  const SizedBox(height: 12),
                  _buildMetricTile(
                    context,
                    label: 'Stock Items',
                    value: '$_stockItemCount',
                    icon: Icons.inventory_2_outlined,
                    color: const Color(0xFFD97706),
                    onTap: () =>
                        widget.onNavigate(HealthCentreWorkspace.stores),
                  ),
                  const SizedBox(height: 12),
                  _buildMetricTile(
                    context,
                    label: 'NHIS Claim Drafts',
                    value: '$_claimDraftCount',
                    icon: Icons.description_outlined,
                    color: const Color(0xFF0D9488),
                    onTap: () => widget.onNavigate(HealthCentreWorkspace.nhis),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
    );
  }

  Widget _buildMetricTile(
    BuildContext context, {
    required String label,
    required String value,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    final brand = Theme.of(context).extension<GSBrandExtension>() ??
        GSBrandExtension.godsway;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(brand.cardRadius),
      child: Container(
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
                Icon(icon, size: 20, color: color),
                const Spacer(),
                Icon(Icons.arrow_forward_ios, size: 12, color: brand.muted),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: brand.text,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: brand.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
