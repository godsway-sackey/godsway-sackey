import 'package:flutter/material.dart';
import 'package:gs_brand/gs_brand.dart';
import 'package:gs_storage/gs_storage.dart';
import 'package:gs_ui/gs_ui.dart';
import '../data/shop_demo_store.dart';
import '../data/shop_models.dart';

class FinancePage extends StatefulWidget {
  const FinancePage({super.key, required this.store});

  final ShopDemoStore store;

  @override
  State<FinancePage> createState() => _FinancePageState();
}

class _FinancePageState extends State<FinancePage> with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        if (!widget.store.canAccessModule('finance')) {
          return Scaffold(
            backgroundColor: GsColors.canvas,
            appBar: AppBar(title: const Text('Finance & Cashbook')),
            body: const Padding(
              padding: EdgeInsets.all(16),
              child: GsPanel(
                child: Text(
                  'Access restricted: your current staff role is not authorized to view or modify shop financial ledgers.',
                  style: TextStyle(fontSize: 16, color: GsColors.muted),
                ),
              ),
            ),
          );
        }
        return Scaffold(
          backgroundColor: GsColors.canvas,
          appBar: AppBar(
            backgroundColor: Colors.white,
            elevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back, color: GsColors.ink),
              onPressed: () => Navigator.of(context).pop(),
            ),
            title: const Text(
              'Finance & Cashbook',
              style: TextStyle(color: GsColors.ink, fontWeight: FontWeight.w800, fontSize: 18),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.file_download_outlined, color: GsColors.teal),
                tooltip: 'Export CSV',
                onPressed: () => _exportCsv(context),
              ),
            ],
            bottom: TabBar(
              controller: _tabController,
              labelColor: GsColors.teal,
              unselectedLabelColor: GsColors.muted,
              indicatorColor: GsColors.teal,
              tabs: [
                Tab(text: 'Expenses (${widget.store.expenses.length})'),
                Tab(text: 'Other Income (${widget.store.otherIncomes.length})'),
                const Tab(text: 'Breakdown'),
              ],
            ),
          ),
          body: Column(
            children: [
              // Financial Overview Panels
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: GsPanel(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Total Inflow', style: TextStyle(fontSize: 12, color: GsColors.muted, fontWeight: FontWeight.w600)),
                                const SizedBox(height: 4),
                                Text(
                                  widget.store.formatCurrency(widget.store.totalGrossIncomeMinor),
                                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: GsColors.emerald),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Sales + Aux Income',
                                  style: const TextStyle(fontSize: 11, color: GsColors.muted),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: GsPanel(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Total Expenses', style: TextStyle(fontSize: 12, color: GsColors.muted, fontWeight: FontWeight.w600)),
                                const SizedBox(height: 4),
                                Text(
                                  widget.store.formatCurrency(widget.store.totalExpensesMinor),
                                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: GsColors.navActiveRed),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${widget.store.expenses.length} recorded items',
                                  style: const TextStyle(fontSize: 11, color: GsColors.muted),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    GsPanel(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Net Operating Margin', style: TextStyle(fontSize: 12, color: GsColors.muted)),
                              const SizedBox(height: 2),
                              Text(
                                widget.store.formatCurrency(widget.store.netOperatingProfitMinor),
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: widget.store.netOperatingProfitMinor >= 0 ? GsColors.emerald : GsColors.navActiveRed,
                                ),
                              ),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              const Text('Merchandise Markup', style: TextStyle(fontSize: 12, color: GsColors.muted)),
                              const SizedBox(height: 2),
                              Text(
                                '${widget.store.grossMarginPercentage.toStringAsFixed(1)}% Gross Margin',
                                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: GsColors.blue),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    // Action Buttons
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 48,
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: GsColors.navActiveRed,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                              onPressed: () => _showRecordExpenseDialog(context),
                              icon: const Icon(Icons.remove_circle_outline, size: 18),
                              label: const Text('Record Expense', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: SizedBox(
                            height: 48,
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: GsColors.emerald,
                                side: const BorderSide(color: GsColors.emerald, width: 1.5),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                              onPressed: () => _showRecordIncomeDialog(context),
                              icon: const Icon(Icons.add_circle_outline, size: 18),
                              label: const Text('Other Income', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Tab contents
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _ExpensesListView(store: widget.store),
                    _OtherIncomeListView(store: widget.store),
                    _CategoryBreakdownView(store: widget.store),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showRecordExpenseDialog(BuildContext context) {
    ExpenseCategory selectedCat = ExpenseCategory.misc;
    final amountCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final payeeCtrl = TextEditingController();
    final receiptCtrl = TextEditingController();
    PaymentMethod method = PaymentMethod.cash;
    bool isDrawerCash = widget.store.hasActiveShift;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Record Operating Expense'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DropdownButtonFormField<ExpenseCategory>(
                  initialValue: selectedCat,
                  decoration: const InputDecoration(labelText: 'Expense Category', border: OutlineInputBorder()),
                  items: ExpenseCategory.values.map((c) => DropdownMenuItem(value: c, child: Text(c.label, style: const TextStyle(fontSize: 13)))).toList(),
                  onChanged: (val) {
                    if (val != null) setDialogState(() => selectedCat = val);
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: amountCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: 'Amount (${widget.store.currencyCode})',
                    prefixText: '${widget.store.currencySymbol} ',
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: descCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Description / Purpose',
                    hintText: 'e.g. Electricity power token',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: payeeCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Payee / Vendor Name',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ChoiceChip(
                        label: const Text('Cash'),
                        selected: method == PaymentMethod.cash,
                        onSelected: (s) => setDialogState(() => method = PaymentMethod.cash),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ChoiceChip(
                        label: const Text('MoMo'),
                        selected: method == PaymentMethod.momo,
                        onSelected: (s) => setDialogState(() {
                          method = PaymentMethod.momo;
                          isDrawerCash = false;
                        }),
                      ),
                    ),
                  ],
                ),
                if (method == PaymentMethod.cash && widget.store.hasActiveShift) ...[
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Paid from Cash Drawer', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    subtitle: const Text('Deducts from active shift drawer balance', style: TextStyle(fontSize: 11)),
                    value: isDrawerCash,
                    onChanged: (val) => setDialogState(() => isDrawerCash = val),
                  ),
                ],
                const SizedBox(height: 8),
                TextField(
                  controller: receiptCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Receipt / Voucher Reference (Optional)',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: GsColors.teal, foregroundColor: Colors.white),
              onPressed: () {
                final amountMinor = parseStoreMinor(amountCtrl.text.trim());
                final desc = descCtrl.text.trim();
                if (amountMinor == null || desc.isEmpty) return;
                widget.store.addExpense(
                  category: selectedCat,
                  amountMinor: amountMinor,
                  description: desc,
                  paymentMethod: method,
                  isDrawerCash: isDrawerCash,
                  payee: payeeCtrl.text.trim(),
                  receiptRef: receiptCtrl.text.trim(),
                );
                Navigator.of(ctx).pop();
              },
              child: const Text('Save Expense'),
            ),
          ],
        ),
      ),
    );
  }

  void _showRecordIncomeDialog(BuildContext context) {
    OtherIncomeCategory selectedCat = OtherIncomeCategory.posCommission;
    final amountCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final payerCtrl = TextEditingController();
    PaymentMethod method = PaymentMethod.cash;
    bool isDrawerCash = widget.store.hasActiveShift;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Record Auxiliary Income'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DropdownButtonFormField<OtherIncomeCategory>(
                  initialValue: selectedCat,
                  decoration: const InputDecoration(labelText: 'Income Category', border: OutlineInputBorder()),
                  items: OtherIncomeCategory.values.map((c) => DropdownMenuItem(value: c, child: Text(c.label, style: const TextStyle(fontSize: 13)))).toList(),
                  onChanged: (val) {
                    if (val != null) setDialogState(() => selectedCat = val);
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: amountCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: 'Amount (${widget.store.currencyCode})',
                    prefixText: '${widget.store.currencySymbol} ',
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: descCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Description',
                    hintText: 'e.g. Delivery fee / POS agent commission',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: payerCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Received From (Payer Name)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ChoiceChip(
                        label: const Text('Cash'),
                        selected: method == PaymentMethod.cash,
                        onSelected: (s) => setDialogState(() => method = PaymentMethod.cash),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ChoiceChip(
                        label: const Text('MoMo'),
                        selected: method == PaymentMethod.momo,
                        onSelected: (s) => setDialogState(() {
                          method = PaymentMethod.momo;
                          isDrawerCash = false;
                        }),
                      ),
                    ),
                  ],
                ),
                if (method == PaymentMethod.cash && widget.store.hasActiveShift) ...[
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Deposited in Cash Drawer', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    subtitle: const Text('Increments expected cash in active shift', style: TextStyle(fontSize: 11)),
                    value: isDrawerCash,
                    onChanged: (val) => setDialogState(() => isDrawerCash = val),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: GsColors.teal, foregroundColor: Colors.white),
              onPressed: () {
                final amountMinor = parseStoreMinor(amountCtrl.text.trim());
                final desc = descCtrl.text.trim();
                if (amountMinor == null || desc.isEmpty) return;
                widget.store.addOtherIncome(
                  category: selectedCat,
                  amountMinor: amountMinor,
                  description: desc,
                  paymentMethod: method,
                  isDrawerCash: isDrawerCash,
                  payer: payerCtrl.text.trim(),
                );
                Navigator.of(ctx).pop();
              },
              child: const Text('Save Income'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _exportCsv(BuildContext context) async {
    final csv = widget.store.exportExpensesCsv();
    final downloaded = GsFileIO.downloadTextFile(
      filename: 'store_expenses_${DateTime.now().toIso8601String().split("T").first}.csv',
      content: csv,
      mimeType: 'text/csv;charset=utf-8',
    );
    if (!context.mounted) return;
    if (downloaded) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Expenses CSV file downloaded.')),
      );
      return;
    }
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Expenses CSV Export'),
        content: SingleChildScrollView(
          child: SelectableText(
            csv,
            style: const TextStyle(fontFamily: 'monospace', fontSize: 11),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}

Future<void> _promptLedgerReversal({
  required BuildContext context,
  required String entryLabel,
  required String formattedAmount,
  required void Function(String reason) onConfirm,
}) async {
  final reasonCtrl = TextEditingController();
  String? errorText;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDialogState) => AlertDialog(
        title: const Text('Reverse Financial Entry'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Record an audited offsetting reversal for "$entryLabel" ($formattedAmount)? The original ledger entry remains preserved for audit.',
              style: const TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: reasonCtrl,
              decoration: InputDecoration(
                labelText: 'Reversal Reason *',
                hintText: 'e.g. Duplicate voucher or incorrect amount',
                errorText: errorText,
                border: const OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: GsColors.navActiveRed,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              if (reasonCtrl.text.trim().isEmpty) {
                setDialogState(() {
                  errorText = 'Please enter a reason for the audit log.';
                });
                return;
              }
              Navigator.of(ctx).pop(true);
            },
            icon: const Icon(Icons.undo, size: 18),
            label: const Text('Confirm Reversal'),
          ),
        ],
      ),
    ),
  );
  final reason = reasonCtrl.text.trim();
  reasonCtrl.dispose();
  if (confirmed == true && reason.isNotEmpty) {
    onConfirm(reason);
  }
}

class _ExpensesListView extends StatelessWidget {
  const _ExpensesListView({required this.store});

  final ShopDemoStore store;

  @override
  Widget build(BuildContext context) {
    final list = store.expenses.reversed.toList();
    if (list.isEmpty) {
      return const Center(
        child: Text('No operating expenses recorded yet.', style: TextStyle(color: GsColors.muted)),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      itemCount: list.length,
      separatorBuilder: (_, __) => const Divider(height: 1, color: GsColors.line),
      itemBuilder: (context, i) {
        final exp = list[i];
        return ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          title: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  exp.description,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                store.formatCurrency(exp.amountMinor),
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: GsColors.navActiveRed),
              ),
            ],
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 3),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: GsColors.canvas,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      exp.category.label,
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: GsColors.ink),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${exp.paymentMethod.name.toUpperCase()}${exp.isDrawerCash ? " • Drawer" : ""}',
                    style: const TextStyle(fontSize: 11, color: GsColors.muted),
                  ),
                  if (exp.payee.isNotEmpty) ...[
                    const SizedBox(width: 6),
                    Text('• ${exp.payee}', style: const TextStyle(fontSize: 11, color: GsColors.muted)),
                  ],
                  const Spacer(),
                  Text(
                    '${exp.date.day}/${exp.date.month}',
                    style: const TextStyle(fontSize: 11, color: GsColors.muted),
                  ),
                ],
              ),
            ],
          ),
          trailing: (exp.isReversed || exp.reversalOfId != null)
              ? Text(
                  exp.isReversed ? 'Reversed' : 'Reversal',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: GsColors.muted),
                )
              : OutlinedButton.icon(
                  onPressed: () => _promptLedgerReversal(
                    context: context,
                    entryLabel: exp.description,
                    formattedAmount: store.formatCurrency(exp.amountMinor),
                    onConfirm: (reason) => store.reverseExpense(id: exp.id, reason: reason),
                  ),
                  icon: const Icon(Icons.undo, size: 16),
                  label: const Text('Reverse', style: TextStyle(fontSize: 12)),
                ),
        );
      },
    );
  }
}

class _OtherIncomeListView extends StatelessWidget {
  const _OtherIncomeListView({required this.store});

  final ShopDemoStore store;

  @override
  Widget build(BuildContext context) {
    final list = store.otherIncomes.reversed.toList();
    if (list.isEmpty) {
      return const Center(
        child: Text('No auxiliary income items recorded yet.', style: TextStyle(color: GsColors.muted)),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      itemCount: list.length,
      separatorBuilder: (_, __) => const Divider(height: 1, color: GsColors.line),
      itemBuilder: (context, i) {
        final inc = list[i];
        return ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          title: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  inc.description,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                store.formatCurrency(inc.amountMinor),
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: GsColors.emerald),
              ),
            ],
          ),
          subtitle: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFFECFDF5),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  inc.category.label,
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: GsColors.emerald),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                '${inc.paymentMethod.name.toUpperCase()}${inc.isDrawerCash ? " • Drawer" : ""}',
                style: const TextStyle(fontSize: 11, color: GsColors.muted),
              ),
              if (inc.payer.isNotEmpty) ...[
                const SizedBox(width: 6),
                Text('• ${inc.payer}', style: const TextStyle(fontSize: 11, color: GsColors.muted)),
              ],
              const Spacer(),
              Text(
                '${inc.date.day}/${inc.date.month}',
                style: const TextStyle(fontSize: 11, color: GsColors.muted),
              ),
            ],
          ),
          trailing: (inc.isReversed || inc.reversalOfId != null)
              ? Text(
                  inc.isReversed ? 'Reversed' : 'Reversal',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: GsColors.muted),
                )
              : OutlinedButton.icon(
                  onPressed: () => _promptLedgerReversal(
                    context: context,
                    entryLabel: inc.description,
                    formattedAmount: store.formatCurrency(inc.amountMinor),
                    onConfirm: (reason) => store.reverseOtherIncome(id: inc.id, reason: reason),
                  ),
                  icon: const Icon(Icons.undo, size: 16),
                  label: const Text('Reverse', style: TextStyle(fontSize: 12)),
                ),
        );
      },
    );
  }
}

class _CategoryBreakdownView extends StatelessWidget {
  const _CategoryBreakdownView({required this.store});

  final ShopDemoStore store;

  @override
  Widget build(BuildContext context) {
    final totalExp = store.totalExpensesMinor;
    if (totalExp <= 0) {
      return const Center(child: Text('No expense data to analyze yet.', style: TextStyle(color: GsColors.muted)));
    }

    final catTotals = <ExpenseCategory, int>{};
    for (final e in store.expenses) {
      catTotals[e.category] = (catTotals[e.category] ?? 0) + e.amountMinor;
    }
    final sorted = catTotals.entries.where((e) => e.value > 0).toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Operating Expense Distribution',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: GsColors.ink),
        ),
        const SizedBox(height: 16),
        ...sorted.map((entry) {
          final pct = (entry.value / totalExp) * 100.0;
          return Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(entry.key.label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    Text(
                      '${store.formatCurrency(entry.value)} (${pct.toStringAsFixed(1)}%)',
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: GsColors.ink),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: pct / 100.0,
                    minHeight: 8,
                    backgroundColor: GsColors.line,
                    valueColor: const AlwaysStoppedAnimation<Color>(GsColors.navActiveRed),
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }
}
