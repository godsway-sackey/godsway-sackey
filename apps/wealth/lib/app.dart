import 'package:flutter/material.dart';
import 'package:gs_admin/gs_admin.dart';
import 'package:gs_brand/gs_brand.dart';
import 'package:gs_ui/gs_ui.dart';
import 'data/models.dart';
import 'data/wealth_store.dart';
import 'screens/planner_page.dart';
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
                  appId: 'gs-wealth',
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

  @override
  Widget build(BuildContext context) {
    final isSusu = widget.store.activeMode == WealthMode.susu;
    final primaryAccent =
        isSusu ? const Color(0xFF059669) : GsColors.blue;

    final pages = [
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
      appBar: AppBar(
        title: Text(
          isSusu ? 'SmartSusu Wealth Builder' : 'Tier 3 Pension & Tax Planner',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          TextButton.icon(
            key: const Key('header_settings_button'),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (context) => SettingsPage(store: widget.store),
                ),
              );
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
      body: pages[_currentIndex],
      bottomNavigationBar: SafeArea(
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
