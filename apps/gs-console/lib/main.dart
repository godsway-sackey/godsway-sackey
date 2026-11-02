import 'package:flutter/material.dart';
import 'app.dart';

export 'app.dart';
export 'data/console_store.dart';
export 'data/models.dart';
export 'services/owner_api.dart';
export 'theme/profile_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const OwnerConsoleApp(initiallyAuthenticated: true));
}
