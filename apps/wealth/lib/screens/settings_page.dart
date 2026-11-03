import 'package:flutter/material.dart';
import 'package:gs_brand/gs_brand.dart';
import 'package:gs_ui/gs_ui.dart';
import '../data/models.dart';
import '../data/wealth_store.dart';
import 'goals_page.dart';
import 'save_goal_page.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, required this.store, this.onOpenPlanner, this.onClose});

  final WealthStore store;
  final VoidCallback? onOpenPlanner;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final isSusu = store.activeMode == WealthMode.susu;
        final themeAccent = isSusu ? const Color(0xFF10B981) : GsColors.blue;
        final brandColor = isSusu ? const Color(0xFF047857) : GsColors.blue;

        return Scaffold(
          backgroundColor: GsColors.canvas,
          appBar: AppBar(
            leading: onClose == null ? null : IconButton(
              tooltip: 'Back to app',
              icon: const Icon(Icons.arrow_back),
              onPressed: onClose,
            ),
            title: const Text(
              'Settings & Assumptions',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. Financial Assumptions Card
                const GsSectionTitle('Financial Assumptions'),
                GsGlassCard(
                  accentColor: themeAccent,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Projected Annual Yield Rate',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: GsColors.ink,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: isSusu
                                  ? const Color(0xFFECFDF5)
                                  : const Color(0xFFEFF6FF),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: isSusu
                                    ? const Color(0xFFA7F3D0)
                                    : const Color(0xFFBFDBFE),
                              ),
                            ),
                            child: Text(
                              '${(store.annualReturnRate * 100).toStringAsFixed(1)}%',
                              style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: brandColor),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Yield rate is an illustrative projection assumption based on historical fixed-income returns, not guaranteed earnings.',
                        style: TextStyle(
                            fontSize: 12, color: GsColors.muted, height: 1.3),
                      ),
                      const SizedBox(height: 16),
                      _YieldStepper(
                        rate: store.annualReturnRate,
                        accentColor: themeAccent,
                        textColor: brandColor,
                        onChanged: (newRate) =>
                            store.setAnnualReturnRate(newRate),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                if (store.isModeLocked) ...[
                  const GsSectionTitle('My Goals'),
                  GsWorkstationGroup(children: [
                    GsWorkstationRow(
                      key: const Key('finance_settings_save_goal'),
                      icon: Icons.bookmark_add_outlined,
                      label: 'Set a goal',
                      description: store.hasSavedPlan
                          ? 'Give your current plan a name'
                          : 'Save a plan in Planner first',
                      onTap: store.hasSavedPlan
                          ? () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => SaveGoalPage(
                                  store: store,
                                  onSaved: () {},
                                ),
                              ),
                            )
                          : null,
                    ),
                    GsWorkstationRow(
                      key: const Key('finance_settings_manage_goals'),
                      icon: Icons.track_changes_outlined,
                      label: 'My goals',
                      value: '${store.savedGoals.where((goal) => goal.mode == store.activeMode).length}',
                      description: 'View or remove goals saved this session',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => GoalsPage(
                            store: store,
                            onNavigateToPlanner: () {
                              if (onOpenPlanner != null) {
                                onOpenPlanner!();
                              } else {
                                Navigator.of(context).pop();
                              }
                            },
                          ),
                        ),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 24),
                ],

                // Pension tax reference belongs only to the blue Wealth app.
                if (!isSusu) ...[
                const GsSectionTitle('Regulatory Standards'),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: GsColors.line, width: 1.2),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: CircleAvatar(
                          backgroundColor: GsColors.canvas,
                          child: Icon(Icons.gavel_rounded,
                              color: brandColor, size: 20),
                        ),
                        title: const Text('National Pensions Act (Act 766)',
                            style: TextStyle(
                                fontWeight: FontWeight.w700, fontSize: 14)),
                        subtitle: const Text(
                            'Governs 3-Tier Pension structure and voluntary tax-free relief up to 16.5% basic salary.',
                            style: TextStyle(
                                fontSize: 12, color: GsColors.muted)),
                      ),
                      const Divider(height: 16),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: CircleAvatar(
                          backgroundColor: GsColors.canvas,
                          child: Icon(Icons.receipt_long_rounded,
                              color: brandColor, size: 20),
                        ),
                        title: const Text('Ghana Revenue Authority (GRA) PAYE',
                            style: TextStyle(
                                fontWeight: FontWeight.w700, fontSize: 14)),
                        subtitle: const Text(
                            'Standard progressive tax brackets (0% up to 30%) for resident employees.',
                            style: TextStyle(
                                fontSize: 12, color: GsColors.muted)),
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: GsColors.line),
                        ),
                        child: const Text(
                          'Regulatory information is for educational planning only. Wealth is an independent tool and is not affiliated with or endorsed by a pension scheme provider or tax authority.',
                          style: TextStyle(
                              fontSize: 11,
                              color: GsColors.muted,
                              height: 1.35),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                ],

                // 3. Local Data & Privacy
                const GsSectionTitle('Data & Privacy'),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: GsColors.line, width: 1.2),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Local Device Storage',
                          style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: GsColors.ink)),
                      const SizedBox(height: 4),
                      Text(
                          store.isModeLocked
                              ? 'This app keeps completed plans and goals in memory for this session only. Annual return assumptions can remain on this device. Do not rely on this app as your only record.'
                              : 'Settings are locally retained; current goal records may be lost when the app reloads.',
                          style: TextStyle(
                              fontSize: 12, color: GsColors.muted)),
                      const SizedBox(height: 14),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: GsColors.navActiveRed,
                          side: const BorderSide(color: GsColors.navActiveRed),
                        ),
                        icon: const Icon(Icons.restart_alt_rounded, size: 18),
                        label: const Text('Reset Session Plans & Goals'),
                        onPressed: () {
                          store.resetAll();
                          ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content: Text(
                                      'Saved plans and goals reset for this session.')));
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                const Center(
                  child: Text(
                    'Wealth Planner • Published by Godsway Sackey\nCalculations are illustrative estimates, not guaranteed returns or personalised advice.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 12, color: GsColors.muted, height: 1.5),
                  ),
                ),
                const SizedBox(height: 32),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _YieldStepper extends StatefulWidget {
  const _YieldStepper({
    required this.rate,
    required this.onChanged,
    required this.accentColor,
    required this.textColor,
  });

  final double rate;
  final ValueChanged<double> onChanged;
  final Color accentColor;
  final Color textColor;

  @override
  State<_YieldStepper> createState() => _YieldStepperState();
}

class _YieldStepperState extends State<_YieldStepper> {
  late TextEditingController _ctrl;
  late FocusNode _focusNode;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(
        text: '${(widget.rate * 100).toStringAsFixed(1)}%');
    _focusNode = FocusNode();
    _focusNode.addListener(() {
      if (!_focusNode.hasFocus) {
        _commitText();
      }
    });
  }

  @override
  void didUpdateWidget(covariant _YieldStepper oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_focusNode.hasFocus) {
      _ctrl.text = '${(widget.rate * 100).toStringAsFixed(1)}%';
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _commitText() {
    final clean = _ctrl.text.replaceAll('%', '').trim();
    final parsed = double.tryParse(clean);
    if (parsed != null && !parsed.isNaN) {
      final clamped = (parsed / 100.0).clamp(0.01, 0.50);
      widget.onChanged(clamped);
      _ctrl.text = '${(clamped * 100).toStringAsFixed(1)}%';
    } else {
      _ctrl.text = '${(widget.rate * 100).toStringAsFixed(1)}%';
    }
  }

  void _step(double delta) {
    final currentPercent = (widget.rate * 100);
    final targetPercent = (currentPercent + delta).clamp(1.0, 50.0);
    // Round to 1 decimal place to prevent floating-point drift
    final rounded = (targetPercent * 10).round() / 10.0;
    final newRate = (rounded / 100.0).clamp(0.01, 0.50);
    widget.onChanged(newRate);
    _ctrl.text = '${rounded.toStringAsFixed(1)}%';
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton.filled(
          key: const Key('yield_decrement_button'),
          style: IconButton.styleFrom(
            backgroundColor: widget.accentColor.withValues(alpha: 0.15),
            foregroundColor: widget.textColor,
            minimumSize: const Size(48, 48),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          onPressed: widget.rate > 0.0101 ? () => _step(-0.5) : null,
          icon: const Icon(Icons.remove, size: 22),
          tooltip: 'Decrease by 0.5%',
        ),
        const SizedBox(width: 12),
        SizedBox(
          width: 120,
          child: TextField(
            key: const Key('yield_input_field'),
            controller: _ctrl,
            focusNode: _focusNode,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: widget.textColor,
            ),
            decoration: InputDecoration(
              filled: true,
              fillColor: Colors.white,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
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
          key: const Key('yield_increment_button'),
          style: IconButton.styleFrom(
            backgroundColor: widget.accentColor.withValues(alpha: 0.15),
            foregroundColor: widget.textColor,
            minimumSize: const Size(48, 48),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          onPressed: widget.rate < 0.4999 ? () => _step(0.5) : null,
          icon: const Icon(Icons.add, size: 22),
          tooltip: 'Increase by 0.5%',
        ),
      ],
    );
  }
}
