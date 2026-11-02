import 'dart:math';
import '../data/models.dart';

class WealthCalculatorService {
  /// Default annual compounding return rate for long-term pension/wealth funds in Ghana (13%)
  static const double defaultAnnualRate = 0.13;

  /// Mandatory SSNIT Tier 1 employee deduction rate (5.5% on basic salary)
  static const double ssnitEmployeeRate = 0.055;

  /// Maximum tax-exempt voluntary Tier 3 deduction allowed by Act 766 (16.5% of basic salary)
  static const double tier3MaxTaxFreeRate = 0.165;

  /// Retirement age in Ghana formal public/private service
  static const int standardRetirementAge = 60;

  /// Calculate Ghana Monthly PAYE Income Tax in integer pesewas
  static int calculateGhanaPAYEPesewas(int chargeableIncomePesewas) {
    if (chargeableIncomePesewas <= 0) return 0;

    int remaining = chargeableIncomePesewas;
    double taxAcc = 0;

    // Band 1: First GH₵ 490.00 @ 0% (49,000 pesewas)
    const band1 = 49000;
    if (remaining > band1) {
      remaining -= band1;
    } else {
      return 0;
    }

    // Band 2: Next GH₵ 110.00 @ 5% (11,000 pesewas)
    const band2 = 11000;
    if (remaining > band2) {
      taxAcc += band2 * 0.05;
      remaining -= band2;
    } else {
      taxAcc += remaining * 0.05;
      return taxAcc.round();
    }

    // Band 3: Next GH₵ 130.00 @ 10% (13,000 pesewas)
    const band3 = 13000;
    if (remaining > band3) {
      taxAcc += band3 * 0.10;
      remaining -= band3;
    } else {
      taxAcc += remaining * 0.10;
      return taxAcc.round();
    }

    // Band 4: Next GH₵ 3,166.67 @ 17.5% (316,667 pesewas)
    const band4 = 316667;
    if (remaining > band4) {
      taxAcc += band4 * 0.175;
      remaining -= band4;
    } else {
      taxAcc += remaining * 0.175;
      return taxAcc.round();
    }

    // Band 5: Next GH₵ 16,000.00 @ 25% (1,600,000 pesewas)
    const band5 = 1600000;
    if (remaining > band5) {
      taxAcc += band5 * 0.25;
      remaining -= band5;
    } else {
      taxAcc += remaining * 0.25;
      return taxAcc.round();
    }

    // Band 6: Excess @ 30%
    taxAcc += remaining * 0.30;
    return taxAcc.round();
  }

  /// Calculate Susu Wealth plan
  static SusuCalculationResult calculateSusu({
    required SusuGoal goal,
    required int years,
    required SusuFrequency frequency,
    required int dropPesewas,
    double annualRate = defaultAnnualRate,
  }) {
    final cleanYears = years.clamp(1, 50);
    final cleanDrop = max(100, dropPesewas); // minimum GH₵ 1.00

    // Standardize to monthly equivalent using consistent annual frequency assumptions:
    // 365 daily, 52 weekly, 12 monthly
    final int monthlyDepositPesewas = switch (frequency) {
      SusuFrequency.daily => ((cleanDrop * 365) / 12.0).round(),
      SusuFrequency.weekly => ((cleanDrop * 52) / 12.0).round(),
      SusuFrequency.monthly => cleanDrop,
    };

    final int annualCash = switch (frequency) {
      SusuFrequency.daily => cleanDrop * 365,
      SusuFrequency.weekly => cleanDrop * 52,
      SusuFrequency.monthly => cleanDrop * 12,
    };
    final int totalCashDeposited = annualCash * cleanYears;

    final int totalMonths = cleanYears * 12;
    final double monthlyRate = annualRate / 12.0;

    double futureValDouble = 0;
    if (monthlyRate > 0) {
      futureValDouble = monthlyDepositPesewas *
          ((pow(1 + monthlyRate, totalMonths) - 1) / monthlyRate);
    } else {
      futureValDouble = totalCashDeposited.toDouble();
    }

    final int futureValuePesewas = futureValDouble.round();
    final int interestEarnedPesewas = max(0, futureValuePesewas - totalCashDeposited);

    // Build yearly breakdown
    final yearly = <YearlyBreakdownPoint>[];
    double runningSmart = 0;
    int runningCash = 0;

    for (int y = 0; y <= cleanYears; y++) {
      if (y == 0) {
        yearly.add(const YearlyBreakdownPoint(
          year: 0,
          totalDepositedPesewas: 0,
          totalBalancePesewas: 0,
          totalInterestPesewas: 0,
        ));
      } else {
        runningCash += annualCash;
        for (int m = 0; m < 12; m++) {
          runningSmart = (runningSmart + monthlyDepositPesewas) * (1 + monthlyRate);
        }
        final balance = runningSmart.round();
        yearly.add(YearlyBreakdownPoint(
          year: y,
          totalDepositedPesewas: runningCash,
          totalBalancePesewas: balance,
          totalInterestPesewas: max(0, balance - runningCash),
        ));
      }
    }

    return SusuCalculationResult(
      goal: goal,
      years: cleanYears,
      frequency: frequency,
      dropPesewas: cleanDrop,
      monthlyEquivalentPesewas: monthlyDepositPesewas,
      totalCashDepositedPesewas: totalCashDeposited,
      futureValuePesewas: futureValuePesewas,
      interestEarnedPesewas: interestEarnedPesewas,
      yearlyBreakdown: yearly,
    );
  }

  /// Calculate Salaried Tier 3 Pension & Tax Relief plan
  static PensionCalculationResult calculatePension({
    required int currentAge,
    required int basicSalaryPesewas,
    required int tier3ContributionPesewas,
    int retirementAge = standardRetirementAge,
    double annualRate = defaultAnnualRate,
  }) {
    final cleanAge = currentAge.clamp(18, 59);
    final cleanBasic = max(0, basicSalaryPesewas);
    final cleanTier3 = max(0, tier3ContributionPesewas);

    final int yearsToRetirement = max(1, retirementAge - cleanAge);
    final int totalMonths = yearsToRetirement * 12;

    // SSNIT 5.5% deduction on basic
    final int ssnitTier1 = (cleanBasic * ssnitEmployeeRate).round();

    // Max tax-free allowed under Act 766: 16.5% of basic
    final int maxTaxFree = (cleanBasic * tier3MaxTaxFreeRate).round();
    final int allowableTier3 = min(cleanTier3, maxTaxFree);

    // Chargeable without Tier 3
    final int chargeableWithout = max(0, cleanBasic - ssnitTier1);
    final int taxWithout = calculateGhanaPAYEPesewas(chargeableWithout);

    // Chargeable with Tier 3
    final int chargeableWith = max(0, cleanBasic - ssnitTier1 - allowableTier3);
    final int taxWith = calculateGhanaPAYEPesewas(chargeableWith);

    final int monthlyTaxSavings = max(0, taxWithout - taxWith);

    // Compound Growth
    final double monthlyRate = annualRate / 12.0;
    final int totalCashDeposited = cleanTier3 * totalMonths;

    double futureValDouble = 0;
    if (monthlyRate > 0) {
      futureValDouble = cleanTier3 *
          ((pow(1 + monthlyRate, totalMonths) - 1) / monthlyRate);
    } else {
      futureValDouble = totalCashDeposited.toDouble();
    }

    final int futureValuePesewas = futureValDouble.round();
    final int interestEarnedPesewas = max(0, futureValuePesewas - totalCashDeposited);

    // Build age breakdown
    final ageBreakdown = <AgeBreakdownPoint>[];
    double runningBalance = 0;
    int runningDeposits = 0;

    for (int i = 0; i <= yearsToRetirement; i++) {
      final age = cleanAge + i;
      if (i == 0) {
        ageBreakdown.add(AgeBreakdownPoint(
          age: age,
          totalDepositedPesewas: 0,
          totalBalancePesewas: 0,
          totalInterestPesewas: 0,
        ));
      } else {
        runningDeposits += cleanTier3 * 12;
        for (int m = 0; m < 12; m++) {
          runningBalance = (runningBalance + cleanTier3) * (1 + monthlyRate);
        }
        final balance = runningBalance.round();
        ageBreakdown.add(AgeBreakdownPoint(
          age: age,
          totalDepositedPesewas: runningDeposits,
          totalBalancePesewas: balance,
          totalInterestPesewas: max(0, balance - runningDeposits),
        ));
      }
    }

    return PensionCalculationResult(
      currentAge: cleanAge,
      retirementAge: retirementAge,
      yearsToRetirement: yearsToRetirement,
      basicSalaryPesewas: cleanBasic,
      tier3ContributionPesewas: cleanTier3,
      ssnitTier1Pesewas: ssnitTier1,
      maxTaxFreeAllowancePesewas: maxTaxFree,
      allowableTier3DeductionPesewas: allowableTier3,
      chargeableIncomeWithoutPesewas: chargeableWithout,
      taxWithoutPesewas: taxWithout,
      chargeableIncomeWithPesewas: chargeableWith,
      taxWithPesewas: taxWith,
      monthlyTaxSavingsPesewas: monthlyTaxSavings,
      totalCashDepositedPesewas: totalCashDeposited,
      futureValuePesewas: futureValuePesewas,
      interestEarnedPesewas: interestEarnedPesewas,
      ageBreakdown: ageBreakdown,
    );
  }
}

