import 'package:flutter/material.dart';

import '../domain/finance.dart';

/// Financial transaction dates are calendar dates. Staff can enter older
/// transactions, but the audit timestamp is always the actual save instant.
class FinanceEntryDate {
  const FinanceEntryDate._();

  static String format(DateTime value) =>
      '${value.day.toString().padLeft(2, '0')}-'
      '${value.month.toString().padLeft(2, '0')}-'
      '${value.year.toString().padLeft(4, '0')}';

  static DateTime? parse(String input) {
    final match = RegExp(r'^(\d{2})-(\d{2})-(\d{4})$')
        .firstMatch(input.trim());
    if (match == null) return null;
    final day = int.parse(match[1]!);
    final month = int.parse(match[2]!);
    final year = int.parse(match[3]!);
    if (year < 1900 || year > 9999) return null;
    final date = DateTime(year, month, day);
    return date.day == day && date.month == month && date.year == year
        ? date : null;
  }
}

/// One navigable full-page income/expenditure form. No modal form overlay.
/// Back/Cancel does not write anything.
class FinanceEntryFormPage extends StatefulWidget {
  const FinanceEntryFormPage({
    super.key,
    required this.type,
    required this.recordedBy,
    this.initialDate,
    this.onValidEntry,
  });

  final FinanceType type;
  final String recordedBy;
  final DateTime? initialDate;

  /// Optional test/host observer. The standard caller uses Navigator result.
  final void Function(FinanceTransaction)? onValidEntry;

  @override
  State<FinanceEntryFormPage> createState() => _FinanceEntryFormPageState();
}

class _FinanceEntryFormPageState extends State<FinanceEntryFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _date;
  final _amount = TextEditingController();
  final _payee = TextEditingController();
  final _reference = TextEditingController();
  final _description = TextEditingController();

  late FinanceCategory _category;
  PaymentMethod _payment = PaymentMethod.cash;
  bool _saving = false;

  bool get _isIncome => widget.type == FinanceType.income;

  @override
  void initState() {
    super.initState();
    _date = TextEditingController(text:
        FinanceEntryDate.format(widget.initialDate ?? DateTime.now()));
    _category = _isIncome
        ? FinanceCategory.igfUserFees
        : FinanceCategory.consumablesProcurement;
  }

  @override
  void dispose() {
    _date.dispose();
    _amount.dispose();
    _payee.dispose();
    _reference.dispose();
    _description.dispose();
    super.dispose();
  }

  String? _validateDate(String? input) {
    final date = FinanceEntryDate.parse(input ?? '');
    if (date == null) return 'Enter a valid DD-MM-YYYY date.';
    final today = DateTime.now();
    final todayOnly = DateTime(today.year, today.month, today.day);
    if (date.isAfter(todayOnly)) return 'Future dates are not permitted.';
    return null;
  }

  Future<void> _pickDate() async {
    final today = DateTime.now();
    final parsed = FinanceEntryDate.parse(_date.text);
    final validInitial = parsed != null && !parsed.isAfter(today)
        ? parsed : today;
    final picked = await showDatePicker(
      context: context,
      initialDate: validInitial,
      firstDate: DateTime(1900),
      lastDate: today,
      helpText: 'Select transaction date',
    );
    if (picked != null && mounted) {
      _date.text = FinanceEntryDate.format(picked);
      _formKey.currentState?.validate();
      setState(() {});
    }
  }

  void _save() {
    if (_saving || !_formKey.currentState!.validate()) return;
    final transactionDate = FinanceEntryDate.parse(_date.text)!;
    final amount = double.tryParse(_amount.text.trim());
    if (amount == null || !amount.isFinite || amount <= 0) return;
    setState(() => _saving = true);
    final auditNow = DateTime.now();
    final tx = FinanceTransaction(
      id: 'ft-${auditNow.microsecondsSinceEpoch}',
      date: transactionDate,
      type: widget.type,
      category: _category,
      amountGhs: amount,
      paymentMethod: _payment,
      referenceNumber: _reference.text.trim().isEmpty
          ? null : _reference.text.trim(),
      payerOrPayee: _payee.text.trim(),
      description: _description.text.trim(),
      recordedBy: widget.recordedBy,
      recordedAt: auditNow,
    );
    widget.onValidEntry?.call(tx);
    Navigator.of(context).pop(tx);
  }

  InputDecoration _decoration(String label) =>
      InputDecoration(labelText: label, border: const OutlineInputBorder());

  @override
  Widget build(BuildContext context) {
    final categories = FinanceCategory.values
        .where((value) => value.type == widget.type).toList();
    final title = _isIncome
        ? 'Record Income / Revenue' : 'Record Expenditure / Payment';
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(20, 20, 20,
                  24 + MediaQuery.viewInsetsOf(context).bottom),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Transaction date and details',
                        style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 8),
                    const Text(
                      'You may enter an earlier transaction date. '
                      'The actual date and time recorded will be preserved '
                      'separately for audit purposes.'),
                    const SizedBox(height: 18),
                    TextFormField(
                      key: const Key('finance_transaction_date'),
                      controller: _date,
                      keyboardType: TextInputType.datetime,
                      decoration: _decoration('Transaction date * (DD-MM-YYYY)')
                          .copyWith(
                            suffixIcon: IconButton(
                              key: const Key('finance_pick_transaction_date'),
                              tooltip: 'Choose transaction date',
                              icon: const Icon(Icons.calendar_month_outlined),
                              onPressed: _pickDate,
                            ),
                          ),
                      validator: _validateDate,
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<FinanceCategory>(
                      key: const Key('finance_entry_category'),
                      initialValue: _category,
                      isExpanded: true,
                      decoration: _decoration('Category *'),
                      items: categories.map((c) => DropdownMenuItem(
                        value: c,
                        child: Text(c.label, overflow: TextOverflow.ellipsis),
                      )).toList(),
                      onChanged: (value) {
                        if (value != null) setState(() => _category = value);
                      },
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      key: const Key('finance_entry_amount'),
                      controller: _amount,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true),
                      decoration: _decoration('Amount (GHS) *'),
                      validator: (v) {
                        final parsed = double.tryParse(v?.trim() ?? '');
                        return parsed != null && parsed.isFinite && parsed > 0
                            ? null : 'Enter an amount above zero.';
                      },
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<PaymentMethod>(
                      key: const Key('finance_entry_payment_method'),
                      initialValue: _payment,
                      isExpanded: true,
                      decoration: _decoration('Payment method'),
                      items: PaymentMethod.values.map((p) =>
                        DropdownMenuItem(value: p, child: Text(p.label))).toList(),
                      onChanged: (value) {
                        if (value != null) setState(() => _payment = value);
                      },
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      key: const Key('finance_entry_payer_payee'),
                      controller: _payee,
                      decoration: _decoration(
                        _isIncome ? 'Payer / Source *' : 'Payee / Recipient *'),
                      validator: (v) => v == null || v.trim().isEmpty
                          ? 'This field is required.' : null,
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      key: const Key('finance_entry_reference'),
                      controller: _reference,
                      decoration: _decoration('Reference / Receipt No.'),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      key: const Key('finance_entry_description'),
                      controller: _description,
                      maxLines: 3,
                      decoration: _decoration('Description / Purpose *'),
                      validator: (v) => v == null || v.trim().isEmpty
                          ? 'This field is required.' : null,
                    ),
                    const SizedBox(height: 24),
                    Wrap(
                      spacing: 12,
                      runSpacing: 10,
                      children: [
                        OutlinedButton(
                          key: const Key('finance_entry_cancel'),
                          onPressed: () => Navigator.of(context).pop(),
                          child: const Text('Cancel'),
                        ),
                        FilledButton(
                          key: const Key('finance_entry_save'),
                          onPressed: _saving ? null : _save,
                          child: Text(_isIncome
                              ? 'Record Income' : 'Record Expenditure'),
                        ),
                      ],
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
}
