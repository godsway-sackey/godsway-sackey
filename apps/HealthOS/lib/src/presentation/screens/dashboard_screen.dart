import 'package:flutter/material.dart';
import 'package:health_centre_app/gs_healthos_core.dart';
import '../../config/module_registry.dart';
import '../widgets/section_card.dart';
import '../widgets/page_title.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen(
      {super.key,
      required this.facility,
      required this.openPatients,
      required this.openReferrals,
      required this.openServices});
  final FacilityProfile facility;
  final VoidCallback openPatients;
  final VoidCallback openReferrals;
  final VoidCallback openServices;

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const PageTitle('Today at the Health Centre',
              subtitle:
                  'Direct or team-based care, using one connected patient record.'),
          const SizedBox(height: 14),
          SectionCard(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(facility.name,
                    style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 6),
                const SizedBox(height: 10),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  const Chip(label: Text('Health Centre')),
                  Chip(
                      label: Text(facility.careMode == CareMode.directCare
                          ? 'Direct Care'
                          : 'Team Care')),
                ]),
              ])),
          const SizedBox(height: 18),
          FilledButton.icon(
              onPressed: openPatients,
              icon: const Icon(Icons.person_add_alt_1_outlined),
              label: const Text('Find or register patient')),
          const SizedBox(height: 10),
          OutlinedButton.icon(
              onPressed: openReferrals,
              icon: const Icon(Icons.markunread_mailbox_outlined),
              label: const Text('Incoming CHPS referrals')),
          const SizedBox(height: 20),
          Text('Workspaces', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          ...healthCentreModules.map((module) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: SectionCard(
                    onTap: openServices,
                    child: Row(children: [
                      Icon(module.icon,
                          color: Theme.of(context).colorScheme.primary,
                          size: 28),
                      const SizedBox(width: 14),
                      Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                            Text(module.title,
                                style: Theme.of(context).textTheme.titleMedium),
                            const SizedBox(height: 4),
                            Text(module.summary,
                                style: Theme.of(context).textTheme.bodyMedium),
                          ])),
                      const Icon(Icons.chevron_right),
                    ])),
              )),
          const SizedBox(height: 12),
          const Text(
              'Service cards are navigation starters; unimplemented and unlicensed actions stay disabled.'),
          const SizedBox(height: 20),
        ],
      );
}
