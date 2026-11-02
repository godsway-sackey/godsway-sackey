import 'package:flutter/material.dart';
import 'data/church_demo_store.dart';
import 'app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = await ChurchStore.openPersistent();
  runApp(GsChurchApp(store: store));
}
