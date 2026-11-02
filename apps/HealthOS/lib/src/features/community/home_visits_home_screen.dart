import 'package:flutter/material.dart';
import '../../shared/widgets/responsive_scaffold.dart';

/// A separate free Home Visits entry point. Does NOT reuse the paid
/// Health Promotion workflow or pretend outreach forms are already ported.
class HomeVisitsHomeScreen extends StatelessWidget {
  const HomeVisitsHomeScreen({super.key, required this.onNavigate});
  final ValueChanged<HealthCentreWorkspace> onNavigate;

  @override
  Widget build(BuildContext context) => ResponsiveScaffold(
    title: 'Community Health — Home Visits',
    activeWorkspace: HealthCentreWorkspace.homeVisits,
    onWorkspaceSelected: onNavigate,
    showBack: true,
    onBack: () => onNavigate(HealthCentreWorkspace.services),
    body: ListView(padding: const EdgeInsets.all(24), children: [
      const Icon(Icons.home_outlined, size: 56),
      const SizedBox(height: 12),
      Text('Home Visits', style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: 12),
      const Text('This free Community service is distinct from paid Health Promotion.'),
      const SizedBox(height: 16),
      const Text('The home-visit plan, household follow-up and visit-report workflow has not been fully ported to the Flutter EMR. No clinical entries can be recorded here yet.'),
      const SizedBox(height: 12),
      const Text('Until the actual offline forms, storage and report linkage are verified, this screen remains an informational placeholder.'),
      const SizedBox(height: 24),
      Align(alignment: Alignment.centerLeft, child: OutlinedButton(
        onPressed: () => onNavigate(HealthCentreWorkspace.services),
        child: const Text('Back to Services'),
      )),
    ]),
  );
}
