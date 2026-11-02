import 'package:flutter/material.dart';
import 'package:gs_admin/gs_admin.dart';
import 'package:gs_brand/gs_brand.dart';
import 'package:gs_ui/gs_ui.dart';
import '../data/shop_demo_store.dart';
import '../data/shop_models.dart';
import '../widgets/pos_receipt.dart';
import '../widgets/shift_management_dialog.dart';

class SellPage extends StatefulWidget {
  const SellPage({super.key, required this.store});
  final ShopDemoStore store;

  @override
  State<SellPage> createState() => _SellPageState();
}

class _SellPageState extends State<SellPage> {
  String _searchQuery = '';
  String _selectedCategory = 'All';

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        if (!widget.store.canAccessModule('sell')) {
          return const Padding(
            padding: EdgeInsets.all(16),
            child: GsPanel(
              child: Text(
                'Access restricted: your current staff role is not authorized to operate the point-of-sale register.',
                style: TextStyle(fontSize: 16, color: GsColors.muted),
              ),
            ),
          );
        }
        final categories = ['All', ...widget.store.items.map((i) => i.category).toSet()];
        
        final filteredItems = widget.store.items.where((item) {
          final matchesCategory = _selectedCategory == 'All' || item.category == _selectedCategory;
          final matchesSearch = _searchQuery.isEmpty ||
              item.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
              item.ref.toLowerCase().contains(_searchQuery.toLowerCase()) ||
              item.barcode.contains(_searchQuery);
          return matchesCategory && matchesSearch;
        }).toList();

        final hasCart = widget.store.cartCount > 0;

        return Scaffold(
          backgroundColor: GsColors.canvas,
          body: Column(
            children: [
              // Search & Categories Header
              Container(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                color: GsColors.surface,
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            decoration: InputDecoration(
                              hintText: 'Search products by name, ref, or barcode...',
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
                            onChanged: (val) => setState(() => _searchQuery = val.trim()),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton.filledTonal(
                          tooltip: widget.store.hasActiveShift
                              ? 'Shift ${widget.store.activeShift!.shiftNo} • Drawer: ${widget.store.formatCurrency(widget.store.activeShift!.expectedCashMinor)}'
                              : 'No Shift Active • Start Shift',
                          icon: Icon(
                            Icons.point_of_sale,
                            color: widget.store.hasActiveShift ? GsColors.emerald : const Color(0xFFD97706),
                          ),
                          onPressed: () => showShiftManagementSheet(context, widget.store),
                        ),
                        if (widget.store.sales.isNotEmpty) ...[
                          const SizedBox(width: 8),
                          IconButton.filledTonal(
                            tooltip: 'Recent Receipts (${widget.store.sales.length})',
                            icon: const Icon(Icons.receipt_long, color: GsColors.teal),
                            onPressed: () => _showReceiptsHistoryDialog(context),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 8),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: categories.map((cat) {
                          final isSelected = _selectedCategory == cat;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(cat),
                              selected: isSelected,
                              selectedColor: GsColors.teal,
                              labelStyle: TextStyle(
                                color: isSelected ? Colors.white : GsColors.ink,
                                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                              ),
                              onSelected: (_) => setState(() => _selectedCategory = cat),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
              ),

              // Product Catalog List
              Expanded(
                child: filteredItems.isEmpty
                    ? Center(
                        child: Text(
                          _searchQuery.isEmpty
                              ? 'No products available in this category'
                              : 'No products match "$_searchQuery"',
                          style: const TextStyle(color: GsColors.muted, fontSize: 15),
                        ),
                      )
                    : ListView.separated(
                        padding: EdgeInsets.fromLTRB(16, 12, 16, hasCart ? 100 : 24),
                        itemCount: filteredItems.length,
                        separatorBuilder: (_, index) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final item = filteredItems[index];
                          final inCartQty = widget.store.cart[item.id] ?? 0;

                          return GsPanel(
                            padding: const EdgeInsets.all(12),
                            child: Row(
                              children: [
                                // Item Thumbnail / Icon
                                Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    color: GsColors.softTeal,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Icon(Icons.inventory_2_outlined, color: GsColors.teal, size: 26),
                                ),
                                const SizedBox(width: 12),
                                // Item details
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
                                      const SizedBox(height: 2),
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
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                            decoration: BoxDecoration(
                                              color: item.onHand <= 0
                                                  ? GsColors.navActiveRed.withValues(alpha: 0.12)
                                                  : (item.isLowStock
                                                      ? const Color(0xFFFEF3C7)
                                                      : const Color(0xFFECFDF5)),
                                              borderRadius: BorderRadius.circular(4),
                                            ),
                                            child: Text(
                                              '${item.onHand} in stock',
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w600,
                                                color: item.onHand <= 0
                                                    ? GsColors.navActiveRed
                                                    : (item.isLowStock
                                                        ? const Color(0xFFD97706)
                                                        : GsColors.emerald),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        widget.store.formatCurrency(item.sellingPriceMinor),
                                        style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w800,
                                          color: GsColors.ink,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                                // Cart counter / Add button
                                if (inCartQty > 0)
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        icon: const Icon(Icons.remove_circle_outline, color: GsColors.navActiveRed),
                                        onPressed: () => widget.store.removeFromCart(item.id),
                                      ),
                                      Text(
                                        '$inCartQty',
                                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.add_circle, color: GsColors.teal),
                                        onPressed: () => widget.store.addToCart(item),
                                      ),
                                    ],
                                  )
                                else
                                  ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: GsColors.teal,
                                      foregroundColor: Colors.white,
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                                    ),
                                    onPressed: () => widget.store.addToCart(item),
                                    child: const Text('Add', style: TextStyle(fontWeight: FontWeight.w700)),
                                  ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),

          // Bottom Cart Bar (if items in cart)
          bottomNavigationBar: hasCart
              ? Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: const BoxDecoration(
                    color: GsColors.surface,
                    boxShadow: [
                      BoxShadow(color: Color(0x1F000000), blurRadius: 10, offset: Offset(0, -2)),
                    ],
                  ),
                  child: SafeArea(
                    child: Row(
                      children: [
                        // Cart count & total
                        Expanded(
                          child: InkWell(
                            onTap: () => _showCartSheet(context),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(Icons.shopping_bag_outlined, size: 18, color: GsColors.teal),
                                    const SizedBox(width: 4),
                                    Text(
                                      '${widget.store.cartCount} items',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: GsColors.muted,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    const Icon(Icons.keyboard_arrow_up, size: 18, color: GsColors.muted),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  widget.store.formatCurrency(widget.store.cartSubtotalMinor),
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: GsColors.ink,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        // Checkout Button
                        SizedBox(
                          height: 52,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: GsColors.emerald,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              padding: const EdgeInsets.symmetric(horizontal: 24),
                            ),
                            onPressed: () => _showCheckoutDialog(context),
                            icon: const Icon(Icons.check_circle_outline, size: 20),
                            label: const Text(
                              'Checkout',
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : null,
        );
      },
    );
  }

  void _showCartSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: GsColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final cartItems = widget.store.cart.entries.map((e) {
              final item = widget.store.items.firstWhere((i) => i.id == e.key);
              return MapEntry(item, e.value);
            }).toList();

            return Container(
              padding: const EdgeInsets.all(20),
              constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.75),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Current Cart',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                      ),
                      TextButton.icon(
                        onPressed: () {
                          widget.store.clearCart();
                          Navigator.pop(ctx);
                        },
                        icon: const Icon(Icons.delete_outline, size: 18, color: GsColors.navActiveRed),
                        label: const Text('Clear', style: TextStyle(color: GsColors.navActiveRed)),
                      ),
                    ],
                  ),
                  const Divider(),
                  Expanded(
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: cartItems.length,
                      separatorBuilder: (_, index) => const Divider(height: 1),
                      itemBuilder: (context, idx) {
                        final entry = cartItems[idx];
                        final item = entry.key;
                        final qty = entry.value;
                        final lineTotal = item.sellingPriceMinor * qty;

                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(item.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${widget.store.formatCurrency(item.sellingPriceMinor)} each',
                                      style: const TextStyle(fontSize: 12, color: GsColors.muted),
                                    ),
                                  ],
                                ),
                              ),
                              Row(
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.remove_circle_outline, color: GsColors.navActiveRed),
                                    onPressed: () {
                                      widget.store.removeFromCart(item.id);
                                      setModalState(() {});
                                      if (widget.store.cart.isEmpty) Navigator.pop(ctx);
                                    },
                                  ),
                                  Text('$qty', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                                  IconButton(
                                    icon: const Icon(Icons.add_circle, color: GsColors.teal),
                                    onPressed: () {
                                      widget.store.addToCart(item);
                                      setModalState(() {});
                                    },
                                  ),
                                ],
                              ),
                              const SizedBox(width: 8),
                              SizedBox(
                                width: 70,
                                child: Text(
                                  widget.store.formatCurrency(lineTotal),
                                  textAlign: TextAlign.end,
                                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                  const Divider(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Total Amount', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                      Text(
                        widget.store.formatCurrency(widget.store.cartSubtotalMinor),
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: GsColors.ink),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: GsColors.emerald,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      onPressed: () {
                        Navigator.pop(ctx);
                        _showCheckoutDialog(context);
                      },
                      icon: const Icon(Icons.check_circle_outline),
                      label: const Text('Proceed to Checkout', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  int _parseMinor(String text) {
    final clean = text.trim().replaceAll(',', '');
    if (clean.isEmpty) return 0;
    final val = double.tryParse(clean);
    if (val == null || val < 0) return 0;
    return (val * 100).round();
  }

  void _showCheckoutDialog(BuildContext context) {
    PaymentMethod selectedMethod = PaymentMethod.cash;
    String paymentRef = '';
    String? selectedCustomerId;
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final totalMinor = widget.store.cartSubtotalMinor;
    final totalCedi = totalMinor / 100.0;
    final tenderedCtrl = TextEditingController(
      text: totalCedi.toStringAsFixed(2),
    );
    final creditPaidCtrl = TextEditingController(text: '0.00');
    PaymentMethod creditPaidMethod = PaymentMethod.cash;
    final creditPaidRefCtrl = TextEditingController();

    // Standard cash denominations to suggest
    final billSuggestions = <int>[];
    for (final note in [5, 10, 20, 50, 100, 200]) {
      if (note >= totalCedi.ceil()) {
        billSuggestions.add(note);
      }
    }
    if (billSuggestions.isEmpty) {
      final nextHundred = ((totalCedi / 100).ceil()) * 100;
      billSuggestions.add(nextHundred);
      billSuggestions.add(nextHundred + 100);
    }

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Row(
                children: [
                  const Icon(Icons.point_of_sale, color: GsColors.teal),
                  const SizedBox(width: 10),
                  const Text('Complete Sale', style: TextStyle(fontWeight: FontWeight.w700)),
                ],
              ),
              content: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Form(
                  key: formKey,
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Amount Banner
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: const Color(0xFFECFDF5),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: GsColors.emerald.withValues(alpha: 0.3)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Total Payable', style: TextStyle(fontSize: 13, color: GsColors.muted, fontWeight: FontWeight.w600)),
                              const SizedBox(height: 2),
                              Text(
                                widget.store.formatCurrency(widget.store.cartSubtotalMinor),
                                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: GsColors.ink),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Payment Tender choices
                        const Text('Payment Tender', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: _buildTenderChoice(
                                label: 'Cash',
                                icon: Icons.payments_outlined,
                                isSelected: selectedMethod == PaymentMethod.cash,
                                onTap: () => setDialogState(() => selectedMethod = PaymentMethod.cash),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _buildTenderChoice(
                                label: 'MoMo',
                                icon: Icons.phone_android_outlined,
                                isSelected: selectedMethod == PaymentMethod.momo,
                                onTap: () => setDialogState(() => selectedMethod = PaymentMethod.momo),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _buildTenderChoice(
                                label: 'Credit',
                                icon: Icons.receipt_long_outlined,
                                isSelected: selectedMethod == PaymentMethod.credit,
                                onTap: () => setDialogState(() => selectedMethod = PaymentMethod.credit),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // Tender specific inputs
                        if (selectedMethod == PaymentMethod.cash) ...[
                          const Text(
                            'Cash Tendered & Balance',
                            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                          ),
                          const SizedBox(height: 6),
                          // Quick tender chips
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                ActionChip(
                                  avatar: const Icon(Icons.check, size: 16, color: GsColors.teal),
                                  label: Text('Exact (${widget.store.formatCurrency(totalMinor)})'),
                                  onPressed: () {
                                    tenderedCtrl.text = totalCedi.toStringAsFixed(2);
                                    setDialogState(() {});
                                  },
                                ),
                                ...billSuggestions.map((bill) => Padding(
                                      padding: const EdgeInsets.only(left: 6),
                                      child: ActionChip(
                                        label: Text('${widget.store.currencySymbol} $bill'),
                                        onPressed: () {
                                          tenderedCtrl.text = bill.toDouble().toStringAsFixed(2);
                                          setDialogState(() {});
                                        },
                                      ),
                                    )),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: tenderedCtrl,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: InputDecoration(
                              labelText: 'Amount Handed by Customer (${widget.store.currencySymbol}) *',
                              hintText: totalCedi.toStringAsFixed(2),
                              prefixIcon: const Icon(Icons.payments_outlined, color: GsColors.teal),
                              border: const OutlineInputBorder(),
                            ),
                            onChanged: (_) => setDialogState(() {}),
                            validator: (v) {
                              if (selectedMethod != PaymentMethod.cash) return null;
                              final val = _parseMinor(v ?? '');
                              if (val < totalMinor) {
                                return 'Tender must be at least ${widget.store.formatCurrency(totalMinor)}';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),
                          // Live Change / Balance Card
                          Builder(builder: (_) {
                            final tendered = _parseMinor(tenderedCtrl.text);
                            final isSufficient = tendered >= totalMinor;
                            final changeMinor = isSufficient ? (tendered - totalMinor) : 0;
                            final shortMinor = !isSufficient ? (totalMinor - tendered) : 0;

                            if (isSufficient) {
                              return Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFECFDF5),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: GsColors.emerald, width: 1.5),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: const [
                                          Text(
                                            'CHANGE TO CUSTOMER',
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w800,
                                              color: GsColors.emerald,
                                              letterSpacing: 0.5,
                                            ),
                                          ),
                                          Text(
                                            'Return this amount',
                                            style: TextStyle(fontSize: 11, color: GsColors.muted),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      widget.store.formatCurrency(changeMinor),
                                      style: const TextStyle(
                                        fontSize: 22,
                                        fontWeight: FontWeight.w900,
                                        color: GsColors.emerald,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            } else {
                              return Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFEF2F2),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: GsColors.navActiveRed, width: 1.5),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: const [
                                          Text(
                                            'AMOUNT SHORT',
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w800,
                                              color: GsColors.navActiveRed,
                                              letterSpacing: 0.5,
                                            ),
                                          ),
                                          Text(
                                            'Customer has underpaid',
                                            style: TextStyle(fontSize: 11, color: GsColors.muted),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      widget.store.formatCurrency(shortMinor),
                                      style: const TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w900,
                                        color: GsColors.navActiveRed,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }
                          }),
                        ] else if (selectedMethod == PaymentMethod.momo) ...[
                          TextFormField(
                            decoration: const InputDecoration(
                              labelText: 'MoMo Reference / Phone *',
                              hintText: 'e.g. 024 478 9900 or TXN12345',
                              border: OutlineInputBorder(),
                            ),
                            onChanged: (val) => paymentRef = val,
                            validator: (v) => (v ?? '').trim().isEmpty ? 'MoMo reference required' : null,
                          ),
                        ] else if (selectedMethod == PaymentMethod.credit) ...[
                          const Text('Select or Add Debtor Customer', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                          const SizedBox(height: 8),
                          if (widget.store.customers.isNotEmpty) ...[
                            DropdownButtonFormField<String>(
                              initialValue: selectedCustomerId,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Existing Customer',
                                border: OutlineInputBorder(),
                              ),
                              items: [
                                const DropdownMenuItem(value: null, child: Text('+ Create New Customer Below')),
                                ...widget.store.customers.map((c) => DropdownMenuItem(
                                      value: c.id,
                                      child: Text('${c.name} (${c.phone.isEmpty ? "No phone" : c.phone})'),
                                    )),
                              ],
                              onChanged: (val) => setDialogState(() => selectedCustomerId = val),
                            ),
                            const SizedBox(height: 16),
                          ],
                          if (selectedCustomerId == null) ...[
                            TextFormField(
                              controller: nameCtrl,
                              textCapitalization: TextCapitalization.words,
                              decoration: const InputDecoration(
                                labelText: 'Customer Full Name *',
                                border: OutlineInputBorder(),
                              ),
                              validator: (v) {
                                if (selectedCustomerId != null) return null;
                                return (v ?? '').trim().isEmpty ? 'Customer name required' : null;
                              },
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: phoneCtrl,
                              keyboardType: TextInputType.phone,
                              decoration: const InputDecoration(
                                labelText: 'Ghana Phone (10 digits) *',
                                hintText: '024 478 9900',
                                border: OutlineInputBorder(),
                              ),
                              validator: (v) {
                                if (selectedCustomerId != null) return null;
                                return validateGhanaPhone(v ?? '', required: true);
                              },
                            ),
                            const SizedBox(height: 20),
                          ],

                          // Initial Part-Payment on Credit
                          const Text(
                            'Initial Part-Payment / Deposit (Optional)',
                            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'If customer pays part of the bill now, record it here:',
                            style: TextStyle(fontSize: 12, color: GsColors.muted),
                          ),
                          const SizedBox(height: 8),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                ActionChip(
                                  label: const Text('None (0.00)'),
                                  onPressed: () {
                                    creditPaidCtrl.text = '0.00';
                                    setDialogState(() {});
                                  },
                                ),
                                if (totalMinor >= 200) ...[
                                  const SizedBox(width: 6),
                                  ActionChip(
                                    label: Text('Half (${widget.store.formatCurrency((totalMinor / 2).round())})'),
                                    onPressed: () {
                                      creditPaidCtrl.text = (((totalMinor / 2).round()) / 100.0).toStringAsFixed(2);
                                      setDialogState(() {});
                                    },
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: creditPaidCtrl,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: InputDecoration(
                              labelText: 'Initial Amount Paid (${widget.store.currencySymbol})',
                              hintText: '0.00',
                              prefixIcon: const Icon(Icons.savings_outlined, color: GsColors.teal),
                              border: const OutlineInputBorder(),
                            ),
                            onChanged: (_) => setDialogState(() {}),
                            validator: (v) {
                              if (selectedMethod != PaymentMethod.credit) return null;
                              final val = _parseMinor(v ?? '');
                              if (val < 0) return 'Cannot be negative';
                              if (val > totalMinor) {
                                return 'Deposit cannot exceed total (${widget.store.formatCurrency(totalMinor)})';
                              }
                              return null;
                            },
                          ),
                          // If deposit > 0, select deposit payment method
                          Builder(builder: (_) {
                            final depositMinor = _parseMinor(creditPaidCtrl.text);
                            final netDebtMinor = (totalMinor - depositMinor) > 0 ? (totalMinor - depositMinor) : 0;

                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (depositMinor > 0) ...[
                                  const SizedBox(height: 10),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 4,
                                    crossAxisAlignment: WrapCrossAlignment.center,
                                    children: [
                                      const Text('Deposit Paid Via: ', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                                      ChoiceChip(
                                        label: const Text('Cash'),
                                        selected: creditPaidMethod == PaymentMethod.cash,
                                        selectedColor: GsColors.teal,
                                        labelStyle: TextStyle(
                                          color: creditPaidMethod == PaymentMethod.cash ? Colors.white : GsColors.ink,
                                          fontWeight: FontWeight.w700,
                                        ),
                                        onSelected: (_) => setDialogState(() => creditPaidMethod = PaymentMethod.cash),
                                      ),
                                      ChoiceChip(
                                        label: const Text('MoMo'),
                                        selected: creditPaidMethod == PaymentMethod.momo,
                                        selectedColor: GsColors.teal,
                                        labelStyle: TextStyle(
                                          color: creditPaidMethod == PaymentMethod.momo ? Colors.white : GsColors.ink,
                                          fontWeight: FontWeight.w700,
                                        ),
                                        onSelected: (_) => setDialogState(() => creditPaidMethod = PaymentMethod.momo),
                                      ),
                                    ],
                                  ),
                                  if (creditPaidMethod == PaymentMethod.momo) ...[
                                    const SizedBox(height: 8),
                                    TextFormField(
                                      controller: creditPaidRefCtrl,
                                      decoration: const InputDecoration(
                                        labelText: 'MoMo Ref / Phone for Deposit (Optional)',
                                        border: OutlineInputBorder(),
                                        isDense: true,
                                      ),
                                    ),
                                  ],
                                ],
                                const SizedBox(height: 12),
                                // Live Credit Breakdown
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF9FAFB),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(color: GsColors.line),
                                  ),
                                  child: Column(
                                    children: [
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          const Text('Sale Total:', style: TextStyle(fontSize: 13, color: GsColors.muted)),
                                          Text(widget.store.formatCurrency(totalMinor), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                                        ],
                                      ),
                                      if (depositMinor > 0) ...[
                                        const SizedBox(height: 4),
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            const Text('Deposit Paid Now:', style: TextStyle(fontSize: 13, color: GsColors.emerald, fontWeight: FontWeight.w600)),
                                            Text(
                                              '- ${widget.store.formatCurrency(depositMinor)}',
                                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: GsColors.emerald),
                                            ),
                                          ],
                                        ),
                                      ],
                                      const Divider(height: 12),
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          const Expanded(
                                            child: Text('Debt Added to Credit Book:', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: GsColors.navActiveRed)),
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            widget.store.formatCurrency(netDebtMinor),
                                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: GsColors.navActiveRed),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            );
                          }),
                        ],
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
                    backgroundColor: GsColors.emerald,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () {
                    if (!(formKey.currentState?.validate() ?? false)) return;

                    int? amountTenderedMinor;
                    int initialPaidMinor = 0;
                    PaymentMethod initialPaidMethod = PaymentMethod.cash;
                    String initialPaidRef = '';

                    if (selectedMethod == PaymentMethod.cash) {
                      amountTenderedMinor = _parseMinor(tenderedCtrl.text);
                    } else if (selectedMethod == PaymentMethod.credit) {
                      initialPaidMinor = _parseMinor(creditPaidCtrl.text);
                      initialPaidMethod = creditPaidMethod;
                      initialPaidRef = creditPaidRefCtrl.text.trim();
                    }

                    final sale = widget.store.completeSale(
                      method: selectedMethod,
                      paymentRef: paymentRef,
                      customerId: selectedCustomerId,
                      newCustomerName: nameCtrl.text,
                      newCustomerPhone: phoneCtrl.text,
                      amountTenderedMinor: amountTenderedMinor,
                      initialPaidMinor: initialPaidMinor,
                      initialPaidMethod: initialPaidMethod,
                      initialPaidRef: initialPaidRef,
                    );

                    Navigator.pop(dialogCtx);
                    _showReceiptDialog(context, sale);
                  },
                  child: const Text('Record Sale', style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildTenderChoice({
    required String label,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? GsColors.softTeal : GsColors.canvas,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? GsColors.teal : GsColors.line,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Column(
          children: [
            Icon(icon, size: 22, color: isSelected ? GsColors.teal : GsColors.ink),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                color: isSelected ? GsColors.teal : GsColors.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showReceiptDialog(BuildContext context, SaleRecord sale) {
    showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => PosReceiptDialog(
        sale: sale,
        store: widget.store,
      ),
    );
  }

  void _showReceiptsHistoryDialog(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        final reversedSales = widget.store.sales.reversed.toList();
        return SafeArea(
          child: Container(
            constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.75),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.receipt_long, color: GsColors.teal),
                        const SizedBox(width: 8),
                        Text(
                          'Recent Sales Receipts (${reversedSales.length})',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: GsColors.ink),
                        ),
                      ],
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  'Tap any receipt to preview, print, or share an unalterable PNG receipt.',
                  style: TextStyle(fontSize: 13, color: GsColors.muted),
                ),
                const SizedBox(height: 12),
                if (reversedSales.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(
                      child: Text('No sales recorded yet today.', style: TextStyle(color: GsColors.muted)),
                    ),
                  )
                else
                  Expanded(
                    child: ListView.separated(
                      itemCount: reversedSales.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (_, index) {
                        final s = reversedSales[index];
                        return ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          leading: CircleAvatar(
                            backgroundColor: s.paymentMethod == PaymentMethod.cash
                                ? const Color(0xFFECFDF5)
                                : (s.paymentMethod == PaymentMethod.momo
                                    ? const Color(0xFFEFF6FF)
                                    : const Color(0xFFFEF2F2)),
                            foregroundColor: s.paymentMethod == PaymentMethod.cash
                                ? GsColors.emerald
                                : (s.paymentMethod == PaymentMethod.momo
                                    ? GsColors.blue
                                    : GsColors.navActiveRed),
                            child: Icon(
                              s.paymentMethod == PaymentMethod.cash
                                  ? Icons.payments_outlined
                                  : (s.paymentMethod == PaymentMethod.momo
                                      ? Icons.phone_android
                                      : Icons.receipt_long),
                              size: 20,
                            ),
                          ),
                          title: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(s.receiptNo, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                              Text(
                                widget.store.formatCurrency(s.totalMinor),
                                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: GsColors.ink),
                              ),
                            ],
                          ),
                          subtitle: Text(
                            '${s.date.hour}:${s.date.minute.toString().padLeft(2, '0')} • ${s.lines.length} items • ${s.paymentMethod.name.toUpperCase()}${s.customerName != null ? " (${s.customerName})" : ""}',
                            style: const TextStyle(fontSize: 12, color: GsColors.muted),
                          ),
                          trailing: const Icon(Icons.chevron_right, size: 20, color: GsColors.muted),
                          onTap: () {
                            Navigator.pop(ctx);
                            _showReceiptDialog(context, s);
                          },
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
