import 'package:flutter/material.dart';
import 'package:gs_ui/gs_ui.dart';

import '../data/church_demo_store.dart';
import '../widgets/church_logo.dart';

/// A task-first church home with the same grouped layout language as EMR.
/// Permission checks are still owned by ChurchDemoStore.
class HomePage extends StatelessWidget {
  const HomePage({
    super.key,
    required this.store,
    required this.onTabSelected,
  });

  final ChurchDemoStore store;
  final ValueChanged<int> onTabSelected;

  @override
  Widget build(BuildContext context) {
    final peopleAllowed = store.canAccessModule('people');
    final attendanceAllowed = store.canAccessModule('attendance');
    final financeAllowed = store.canAccessModule('finance');

    return ListView(
      key: const Key('church_grouped_home'),
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 28),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 740),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 0, 8, 18),
                  child: Row(
                    children: [
                      ChurchLogoDisplay(
                        logoValue: store.churchLogo,
                        size: 42,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          store.churchName,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                    ],
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8),
                  child: Text(
                    'Church overview',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(height: 12),
                GsWorkstationGroup(
                  children: [
                    GsWorkstationRow(
                      icon: Icons.people_alt_outlined,
                      label: 'Members',
                      value: store.memberCount.toString(),
                      onTap: peopleAllowed ? () => onTabSelected(1) : null,
                      description: peopleAllowed ? null : 'Restricted',
                    ),
                    GsWorkstationRow(
                      icon: Icons.person_outline_rounded,
                      label: 'Visitors',
                      value: store.visitorCount.toString(),
                      onTap: peopleAllowed ? () => onTabSelected(1) : null,
                      description: peopleAllowed ? null : 'Restricted',
                    ),
                    GsWorkstationRow(
                      icon: Icons.fact_check_outlined,
                      label: 'At meeting',
                      value: store.presentCount.toString(),
                      onTap: attendanceAllowed ? () => onTabSelected(2) : null,
                      description: attendanceAllowed ? null : 'Restricted',
                    ),
                  ],
                ),
                const SizedBox(height: 26),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8),
                  child: Text(
                    'Quick actions',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(height: 12),
                GsWorkstationShortcuts(
                  actions: [
                    GsWorkstationAction(
                      key: const Key('church_quick_people'),
                      label: peopleAllowed ? 'Members and visitors' : 'People (Restricted)',
                      icon: Icons.people_alt_outlined,
                      onTap: peopleAllowed ? () => onTabSelected(1) : null,
                    ),
                    GsWorkstationAction(
                      key: const Key('church_quick_attendance'),
                      label: attendanceAllowed ? 'Take attendance' : 'Attendance (Restricted)',
                      icon: Icons.fact_check_outlined,
                      onTap: attendanceAllowed ? () => onTabSelected(2) : null,
                    ),
                    GsWorkstationAction(
                      key: const Key('church_quick_finance'),
                      label: financeAllowed ? 'Record income or expense' : 'Finance (Restricted)',
                      icon: Icons.account_balance_wallet_outlined,
                      onTap: financeAllowed ? () => onTabSelected(3) : null,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 22),
        const GsFooter(),
      ],
    );
  }
}
