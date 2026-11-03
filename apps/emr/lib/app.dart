import 'package:flutter/material.dart';
import 'package:gs_admin/gs_admin.dart';
import 'package:gs_brand/gs_brand.dart';
import 'data/emr_store.dart';
import 'screens/landing_view.dart';
import 'screens/home_page.dart';
import 'screens/patients_page.dart';
import 'screens/registers_page.dart';
import 'screens/available_registers_page.dart';
import 'screens/summary_reports_page.dart';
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
                  telemetryEnabled: false,
                  marketSpecificSetup: false,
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
  bool _showSettings = false;
  @override
  void initState() {
    super.initState();
    _showLanding = !widget.startInFacility;
  }

  void _openRegisters(String? programFilter) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => AvailableRegistersPage(
        store: widget.store,
        initialProgramFilter: programFilter,
      ),
    ));
  }

  void _openReports() {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => SummaryReportsPage(store: widget.store),
    ));
  }

  void _selectTab(int index) => setState(() {
    _showSettings = false;
    _currentIndex = index;
  });

  void _openSettings(BuildContext context) => setState(() => _showSettings = true);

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
        onNavigateToPatients: () => _selectTab(1),
        onNavigateToRegisters: _openRegisters,
        onNavigateToReports: _openReports,
        onNavigateToSync: () => _selectTab(3),
      ),
      PatientsPage(store: store),
      RegistersPage(store: store),
      SyncPage(store: store),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF3F3F5),
      appBar: _showSettings ? null : AppBar(
        backgroundColor: const Color(0xFFF3F3F5),
        centerTitle: true,
        title: const Text(
          'EMR',
          style: TextStyle(
            color: Color(0xFF1A1A1D),
            fontWeight: FontWeight.w700,
            fontSize: 22,
          ),
        ),
        leadingWidth: 66,
        leading: Padding(
          padding: const EdgeInsets.only(left: 14, top: 4, bottom: 4),
          child: IconButton(
            tooltip: 'Search patients',
            icon: const Icon(Icons.search_rounded, size: 29),
            onPressed: () => _selectTab(1),
            style: IconButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: const Color(0xFF1A1A1D),
              side: const BorderSide(color: Color(0xFFDADADC)),
              shape: const CircleBorder(),
            ),
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 14, top: 4, bottom: 4),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: const Color(0xFFDADADC)),
                borderRadius: BorderRadius.circular(36),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Sync and QR',
                    icon: const Icon(Icons.qr_code_2_rounded),
                    onPressed: () => _selectTab(3),
                  ),
                  IconButton(
                    tooltip: 'Settings',
                    icon: const Icon(Icons.tune_rounded),
                    onPressed: () => _openSettings(context),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      body: _showSettings
          ? SettingsPage(store: store, onClose: () => setState(() => _showSettings = false))
          : pages[_currentIndex],
      bottomNavigationBar: _EmrPillBottomNav(
        selectedIndex: _currentIndex,
        onSelected: _selectTab,
      ),
    );
  }
}

/// EMR-only pill navigation, leaving the shared navigation of other apps intact.
class _EmrPillBottomNav extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  const _EmrPillBottomNav({
    required this.selectedIndex,
    required this.onSelected,
  });

  static const _labels = ['Home', 'Patients', 'Registers', 'Sync'];
  static const _icons = [
    Icons.home_outlined,
    Icons.people_outline_rounded,
    Icons.menu_book_outlined,
    Icons.sync_rounded,
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: ColoredBox(
        color: const Color(0xFFF3F3F5),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 7, 12, 10),
          child: Material(
            key: const Key('emr_bottom_nav'),
            color: Colors.white,
            shape: RoundedRectangleBorder(
              side: const BorderSide(color: Color(0xFFDADADC)),
              borderRadius: BorderRadius.circular(44),
            ),
            clipBehavior: Clip.antiAlias,
            child: Padding(
              padding: const EdgeInsets.all(5),
              child: Row(
                children: [
                  for (var i = 0; i < _labels.length; i++)
                    Expanded(child: _tab(context, i)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _tab(BuildContext context, int index) {
    final active = selectedIndex == index;
    final label = _labels[index];
    return Semantics(
      button: true,
      selected: active,
      label: label,
      child: InkWell(
        key: Key('emr_tab_${label.toLowerCase()}'),
        onTap: () => onSelected(index),
        borderRadius: BorderRadius.circular(40),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          constraints: const BoxConstraints(minHeight: 66),
          padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 7),
          decoration: BoxDecoration(
            color: active ? const Color(0xFFEAE9EC) : Colors.transparent,
            borderRadius: BorderRadius.circular(40),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                _icons[index],
                size: 27,
                color: active ? GsColors.crimson : const Color(0xFF1A1A1D),
              ),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: TextStyle(
                    color: const Color(0xFF1A1A1D),
                    fontSize: 12,
                    fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
