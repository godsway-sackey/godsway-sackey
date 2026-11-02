import 'dart:convert';

import '../../core/models.dart';

/// Loads and validates extraction profiles. Profiles never contain
/// credentials.
class ProfileRepository {
  const ProfileRepository._();

  static List<ExtractionProfile> parseBundle(String jsonText) {
    final data = jsonDecode(jsonText) as Map<String, dynamic>;
    return ((data['profiles'] as List?) ?? const [])
        .map((p) => ExtractionProfile.fromJson(p as Map<String, dynamic>, builtIn: true))
        .toList();
  }

  static List<ExtractionProfile> bundledProfiles() => parseBundle(defaultBundleJson);

  static const defaultBundleJson = r'''{
  "schema_version": "1.0",
  "profiles": [
    {
      "id": "general-register",
      "label": "Register / table",
      "mode": "table",
      "sensitivity": "confidential",
      "output_format": "csv",
      "locale": "en-GH",
      "include_only_selected_columns": true,
      "ai_default": "off",
      "columns": [
        {
          "key": "entry_id",
          "label": "Entry ID",
          "type": "text",
          "required": false,
          "aliases": ["Number", "Serial number", "ID"]
        },
        {
          "key": "name",
          "label": "Name",
          "type": "text",
          "required": false,
          "aliases": ["Full name", "Client name"]
        },
        {
          "key": "date",
          "label": "Date",
          "type": "date",
          "required": false,
          "aliases": ["Entry date", "Visit date"]
        },
        {
          "key": "amount",
          "label": "Amount (GHS)",
          "type": "decimal",
          "required": false,
          "aliases": ["Paid", "Sum"]
        }
      ],
      "review_policy": "review_every_record",
      "instructions": "Capture only the selected columns in page order. Use null for unreadable cells; do not invent values."
    },
    {
      "id": "free-text-note",
      "label": "Free-text / doctor's notes",
      "mode": "plain_text",
      "sensitivity": "medical",
      "output_format": "txt",
      "locale": "en-GH",
      "include_only_selected_columns": false,
      "ai_default": "off",
      "columns": [],
      "review_policy": "review_every_paragraph",
      "instructions": "Faithfully transcribe visible text and preserve line breaks, even if clinical abbreviations are unclear. Never infer diagnosis, drug name or dose."
    },
    {
      "id": "receipt-fields",
      "label": "Receipt key fields",
      "mode": "key_value",
      "sensitivity": "standard",
      "output_format": "json",
      "locale": "en-GH",
      "include_only_selected_columns": true,
      "ai_default": "off",
      "columns": [
        {
          "key": "vendor",
          "label": "Vendor",
          "type": "text",
          "required": false,
          "aliases": ["Business", "Seller"]
        },
        {
          "key": "receipt_date",
          "label": "Date",
          "type": "date",
          "required": false,
          "aliases": ["Transaction date"]
        },
        {
          "key": "total",
          "label": "Total (GHS)",
          "type": "decimal",
          "required": false,
          "aliases": ["Amount due", "Grand total"]
        }
      ],
      "review_policy": "review_every_field",
      "instructions": "Only extract printed values matching supplied keys. Missing values are null."
    }
  ]
}''';

  static final _validKey = RegExp(r'^[a-z][a-z0-9_]{0,39}$');

  /// Builds a stable export key from a human label, e.g. "Visit date" -> visit_date.
  static String keyFromLabel(String label) {
    var k = label.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_');
    k = k.replaceAll(RegExp(r'^_+|_+$'), '');
    if (k.isEmpty) return 'field';
    if (!RegExp(r'^[a-z]').hasMatch(k)) k = 'f_$k';
    return k.length > 40 ? k.substring(0, 40) : k;
  }

  /// Returns human-readable problems; empty when valid.
  static List<String> validate(ExtractionProfile p) {
    final errors = <String>[];
    if (p.label.trim().isEmpty) errors.add('Give the template a name.');
    if (p.mode != ExtractionMode.plainText && p.columns.isEmpty) {
      errors.add('Add at least one column.');
    }
    final seen = <String>{};
    for (final c in p.columns) {
      if (c.label.trim().isEmpty) errors.add('Every column needs a name.');
      if (!_validKey.hasMatch(c.key)) errors.add('Column "${c.label}" has an invalid export key.');
      if (!seen.add(c.key)) errors.add('Two columns share the export key "${c.key}".');
    }
    return errors;
  }
}

