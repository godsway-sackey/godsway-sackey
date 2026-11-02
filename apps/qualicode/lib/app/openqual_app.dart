import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:gs_brand/gs_brand.dart';
import 'package:gs_storage/gs_storage.dart';

import '../domain/session_setup.dart';
import '../features/home/openqual_home.dart';
import '../features/setup/setup_screen.dart';

class GsOpenQualApp extends StatefulWidget {
  const GsOpenQualApp({super.key, this.storageBackend});

  final GsStorageBackend? storageBackend;

  @override
  State<GsOpenQualApp> createState() => _GsOpenQualAppState();
}

class _GsOpenQualAppState extends State<GsOpenQualApp> {
  late final GsStorageBackend _storage =
      widget.storageBackend ?? createDefaultStorageBackend('gs_qualicode');

  SessionAdministrator? _administrator;
  bool _hasAdminPin = false;
  String _adminName = 'Research Admin';
  String _adminPinHash = '';
  String _adminPinSalt = '';

  @override
  void initState() {
    super.initState();
    _loadAuth();
  }

  void _loadAuth() {
    final raw = _storage.readLocalStorage('qualicode_admin_auth');
    if (raw != null && raw.isNotEmpty) {
      try {
        final data = jsonDecode(raw) as Map<String, dynamic>;
        _adminName = (data['name'] as String?)?.trim() ?? 'Research Admin';
        _adminPinHash = (data['pinHash'] as String?) ?? '';
        _adminPinSalt = (data['pinSalt'] as String?) ?? '';
        if (_adminPinHash.isNotEmpty && _adminPinSalt.isNotEmpty) {
          _hasAdminPin = true;
        }
      } catch (_) {}
    }
  }

  void _handleSetupPin(String pin, String name) {
    final cleanPin = pin.trim();
    final salt = GsPinHasher.generateSalt();
    _adminPinSalt = salt;
    _adminPinHash = GsPinHasher.hashPin(cleanPin, salt);
    _adminName = name.trim().isEmpty ? 'Research Admin' : name.trim();
    _hasAdminPin = true;
    _storage.writeLocalStorage('qualicode_admin_auth', jsonEncode({
      'name': _adminName,
      'pinHash': _adminPinHash,
      'pinSalt': _adminPinSalt,
    }));
    setState(() {
      _administrator = SessionAdministrator(displayName: _adminName);
    });
  }

  bool _handleUnlock(String pin) {
    if (!_hasAdminPin) return false;
    final clean = pin.trim();
    final hash = GsPinHasher.hashPin(clean, _adminPinSalt);
    if (hash == _adminPinHash) {
      setState(() {
        _administrator = SessionAdministrator(displayName: _adminName);
      });
      return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'QualiCode',
    debugShowCheckedModeBanner: false,
    theme: GsTheme.qualicode,
    home: _administrator == null
        ? SetupScreen(
            hasAdminPin: _hasAdminPin,
            initialAdminName: _adminName,
            onComplete: (administrator) =>
                setState(() => _administrator = administrator),
            onSetupPin: _handleSetupPin,
            onUnlock: _handleUnlock,
          )
        : OpenQualHome(
            administrator: _administrator!,
            onEndSession: () => setState(() => _administrator = null),
          ),
  );
}
