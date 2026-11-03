import 'package:flutter/material.dart';
import 'package:soos_wealth/app.dart';
import 'package:soos_wealth/data/models.dart';
import 'package:soos_wealth/data/wealth_store.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(createSmartSusuApp());
}

/// The standalone SmartSusu app shares audited calculator code with Wealth,
/// but cannot switch to pension mode and has its own PWA identity. We retain
/// the original gs_wealth local namespace to preserve existing Susu PIN and
/// illustrative return/year assumptions on the same browser origin.
Widget createSmartSusuApp({bool initiallyUnlocked = false}) {
  final store = WealthStore(
    initiallyUnlocked: initiallyUnlocked,
    fixedMode: WealthMode.susu,
    storageNamespace: 'gs_wealth',
    keyNamespace: 'wealth',
    appId: 'gs-smartsusu',
  );
  return WealthApp(store: store);
}
