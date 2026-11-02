import 'package:flutter/material.dart';
import 'package:health_centre_app/gs_healthos_ui.dart';

import '../../../theme/gs_brand.dart';
import '../../../theme/gs_spacing.dart';
import '../../../core/data/health_centre_local_store.dart';
import '../domain/inventory.dart';
import '../../../shared/widgets/responsive_scaffold.dart';
import '../../../shared/widgets/stat_badge.dart';
import 'seed_commodities_dialog.dart';

enum StockSortMode {
  fefo('FEFO Priority (Earliest Expiry)'),
  nameAsc('Name (A - Z)'),
  sohAsc('Stock on Hand (Low to High)'),
  sohDesc('Stock on Hand (High to Low)');

  final String label;
  const StockSortMode(this.label);
}

class StoresWorkspaceScreen extends StatefulWidget {
  final ValueChanged<HealthCentreWorkspace> onNavigate;

  const StoresWorkspaceScreen({super.key, required this.onNavigate});

  @override
  State<StoresWorkspaceScreen> createState() => _StoresWorkspaceScreenState();
}

class _StoresWorkspaceScreenState extends State<StoresWorkspaceScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  List<StockItem> _items = [];
  List<StockBatch> _batches = [];
  bool _loading = true;

  // Receive Form
  StockItem? _selectedItemForReceive;
  final _batchNumCtrl = TextEditingController(text: 'ACT-2026-99');
  final _expiryCtrl = TextEditingController(text: '31-12-2028');
  int _rcvQty = 50;

  String _selectedCategoryFilter = 'ALL';
  String _selectedStatusFilter = 'ALL';
  StockSortMode _sortMode = StockSortMode.fefo;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadData();
  }

  Future<void> _loadData() async {
    final s = HealthCentreLocalStore.instance;
    final items = await s.inventory.getStockItems();
    final batches = await s.inventory.getStockBatches();

    if (mounted) {
      setState(() {
        _items = items;
        _selectedItemForReceive = items.firstOrNull;
        _batches = batches;
        _loading = false;
      });
    }
  }

  Future<void> _seedStandardFormulary() async {
    final count = await SeedCommoditiesScreen.open(context);
    if (count != null && count > 0) {
      setState(() => _loading = true);
      await _loadData();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Seeded $count standard clinical commodities into facility stores (${_items.length} total items).',
          ),
          backgroundColor: Colors.green.shade800,
        ),
      );
    }
  }

  Future<void> _confirmDeleteItem(StockItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Color(0xFFDC2626)),
            SizedBox(width: 8),
            Text('Remove from Inventory?'),
          ],
        ),
        content: Text(
          'Are you sure you want to remove "${item.name}" from your facility stores inventory?\n\n'
          'If this item is not used or applicable at this facility, removing it will keep your stock ledger clean. You can always re-seed or re-add it whenever needed.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Keep Item'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Remove Item'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await HealthCentreLocalStore.instance.inventory.deleteStockItem(item.id);
      await _loadData();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Removed "${item.name}" from stores inventory.'),
          backgroundColor: Colors.red.shade800,
        ),
      );
    }
  }

  Future<void> _openStockItemDialog([StockItem? existing]) async {
    final isNew = existing == null;
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final unitCtrl = TextEditingController(text: existing?.unit ?? 'pieces');
    final reorderCtrl = TextEditingController(
      text: existing != null ? existing.reorderLevel.toString() : '20',
    );
    StockCategory selectedCategory =
        existing?.category ?? StockCategory.consumable;
    bool nhisEligible = existing?.nhisEligible ?? false;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDlgState) {
          return AlertDialog(
            title: Text(
              isNew ? 'Add New Item / Consumable' : 'Edit Stock Item Details',
            ),
            content: SizedBox(
              width: 460,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Item Name *',
                        hintText:
                            'e.g. Examination Gloves (Pair), Paracetamol Syrup',
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<StockCategory>(
                      initialValue: selectedCategory,
                      decoration:
                          const InputDecoration(labelText: 'Category *'),
                      items: StockCategory.values.map((cat) {
                        return DropdownMenuItem(
                          value: cat,
                          child: Text(cat.label),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setDlgState(() => selectedCategory = val);
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: unitCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Dispense Unit *',
                        hintText: 'e.g. pieces, tablets, rolls',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: reorderCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Reorder Level *',
                        hintText: 'e.g. 20',
                      ),
                    ),
                    const SizedBox(height: 12),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('NHIS Reimbursable'),
                      subtitle: const Text(
                        'Covered under NHIA primary care medicines/consumables list',
                      ),
                      value: nhisEligible,
                      onChanged: (val) =>
                          setDlgState(() => nhisEligible = val ?? false),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              if (!isNew)
                TextButton.icon(
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFFDC2626),
                  ),
                  onPressed: () async {
                    Navigator.of(ctx).pop();
                    await _confirmDeleteItem(existing);
                  },
                  icon: const Icon(Icons.delete_outline, size: 16),
                  label: const Text('Remove Item'),
                ),
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () async {
                  final name = nameCtrl.text.trim();
                  if (name.isEmpty) return;
                  final reorder = int.tryParse(reorderCtrl.text.trim()) ?? 20;
                  final unit = unitCtrl.text.trim().isEmpty
                      ? 'units'
                      : unitCtrl.text.trim();
                  final item = StockItem(
                    id: existing?.id ??
                        'item-${DateTime.now().millisecondsSinceEpoch}',
                    name: name,
                    category: selectedCategory,
                    unit: unit,
                    reorderLevel: reorder,
                    nhisEligible: nhisEligible,
                  );
                  await HealthCentreLocalStore.instance.inventory
                      .saveStockItem(item);
                  if (ctx.mounted) Navigator.of(ctx).pop();
                  await _loadData();
                },
                child: Text(isNew ? 'Add Item' : 'Save Changes'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _receiveStock() async {
    if (_selectedItemForReceive == null) return;
    final worker =
        await HealthCentreLocalStore.instance.workers.getActiveWorker();
    final parsedExp =
        HealthOSDatePickerField.parseDate(_expiryCtrl.text.trim()) ??
            DateTime.now().add(const Duration(days: 365));
    final expIso = parsedExp.toIso8601String().substring(0, 10);

    await HealthCentreLocalStore.instance.inventory.receiveStock(
      item: _selectedItemForReceive!,
      batchNumber: _batchNumCtrl.text.trim(),
      expiryDate: expIso,
      quantity: _rcvQty,
      workerId: worker?.id ?? 'w-cho-1',
    );

    await _loadData();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Received $_rcvQty of ${_selectedItemForReceive!.name}'),
        backgroundColor: Colors.green.shade800,
      ),
    );
  }

  int _stockOnHand(String itemId) {
    return _batches
        .where((b) => b.itemId == itemId)
        .fold(0, (sum, b) => sum + b.quantityRemaining);
  }

  List<StockBatch> _activeBatchesForItem(String itemId) {
    return _batches
        .where((b) => b.itemId == itemId && b.quantityRemaining > 0)
        .toList()
      ..sort((a, b) => a.expiryDate.compareTo(b.expiryDate));
  }

  Future<void> _openQuickDispenseDialog(StockItem item) async {
    final soh = _stockOnHand(item.id);
    if (soh <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cannot dispense: Item is out of stock.')),
      );
      return;
    }

    final now = DateTime.now();
    final activeBatches = _activeBatchesForItem(item.id);
    final nextBatch = activeBatches.firstOrNull;

    String? localError;
    final qtyCtrl = TextEditingController(text: '1');

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDlgState) {
          return AlertDialog(
            title: Row(
              children: [
                const Icon(Icons.outbox, color: Color(0xFF2563EB)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'FEFO Dispense: ${item.name}',
                    style: const TextStyle(fontSize: 16),
                  ),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Total Stock On Hand: $soh ${item.unit}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                if (nextBatch != null) ...[
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: nextBatch.isExpired(now)
                          ? const Color(0xFFFEF2F2)
                          : const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: nextBatch.isExpired(now)
                            ? const Color(0xFFFCA5A5)
                            : const Color(0xFFBFDBFE),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          nextBatch.isExpired(now)
                              ? '⚠️ Warning: Earliest batch is EXPIRED!'
                              : '⚡ FEFO Auto-Allocation Batch:',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                            color: nextBatch.isExpired(now)
                                ? const Color(0xFF991B1B)
                                : const Color(0xFF1D4ED8),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Batch ${nextBatch.batchNumber} (Exp: ${nextBatch.expiryDate}) • ${nextBatch.quantityRemaining} ${item.unit} available',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                TextField(
                  controller: qtyCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Quantity to Dispense (${item.unit}) *',
                    hintText: 'e.g. 5',
                    errorText: localError,
                  ),
                  onChanged: (val) {
                    final parsed = int.tryParse(val.trim());
                    if (parsed != null && parsed > 0 && parsed <= soh) {
                      setDlgState(() => localError = null);
                    }
                  },
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Cancel'),
              ),
              FilledButton.icon(
                icon: const Icon(Icons.check, size: 16),
                label: const Text('Confirm Dispense'),
                onPressed: () async {
                  final parsed = int.tryParse(qtyCtrl.text.trim()) ?? 0;
                  if (parsed <= 0) {
                    setDlgState(
                        () => localError = 'Enter a valid quantity > 0');
                    return;
                  }
                  if (parsed > soh) {
                    setDlgState(
                      () => localError =
                          'Cannot dispense more than SOH ($soh ${item.unit})',
                    );
                    return;
                  }

                  try {
                    final worker = await HealthCentreLocalStore.instance.workers
                        .getActiveWorker();
                    final allocs = await HealthCentreLocalStore
                        .instance.inventory
                        .dispenseStock(
                      itemId: item.id,
                      quantity: parsed,
                      workerId: worker?.id ?? 'w-cho-1',
                      idempotencyKey:
                          'quick-disp-${DateTime.now().millisecondsSinceEpoch}',
                    );

                    if (ctx.mounted) Navigator.of(ctx).pop();
                    await _loadData();

                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Dispensed $parsed ${item.unit} of ${item.name} via FEFO across ${allocs.length} batch(es)!',
                        ),
                        backgroundColor: Colors.green.shade800,
                      ),
                    );
                  } catch (e) {
                    setDlgState(() => localError = e.toString());
                  }
                },
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final brand = Theme.of(context).extension<GSBrandExtension>() ??
        GSBrandExtension.godsway;

    return ResponsiveScaffold(
      title: 'Stores & FEFO Inventory',
      activeWorkspace: HealthCentreWorkspace.stores,
      onWorkspaceSelected: widget.onNavigate,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                TabBar(
                  controller: _tabController,
                  labelColor: brand.accent,
                  unselectedLabelColor: brand.muted,
                  indicatorColor: brand.accent,
                  tabs: const [
                    Tab(text: 'Stock On Hand'),
                    Tab(text: 'Receive Stock'),
                  ],
                ),
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _buildStockOnHandTab(context),
                      _buildReceiveTab(context),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildStockOnHandTab(BuildContext context) {
    final brand = Theme.of(context).extension<GSBrandExtension>() ??
        GSBrandExtension.godsway;
    final now = DateTime.now();

    final allActiveBatches =
        _batches.where((b) => b.quantityRemaining > 0).toList();
    final expiredBatches =
        allActiveBatches.where((b) => b.isExpired(now)).toList();
    final expiringSoonBatches = allActiveBatches
        .where((b) =>
            !b.isExpired(now) && b.isExpiringSoon(days: 90, fromDate: now))
        .toList();
    final lowStockItems =
        _items.where((i) => _stockOnHand(i.id) <= i.reorderLevel).toList();

    final filtered = _items.where((item) {
      if (_selectedCategoryFilter != 'ALL') {
        final code = item.category.code;
        final name = item.category.name.toUpperCase();
        if (code != _selectedCategoryFilter &&
            name != _selectedCategoryFilter) {
          return false;
        }
      }

      final itemBatches = _activeBatchesForItem(item.id);
      final soh = _stockOnHand(item.id);

      if (_selectedStatusFilter == 'EXPIRED') {
        if (!itemBatches.any((b) => b.isExpired(now))) return false;
      } else if (_selectedStatusFilter == 'EXPIRING_SOON') {
        if (!itemBatches.any((b) =>
            !b.isExpired(now) && b.isExpiringSoon(days: 90, fromDate: now))) {
          return false;
        }
      } else if (_selectedStatusFilter == 'LOW_STOCK') {
        if (soh > item.reorderLevel) return false;
      }

      if (_searchQuery.isNotEmpty &&
          !item.name.toLowerCase().contains(_searchQuery.toLowerCase())) {
        return false;
      }
      return true;
    }).toList();

    filtered.sort((a, b) {
      switch (_sortMode) {
        case StockSortMode.nameAsc:
          return a.name.toLowerCase().compareTo(b.name.toLowerCase());
        case StockSortMode.sohAsc:
          return _stockOnHand(a.id).compareTo(_stockOnHand(b.id));
        case StockSortMode.sohDesc:
          return _stockOnHand(b.id).compareTo(_stockOnHand(a.id));
        case StockSortMode.fefo:
          final aBatches = _activeBatchesForItem(a.id);
          final bBatches = _activeBatchesForItem(b.id);
          final aSoh = _stockOnHand(a.id);
          final bSoh = _stockOnHand(b.id);

          int tier(List<StockBatch> batches, int soh) {
            if (batches.any((b) => b.isExpired(now))) return 0;
            if (batches.any((b) => b.isExpiringSoon(days: 30, fromDate: now)))
              return 1;
            if (batches.any((b) => b.isExpiringSoon(days: 90, fromDate: now)))
              return 2;
            if (batches.isNotEmpty) return 3;
            if (soh > 0) return 4;
            return 5;
          }

          final aTier = tier(aBatches, aSoh);
          final bTier = tier(bBatches, bSoh);
          if (aTier != bTier) {
            return aTier.compareTo(bTier);
          }

          if (aBatches.isNotEmpty && bBatches.isNotEmpty) {
            final cmp =
                aBatches.first.expiryDate.compareTo(bBatches.first.expiryDate);
            if (cmp != 0) return cmp;
          }

          return a.name.toLowerCase().compareTo(b.name.toLowerCase());
      }
    });

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: GSSpacing.md,
            vertical: GSSpacing.sm,
          ),
          decoration: BoxDecoration(
            color: brand.cardSolid,
            border: Border(bottom: BorderSide(color: brand.border)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    'Formulary & Consumables (${_items.length} items)',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        key: const Key('btn_seed_formulary'),
                        onPressed: _seedStandardFormulary,
                        icon: const Icon(Icons.sync, size: 16),
                        label: const Text('Seed Catalog'),
                      ),
                      FilledButton.icon(
                        key: const Key('btn_add_stock_item'),
                        onPressed: () => _openStockItemDialog(),
                        icon: const Icon(Icons.add, size: 16),
                        label: const Text('Add Item'),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextField(
                decoration: InputDecoration(
                  hintText: 'Search medicines, consumables, commodities...',
                  prefixIcon: const Icon(Icons.search, size: 20),
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                onChanged: (val) => setState(() => _searchQuery = val.trim()),
              ),
              const SizedBox(height: 8),
              // Sort dropdown & Status filter chips
              Row(
                children: [
                  Icon(Icons.sort, size: 16, color: brand.muted),
                  const SizedBox(width: 6),
                  Expanded(
                    child: DropdownButton<StockSortMode>(
                      key: const Key('dropdown_stock_sort'),
                      value: _sortMode,
                      isDense: true,
                      isExpanded: true,
                      underline: const SizedBox(),
                      items: StockSortMode.values.map((mode) {
                        return DropdownMenuItem(
                          value: mode,
                          child: Text(
                            mode.label,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) setState(() => _sortMode = val);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _statusFilterChip('ALL', 'All Stock (${_items.length})'),
                    const SizedBox(width: 6),
                    if (expiredBatches.isNotEmpty) ...[
                      _statusFilterChip(
                        'EXPIRED',
                        '⚠️ Expired (${expiredBatches.length})',
                        isAlert: true,
                      ),
                      const SizedBox(width: 6),
                    ],
                    if (expiringSoonBatches.isNotEmpty) ...[
                      _statusFilterChip(
                        'EXPIRING_SOON',
                        '⏱️ Expiring ≤90d (${expiringSoonBatches.length})',
                        isWarning: true,
                      ),
                      const SizedBox(width: 6),
                    ],
                    _statusFilterChip(
                      'LOW_STOCK',
                      '📉 Low Stock (${lowStockItems.length})',
                    ),
                  ],
                ),
              ),
              if (expiredBatches.isNotEmpty ||
                  expiringSoonBatches.isNotEmpty ||
                  lowStockItems.isNotEmpty) ...[
                const SizedBox(height: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  decoration: BoxDecoration(
                    color: expiredBatches.isNotEmpty
                        ? const Color(0xFFFEF2F2)
                        : (expiringSoonBatches.isNotEmpty
                            ? const Color(0xFFFFFBEB)
                            : const Color(0xFFF0FDF4)),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: expiredBatches.isNotEmpty
                          ? const Color(0xFFFCA5A5)
                          : (expiringSoonBatches.isNotEmpty
                              ? const Color(0xFFFCD34D)
                              : const Color(0xFFBBF7D0)),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        expiredBatches.isNotEmpty
                            ? Icons.warning_amber_rounded
                            : (expiringSoonBatches.isNotEmpty
                                ? Icons.access_time_filled_rounded
                                : Icons.info_outline),
                        color: expiredBatches.isNotEmpty
                            ? const Color(0xFFDC2626)
                            : (expiringSoonBatches.isNotEmpty
                                ? const Color(0xFFD97706)
                                : const Color(0xFF16A34A)),
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          expiredBatches.isNotEmpty
                              ? '⚠️ ${expiredBatches.length} batch(es) EXPIRED in store! Quarantined / Do Not Dispense. Auto-sorted to top.'
                              : (expiringSoonBatches.isNotEmpty
                                  ? '⏱️ ${expiringSoonBatches.length} batch(es) expiring within 90 days — prioritized by FEFO expiry date.'
                                  : '📉 ${lowStockItems.length} item(s) at or below reorder level.'),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: expiredBatches.isNotEmpty
                                ? const Color(0xFF991B1B)
                                : (expiringSoonBatches.isNotEmpty
                                    ? const Color(0xFF92400E)
                                    : const Color(0xFF166534)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _categoryFilterChip('ALL', 'All Items'),
                    const SizedBox(width: 6),
                    _categoryFilterChip('MEDICINE', 'Medicines'),
                    const SizedBox(width: 6),
                    _categoryFilterChip('CONSUMABLE', 'Clinical Consumables'),
                    const SizedBox(width: 6),
                    _categoryFilterChip(
                        'PROGRAM_COMMODITY', 'FP & Commodities'),
                    const SizedBox(width: 6),
                    _categoryFilterChip('LAB_SUPPLY', 'Lab Supplies'),
                    const SizedBox(width: 6),
                    _categoryFilterChip('EQUIPMENT', 'Equipment & Furniture'),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? SingleChildScrollView(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(GSSpacing.md),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.inventory_2_outlined,
                              size: 40, color: brand.muted),
                          const SizedBox(height: 8),
                          Text(
                            'No stock items found.',
                            style: TextStyle(color: brand.muted),
                          ),
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                            onPressed: _seedStandardFormulary,
                            icon: const Icon(Icons.cloud_download, size: 16),
                            label: const Text(
                                'Seed Standard Formulary & Consumables'),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(GSSpacing.md),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final item = filtered[index];
                    final soh = _stockOnHand(item.id);
                    final itemBatches = _activeBatchesForItem(item.id);
                    final firstBatch = itemBatches.firstOrNull;

                    return Container(
                      margin: const EdgeInsets.only(bottom: GSSpacing.sm),
                      padding: const EdgeInsets.all(GSSpacing.md),
                      decoration: BoxDecoration(
                        color: brand.cardSolid,
                        borderRadius: BorderRadius.circular(brand.cardRadius),
                        border: Border.all(
                          color: firstBatch != null && firstBatch.isExpired(now)
                              ? const Color(0xFFFCA5A5)
                              : brand.border,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  item.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: soh == 0
                                          ? const Color(0xFFFEE2E2)
                                          : (soh <= item.reorderLevel
                                              ? const Color(0xFFFEF3C7)
                                              : const Color(0xFFDCFCE7)),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      soh == 0
                                          ? 'Out of Stock'
                                          : '$soh ${item.unit}',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 12,
                                        color: soh == 0
                                            ? const Color(0xFF991B1B)
                                            : (soh <= item.reorderLevel
                                                ? const Color(0xFF92400E)
                                                : const Color(0xFF166534)),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  IconButton(
                                    key: Key('btn_edit_${item.id}'),
                                    icon: const Icon(Icons.edit_outlined,
                                        size: 18),
                                    tooltip: 'Edit Item Details',
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(),
                                    onPressed: () => _openStockItemDialog(item),
                                  ),
                                  const SizedBox(width: 6),
                                  IconButton(
                                    key: Key('btn_delete_${item.id}'),
                                    icon: const Icon(Icons.delete_outline,
                                        size: 18, color: Color(0xFFDC2626)),
                                    tooltip: 'Remove Item',
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(),
                                    onPressed: () => _confirmDeleteItem(item),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              StatBadge.status(context, item.category.label),
                              if (item.nhisEligible)
                                StatBadge(
                                  label: 'NHIS Tariff',
                                  color: brand.cardSolid,
                                  textColor: brand.primary,
                                ),
                              Text(
                                'Reorder Level: ${item.reorderLevel} ${item.unit}',
                                style:
                                    TextStyle(fontSize: 11, color: brand.muted),
                              ),
                            ],
                          ),
                          // FEFO & Expiry Alert / Recommendation
                          if (firstBatch != null) ...[
                            if (firstBatch.isExpired(now))
                              Container(
                                margin: const EdgeInsets.only(top: 8),
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFEF2F2),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                      color: const Color(0xFFFCA5A5)),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.dangerous,
                                        size: 18, color: Color(0xFFDC2626)),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          const Text(
                                            '⛔ EXPIRED BATCH — QUARANTINE / DO NOT DISPENSE',
                                            style: TextStyle(
                                              fontWeight: FontWeight.w800,
                                              fontSize: 11,
                                              color: Color(0xFF991B1B),
                                            ),
                                          ),
                                          Text(
                                            'Batch ${firstBatch.batchNumber} expired on ${firstBatch.expiryDate} (${firstBatch.quantityRemaining} ${item.unit} remaining). Remove from shelf.',
                                            style: const TextStyle(
                                                fontSize: 11,
                                                color: Color(0xFF7F1D1D)),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            else if (firstBatch.isExpiringSoon(
                                days: 30, fromDate: now))
                              Container(
                                margin: const EdgeInsets.only(top: 8),
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFF7ED),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                      color: const Color(0xFFFDBA74)),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.timer,
                                        size: 18, color: Color(0xFFEA580C)),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            '⚡ FEFO USE FIRST: CRITICAL (${firstBatch.daysUntilExpiry(now)} days left)',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w800,
                                              fontSize: 11,
                                              color: Color(0xFFC2410C),
                                            ),
                                          ),
                                          Text(
                                            'Dispense Batch ${firstBatch.batchNumber} (Exp: ${firstBatch.expiryDate}) first. Stock: ${firstBatch.quantityRemaining} ${item.unit}',
                                            style: const TextStyle(
                                                fontSize: 11,
                                                color: Color(0xFF9A3412)),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            else if (firstBatch.isExpiringSoon(
                                days: 90, fromDate: now))
                              Container(
                                margin: const EdgeInsets.only(top: 8),
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFFBEB),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                      color: const Color(0xFFFDE68A)),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.schedule,
                                        size: 18, color: Color(0xFFD97706)),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            '⏱️ FEFO USE FIRST (Expires in ${firstBatch.daysUntilExpiry(now)} days)',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w800,
                                              fontSize: 11,
                                              color: Color(0xFFB45309),
                                            ),
                                          ),
                                          Text(
                                            'Pick Batch ${firstBatch.batchNumber} (Exp: ${firstBatch.expiryDate}) next • ${firstBatch.quantityRemaining} ${item.unit} available',
                                            style: const TextStyle(
                                                fontSize: 11,
                                                color: Color(0xFF78350F)),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            else
                              Container(
                                margin: const EdgeInsets.only(top: 8),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 6),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF0FDF4),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                      color: const Color(0xFFBBF7D0)),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.check_circle_outline,
                                        size: 16, color: Color(0xFF16A34A)),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        'FEFO Next Pick: Batch ${firstBatch.batchNumber} (Exp: ${firstBatch.expiryDate}) • ${firstBatch.quantityRemaining} ${item.unit}',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: Color(0xFF15803D),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                          const SizedBox(height: 6),
                          Text(
                            itemBatches.isEmpty
                                ? 'No active batches in store.'
                                : 'All Batches (FEFO order): ${itemBatches.map((b) => "${b.batchNumber} (exp ${b.expiryDate}: ${b.quantityRemaining})").join(" • ")}',
                            style: TextStyle(fontSize: 11, color: brand.muted),
                          ),
                          if (soh > 0) ...[
                            const SizedBox(height: 8),
                            Align(
                              alignment: Alignment.centerRight,
                              child: OutlinedButton.icon(
                                key: Key('btn_dispense_${item.id}'),
                                style: OutlinedButton.styleFrom(
                                  visualDensity: VisualDensity.compact,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                ),
                                onPressed: () => _openQuickDispenseDialog(item),
                                icon: const Icon(Icons.outbox, size: 14),
                                label: const Text('Quick Dispense',
                                    style: TextStyle(fontSize: 12)),
                              ),
                            ),
                          ],
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _statusFilterChip(String filterKey, String label,
      {bool isAlert = false, bool isWarning = false}) {
    final isSelected = _selectedStatusFilter == filterKey;
    final color = isAlert
        ? const Color(0xFFDC2626)
        : (isWarning ? const Color(0xFFD97706) : null);

    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
          color: isSelected ? (color != null ? Colors.white : null) : color,
        ),
      ),
      selectedColor: color,
      selected: isSelected,
      onSelected: (selected) {
        if (selected) {
          setState(() => _selectedStatusFilter = filterKey);
        }
      },
    );
  }

  Widget _categoryFilterChip(String filterKey, String label) {
    final isSelected = _selectedCategoryFilter == filterKey;
    return ChoiceChip(
      label: Text(label, style: const TextStyle(fontSize: 12)),
      selected: isSelected,
      onSelected: (selected) {
        if (selected) {
          setState(() => _selectedCategoryFilter = filterKey);
        }
      },
    );
  }

  Widget _buildReceiveTab(BuildContext context) {
    final brand = Theme.of(context).extension<GSBrandExtension>() ??
        GSBrandExtension.godsway;

    return ListView(
      padding: const EdgeInsets.all(GSSpacing.md),
      children: [
        _sectionHeader(context, 'RECEIVE NEW STOCK BATCH'),
        const SizedBox(height: GSSpacing.sm),
        Container(
          padding: const EdgeInsets.all(GSSpacing.md),
          decoration: BoxDecoration(
            color: brand.cardSolid,
            borderRadius: BorderRadius.circular(brand.cardRadius),
            border: Border.all(color: brand.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<StockItem>(
                isExpanded: true,
                initialValue: _selectedItemForReceive,
                decoration: const InputDecoration(labelText: 'Stock Item *'),
                items: _items.map((i) {
                  return DropdownMenuItem(value: i, child: Text(i.name));
                }).toList(),
                onChanged: (i) => setState(() => _selectedItemForReceive = i),
              ),
              const SizedBox(height: GSSpacing.md),
              TextFormField(
                controller: _batchNumCtrl,
                decoration: const InputDecoration(
                  labelText: 'Manufacturer Batch Number *',
                ),
              ),
              const SizedBox(height: GSSpacing.md),
              HealthOSDatePickerField(
                controller: _expiryCtrl,
                label: 'Expiry Date (DD-MM-YYYY) *',
                firstDate: DateTime.now(),
                lastDate: DateTime.now().add(const Duration(days: 365 * 10)),
              ),
              const SizedBox(height: GSSpacing.md),
              TextFormField(
                initialValue: _rcvQty.toString(),
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Quantity Received *',
                ),
                onChanged: (v) => _rcvQty = int.tryParse(v) ?? 10,
              ),
              const SizedBox(height: GSSpacing.lg),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: _receiveStock,
                  icon: const Icon(Icons.add_box),
                  label: const Text('Receive & Enter into Ledger'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _sectionHeader(BuildContext context, String title) {
    final brand = Theme.of(context).extension<GSBrandExtension>() ??
        GSBrandExtension.godsway;
    return Text(
      title,
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w800,
        color: brand.muted,
        letterSpacing: 0.6,
      ),
    );
  }
}
