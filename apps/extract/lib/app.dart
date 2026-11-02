import 'package:flutter/material.dart';
import 'package:gs_brand/gs_brand.dart';
import 'package:gs_ui/gs_ui.dart';
import 'core/extract_store.dart';
import 'screens/capture_page.dart';
import 'screens/exports_page.dart';
import 'screens/pin_auth_screen.dart';
import 'screens/records_page.dart';
import 'screens/settings_page.dart';

class OpenextractApp extends StatefulWidget {
  const OpenextractApp({super.key, this.store});
  final ExtractStore? store;

  @override
  State<OpenextractApp> createState() => _OpenextractAppState();
}

class _OpenextractAppState extends State<OpenextractApp> {
  late final ExtractStore _store = widget.store ?? ExtractStore();

  @override
  void dispose() {
    if (widget.store == null) {
      _store.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: _store,
        builder: (context, _) => MaterialApp(
          title: 'Extract',
          debugShowCheckedModeBanner: false,
          theme: GsTheme.extract,
          home: _store.isUnlocked
              ? ExtractShell(store: _store)
              : PinAuthScreen(store: _store),
        ),
      );
}

class ExtractShell extends StatefulWidget {
  const ExtractShell({super.key, required this.store});
  final ExtractStore store;

  @override
  State<ExtractShell> createState() => _ExtractShellState();
}

class _ExtractShellState extends State<ExtractShell> {
  int selectedTab = 0;

  static const destinations = [
    GsNavItem(icon: Icons.camera_alt_outlined, label: 'Capture'),
    GsNavItem(icon: Icons.folder_outlined, label: 'Records'),
    GsNavItem(icon: Icons.share_outlined, label: 'Exports'),
  ];

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: widget.store,
        builder: (context, _) => Scaffold(
          appBar: AppBar(
            title: Text(
              'Extract',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            actions: [
              IconButton(
                tooltip: 'Lock Extract',
                icon: const Icon(Icons.lock_outline, size: 28),
                onPressed: () => widget.store.lockApp(),
              ),
              TextButton.icon(
                icon: const Icon(Icons.settings_outlined, size: 28),
                label: const Text(
                  'Settings',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => SettingsPage(store: widget.store),
                )),
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: IndexedStack(
            index: selectedTab,
            children: [
              CapturePage(store: widget.store),
              RecordsPage(store: widget.store),
              ExportsPage(store: widget.store),
            ],
          ),
          bottomNavigationBar: SafeArea(
            top: false,
            child: GsBottomNav(
              items: destinations,
              selectedIndex: selectedTab,
              onSelected: (i) => setState(() => selectedTab = i),
            ),
          ),
        ),
      );
}

