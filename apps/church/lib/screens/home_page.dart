import 'package:flutter/material.dart';
import 'package:gs_brand/gs_brand.dart';
import 'package:gs_ui/gs_ui.dart';
import '../data/church_demo_store.dart';
import '../widgets/church_logo.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key, required this.store, required this.onTabSelected});
  final ChurchDemoStore store;
  final ValueChanged<int> onTabSelected;

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              ChurchLogoDisplay(logoValue: store.churchLogo, size: 40),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  store.churchName,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          GsPanel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Church overview', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
            const SizedBox(height: 16),
            Wrap(spacing: 20, runSpacing: 18, children: [
              _metric('Members', store.memberCount.toString()),
              _metric('Visitors', store.visitorCount.toString()),
              _metric('At meeting', store.presentCount.toString()),
            ]),
          ])),
          const SizedBox(height: 16),
          const GsSectionTitle('Quick actions'),
          const SizedBox(height: 4),
          GsLargeAction(
            label: store.canAccessModule('people')
                ? 'Members and visitors'
                : 'Members and visitors (Restricted)',
            icon: Icons.people_alt_outlined,
            onPressed: store.canAccessModule('people')
                ? () => onTabSelected(1)
                : null,
          ),
          const SizedBox(height: 12),
          GsLargeAction(
            label: store.canAccessModule('attendance')
                ? 'Take attendance'
                : 'Take attendance (Restricted)',
            icon: Icons.fact_check_outlined,
            onPressed: store.canAccessModule('attendance')
                ? () => onTabSelected(2)
                : null,
          ),
          const SizedBox(height: 12),
          GsLargeAction(
            label: store.canAccessModule('finance')
                ? 'Record income or expense'
                : 'Finance ledger (Restricted)',
            icon: Icons.account_balance_wallet_outlined,
            onPressed: store.canAccessModule('finance')
                ? () => onTabSelected(3)
                : null,
          ),
          const SizedBox(height: 24),
          const GsFooter(),
        ],
      );

  Widget _metric(String label, String value) => SizedBox(
        width: 92,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(value, style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w800)),
          Text(label, style: const TextStyle(fontSize: 16, color: GsColors.muted)),
        ]),
      );
}
