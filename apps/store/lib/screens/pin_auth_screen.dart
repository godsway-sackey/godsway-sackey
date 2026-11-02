import 'package:flutter/material.dart';
import 'package:gs_admin/gs_admin.dart';
import 'package:gs_brand/gs_brand.dart';
import '../data/shop_demo_store.dart';

/// Screen 2 Standard PIN & Administrator Setup for Store.
class PinAuthScreen extends StatelessWidget {
  const PinAuthScreen({super.key, required this.store});
  final ShopDemoStore store;

  @override
  Widget build(BuildContext context) {
    return GsPinAuthScreen(
      appId: 'gs-store',
      appName: 'Store',
      appIcon: Icons.storefront_rounded,
      primaryColor: GsColors.emerald,
      hasAdminPin: store.hasAdminPin,
      initialAdminName: store.adminName,
      authService: store.authService,
      onSetupPin: (pin, adminName, _) {
        store.setupAdminPin(pin, name: adminName);
      },
      onUnlock: (pin) => store.unlockWithPin(pin),
    );
  }
}
