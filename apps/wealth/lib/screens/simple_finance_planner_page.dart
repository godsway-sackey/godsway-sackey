import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../data/models.dart';
import '../data/wealth_store.dart';

/// Input-first planner for the two independently launched finance apps.
/// Typed drafts stay in stable controllers until Save & Calculate is pressed.
class SimpleFinancePlannerPage extends StatefulWidget {
  const SimpleFinancePlannerPage({
    super.key,
    required this.store,
    required this.onSaved,
  });

  final WealthStore store;
  final VoidCallback onSaved;

  @override
  State<SimpleFinancePlannerPage> createState() =>
      _SimpleFinancePlannerPageState();
}

class _SimpleFinancePlannerPageState extends State<SimpleFinancePlannerPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _age;
  late final TextEditingController _salary;
  late final TextEditingController _tier3;
  late final TextEditingController _amount;
  late final TextEditingController _years;
  final _salaryFocus = FocusNode();
  late SusuFrequency _frequency;

  bool get _susu => widget.store.activeMode == WealthMode.susu;

  @override
  void initState() {
    super.initState();
    final store = widget.store;
    final saved = store.hasSavedPlan;
    _age = TextEditingController(
      text: saved ? '${store.pensionAge}' : '',
    );
    _salary = TextEditingController(
      text: saved ? _asMoney(store.pensionBasicSalaryPesewas) : '',
    );
    _tier3 = TextEditingController(
      text: saved ? _asMoney(store.pensionTier3Pesewas) : '',
    );
    _amount = TextEditingController(
      text: saved ? _asMoney(store.susuDropPesewas) : '',
    );
    _years = TextEditingController(
      text: saved ? '${store.susuYears}' : '1',
    );
    _frequency = store.susuFrequency;
  }

  static String _asMoney(int pesewas) => (pesewas / 100).toStringAsFixed(2);

  // Cedis to pesewas with at most two fractional digits; no floating-point
  // rounding drift while the user enters monetary values.
  static int? _readAmount(String input) {
    final clean = input.replaceAll(',', '').trim();
    if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(clean)) return null;
    final parts = clean.split('.');
    final whole = int.tryParse(parts[0]);
    final fraction = int.tryParse(
      parts.length == 1 ? '0' : parts[1].padRight(2, '0'),
    );
    if (whole == null || fraction == null) return null;
    return whole * 100 + fraction;
  }

  @override
  void dispose() {
    _age.dispose();
    _salary.dispose();
    _tier3.dispose();
    _amount.dispose();
    _years.dispose();
    _salaryFocus.dispose();
    super.dispose();
  }

  InputDecoration _decoration(String label, {String? hint}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      filled: true,
      fillColor: Theme.of(context).colorScheme.surface,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
    );
  }

  Widget _section(String heading, List<Widget> children) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(heading, style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            )),
            const SizedBox(height: 16),
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) const SizedBox(height: 16),
              children[i],
            ],
          ],
        ),
      ),
    );
  }

  String? _validateMoney(String? value, {bool allowZero = false}) {
    final parsed = _readAmount(value ?? '');
    if (parsed == null) return 'Enter an amount, for example 500 or 500.50';
    if ((!allowZero && parsed < 100) || parsed > (allowZero ? 50000000 : 10000000)) {
      return allowZero
          ? 'Enter an amount from 0 to 500,000'
          : 'Enter an amount from 1 to 100,000';
    }
    return null;
  }

  void _choosePercent(double fraction) {
    final salary = _readAmount(_salary.text);
    if (salary == null || salary <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter your monthly salary first.')),
      );
      _salaryFocus.requestFocus();
      return;
    }
    final contribution = (salary * fraction).round();
    _tier3.text = _asMoney(contribution);
  }

  void _changeYears(int delta) {
    final current = int.tryParse(_years.text.trim()) ?? 1;
    final next = (current + delta).clamp(1, 50);
    _years.text = '$next';
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    if (_susu) {
      widget.store.saveSusuPlan(
        frequency: _frequency,
        dropPesewas: _readAmount(_amount.text)!,
        years: int.parse(_years.text.trim()),
      );
    } else {
      widget.store.savePensionPlan(
        age: int.parse(_age.text.trim()),
        basicSalaryPesewas: _readAmount(_salary.text)!,
        tier3Pesewas: _readAmount(_tier3.text)!,
      );
    }
    final messenger = ScaffoldMessenger.of(context);
    FocusScope.of(context).unfocus();
    widget.onSaved();
    messenger.showSnackBar(
      const SnackBar(content: Text('Plan saved for this session.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.colorScheme.surfaceContainerLowest,
      body: Form(
        key: _formKey,
        child: ListView(
          key: const Key('finance_input_form'),
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      _susu ? 'Make your savings plan' : 'Enter your pension details',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      _susu
                          ? 'Just three steps. You can change your plan later.'
                          : 'Fill in these details, then tap Save & Calculate.',
                      style: const TextStyle(fontSize: 14),
                    ),
                    const SizedBox(height: 18),
                    if (_susu) _buildSusuForm() else _buildPensionForm(),
                    const SizedBox(height: 16),
                    Text(
                      _susu
                          ? 'This is only an estimate. It does not collect money or promise interest.'
                          : 'These figures are estimates. Actual tax and pension rules may change.',
                      style: TextStyle(
                        fontSize: 12,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 12),
          child: FilledButton.icon(
            key: const Key('finance_save_calculate'),
            icon: const Icon(Icons.check_circle_outline),
            onPressed: _save,
            label: Text(_susu ? 'Save my plan' : 'Save & Calculate'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(56),
              textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPensionForm() {
    return Column(
      children: [
        _section('1. About you', [
          TextFormField(
            key: const Key('wealth_age_input'),
            controller: _age,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.next,
            decoration: _decoration('Your age (years)', hint: 'e.g. 35'),
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            validator: (value) {
              final age = int.tryParse((value ?? '').trim());
              return age == null || age < 18 || age > 59
                  ? 'Enter your age from 18 to 59'
                  : null;
            },
          ),
          const Text(
            'We estimate growth up to age 60.',
            style: TextStyle(fontSize: 12),
          ),
        ]),
        const SizedBox(height: 16),
        _section('2. Monthly salary', [
          TextFormField(
            key: const Key('wealth_salary_input'),
            controller: _salary,
            focusNode: _salaryFocus,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            textInputAction: TextInputAction.next,
            decoration: _decoration('Basic monthly salary (GH₵)',
                hint: 'e.g. 3000'),
            validator: (value) {
              final amount = _readAmount(value ?? '');
              if (amount == null || amount <= 0 || amount > 50000000) {
                return 'Enter a salary from GH₵ 1 to GH₵ 500,000';
              }
              return null;
            },
          ),
        ]),
        const SizedBox(height: 16),
        _section('3. Monthly pension savings', [
          TextFormField(
            key: const Key('wealth_tier3_input'),
            controller: _tier3,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            textInputAction: TextInputAction.done,
            decoration: _decoration('Your Tier 3 amount (GH₵)',
                hint: 'e.g. 300'),
            validator: (value) => _validateMoney(value, allowZero: true),
          ),
          const Text('Choose a percentage of your salary, or type your own amount.',
              style: TextStyle(fontSize: 13)),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final entry in const [
                ('5%', 0.05), ('10%', 0.10), ('16.5%', 0.165)
              ])
                OutlinedButton(
                  onPressed: () => _choosePercent(entry.$2),
                  child: Text(entry.$1),
                ),
            ],
          ),
          const Text(
            'Tax relief may be limited to part of your contribution. '
            'The full amount you enter is included in the growth estimate.',
            style: TextStyle(fontSize: 12),
          ),
        ]),
      ],
    );
  }

  Widget _buildSusuForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _section('1. When will you save?', [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final option in const [
                (SusuFrequency.daily, 'Every day', Icons.today_outlined),
                (SusuFrequency.weekly, 'Every week', Icons.date_range_outlined),
                (SusuFrequency.monthly, 'Every month', Icons.calendar_month_outlined),
              ])
                ChoiceChip(
                  key: Key('smartsusu_frequency_${option.$1.name}'),
                  avatar: Icon(option.$3, size: 20),
                  label: Text(option.$2, style: const TextStyle(fontSize: 15)),
                  selected: _frequency == option.$1,
                  onSelected: (_) => setState(() => _frequency = option.$1),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                ),
            ],
          ),
        ]),
        const SizedBox(height: 16),
        _section('2. How much will you save?', [
          TextFormField(
            key: const Key('smartsusu_amount_input'),
            controller: _amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            textInputAction: TextInputAction.next,
            decoration: _decoration('Amount in GH₵', hint: 'e.g. 20'),
            validator: (value) => _validateMoney(value),
          ),
        ]),
        const SizedBox(height: 16),
        _section('3. For how many years?', [
          Row(
            children: [
              IconButton.filledTonal(
                key: const Key('smartsusu_years_minus'),
                onPressed: () => _changeYears(-1),
                icon: const Icon(Icons.remove),
                tooltip: 'Remove one year',
                style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  key: const Key('smartsusu_years_input'),
                  controller: _years,
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  textInputAction: TextInputAction.done,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: _decoration('Years'),
                  validator: (value) {
                    final years = int.tryParse((value ?? '').trim());
                    return years == null || years < 1 || years > 50
                        ? 'Choose 1 to 50 years' : null;
                  },
                ),
              ),
              const SizedBox(width: 12),
              IconButton.filledTonal(
                key: const Key('smartsusu_years_plus'),
                onPressed: () => _changeYears(1),
                icon: const Icon(Icons.add),
                tooltip: 'Add one year',
                style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
              ),
            ],
          ),
        ]),
      ],
    );
  }
}
