import 'package:flutter/material.dart';
import 'package:gs_brand/gs_brand.dart';
import 'package:gs_ui/gs_ui.dart';
import '../data/models.dart';
import '../data/wealth_store.dart';

class GrowthPage extends StatelessWidget {
  const GrowthPage({super.key, required this.store, this.onOpenPlanner});

  final WealthStore store;
  final VoidCallback? onOpenPlanner;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final isSusu = store.activeMode == WealthMode.susu;
        if (store.isModeLocked && !store.hasSavedPlan) {
          return Scaffold(
            body: ListView(
              key: const Key('finance_growth_empty'),
              padding: const EdgeInsets.all(22),
              children: [
                const Text('Growth',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                const SizedBox(height: 14),
                GsWorkstationGroup(children: [
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      isSusu
                          ? 'Make your savings plan first to see how your money could grow.'
                          : 'Enter your pension plan first to see the growth estimate.',
                      style: const TextStyle(fontSize: 16),
                    ),
                  ),
                ]),
                const SizedBox(height: 18),
                if (onOpenPlanner != null)
                  FilledButton.icon(
                    key: const Key('finance_growth_open_planner'),
                    onPressed: onOpenPlanner,
                    icon: const Icon(Icons.edit_note_outlined),
                    label: const Text('Open Planner'),
                  ),
              ],
            ),
          );
        }
        final sessionGoals = store.savedGoals
            .where((goal) => goal.mode == store.activeMode)
            .toList();
        final totalFuture = isSusu
            ? store.susuResult.futureValuePesewas
            : store.pensionResult.futureValuePesewas;
        final totalCash = isSusu
            ? store.susuResult.totalCashDepositedPesewas
            : store.pensionResult.totalCashDepositedPesewas;
        final totalInterest = isSusu
            ? store.susuResult.interestEarnedPesewas
            : store.pensionResult.interestEarnedPesewas;

        // Standalone apps keep detailed year-by-year figures behind one
        // optional disclosure. Home and Growth never show fake unsaved metrics.
        if (store.isModeLocked) {
          return Scaffold(
            backgroundColor: Theme.of(context).colorScheme.surfaceContainerLowest,
            body: ListView(
              key: const Key('finance_simple_growth'),
              padding: const EdgeInsets.fromLTRB(18, 20, 18, 32),
              children: [
                Center(child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        isSusu ? 'How your money could grow'
                            : 'Your retirement estimate',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        isSusu ? 'Based on the plan you saved.'
                            : 'Based on your saved salary and pension plan.',
                        style: const TextStyle(fontSize: 14),
                      ),
                      const SizedBox(height: 16),
                      GsWorkstationGroup(children: [
                        GsWorkstationRow(
                          icon: Icons.savings_outlined,
                          label: isSusu ? 'Money you put in' : 'Total contributions',
                          value: formatPesewas(totalCash, includeDecimals: false),
                        ),
                        GsWorkstationRow(
                          icon: Icons.trending_up_outlined,
                          label: isSusu ? 'Possible extra' : 'Estimated growth',
                          value: formatPesewas(totalInterest, includeDecimals: false),
                        ),
                        GsWorkstationRow(
                          icon: Icons.account_balance_wallet_outlined,
                          label: isSusu ? 'Possible total' : 'Estimated final total',
                          value: formatPesewas(totalFuture, includeDecimals: false),
                        ),
                      ]),
                      const SizedBox(height: 12),
                      Text(
                        'Estimate uses an assumed ${(store.annualReturnRate * 100).toStringAsFixed(1)}% annual return. This may change. It is not guaranteed.',
                        style: TextStyle(fontSize: 12,
                          color: Theme.of(context).colorScheme.onSurfaceVariant),
                      ),
                      const SizedBox(height: 24),
                      Material(
                        color: Theme.of(context).colorScheme.surface,
                        borderRadius: BorderRadius.circular(22),
                        clipBehavior: Clip.antiAlias,
                        child: ExpansionTile(
                          key: const Key('finance_growth_details'),
                          title: Text(isSusu
                              ? 'See each year' : 'See yearly estimates'),
                          childrenPadding: const EdgeInsets.fromLTRB(8, 8, 8, 16),
                          children: [
                            if (isSusu)
                              _buildSusuTimeline(store.susuResult.yearlyBreakdown)
                            else
                              _buildPensionTimeline(store.pensionResult.ageBreakdown),
                          ],
                        ),
                      ),
                      if (sessionGoals.isNotEmpty) ...[
                        const SizedBox(height: 24),
                        const Text('My goals',
                            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 12),
                        GsWorkstationGroup(children: [
                          for (final goal in sessionGoals)
                            GsWorkstationRow(
                              icon: Icons.track_changes_outlined,
                              label: goal.title,
                              value: formatPesewas(goal.targetAmountPesewas,
                                  includeDecimals: false),
                            ),
                        ]),
                        const SizedBox(height: 8),
                        const Text('Open Settings to manage goals.',
                            style: TextStyle(fontSize: 12)),
                      ],
                    ],
                  ),
                )),
              ],
            ),
          );
        }

        final themeAccent = isSusu ? const Color(0xFF10B981) : GsColors.blue;
        final headerTitle = isSusu ? 'Smart Susu Wealth Timeline' : 'Retirement Wealth Timeline';

        return Scaffold(
          backgroundColor: GsColors.canvas,
          body: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header Banner
                GsGlassCard(
                  accentColor: themeAccent,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            headerTitle,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: isSusu ? const Color(0xFF047857) : GsColors.blue,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: isSusu ? const Color(0xFFECFDF5) : const Color(0xFFEFF6FF),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: isSusu ? const Color(0xFFA7F3D0) : const Color(0xFFBFDBFE),
                              ),
                            ),
                            child: Text(
                              '${(store.annualReturnRate * 100).toStringAsFixed(0)}% Annual Return',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: isSusu ? const Color(0xFF047857) : GsColors.blue,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          formatPesewas(totalFuture, includeDecimals: false),
                          style: TextStyle(
                            fontSize: 34,
                            fontWeight: FontWeight.w900,
                            color: isSusu ? const Color(0xFF059669) : GsColors.ink,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Stacked Bar representation matching Chart.js palette from prototype
                      _buildVisualRatioBar(totalCash, totalInterest, isSusu),
                      const SizedBox(height: 12),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 12,
                                height: 12,
                                decoration: BoxDecoration(
                                  color: isSusu ? const Color(0xFFCBD5E1) : GsColors.muted,
                                  borderRadius: BorderRadius.circular(3),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Your Cash: ${formatCompactPesewas(totalCash)}',
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: GsColors.muted),
                              ),
                            ],
                          ),
                          Row(
                            children: [
                              Container(
                                width: 12,
                                height: 12,
                                decoration: BoxDecoration(
                                  color: themeAccent,
                                  borderRadius: BorderRadius.circular(3),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Interest: ${formatCompactPesewas(totalInterest)}',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: isSusu ? const Color(0xFF047857) : GsColors.blue,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Milestones & Table
                const Text(
                  'Year-by-Year Growth Schedule',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: GsColors.ink),
                ),
                const SizedBox(height: 12),

                if (isSusu)
                  _buildSusuTimeline(store.susuResult.yearlyBreakdown)
                else
                  _buildPensionTimeline(store.pensionResult.ageBreakdown),

                if (store.isModeLocked && sessionGoals.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  const Text('My saved goals',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 12),
                  GsWorkstationGroup(children: [
                    for (final goal in sessionGoals)
                      GsWorkstationRow(
                        icon: Icons.track_changes_outlined,
                        label: goal.title,
                        value: formatPesewas(
                          goal.targetAmountPesewas, includeDecimals: false),
                      ),
                  ]),
                  const SizedBox(height: 8),
                  const Text(
                    'To create or remove goals, open Settings.',
                    style: TextStyle(fontSize: 12),
                  ),
                ],
                const SizedBox(height: 32),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildVisualRatioBar(int cash, int interest, bool isSusu) {
    final total = cash + interest;
    if (total <= 0) return const SizedBox.shrink();
    final cashFlex = ((cash / total) * 100).round().clamp(5, 95);
    final interestFlex = 100 - cashFlex;

    return Container(
      height: 16,
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(8)),
      child: Row(
        children: [
          Expanded(
            flex: cashFlex,
            child: Container(color: isSusu ? const Color(0xFFCBD5E1) : GsColors.muted.withValues(alpha: 0.6)),
          ),
          Expanded(
            flex: interestFlex,
            child: Container(color: isSusu ? const Color(0xFF10B981) : GsColors.blue),
          ),
        ],
      ),
    );
  }

  Widget _buildSusuTimeline(List<YearlyBreakdownPoint> list) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: GsColors.line, width: 1.2),
      ),
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: list.length,
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final pt = list[index];
          final isMilestone = pt.year == 0 || pt.year % 5 == 0 || pt.year == list.length - 1;
          return Container(
            color: isMilestone ? const Color(0xFFECFDF5) : Colors.transparent,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      pt.year == 0 ? 'Start' : 'Year ${pt.year}',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: isMilestone ? FontWeight.w800 : FontWeight.w600,
                        color: isMilestone ? const Color(0xFF047857) : GsColors.ink,
                      ),
                    ),
                    Text(
                      'Deposited: ${formatCompactPesewas(pt.totalDepositedPesewas)}',
                      style: const TextStyle(fontSize: 12, color: GsColors.muted),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      formatPesewas(pt.totalBalancePesewas, includeDecimals: false),
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: isMilestone ? const Color(0xFF059669) : GsColors.ink,
                      ),
                    ),
                    Text(
                      '+${formatCompactPesewas(pt.totalInterestPesewas)} interest',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF059669)),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildPensionTimeline(List<AgeBreakdownPoint> list) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: GsColors.line, width: 1.2),
      ),
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: list.length,
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final pt = list[index];
          final isMilestone = index == 0 || pt.age % 5 == 0 || index == list.length - 1;
          return Container(
            color: isMilestone ? const Color(0xFFEFF6FF) : Colors.transparent,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Age ${pt.age}',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: isMilestone ? FontWeight.w800 : FontWeight.w600,
                        color: isMilestone ? GsColors.blue : GsColors.ink,
                      ),
                    ),
                    Text(
                      'Deposited: ${formatCompactPesewas(pt.totalDepositedPesewas)}',
                      style: const TextStyle(fontSize: 12, color: GsColors.muted),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      formatPesewas(pt.totalBalancePesewas, includeDecimals: false),
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: isMilestone ? GsColors.blue : GsColors.ink,
                      ),
                    ),
                    Text(
                      '+${formatCompactPesewas(pt.totalInterestPesewas)} interest',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: GsColors.emerald),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
