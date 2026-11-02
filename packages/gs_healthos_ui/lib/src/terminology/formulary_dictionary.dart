import 'package:flutter/foundation.dart';

/// Clinical formulary medicine entry with standard primary healthcare defaults.
@immutable
class FormularyMedicineEntry {
  final String code;
  final String name;
  final String category;
  final String form;
  final String defaultDosage;
  final int defaultDurationDays;
  final int defaultQuantity;
  final String level; // 'A' | 'B1'
  final double defaultUnitPriceGhs;

  const FormularyMedicineEntry({
    required this.code,
    required this.name,
    required this.category,
    required this.form,
    required this.defaultDosage,
    this.defaultDurationDays = 3,
    this.defaultQuantity = 1,
    this.level = 'A',
    this.defaultUnitPriceGhs = 5.0,
  });

  String get subtitle => '$category • $form • Std: $defaultDosage ($defaultDurationDays days)';

  Map<String, dynamic> toJson() => {
    'code': code,
    'name': name,
    'category': category,
    'form': form,
    'defaultDosage': defaultDosage,
    'defaultDurationDays': defaultDurationDays,
    'defaultQuantity': defaultQuantity,
    'level': level,
    'defaultUnitPriceGhs': defaultUnitPriceGhs,
  };

  factory FormularyMedicineEntry.fromJson(Map<String, dynamic> json) => FormularyMedicineEntry(
    code: json['code'] as String,
    name: json['name'] as String,
    category: json['category'] as String,
    form: json['form'] as String,
    defaultDosage: json['defaultDosage'] as String,
    defaultDurationDays: json['defaultDurationDays'] as int? ?? 3,
    defaultQuantity: json['defaultQuantity'] as int? ?? 1,
    level: json['level'] as String? ?? 'A',
    defaultUnitPriceGhs: (json['defaultUnitPriceGhs'] as num?)?.toDouble() ?? 5.0,
  );
}

/// Official Ghana Health Service Primary Care Level A & B1 Formulary Reference.
abstract final class HealthOsFormulary {
  static const List<FormularyMedicineEntry> entries = [
    FormularyMedicineEntry(
      code: 'MED-AL-01',
      name: 'Artemether-Lumefantrine 20/120mg Tabs',
      category: 'Antimalarial',
      form: 'Tablet',
      defaultDosage: '4 tabs stat, then 4 tabs at 8h, then 4 tabs bd x 2 days',
      defaultDurationDays: 3,
      defaultQuantity: 24,
      level: 'A',
      defaultUnitPriceGhs: 14.50,
    ),
    FormularyMedicineEntry(
      code: 'MED-AL-02',
      name: 'Artemether-Lumefantrine 20/120mg Dispersible (Pediatric)',
      category: 'Antimalarial',
      form: 'Dispersible Tab',
      defaultDosage: '1-2 tabs bd according to weight band',
      defaultDurationDays: 3,
      defaultQuantity: 6,
      level: 'A',
      defaultUnitPriceGhs: 8.50,
    ),
    FormularyMedicineEntry(
      code: 'MED-PCM-01',
      name: 'Paracetamol 500mg Tabs',
      category: 'Analgesic / Antipyretic',
      form: 'Tablet',
      defaultDosage: '1g (2 tabs) tds as needed for fever/pain',
      defaultDurationDays: 3,
      defaultQuantity: 18,
      level: 'A',
      defaultUnitPriceGhs: 2.50,
    ),
    FormularyMedicineEntry(
      code: 'MED-PCM-02',
      name: 'Paracetamol Syrup 120mg/5ml (100ml)',
      category: 'Analgesic / Antipyretic',
      form: 'Syrup',
      defaultDosage: '5-10ml tds according to age/weight',
      defaultDurationDays: 3,
      defaultQuantity: 1,
      level: 'A',
      defaultUnitPriceGhs: 6.00,
    ),
    FormularyMedicineEntry(
      code: 'MED-ORS-01',
      name: 'Oral Rehydration Salts (ORS) Sachet',
      category: 'Rehydration / Fluids',
      form: 'Sachet (1L)',
      defaultDosage: 'Dissolve 1 sachet in 1L clean water; sip after each loose stool',
      defaultDurationDays: 3,
      defaultQuantity: 2,
      level: 'A',
      defaultUnitPriceGhs: 3.00,
    ),
    FormularyMedicineEntry(
      code: 'MED-ZN-01',
      name: 'Zinc Sulfate 20mg Dispersible Tabs',
      category: 'Micronutrient / Diarrhea',
      form: 'Dispersible Tab',
      defaultDosage: '20mg (1 tab) daily x 10-14 days',
      defaultDurationDays: 10,
      defaultQuantity: 10,
      level: 'A',
      defaultUnitPriceGhs: 4.00,
    ),
    FormularyMedicineEntry(
      code: 'MED-AMX-01',
      name: 'Amoxicillin 500mg Caps',
      category: 'Antibacterial',
      form: 'Capsule',
      defaultDosage: '500mg (1 cap) tds x 5 days',
      defaultDurationDays: 5,
      defaultQuantity: 15,
      level: 'A',
      defaultUnitPriceGhs: 6.20,
    ),
    FormularyMedicineEntry(
      code: 'MED-AMX-02',
      name: 'Amoxicillin Suspension 125mg/5ml (100ml)',
      category: 'Antibacterial',
      form: 'Suspension',
      defaultDosage: '5-10ml tds x 5 days',
      defaultDurationDays: 5,
      defaultQuantity: 1,
      level: 'A',
      defaultUnitPriceGhs: 8.00,
    ),
    FormularyMedicineEntry(
      code: 'MED-PMZ-01',
      name: 'Promethazine 25mg Tabs',
      category: 'Antihistamine / Antiemetic',
      form: 'Tablet',
      defaultDosage: '25mg nocte or bd for pruritus/allergies',
      defaultDurationDays: 3,
      defaultQuantity: 6,
      level: 'A',
      defaultUnitPriceGhs: 3.00,
    ),
    FormularyMedicineEntry(
      code: 'MED-CTZ-01',
      name: 'Cetirizine 10mg Tabs',
      category: 'Antihistamine',
      form: 'Tablet',
      defaultDosage: '10mg (1 tab) daily',
      defaultDurationDays: 5,
      defaultQuantity: 5,
      level: 'A',
      defaultUnitPriceGhs: 3.50,
    ),
    FormularyMedicineEntry(
      code: 'MED-FE-01',
      name: 'Ferrous Sulfate 200mg + Folic Acid 0.4mg Tabs',
      category: 'Antianemic / Hematinic',
      form: 'Tablet',
      defaultDosage: '1 tab daily with meals',
      defaultDurationDays: 30,
      defaultQuantity: 30,
      level: 'A',
      defaultUnitPriceGhs: 5.00,
    ),
    FormularyMedicineEntry(
      code: 'MED-IBU-01',
      name: 'Ibuprofen 400mg Tabs',
      category: 'NSAID / Analgesic',
      form: 'Tablet',
      defaultDosage: '400mg bd/tds after food',
      defaultDurationDays: 3,
      defaultQuantity: 9,
      level: 'A',
      defaultUnitPriceGhs: 3.50,
    ),
    FormularyMedicineEntry(
      code: 'MED-ALB-01',
      name: 'Albendazole 400mg Chewable Tabs',
      category: 'Anthelmintic',
      form: 'Chewable Tab',
      defaultDosage: '400mg stat dose',
      defaultDurationDays: 1,
      defaultQuantity: 1,
      level: 'A',
      defaultUnitPriceGhs: 3.00,
    ),
    FormularyMedicineEntry(
      code: 'MED-MET-01',
      name: 'Metronidazole 400mg Tabs',
      category: 'Antiprotozoal / Antibacterial',
      form: 'Tablet',
      defaultDosage: '400mg tds x 5-7 days after meals',
      defaultDurationDays: 5,
      defaultQuantity: 15,
      level: 'A',
      defaultUnitPriceGhs: 4.50,
    ),
    FormularyMedicineEntry(
      code: 'MED-CIP-01',
      name: 'Ciprofloxacin 500mg Tabs',
      category: 'Antibacterial',
      form: 'Tablet',
      defaultDosage: '500mg bd x 5 days',
      defaultDurationDays: 5,
      defaultQuantity: 10,
      level: 'B1',
      defaultUnitPriceGhs: 7.50,
    ),
    FormularyMedicineEntry(
      code: 'MED-PVD-01',
      name: 'Povidone Iodine 10% Solution (100ml)',
      category: 'Antiseptic / Wound Care',
      form: 'Topical Solution',
      defaultDosage: 'Apply topically to clean wound daily',
      defaultDurationDays: 5,
      defaultQuantity: 1,
      level: 'A',
      defaultUnitPriceGhs: 8.00,
    ),
    FormularyMedicineEntry(
      code: 'MED-CLO-01',
      name: 'Clotrimazole 1% Cream (20g)',
      category: 'Antifungal',
      form: 'Topical Cream',
      defaultDosage: 'Apply thinly to affected skin bd x 14 days',
      defaultDurationDays: 14,
      defaultQuantity: 1,
      level: 'A',
      defaultUnitPriceGhs: 6.50,
    ),
    FormularyMedicineEntry(
      code: 'MED-CHL-01',
      name: 'Chloramphenicol 0.5% Eye Drops (10ml)',
      category: 'Ophthalmic',
      form: 'Eye Drops',
      defaultDosage: '1-2 drops into affected eye 4-6 hourly x 5 days',
      defaultDurationDays: 5,
      defaultQuantity: 1,
      level: 'A',
      defaultUnitPriceGhs: 5.50,
    ),
    FormularyMedicineEntry(
      code: 'MED-BEN-01',
      name: 'Benzyl Benzoate 25% Emulsion (100ml)',
      category: 'Antiscabies',
      form: 'Topical Lotion',
      defaultDosage: 'Apply neck down after bath; wash after 24 hrs',
      defaultDurationDays: 2,
      defaultQuantity: 1,
      level: 'A',
      defaultUnitPriceGhs: 7.00,
    ),
    FormularyMedicineEntry(
      code: 'MED-OMP-01',
      name: 'Omeprazole 20mg Caps',
      category: 'Proton Pump Inhibitor / Gastro',
      form: 'Capsule',
      defaultDosage: '20mg daily before breakfast x 14 days',
      defaultDurationDays: 14,
      defaultQuantity: 14,
      level: 'A',
      defaultUnitPriceGhs: 8.50,
    ),
    FormularyMedicineEntry(
      code: 'MED-AML-01',
      name: 'Amlodipine 5mg Tabs',
      category: 'Antihypertensive',
      form: 'Tablet',
      defaultDosage: '5mg daily in the morning',
      defaultDurationDays: 30,
      defaultQuantity: 30,
      level: 'B1',
      defaultUnitPriceGhs: 12.00,
    ),
    FormularyMedicineEntry(
      code: 'MED-MET-02',
      name: 'Metformin 500mg Tabs',
      category: 'Antidiabetic',
      form: 'Tablet',
      defaultDosage: '500mg bd with meals',
      defaultDurationDays: 30,
      defaultQuantity: 60,
      level: 'B1',
      defaultUnitPriceGhs: 15.00,
    ),
  ];

  /// Search formulary medicines by name, category, or indication.
  static List<FormularyMedicineEntry> search(String query, {String? level}) {
    final q = query.trim().toLowerCase();
    return entries.where((med) {
      if (level != null && level != 'all' && med.level != level) return false;
      if (q.isEmpty) return true;
      return med.name.toLowerCase().contains(q) ||
          med.category.toLowerCase().contains(q) ||
          med.form.toLowerCase().contains(q) ||
          med.code.toLowerCase().contains(q);
    }).toList();
  }
}

