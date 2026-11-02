import 'package:flutter/material.dart';
import 'package:gs_brand/gs_brand.dart';
import 'package:gs_ui/gs_ui.dart';
import '../data/models.dart';
import '../data/wealth_store.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, required this.store});

  final WealthStore store;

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
            title: const Text('Settings & Assumptions', style: TextStyle(fontWeight: FontWeight.w800)),
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Assumptions Card
                const GsSectionTitle('Financial Assumptions'),
                GsGlassCard(
                  accentColor: themeAccent,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Projected Annual Yield Rate', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: GsColors.ink)),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: isSusu ? const Color(0xFFECFDF5) : const Color(0xFFEFF6FF),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: isSusu ? const Color(0xFFA7F3D0) : const Color(0xFFBFDBFE),
                              ),
                            ),
                            child: Text(
                              '${(store.annualReturnRate * 100).toStringAsFixed(1)}%',
                              style: TextStyle(fontWeight: FontWeight.w800, color: brandColor),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Historical average yield of licensed Tier 3 provident funds and fixed-income mutual funds in Ghana.',
                        style: TextStyle(fontSize: 12, color: GsColors.muted, height: 1.3),
                      ),
                      Slider(
                        value: store.annualReturnRate,
                        min: 0.05,
                        max: 0.25,
                        divisions: 20,
                        activeColor: themeAccent,
                        onChanged: (v) => store.setAnnualReturnRate(v),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Scheme Enrollment Section (Controls Dynamic Screen 4 MoMo Card)
                const GsSectionTitle('Enrolled Trustee / Scheme Provider'),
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
                      const Text(
                        'Select which approved company or scheme enrolled you. This activates your direct MoMo USSD deposit code.',
                        style: TextStyle(fontSize: 13, color: GsColors.muted, height: 1.35),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        isExpanded: true,
                        initialValue: store.enrolledCompany ?? 'None',
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: GsColors.canvas,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        items: const [
                          DropdownMenuItem(value: 'None', child: Text('None (Pending Enrollment / Referral)')),
                          DropdownMenuItem(value: 'Enterprise Trustees', child: Text('Enterprise Trustees')),
                          DropdownMenuItem(value: 'Axis Pension Trust', child: Text('Axis Pension Trust')),
                          DropdownMenuItem(value: 'Petra Trust', child: Text('Petra Trust')),
                          DropdownMenuItem(value: 'Stanbic IBTC Trustees', child: Text('Stanbic IBTC Trustees')),
                          DropdownMenuItem(value: 'Metropolitan Pensions', child: Text('Metropolitan Pensions')),
                          DropdownMenuItem(value: 'Databank Pension Services', child: Text('Databank Pension Services')),
                          DropdownMenuItem(value: 'SmartSusu Wealth Scheme', child: Text('SmartSusu Wealth Scheme')),
                        ],
                        onChanged: (val) {
                          store.setEnrolledCompany(val);
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Legal & Tax Standards
                const GsSectionTitle('Regulatory Standards'),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: GsColors.line, width: 1.2),
                  ),
                  child: Column(
                    children: [
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: CircleAvatar(
                          backgroundColor: GsColors.canvas,
                          child: Icon(Icons.gavel_rounded, color: brandColor, size: 20),
                        ),
                        title: const Text('National Pensions Act (Act 766)', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                        subtitle: const Text('Governs 3-Tier Pension structure and voluntary tax-free relief up to 16.5% basic salary.', style: TextStyle(fontSize: 12, color: GsColors.muted)),
                      ),
                      const Divider(height: 16),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: CircleAvatar(
                          backgroundColor: GsColors.canvas,
                          child: Icon(Icons.receipt_long_rounded, color: brandColor, size: 20),
                        ),
                        title: const Text('Ghana Revenue Authority (GRA) PAYE', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                        subtitle: const Text('Standard progressive tax brackets (0% up to 30%) for resident employees.', style: TextStyle(fontSize: 12, color: GsColors.muted)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Data Reset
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
                      const Text('Local Device Storage', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: GsColors.ink)),
                      const SizedBox(height: 4),
                      const Text('All inputs, calculations, and saved targets remain private on this device.', style: TextStyle(fontSize: 12, color: GsColors.muted)),
                      const SizedBox(height: 14),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: GsColors.navActiveRed,
                          side: const BorderSide(color: GsColors.navActiveRed),
                        ),
                        icon: const Icon(Icons.restart_alt_rounded, size: 18),
                        label: const Text('Reset All Goals & Defaults'),
                        onPressed: () {
                          store.resetAll();
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('All targets and parameters reset to defaults.')));
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                const Center(
                  child: Text(
                    'Wealth Planner • Published by Godsway Sackey\nCalculations are educational estimates based on official regulations.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: GsColors.muted, height: 1.5),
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
