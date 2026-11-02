import 'package:flutter/material.dart';
import 'package:gs_admin/gs_admin.dart';
import 'package:gs_brand/gs_brand.dart';
import 'package:gs_ui/gs_ui.dart';
import '../data/shop_demo_store.dart';
import '../data/shop_models.dart';

class CreditPage extends StatefulWidget {
  const CreditPage({super.key, required this.store});
  final ShopDemoStore store;

  @override
  State<CreditPage> createState() => _CreditPageState();
}

class _CreditPageState extends State<CreditPage> {
  String _search = '';
  String _filter = 'Owing'; // 'Owing', 'All', 'Overdue', 'Settled'

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        if (!widget.store.canAccessModule('credit')) {
          return const Padding(
            padding: EdgeInsets.all(16),
            child: GsPanel(
              child: Text(
                'Access restricted: your current staff role is not authorized to view or modify the customer credit book.',
                style: TextStyle(fontSize: 16, color: GsColors.muted),
              ),
            ),
          );
        }
        final allCustomers = widget.store.customers;
        final now = DateTime.now();
        final today = DateTime(now.year, now.month, now.day);

        final filtered = allCustomers.where((c) {
          final isOwing = c.balanceMinor > 0;
          final isOverdue = isOwing && c.dueDate != null && c.dueDate!.isBefore(today);

          if (_filter == 'Owing' && !isOwing) return false;
          if (_filter == 'Overdue' && !isOverdue) return false;
          if (_filter == 'Settled' && isOwing) return false;

          if (_search.isNotEmpty) {
            final query = _search.toLowerCase();
            return c.name.toLowerCase().contains(query) ||
                c.phone.toLowerCase().contains(query) ||
                c.address.toLowerCase().contains(query);
          }
          return true;
        }).toList();

        return Scaffold(
          backgroundColor: GsColors.canvas,
          body: Column(
            children: [
              // Summary Banner & Add Customer
              Container(
                color: GsColors.surface,
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Total Credit Outstanding',
                                style: TextStyle(fontSize: 12, color: GsColors.muted, fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                widget.store.formatCurrency(widget.store.totalCreditDueMinor),
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  color: GsColors.navActiveRed,
                                ),
                              ),
                              Text(
                                '${widget.store.creditsDueCount} customers owing',
                                style: const TextStyle(fontSize: 12, color: GsColors.muted),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(
                          height: 48,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: GsColors.teal,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            onPressed: () => _showAddCustomerDialog(context),
                            icon: const Icon(Icons.person_add, size: 20),
                            label: const Text('Add Customer', style: TextStyle(fontWeight: FontWeight.w700)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      decoration: InputDecoration(
                        hintText: 'Search customer name, phone, or address...',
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
                    const SizedBox(height: 10),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _buildFilterChip('Owing'),
                          const SizedBox(width: 8),
                          _buildFilterChip('Overdue'),
                          const SizedBox(width: 8),
                          _buildFilterChip('Settled'),
                          const SizedBox(width: 8),
                          _buildFilterChip('All'),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Customers List
              Expanded(
                child: filtered.isEmpty
                    ? Center(
                        child: Text(
                          _search.isEmpty
                              ? 'No customers under this filter.'
                              : 'No customers match "$_search"',
                          style: const TextStyle(color: GsColors.muted, fontSize: 15),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: filtered.length,
                        separatorBuilder: (_, index) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final customer = filtered[index];
                          return _buildCustomerCard(context, customer);
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildFilterChip(String label) {
    final isSelected = _filter == label;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      selectedColor: GsColors.teal,
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : GsColors.ink,
        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
        fontSize: 13,
      ),
      onSelected: (_) => setState(() => _filter = label),
    );
  }

  Widget _buildCustomerCard(BuildContext context, CustomerCredit customer) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final isOwing = customer.balanceMinor > 0;
    final isOverdue = isOwing && customer.dueDate != null && customer.dueDate!.isBefore(today);

    return GsPanel(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                backgroundColor: GsColors.softTeal,
                foregroundColor: GsColors.teal,
                radius: 20,
                child: const Icon(Icons.person, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      customer.name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: GsColors.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      customer.phone.isNotEmpty ? customer.phone : 'No phone recorded',
                      style: const TextStyle(fontSize: 13, color: GsColors.muted),
                    ),
                    if (customer.address.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        customer.address,
                        style: const TextStyle(fontSize: 12, color: GsColors.muted),
                      ),
                    ],
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    widget.store.formatCurrency(customer.balanceMinor),
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: isOwing ? GsColors.navActiveRed : GsColors.emerald,
                    ),
                  ),
                  const SizedBox(height: 2),
                  if (isOverdue)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: GsColors.navActiveRed.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const Text(
                        'OVERDUE',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: GsColors.navActiveRed,
                        ),
                      ),
                    )
                  else if (!isOwing)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFFECFDF5),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const Text(
                        'SETTLED',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: GsColors.emerald,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: GsColors.ink,
                  side: const BorderSide(color: GsColors.line),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
                onPressed: () => _showHistoryDialog(context, customer),
                icon: const Icon(Icons.history, size: 16),
                label: const Text('History', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
              ),
              if (isOwing) ...[
                const SizedBox(width: 8),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: GsColors.emerald,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  ),
                  onPressed: () => _showReceivePaymentDialog(context, customer),
                  icon: const Icon(Icons.payments_outlined, size: 16),
                  label: const Text('Receive Payment', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  void _showReceivePaymentDialog(BuildContext context, CustomerCredit customer) {
    final formKey = GlobalKey<FormState>();
    final amountCtrl = TextEditingController(text: (customer.balanceMinor / 100).toStringAsFixed(2));
    final refCtrl = TextEditingController();
    PaymentMethod method = PaymentMethod.cash;

    showDialog<void>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: Text('Receive Payment • ${customer.name}'),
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
                        'Total Balance Due: ${widget.store.formatCurrency(customer.balanceMinor)}',
                        style: const TextStyle(fontWeight: FontWeight.w700, color: GsColors.navActiveRed, fontSize: 15),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: amountCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: InputDecoration(
                          labelText: 'Amount Paid (${widget.store.currencySymbol}) *',
                          border: const OutlineInputBorder(),
                        ),
                        validator: (v) {
                          final val = double.tryParse((v ?? '').trim());
                          if (val == null || val <= 0) return 'Enter a positive amount';
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      const Text('Payment Mode', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 12,
                        runSpacing: 8,
                        children: [
                          ChoiceChip(
                            label: const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              child: Text('Cash'),
                            ),
                            selected: method == PaymentMethod.cash,
                            selectedColor: GsColors.teal,
                            labelStyle: TextStyle(
                              color: method == PaymentMethod.cash ? Colors.white : GsColors.ink,
                              fontWeight: FontWeight.w700,
                            ),
                            onSelected: (_) => setDialogState(() => method = PaymentMethod.cash),
                          ),
                          ChoiceChip(
                            label: const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              child: Text('MoMo'),
                            ),
                            selected: method == PaymentMethod.momo,
                            selectedColor: GsColors.teal,
                            labelStyle: TextStyle(
                              color: method == PaymentMethod.momo ? Colors.white : GsColors.ink,
                              fontWeight: FontWeight.w700,
                            ),
                            onSelected: (_) => setDialogState(() => method = PaymentMethod.momo),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: refCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Payment Reference (Optional)',
                          hintText: 'e.g. MoMo Transaction ID or receipt',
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
                  backgroundColor: GsColors.emerald,
                  foregroundColor: Colors.white,
                ),
                onPressed: () {
                  if (!(formKey.currentState?.validate() ?? false)) return;
                  final amountMinor = (double.parse(amountCtrl.text.trim()) * 100).round();

                  widget.store.recordCreditPayment(
                    customerId: customer.id,
                    amountMinor: amountMinor,
                    method: method,
                    paymentRef: refCtrl.text,
                  );

                  Navigator.pop(dialogCtx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Payment of ${widget.store.formatCurrency(amountMinor)} recorded for ${customer.name}',
                      ),
                    ),
                  );
                },
                child: const Text('Confirm Payment', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showHistoryDialog(BuildContext context, CustomerCredit customer) {
    final customerSales = widget.store.sales.where((s) => s.customerId == customer.id).toList();
    final customerRepayments = widget.store.repayments.where((r) => r.customerId == customer.id).toList();

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Account History • ${customer.name}'),
        content: SizedBox(
          width: 380,
          child: DefaultTabController(
            length: 2,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const TabBar(
                  labelColor: GsColors.teal,
                  indicatorColor: GsColors.teal,
                  tabs: [
                    Tab(text: 'Credit Purchases'),
                    Tab(text: 'Repayments'),
                  ],
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 240,
                  child: TabBarView(
                    children: [
                      customerSales.isEmpty
                          ? const Center(child: Text('No credit sales recorded yet'))
                          : ListView.separated(
                              itemCount: customerSales.length,
                              separatorBuilder: (_, index) => const Divider(height: 1),
                              itemBuilder: (context, i) {
                                final s = customerSales[i];
                                return ListTile(
                                  dense: true,
                                  title: Text(s.receiptNo, style: const TextStyle(fontWeight: FontWeight.w700)),
                                  subtitle: Text(
                                    '${s.date.year}-${s.date.month.toString().padLeft(2, "0")}-${s.date.day.toString().padLeft(2, "0")}',
                                  ),
                                  trailing: Text(
                                    widget.store.formatCurrency(s.totalMinor),
                                    style: const TextStyle(fontWeight: FontWeight.w700, color: GsColors.navActiveRed),
                                  ),
                                );
                              },
                            ),
                      customerRepayments.isEmpty
                          ? const Center(child: Text('No repayments recorded yet'))
                          : ListView.separated(
                              itemCount: customerRepayments.length,
                              separatorBuilder: (_, index) => const Divider(height: 1),
                              itemBuilder: (context, i) {
                                final r = customerRepayments[i];
                                return ListTile(
                                  dense: true,
                                  title: Text(
                                    'Payment (${r.method.name.toUpperCase()})',
                                    style: const TextStyle(fontWeight: FontWeight.w700),
                                  ),
                                  subtitle: Text(
                                    '${r.date.year}-${r.date.month.toString().padLeft(2, "0")}-${r.date.day.toString().padLeft(2, "0")}',
                                  ),
                                  trailing: Text(
                                    widget.store.formatCurrency(r.amountMinor),
                                    style: const TextStyle(fontWeight: FontWeight.w700, color: GsColors.emerald),
                                  ),
                                );
                              },
                            ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  int _parseMinor(String text) {
    final clean = text.trim().replaceAll(',', '');
    if (clean.isEmpty) return 0;
    final val = double.tryParse(clean);
    if (val == null || val < 0) return 0;
    return (val * 100).round();
  }

  void _showAddCustomerDialog(BuildContext context) {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final addressCtrl = TextEditingController();
    final balanceCtrl = TextEditingController();
    final initialPaidCtrl = TextEditingController(text: '0.00');
    PaymentMethod initialPaidMethod = PaymentMethod.cash;
    final initialPaidRefCtrl = TextEditingController();
    final notesCtrl = TextEditingController();

    showDialog<void>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (context, setDialogState) {
          final balanceMinor = _parseMinor(balanceCtrl.text);
          final initialPaidMinor = _parseMinor(initialPaidCtrl.text);
          final netDebtMinor = (balanceMinor - initialPaidMinor) > 0 ? (balanceMinor - initialPaidMinor) : 0;

          return AlertDialog(
            title: const Text('Add Credit Customer', style: TextStyle(fontWeight: FontWeight.w700)),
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
                        decoration: const InputDecoration(labelText: 'Customer Full Name *', border: OutlineInputBorder()),
                        validator: (v) => (v ?? '').trim().isEmpty ? 'Customer name required' : null,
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
                        validator: (v) => validateGhanaPhone(v ?? '', required: true),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: addressCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Address / Location (Optional)',
                          hintText: 'e.g. Stall #14, Makola Market',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: balanceCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: InputDecoration(
                          labelText: 'Opening Debt (${widget.store.currencySymbol})',
                          hintText: '0.00',
                          border: const OutlineInputBorder(),
                        ),
                        onChanged: (_) => setDialogState(() {}),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: initialPaidCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: InputDecoration(
                          labelText: 'Initial Amount Paid / Downpayment (${widget.store.currencySymbol})',
                          hintText: '0.00',
                          border: const OutlineInputBorder(),
                        ),
                        onChanged: (_) => setDialogState(() {}),
                        validator: (v) {
                          final paid = _parseMinor(v ?? '');
                          final bal = _parseMinor(balanceCtrl.text);
                          if (paid < 0) return 'Cannot be negative';
                          if (bal > 0 && paid > bal) {
                            return 'Downpayment cannot exceed opening debt (${widget.store.formatCurrency(bal)})';
                          }
                          return null;
                        },
                      ),
                      if (initialPaidMinor > 0) ...[
                        const SizedBox(height: 16),
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            const Text('Deposit Via: ', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                            ChoiceChip(
                              label: const Text('Cash'),
                              selected: initialPaidMethod == PaymentMethod.cash,
                              selectedColor: GsColors.teal,
                              labelStyle: TextStyle(
                                color: initialPaidMethod == PaymentMethod.cash ? Colors.white : GsColors.ink,
                                fontWeight: FontWeight.w700,
                              ),
                              onSelected: (_) => setDialogState(() => initialPaidMethod = PaymentMethod.cash),
                            ),
                            ChoiceChip(
                              label: const Text('MoMo'),
                              selected: initialPaidMethod == PaymentMethod.momo,
                              selectedColor: GsColors.teal,
                              labelStyle: TextStyle(
                                color: initialPaidMethod == PaymentMethod.momo ? Colors.white : GsColors.ink,
                                fontWeight: FontWeight.w700,
                              ),
                              onSelected: (_) => setDialogState(() => initialPaidMethod = PaymentMethod.momo),
                            ),
                          ],
                        ),
                        if (initialPaidMethod == PaymentMethod.momo) ...[
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: initialPaidRefCtrl,
                            decoration: const InputDecoration(
                              labelText: 'MoMo Ref / Note (Optional)',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                          ),
                        ],
                      ],
                      if (balanceMinor > 0 || initialPaidMinor > 0) ...[
                        const SizedBox(height: 12),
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
                                  const Text('Opening Debt:', style: TextStyle(fontSize: 13, color: GsColors.muted)),
                                  Text(widget.store.formatCurrency(balanceMinor), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                                ],
                              ),
                              if (initialPaidMinor > 0) ...[
                                const SizedBox(height: 4),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text('Initial Paid Now:', style: TextStyle(fontSize: 13, color: GsColors.emerald, fontWeight: FontWeight.w600)),
                                    Text(
                                      '- ${widget.store.formatCurrency(initialPaidMinor)}',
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
                                    child: Text('Net Balance in Credit Book:', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: GsColors.navActiveRed)),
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
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: notesCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Notes (Optional)',
                          hintText: 'e.g. Sister of Mama Grace',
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

                  widget.store.addCustomer(
                    name: nameCtrl.text,
                    phone: phoneCtrl.text,
                    address: addressCtrl.text,
                    initialBalanceMinor: balanceMinor,
                    initialPaidMinor: initialPaidMinor,
                    initialPaidMethod: initialPaidMethod,
                    initialPaidRef: initialPaidRefCtrl.text,
                    notes: notesCtrl.text,
                  );

                  Navigator.pop(dialogCtx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Customer "${nameCtrl.text}" added to Credit Book')),
                  );
                },
                child: const Text('Save Customer', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ],
          );
        },
      ),
    );
  }
}
