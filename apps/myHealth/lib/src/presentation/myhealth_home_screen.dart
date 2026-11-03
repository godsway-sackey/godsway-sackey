import 'package:flutter/material.dart';

import '../services/myhealth_service.dart';
import '../theme/gs_brand.dart';
import 'myhealth_facilities_screen.dart';
import 'myhealth_family_screen.dart';
import 'myhealth_home_dashboard.dart';
import 'myhealth_more_screen.dart';
import 'myhealth_nhis_screen.dart';
import 'myhealth_profile_screen.dart';
import 'myhealth_share_screen.dart';
import 'myhealth_tracking_screen.dart';
import 'myhealth_workspace_screen.dart';

/// Primary application shell for myHealth.
///
/// Implements the four canonical mobile navigation destinations:
/// 1. Home (Dynamic greeting, 2x2 cards, tracking, recent records)
/// 2. Records (Categorized health records workspace, exchange & sharing)
/// 3. Family (Dependant management, caregiver authority, active profile switcher)
/// 4. More (Settings, NHIS, facilities, backup/restore, appearance)
class MyHealthHomeScreen extends StatefulWidget {
  final MyHealthService service;

  const MyHealthHomeScreen({super.key, required this.service});

  @override
  State<MyHealthHomeScreen> createState() => _MyHealthHomeScreenState();
}

class _MyHealthHomeScreenState extends State<MyHealthHomeScreen> {
  int _selectedTabIndex = 0;

  void _refresh() {
    setState(() {});
  }

  void _openProfile() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MyHealthProfileScreen(service: widget.service),
      ),
    ).then((_) => _refresh());
  }

  void _openShareScreen() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MyHealthShareScreen(service: widget.service),
      ),
    ).then((_) => _refresh());
  }

  void _openFacilitiesScreen() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MyHealthFacilitiesScreen(service: widget.service),
      ),
    ).then((_) => _refresh());
  }

  void _openNhisScreen() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MyHealthNhisScreen(service: widget.service),
      ),
    ).then((_) => _refresh());
  }

  void _openTrackingScreen() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MyHealthTrackingScreen(service: widget.service),
      ),
    ).then((_) => _refresh());
  }

  @override
  Widget build(BuildContext context) {
    final brand = context.gsBrand;
    final isManagingDependant = widget.service.isManagingDependant;
    final maxTab = isManagingDependant ? 2 : 3;
    final currentTab = _selectedTabIndex > maxTab ? 0 : _selectedTabIndex;

    return Scaffold(
      backgroundColor: brand.background,
      body: SafeArea(
        child: IndexedStack(
          index: currentTab,
          children: isManagingDependant
              ? [
                  // Tab 0: Home
                  MyHealthHomeDashboard(
                    service: widget.service,
                    onOpenRecords: () => setState(() => _selectedTabIndex = 1),
                    onOpenFamily: () {},
                    onOpenFacilities: _openFacilitiesScreen,
                    onOpenNhis: _openNhisScreen,
                    onOpenTracking: _openTrackingScreen,
                    onOpenProfile: _openProfile,
                    onOpenShare: _openShareScreen,
                  ),

                  // Tab 1: Records
                  MyHealthWorkspaceScreen(service: widget.service),

                  // Tab 2: More (Settings)
                  MyHealthMoreScreen(
                    service: widget.service,
                    onProfileUpdated: _refresh,
                  ),
                ]
              : [
                  // Tab 0: Home
                  MyHealthHomeDashboard(
                    service: widget.service,
                    onOpenRecords: () => setState(() => _selectedTabIndex = 1),
                    onOpenFamily: () => setState(() => _selectedTabIndex = 2),
                    onOpenFacilities: _openFacilitiesScreen,
                    onOpenNhis: _openNhisScreen,
                    onOpenTracking: _openTrackingScreen,
                    onOpenProfile: _openProfile,
                    onOpenShare: _openShareScreen,
                  ),

                  // Tab 1: Records
                  MyHealthWorkspaceScreen(service: widget.service),

                  // Tab 2: Family
                  MyHealthFamilyScreen(
                    service: widget.service,
                    onProfileSwitched: () {
                      if (widget.service.isManagingDependant) {
                        setState(() => _selectedTabIndex = 0);
                      } else {
                        _refresh();
                      }
                    },
                  ),

                  // Tab 3: More
                  MyHealthMoreScreen(
                    service: widget.service,
                    onProfileUpdated: _refresh,
                  ),
                ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: brand.cardSolid,
              borderRadius: BorderRadius.circular(38),
              border: Border.all(color: brand.border),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(38),
              child: NavigationBar(
                key: const Key('myhealth_themed_navigation'),
                height: 72,
                elevation: 0,
                backgroundColor: brand.cardSolid,
                indicatorColor: brand.accentGlow,
                selectedIndex: currentTab,
                onDestinationSelected: (index) =>
                    setState(() => _selectedTabIndex = index),
                destinations: isManagingDependant
                    ? const [
                        NavigationDestination(
                          icon: Icon(Icons.home_outlined),
                          selectedIcon: Icon(Icons.home_rounded),
                          label: 'Home',
                        ),
                        NavigationDestination(
                          icon: Icon(Icons.folder_outlined),
                          selectedIcon: Icon(Icons.folder_rounded),
                          label: 'Records',
                        ),
                        NavigationDestination(
                          icon: Icon(Icons.menu_outlined),
                          selectedIcon: Icon(Icons.menu_rounded),
                          label: 'More',
                        ),
                      ]
                    : const [
                        NavigationDestination(
                          icon: Icon(Icons.home_outlined),
                          selectedIcon: Icon(Icons.home_rounded),
                          label: 'Home',
                        ),
                        NavigationDestination(
                          icon: Icon(Icons.folder_outlined),
                          selectedIcon: Icon(Icons.folder_rounded),
                          label: 'Records',
                        ),
                        NavigationDestination(
                          icon: Icon(Icons.people_outline),
                          selectedIcon: Icon(Icons.people_alt_rounded),
                          label: 'Family',
                        ),
                        NavigationDestination(
                          icon: Icon(Icons.menu_outlined),
                          selectedIcon: Icon(Icons.menu_rounded),
                          label: 'More',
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
