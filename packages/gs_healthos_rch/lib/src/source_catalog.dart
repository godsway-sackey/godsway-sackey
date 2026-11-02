import 'dart:convert';
import 'package:flutter/services.dart';

import 'package:crypto/crypto.dart';

/// Reference assets retain every key of the supplied ClinicOS/GHS artifact.
/// A monthly report definition is NOT a clinical data-entry form.
class RchSourceArtifact {
  const RchSourceArtifact(this.file, this.title, this.kind, {this.bundlePath});
  final String file;
  final String title;
  final String kind;
  final String? bundlePath;
}

const rchSourceArtifacts = <RchSourceArtifact>[
  RchSourceArtifact('anc_register.form.json', 'ANC Register', 'REGISTER'),
  RchSourceArtifact('monthly_midwives_returns.form.json', 'Form A — Monthly Midwives Returns', 'MONTHLY REPORT'),
  RchSourceArtifact('monthly_midwives_returns.template.json', 'Form A — Monthly Draft Template', 'MONTHLY REPORT TEMPLATE'),
  RchSourceArtifact('fp_client_register.form.json', 'FP Client Register', 'REGISTER'),
  RchSourceArtifact('fp_daily_logbook.form.json', 'FP Daily Logbook', 'LOGBOOK'),
  RchSourceArtifact('fp_form_b_monthly_returns.form.json', 'FP Form B — Monthly Returns', 'MONTHLY REPORT'),
  RchSourceArtifact('fp_form_b2_monthly_services_statistics.form.json', 'FP Form B2 — Services Statistics', 'MONTHLY REPORT'),
  RchSourceArtifact('fp_key_terms_reference.json', 'GHS FP Definitions', 'REFERENCE'),

  // Maternal Health Assets (preserving ANC v1.1 unchanged, derived Delivery/PNC, and Form A coverage)
  RchSourceArtifact(
    'ghs_anc_registration_visit1.schema.json',
    'GHS ANC Registration & Visit 1 Schema (Preserved v1.1)',
    'SCHEMA',
    bundlePath: 'packages/healthos_rch/assets/maternal_health/Register/ANC_Register/ghs_anc_registration_visit1.schema.json',
  ),
  RchSourceArtifact(
    'ghs_anc_subsequent_visit.schema.json',
    'GHS ANC Subsequent Visit Schema (Preserved v1.1)',
    'SCHEMA',
    bundlePath: 'packages/healthos_rch/assets/maternal_health/Register/ANC_Register/ghs_anc_subsequent_visit.schema.json',
  ),
  RchSourceArtifact(
    'ghs_delivery_event.schema.json',
    'GHS Delivery Event Schema (Derived)',
    'SCHEMA',
    bundlePath: 'packages/healthos_rch/assets/maternal_health/Register/Delivery_Register/ghs_delivery_event.schema.json',
  ),
  RchSourceArtifact(
    'ghs_pnc_visit.schema.json',
    'GHS PNC Visit Schema (Derived)',
    'SCHEMA',
    bundlePath: 'packages/healthos_rch/assets/maternal_health/Register/PNC_Register/ghs_pnc_visit.schema.json',
  ),
  RchSourceArtifact(
    'ghs_newborn_followup_event.schema.json',
    'GHS Newborn Follow-up Schema',
    'SCHEMA',
    bundlePath: 'packages/healthos_rch/assets/maternal_health/Supporting_Events/ghs_newborn_followup_event.schema.json',
  ),
  RchSourceArtifact(
    'ghs_maternal_outcome_event.schema.json',
    'GHS Maternal Outcome Schema',
    'SCHEMA',
    bundlePath: 'packages/healthos_rch/assets/maternal_health/Supporting_Events/ghs_maternal_outcome_event.schema.json',
  ),
  RchSourceArtifact(
    'ghs_maternal_referral_projection.schema.json',
    'GHS Maternal Referral Projection Schema',
    'SCHEMA',
    bundlePath: 'packages/healthos_rch/assets/maternal_health/Supporting_Events/ghs_maternal_referral_projection.schema.json',
  ),
  RchSourceArtifact(
    'ghs_pregnancy_loss_care_event.schema.json',
    'GHS Pregnancy Loss Care Event Schema',
    'SCHEMA',
    bundlePath: 'packages/healthos_rch/assets/maternal_health/Supporting_Events/ghs_pregnancy_loss_care_event.schema.json',
  ),
  RchSourceArtifact(
    'ghs_midwives_form_a_report_snapshot.schema.json',
    'GHS Midwives Form A Report Snapshot Schema',
    'SCHEMA',
    bundlePath: 'packages/healthos_rch/assets/maternal_health/ghs_summary_form/midwifery_report_form_a/ghs_midwives_form_a_report_snapshot.schema.json',
  ),
  RchSourceArtifact(
    'form_a_source_coverage_manifest.json',
    'Form A Source Coverage Manifest (183 Indicators)',
    'MANIFEST',
    bundlePath: 'packages/healthos_rch/assets/maternal_health/ghs_summary_form/midwifery_report_form_a/form_a_source_coverage_manifest.json',
  ),
  RchSourceArtifact(
    'facility_metadata_capability_binding.json',
    'Facility Metadata & Capability Binding',
    'BINDING',
    bundlePath: 'packages/healthos_rch/assets/maternal_health/shared/facility_metadata_capability_binding.json',
  ),
];

class RchSourceCatalog {
  const RchSourceCatalog();

  Future<Map<String, dynamic>> load(String file) async {
    final artifact = rchSourceArtifacts.firstWhere(
      (a) => a.file == file,
      orElse: () => throw ArgumentError.value(file, 'file', 'Unknown RCH artifact'),
    );
    final path = artifact.bundlePath ?? 'packages/healthos_rch/assets/forms/$file';
    final source = await rootBundle.loadString(path);
    return (jsonDecode(source) as Map).cast<String, dynamic>();
  }

  Future<String> loadString(String file) async {
    final artifact = rchSourceArtifacts.firstWhere(
      (a) => a.file == file,
      orElse: () => throw ArgumentError.value(file, 'file', 'Unknown RCH artifact'),
    );
    final path = artifact.bundlePath ?? 'packages/healthos_rch/assets/forms/$file';
    return rootBundle.loadString(path);
  }

  Future<ByteData> loadBytes(String file) async {
    final artifact = rchSourceArtifacts.firstWhere(
      (a) => a.file == file,
      orElse: () => throw ArgumentError.value(file, 'file', 'Unknown RCH artifact'),
    );
    final path = artifact.bundlePath ?? 'packages/healthos_rch/assets/forms/$file';
    return rootBundle.load(path);
  }

  Future<Map<String, String>> verifyAncPreservedHashes() async {
    final hashJsonStr = await rootBundle.loadString(
      'packages/healthos_rch/assets/maternal_health/ANC_PRESERVED_SHA256.json',
    );
    final expectedMap = (jsonDecode(hashJsonStr) as Map).cast<String, String>();
    final results = <String, String>{};

    for (final entry in expectedMap.entries) {
      final file = entry.key;
      final expectedSha = entry.value;
      final assetPath = 'packages/healthos_rch/assets/maternal_health/Register/ANC_Register/$file';
      final byteData = await rootBundle.load(assetPath);
      final bytes = byteData.buffer.asUint8List(byteData.offsetInBytes, byteData.lengthInBytes);
      final actualSha = sha256.convert(bytes).toString();
      if (actualSha != expectedSha) {
        throw StateError(
          'ANC Preserved Hash Mismatch for $file: expected $expectedSha, got $actualSha',
        );
      }
      results[file] = actualSha;
    }
    return results;
  }

  Future<void> validateCatalog() async {
    for (final artifact in rchSourceArtifacts) {
      final data = await load(artifact.file);
      final hasVersion = data['schemaVersion'] != null ||
          data['\$schema'] != null ||
          data['module'] != null;
      final hasId = data['formId'] != null ||
          data['referenceId'] != null ||
          data['\$id'] != null ||
          data['sourceFormId'] != null ||
          data['module'] != null;
      if (!hasVersion || !hasId) {
        throw StateError('Invalid RCH reference artifact: ${artifact.file}');
      }
    }
  }
}

/// A source-derived field. `raw` preserves original metadata and source labels.
class RchField {
  const RchField({required this.path, required this.label, required this.raw});
  final String path;
  final String label;
  final Map<String, dynamic> raw;
  bool get required => raw['required'] == true;
  String get type {
    final value = raw['type'];
    if (value is List && value.isNotEmpty) return '${value.first}';
    return value?.toString() ?? 'string';
  }
  List<String> get choices {
    final list = raw['values'] ?? raw['allowed'];
    if (list is List) return list.where((v) => v != null).map((v) => '$v').toList();
    return const [];
  }
}

/// Flattens a supplied source subtree without discarding its original fields.
/// `path` includes object/group keys; list item fields use a stable `.itemFields` path.
/// Intended for generating field coverage and source-labelled capture screens.
List<RchField> extractRchFields(dynamic data, {String prefix = ''}) {
  final result = <RchField>[];
  void visit(dynamic value, String path) {
    if (value is List) {
      for (final child in value) visit(child, path);
      return;
    }
    if (value is! Map) return;
    final map = Map<String, dynamic>.from(value);
    final ownKey = map['key'] ?? map['id'];
    final current = ownKey == null
        ? path
        : (path.isEmpty ? '$ownKey' : '$path.$ownKey');
    final hasChild = map['fields'] is List || map['itemFields'] is List;
    final isField = ownKey != null && (map['type'] != null || map['label'] != null);
    if (isField && !hasChild && map['type'] != 'object') {
      result.add(RchField(path: current, label: '${map['label'] ?? ownKey}', raw: map));
    }
    if (map['fields'] is List) visit(map['fields'], current);
    if (map['itemFields'] is List) visit(map['itemFields'], '$current.itemFields');
    if (!hasChild) {
      for (final childKey in <String>['tt', 'ipt', 'itnUse']) {
        if (map[childKey] is Map) visit(map[childKey], path.isEmpty ? childKey : '$path.$childKey');
      }
    }
  }
  visit(data, prefix);
  return result;
}

/// Describes a source-led user journey; never conflate reporting with clinical capture.
class RchCaptureSection {
  const RchCaptureSection(this.name, this.file, this.jsonKey);
  final String name;
  final String file;
  final String jsonKey;
}

const rchCaptureSections = <RchCaptureSection>[
  RchCaptureSection('ANC first registration', 'anc_register.form.json', 'initialRegistration'),
  RchCaptureSection('ANC preventive treatment', 'anc_register.form.json', 'preventiveTreatment'),
  RchCaptureSection('ANC PMTCT (restricted)', 'anc_register.form.json', 'pmtct'),
  RchCaptureSection('ANC follow-up visit', 'anc_register.form.json', 'subsequentVisits'),
  RchCaptureSection('FP client register', 'fp_client_register.form.json', 'fields'),
  RchCaptureSection('FP daily contact / service', 'fp_daily_logbook.form.json', 'rowFields'),
];
