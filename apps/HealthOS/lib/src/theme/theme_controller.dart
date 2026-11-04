import 'package:flutter/material.dart';
import 'gs_brand.dart';
import 'gs_brand_theme.dart';
import '../core/data/local_storage_adapter.dart';

class ThemeController extends ChangeNotifier {
  static final ThemeController instance = ThemeController._();
  ThemeController._();

  static ChangeNotifier get notifier => instance;

  // Keep the approved green/teal HealthOS palette for fresh installations.
  // Respect an existing user's explicit saved palette choice.
  GSBrandMode _mode = GSBrandMode.sackey;

  static GSBrandMode get mode => instance._mode;
  GSBrandMode get currentMode => _mode;
  ThemeData get themeData => GsBrandTheme.forMode(_mode);
  GSBrandExtension get brand => GSBrandExtension.of(_mode);

  bool get isTeal => _mode == GSBrandMode.sackey;
  bool get isGodsway => _mode == GSBrandMode.godsway;

  void togglePalette() => toggleTheme();

  static void init() {
    final saved = LocalStorageAdapter.getThemePreference();
    if (saved == 'godsway') {
      instance._mode = GSBrandMode.godsway;
    } else {
      // First-run and existing saved 'sackey' users retain CHPS green/teal.
      instance._mode = GSBrandMode.sackey;
    }
  }

  static void toggle() {
    instance.toggleTheme();
  }

  void toggleTheme() {
    _mode = _mode == GSBrandMode.godsway ? GSBrandMode.sackey : GSBrandMode.godsway;
    LocalStorageAdapter.setThemePreference(_mode.name);
    notifyListeners();
  }

  static void setMode(GSBrandMode newMode) {
    instance.setBrandMode(newMode);
  }

  void setBrandMode(GSBrandMode newMode) {
    if (_mode != newMode) {
      _mode = newMode;
      LocalStorageAdapter.setThemePreference(_mode.name);
      notifyListeners();
    }
  }
}
