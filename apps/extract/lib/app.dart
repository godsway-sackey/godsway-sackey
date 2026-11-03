import 'package:flutter/material.dart';
import 'package:gs_brand/gs_brand.dart';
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
  bool _showSettings = false;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: widget.store,
        builder: (context, _) => Scaffold(
          appBar: _showSettings ? null : AppBar(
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
                onPressed: () => setState(() => _showSettings = true),
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: _showSettings
              ? SettingsPage(
                  store: widget.store,
                  onClose: () => setState(() => _showSettings = false),
                )
              : IndexedStack(
            index: selectedTab,
            children: [
              CapturePage(store: widget.store),
              RecordsPage(store: widget.store),
              ExportsPage(store: widget.store),
            ],
          ),
          bottomNavigationBar: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  borderRadius: BorderRadius.circular(38),
                  border: Border.all(
                    color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.28),
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(38),
                  child: NavigationBar(
                    key: const Key('extract_themed_navigation'),
                    height: 72,
                    backgroundColor: Theme.of(context).colorScheme.surface,
                    indicatorColor: Theme.of(context).colorScheme.primaryContainer,
                    selectedIndex: selectedTab,
                    onDestinationSelected: (index) => setState(() {
                      selectedTab = index;
                      _showSettings = false;
                    }),
                    destinations: const [
                      NavigationDestination(
                        icon: Icon(Icons.camera_alt_outlined),
                        selectedIcon: Icon(Icons.camera_alt_rounded),
                        label: 'Capture',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.folder_outlined),
                        selectedIcon: Icon(Icons.folder_rounded),
                        label: 'Records',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.share_outlined),
                        selectedIcon: Icon(Icons.share_rounded),
                        label: 'Exports',
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}

