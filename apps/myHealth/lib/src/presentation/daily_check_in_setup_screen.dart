import 'package:flutter/material.dart';

import '../models/monitoring_catalogue_v1.dart';
import '../models/tracking_definition.dart';
import '../services/myhealth_service.dart';
import '../theme/gs_brand.dart';

/// Patient-controlled selection for the items that may appear in a check-in.
/// Selecting an item makes it available; it never creates a reading.
class DailyCheckInSetupScreen extends StatefulWidget {
  final MyHealthService service;

  const DailyCheckInSetupScreen({super.key, required this.service});

  @override
  State<DailyCheckInSetupScreen> createState() =>
      _DailyCheckInSetupScreenState();
}

class _DailyCheckInSetupScreenState extends State<DailyCheckInSetupScreen> {
  late Set<String> _selectedIds;

  @override
  void initState() {
    super.initState();
    _selectedIds = {...widget.service.getPreferences().trackedMeasurementIds};
  }

  void _save() {
    widget.service.updatePreferences(trackedMeasurementIds: _selectedIds);
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final brand = context.gsBrand;
    final byCategory = <String, List<TrackingDefinition>>{};
    for (final item in trackingCatalogue) {
      (byCategory[item.category] ??= []).add(item);
    }

    return Scaffold(
      backgroundColor: brand.background,
      appBar: AppBar(
        title: const Text('Set up daily check-in'),
        actions: [TextButton(onPressed: _save, child: const Text('Save'))],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          Text(
            'Choose what is useful to you',
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            'Selected items appear in a future check-in. Selecting them does not create readings, set a target, or share any data.',
            style: TextStyle(color: brand.muted, height: 1.4),
          ),
          const SizedBox(height: 16),
          Card(
            shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
            color: brand.accentGlow,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                '${monitoringModulesV1.length} monitoring areas are catalogued (v$monitoringCatalogueVersion). The capture options below are the areas currently available without clinical interpretation; other areas remain unavailable until their eligibility, consent and reviewed safety rules are implemented.',
                style: TextStyle(fontSize: 12, color: brand.text, height: 1.35),
              ),
            ),
          ),
          const SizedBox(height: 16),
          for (final category in byCategory.entries) ...[
            Text(
              category.key,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            Card(
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.zero,
              ),
              child: Column(
                children: category.value
                    .map(
                      (item) => CheckboxListTile(
                        value: _selectedIds.contains(item.id),
                        title: Text(
                          item.name,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(item.description),
                        controlAffinity: ListTileControlAffinity.trailing,
                        onChanged: (selected) => setState(() {
                          if (selected == true) {
                            _selectedIds.add(item.id);
                          } else {
                            _selectedIds.remove(item.id);
                          }
                        }),
                      ),
                    )
                    .toList(),
              ),
            ),
            const SizedBox(height: 16),
          ],
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.zero,
              ),
            ),
            onPressed: _save,
            child: Text(
              _selectedIds.isEmpty
                  ? 'Save with no items'
                  : 'Save ${_selectedIds.length} selected item${_selectedIds.length == 1 ? '' : 's'}',
            ),
          ),
        ),
      ),
    );
  }
}
