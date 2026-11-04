import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../domain/finance.dart';

/// Dedicated entry page. Financial occurrence date and immutable recording time
/// are deliberately separate so retrospective bookkeeping is auditable.
class FinanceTransactionEntryScreen extends StatefulWidget {
  final FinanceType type;
  final String recordedBy;

  const FinanceTransactionEntryScreen({
    super.key,
    required this.type,
    required this.recordedBy,
  });

  @override
  State<FinanceTransactionEntryScreen> createState() =>
      _FinanceTransactionEntryScreenState();
}

class _FinanceTransactionEntryScreenState
    extends State<FinanceTransactionEntryScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _dateController = TextEditingController();
  final _partyController = TextEditingController();
  final _referenceController = TextEditingController();
  final _descriptionController = TextEditingController();
  late FinanceCategory _category;
  PaymentMethod _paymentMethod = PaymentMethod.cash;

  bool get _isIncome => widget.type == FinanceType.income;

  @override
  void initState() {
    super.initState();
    _category = _isIncome
        ? FinanceCategory.igfUserFees
        : FinanceCategory.consumablesProcurement;
    _dateController.text = formatDate(DateTime.now());
  }

  @override
  void dispose() {
    _amountController.dispose();
    _dateController.dispose();
    _partyController.dispose();
    _referenceController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  static String formatDate(DateTime date) =>
      "${date.day.toString().padLeft(2, '0')}-"
      "${date.month.toString().padLeft(2, '0')}-${date.year}";

  /// Strict DD-MM-YYYY parser; DateTime normally normalizes invalid dates.
  static DateTime? parseDate(String value) {
    final match = RegExp(r'^(\d{2})-(\d{2})-(\d{4})$')
        .firstMatch(value.trim());
    if (match == null) return null;
    final day = int.parse(match.group(1)!);
    final month = int.parse(match.group(2)!);
    final year = int.parse(match.group(3)!);
    if (year < 1900 || year > 9999) return null;
    final parsed = DateTime(year, month, day);
    if (parsed.year != year || parsed.month != month || parsed.day != day) {
      return null;
    }
    return parsed;
  }

  String? _validateDate(String? value) {
    final date = parseDate(value ?? '');
    if (date == null) return 'Enter a real date as DD-MM-YYYY';
    final today = DateTime.now();
    final todayOnly = DateTime(today.year, today.month, today.day);
    if (date.isAfter(todayOnly)) {
      return 'The transaction date cannot be in the future';
    }
    return null;
  }

  Future<void> _pickDate() async {
    final proposed = parseDate(_dateController.text) ?? DateTime.now();
    final today = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: proposed.isAfter(today) ? today : proposed,
      firstDate: DateTime(1900, 1, 1),
      lastDate: today,
      helpText: 'When did the transaction occur?',
    );
    if (picked != null && mounted) {
      setState(() => _dateController.text = formatDate(picked));
    }
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final now = DateTime.now();
    final transaction = FinanceTransaction(
      id: 'ft-${now.microsecondsSinceEpoch}',
      date: parseDate(_dateController.text)!,
      type: widget.type,
      category: _category,
      amountGhs: double.parse(_amountController.text.trim()),
      paymentMethod: _paymentMethod,
      referenceNumber: _referenceController.text.trim().isEmpty
          ? null
          : _referenceController.text.trim(),
      payerOrPayee: _partyController.text.trim(),
      description: _descriptionController.text.trim(),
      recordedBy: widget.recordedBy,
      recordedAt: now,
    );
    Navigator.of(context).pop(transaction);
  }

  @override
  Widget build(BuildContext context) {
    final categories = FinanceCategory.values
        .where((category) => category.type == widget.type)
        .toList();
    final heading = _isIncome ? 'Record Income' : 'Record Expenditure';

    return Scaffold(
      appBar: AppBar(title: Text(heading)),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 620),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Use the date the money was received or paid. '
                        'The system separately records when this entry is saved.',
                      ),
                      const SizedBox(height: 20),
                      TextFormField(
                        key: const Key('finance_transaction_date'),
                        controller: _dateController,
                        decoration: InputDecoration(
                          labelText: 'Transaction date *',
                          helperText: 'DD-MM-YYYY; past dates are allowed',
                          border: const OutlineInputBorder(),
                          suffixIcon: IconButton(
                            key: const Key('finance_date_picker'),
                            tooltip: 'Choose transaction date',
                            onPressed: _pickDate,
                            icon: const Icon(Icons.calendar_month_outlined),
                          ),
                        ),
                        keyboardType: TextInputType.datetime,
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp(r'[0-9-]')),
                          LengthLimitingTextInputFormatter(10),
                        ],
                        validator: _validateDate,
                      ),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<FinanceCategory>(
                        initialValue: _category,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Category *',
                          border: OutlineInputBorder(),
                        ),
                        items: categories
                            .map((c) => DropdownMenuItem(
                                  value: c,
                                  child: Text(c.label, overflow: TextOverflow.ellipsis),
                                ))
                            .toList(),
                        onChanged: (value) {
                          if (value != null) setState(() => _category = value);
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        key: const Key('finance_transaction_amount'),
                        controller: _amountController,
                        decoration: const InputDecoration(
                          labelText: 'Amount (GHS) *',
                          prefixText: 'GHS ',
                          border: OutlineInputBorder(),
                        ),
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        validator: (raw) {
                          final amount = double.tryParse((raw ?? '').trim());
                          if (amount == null || !amount.isFinite || amount <= 0) {
                            return 'Enter an amount greater than zero';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<PaymentMethod>(
                        initialValue: _paymentMethod,
                        decoration: const InputDecoration(
                          labelText: 'Payment method',
                          border: OutlineInputBorder(),
                        ),
                        items: PaymentMethod.values
                            .map((m) => DropdownMenuItem(
                                  value: m,
                                  child: Text(m.label),
                                ))
                            .toList(),
                        onChanged: (value) {
                          if (value != null) setState(() => _paymentMethod = value);
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        key: const Key('finance_transaction_party'),
                        controller: _partyController,
                        decoration: InputDecoration(
                          labelText: _isIncome
                              ? 'Payer / Source *'
                              : 'Payee / Recipient *',
                          border: const OutlineInputBorder(),
                        ),
                        validator: (value) => (value ?? '').trim().isEmpty
                            ? 'This field is required'
                            : null,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _referenceController,
                        decoration: const InputDecoration(
                          labelText: 'Reference / Receipt No. (optional)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        key: const Key('finance_transaction_description'),
                        controller: _descriptionController,
                        minLines: 2,
                        maxLines: 4,
                        decoration: const InputDecoration(
                          labelText: 'Description / Purpose *',
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) => (value ?? '').trim().isEmpty
                            ? 'A description is required'
                            : null,
                      ),
                      const SizedBox(height: 24),
                      FilledButton(
                        key: const Key('finance_transaction_save'),
                        onPressed: _save,
                        child: Text(_isIncome ? 'Save income' : 'Save expenditure'),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text('Cancel'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
