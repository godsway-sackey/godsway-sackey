import 'package:flutter/material.dart';
import 'package:gs_admin/gs_admin.dart';
import '../core/extract_store.dart';

/// Screen 2 Standard PIN & Administrator Setup for Extract.
class PinAuthScreen extends StatelessWidget {
  const PinAuthScreen({super.key, required this.store});
  final ExtractStore store;

  @override
  Widget build(BuildContext context) {
    return GsPinAuthScreen(
      appName: 'Extract',
      appIcon: Icons.document_scanner_outlined,
      primaryColor: const Color(0xFFD97706),
      hasAdminPin: store.hasAdminPin,
      initialAdminName: store.actor,
      onSetupPin: (pin, adminName, isGhanaUser) {
        store.setupAdminPin(pin, name: adminName);
      },
      onUnlock: (pin) => store.unlockWithPin(pin),
    );
  }
}
