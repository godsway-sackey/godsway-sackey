import 'package:flutter/material.dart';
import 'package:gs_ui/gs_ui.dart';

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
      bottomNavigationBar: GsBottomNav(
        items: isManagingDependant
            ? const [
                GsNavItem(icon: Icons.home_rounded, label: 'Home'),
                GsNavItem(icon: Icons.folder_rounded, label: 'Records'),
                GsNavItem(icon: Icons.menu_rounded, label: 'More'),
              ]
            : const [
                GsNavItem(icon: Icons.home_rounded, label: 'Home'),
                GsNavItem(icon: Icons.folder_rounded, label: 'Records'),
                GsNavItem(icon: Icons.people_alt_rounded, label: 'Family'),
                GsNavItem(icon: Icons.menu_rounded, label: 'More'),
              ],
        selectedIndex: currentTab,
        onSelected: (index) {
          setState(() => _selectedTabIndex = index);
        },
      ),
    );
  }
}
