import 'package:flutter/material.dart';
import 'package:gs_brand/gs_brand.dart';
import 'package:gs_ui/gs_ui.dart';
import '../data/models.dart';
import '../data/wealth_store.dart';
import 'save_goal_page.dart';

class PlannerPage extends StatelessWidget {
  const PlannerPage({
    super.key,
    required this.store,
    required this.onNavigateToGrowth,
    required this.onNavigateToGoals,
    required this.onNavigateToAdvisors,
  });

  final WealthStore store;
  final VoidCallback onNavigateToGrowth;
  final VoidCallback onNavigateToGoals;
  final VoidCallback onNavigateToAdvisors;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final mode = store.activeMode;
        return Scaffold(
          backgroundColor: GsColors.canvas,
          body: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!store.isModeLocked) ...[
                  _buildModeSelector(context),
                  const SizedBox(height: 18),
                  _buildHeroHeader(context, mode),
                  const SizedBox(height: 16),
                ] else ...[
                  _buildCompactOverview(context, mode),
                  const SizedBox(height: 24),
                ],

                // 3. Mode-Specific Content
                if (mode == WealthMode.susu) ...[
                  _buildSusuInputs(context),
                  const SizedBox(height: 20),
                  _buildSusuComparison(context),
                ] else ...[
                  _buildPensionInputs(context),
                  const SizedBox(height: 20),
                  _buildPensionComparison(context),
                ],

                const SizedBox(height: 24),

                // 4. Action Buttons (Save Goal, View Growth & Advisors)
                if (!store.isModeLocked) _buildActionRow(context),
                const SizedBox(height: 32),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildCompactOverview(BuildContext context, WealthMode mode) {
    final isSusu = mode == WealthMode.susu;
    final future = isSusu
        ? store.susuResult.futureValuePesewas
        : store.pensionResult.futureValuePesewas;
    final deposited = isSusu
        ? store.susuResult.totalCashDepositedPesewas
        : store.pensionResult.totalCashDepositedPesewas;
    final interest = isSusu
        ? store.susuResult.interestEarnedPesewas
        : store.pensionResult.interestEarnedPesewas;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                isSusu ? 'Your savings overview' : 'Your pension overview',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ),
            const SizedBox(height: 12),
            GsWorkstationGroup(
              children: [
                GsWorkstationRow(
                  icon: Icons.account_balance_wallet_outlined,
                  label: 'Projected value',
                  description: 'Illustrative estimate, not a guaranteed return',
                  value: formatCompactPesewas(future),
                ),
                GsWorkstationRow(
                  icon: Icons.savings_outlined,
                  label: 'Your contributions',
                  value: formatCompactPesewas(deposited),
                ),
                GsWorkstationRow(
                  icon: Icons.trending_up_outlined,
                  label: 'Projected interest',
                  value: formatCompactPesewas(interest),
                ),
                if (!isSusu)
                  GsWorkstationRow(
                    icon: Icons.receipt_long_outlined,
                    label: 'Estimated monthly tax change',
                    value: formatCompactPesewas(
                      store.pensionResult.monthlyTaxSavingsPesewas,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 22),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                'Quick Actions',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(height: 12),
            GsWorkstationShortcuts(actions: [
              GsWorkstationAction(
                key: const Key('wealth_quick_save'),
                icon: Icons.bookmark_add_outlined,
                label: 'Save Goal',
                onTap: () => _promptSaveGoal(context),
              ),
              GsWorkstationAction(
                key: const Key('wealth_quick_growth'),
                icon: Icons.trending_up_outlined,
                label: 'Growth',
                onTap: onNavigateToGrowth,
              ),
              GsWorkstationAction(
                key: const Key('wealth_quick_goals'),
                icon: Icons.track_changes_outlined,
                label: 'Goals',
                onTap: onNavigateToGoals,
              ),
              GsWorkstationAction(
                key: const Key('wealth_quick_support'),
                icon: Icons.support_agent_outlined,
                label: 'Support',
                onTap: onNavigateToAdvisors,
              ),
            ]),
            const SizedBox(height: 22),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                isSusu ? 'Savings plan' : 'Pension and tax assumptions',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeroHeader(BuildContext context, WealthMode mode) {
    if (mode == WealthMode.susu) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: const [
          Text(
            'Turn small daily sales into\nbig future wealth.',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: Color(0xFF047857),
              height: 1.25,
            ),
          ),
          SizedBox(height: 6),
          Text(
            'See what happens when your money works for you, instead of sleeping under the mattress.',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: GsColors.muted,
              height: 1.35,
            ),
          ),
        ],
      );
    } else {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: const [
          Text(
            'Stop losing money to taxes.\nBuild your own wealth.',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: GsColors.blue,
              height: 1.25,
            ),
          ),
          SizedBox(height: 6),
          Text(
            'See exactly how much tax you pay without a pension, and how much wealth you can build by saving today.',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: GsColors.muted,
              height: 1.35,
            ),
          ),
        ],
      );
    }
  }

  Widget _buildModeSelector(BuildContext context) {
    final mode = store.activeMode;
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: GsColors.line, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: _personaTabButton(
              title: 'Daily / Weekly Susu',
              subtitle: 'Informal & Self-Employed',
              icon: Icons.wallet_rounded,
              selected: mode == WealthMode.susu,
              activeColor: const Color(0xFF059669),
              onTap: () => store.setActiveMode(WealthMode.susu),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: _personaTabButton(
              title: 'Salaried Tax Saver',
              subtitle: 'Formal Payroll & Tier 3',
              icon: Icons.shield_outlined,
              selected: mode == WealthMode.pension,
              activeColor: GsColors.blue,
              onTap: () => store.setActiveMode(WealthMode.pension),
            ),
          ),
        ],
      ),
    );
  }

  Widget _personaTabButton({
    required String title,
    required String subtitle,
    required IconData icon,
    required bool selected,
    required Color activeColor,
    required VoidCallback onTap,
  }) {
    return Material(
      color: selected ? activeColor : Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 26,
                color: selected ? Colors.white : GsColors.ink,
              ),
              const SizedBox(height: 4),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: selected ? Colors.white : GsColors.ink,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: selected ? Colors.white.withValues(alpha: 0.90) : GsColors.muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --- Susu Section (Authentic Emerald Theme from informal_sector_wealth_builder.html) ---
  Widget _buildSusuInputs(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: const Color(0xFF10B981).withValues(alpha: 0.25),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF10B981).withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top emerald accent bar (border-t-4 border-t-emerald-500 from prototype)
          Container(
            height: 5,
            width: double.infinity,
            color: const Color(0xFF10B981),
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Step 1 Header
                Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(
                        color: Color(0xFFD1FAE5),
                        shape: BoxShape.circle,
                      ),
                      child: const Text(
                        '1',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF047857),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'Your Savings Plan',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          color: GsColors.ink,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                // Goal selection
                const Text(
                  'What are you saving for?',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: GsColors.ink),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<SusuGoal>(
                  isExpanded: true,
                  initialValue: store.susuGoal,
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: GsColors.canvas,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFF10B981), width: 2),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: GsColors.line),
                    ),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  items: SusuGoal.values.map((g) {
                    return DropdownMenuItem(
                      value: g,
                      child: Text(
                        g.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                      ),
                    );
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) store.setSusuGoal(val);
                  },
                ),
                const SizedBox(height: 18),

                // Duration stepper
                const Text(
                  'How many years to reach this goal?',
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: GsColors.ink),
                ),
                const SizedBox(height: 10),
                _DurationStepper(
                  years: store.susuYears,
                  accentColor: const Color(0xFF10B981),
                  textColor: const Color(0xFF047857),
                  onChanged: (newYears) => store.setSusuYears(newYears),
                ),
                const SizedBox(height: 16),

                // Frequency toggle (Daily vs Weekly vs Monthly)
                const Text(
                  'How often can you drop money?',
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: GsColors.ink),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: _susuFrequencyButton(
                        label: 'Every Day',
                        selected: store.susuFrequency == SusuFrequency.daily,
                        onTap: () =>
                            store.setSusuFrequency(SusuFrequency.daily),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: _susuFrequencyButton(
                        label: 'Every Week',
                        selected: store.susuFrequency == SusuFrequency.weekly,
                        onTap: () =>
                            store.setSusuFrequency(SusuFrequency.weekly),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: _susuFrequencyButton(
                        label: 'Every Month',
                        selected: store.susuFrequency == SusuFrequency.monthly,
                        onTap: () =>
                            store.setSusuFrequency(SusuFrequency.monthly),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Drop amount presets
                Text(
                  switch (store.susuFrequency) {
                    SusuFrequency.daily => 'How much will you save daily?',
                    SusuFrequency.weekly => 'How much will you save weekly?',
                    SusuFrequency.monthly => 'How much will you save monthly?',
                  },
                  style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: GsColors.ink),
                ),
                const SizedBox(height: 8),
                Row(
                  children: (switch (store.susuFrequency) {
                    SusuFrequency.daily => [1000, 2000, 5000],
                    SusuFrequency.weekly => [5000, 10000, 20000],
                    SusuFrequency.monthly => [10000, 20000, 50000],
                  })
                      .map((amt) {
                    final isSel = store.susuDropPesewas == amt;
                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            backgroundColor: isSel
                                ? const Color(0xFFECFDF5)
                                : Colors.white,
                            side: BorderSide(
                              color: isSel
                                  ? const Color(0xFF10B981)
                                  : GsColors.line,
                              width: isSel ? 2 : 1,
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 11),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10)),
                          ),
                          onPressed: () => store.setSusuDropPesewas(amt),
                          child: Text(
                            'GH₵ ${(amt / 100).toStringAsFixed(0)}',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: isSel
                                  ? const Color(0xFF047857)
                                  : GsColors.ink,
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),

                // Custom drop amount input
                TextFormField(
                  key: ValueKey('drop_${store.susuDropPesewas}'),
                  initialValue: (store.susuDropPesewas / 100).toStringAsFixed(0),
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    prefixText: 'GH₵ ',
                    labelText: 'Custom Drop Amount',
                    filled: true,
                    fillColor: GsColors.canvas,
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFF10B981), width: 2),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: GsColors.line),
                    ),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onChanged: (val) {
                    final parsed = double.tryParse(val.trim());
                    if (parsed != null && parsed > 0) {
                      store.setSusuDropPesewas((parsed * 100).round());
                    }
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _susuFrequencyButton({required String label, required bool selected, required VoidCallback onTap}) {
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        backgroundColor: selected ? const Color(0xFFECFDF5) : Colors.white,
        foregroundColor: selected ? const Color(0xFF047857) : GsColors.ink,
        side: BorderSide(
          color: selected ? const Color(0xFF10B981) : const Color(0xFFCBD5E1),
          width: selected ? 2 : 1,
        ),
        padding: const EdgeInsets.symmetric(vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      onPressed: onTap,
      child: Text(
        label,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w800,
          color: selected ? const Color(0xFF047857) : GsColors.ink,
        ),
      ),
    );
  }

  Widget _buildSusuComparison(BuildContext context) {
    final res = store.susuResult;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Step 2 Header
        Row(
          children: [
            Container(
              width: 32,
              height: 32,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: Color(0xFFD1FAE5),
                shape: BoxShape.circle,
              ),
              child: const Text(
                '2',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF047857),
                ),
              ),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'See the Difference!',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  color: GsColors.ink,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Option A: The Mattress
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFE2E8F0), width: 2),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.02),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text(
                    'NORMAL SUSU / MATTRESS',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF475569),
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: const [
                  Icon(Icons.inventory_2_outlined, size: 20, color: Color(0xFF94A3B8)),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Money Sleeping in a Box',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF475569),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Text(
                'No interest earned. Money loses value to inflation.',
                style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
              ),
              const SizedBox(height: 10),
              Text(
                formatPesewas(res.totalCashDepositedPesewas, includeDecimals: false),
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF334155),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Option B: Smart Susu
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: const Color(0xFFECFDF5),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFF34D399), width: 2),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF10B981).withValues(alpha: 0.14),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFF10B981),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: const [
                      Icon(Icons.bolt_rounded, size: 14, color: Colors.white),
                      SizedBox(width: 2),
                      Text(
                        'SMART CHOICE',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: const [
                  Icon(Icons.trending_up_rounded, size: 22, color: Color(0xFF059669)),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Smart Digital Susu',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF064E3B),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Text(
                'Money is invested safely by experts to earn compound interest.',
                style: TextStyle(fontSize: 12, color: Color(0xFF047857), fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 10),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  formatPesewas(res.futureValuePesewas, includeDecimals: false),
                  style: const TextStyle(
                    fontSize: 36,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF059669),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFFD1FAE5).withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFA7F3D0)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Expanded(
                      child: Text(
                        'FREE Interest Earned:',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF065F46),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Text(
                          formatPesewas(res.interestEarnedPesewas, includeDecimals: false),
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF059669),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // --- Pension Section (Cobalt Blue Theme from personal_pension_tax_planner.html) ---
  Widget _buildPensionInputs(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: GsColors.blue.withValues(alpha: 0.25),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: GsColors.blue.withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top blue accent bar (matching prototype glass card)
          Container(
            height: 5,
            width: double.infinity,
            color: GsColors.blue,
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(
                        color: Color(0xFFDBEAFE),
                        shape: BoxShape.circle,
                      ),
                      child: const Text('1', style: TextStyle(fontWeight: FontWeight.w900, color: GsColors.blue)),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'Your Details',
                        style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: GsColors.ink),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                // Age & Retirement
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        key: ValueKey('age_${store.pensionAge}'),
                        initialValue: store.pensionAge.toString(),
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: 'Your Age',
                          filled: true,
                          fillColor: GsColors.canvas,
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: GsColors.blue, width: 2),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: GsColors.line),
                          ),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onChanged: (val) {
                          final a = int.tryParse(val.trim());
                          if (a != null) store.setPensionAge(a);
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        readOnly: true,
                        initialValue: '60 yrs (Standard)',
                        decoration: InputDecoration(
                          labelText: 'Target Retirement',
                          filled: true,
                          fillColor: GsColors.canvas.withValues(alpha: 0.5),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Basic Salary
                TextFormField(
                  key: ValueKey('salary_${store.pensionBasicSalaryPesewas}'),
                  initialValue: (store.pensionBasicSalaryPesewas / 100).toStringAsFixed(0),
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    prefixText: 'GH₵ ',
                    labelText: 'Basic Monthly Salary',
                    helperText: 'SSNIT Tier 1 (5.5%) will be calculated automatically',
                    filled: true,
                    fillColor: GsColors.canvas,
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: GsColors.blue, width: 2),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: GsColors.line),
                    ),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onChanged: (val) {
                    final parsed = double.tryParse(val.trim());
                    if (parsed != null && parsed >= 0) {
                      store.setPensionBasicSalary((parsed * 100).round());
                    }
                  },
                ),
                const SizedBox(height: 18),

                // Tier 3 Contribution Presets
                const Text('How much do you want to save monthly?', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: GsColors.ink)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _percentChip('5%', 0.05),
                    const SizedBox(width: 6),
                    _percentChip('10%', 0.10),
                    const SizedBox(width: 6),
                    _percentChip('16.5% Max', 0.165, isHighlight: true),
                  ],
                ),
                const SizedBox(height: 12),

                TextFormField(
                  key: ValueKey('tier3_${store.pensionTier3Pesewas}'),
                  initialValue: (store.pensionTier3Pesewas / 100).toStringAsFixed(0),
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    prefixText: 'GH₵ ',
                    labelText: 'Monthly Tier 3 Savings Amount',
                    filled: true,
                    fillColor: GsColors.canvas,
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: GsColors.blue, width: 2),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: GsColors.line),
                    ),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onChanged: (val) {
                    final parsed = double.tryParse(val.trim());
                    if (parsed != null && parsed >= 0) {
                      store.setPensionTier3((parsed * 100).round());
                    }
                  },
                ),
                const SizedBox(height: 8),
                const Text(
                  'You can save any amount. Under the National Pensions Act, 2008 (Act 766), contributions up to 16.5% of your basic salary are completely tax-free.',
                  style: TextStyle(fontSize: 12, color: GsColors.muted, height: 1.35),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _percentChip(String label, double percent, {bool isHighlight = false}) {
    return Expanded(
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          backgroundColor: isHighlight ? const Color(0xFFEFF6FF) : Colors.white,
          side: BorderSide(color: isHighlight ? GsColors.blue : GsColors.line, width: isHighlight ? 1.5 : 1),
          padding: const EdgeInsets.symmetric(vertical: 10),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
        onPressed: () => store.setPensionTier3Percentage(percent),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: isHighlight ? GsColors.blue : GsColors.ink,
          ),
        ),
      ),
    );
  }

  Widget _buildPensionComparison(BuildContext context) {
    final res = store.pensionResult;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Step 2 Header
        Row(
          children: [
            Container(
              width: 32,
              height: 32,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: Color(0xFFDBEAFE),
                shape: BoxShape.circle,
              ),
              child: const Text('2', style: TextStyle(fontWeight: FontWeight.w900, color: GsColors.blue)),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'Your Monthly Breakdown',
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: GsColors.ink),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Card 1: WITHOUT Tier 3 Savings
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFE2E8F0), width: 1.5),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.02),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'WITHOUT Tier 3 Savings',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Color(0xFF64748B)),
              ),
              const Divider(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Text('Tax you pay to government:', style: TextStyle(fontSize: 13, color: GsColors.muted)),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    formatPesewas(res.taxWithoutPesewas),
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Color(0xFFDC2626)),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: const [
                  Expanded(
                    child: Text('Personal Pension saved:', style: TextStyle(fontSize: 13, color: GsColors.muted)),
                  ),
                  SizedBox(width: 8),
                  Text('GH₵ 0.00', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF94A3B8))),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Card 2: WITH Tier 3 Savings
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: const Color(0xFFEFF6FF),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFBFDBFE), width: 2),
            boxShadow: [
              BoxShadow(
                color: GsColors.blue.withValues(alpha: 0.10),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: GsColors.blue,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text(
                    'YOUR PLAN',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 2),
              const Text(
                'WITH Tier 3 Savings',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Color(0xFF1E3A8A)),
              ),
              const Divider(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Text('Tax you pay to government:', style: TextStyle(fontSize: 13, color: GsColors.muted)),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    formatPesewas(res.taxWithPesewas),
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Color(0xFF059669)),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Text('Personal Pension saved:', style: TextStyle(fontSize: 13, color: GsColors.muted)),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    formatPesewas(res.tier3ContributionPesewas),
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: Color(0xFF1D4ED8)),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white),
                ),
                child: Center(
                  child: Text(
                    '🎉 By saving, your tax drops by ${formatPesewas(res.monthlyTaxSavingsPesewas)}! (Tax Cut / Monthly Take-Home Boost)',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Color(0xFF1E3A8A)),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // Step 3: Estimated Amount at Retirement
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.96),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: GsColors.blue.withValues(alpha: 0.25),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: GsColors.blue.withValues(alpha: 0.08),
                blurRadius: 20,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      color: Color(0xFFDBEAFE),
                      shape: BoxShape.circle,
                    ),
                    child: const Text('3', style: TextStyle(fontWeight: FontWeight.w900, color: GsColors.blue)),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Estimated Amount at Retirement',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: GsColors.ink),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Text(
                'See what your monthly contribution becomes at Age 60 (assuming 15% annual return).',
                style: TextStyle(fontSize: 12, color: GsColors.muted, height: 1.3),
              ),
              const SizedBox(height: 12),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  formatPesewas(res.futureValuePesewas, includeDecimals: false),
                  style: const TextStyle(fontSize: 36, fontWeight: FontWeight.w900, color: GsColors.blue),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Money you put in (Your Cash Deposits)', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: GsColors.muted)),
                        const SizedBox(height: 2),
                        Text(formatCompactPesewas(res.totalCashDepositedPesewas), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: GsColors.ink)),
                      ],
                    ),
                  ),
                  Container(width: 1, height: 32, color: GsColors.line),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Interest Earned', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: GsColors.muted)),
                        const SizedBox(height: 2),
                        Text(formatCompactPesewas(res.interestEarnedPesewas), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Color(0xFF059669))),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildActionRow(BuildContext context) {
    final isSusu = store.activeMode == WealthMode.susu;
    final primaryColor = isSusu ? const Color(0xFF059669) : GsColors.blue;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isNarrow = constraints.maxWidth < 420;
        final buttons = [
          SizedBox(
            width: isNarrow ? double.infinity : null,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: primaryColor,
                padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              icon: const Icon(Icons.bookmark_add_outlined, size: 22),
              label: const Text('Save As My Goal', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
              onPressed: () => _promptSaveGoal(context),
            ),
          ),
          SizedBox(
            width: isNarrow ? double.infinity : null,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                side: BorderSide(color: primaryColor, width: 1.5),
              ),
              icon: Icon(Icons.trending_up_rounded, size: 22, color: primaryColor),
              label: Text('View Growth', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: primaryColor)),
              onPressed: onNavigateToGrowth,
            ),
          ),
        ];

        return Column(
          children: [
            if (isNarrow) ...[
              buttons[0],
              const SizedBox(height: 10),
              buttons[1],
            ] else ...[
              Row(
                children: [
                  Expanded(child: buttons[0]),
                  const SizedBox(width: 10),
                  Expanded(child: buttons[1]),
                ],
              ),
            ],
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: GsColors.ink,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  elevation: 0,
                  side: const BorderSide(color: GsColors.line, width: 1.2),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                icon: Icon(
                  Icons.support_agent_rounded,
                  size: 24,
                  color: primaryColor,
                ),
                label: const Text(
                  'Seek Support',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                ),
                onPressed: onNavigateToAdvisors,
              ),
            ),
          ],
        );
      },
    );
  }

  void _promptSaveGoal(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SaveGoalPage(
          store: store,
          onSaved: onNavigateToGoals,
        ),
      ),
    );
  }
}

class _DurationStepper extends StatefulWidget {
  const _DurationStepper({
    required this.years,
    required this.onChanged,
    required this.accentColor,
    required this.textColor,
  });

  final int years;
  final ValueChanged<int> onChanged;
  final Color accentColor;
  final Color textColor;

  @override
  State<_DurationStepper> createState() => _DurationStepperState();
}

class _DurationStepperState extends State<_DurationStepper> {
  late TextEditingController _ctrl;
  late FocusNode _focusNode;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: '${widget.years} years');
    _focusNode = FocusNode();
    _focusNode.addListener(() {
      if (!_focusNode.hasFocus) {
        _commitText();
      }
    });
  }

  @override
  void didUpdateWidget(covariant _DurationStepper oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_focusNode.hasFocus) {
      _ctrl.text = '${widget.years} years';
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _commitText() {
    final clean = _ctrl.text.replaceAll(RegExp(r'[^0-9]'), '').trim();
    final parsed = int.tryParse(clean);
    if (parsed != null) {
      final clamped = parsed.clamp(1, 50);
      widget.onChanged(clamped);
      _ctrl.text = '$clamped years';
    } else {
      _ctrl.text = '${widget.years} years';
    }
  }

  void _step(int delta) {
    final next = (widget.years + delta).clamp(1, 50);
    widget.onChanged(next);
    _ctrl.text = '$next years';
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton.filled(
          key: const Key('duration_decrement_button'),
          style: IconButton.styleFrom(
            backgroundColor: widget.accentColor.withValues(alpha: 0.15),
            foregroundColor: widget.textColor,
            minimumSize: const Size(48, 48),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          onPressed: widget.years > 1 ? () => _step(-1) : null,
          icon: const Icon(Icons.remove, size: 22),
          tooltip: 'Decrease by 1 year',
        ),
        const SizedBox(width: 12),
        SizedBox(
          width: 130,
          child: TextField(
            key: const Key('duration_input_field'),
            controller: _ctrl,
            focusNode: _focusNode,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: widget.textColor,
            ),
            decoration: InputDecoration(
              filled: true,
              fillColor: Colors.white,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: widget.accentColor),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: widget.accentColor, width: 2),
              ),
            ),
            onSubmitted: (_) => _commitText(),
          ),
        ),
        const SizedBox(width: 12),
        IconButton.filled(
          key: const Key('duration_increment_button'),
          style: IconButton.styleFrom(
            backgroundColor: widget.accentColor.withValues(alpha: 0.15),
            foregroundColor: widget.textColor,
            minimumSize: const Size(48, 48),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          onPressed: widget.years < 50 ? () => _step(1) : null,
          icon: const Icon(Icons.add, size: 22),
          tooltip: 'Increase by 1 year',
        ),
      ],
    );
  }
}
