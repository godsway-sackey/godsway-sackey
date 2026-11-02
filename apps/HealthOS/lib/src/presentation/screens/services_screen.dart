import 'package:flutter/material.dart';
import 'package:health_centre_app/gs_healthos_rch.dart';
import 'package:health_centre_app/gs_healthos_hts.dart';
import 'package:health_centre_app/gs_healthos_core.dart';
import '../../config/module_registry.dart';
import '../widgets/page_title.dart';
import '../widgets/section_card.dart';

class ServicesScreen extends StatelessWidget {
  const ServicesScreen({super.key, required this.facility, this.openReferrals});
  final FacilityProfile facility;
  final VoidCallback? openReferrals;

  @override
  Widget build(BuildContext context) =>
      ListView(padding: const EdgeInsets.all(16), children: [
        const PageTitle('Services',
            subtitle: 'Health Centre capabilities and planned modules'),
        const SizedBox(height: 14),
        if (openReferrals != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: SectionCard(
              onTap: openReferrals,
              child: Row(children: [
                Icon(Icons.swap_horiz_outlined,
                    size: 28, color: Theme.of(context).colorScheme.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Referrals',
                          style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 4),
                      Text('Incoming CHPS referrals & cross-facility coordination',
                          style: Theme.of(context).textTheme.bodyMedium),
                      const SizedBox(height: 5),
                      Text('Active clinical coordination service',
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Theme.of(context).colorScheme.primary)),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right),
              ]),
            ),
          ),
        ...healthCentreModules.map((module) {
          final configured = module.capability != null &&
              facility.hasService(module.capability!);
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: SectionCard(
                onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                    builder: (_) => module.key == 'maternal_child'
                        ? RchWorkspaceScreen(
                            authorisedAnc:
                                facility.hasService(ServiceCapability.anc),
                            authorisedDelivery:
                                facility.canRecordFacilityDelivery,
                          )
                        : module.key == 'hts'
                            ? HtsWorkspaceScreen(
                                facilityId: facility.id,
                                facilityName: facility.name,
                                isHealthCentre: true,
                                canInitiateArt: facility.canInitiateArt,
                                onBack: () => Navigator.of(context).pop(),
                              )
                            : module.key == 'family_planning'
                                ? FpWorkspaceScreen(
                                    facilityMetadata: FacilityMetadataSnapshot(
                                      facilityName: facility.name,
                                      subDistrict: 'Subdistrict',
                                      district: 'District',
                                      region: 'Region',
                                      facilityIdentifier: facility.id,
                                      facilityType: 'HEALTH_CENTRE',
                                    ),
                                    currentWorkerId: 'hc-provider-01',
                                    repository: FpEvaluationPrefsRepository(),
                                    onBack: () => Navigator.of(context).pop(),
                                  )
                                : StarterModulePage(
                                    module: module, configured: configured))),
                child: Row(children: [
                  Icon(module.icon,
                      size: 28, color: Theme.of(context).colorScheme.primary),
                  const SizedBox(width: 12),
                  Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        Text(module.title,
                            style: Theme.of(context).textTheme.titleMedium),
                        const SizedBox(height: 4),
                        Text(module.summary,
                            style: Theme.of(context).textTheme.bodyMedium),
                        const SizedBox(height: 5),
                        Text(
                            configured
                                ? 'Configured for demo — UI port pending'
                                : 'Not authorised / not configured',
                            style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Theme.of(context).colorScheme.primary)),
                      ])),
                  const Icon(Icons.chevron_right),
                ])),
          );
        }),
      ]);
}

class StarterModulePage extends StatelessWidget {
  const StarterModulePage(
      {super.key, required this.module, required this.configured});
  final HealthCentreModule module;
  final bool configured;
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(module.title)),
        body: ListView(padding: const EdgeInsets.all(18), children: [
          Icon(module.icon,
              size: 52, color: Theme.of(context).colorScheme.primary),
          const SizedBox(height: 16),
          Text(module.title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 14),
          Text(module.summary, textAlign: TextAlign.center),
          const SizedBox(height: 18),
          const Card(
              child: Padding(
                  padding: EdgeInsets.all(18),
                  child: Text(
                      'Not yet implemented. Port the verified ClinicOS workflow and connect the shared domain repository before clinical use.'))),
          if (!configured)
            const Text(
                'This facility has not been authorised/configured for the selected service.'),
        ]),
      );
}
