import 'package:meta/meta.dart';

@immutable
class FacilityLabTest {
  final String id;
  final String name;
  final String category;
  final String specimen;
  final double internalChargeGhs;
  final bool isNhisCovered;
  final double nhisTariffGhs;
  final String? unit;
  final String? normalRange;
  final bool isActive;
  final String? notes;

  const FacilityLabTest({
    required this.id,
    required this.name,
    required this.category,
    required this.specimen,
    required this.internalChargeGhs,
    this.isNhisCovered = false,
    this.nhisTariffGhs = 0.0,
    this.unit,
    this.normalRange,
    this.isActive = true,
    this.notes,
  });

  FacilityLabTest copyWith({
    String? id,
    String? name,
    String? category,
    String? specimen,
    double? internalChargeGhs,
    bool? isNhisCovered,
    double? nhisTariffGhs,
    String? unit,
    String? normalRange,
    bool? isActive,
    String? notes,
  }) {
    return FacilityLabTest(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      specimen: specimen ?? this.specimen,
      internalChargeGhs: internalChargeGhs ?? this.internalChargeGhs,
      isNhisCovered: isNhisCovered ?? this.isNhisCovered,
      nhisTariffGhs: nhisTariffGhs ?? this.nhisTariffGhs,
      unit: unit ?? this.unit,
      normalRange: normalRange ?? this.normalRange,
      isActive: isActive ?? this.isActive,
      notes: notes ?? this.notes,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'category': category,
        'specimen': specimen,
        'internalChargeGhs': internalChargeGhs,
        'isNhisCovered': isNhisCovered,
        'nhisTariffGhs': nhisTariffGhs,
        if (unit != null) 'unit': unit,
        if (normalRange != null) 'normalRange': normalRange,
        'isActive': isActive,
        if (notes != null) 'notes': notes,
      };

  factory FacilityLabTest.fromJson(Map<String, dynamic> json) =>
      FacilityLabTest(
        id: json['id'] as String,
        name: json['name'] as String,
        category: json['category'] as String? ?? 'General',
        specimen: json['specimen'] as String? ?? 'Capillary Blood',
        internalChargeGhs:
            (json['internalChargeGhs'] as num?)?.toDouble() ?? 0.0,
        isNhisCovered: json['isNhisCovered'] as bool? ?? false,
        nhisTariffGhs: (json['nhisTariffGhs'] as num?)?.toDouble() ?? 0.0,
        unit: json['unit'] as String?,
        normalRange: json['normalRange'] as String?,
        isActive: json['isActive'] as bool? ?? true,
        notes: json['notes'] as String?,
      );

  static const List<FacilityLabTest> standardFacilityLabs = [
    FacilityLabTest(
      id: 'lab-hcg',
      name: 'Urine Pregnancy Test (hCG)',
      category: 'Serology & Immunology',
      specimen: 'Urine',
      internalChargeGhs: 15.0,
      isNhisCovered: false,
      nhisTariffGhs: 0.0,
      normalRange: 'Negative',
      notes: 'Common non-NHIS walk-in and confirmation test',
    ),
    FacilityLabTest(
      id: 'lab-rbs',
      name: 'Random Blood Sugar (RBS)',
      category: 'Chemical Pathology',
      specimen: 'Capillary Blood',
      internalChargeGhs: 10.0,
      isNhisCovered: true,
      nhisTariffGhs: 5.0,
      unit: 'mmol/L',
      normalRange: '3.9 - 7.0 mmol/L',
      notes: 'Point-of-care glucometer screening',
    ),
    FacilityLabTest(
      id: 'lab-fbs',
      name: 'Fasting Blood Sugar (FBS)',
      category: 'Chemical Pathology',
      specimen: 'Capillary Blood',
      internalChargeGhs: 10.0,
      isNhisCovered: true,
      nhisTariffGhs: 5.0,
      unit: 'mmol/L',
      normalRange: '3.9 - 5.6 mmol/L',
      notes: 'Fasting glucose evaluation',
    ),
    FacilityLabTest(
      id: 'lab-hb',
      name: 'Hemoglobin (Hb / Hemocue)',
      category: 'Haematology',
      specimen: 'Capillary Blood',
      internalChargeGhs: 10.0,
      isNhisCovered: true,
      nhisTariffGhs: 10.0,
      unit: 'g/dL',
      normalRange: '11.5 - 16.5 g/dL',
      notes: 'Routine ANC and OPD anemia assessment',
    ),
    FacilityLabTest(
      id: 'lab-mrdt',
      name: 'Malaria Rapid Diagnostic Test (RDT)',
      category: 'Parasitology',
      specimen: 'Capillary Blood',
      internalChargeGhs: 8.0,
      isNhisCovered: true,
      nhisTariffGhs: 8.0,
      normalRange: 'Negative',
      notes: 'First-line malaria diagnosis in primary care',
    ),
    FacilityLabTest(
      id: 'lab-urine-strip',
      name: 'Urine 10-Parameter Dipstick',
      category: 'Urinalysis',
      specimen: 'Urine',
      internalChargeGhs: 12.0,
      isNhisCovered: true,
      nhisTariffGhs: 10.0,
      normalRange: 'Normal / Negative',
      notes: 'Protein, glucose, ketones, nitrites, leukocytes',
    ),
    FacilityLabTest(
      id: 'lab-widal',
      name: 'Widal Typhoid Agglutination Test',
      category: 'Serology & Immunology',
      specimen: 'Serum',
      internalChargeGhs: 25.0,
      isNhisCovered: false,
      nhisTariffGhs: 0.0,
      normalRange: 'Negative / Titre < 1:80',
      notes: 'Primary care enteric fever investigation (non-NHIS fee)',
    ),
    FacilityLabTest(
      id: 'lab-sickling',
      name: 'Sickling Screening Test',
      category: 'Haematology',
      specimen: 'Whole Blood',
      internalChargeGhs: 20.0,
      isNhisCovered: true,
      nhisTariffGhs: 15.0,
      normalRange: 'Negative',
      notes: 'Sodium metabisulfite reducing method',
    ),
    FacilityLabTest(
      id: 'lab-hbsag',
      name: 'Hepatitis B Surface Antigen (HBsAg)',
      category: 'Serology & Immunology',
      specimen: 'Capillary / Whole Blood',
      internalChargeGhs: 15.0,
      isNhisCovered: true,
      nhisTariffGhs: 12.0,
      normalRange: 'Non-reactive',
      notes: 'Standard ANC and pre-employment screening',
    ),
    FacilityLabTest(
      id: 'lab-hcv',
      name: 'Hepatitis C Rapid Screening (HCV)',
      category: 'Serology & Immunology',
      specimen: 'Capillary / Whole Blood',
      internalChargeGhs: 20.0,
      isNhisCovered: false,
      nhisTariffGhs: 0.0,
      normalRange: 'Non-reactive',
      notes: 'Routine viral hepatitis check (non-NHIS fee)',
    ),
    FacilityLabTest(
      id: 'lab-vdrl',
      name: 'Syphilis Rapid Test (VDRL / TPHA)',
      category: 'Serology & Immunology',
      specimen: 'Capillary / Whole Blood',
      internalChargeGhs: 15.0,
      isNhisCovered: true,
      nhisTariffGhs: 10.0,
      normalRange: 'Non-reactive',
      notes: 'Antenatal and STI screening',
    ),
    FacilityLabTest(
      id: 'lab-bloodgroup',
      name: 'Blood Grouping & Rhesus D Factor',
      category: 'Haematology',
      specimen: 'Whole Blood',
      internalChargeGhs: 25.0,
      isNhisCovered: true,
      nhisTariffGhs: 15.0,
      normalRange: 'ABO / Rh Phenotype',
      notes: 'Essential for ANC booking & emergencies',
    ),
    FacilityLabTest(
      id: 'lab-g6pd',
      name: 'G6PD Rapid Screening Test',
      category: 'Haematology',
      specimen: 'Whole Blood',
      internalChargeGhs: 30.0,
      isNhisCovered: true,
      nhisTariffGhs: 20.0,
      normalRange: 'Normal',
      notes: 'Safe Motherhood & antimalarial contraindication check',
    ),
    FacilityLabTest(
      id: 'lab-stool-re',
      name: 'Stool Routine Examination / Wet Mount',
      category: 'Parasitology',
      specimen: 'Stool',
      internalChargeGhs: 15.0,
      isNhisCovered: false,
      nhisTariffGhs: 0.0,
      normalRange: 'No ova or parasites seen',
      notes: 'Helminths and protozoa identification (internal user fee)',
    ),
  ];
}

