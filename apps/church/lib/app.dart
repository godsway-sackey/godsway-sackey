import 'package:flutter/material.dart';
import 'package:gs_brand/gs_brand.dart';
import 'package:gs_ui/gs_ui.dart';
import 'data/church_demo_store.dart';
import 'screens/attendance_page.dart';
import 'screens/finance_page.dart';
import 'screens/home_page.dart';
import 'screens/people_page.dart';
import 'screens/pin_auth_screen.dart';
import 'screens/settings_page.dart';

class GsChurchApp extends StatefulWidget {
  const GsChurchApp({super.key, this.store});
  final ChurchDemoStore? store;

  @override
  State<GsChurchApp> createState() => _GsChurchAppState();
}

class _GsChurchAppState extends State<GsChurchApp> {
  late final ChurchDemoStore _store = widget.store ?? ChurchDemoStore();

  @override
  void dispose() {
    if (widget.store == null) {
      _store.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: _store,
        builder: (context, _) => MaterialApp(
          title: 'Church',
          debugShowCheckedModeBanner: false,
          theme: GsTheme.church,
          home: _store.isUnlocked
              ? ChurchShell(store: _store)
              : PinAuthScreen(store: _store),
        ),
      );
}

class ChurchShell extends StatefulWidget {
  const ChurchShell({super.key, required this.store});
  final ChurchDemoStore store;

  @override
  State<ChurchShell> createState() => _ChurchShellState();
}

class _ChurchShellState extends State<ChurchShell> {
  int selectedTab = 0;
  bool _showSettings = false;

  static const destinations = [
    GsNavItem(icon: Icons.home_outlined, label: 'Home'),
    GsNavItem(icon: Icons.people_alt_outlined, label: 'People'),
    GsNavItem(icon: Icons.fact_check_outlined, label: 'Attendance'),
    GsNavItem(icon: Icons.account_balance_wallet_outlined, label: 'Finance'),
  ];

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: widget.store,
        builder: (context, _) => Scaffold(
          appBar: _showSettings ? null : AppBar(
            title: Text(
              'Church',
              maxLines: 1, overflow: TextOverflow.ellipsis,
              style: MediaQuery.textScalerOf(context).scale(16) > 26
                  ? const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)
                  : Theme.of(context).textTheme.titleLarge,
            ),
            actions: [
              IconButton(
                tooltip: 'Lock Church',
                icon: const Icon(Icons.lock_outline, size: 28),
                onPressed: () => widget.store.lockApp(),
              ),
              TextButton.icon(
                icon: const Icon(Icons.settings_outlined, size: 28),
                label: const Text('Settings', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                onPressed: () => setState(() => _showSettings = true),
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: _showSettings
              ? SettingsPage(store: widget.store,
                  onClose: () => setState(() => _showSettings = false))
              : IndexedStack(index: selectedTab, children: [
            HomePage(store: widget.store, onTabSelected: (i) => setState(() => selectedTab = i)),
            PeoplePage(store: widget.store),
            AttendancePage(store: widget.store),
            FinancePage(store: widget.store),
          ]),
          bottomNavigationBar: SafeArea(
            top: false,
            child: GsBottomNav(
              items: destinations,
              selectedIndex: selectedTab,
              onSelected: (i) => setState(() {
                selectedTab = i;
                _showSettings = false;
              }),
            ),
          ),
        ),
      );
}
