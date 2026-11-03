import 'package:flutter/material.dart';
import 'package:gs_brand/gs_brand.dart';
import '../data/models.dart';
import '../data/wealth_store.dart';

class SaveGoalPage extends StatefulWidget {
  const SaveGoalPage({
    super.key,
    required this.store,
    required this.onSaved,
  });

  final WealthStore store;
  final VoidCallback onSaved;

  @override
  State<SaveGoalPage> createState() => _SaveGoalPageState();
}

class _SaveGoalPageState extends State<SaveGoalPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(
      text: widget.store.activeMode == WealthMode.susu
          ? widget.store.susuGoal.label
          : 'Retirement Fund (Age 60)',
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    final title = _titleController.text.trim();
    final messenger = ScaffoldMessenger.of(context);
    widget.store.saveCurrentGoal(title);
    Navigator.of(context).pop();
    messenger.showSnackBar(
      SnackBar(content: Text(widget.store.isModeLocked
          ? 'Goal saved for this session' : 'Goal saved to offline targets!')),
    );
    widget.onSaved();
  }

  @override
  Widget build(BuildContext context) {
    final isSusu = widget.store.activeMode == WealthMode.susu;
    final primaryColor = isSusu ? const Color(0xFF059669) : GsColors.blue;
    final targetAmountPesewas = isSusu
        ? widget.store.susuResult.futureValuePesewas
        : widget.store.pensionResult.futureValuePesewas;
    final monthlyDepositPesewas = isSusu
        ? widget.store.susuResult.monthlyEquivalentPesewas
        : widget.store.pensionResult.tier3ContributionPesewas;
    final years = isSusu
        ? widget.store.susuYears
        : widget.store.pensionResult.yearsToRetirement;

    return Scaffold(
      backgroundColor: GsColors.canvas,
      appBar: AppBar(
        title: Text(widget.store.isModeLocked
          ? (widget.store.activeMode == WealthMode.susu ? 'Save Susu Goal' : 'Save Pension Goal')
          : 'Save Wealth Goal',
          style: const TextStyle(fontWeight: FontWeight.w800)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: GsColors.line),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                backgroundColor: primaryColor.withValues(alpha: 0.12),
                                child: Icon(
                                  isSusu ? Icons.account_balance_wallet_outlined : Icons.savings_outlined,
                                  color: primaryColor,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      isSusu ? 'Smart Digital Susu Plan' : 'Tier 3 Retirement Plan',
                                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                                    ),
                                    Text(
                                      '$years Years Timeline • Compound Interest Enabled',
                                      style: const TextStyle(fontSize: 13, color: GsColors.muted),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const Divider(height: 28),
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text('Projected Target', style: TextStyle(fontSize: 12, color: GsColors.muted)),
                                    const SizedBox(height: 2),
                                    Text(
                                      formatPesewas(targetAmountPesewas, includeDecimals: false),
                                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: primaryColor),
                                    ),
                                  ],
                                ),
                              ),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text('Monthly Deposit', style: TextStyle(fontSize: 12, color: GsColors.muted)),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${formatPesewas(monthlyDepositPesewas, includeDecimals: false)}/mo',
                                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: GsColors.ink),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'Goal Title *',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: GsColors.ink),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      key: const Key('save_goal_title_field'),
                      controller: _titleController,
                      style: const TextStyle(fontSize: 16),
                      decoration: InputDecoration(
                        hintText: 'e.g. My Next Shop, Children Education',
                        prefixIcon: const Icon(Icons.bookmark_outline, size: 22),
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Please enter a goal title';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 32),
                    FilledButton.icon(
                      key: const Key('btn_save_goal_confirm'),
                      style: FilledButton.styleFrom(
                        backgroundColor: primaryColor,
                        minimumSize: const Size.fromHeight(50),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      onPressed: _isSaving ? null : _save,
                      icon: const Icon(Icons.check, size: 20),
                      label: Text(
                        _isSaving ? 'Saving…' : 'Save Goal',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                      ),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      key: const Key('btn_save_goal_cancel'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(50),
                        side: const BorderSide(color: GsColors.line, width: 1.5),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text(
                        'Cancel',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: GsColors.ink),
                      ),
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

