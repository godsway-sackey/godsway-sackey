import 'package:flutter/material.dart';
import 'app.dart';
import 'data/models.dart';
import 'data/wealth_store.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Wealth is now the blue pension/tax planner. It has its own authentication
  // and local assumptions, distinct from the original SmartSusu data.
  final store = WealthStore(
    initiallyUnlocked: false,
    fixedMode: WealthMode.pension,
    storageNamespace: 'gs_wealth_pension',
    keyNamespace: 'wealth_pension',
    appId: 'gs-wealth',
  );
  runApp(WealthApp(store: store));
}
