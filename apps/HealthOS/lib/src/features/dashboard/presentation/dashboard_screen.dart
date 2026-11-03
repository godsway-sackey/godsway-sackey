import 'package:flutter/material.dart';

import '../../../core/data/health_centre_local_store.dart';
import '../../../core/domain/facility.dart';
import '../../../shared/widgets/responsive_scaffold.dart';
import '../../../shared/widgets/workstation_ui.dart';
import '../../../theme/gs_brand.dart';

/// One quiet, task-first clinical home shared by CHPS and health centres.
/// Metrics remain repository-derived; navigating never edits clinical state.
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
    final patients = await store.patients.getPatients();
    final encounters = await store.encounters.getEncounters();
    final orders = await store.diagnostics.getOrders();
    final deliveries = await store.maternal.getDeliveries();
    final stock = await store.inventory.getStockItems();
    final claims = await store.nhisClaims.getClaimDrafts();

    if (!mounted) return;
    setState(() {
      _facility = fac;
      _patientCount = patients.length;
      _encounterCount = encounters.length;
      _labOrderCount = orders.length;
      _deliveryCount = deliveries.length;
      _stockItemCount = stock.length;
      _claimDraftCount = claims.length;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final brand = context.gsBrand;

    return ResponsiveScaffold(
      title: _facility?.tierAndLevelDisplayName ?? 'HealthOS EMR',
      activeWorkspace: HealthCentreWorkspace.dashboard,
      onWorkspaceSelected: widget.onNavigate,
      onLogout: widget.onLogout,
      actions: [
        IconButton(
          tooltip: 'Refresh data',
          icon: const Icon(Icons.refresh_rounded),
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
                key: const Key('healthos_clinical_home'),
                padding: const EdgeInsets.fromLTRB(18, 20, 18, 32),
                children: [
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 760),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Facility overview · ${_facility?.tierDisplayName ?? 'your facility'}',
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineSmall
                                      ?.copyWith(
                                        color: brand.text,
                                        fontWeight: FontWeight.w700,
                                      ),
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  _facility?.name ?? 'HealthOS EMR',
                                  style: TextStyle(
                                    color: brand.muted,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          WorkstationGroup(
                            children: [
                              WorkstationRow(
                                key: const Key('clinical_home_patients'),
                                icon: Icons.people_outline_rounded,
                                title: 'Enrolled Clients',
                                value: '$_patientCount',
                                onTap: () => widget.onNavigate(
                                  HealthCentreWorkspace.patients,
                                ),
                              ),
                              WorkstationRow(
                                icon: Icons.medical_services_outlined,
                                title: 'OPD Encounters',
                                value: '$_encounterCount',
                                onTap: () => widget.onNavigate(
                                  HealthCentreWorkspace.opd,
                                ),
                              ),
                              WorkstationRow(
                                icon: Icons.biotech_outlined,
                                title: 'Diagnostics',
                                value: '$_labOrderCount',
                                onTap: () => widget.onNavigate(
                                  HealthCentreWorkspace.diagnostics,
                                ),
                              ),
                              WorkstationRow(
                                icon: Icons.pregnant_woman_outlined,
                                title: 'Maternity Deliveries',
                                value: '$_deliveryCount',
                                onTap: () => widget.onNavigate(
                                  HealthCentreWorkspace.maternal,
                                ),
                              ),
                              WorkstationRow(
                                icon: Icons.inventory_2_outlined,
                                title: 'Stock Items',
                                value: '$_stockItemCount',
                                onTap: () => widget.onNavigate(
                                  HealthCentreWorkspace.stores,
                                ),
                              ),
                              WorkstationRow(
                                icon: Icons.description_outlined,
                                title: 'NHIS Claim Drafts',
                                value: '$_claimDraftCount',
                                onTap: () => widget.onNavigate(
                                  HealthCentreWorkspace.nhis,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 26),
                          const WorkstationSectionTitle('Quick Actions'),
                          const SizedBox(height: 12),
                          WorkstationQuickActions(
                            actions: [
                              WorkstationShortcut(
                                key: const Key('clinical_quick_patients'),
                                icon: Icons.person_search_outlined,
                                label: 'Patients',
                                onTap: () => widget.onNavigate(
                                  HealthCentreWorkspace.patients,
                                ),
                              ),
                              WorkstationShortcut(
                                key: const Key('clinical_quick_opd'),
                                icon: Icons.edit_note_outlined,
                                label: 'OPD',
                                onTap: () => widget.onNavigate(
                                  HealthCentreWorkspace.opd,
                                ),
                              ),
                              WorkstationShortcut(
                                key: const Key('clinical_quick_services'),
                                icon: Icons.medical_services_outlined,
                                label: 'Services',
                                onTap: () => widget.onNavigate(
                                  HealthCentreWorkspace.services,
                                ),
                              ),
                              WorkstationShortcut(
                                key: const Key('clinical_quick_reports'),
                                icon: Icons.bar_chart_outlined,
                                label: 'Reports',
                                onTap: () => widget.onNavigate(
                                  HealthCentreWorkspace.monthlyReports,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
