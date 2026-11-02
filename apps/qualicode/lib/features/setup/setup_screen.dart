import 'package:flutter/material.dart';
import 'package:gs_admin/gs_admin.dart';
import 'package:gs_brand/gs_brand.dart';

import '../../domain/session_setup.dart';

/// Screen 2 Standard PIN & Administrator Setup for QualiCode.
class SetupScreen extends StatelessWidget {
  const SetupScreen({
    super.key,
    required this.onComplete,
    this.hasAdminPin = false,
    this.initialAdminName = 'Research Admin',
    this.onSetupPin,
    this.onUnlock,
  });

  final ValueChanged<SessionAdministrator> onComplete;
  final bool hasAdminPin;
  final String initialAdminName;
  final void Function(String pin, String adminName)? onSetupPin;
  final bool Function(String pin)? onUnlock;

  @override
  Widget build(BuildContext context) => GsPinAuthScreen(
        appId: 'gs-qualicode',
        appName: 'QualiCode',
        appIcon: Icons.menu_book_rounded,
        primaryColor: GsColors.blue,
        hasAdminPin: hasAdminPin,
        initialAdminName: initialAdminName,
        onSetupPin: (pin, adminName, isGhanaUser) {
          if (onSetupPin != null) {
            onSetupPin!(pin, adminName);
          } else {
            onComplete(SessionAdministrator(displayName: adminName));
          }
        },
        onUnlock: (pin) {
          if (onUnlock != null) {
            return onUnlock!(pin);
          }
          onComplete(SessionAdministrator(displayName: initialAdminName));
          return true;
        },
      );
}
