import 'package:flutter/material.dart';
import 'package:gs_brand/gs_brand.dart';
import 'package:gs_ui/gs_ui.dart';
import '../data/shop_demo_store.dart';
import '../data/shop_models.dart';

class StockPage extends StatefulWidget {
  const StockPage({super.key, required this.store});
  final ShopDemoStore store;

  @override
  State<StockPage> createState() => _StockPageState();
}

class _StockPageState extends State<StockPage> {
  String _search = '';
  String _filter = 'All'; // 'All', 'In Stock', 'Low Stock', 'Out of Stock'

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        if (!widget.store.canAccessModule('stock')) {
          return const Padding(
            padding: EdgeInsets.all(16),
            child: GsPanel(
              child: Text(
                'Access restricted: your current staff role is not authorized to view or modify stock inventory.',
                style: TextStyle(fontSize: 16, color: GsColors.muted),
              ),
            ),
          );
        }
        final allItems = widget.store.items;
        final inStock = allItems.where((i) => i.onHand > i.lowStockThreshold).toList();
        final lowStock = allItems.where((i) => i.isLowStock).toList();
        final outOfStock = allItems.where((i) => i.isOutOfStock).toList();

        final filtered = allItems.where((item) {
          if (_filter == 'In Stock' && (item.isLowStock || item.isOutOfStock)) return false;
          if (_filter == 'Low Stock' && !item.isLowStock) return false;
          if (_filter == 'Out of Stock' && !item.isOutOfStock) return false;

          if (_search.isNotEmpty) {
            final query = _search.toLowerCase();
            return item.name.toLowerCase().contains(query) ||
                item.ref.toLowerCase().contains(query) ||
                item.category.toLowerCase().contains(query) ||
                item.barcode.contains(query);
          }
          return true;
        }).toList();

        return Scaffold(
          backgroundColor: GsColors.canvas,
          body: Column(
            children: [
              // Search & Filter Bar
              Container(
                color: GsColors.surface,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            decoration: InputDecoration(
                              hintText: 'Search items by name, ref, category...',
                              prefixIcon: const Icon(Icons.search, size: 22, color: GsColors.muted),
                              filled: true,
                              fillColor: GsColors.canvas,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: const BorderSide(color: GsColors.line),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: const BorderSide(color: GsColors.line),
                              ),
                            ),
                            onChanged: (val) => setState(() => _search = val.trim()),
                          ),
                        ),
                        const SizedBox(width: 12),
                        SizedBox(
                          height: 48,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: GsColors.teal,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                            ),
                            onPressed: () => _showAddProductDialog(context),
                            icon: const Icon(Icons.add, size: 20),
                            label: const Text('Add Item', style: TextStyle(fontWeight: FontWeight.w700)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _buildFilterChip('All', allItems.length),
                          const SizedBox(width: 8),
                          _buildFilterChip('In Stock', inStock.length),
                          const SizedBox(width: 8),
                          _buildFilterChip('Low Stock', lowStock.length, isWarning: true),
                          const SizedBox(width: 8),
                          _buildFilterChip('Out of Stock', outOfStock.length, isDanger: true),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Product List
              Expanded(
                child: filtered.isEmpty
                    ? Center(
                        child: Text(
                          _search.isEmpty
                              ? 'No products found under this filter.'
                              : 'No products match "$_search"',
                          style: const TextStyle(color: GsColors.muted, fontSize: 15),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: filtered.length,
                        separatorBuilder: (_, index) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final item = filtered[index];
                          return _buildItemCard(context, item);
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildFilterChip(String label, int count, {bool isWarning = false, bool isDanger = false}) {
    final isSelected = _filter == label;
    Color chipColor = GsColors.teal;
    if (isWarning) chipColor = const Color(0xFFD97706);
    if (isDanger) chipColor = GsColors.navActiveRed;

    return ChoiceChip(
      label: Text('$label ($count)'),
      selected: isSelected,
      selectedColor: chipColor,
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : GsColors.ink,
        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
        fontSize: 13,
      ),
      onSelected: (_) => setState(() => _filter = label),
    );
  }

  Widget _buildItemCard(BuildContext context, ItemRecord item) {
    Color badgeBg;
    Color badgeFg;
    String badgeText;

    if (item.onHand <= 0) {
      badgeBg = GsColors.navActiveRed.withValues(alpha: 0.12);
      badgeFg = GsColors.navActiveRed;
      badgeText = 'Out of Stock (0)';
    } else if (item.isLowStock) {
      badgeBg = const Color(0xFFFEF3C7);
      badgeFg = const Color(0xFFD97706);
      badgeText = 'Low Stock (${item.onHand})';
    } else {
      badgeBg = const Color(0xFFECFDF5);
      badgeFg = GsColors.emerald;
      badgeText = '${item.onHand} in stock';
    }

    return GsPanel(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: GsColors.ink,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Text(
                          item.ref,
                          style: const TextStyle(
                            fontSize: 12,
                            color: GsColors.muted,
                            fontFamily: 'monospace',
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '• ${item.category}',
                          style: const TextStyle(fontSize: 12, color: GsColors.muted),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '• per ${item.unit.name}',
                          style: const TextStyle(fontSize: 12, color: GsColors.muted),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  badgeText,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: badgeFg,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Selling Price', style: TextStyle(fontSize: 11, color: GsColors.muted)),
                  Text(
                    widget.store.formatCurrency(item.sellingPriceMinor),
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: GsColors.ink),
                  ),
                ],
              ),
              if (item.costPriceMinor > 0)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Cost Price', style: TextStyle(fontSize: 11, color: GsColors.muted)),
                    Text(
                      widget.store.formatCurrency(item.costPriceMinor),
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: GsColors.muted),
                    ),
                  ],
                ),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: GsColors.teal,
                  side: const BorderSide(color: GsColors.teal),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
                onPressed: () => _showAdjustStockDialog(context, item),
                icon: const Icon(Icons.tune, size: 16),
                label: const Text('Adjust', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showAdjustStockDialog(BuildContext context, ItemRecord item) {
    StockMovementReason selectedReason = StockMovementReason.receiveStock;
    final qtyCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showDialog<void>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: Text('Adjust Stock • ${item.name}'),
            content: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Current on-hand count: ${item.onHand} ${item.unit.name}s',
                        style: const TextStyle(fontWeight: FontWeight.w700, color: GsColors.muted),
                      ),
                      const SizedBox(height: 16),
                      const Text('Adjustment Type', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<StockMovementReason>(
                        initialValue: selectedReason,
                        isExpanded: true,
                        decoration: const InputDecoration(border: OutlineInputBorder()),
                        items: const [
                          DropdownMenuItem(
                            value: StockMovementReason.receiveStock,
                            child: Text('Receive Stock (+)'),
                          ),
                          DropdownMenuItem(
                            value: StockMovementReason.damageLoss,
                            child: Text('Damage / Breakage / Loss (-)'),
                          ),
                          DropdownMenuItem(
                            value: StockMovementReason.stockCountAudit,
                            child: Text('Physical Stock Count / Audit'),
                          ),
                        ],
                        onChanged: (val) {
                          if (val != null) setDialogState(() => selectedReason = val);
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: qtyCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: selectedReason == StockMovementReason.stockCountAudit
                              ? 'Counted Quantity on Hand *'
                              : 'Quantity to change *',
                          hintText: 'e.g. 10',
                          border: const OutlineInputBorder(),
                        ),
                        validator: (v) {
                          final val = int.tryParse((v ?? '').trim());
                          if (val == null || val < 0) return 'Enter a valid non-negative number';
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: noteCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Audited Note (Optional)',
                          hintText: 'e.g. Supplier delivery invoice #442',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogCtx),
                child: const Text('Cancel', style: TextStyle(color: GsColors.muted)),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: GsColors.teal,
                  foregroundColor: Colors.white,
                ),
                onPressed: () {
                  if (!(formKey.currentState?.validate() ?? false)) return;
                  final qty = int.parse(qtyCtrl.text.trim());

                  if (selectedReason == StockMovementReason.stockCountAudit) {
                    widget.store.setStockCount(
                      itemId: item.id,
                      countedQty: qty,
                      note: noteCtrl.text,
                    );
                  } else {
                    widget.store.adjustStock(
                      itemId: item.id,
                      changeQty: qty,
                      reason: selectedReason,
                      note: noteCtrl.text,
                    );
                  }

                  Navigator.pop(dialogCtx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Stock updated for ${item.name}')),
                  );
                },
                child: const Text('Save Adjustment', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showAddProductDialog(BuildContext context) {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController();
    final catCtrl = TextEditingController(text: 'General');
    final sellPriceCtrl = TextEditingController();
    final costPriceCtrl = TextEditingController();
    final onHandCtrl = TextEditingController(text: '0');
    final lowThresholdCtrl = TextEditingController(text: '5');
    final barcodeCtrl = TextEditingController();
    ItemUnit selectedUnit = ItemUnit.piece;

    showDialog<void>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: const Text('Add New Product', style: TextStyle(fontWeight: FontWeight.w700)),
            content: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextFormField(
                        controller: nameCtrl,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(labelText: 'Product Name *', border: OutlineInputBorder()),
                        validator: (v) => (v ?? '').trim().isEmpty ? 'Product name required' : null,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: catCtrl,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(labelText: 'Category *', border: OutlineInputBorder()),
                        validator: (v) => (v ?? '').trim().isEmpty ? 'Category required' : null,
                      ),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<ItemUnit>(
                        initialValue: selectedUnit,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'Unit *', border: OutlineInputBorder()),
                        items: ItemUnit.values
                            .map((u) => DropdownMenuItem(value: u, child: Text(u.name)))
                            .toList(),
                        onChanged: (val) {
                          if (val != null) setDialogState(() => selectedUnit = val);
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: sellPriceCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: InputDecoration(
                          labelText: 'Sell Price (${widget.store.currencySymbol}) *',
                          hintText: '0.00',
                          border: const OutlineInputBorder(),
                        ),
                        validator: (v) {
                          final val = double.tryParse((v ?? '').trim());
                          if (val == null || val < 0) return 'Invalid price';
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: costPriceCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: InputDecoration(
                          labelText: 'Cost Price (${widget.store.currencySymbol}) (Optional)',
                          hintText: '0.00',
                          border: const OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: onHandCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Initial Stock on Hand *', border: OutlineInputBorder()),
                        validator: (v) {
                          final val = int.tryParse((v ?? '').trim());
                          if (val == null || val < 0) return 'Invalid count';
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: lowThresholdCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Low Stock Alert Level', border: OutlineInputBorder()),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: barcodeCtrl,
                        decoration: const InputDecoration(labelText: 'Barcode / SKU / Ref (Optional)', border: OutlineInputBorder()),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogCtx),
                child: const Text('Cancel', style: TextStyle(color: GsColors.muted)),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: GsColors.teal,
                  foregroundColor: Colors.white,
                ),
                onPressed: () {
                  if (!(formKey.currentState?.validate() ?? false)) return;

                  final sellPrice = (double.parse(sellPriceCtrl.text.trim()) * 100).round();
                  final costPrice = costPriceCtrl.text.trim().isEmpty
                      ? 0
                      : (double.parse(costPriceCtrl.text.trim()) * 100).round();
                  final onHand = int.parse(onHandCtrl.text.trim());
                  final lowThreshold = int.tryParse(lowThresholdCtrl.text.trim()) ?? 5;

                  widget.store.addItem(
                    name: nameCtrl.text,
                    category: catCtrl.text,
                    unit: selectedUnit,
                    sellingPriceMinor: sellPrice,
                    costPriceMinor: costPrice,
                    onHand: onHand,
                    lowStockThreshold: lowThreshold,
                    barcode: barcodeCtrl.text,
                  );

                  Navigator.pop(dialogCtx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Product "${nameCtrl.text}" added to stock')),
                  );
                },
                child: const Text('Add Product', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ],
          );
        },
      ),
    );
  }
}
