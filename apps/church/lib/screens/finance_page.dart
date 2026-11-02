import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gs_brand/gs_brand.dart';
import 'package:gs_ui/gs_ui.dart';
import '../data/church_demo_store.dart';
import 'reverse_entry_page.dart';

class FinancePage extends StatefulWidget {
  const FinancePage({super.key, required this.store});
  final ChurchDemoStore store;

  @override
  State<FinancePage> createState() => _FinancePageState();
}

class _FinancePageState extends State<FinancePage> {
  FinanceReportPeriod _selectedPeriod = FinanceReportPeriod.monthly;

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    if (!store.canAccessModule('finance')) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: const [
          GsSectionTitle('Finance & Ledger'),
          SizedBox(height: 12),
          GsPanel(
            child: Text(
              'Access restricted: your current staff role is not authorized to view or modify financial records.',
              style: TextStyle(fontSize: 16, color: GsColors.muted),
            ),
          ),
        ],
      );
    }
    final report = store.generateFinanceReport(period: _selectedPeriod);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const GsSectionTitle('Finance & Ledger'),
        Text(
          'Church cashbook and periodic financial reporting in ${store.currencyName} (integer ${store.minorUnitName}).',
          style: const TextStyle(fontSize: 16, color: GsColors.muted),
        ),
        const SizedBox(height: 16),

        // Overall summary card
        GsPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _line('All-Time Income', store.formatCurrency(store.incomeMinor), GsColors.emerald),
              const SizedBox(height: 8),
              _line('All-Time Expenses', store.formatCurrency(store.expenseMinor), GsColors.navActiveRed),
              const Divider(height: 24),
              _line('Net Cash Movement', store.formatCurrency(store.netMovementMinor), GsColors.ink, isTotal: true),
            ],
          ),
        ),
        const SizedBox(height: 16),

        GsLargeAction(
          label: 'Record Income or Expense (Retro Supported)',
          icon: Icons.add_circle_outline,
          onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
            builder: (_) => CashEntryFormPage(store: store),
          )),
        ),
        const SizedBox(height: 20),

        // PERIODIC REPORTS SECTION
        GsPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Summary Reports',
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: GsColors.ink)),
                  IconButton(
                    tooltip: 'Copy report text',
                    icon: const Icon(Icons.copy, size: 20, color: GsColors.purple),
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: report.toSummaryText()));
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('${report.periodLabel} copied to clipboard!')),
                      );
                    },
                  ),
                ],
              ),
              const SizedBox(height: 8),
              // Period selectors
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _periodChip('Weekly', FinanceReportPeriod.weekly),
                    const SizedBox(width: 6),
                    _periodChip('Monthly', FinanceReportPeriod.monthly),
                    const SizedBox(width: 6),
                    _periodChip('Quarterly', FinanceReportPeriod.quarterly),
                    const SizedBox(width: 6),
                    _periodChip('Half-Yearly', FinanceReportPeriod.halfYearly),
                    const SizedBox(width: 6),
                    _periodChip('Annually', FinanceReportPeriod.annually),
                  ],
                ),
              ),
              const Divider(height: 24),
              Text(report.periodLabel,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: GsColors.purple)),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(child: _reportMiniCard('Income', store.formatCurrency(report.totalIncomeMinor), GsColors.emerald)),
                  const SizedBox(width: 8),
                  Expanded(child: _reportMiniCard('Expense', store.formatCurrency(report.totalExpenseMinor), GsColors.navActiveRed)),
                  const SizedBox(width: 8),
                  Expanded(child: _reportMiniCard('Net', store.formatCurrency(report.netMovementMinor), GsColors.ink)),
                ],
              ),
              if (report.incomeByCategory.isNotEmpty) ...[
                const SizedBox(height: 14),
                const Text('Income by Category:', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                ...report.incomeByCategory.entries.map((e) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('• ${e.key}', style: const TextStyle(fontSize: 13)),
                          Text(store.formatCurrency(e.value), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                        ],
                      ),
                    )),
              ],
              if (report.expenseByCategory.isNotEmpty) ...[
                const SizedBox(height: 10),
                const Text('Expenses by Category:', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                ...report.expenseByCategory.entries.map((e) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('• ${e.key}', style: const TextStyle(fontSize: 13)),
                          Text(store.formatCurrency(e.value), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                        ],
                      ),
                    )),
              ],
            ],
          ),
        ),
        const SizedBox(height: 20),

        // TRANSACTIONS LEDGER
        const GsSectionTitle('Transaction Ledger'),
        if (store.transactions.isEmpty)
          const GsPanel(child: Text('No transactions recorded yet.', style: TextStyle(fontSize: 16)))
        else
          for (final entry in store.transactions.reversed) ...[
            GsPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: entry.reversalOfId != null
                            ? Colors.amber.shade50
                            : (entry.kind == TransactionKind.income
                                ? Colors.green.shade50
                                : Colors.red.shade50),
                        foregroundColor: entry.reversalOfId != null
                            ? Colors.amber.shade900
                            : (entry.kind == TransactionKind.income
                                ? GsColors.emerald
                                : GsColors.navActiveRed),
                        child: Icon(
                          entry.reversalOfId != null
                              ? Icons.undo
                              : (entry.kind == TransactionKind.income
                                  ? Icons.arrow_downward
                                  : Icons.arrow_upward),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              entry.category,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                decoration: entry.isReversed
                                    ? TextDecoration.lineThrough
                                    : null,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${entry.method} • ${_formatDate(entry.date)}${entry.isReversed ? " • Reversed" : ""}',
                              style: const TextStyle(fontSize: 13, color: GsColors.muted),
                            ),
                            if (entry.notes.isNotEmpty)
                              Text(entry.notes, style: const TextStyle(fontSize: 12, color: GsColors.muted)),
                          ],
                        ),
                      ),
                      Text(
                        entry.amountMinor < 0
                            ? store.formatCurrency(entry.amountMinor)
                            : '${entry.kind == TransactionKind.income ? "+" : "-"}${store.formatCurrency(entry.amountMinor)}',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: entry.reversalOfId != null
                              ? Colors.amber.shade900
                              : (entry.kind == TransactionKind.income
                                  ? GsColors.emerald
                                  : GsColors.navActiveRed),
                        ),
                      ),
                    ],
                  ),
                  if (!entry.isReversed && entry.reversalOfId == null) ...[
                    const SizedBox(height: 10),
                    Align(
                      alignment: Alignment.centerRight,
                      child: OutlinedButton.icon(
                        onPressed: () => _promptReverseEntry(context, store, entry),
                        icon: const Icon(Icons.undo, size: 18),
                        label: const Text('Reverse Entry'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
      ],
    );
  }

  Future<void> _promptReverseEntry(
    BuildContext context,
    ChurchDemoStore store,
    CashEntry entry,
  ) async {
    final reason = await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(
        builder: (_) => ReverseEntryPage(store: store, entry: entry),
      ),
    );
    if (reason != null && reason.trim().isNotEmpty) {
      store.reverseTransaction(entryId: entry.id, reason: reason.trim());
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Reversal recorded in cashbook ledger.')),
        );
      }
    }
  }

  Widget _reportMiniCard(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        children: [
          Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: GsColors.muted)),
          const SizedBox(height: 2),
          Text(value, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: color), maxLines: 1),
        ],
      ),
    );
  }

  Widget _periodChip(String label, FinanceReportPeriod period) {
    final active = _selectedPeriod == period;
    return ChoiceChip(
      label: Text(label, style: TextStyle(fontSize: 12, fontWeight: active ? FontWeight.w700 : FontWeight.w500)),
      selected: active,
      selectedColor: GsColors.purple,
      labelStyle: TextStyle(color: active ? Colors.white : GsColors.ink),
      onSelected: (val) {
        if (val) setState(() => _selectedPeriod = period);
      },
    );
  }

  Widget _line(String label, String amount, Color color, {bool isTotal = false}) => Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(fontSize: isTotal ? 16 : 15, fontWeight: isTotal ? FontWeight.w700 : FontWeight.w500),
            ),
          ),
          Text(
            amount,
            style: TextStyle(
              fontSize: isTotal ? 18 : 16,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      );

  String _formatDate(DateTime d) => '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
}

class CashEntryFormPage extends StatefulWidget {
  const CashEntryFormPage({super.key, required this.store});
  final ChurchDemoStore store;

  @override
  State<CashEntryFormPage> createState() => _CashEntryFormPageState();
}

class _CashEntryFormPageState extends State<CashEntryFormPage> {
  final form = GlobalKey<FormState>();
  TransactionKind kind = TransactionKind.income;
  String category = 'Tithes';
  String method = 'Cash';
  final amount = TextEditingController();
  final notes = TextEditingController();
  DateTime selectedDate = DateTime.now();

  static const incomeCategories = [
    'Tithes',
    'Sunday Offering',
    'Thanksgiving',
    'Welfare Contribution',
    'Special Project / Building Fund',
    'Donation',
    'Other Income'
  ];

  static const expenseCategories = [
    'Utilities (Water/Electricity)',
    'Pastor Honorarium / Staff',
    'Welfare & Benevolence',
    'Church Maintenance & Repairs',
    'Equipment & Sound',
    'Guest Minister Transport',
    'Other Expense'
  ];

  List<String> get categories => kind == TransactionKind.income ? incomeCategories : expenseCategories;

  @override
  void dispose() {
    amount.dispose();
    notes.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );
    if (picked != null) {
      setState(() => selectedDate = picked);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Record Transaction')),
        body: Form(
          key: form,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              DropdownButtonFormField<TransactionKind>(
                initialValue: kind,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Transaction Type *'),
                items: const [
                  DropdownMenuItem(value: TransactionKind.income, child: Text('Income (Contribution)')),
                  DropdownMenuItem(value: TransactionKind.expense, child: Text('Expense (Payout)')),
                ],
                onChanged: (v) => setState(() {
                  kind = v ?? TransactionKind.income;
                  category = categories.first;
                }),
              ),
              const SizedBox(height: 18),
              TextFormField(
                controller: amount,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                decoration: InputDecoration(
                  labelText: 'Amount in ${widget.store.currencyName} (${widget.store.currencyCode}) *',
                  hintText: '0.00',
                  prefixText: '${widget.store.currencySymbol} ',
                  helperText: 'Calculated in integer ${widget.store.minorUnitName}',
                ),
                validator: (v) => parseCurrencyMinor(v ?? '') == null
                    ? 'Enter a positive amount with at most 2 decimal places'
                    : null,
              ),
              const SizedBox(height: 18),
              DropdownButtonFormField<String>(
                key: ValueKey(kind),
                initialValue: category,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Category *'),
                items: categories.map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
                onChanged: (v) => setState(() => category = v ?? categories.first),
              ),
              const SizedBox(height: 18),
              DropdownButtonFormField<String>(
                initialValue: method,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Payment Method *'),
                items: const ['Cash', 'Mobile Money', 'Bank Transfer', 'Cheque', 'Other']
                    .map((v) => DropdownMenuItem(value: v, child: Text(v)))
                    .toList(),
                onChanged: (v) => setState(() => method = v ?? 'Cash'),
              ),
              const SizedBox(height: 18),
              InkWell(
                onTap: _pickDate,
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Transaction Date (Supports Retro Dates) *',
                    suffixIcon: Icon(Icons.calendar_month, color: GsColors.purple),
                  ),
                  child: Text(
                    '${selectedDate.day.toString().padLeft(2, '0')}/${selectedDate.month.toString().padLeft(2, '0')}/${selectedDate.year}',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              TextFormField(
                controller: notes,
                decoration: const InputDecoration(
                  labelText: 'Reference / Notes (optional)',
                  hintText: 'e.g. Receipt #402 / MoMo Ref',
                ),
              ),
              const SizedBox(height: 28),
              GsLargeAction(
                label: 'Save Transaction',
                icon: Icons.check_circle_outline,
                onPressed: () async {
                  if (!(form.currentState?.validate() ?? false)) return;
                  final parsedMinor = parseCurrencyMinor(amount.text)!;
                  final formatted = widget.store.formatCurrency(parsedMinor);
                  final typeLabel = kind == TransactionKind.income
                      ? 'Income (Contribution)'
                      : 'Expense (Payout)';
                  final confirmed = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text('Confirm Transaction'),
                      content: Text(
                        'Record $typeLabel of $formatted under "$category" via $method?',
                        style: const TextStyle(fontSize: 16),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.of(ctx).pop(false),
                          child: const Text('Review Again'),
                        ),
                        FilledButton.icon(
                          onPressed: () => Navigator.of(ctx).pop(true),
                          icon: const Icon(Icons.check, size: 18),
                          label: const Text('Confirm & Save'),
                        ),
                      ],
                    ),
                  );
                  if (confirmed != true || !context.mounted) return;
                  widget.store.recordTransaction(
                    kind: kind,
                    category: category,
                    method: method,
                    amountMinor: parsedMinor,
                    date: selectedDate,
                    notes: notes.text,
                  );
                  Navigator.pop(context);
                },
              ),
            ],
          ),
        ),
      );
}
