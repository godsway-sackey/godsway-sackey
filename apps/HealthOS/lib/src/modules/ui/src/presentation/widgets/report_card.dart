import 'package:flutter/material.dart';
import 'package:health_centre_app/gs_reporting_engine.dart';

import '../../theme/healthos_legacy_theme.dart';

/// Shared Reports Home card. Apps supply availability from their local source
/// event/store capabilities; this component never claims a report is ready.
class HealthOSReportCard extends StatelessWidget {
  const HealthOSReportCard({
    super.key,
    required this.definition,
    required this.availabilityLabel,
    required this.onOpen,
  });

  final ReportDefinition definition;
  final String availabilityLabel;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final brand = context.healthOSBrand;
    return Semantics(
      button: onOpen != null,
      label: '${definition.title}: $availabilityLabel',
      child: Card(
        elevation: 0,
        color: brand.cardSolid,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(brand.cardRadius),
          side: BorderSide(color: brand.border),
        ),
        child: InkWell(
          onTap: onOpen,
          borderRadius: BorderRadius.circular(brand.cardRadius),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.description_outlined, color: brand.accent),
                const SizedBox(height: 8),
                Text(
                  definition.title,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  definition.description,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const Spacer(),
                Text(
                  '${definition.formCode} · $availabilityLabel',
                  style: TextStyle(fontSize: 12, color: brand.muted),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
