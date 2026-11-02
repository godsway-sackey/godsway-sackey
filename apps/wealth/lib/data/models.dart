import 'package:intl/intl.dart';

/// Active operating mode for the dual-mode Wealth app
enum WealthMode {
  susu,
  pension,
}

/// Frequency for informal sector contributions
enum SusuFrequency {
  daily,
  weekly,
  monthly,
}

/// Common saving targets in Ghana informal sector
enum SusuGoal {
  expandBusiness('Expand My Business'),
  retirement('Comfortable Retirement'),
  buyHouse('Buy Land / Build a House'),
  childrenEducation("Children's University"),
  buyVehicle('Buy a Commercial / Private Vehicle'),
  emergencyBuffer('Emergency & Working Capital');

  const SusuGoal(this.label);
  final String label;
}

/// Breakdown point per year for graph and timeline visualization
class YearlyBreakdownPoint {
  final int year;
  final int totalDepositedPesewas;
  final int totalBalancePesewas;
  final int totalInterestPesewas;

  const YearlyBreakdownPoint({
    required this.year,
    required this.totalDepositedPesewas,
    required this.totalBalancePesewas,
    required this.totalInterestPesewas,
  });
}

/// Breakdown point per age for pension timeline visualization
class AgeBreakdownPoint {
  final int age;
  final int totalDepositedPesewas;
  final int totalBalancePesewas;
  final int totalInterestPesewas;

  const AgeBreakdownPoint({
    required this.age,
    required this.totalDepositedPesewas,
    required this.totalBalancePesewas,
    required this.totalInterestPesewas,
  });
}

/// Complete results for Informal Sector Susu calculation
class SusuCalculationResult {
  final SusuGoal goal;
  final int years;
  final SusuFrequency frequency;
  final int dropPesewas;
  final int monthlyEquivalentPesewas;
  final int totalCashDepositedPesewas;
  final int futureValuePesewas;
  final int interestEarnedPesewas;
  final List<YearlyBreakdownPoint> yearlyBreakdown;

  const SusuCalculationResult({
    required this.goal,
    required this.years,
    required this.frequency,
    required this.dropPesewas,
    required this.monthlyEquivalentPesewas,
    required this.totalCashDepositedPesewas,
    required this.futureValuePesewas,
    required this.interestEarnedPesewas,
    required this.yearlyBreakdown,
  });
}

/// Complete results for Formal Sector Tier 3 Pension & Tax calculation
class PensionCalculationResult {
  final int currentAge;
  final int retirementAge;
  final int yearsToRetirement;
  final int basicSalaryPesewas;
  final int tier3ContributionPesewas;
  final int ssnitTier1Pesewas;
  final int maxTaxFreeAllowancePesewas;
  final int allowableTier3DeductionPesewas;
  final int chargeableIncomeWithoutPesewas;
  final int taxWithoutPesewas;
  final int chargeableIncomeWithPesewas;
  final int taxWithPesewas;
  final int monthlyTaxSavingsPesewas;
  final int totalCashDepositedPesewas;
  final int futureValuePesewas;
  final int interestEarnedPesewas;
  final List<AgeBreakdownPoint> ageBreakdown;

  const PensionCalculationResult({
    required this.currentAge,
    required this.retirementAge,
    required this.yearsToRetirement,
    required this.basicSalaryPesewas,
    required this.tier3ContributionPesewas,
    required this.ssnitTier1Pesewas,
    required this.maxTaxFreeAllowancePesewas,
    required this.allowableTier3DeductionPesewas,
    required this.chargeableIncomeWithoutPesewas,
    required this.taxWithoutPesewas,
    required this.chargeableIncomeWithPesewas,
    required this.taxWithPesewas,
    required this.monthlyTaxSavingsPesewas,
    required this.totalCashDepositedPesewas,
    required this.futureValuePesewas,
    required this.interestEarnedPesewas,
    required this.ageBreakdown,
  });
}

/// Saved personal target or plan stored offline on device
class SavedWealthGoal {
  final String id;
  final String title;
  final WealthMode mode;
  final int targetAmountPesewas;
  final int monthlyDepositPesewas;
  final int years;
  final DateTime createdAt;

  const SavedWealthGoal({
    required this.id,
    required this.title,
    required this.mode,
    required this.targetAmountPesewas,
    required this.monthlyDepositPesewas,
    required this.years,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'mode': mode.name,
        'targetAmountPesewas': targetAmountPesewas,
        'monthlyDepositPesewas': monthlyDepositPesewas,
        'years': years,
        'createdAt': createdAt.toIso8601String(),
      };

  factory SavedWealthGoal.fromJson(Map<String, dynamic> json) => SavedWealthGoal(
        id: json['id'] as String,
        title: json['title'] as String,
        mode: WealthMode.values.firstWhere(
          (m) => m.name == json['mode'],
          orElse: () => WealthMode.susu,
        ),
        targetAmountPesewas: json['targetAmountPesewas'] as int,
        monthlyDepositPesewas: json['monthlyDepositPesewas'] as int,
        years: json['years'] as int,
        createdAt: DateTime.parse(json['createdAt'] as String),
      );
}

/// Format pesewas into human-friendly Ghana Cedis string
String formatPesewas(int pesewas, {bool includeDecimals = true}) {
  final cedis = pesewas / 100.0;
  if (!includeDecimals) {
    return 'GH₵ ${NumberFormat("#,##0", "en_US").format(cedis.floor())}';
  }
  return 'GH₵ ${NumberFormat("#,##0.00", "en_US").format(cedis)}';
}

/// Format pesewas into compact notation: GH₵ 24.5k or GH₵ 1.2M
String formatCompactPesewas(int pesewas) {
  final cedis = pesewas / 100.0;
  if (cedis >= 1000000) {
    return 'GH₵ ${(cedis / 1000000).toStringAsFixed(1)}M';
  }
  if (cedis >= 1000) {
    return 'GH₵ ${(cedis / 1000).toStringAsFixed(0)}k';
  }
  return 'GH₵ ${cedis.toStringAsFixed(0)}';
}

