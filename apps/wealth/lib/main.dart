import 'package:flutter/material.dart';
import 'app.dart';
import 'data/wealth_store.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final store = WealthStore(initiallyUnlocked: false);
  runApp(WealthApp(store: store));
}

