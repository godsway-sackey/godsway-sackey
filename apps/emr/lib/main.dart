import 'package:flutter/material.dart';
import 'app.dart';
import 'data/emr_store.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final store = EmrStore(hasAdminPin: null, initiallyUnlocked: false);
  runApp(EmrApp(store: store));
}

