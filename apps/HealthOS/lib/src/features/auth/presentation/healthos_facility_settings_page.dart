import 'package:flutter/material.dart';

import '../../../core/data/health_centre_local_store.dart';
import '../../../core/domain/facility.dart';
import '../../../core/domain/worker.dart';
import '../../../features/child_health/presentation/epi_annual_target_form_screen.dart';
import '../../../features/settings/presentation/facility_lab_settings_screen.dart';
import '../../../features/settings/presentation/facility_fp_pricing_settings_screen.dart';
import '../../../features/stores/presentation/seed_commodities_dialog.dart';
import '../../../shared/widgets/responsive_scaffold.dart';

/// Reuses the existing operational configuration screens and canonical
/// HealthCentreLocalStore; never launches a second portal or staff store.
class HealthOsFacilitySettingsPage extends StatelessWidget {
  const HealthOsFacilitySettingsPage({
    super.key,
    required this.facility,
    required this.administrator,
  });

  final Facility facility;
  final Worker administrator;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    Future<void> open(Widget page) async {
      final active =
          await HealthCentreLocalStore.instance.workers.getActiveWorker();
      final storedFacility =
          await HealthCentreLocalStore.instance.facility.getFacility();
      if (!context.mounted) return;
      if (active == null || active.id != administrator.id ||
          !active.isAdmin || !active.active ||
          storedFacility?.id != facility.id) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Verified facility administrator access required.'),
        ));
        return;
      }
      // Existing stock seeding screen returns a count (int), whereas
      // settings forms can return null. Accept either result type.
      await Navigator.of(context).push<dynamic>(
        MaterialPageRoute<dynamic>(builder: (_) => page),
      );
    }

    Widget item(IconData icon, String title, String subtitle,
        VoidCallback action, Key key) => Card(
          child: ListTile(
            key: key,
            leading: Icon(icon, color: primary),
            title: Text(title),
            subtitle: Text(subtitle),
            trailing: const Icon(Icons.chevron_right),
            onTap: action,
          ),
        );

    return Scaffold(
      appBar: AppBar(title: const Text('Facility Settings')),
      body: SafeArea(
        child: Center(child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 780),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(facility.name,
                style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              const Text('Facility configuration is stored locally. '
                'Changes apply only to this registered clinical facility.'),
              const SizedBox(height: 22),
              item(Icons.flag_outlined,
                'EPI Demographic Annual Targets',
                'Population cohorts and annual immunisation targets.',
                () => open(EpiAnnualTargetFormScreen(
                  targetYear: DateTime.now().year,
                  worker: administrator,
                  facility: facility,
                  onNavigate: (_) => Navigator.of(context).maybePop(),
                )),
                const Key('facility_epi_targets_card')),
              item(Icons.science_outlined,
                'Lab Tests & Point-of-Care Charges',
                'Maintain laboratory test and diagnostic fee schedules.',
                () => open(FacilityLabSettingsScreen(
                  onNavigate: (_) => Navigator.of(context).maybePop(),
                )),
                const Key('facility_lab_charges_card')),
              item(Icons.family_restroom_outlined,
                'FP Tariffs & Retained Revenue %',
                'Configure family planning charges and retained fees.',
                () => open(FacilityFpPricingSettingsScreen(
                  onNavigate: (_) => Navigator.of(context).maybePop(),
                )),
                const Key('facility_fp_tariffs_card')),
              item(Icons.inventory_2_outlined,
                'Seed Standard Essential Commodities',
                'Review groups before adding standard items to local stock.',
                () => open(const SeedCommoditiesScreen()),
                const Key('facility_seed_commodities_card')),
            ],
          ),
        )),
      ),
    );
  }
}
