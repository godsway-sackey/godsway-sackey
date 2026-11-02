import 'package:flutter/material.dart';
import '../../../shared/widgets/responsive_scaffold.dart';

/// Safe preview: no clinical data, local repositories, generation or submission.
class PaidServicePreviewScreen extends StatelessWidget {
  const PaidServicePreviewScreen({
    super.key, required this.title, required this.moduleId,
    required this.onNavigate,
  });
  final String title;
  final String moduleId;
  final ValueChanged<HealthCentreWorkspace> onNavigate;

  List<String> get blankFields => switch (moduleId) {
    'nhis_billing' => const [
      'Facility', 'Member identification', 'Attendance date',
      'Patient reference', 'Diagnosis / service', 'Claim items', 'Amount',
    ],
    'standard_registers' => const [
      'Facility', 'Register', 'Reporting period', 'Entry date',
      'Patient reference', 'Service details',
    ],
    'standard_reports' => const [
      'Facility', 'Report name', 'Month / week',
      'Indicator', 'Male', 'Female', 'Total',
    ],
    _ => const [],
  };

  @override
  Widget build(BuildContext context) => ResponsiveScaffold(
    title: title,
    activeWorkspace: HealthCentreWorkspace.services,
    onWorkspaceSelected: onNavigate,
    showBack: true,
    onBack: () => onNavigate(HealthCentreWorkspace.services),
    body: ListView(padding: const EdgeInsets.all(24), children: [
      Text(title, style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: 12),
      const Text('Optional service — activation required. The facility owner can request access through the HealthOS facility portal.'),
      const SizedBox(height: 16),
      if (blankFields.isNotEmpty) ...[
        const Text('Blank form preview — sample headings only. No patient information or records are loaded.'),
        const SizedBox(height: 12),
        ...blankFields.map((label) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: InputDecorator(
            decoration: InputDecoration(
              labelText: label,
              border: const OutlineInputBorder(),
            ),
            child: const Text(' '),
          ),
        )),
        const SizedBox(height: 8),
        const Text('This is an illustrative preview, not an official statutory form. No data entry, report generation or claim submission is available.'),
      ],
      if (blankFields.isEmpty)
        const Text('Contact the HealthOS platform owner through your facility portal to request this module.'),
      const SizedBox(height: 18),
      Align(alignment: Alignment.centerLeft, child: FilledButton.icon(
        onPressed: () => onNavigate(HealthCentreWorkspace.services),
        icon: const Icon(Icons.arrow_back),
        label: const Text('Back to free services'),
      )),
    ]),
  );
}
