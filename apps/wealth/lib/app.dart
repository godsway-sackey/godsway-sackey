import 'package:flutter/material.dart';
import 'package:gs_admin/gs_admin.dart';
import 'package:gs_brand/gs_brand.dart';
import 'package:gs_ui/gs_ui.dart';
import 'data/models.dart';
import 'data/wealth_store.dart';
import 'screens/planner_page.dart';
import 'screens/finance_home_page.dart';
import 'screens/simple_finance_planner_page.dart';
import 'screens/growth_page.dart';
import 'screens/goals_page.dart';
import 'screens/advisors_page.dart';
import 'screens/settings_page.dart';

class WealthApp extends StatelessWidget {
  const WealthApp({super.key, required this.store});

  final WealthStore store;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final isSusu = store.activeMode == WealthMode.susu;
        final activeTheme = isSusu
            ? GsTheme.lightFor(
                primaryColor: const Color(0xFF059669),
                softTint: const Color(0xFFECFDF5),
              )
            : GsTheme.lightFor(
                primaryColor: GsColors.blue,
                softTint: const Color(0xFFEFF6FF),
              );

        return MaterialApp(
          title: isSusu ? 'SmartSusu' : 'Wealth',
          debugShowCheckedModeBanner: false,
          theme: activeTheme,
          home: !store.isUnlocked
              ? GsPinAuthScreen(
                  appId: store.appId,
                  appName: isSusu ? 'SmartSusu' : 'Wealth',
                  appIcon: Icons.account_balance_wallet_rounded,
                  primaryColor:
                      isSusu ? const Color(0xFF059669) : GsColors.blue,
                  hasAdminPin: store.hasAdminPin,
                  initialAdminName: store.adminName,
                  onSetupPin: (pin, adminName, isGhana) {
                    store.setupAdminPin(pin, name: adminName);
                  },
                  onUnlock: (pin) => store.unlockWithPin(pin),
                )
              : WealthShell(store: store),
        );
      },
    );
  }
}

class WealthShell extends StatefulWidget {
  const WealthShell({super.key, required this.store});

  final WealthStore store;

  @override
  State<WealthShell> createState() => _WealthShellState();
}

class _WealthShellState extends State<WealthShell> {
  int _currentIndex = 0;
  bool _settingsOpen = false;

  void _navigateTo(int index) => setState(() {
    _settingsOpen = false;
    _currentIndex = index;
  });

  @override
  Widget build(BuildContext context) {
    final isSusu = widget.store.activeMode == WealthMode.susu;
    final primaryAccent =
        isSusu ? const Color(0xFF059669) : GsColors.blue;

    // Actual Wealth and SmartSusu entrypoints have four distinct destinations.
    // Keep the old mixed-mode shell only for backwards-compatible test fixtures.
    final pages = widget.store.isModeLocked
        ? <Widget>[
            FinanceHomePage(
              store: widget.store,
              onOpenPlanner: () => _navigateTo(1),
            ),
            SimpleFinancePlannerPage(
              store: widget.store,
              onSaved: () => _navigateTo(0),
            ),
            GrowthPage(
              store: widget.store,
              onOpenPlanner: () => setState(() => _currentIndex = 1),
            ),
            AdvisorsPage(store: widget.store),
          ]
        : <Widget>[
            PlannerPage(
              store: widget.store,
              onNavigateToGrowth: () => setState(() => _currentIndex = 1),
              onNavigateToGoals: () => setState(() => _currentIndex = 2),
              onNavigateToAdvisors: () => setState(() => _currentIndex = 3),
            ),
            GrowthPage(store: widget.store),
            GoalsPage(
              store: widget.store,
              onNavigateToPlanner: () => setState(() => _currentIndex = 0),
            ),
            AdvisorsPage(store: widget.store),
          ];

    return Scaffold(
      appBar: _settingsOpen && widget.store.isModeLocked ? null : AppBar(
        title: Text(
          isSusu ? 'SmartSusu' : (widget.store.isModeLocked ? 'Wealth' : 'Pension Tax Planner'),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          TextButton.icon(
            key: const Key('header_settings_button'),
            onPressed: () {
              if (widget.store.isModeLocked) {
                setState(() => _settingsOpen = true);
              } else {
                Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (context) => SettingsPage(store: widget.store),
                ));
              }
            },
            icon: Icon(Icons.settings_outlined, color: primaryAccent, size: 20),
            label: Text(
              'Settings',
              style: TextStyle(
                color: primaryAccent,
                fontWeight: FontWeight.w700,
                fontSize: 15,
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: _settingsOpen && widget.store.isModeLocked
          ? SettingsPage(
              store: widget.store,
              onClose: () => setState(() => _settingsOpen = false),
              onOpenPlanner: () {
                Navigator.of(context).popUntil((route) => route.isFirst);
                _navigateTo(1);
              },
            )
          : pages[_currentIndex],
      bottomNavigationBar: widget.store.isModeLocked
          ? SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    border: Border.all(
                      color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.28),
                    ),
                    borderRadius: BorderRadius.circular(38),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(38),
                    child: NavigationBar(
                      key: const Key('wealth_separated_navigation'),
                      height: 72,
                      backgroundColor: Theme.of(context).colorScheme.surface,
                      indicatorColor: Theme.of(context).colorScheme.primaryContainer,
                      selectedIndex: _currentIndex,
                      onDestinationSelected: _navigateTo,
                      destinations: const [
                        NavigationDestination(
                          icon: Icon(Icons.home_outlined),
                          selectedIcon: Icon(Icons.home_rounded),
                          label: 'Home',
                        ),
                        NavigationDestination(
                          icon: Icon(Icons.edit_note_outlined),
                          selectedIcon: Icon(Icons.edit_note_rounded),
                          label: 'Planner',
                        ),
                        NavigationDestination(
                          icon: Icon(Icons.trending_up_outlined),
                          selectedIcon: Icon(Icons.trending_up_rounded),
                          label: 'Growth',
                        ),
                        NavigationDestination(
                          icon: Icon(Icons.support_agent_outlined),
                          selectedIcon: Icon(Icons.support_agent_rounded),
                          label: 'Support',
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            )
          : SafeArea(
              top: false,
              child: GsBottomNav(
                items: const [
                  GsNavItem(icon: Icons.calculate_rounded, label: 'Planner'),
                  GsNavItem(icon: Icons.trending_up_rounded, label: 'Growth'),
                  GsNavItem(icon: Icons.track_changes_rounded, label: 'Goals'),
                  GsNavItem(icon: Icons.support_agent_rounded, label: 'Advisors'),
                ],
                selectedIndex: _currentIndex,
                onSelected: (index) => setState(() => _currentIndex = index),
              ),
            ),
    );
  }
}
