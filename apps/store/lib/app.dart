import 'package:flutter/material.dart';
import 'package:gs_brand/gs_brand.dart';
import 'package:gs_ui/gs_ui.dart';
import 'data/shop_demo_store.dart';
import 'screens/credit_page.dart';
import 'screens/home_page.dart';
import 'screens/pin_auth_screen.dart';
import 'screens/sell_page.dart';
import 'screens/settings_page.dart';
import 'screens/stock_page.dart';

class OpenshopApp extends StatefulWidget {
  const OpenshopApp({super.key, this.store});
  final ShopDemoStore? store;

  @override
  State<OpenshopApp> createState() => _OpenshopAppState();
}

class _OpenshopAppState extends State<OpenshopApp> {
  late final ShopDemoStore _store = widget.store ?? ShopDemoStore();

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
          title: 'Store',
          debugShowCheckedModeBanner: false,
          theme: GsTheme.store,
          home: _store.isUnlocked
              ? ShopShell(store: _store)
              : PinAuthScreen(store: _store),
        ),
      );
}

class ShopShell extends StatefulWidget {
  const ShopShell({super.key, required this.store});
  final ShopDemoStore store;

  @override
  State<ShopShell> createState() => _ShopShellState();
}

class _ShopShellState extends State<ShopShell> {
  int selectedTab = 0;
  bool _showSettings = false;

  static const destinations = [
    GsNavItem(icon: Icons.home_outlined, label: 'Home'),
    GsNavItem(icon: Icons.point_of_sale_outlined, label: 'Sell'),
    GsNavItem(icon: Icons.inventory_2_outlined, label: 'Stock'),
    GsNavItem(icon: Icons.receipt_long_outlined, label: 'Credit'),
  ];

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: widget.store,
        builder: (context, _) => Scaffold(
          appBar: _showSettings ? null : AppBar(
            title: Text(
              'Store',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: MediaQuery.textScalerOf(context).scale(16) > 26
                  ? const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)
                  : Theme.of(context).textTheme.titleLarge,
            ),
            actions: [
              IconButton(
                tooltip: 'Lock Store',
                icon: const Icon(Icons.lock_outline, size: 28),
                onPressed: () => widget.store.lockApp(),
              ),
              TextButton.icon(
                icon: const Icon(Icons.settings_outlined, size: 28),
                label: const Text('Settings', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                onPressed: () => setState(() => _showSettings = true),
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: _showSettings
              ? SettingsPage(store: widget.store,
                  onClose: () => setState(() => _showSettings = false))
              : IndexedStack(
            index: selectedTab,
            children: [
              HomePage(
                store: widget.store,
                onNavigateToTab: (i) => setState(() => selectedTab = i),
              ),
              SellPage(store: widget.store),
              StockPage(store: widget.store),
              CreditPage(store: widget.store),
            ],
          ),
          bottomNavigationBar: SafeArea(
            top: false,
            child: GsBottomNav(
              items: destinations,
              selectedIndex: selectedTab,
              onSelected: (i) => setState(() {
                selectedTab = i;
                _showSettings = false;
              }),
            ),
          ),
        ),
      );
}

