import 'encounter.dart';

class GhsMalariaGuideline {
  final String title;
  final String ageBand;
  final String weightBand;
  final String formulationName;
  final String itemCode;
  final String dosageInstructions;
  final int durationDays;
  final int quantity;
  final double nhisTariff;
  final double unitPrice;
  final double copayment;
  final String blisterDescription;

  const GhsMalariaGuideline({
    required this.title,
    required this.ageBand,
    required this.weightBand,
    required this.formulationName,
    required this.itemCode,
    required this.dosageInstructions,
    this.durationDays = 3,
    this.quantity = 1,
    required this.nhisTariff,
    required this.unitPrice,
    required this.copayment,
    required this.blisterDescription,
  });

  PrescribedMedicine toPrescribedMedicine() => PrescribedMedicine(
    medicineName: formulationName,
    itemCode: itemCode,
    dosage: dosageInstructions,
    durationDays: durationDays,
    quantity: quantity,
    isDispensed: false,
    unitPrice: unitPrice,
    nhisTariff: nhisTariff,
    copaymentAmount: copayment,
  );

  static GhsMalariaGuideline getRecommendedGuideline({
    required int ageYears,
    int ageMonths = 0,
    bool isPregnant = false,
    bool isSevere = false,
  }) {
    if (isSevere) {
      return const GhsMalariaGuideline(
        title: 'Severe Malaria Pre-referral',
        ageBand: 'All Ages',
        weightBand: 'Severe Manifestations',
        formulationName: 'Artesunate Injection 60mg / Rectal 100mg',
        itemCode: 'MED-ACT-SEV-01',
        dosageInstructions: 'Stat loading dose (2.4mg/kg IV/IM or 100mg rectal capsule stat) prior to urgent referral',
        durationDays: 1,
        quantity: 1,
        nhisTariff: 35.0,
        unitPrice: 40.0,
        copayment: 5.0,
        blisterDescription: 'Urgent Pre-referral Stat Loading Dose',
      );
    }

    if (isPregnant) {
      return const GhsMalariaGuideline(
        title: 'Maternal Malaria Prevention / Treatment (IPTp-SP)',
        ageBand: 'Pregnant Women (≥16 weeks)',
        weightBand: 'Second & Third Trimester',
        formulationName: 'Sulfadoxine 500mg + Pyrimethamine 25mg (SP/Fansidar)',
        itemCode: 'MED-SP-500-01',
        dosageInstructions: '3 tablets single dose stat taken as Directly Observed Therapy (DOT)',
        durationDays: 1,
        quantity: 3,
        nhisTariff: 10.0,
        unitPrice: 10.0,
        copayment: 0.0,
        blisterDescription: 'IPTp-SP 3 Tablets Stat',
      );
    }

    if (ageYears < 3) {
      return const GhsMalariaGuideline(
        title: 'Infant / Toddler ACT Regimen',
        ageBand: '<3 years (<36 months)',
        weightBand: '5 kg to 14 kg',
        formulationName: 'Artemether 20mg / Lumefantrine 120mg (AL Yellow Pack 6-tab blister)',
        itemCode: 'MED-ACT-AL-06',
        dosageInstructions: '1 tablet twice daily (morning & evening) for 3 days with fatty meal',
        durationDays: 3,
        quantity: 1,
        nhisTariff: 12.0,
        unitPrice: 12.0,
        copayment: 0.0,
        blisterDescription: 'Yellow Blister Pack (6 tablets total: 1 tab bd × 3 days)',
      );
    } else if (ageYears <= 8) {
      return const GhsMalariaGuideline(
        title: 'Child ACT Regimen',
        ageBand: '3 to 8 years',
        weightBand: '15 kg to 24 kg',
        formulationName: 'Artemether 20mg / Lumefantrine 120mg (AL Blue Pack 12-tab blister)',
        itemCode: 'MED-ACT-AL-12',
        dosageInstructions: '2 tablets twice daily (morning & evening) for 3 days with fatty meal',
        durationDays: 3,
        quantity: 1,
        nhisTariff: 18.0,
        unitPrice: 18.0,
        copayment: 0.0,
        blisterDescription: 'Blue Blister Pack (12 tablets total: 2 tabs bd × 3 days)',
      );
    } else if (ageYears <= 14) {
      return const GhsMalariaGuideline(
        title: 'Adolescent ACT Regimen',
        ageBand: '9 to 14 years',
        weightBand: '25 kg to 34 kg',
        formulationName: 'Artemether 20mg / Lumefantrine 120mg (AL Green Pack 18-tab blister)',
        itemCode: 'MED-ACT-AL-18',
        dosageInstructions: '3 tablets twice daily (morning & evening) for 3 days with fatty meal',
        durationDays: 3,
        quantity: 1,
        nhisTariff: 24.0,
        unitPrice: 25.0,
        copayment: 1.0,
        blisterDescription: 'Green Blister Pack (18 tablets total: 3 tabs bd × 3 days)',
      );
    } else {
      return const GhsMalariaGuideline(
        title: 'Adult ACT Regimen',
        ageBand: '15+ years',
        weightBand: '≥35 kg',
        formulationName: 'Artemether 20mg / Lumefantrine 120mg (AL Brown Pack 24-tab blister)',
        itemCode: 'MED-ACT-AL-24',
        dosageInstructions: '4 tablets twice daily (morning & evening) for 3 days with fatty meal',
        durationDays: 3,
        quantity: 1,
        nhisTariff: 28.0,
        unitPrice: 32.0,
        copayment: 4.0,
        blisterDescription: 'Brown Blister Pack (24 tablets total: 4 tabs bd × 3 days)',
      );
    }
  }

  static List<GhsMalariaGuideline> getAllStandardOptions() {
    return [
      getRecommendedGuideline(ageYears: 1),
      getRecommendedGuideline(ageYears: 5),
      getRecommendedGuideline(ageYears: 12),
      getRecommendedGuideline(ageYears: 25),
      getRecommendedGuideline(ageYears: 25, isPregnant: true),
      getRecommendedGuideline(ageYears: 25, isSevere: true),
    ];
  }
}

