import 'package:flutter/material.dart';
import 'package:gs_ui/gs_ui.dart';
import 'data/console_store.dart';
import 'screens/clients_page.dart';
import 'screens/licenses_page.dart';
import 'screens/overview_page.dart';
import 'screens/requests_page.dart';
import 'screens/settings_page.dart';
import 'screens/sign_in_page.dart';
import 'services/owner_api.dart';
import 'theme/profile_theme.dart';

typedef GsConsoleApp = OwnerConsoleApp;

class OwnerConsoleApp extends StatefulWidget {
  const OwnerConsoleApp({
    super.key,
    this.api,
    this.initiallyAuthenticated = false,
  });

  final OwnerApi? api;
  final bool initiallyAuthenticated;

  @override
  State<OwnerConsoleApp> createState() => _OwnerConsoleAppState();
}

class _OwnerConsoleAppState extends State<OwnerConsoleApp> {
  late final ConsoleStore _store;
  int _index = 0;
  bool _showSettings = false;

  @override
  void initState() {
    super.initState();
    _store = ConsoleStore(
      api: widget.api,
      initiallyAuthenticated: widget.initiallyAuthenticated,
    );
    _store.init();
  }

  @override
  void dispose() {
    _store.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _store,
      builder: (context, _) {
        final theme = ProfileTheme.build(_store.themeMode);

        final pages = [
          OverviewPage(
            store: _store,
            onNavigateToTab: (tabIndex) => setState(() => _index = tabIndex),
          ),
          ClientsPage(store: _store),
          LicensesPage(store: _store),
          RequestsPage(store: _store),
        ];

        return MaterialApp(
          title: 'GS Console — Universal Licensing & CRM',
          debugShowCheckedModeBanner: false,
          theme: theme,
          home: Builder(
            builder: (innerContext) => Scaffold(
              appBar: _showSettings && _store.authenticated ? null : AppBar(
                title: LayoutBuilder(
                  builder: (context, constraints) {
                    final showBadge = constraints.maxWidth > 280;
                    return Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('GS Console'),
                        if (showBadge) ...[
                          const SizedBox(width: 8),
                          Flexible(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: _store.palette.surfaceMuted,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(color: _store.palette.border),
                              ),
                              child: Text(
                                'CRM & LICENSING',
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: _store.palette.textPrimary,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.6,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    );
                  },
                ),
                actions: [
                  if (_store.authenticated) ...[
                    IconButton(
                      onPressed: () async {
                        try {
                          await _store.refreshFromApi();
                        } catch (_) {}
                      },
                      icon: const Icon(Icons.refresh),
                      tooltip: 'Refresh authority data',
                    ),
                    TextButton.icon(
                      onPressed: () => setState(() => _showSettings = true),
                      icon: const Icon(Icons.settings_outlined, size: 18),
                      label: const Text('Settings'),
                    ),
                    IconButton(
                      onPressed: _store.signOut,
                      icon: const Icon(Icons.logout),
                      tooltip: 'Sign out',
                    ),
                    const SizedBox(width: 6),
                  ],
                ],
              ),
              body: Column(
                children: [
                  if (_store.error != null)
                    MaterialBanner(
                      content: Text(_store.error!),
                      actions: [
                        TextButton(
                          onPressed: _store.dismissError,
                          child: const Text('Dismiss'),
                        ),
                      ],
                    ),
                  Expanded(
                    child: _store.loading
                        ? const Center(child: CircularProgressIndicator())
                        : _store.authenticated
                            ? (_showSettings
                                ? SettingsPage(
                                    store: _store,
                                    onClose: () => setState(() => _showSettings = false),
                                  )
                                : IndexedStack(index: _index, children: pages))
                            : SignInPage(store: _store),
                  ),
                ],
              ),
              bottomNavigationBar: !_store.loading && _store.authenticated
                  ? SafeArea(
                      top: false,
                      child: GsBottomNav(
                        selectedIndex: _index,
                        onSelected: (v) => setState(() {
                          _index = v;
                          _showSettings = false;
                        }),
                        items: const [
                          GsNavItem(
                            icon: Icons.dashboard_outlined,
                            label: 'Overview',
                          ),
                          GsNavItem(
                            icon: Icons.people_outline,
                            label: 'Clients',
                          ),
                          GsNavItem(
                            icon: Icons.vpn_key_outlined,
                            label: 'Licenses',
                          ),
                          GsNavItem(
                            icon: Icons.inbox_outlined,
                            label: 'Requests',
                          ),
                        ],
                      ),
                    )
                  : null,
            ),
          ),
        );
      },
    );
  }
}
