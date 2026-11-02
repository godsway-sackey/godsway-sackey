import 'package:flutter/material.dart';
import 'source_catalog.dart';
import 'maternal_models.dart';
import 'maternal_ui.dart';
import 'rch_records.dart';
import 'fp_ui.dart';
import 'fp_store.dart';

/// A shared, source-labelled RCH reference workspace. The host passes verified
/// facility permissions. This workspace does NOT issue clinical orders or submit
/// reports and must not be mistaken for a clinical-ready EHR module.
class RchWorkspaceScreen extends StatelessWidget {
  const RchWorkspaceScreen({
    super.key,
    required this.authorisedAnc,
    required this.authorisedDelivery,
    this.onSyntheticDraft,
    this.facilityMetadata,
    this.capability,
    this.repository,
    this.currentWorkerId = 'worker-default',
  });

  final bool authorisedAnc;
  final bool authorisedDelivery;

  /// Opt-in evaluation-only callback. Null = no capture/save actions.
  final void Function(RchSyntheticDraft draft)? onSyntheticDraft;
  final FacilityMetadataSnapshot? facilityMetadata;
  final FacilityCapabilitySnapshot? capability;
  final RchRecordRepository? repository;
  final String currentWorkerId;

  @override
  Widget build(BuildContext context) {
    final groups = <(String, String, IconData)>[
      ('ANC first registration', 'ANC Register', Icons.pregnant_woman),
      (
        'ANC preventive treatment',
        'ANC Register',
        Icons.medical_information_outlined
      ),
      ('ANC PMTCT (restricted)', 'ANC Register', Icons.shield_outlined),
      ('ANC follow-up visit', 'ANC Register', Icons.event_note_outlined),
      (
        'FP client register',
        'FP Client Register',
        Icons.family_restroom_outlined
      ),
      (
        'FP daily contact / service',
        'FP Daily Logbook',
        Icons.assignment_outlined
      ),
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('Maternal, Child & Family Planning')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Card(
              child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    'SOURCE-BASED EVALUATION MODULE — Not approved for real patient records. '
                    'The ClinicOS ANC and FP source fields are preserved below. Clinical '
                    'workflows, delivery and newborn safeguards require verified porting and testing.',
                  ))),
          const SizedBox(height: 16),
          Text('Antenatal and Family Planning',
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          for (final item in groups) ...[
            Card(
                child: ListTile(
              leading: Icon(item.$3),
              title: Text(item.$1),
              subtitle: Text(item.$2),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                if (item.$1.startsWith('FP')) {
                  final meta = facilityMetadata ??
                      const FacilityMetadataSnapshot(
                        facilityName: 'Health Facility',
                        subDistrict: 'Subdistrict',
                        district: 'District',
                        region: 'Region',
                        facilityIdentifier: 'fac-01',
                      );
                  Navigator.of(context).push(MaterialPageRoute<void>(
                    builder: (_) => FpWorkspaceScreen(
                      facilityMetadata: meta,
                      currentWorkerId: currentWorkerId,
                      repository: MemoryFpRepository(),
                    ),
                  ));
                  return;
                }
                final section =
                    rchCaptureSections.firstWhere((s) => s.name == item.$1);
                Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => RchSourceFormPage(
                    section: section,
                    onSyntheticDraft: authorisedAnc ? onSyntheticDraft : null,
                  ),
                ));
              },
            )),
            const SizedBox(height: 4),
          ],
          const SizedBox(height: 12),
          Text('Delivery, postnatal & child health',
              style: Theme.of(context).textTheme.titleLarge),
          Card(
              child: ListTile(
            title: const Text('Delivery, Postnatal (PNC) & Form A'),
            subtitle: const Text(
                'Delivery and PNC workflows are available. Tap to open the full maternal workspace.'),
            leading: const Icon(Icons.health_and_safety_outlined),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              final meta = facilityMetadata ??
                  const FacilityMetadataSnapshot(
                    facilityName: 'Health Facility',
                    subDistrict: 'Subdistrict',
                    district: 'District',
                    region: 'Region',
                    facilityIdentifier: 'fac-01',
                  );
              final cap = capability ??
                  FacilityCapabilitySnapshot(
                    effectiveDate:
                        DateTime.now().toIso8601String().substring(0, 10),
                    sourceFacilityConfigurationId: 'config-default',
                    conductDelivery: true,
                    emoncService: 'basic',
                  );
              final repo = repository ?? MemoryRchRecordRepository();
              Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => MaternalWorkspace(
                  facilityMetadata: meta,
                  capability: cap,
                  currentWorkerId: currentWorkerId,
                  repository: repo,
                ),
              ));
            },
          )),
          const Card(
              child: ListTile(
            title: Text('Child health, CWC & EPI'),
            subtitle: Text(
                'Port and reuse the tested CHPS child-health module, vaccine eligibility and dose history. No duplicate model here.'),
            leading: Icon(Icons.child_care_outlined),
          )),
          const SizedBox(height: 12),
          Text('Source reports — review only',
              style: Theme.of(context).textTheme.titleLarge),
          for (final artifact
              in rchSourceArtifacts.where((a) => a.kind.contains('REPORT')))
            Card(
                child: ListTile(
              title: Text(artifact.title),
              subtitle: const Text(
                  'Source-defined fields, NOT entered as a clinical encounter'),
              trailing: const Icon(Icons.visibility_outlined),
              onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => RchReportSourcePage(artifact: artifact),
              )),
            )),
        ],
      ),
    );
  }
}

class RchSyntheticDraft {
  RchSyntheticDraft(
      {required this.formId, required this.section, required this.values})
      : createdAt = DateTime.now().toUtc();
  final String formId;
  final String section;
  final Map<String, Object?> values;
  final DateTime createdAt;
}

class RchSourceFormPage extends StatefulWidget {
  const RchSourceFormPage(
      {super.key, required this.section, this.onSyntheticDraft});
  final RchCaptureSection section;
  final void Function(RchSyntheticDraft draft)? onSyntheticDraft;
  @override
  State<RchSourceFormPage> createState() => _RchSourceFormPageState();
}

class _RchSourceFormPageState extends State<RchSourceFormPage> {
  late final Future<Map<String, dynamic>> _future =
      const RchSourceCatalog().load(widget.section.file);
  final Map<String, String> _values = {};
  final _formKey = GlobalKey<FormState>();

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(widget.section.name)),
        body: FutureBuilder<Map<String, dynamic>>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.hasError)
              return Center(
                  child: Text('Cannot read source form: ${snapshot.error}'));
            if (!snapshot.hasData)
              return const Center(child: CircularProgressIndicator());
            final data = snapshot.data!;
            final fields = extractRchFields(data[widget.section.jsonKey]);
            final containsUnsupported =
                fields.any((f) => f.type == 'array' || f.type == 'multi-enum');
            final canDraft =
                widget.onSyntheticDraft != null && !containsUnsupported;
            return Form(
                key: _formKey,
                child: ListView(padding: const EdgeInsets.all(16), children: [
                  Text('${data['title'] ?? widget.section.file}',
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 10),
                  Text(
                      '${fields.length} source fields · ${widget.section.jsonKey}',
                      style: Theme.of(context).textTheme.bodySmall),
                  const SizedBox(height: 10),
                  if (!canDraft)
                    const Card(
                        child: Padding(
                            padding: EdgeInsets.all(12),
                            child: Text(
                              'Read-only until facility authorisation, a secure validated repository, and structured repeatable-field editors are connected. '
                              'Do not enter identifiable patient information here.',
                            ))),
                  for (final field in fields)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: _SourceInput(
                        field: field,
                        enabled: canDraft,
                        value: _values[field.path],
                        onChanged: (value) => _values[field.path] = value,
                      ),
                    ),
                  if (canDraft)
                    FilledButton.icon(
                      onPressed: () {
                        if (!_formKey.currentState!.validate()) return;
                        widget.onSyntheticDraft!(RchSyntheticDraft(
                          formId: '${data['formId']}',
                          section: widget.section.jsonKey,
                          values: Map.unmodifiable(_values),
                        ));
                        if (mounted)
                          ScaffoldMessenger.of(context)
                              .showSnackBar(const SnackBar(
                            content: Text(
                                'Synthetic evaluation draft handed to host; no cloud submission.'),
                          ));
                      },
                      icon: const Icon(Icons.save_outlined),
                      label: const Text('Save synthetic evaluation draft'),
                    ),
                ]));
          },
        ),
      );
}

class _SourceInput extends StatelessWidget {
  const _SourceInput(
      {required this.field,
      required this.enabled,
      required this.value,
      required this.onChanged});
  final RchField field;
  final bool enabled;
  final String? value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final choices = field.choices;
    // Null is never silently converted to "No" for clinical or FP fields.
    if (field.type == 'boolean' || choices.isNotEmpty) {
      final valid = field.type == 'boolean' ? const ['Yes', 'No'] : choices;
      return DropdownButtonFormField<String>(
        initialValue: value == null || value!.isEmpty ? null : value,
        isExpanded: true,
        decoration: InputDecoration(
            labelText: field.label,
            helperText: field.path,
            border: const OutlineInputBorder()),
        items: [
          const DropdownMenuItem<String>(
              value: '', child: Text('Not recorded')),
          for (final item in valid)
            DropdownMenuItem(value: item, child: Text(item)),
        ],
        onChanged: enabled ? (v) => onChanged(v ?? '') : null,
        validator: field.required
            ? (v) => (v == null || v.isEmpty) ? 'Required by source' : null
            : null,
      );
    }
    if (field.type == 'array' || field.type == 'multi-enum') {
      return InputDecorator(
        decoration: InputDecoration(
            labelText: field.label,
            border: const OutlineInputBorder(),
            helperText: field.path),
        child: const Text(
            'Repeatable/multi-select source field: structured editor required before capture.'),
      );
    }
    return TextFormField(
      enabled: enabled,
      initialValue: value,
      maxLines: field.type == 'textarea' ? 3 : 1,
      keyboardType: field.type == 'integer' || field.type == 'number'
          ? const TextInputType.numberWithOptions(decimal: true)
          : field.type == 'date'
              ? TextInputType.datetime
              : TextInputType.text,
      decoration: InputDecoration(
        labelText: field.label,
        helperText: field.path,
        border: const OutlineInputBorder(),
      ),
      onChanged: onChanged,
      validator: (v) {
        if (field.required && (v == null || v.trim().isEmpty))
          return 'Required by source';
        if (v != null &&
            v.isNotEmpty &&
            field.type == 'integer' &&
            int.tryParse(v) == null) {
          return 'Enter a whole number';
        }
        if (v != null &&
            v.isNotEmpty &&
            field.type == 'number' &&
            num.tryParse(v) == null) {
          return 'Enter a number';
        }
        return null;
      },
    );
  }
}

class RchReportSourcePage extends StatelessWidget {
  const RchReportSourcePage({super.key, required this.artifact});
  final RchSourceArtifact artifact;
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(artifact.title)),
        body: FutureBuilder<Map<String, dynamic>>(
          future: const RchSourceCatalog().load(artifact.file),
          builder: (context, snap) {
            if (snap.hasError)
              return Center(
                  child: Text('Cannot load report schema: ${snap.error}'));
            if (!snap.hasData)
              return const Center(child: CircularProgressIndicator());
            final data = snap.data!;
            return ListView(padding: const EdgeInsets.all(16), children: [
              const Card(
                  child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text(
                        'SOURCE SCHEMA REFERENCE ONLY. This is a monthly return and must be derived '
                        'from validated service events and stock transactions, not manually fabricated.',
                      ))),
              Text('${data['formId']}',
                  style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 12),
              for (final entry in data.entries.where((e) => !{
                    'schemaVersion',
                    'formId',
                    'title',
                    'artifactClass',
                    'serviceGroup',
                    'frequency'
                  }.contains(e.key)))
                Card(
                    child: ExpansionTile(title: Text(entry.key), children: [
                  Padding(
                      padding: const EdgeInsets.all(12),
                      child: SelectableText(_preview(entry.value))),
                ])),
            ]);
          },
        ),
      );
  String _preview(dynamic data) {
    if (data is List)
      return data.map((e) {
        if (e is Map)
          return '${e['label'] ?? e['title'] ?? e['id'] ?? e['key'] ?? 'field'}';
        return '$e';
      }).join('\n');
    if (data is Map) return data.keys.join(' · ');
    return '$data';
  }
}
