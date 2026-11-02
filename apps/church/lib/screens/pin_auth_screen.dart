import 'package:flutter/material.dart';
import 'package:gs_admin/gs_admin.dart';
import 'package:gs_brand/gs_brand.dart';
import '../data/church_demo_store.dart';

/// Standard PIN & Administrator Setup for Church (`gs-church`).
class PinAuthScreen extends StatelessWidget {
  const PinAuthScreen({super.key, required this.store});
  final ChurchDemoStore store;

  @override
  Widget build(BuildContext context) {
    return GsPinAuthScreen(
      appId: 'gs-church',
      appName: 'Church',
      appIcon: Icons.church_outlined,
      primaryColor: GsColors.purple,
      hasAdminPin: store.hasAdminPin,
      initialAdminName: store.adminName,
      authService: store.authService,
      onSetupPin: (pin, adminName, isGhanaUser) {
        store.setupAdminPin(pin, name: adminName);
      },
      onUnlock: (pin) => store.unlockWithPin(pin),
    );
  }
}
