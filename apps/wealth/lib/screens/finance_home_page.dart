import 'package:flutter/material.dart';
import 'package:gs_ui/gs_ui.dart';
import '../data/models.dart';
import '../data/wealth_store.dart';

/// Home shows only a completed plan. Default calculator figures are never
/// presented as the user's real earnings or saved savings.
class FinanceHomePage extends StatelessWidget {
  const FinanceHomePage({
    super.key,
    required this.store,
    required this.onOpenPlanner,
  });

  final WealthStore store;
  final VoidCallback onOpenPlanner;

  @override
  Widget build(BuildContext context) {
    final susu = store.activeMode == WealthMode.susu;
    final theme = Theme.of(context);
    final accent = theme.colorScheme.primary;
    final result = susu ? store.susuResult.futureValuePesewas
        : store.pensionResult.futureValuePesewas;

    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => ListView(
        key: const Key('finance_home'),
        padding: const EdgeInsets.fromLTRB(18, 22, 18, 32),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    susu ? 'My savings plan' : 'My pension plan',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (!store.hasSavedPlan) ...[
                    Text(
                      susu
                          ? 'Want to know how your daily, weekly or monthly savings could grow? Start with a simple plan.'
                          : 'Enter your salary, age and pension savings to see an estimate.',
                      style: const TextStyle(fontSize: 16, height: 1.5),
                    ),
                    const SizedBox(height: 24),
                    Material(
                      color: theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(26),
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          children: [
                            Icon(
                              susu
                                  ? Icons.savings_outlined
                                  : Icons.account_balance_wallet_outlined,
                              color: accent,
                              size: 56,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              susu ? 'Start with your amount' : 'Start with your details',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 12),
                            FilledButton.icon(
                              key: const Key('finance_start_planner'),
                              onPressed: onOpenPlanner,
                              icon: const Icon(Icons.edit_note_outlined),
                              label: Text(susu ? 'Make my savings plan' : 'Create my pension plan'),
                              style: FilledButton.styleFrom(
                                minimumSize: const Size.fromHeight(54),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ] else ...[
                    Text(
                      susu ? 'Based on the savings amount you entered.'
                          : 'Based on the salary and pension contribution you entered.',
                      style: const TextStyle(fontSize: 14),
                    ),
                    const SizedBox(height: 18),
                    GsWorkstationGroup(
                      children: susu ? [
                        GsWorkstationRow(
                          icon: Icons.payments_outlined,
                          label: 'You plan to save',
                          value: formatPesewas(store.susuDropPesewas,
                              includeDecimals: false),
                          description: switch (store.susuFrequency) {
                            SusuFrequency.daily => 'Every day',
                            SusuFrequency.weekly => 'Every week',
                            SusuFrequency.monthly => 'Every month',
                          },
                        ),
                        GsWorkstationRow(
                          icon: Icons.calendar_month_outlined,
                          label: 'For how long?',
                          value: '${store.susuYears} ${store.susuYears == 1 ? 'year' : 'years'}',
                        ),
                        GsWorkstationRow(
                          icon: Icons.savings_outlined,
                          label: 'Money you put in',
                          value: formatPesewas(
                            store.susuResult.totalCashDepositedPesewas,
                            includeDecimals: false,
                          ),
                        ),
                        GsWorkstationRow(
                          icon: Icons.trending_up_outlined,
                          label: 'Possible total',
                          value: formatPesewas(result, includeDecimals: false),
                          description: 'Estimate only. Growth is not guaranteed.',
                        ),
                      ] : [
                        GsWorkstationRow(
                          icon: Icons.payments_outlined,
                          label: 'Monthly salary',
                          value: formatPesewas(store.pensionBasicSalaryPesewas,
                              includeDecimals: false),
                        ),
                        GsWorkstationRow(
                          icon: Icons.savings_outlined,
                          label: 'Monthly pension savings',
                          value: formatPesewas(store.pensionTier3Pesewas,
                              includeDecimals: false),
                        ),
                        GsWorkstationRow(
                          icon: Icons.account_balance_wallet_outlined,
                          label: 'Projected retirement value',
                          value: formatPesewas(result, includeDecimals: false),
                        ),
                        GsWorkstationRow(
                          icon: Icons.receipt_long_outlined,
                          label: 'Estimated monthly tax difference',
                          value: formatPesewas(
                            store.pensionResult.monthlyTaxSavingsPesewas,
                            includeDecimals: false,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    OutlinedButton.icon(
                      key: const Key('finance_edit_plan'),
                      onPressed: onOpenPlanner,
                      icon: const Icon(Icons.edit_outlined),
                      label: const Text('Edit my plan'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  Text(
                    susu
                        ? 'This app does not collect or keep your savings. These numbers only show what might happen.'
                        : 'These are estimates, not a pension account balance or guaranteed tax outcome.',
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.45,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Plans saved here last for this app session. Do not depend on this device as your only copy.',
                    style: TextStyle(fontSize: 12, height: 1.45),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
