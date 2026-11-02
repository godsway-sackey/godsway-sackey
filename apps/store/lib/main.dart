import 'package:flutter/material.dart';

import 'app.dart';
import 'data/shop_demo_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = await ShopDemoStore.openPersistent();
  runApp(OpenshopApp(store: store));
}
