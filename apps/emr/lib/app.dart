import 'package:flutter/material.dart';
import 'package:gs_admin/gs_admin.dart';
import 'package:gs_brand/gs_brand.dart';
import 'package:gs_ui/gs_ui.dart';
import 'data/emr_store.dart';
import 'screens/landing_view.dart';
import 'screens/home_page.dart';
import 'screens/patients_page.dart';
import 'screens/registers_page.dart';
import 'screens/settings_page.dart';
import 'screens/sync_page.dart';

class EmrApp extends StatefulWidget {
  final EmrStore? store;
  final bool startInFacility;

  const EmrApp({
    super.key,
    this.store,
    this.startInFacility = true,
  });

  @override
  State<EmrApp> createState() => _EmrAppState();
}

class _EmrAppState extends State<EmrApp> {
  late final EmrStore _store;

  @override
  void initState() {
    super.initState();
    _store = widget.store ?? EmrStore();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _store,
      builder: (context, _) {
        return MaterialApp(
          title: 'EMR',
          theme: GsTheme.emr,
          debugShowCheckedModeBanner: false,
          home: !_store.isUnlocked
              ? GsPinAuthScreen(
                  appId: 'gs-emr',
                  appName: 'EMR',
                  appIcon: Icons.local_hospital_rounded,
                  primaryColor: GsColors.crimson,
                  hasAdminPin: _store.hasAdminPin,
                  initialAdminName: _store.adminName,
                  onSetupPin: (pin, adminName, isGhana) {
                    _store.setupAdminPin(pin, name: adminName);
                  },
                  onUnlock: (pin) => _store.unlock(pin),
                )
              : EmrRootShell(
                  store: _store,
                  startInFacility: widget.startInFacility,
                ),
        );
      },
    );
  }
}

class EmrRootShell extends StatefulWidget {
  final EmrStore store;
  final bool startInFacility;

  const EmrRootShell({
    super.key,
    required this.store,
    this.startInFacility = true,
  });

  @override
  State<EmrRootShell> createState() => _EmrRootShellState();
}

class _EmrRootShellState extends State<EmrRootShell> {
  int _currentIndex = 0;
  bool _showLanding = false;
  String? _registersProgramFilter;

  @override
  void initState() {
    super.initState();
    _showLanding = !widget.startInFacility;
  }

  @override
  Widget build(BuildContext context) {
    if (_showLanding) {
      return LandingView(
        onEnterEHR: () => setState(() => _showLanding = false),
      );
    }

    final store = widget.store;

    final pages = [
      HomePage(
        store: store,
        onNavigateToPatients: () => setState(() => _currentIndex = 1),
        onNavigateToRegisters: (prog) => setState(() {
          _registersProgramFilter = prog ?? 'all';
          _currentIndex = 2;
        }),
        onNavigateToReports: () => setState(() => _currentIndex = 2),
        onNavigateToSync: () => setState(() => _currentIndex = 3),
      ),
      PatientsPage(store: store),
      RegistersPage(
        store: store,
        initialProgramFilter: _registersProgramFilter,
      ),
      SyncPage(store: store),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'EMR',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: MediaQuery.textScalerOf(context).scale(16) > 26
              ? const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)
              : Theme.of(context).textTheme.titleLarge,
        ),
        actions: [
          // Uniform Accessible Settings Header Action matching Church, Store, QualiCode, and Extract
          TextButton.icon(
            icon: const Icon(Icons.settings_outlined, size: 28),
            label: const Text(
              'Settings',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => SettingsPage(store: store),
            )),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: pages[_currentIndex],
      bottomNavigationBar: GsBottomNav(
        items: const [
          GsNavItem(icon: Icons.home_rounded, label: 'Home'),
          GsNavItem(icon: Icons.people_alt_rounded, label: 'Patients'),
          GsNavItem(icon: Icons.menu_book_rounded, label: 'Registers'),
          GsNavItem(icon: Icons.sync_rounded, label: 'Sync'),
        ],
        selectedIndex: _currentIndex,
        onSelected: (i) => setState(() => _currentIndex = i),
      ),
    );
  }
}
