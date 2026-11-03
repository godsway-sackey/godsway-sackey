import 'package:flutter/material.dart';

import '../../theme/gs_brand.dart';
import '../../theme/theme_controller.dart';
import '../../core/data/health_centre_local_store.dart';
import '../../features/exchange/presentation/myhealth_sync_dialog.dart';

enum HealthCentreWorkspace {
  dashboard,
  patients,
  opd,
  diagnostics,
  maternal,
  childHealth,
  familyPlanning,
  screening,
  hts,
  healthPromotion,
  homeVisits,
  stores,
  nhis,
  reports,
  monthlyReports,
  dhims2Reports,
  services,
  exchange,
  referrals,
  appointments,
  finance,
  settings,
  more,
}

/// Makes the authenticated-session action available to every workspace.
///
/// Most workspace screens own a [ResponsiveScaffold], so passing a callback
/// through every clinical route makes the navigation rail fragile: a route
/// without that optional argument silently loses Sign out. The app provides
/// this scope once after authentication and individual screens may still
/// override it with [ResponsiveScaffold.onLogout] where needed.
class LogoutActionScope extends InheritedWidget {
  const LogoutActionScope({
    super.key,
    required this.onLogout,
    required super.child,
  });

  final VoidCallback onLogout;

  static VoidCallback? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<LogoutActionScope>()?.onLogout;

  @override
  bool updateShouldNotify(LogoutActionScope oldWidget) =>
      onLogout != oldWidget.onLogout;
}

/// Makes the authorized administrator workspace action available to clinical screens.
class AdministrationActionScope extends InheritedWidget {
  const AdministrationActionScope({
    super.key,
    required this.onOpenAdministration,
    required super.child,
  });

  final VoidCallback onOpenAdministration;

  static VoidCallback? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AdministrationActionScope>()?.onOpenAdministration;

  @override
  bool updateShouldNotify(AdministrationActionScope oldWidget) =>
      onOpenAdministration != oldWidget.onOpenAdministration;
}

class ResponsiveScaffold extends StatelessWidget {
  final String title;
  final Widget body;
  final Widget? floatingActionButton;
  final Widget? bottomNavigationBar;
  final List<Widget>? actions;
  final HealthCentreWorkspace activeWorkspace;
  final ValueChanged<HealthCentreWorkspace>? onWorkspaceSelected;
  final bool showBack;
  final VoidCallback? onBack;
  final VoidCallback? onLogout;
  final VoidCallback? onOpenAdministration;

  const ResponsiveScaffold({
    super.key,
    required this.title,
    required this.body,
    this.floatingActionButton,
    this.bottomNavigationBar,
    this.actions,
    this.activeWorkspace = HealthCentreWorkspace.dashboard,
    this.onWorkspaceSelected,
    this.showBack = false,
    this.onBack,
    this.onLogout,
    this.onOpenAdministration,
  });

  static bool isServiceWorkspace(HealthCentreWorkspace ws) => switch (ws) {
        HealthCentreWorkspace.opd ||
        HealthCentreWorkspace.diagnostics ||
        HealthCentreWorkspace.maternal ||
        HealthCentreWorkspace.childHealth ||
        HealthCentreWorkspace.familyPlanning ||
        HealthCentreWorkspace.screening ||
        HealthCentreWorkspace.hts ||
        HealthCentreWorkspace.healthPromotion ||
        HealthCentreWorkspace.homeVisits ||
        HealthCentreWorkspace.stores ||
        HealthCentreWorkspace.nhis ||
        HealthCentreWorkspace.reports ||
        HealthCentreWorkspace.monthlyReports ||
        HealthCentreWorkspace.dhims2Reports ||
        HealthCentreWorkspace.referrals ||
        HealthCentreWorkspace.appointments =>
          true,
        _ => false,
      };

  int? _getNavRailIndex(HealthCentreWorkspace ws) => switch (ws) {
        HealthCentreWorkspace.dashboard => 0,
        HealthCentreWorkspace.patients => 1,
        HealthCentreWorkspace.settings => null,
        _ => 2, // services hub and all clinical/operational services
      };

  int _getMobileNavIndex(HealthCentreWorkspace ws) => switch (ws) {
        HealthCentreWorkspace.dashboard => 0,
        HealthCentreWorkspace.patients => 1,
        HealthCentreWorkspace.settings => 3,
        _ => 2,
      };

  @override
  Widget build(BuildContext context) {
    final brand = Theme.of(context).extension<GSBrandExtension>() ??
        GSBrandExtension.godsway;
    final theme = Theme.of(context);
    final isWide = MediaQuery.sizeOf(context).width >= 768;
    final logoutAction = onLogout ?? LogoutActionScope.maybeOf(context);
    final adminAction =
        onOpenAdministration ?? AdministrationActionScope.maybeOf(context);

    final isService = isServiceWorkspace(activeWorkspace);
    final isSettings = activeWorkspace == HealthCentreWorkspace.settings;
    final effectiveShowBack =
        showBack || (onWorkspaceSelected != null && (isService || isSettings));

    return Scaffold(
      backgroundColor: brand.canvas,
      appBar: AppBar(
        backgroundColor: brand.cardSolid,
        elevation: 0,
        leading: effectiveShowBack
            ? BackButton(
                color: brand.text,
                onPressed: onBack ??
                    () {
                      if (Navigator.of(context).canPop()) {
                        Navigator.of(context).pop();
                      } else if (isSettings) {
                        onWorkspaceSelected
                            ?.call(HealthCentreWorkspace.services);
                      } else if (isService) {
                        onWorkspaceSelected
                            ?.call(HealthCentreWorkspace.services);
                      } else {
                        Navigator.of(context).maybePop();
                      }
                    },
              )
            : null,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: brand.text,
              ),
            ),
            FutureBuilder(
              future: HealthCentreLocalStore.instance.facility.getFacility(),
              builder: (context, snapshot) {
                final facName = snapshot.data?.name ?? 'HealthOS EMR';
                return Text(
                  facName,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: brand.muted,
                    fontSize: 11,
                  ),
                );
              },
            ),
          ],
        ),
        actions: [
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
          IconButton(
            key: const Key('btn_myhealth_sync'),
            tooltip: 'myHealth Sync',
            icon: Icon(Icons.sync_rounded, color: brand.primary),
            onPressed: () => MyHealthSyncDialog.show(context),
          ),
          if (adminAction != null)
            IconButton(
              key: const Key('btn_switch_to_administration'),
              tooltip: 'HealthOS Administration',
              icon: Icon(Icons.admin_panel_settings_outlined, color: brand.primary),
              onPressed: adminAction,
            ),
          if (!isWide &&
              activeWorkspace != HealthCentreWorkspace.settings &&
              onWorkspaceSelected != null)
            IconButton(
              key: const Key('app_bar_settings_btn'),
              tooltip: 'Facility Settings',
              icon: Icon(Icons.settings_outlined, color: brand.muted),
              onPressed: () =>
                  onWorkspaceSelected!(HealthCentreWorkspace.settings),
            ),
          ...?actions,
          const SizedBox(width: 8),
        ],
      ),
      drawer: null,
      body: isWide
          ? Row(
              children: [
                _buildNavigationRail(context),
                VerticalDivider(width: 1, thickness: 1, color: brand.divider),
                Expanded(child: body),
              ],
            )
          : body,
      floatingActionButton: floatingActionButton,
      bottomNavigationBar: isWide
          ? null
          : bottomNavigationBar ??
              _buildMobileNavigation(context, logoutAction: logoutAction),
    );
  }

  Widget _buildNavigationRail(BuildContext context) {
    final brand = Theme.of(context).extension<GSBrandExtension>() ??
        GSBrandExtension.godsway;
    final selected = _getNavRailIndex(activeWorkspace);
    final adminAction =
        onOpenAdministration ?? AdministrationActionScope.maybeOf(context);

    return NavigationRail(
      selectedIndex: selected,
      onDestinationSelected: (index) {
        if (onWorkspaceSelected == null) return;
        switch (index) {
          case 0:
            onWorkspaceSelected!(HealthCentreWorkspace.dashboard);
            break;
          case 1:
            onWorkspaceSelected!(HealthCentreWorkspace.patients);
            break;
          case 2:
            onWorkspaceSelected!(HealthCentreWorkspace.services);
            break;
        }
      },
      labelType: NavigationRailLabelType.none,
      minWidth: 72,
      backgroundColor: brand.cardSolid,
      indicatorColor: brand.accentGlow,
      selectedIconTheme: IconThemeData(color: brand.primary),
      unselectedIconTheme: IconThemeData(color: brand.muted),
      leading: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Tooltip(
          message: 'HealthOS EMR',
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: brand.primary,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(
              Icons.local_hospital,
              color: Colors.white,
              size: 20,
            ),
          ),
        ),
      ),
      trailing: Expanded(
        child: Align(
          alignment: Alignment.bottomCenter,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (adminAction != null) ...[
                  IconButton(
                    key: const Key('rail_switch_to_administration'),
                    tooltip: 'HealthOS Administration',
                    icon: Icon(Icons.admin_panel_settings_outlined, color: brand.muted),
                    hoverColor: brand.accentGlow,
                    onPressed: adminAction,
                  ),
                  const SizedBox(height: 8),
                ],
                Container(
                  decoration: BoxDecoration(
                    color: activeWorkspace == HealthCentreWorkspace.settings
                        ? brand.accentGlow
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: IconButton(
                    tooltip: 'Facility Settings',
                    icon: Icon(
                      activeWorkspace == HealthCentreWorkspace.settings
                          ? Icons.settings
                          : Icons.settings_outlined,
                      color: activeWorkspace == HealthCentreWorkspace.settings
                          ? brand.primary
                          : brand.muted,
                    ),
                    hoverColor: brand.accentGlow,
                    onPressed: () => onWorkspaceSelected
                        ?.call(HealthCentreWorkspace.settings),
                  ),
                ),
                if (onLogout ?? LogoutActionScope.maybeOf(context)
                    case final logoutAction?) ...[
                  const SizedBox(height: 8),
                  IconButton(
                    tooltip: 'Sign out',
                    icon: Icon(Icons.logout, color: brand.muted),
                    hoverColor: brand.accentGlow,
                    onPressed: logoutAction,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      destinations: const [
        NavigationRailDestination(
          icon: Tooltip(message: 'Home', child: Icon(Icons.home_outlined)),
          selectedIcon: Tooltip(message: 'Home', child: Icon(Icons.home)),
          label: Text('Home'),
        ),
        NavigationRailDestination(
          icon: Tooltip(message: 'Patients', child: Icon(Icons.people_outline)),
          selectedIcon: Tooltip(message: 'Patients', child: Icon(Icons.people)),
          label: Text('Patients'),
        ),
        NavigationRailDestination(
          icon: Tooltip(
              message: 'Services', child: Icon(Icons.grid_view_outlined)),
          selectedIcon:
              Tooltip(message: 'Services', child: Icon(Icons.grid_view)),
          label: Text('Services'),
        ),
      ],
    );
  }

  Widget? _buildMobileNavigation(
    BuildContext context, {
    required VoidCallback? logoutAction,
  }) {
    if (onWorkspaceSelected == null) return null;
    final brand = context.gsBrand;
    final selected = _getMobileNavIndex(activeWorkspace);

    // Preserve the existing five clinical actions (including Sign out) but
    // bring them into the same quiet, rounded navigation family as EMR.
    return SafeArea(
      top: false,
      child: ColoredBox(
        color: brand.canvas,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 7, 10, 10),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: brand.cardSolid,
              borderRadius: BorderRadius.circular(40),
              border: Border.all(
                color: brand.divider.withValues(alpha: 0.7),
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(40),
              child: NavigationBar(
                key: const Key('healthos_clinical_navigation'),
                height: 74,
                backgroundColor: brand.cardSolid,
                elevation: 0,
                indicatorColor: brand.accentGlow,
                selectedIndex: selected,
                onDestinationSelected: (index) {
                  if (index == 4) {
                    logoutAction?.call();
                    return;
                  }
                  onWorkspaceSelected!(switch (index) {
                    0 => HealthCentreWorkspace.dashboard,
                    1 => HealthCentreWorkspace.patients,
                    2 => HealthCentreWorkspace.services,
                    _ => HealthCentreWorkspace.settings,
                  });
                },
                labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
                destinations: [
                  const NavigationDestination(
                    icon: Icon(Icons.home_outlined),
                    selectedIcon: Icon(Icons.home),
                    label: 'Home',
                  ),
                  const NavigationDestination(
                    icon: Icon(Icons.people_outline),
                    selectedIcon: Icon(Icons.people),
                    label: 'Patients',
                  ),
                  const NavigationDestination(
                    icon: Icon(Icons.grid_view_outlined),
                    selectedIcon: Icon(Icons.grid_view),
                    label: 'Services',
                  ),
                  const NavigationDestination(
                    icon: Icon(Icons.settings_outlined),
                    selectedIcon: Icon(Icons.settings),
                    label: 'Settings',
                  ),
                  if (logoutAction != null)
                    const NavigationDestination(
                      icon: Icon(Icons.logout_outlined),
                      selectedIcon: Icon(Icons.logout),
                      label: 'Sign out',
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
