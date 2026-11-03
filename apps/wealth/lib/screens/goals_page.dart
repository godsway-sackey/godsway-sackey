import 'package:flutter/material.dart';
import 'package:gs_brand/gs_brand.dart';
import 'package:gs_ui/gs_ui.dart';
import '../data/models.dart';
import '../data/wealth_store.dart';

class GoalsPage extends StatelessWidget {
  const GoalsPage({super.key, required this.store, required this.onNavigateToPlanner});

  final WealthStore store;
  final VoidCallback onNavigateToPlanner;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final goals = store.isModeLocked
            ? store.savedGoals.where((goal) => goal.mode == store.activeMode).toList()
            : store.savedGoals;
        final totalTarget = goals.fold<int>(0, (sum, g) => sum + g.targetAmountPesewas);

        return Scaffold(
          appBar: store.isModeLocked ? AppBar(title: const Text('My Goals')) : null,
          backgroundColor: GsColors.canvas,
          body: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // The standalone applications use the same compact grouped
                // language as EMR; legacy mixed-mode previews stay unchanged.
                if (store.isModeLocked)
                  GsWorkstationGroup(children: [
                    GsWorkstationRow(
                      icon: Icons.track_changes_outlined,
                      label: 'Saved goals',
                      value: '${goals.length}',
                    ),
                    GsWorkstationRow(
                      icon: Icons.savings_outlined,
                      label: 'Illustrative target total',
                      value: formatCompactPesewas(totalTarget),
                    ),
                  ])
                else GsGlassCard(
                  accentColor: const Color(0xFF10B981),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFD1FAE5),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(Icons.track_changes_rounded, size: 32, color: Color(0xFF047857)),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${goals.length} Saved Targets',
                              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: GsColors.muted),
                            ),
                            const SizedBox(height: 2),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                formatPesewas(totalTarget, includeDecimals: false),
                                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Color(0xFF059669)),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Goals List
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(store.isModeLocked ? 'My Goals (This Session)' : 'My Offline Goals',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: GsColors.ink)),
                    TextButton.icon(
                      style: TextButton.styleFrom(foregroundColor: const Color(0xFF047857)),
                      icon: const Icon(Icons.add_rounded, size: 20),
                      label: const Text('Add Plan', style: TextStyle(fontWeight: FontWeight.w700)),
                      onPressed: onNavigateToPlanner,
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                if (goals.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: GsColors.line),
                    ),
                    child: Column(
                      children: [
                        const Icon(Icons.savings_outlined, size: 48, color: GsColors.muted),
                        const SizedBox(height: 12),
                        const Text('No Saved Goals Yet', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: GsColors.ink)),
                        const SizedBox(height: 4),
                        Text(store.isModeLocked
                            ? 'Save a plan in Planner, then create goals in Settings.'
                            : 'Design a plan in the Planner tab and tap "Save As My Goal".',
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 13, color: GsColors.muted)),
                        const SizedBox(height: 16),
                        FilledButton(
                          style: FilledButton.styleFrom(backgroundColor: const Color(0xFF059669)),
                          onPressed: onNavigateToPlanner,
                          child: const Text('Open Planner'),
                        ),
                      ],
                    ),
                  )
                else
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: goals.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final goal = goals[index];
                      return _buildGoalCard(context, goal);
                    },
                  ),
                const SizedBox(height: 32),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildGoalCard(BuildContext context, SavedWealthGoal goal) {
    final isSusu = goal.mode == WealthMode.susu;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: GsColors.line, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: isSusu ? const Color(0xFFECFDF5) : const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isSusu ? const Color(0xFFA7F3D0) : const Color(0xFFBFDBFE),
                  ),
                ),
                child: Text(
                  isSusu ? 'Daily Susu' : 'Tier 3 Pension',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: isSusu ? const Color(0xFF047857) : GsColors.blue,
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline_rounded, size: 20, color: GsColors.muted),
                tooltip: 'Delete goal',
                onPressed: () => _confirmDelete(context, goal),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            goal.title,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: GsColors.ink),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Projected Amount', style: TextStyle(fontSize: 12, color: GsColors.muted)),
                  Text(
                    formatPesewas(goal.targetAmountPesewas, includeDecimals: false),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: isSusu ? const Color(0xFF059669) : GsColors.blue,
                    ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text('Monthly Drop', style: TextStyle(fontSize: 12, color: GsColors.muted)),
                  Text(
                    '${formatPesewas(goal.monthlyDepositPesewas, includeDecimals: false)}/mo',
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: GsColors.ink),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _confirmDelete(BuildContext context, SavedWealthGoal goal) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Goal?'),
        content: Text('Remove "${goal.title}" from your offline targets?'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: GsColors.navActiveRed),
            onPressed: () {
              store.deleteGoal(goal.id);
              Navigator.of(ctx).pop();
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}
