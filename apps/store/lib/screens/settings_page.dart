import 'package:flutter/material.dart';
import 'package:gs_admin/gs_admin.dart';
import 'package:gs_brand/gs_brand.dart';
import 'package:gs_ui/gs_ui.dart';
import '../data/shop_demo_store.dart';
import '../widgets/shop_logo.dart';
import '../widgets/shift_management_dialog.dart';
import 'finance_page.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, required this.store, this.onClose});
  final ShopDemoStore store;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final currentUser = store.authService.currentUser;
        final userRole = currentUser != null ? store.authService.getRole(currentUser.roleId) : null;
        final canManageSettings = store.canAccessModule('settings');

        return Scaffold(
          backgroundColor: GsColors.canvas,
          appBar: AppBar(
            leading: onClose == null ? null : IconButton(
              tooltip: 'Back to Store',
              icon: const Icon(Icons.arrow_back),
              onPressed: onClose,
            ),
            title: const Text('Settings & Administration'),
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Active session card
              GsPanel(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: GsColors.softTeal,
                      foregroundColor: GsColors.teal,
                      radius: 24,
                      child: Icon(
                        userRole?.id == GsRole.admin.id ? Icons.shield : Icons.person,
                        size: 28,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            currentUser?.name ?? 'Shop Admin',
                            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: GsColors.ink),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${userRole?.name ?? "Administrator"} • ${currentUser?.phone ?? "024 478 9900"}',
                            style: const TextStyle(fontSize: 13, color: GsColors.muted),
                          ),
                        ],
                      ),
                    ),
                    OutlinedButton.icon(
                      key: const Key('store_profile_button'),
                      onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                        builder: (_) => GsProfileManagerScreen(
                          authService: store.authService,
                          primaryColor: GsColors.teal,
                          appName: 'Store',
                        ),
                      )),
                      icon: const Icon(Icons.badge_outlined, size: 18),
                      label: const Text('Profile'),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      onPressed: () {
                        store.lockApp();
                        Navigator.of(context).popUntil((route) => route.isFirst);
                      },
                      icon: const Icon(Icons.lock_outline, size: 18),
                      label: const Text('Lock'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Access Control & Staff
              const GsSectionTitle('Staff & Access Control'),
              GsPanel(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    ListTile(
                      key: const Key('store_profile_manager_tile'),
                      leading: const Icon(Icons.account_circle_outlined, color: GsColors.teal),
                      title: const Text('Profile Manager', style: TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: const Text('Update name, telephone & change your 6-digit PIN'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                        builder: (_) => GsProfileManagerScreen(
                          authService: store.authService,
                          primaryColor: GsColors.teal,
                          appName: 'Store',
                        ),
                      )),
                    ),
                    if (canManageSettings) ...[
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.group_outlined, color: GsColors.teal),
                        title: const Text('User Management', style: TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text('${store.authService.users.length} staff accounts with 6-digit PINs'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                          builder: (_) => GsUsersManagementView(authService: store.authService),
                        )),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.admin_panel_settings_outlined, color: GsColors.blue),
                        title: const Text('Role & Module Permissions', style: TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text('${store.authService.roles.length} roles defining module access'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                          builder: (_) => GsRolesManagementView(
                            authService: store.authService,
                            availableModules: const {
                              'sell': 'Point of Sale (Sell)',
                              'stock': 'Inventory & Stock In',
                              'credit': 'Customer Credit Book',
                              'finance': 'Finance & Operating Expenses',
                              'settings': 'Shop Settings & Administration',
                            },
                          ),
                        )),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Data Protection & Recovery
              const GsSectionTitle('Data Protection & Recovery'),
              GsPanel(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    if (canManageSettings) ...[
                      ListTile(
                        leading: const Icon(Icons.security_outlined, color: GsColors.emerald),
                        title: const Text('Backup & Disaster Recovery', style: TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: const Text('Generate AES-256-GCM encrypted backup archive or preflight restore'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                          builder: (_) => GsBackupRestoreView(
                            appId: 'gs-store',
                            appDisplayName: 'Store',
                            onGenerateBackupPayload: store.exportBackupPayload,
                            onGetSummaryCounts: store.getSummaryCounts,
                            onApplyRestore: (payload) async {
                              store.restoreBackupPayload(payload);
                            },
                          ),
                        )),
                      ),
                      const Divider(height: 1),
                    ],
                    ListTile(
                      leading: const Icon(Icons.import_export_outlined, color: GsColors.teal),
                      title: const Text('Data Import & Export (CSV)', style: TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: const Text('Role-scoped CSV exports and duplicate-checked product import'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                        builder: (_) => GsDataPortabilityView(
                          importTitle: 'Import Products (CSV)',
                          importInstructions:
                              'Choose a UTF-8 CSV file or paste CSV content with headers: Name, Category, Price, On Hand, Barcode',
                          importHint:
                              'Name,Category,Price,On Hand,Barcode\nIdeal Milk 160g,Provisions,8.50,24,60330001',
                          entityPluralLabel: 'Products',
                          onDetectDuplicates: store.detectDuplicateProductsCsv,
                          exportSections: [
                            if (store.canAccessModule('stock'))
                              DataExportSection(
                                title: 'Product Catalog (CSV)',
                                description: 'Inventory items, prices, and on-hand stock counts',
                                filenameSlug: 'store_products',
                                onExportCsv: store.exportItemsCsv,
                              ),
                            if (store.canAccessModule('sell'))
                              DataExportSection(
                                title: 'Sales Transactions (CSV)',
                                description: 'Receipt-by-receipt sales ledger with tender breakdown',
                                filenameSlug: 'store_sales',
                                onExportCsv: store.exportSalesCsv,
                              ),
                            if (store.canAccessModule('finance')) ...[
                              DataExportSection(
                                title: 'Operating Expenses (CSV)',
                                description: 'Daily shop expenditures by category and payment method',
                                filenameSlug: 'store_expenses',
                                onExportCsv: store.exportExpensesCsv,
                              ),
                              DataExportSection(
                                title: 'Auxiliary Income (CSV)',
                                description: 'Non-sale revenue like delivery fees and POS commission',
                                filenameSlug: 'store_auxiliary_income',
                                onExportCsv: store.exportOtherIncomeCsv,
                              ),
                            ],
                            if (store.canAccessModule('sell'))
                              DataExportSection(
                                title: 'Shift & Cash Drawer Log (CSV)',
                                description: 'Cashier shifts, opening floats, and handover variances',
                                filenameSlug: 'store_shifts',
                                onExportCsv: store.exportShiftsCsv,
                              ),
                            if (store.canAccessModule('credit'))
                              DataExportSection(
                                title: 'Customer Credit Book (CSV)',
                                description: 'Debtor names, phone numbers, and balances owed',
                                filenameSlug: 'store_credit',
                                onExportCsv: store.exportCustomersCsv,
                              ),
                            if (store.canAccessModule('stock'))
                              DataExportSection(
                                title: 'Stock Movements Ledger (CSV)',
                                description: 'Audited log of all stock ins, sales, damage, and audits',
                                filenameSlug: 'store_stock_movements',
                                onExportCsv: store.exportMovementsCsv,
                              ),
                          ],
                          onImportMembersCsv: store.canAccessModule('stock')
                              ? store.importProductsFromCsv
                              : null,
                        ),
                      )),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Store Operations & Finance
              const GsSectionTitle('Operations & Finance'),
              GsPanel(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    if (store.canAccessModule('finance')) ...[
                      ListTile(
                        leading: const Icon(Icons.account_balance_wallet_outlined, color: GsColors.teal),
                        title: const Text('Finance & Cashbook', style: TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text('${store.expenses.length} expenses recorded • Net: ${store.formatCurrency(store.netOperatingProfitMinor)}'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                          builder: (_) => FinancePage(store: store),
                        )),
                      ),
                      const Divider(height: 1),
                    ],
                    ListTile(
                      leading: const Icon(Icons.point_of_sale, color: GsColors.emerald),
                      title: const Text('Shift & Cash Drawer', style: TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text(store.hasActiveShift
                          ? 'Active: ${store.activeShift!.shiftNo} • Drawer: ${store.formatCurrency(store.activeShift!.expectedCashMinor)}'
                          : 'No shift active • Tap to open/manage drawer'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => showShiftManagementSheet(context, store),
                    ),
                    if (store.items.isEmpty && store.canAccessModule('stock')) ...[
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.science_outlined, color: Color(0xFFD97706)),
                        title: const Text('Load Sample Retail Catalogue (Demo)', style: TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: const Text('Populate sample products, sample debtors, and sample shift for evaluation'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () async {
                          final ok = await showDialog<bool>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: const Text('Load Sample Retail Data?'),
                              content: const Text(
                                'This adds sample demonstration items, debtors, and operating expenses into your local Store vault. Do not load sample records into a live production shop book.',
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.of(ctx).pop(false),
                                  child: const Text('Cancel'),
                                ),
                                FilledButton(
                                  onPressed: () => Navigator.of(ctx).pop(true),
                                  child: const Text('Load Sample Data'),
                                ),
                              ],
                            ),
                          );
                          if (ok == true) {
                            store.loadSampleCatalogue();
                          }
                        },
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Shop Profile
              const GsSectionTitle('Shop Profile'),
              GsPanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Shop Name', style: TextStyle(fontSize: 12, color: GsColors.muted, fontWeight: FontWeight.w600)),
                              const SizedBox(height: 2),
                              Text(store.shopName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                            ],
                          ),
                        ),
                        if (canManageSettings) ...[
                          const SizedBox(width: 8),
                          OutlinedButton.icon(
                            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                              builder: (_) => RenameShopPage(store: store),
                            )),
                            icon: const Icon(Icons.edit, size: 18),
                            label: const Text('Edit Details'),
                          ),
                        ],
                      ],
                    ),
                    const Divider(height: 24),
                    Row(
                      children: [
                        ShopLogoDisplay(logoValue: store.shopLogo, size: 52),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Shop Logo & Brand',
                                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: GsColors.ink),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                store.shopLogo == null
                                    ? 'No logo uploaded (using default)'
                                    : 'Custom brand logo active',
                                style: const TextStyle(fontSize: 13, color: GsColors.muted),
                              ),
                            ],
                          ),
                        ),
                        if (canManageSettings) ...[
                          const SizedBox(width: 8),
                          OutlinedButton.icon(
                            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                              builder: (_) => ShopLogoUploadPage(store: store),
                            )),
                            icon: const Icon(Icons.upload_outlined, size: 18),
                            label: Text(store.shopLogo == null ? 'Upload' : 'Change'),
                          ),
                        ],
                      ],
                    ),
                    const Divider(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Phone Number', style: TextStyle(fontSize: 14, color: GsColors.muted)),
                        Text(store.shopPhone, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Location', style: TextStyle(fontSize: 14, color: GsColors.muted)),
                        Text(store.shopLocation, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Active Currency', style: TextStyle(fontSize: 14, color: GsColors.muted)),
                        Text(
                          '${store.currencyName} (${store.currencySymbol})',
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Local Storage Status', style: TextStyle(fontSize: 14, color: GsColors.muted)),
                        Flexible(
                          child: Text(
                            store.storageStatusLabel,
                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: GsColors.emerald),
                            textAlign: TextAlign.end,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Operating Currency & Accounting
              if (canManageSettings) ...[
                const GsSectionTitle('Operating Currency & Cashbook'),
                GsPanel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Select Operational Currency',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: GsColors.ink),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Choose a standard currency or specify a custom currency symbol. Accounting is strictly stored in integer minor units.',
                        style: TextStyle(fontSize: 13, color: GsColors.muted),
                      ),
                      const SizedBox(height: 14),
                      CurrencySelector(store: store),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],
              const GsFooter(),
            ],
          ),
        );
      },
    );
  }
}

class RenameShopPage extends StatefulWidget {
  const RenameShopPage({super.key, required this.store});
  final ShopDemoStore store;

  @override
  State<RenameShopPage> createState() => _RenameShopPageState();
}

class _RenameShopPageState extends State<RenameShopPage> {
  final form = GlobalKey<FormState>();
  late final nameCtrl = TextEditingController(text: widget.store.shopName);
  late final phoneCtrl = TextEditingController(text: widget.store.shopPhone);
  late final locationCtrl = TextEditingController(text: widget.store.shopLocation);

  @override
  void dispose() {
    nameCtrl.dispose();
    phoneCtrl.dispose();
    locationCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Edit Shop Details')),
        body: Form(
          key: form,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              TextFormField(
                controller: nameCtrl,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Shop Name *', border: OutlineInputBorder()),
                validator: (v) => (v ?? '').trim().isEmpty ? 'Enter a valid shop name' : null,
              ),
              const SizedBox(height: 18),
              TextFormField(
                controller: phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Shop Phone (10 digits) *',
                  hintText: '024 478 9900',
                  border: OutlineInputBorder(),
                ),
                validator: (v) => validateGhanaPhone(v ?? '', required: true),
              ),
              const SizedBox(height: 18),
              TextFormField(
                controller: locationCtrl,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Shop Location *', border: OutlineInputBorder()),
                validator: (v) => (v ?? '').trim().isEmpty ? 'Enter shop location' : null,
              ),
              const SizedBox(height: 28),
              GsLargeAction(
                label: 'Save Shop Details',
                icon: Icons.check_circle_outline,
                onPressed: () {
                  if (!(form.currentState?.validate() ?? false)) return;
                  widget.store.updateShopProfile(
                    name: nameCtrl.text,
                    phone: phoneCtrl.text,
                    location: locationCtrl.text,
                  );
                  Navigator.pop(context);
                },
              ),
            ],
          ),
        ),
      );
}

class CurrencyPreset {
  const CurrencyPreset({
    required this.code,
    required this.symbol,
    required this.name,
    required this.minorName,
  });

  final String code;
  final String symbol;
  final String name;
  final String minorName;
}

const List<CurrencyPreset> kStandardCurrencies = [
  CurrencyPreset(
    code: 'GHS',
    symbol: 'GH₵',
    name: 'Ghana Cedis',
    minorName: 'Pesewas',
  ),
  CurrencyPreset(
    code: 'USD',
    symbol: r'$',
    name: 'US Dollars',
    minorName: 'Cents',
  ),
  CurrencyPreset(
    code: 'EUR',
    symbol: '€',
    name: 'Euros',
    minorName: 'Cents',
  ),
  CurrencyPreset(
    code: 'GBP',
    symbol: '£',
    name: 'British Pounds',
    minorName: 'Pence',
  ),
  CurrencyPreset(
    code: 'NGN',
    symbol: '₦',
    name: 'Nigerian Naira',
    minorName: 'Kobo',
  ),
];

class CurrencySelector extends StatefulWidget {
  const CurrencySelector({super.key, required this.store});
  final ShopDemoStore store;

  @override
  State<CurrencySelector> createState() => _CurrencySelectorState();
}

class _CurrencySelectorState extends State<CurrencySelector> {
  bool _isCustomMode = false;
  late final TextEditingController _symbolCtrl;
  late final TextEditingController _codeCtrl;
  late final TextEditingController _nameCtrl;

  @override
  void initState() {
    super.initState();
    final isPreset = kStandardCurrencies.any((c) => c.code == widget.store.currencyCode);
    _isCustomMode = !isPreset;
    _symbolCtrl = TextEditingController(text: widget.store.currencySymbol);
    _codeCtrl = TextEditingController(text: widget.store.currencyCode);
    _nameCtrl = TextEditingController(text: widget.store.currencyName);
  }

  @override
  void dispose() {
    _symbolCtrl.dispose();
    _codeCtrl.dispose();
    _nameCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currentCode = widget.store.currencyCode;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 5 standard preset buttons + custom chip
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ...kStandardCurrencies.map((preset) {
              final isSelected = !_isCustomMode && currentCode == preset.code;
              return ChoiceChip(
                label: Text(
                  '${preset.symbol} ${preset.code}',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                    color: isSelected ? Colors.white : GsColors.ink,
                  ),
                ),
                selected: isSelected,
                selectedColor: GsColors.teal,
                backgroundColor: GsColors.canvas,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                  side: BorderSide(
                    color: isSelected ? GsColors.teal : GsColors.line,
                  ),
                ),
                onSelected: (selected) {
                  if (selected) {
                    setState(() => _isCustomMode = false);
                    widget.store.setCurrency(
                      code: preset.code,
                      symbol: preset.symbol,
                      name: preset.name,
                      minorName: preset.minorName,
                    );
                    _symbolCtrl.text = preset.symbol;
                    _codeCtrl.text = preset.code;
                    _nameCtrl.text = preset.name;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Operating currency set to ${preset.name} (${preset.symbol})')),
                    );
                  }
                },
              );
            }),
            ChoiceChip(
              label: Text(
                'Custom Symbol',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: _isCustomMode ? FontWeight.w700 : FontWeight.w600,
                  color: _isCustomMode ? Colors.white : GsColors.ink,
                ),
              ),
              selected: _isCustomMode,
              selectedColor: GsColors.teal,
              backgroundColor: GsColors.canvas,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
                side: BorderSide(
                  color: _isCustomMode ? GsColors.teal : GsColors.line,
                ),
              ),
              onSelected: (selected) {
                if (selected) {
                  setState(() => _isCustomMode = true);
                }
              },
            ),
          ],
        ),

        // Custom currency input fields
        if (_isCustomMode) ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: GsColors.softTeal,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: GsColors.teal.withValues(alpha: 0.3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Define Custom Currency',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: GsColors.ink),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _symbolCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Currency Symbol *',
                    hintText: 'e.g. ₹ or KSh',
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _codeCtrl,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    labelText: 'Currency Code (3-letter ISO) *',
                    hintText: 'e.g. INR or KES',
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Currency Name *',
                    hintText: 'e.g. Indian Rupee',
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: GsColors.teal,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    onPressed: () {
                      final sym = _symbolCtrl.text.trim();
                      final code = _codeCtrl.text.trim().toUpperCase();
                      final name = _nameCtrl.text.trim();
                      if (sym.isEmpty || code.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Please enter currency symbol and code')),
                        );
                        return;
                      }
                      widget.store.setCurrency(
                        code: code,
                        symbol: sym,
                        name: name.isEmpty ? code : name,
                        minorName: 'Cents',
                      );
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Custom currency saved: $name ($sym)')),
                      );
                    },
                    icon: const Icon(Icons.check, size: 20),
                    label: const Text('Apply Custom Currency', style: TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

