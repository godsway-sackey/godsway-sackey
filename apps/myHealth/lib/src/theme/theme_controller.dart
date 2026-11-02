import 'package:flutter/material.dart';
import '../services/myhealth_service.dart';
import 'gs_brand.dart';
import 'gs_brand_theme.dart';

/// Dual-theme palette controller for myHealth (Godsway Default & Sackey Teal).
/// Matches the exact ThemeController architecture used in HealthOS EMR.
class ThemeController extends ChangeNotifier {
  static final ThemeController instance = ThemeController._();
  ThemeController._();

  static ChangeNotifier get notifier => instance;

  GSBrandMode _mode = GSBrandMode.godsway;
  MyHealthService? _service;

  static GSBrandMode get mode => instance._mode;
  GSBrandMode get currentMode => _mode;
  ThemeData get themeData => GsBrandTheme.forMode(_mode);
  GSBrandExtension get brand => GSBrandExtension.of(_mode);

  bool get isTeal => _mode == GSBrandMode.sackey;
  bool get isGodsway => _mode == GSBrandMode.godsway;

  void togglePalette() => toggleTheme();

  static void initWithService(MyHealthService service) {
    instance._service = service;
    final saved = service.getPreferences().themeMode;
    instance._mode = saved == 'sackey' ? GSBrandMode.sackey : GSBrandMode.godsway;
  }

  static void toggle() {
    instance.toggleTheme();
  }

  void toggleTheme() {
    _mode = _mode == GSBrandMode.godsway ? GSBrandMode.sackey : GSBrandMode.godsway;
    _service?.updatePreferences(themeMode: _mode.name);
    notifyListeners();
  }

  static void setMode(GSBrandMode newMode) {
    instance.setBrandMode(newMode);
  }

  void setBrandMode(GSBrandMode newMode) {
    if (_mode != newMode) {
      _mode = newMode;
      _service?.updatePreferences(themeMode: _mode.name);
      notifyListeners();
    }
  }
}

