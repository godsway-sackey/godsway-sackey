import 'package:flutter/material.dart';
import 'app.dart';
import 'data/emr_store.dart';
import 'data/models.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final store = EmrStore(
    initialRole: UserRole.admin,
    hasAdminPin: null,
    initiallyUnlocked: false,
  );
  runApp(EmrApp(store: store));
}

