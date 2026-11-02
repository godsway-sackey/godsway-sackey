import 'package:flutter_test/flutter_test.dart';
import 'package:soos_wealth/data/models.dart';
import 'package:soos_wealth/services/calculator_service.dart';

void main() {
  group('Wealth Calculator Engine Tests', () {
    test(
        'Ghana PAYE tax calculations accurately follow progressive GRA bands',
        () {
      // 0 to GH₵ 490 (49,000 pesewas) -> 0% tax
      expect(WealthCalculatorService.calculateGhanaPAYEPesewas(40000), 0);
      expect(WealthCalculatorService.calculateGhanaPAYEPesewas(49000), 0);

      // Next GH₵ 110 (11,000 pesewas) -> 5%
      // At GH₵ 600 (60,000 pesewas): 11,000 * 0.05 = 550 pesewas (GH₵ 5.50)
      expect(WealthCalculatorService.calculateGhanaPAYEPesewas(60000), 550);

      // At GH₵ 3,000 (300,000 pesewas):
      // Band 1 (490) = 0
      // Band 2 (110) = 5.50
      // Band 3 (130) = 13.00
      // Band 4 (2,270 @ 17.5%) = 397.25
      // Total = 415.75 cedis = 41,575 pesewas
      expect(WealthCalculatorService.calculateGhanaPAYEPesewas(300000), 41575);
    });

    test('Tier 3 pension tax relief caps exemption at 16.5% of basic salary',
        () {
      const basicSalary = 300000; // GH₵ 3,000.00
      // 16.5% of 3,000 = GH₵ 495.00 = 49,500 pesewas
      final res = WealthCalculatorService.calculatePension(
        currentAge: 35,
        basicSalaryPesewas: basicSalary,
        tier3ContributionPesewas: 49500,
      );

      expect(res.maxTaxFreeAllowancePesewas, 49500);
      expect(res.allowableTier3DeductionPesewas, 49500);
      // SSNIT Tier 1 (5.5% of 3,000 = GH₵ 165.00 = 16,500 pesewas)
      expect(res.ssnitTier1Pesewas, 16500);

      // Chargeable with Tier 3 = 300,000 - 16,500 - 49,500 = 234,000 pesewas (GH₵ 2,340)
      expect(res.chargeableIncomeWithPesewas, 234000);
      expect(res.monthlyTaxSavingsPesewas, greaterThan(0));
    });

    test(
        'Daily, Weekly, and Monthly frequencies respect annual assumptions (365, 52, 12)',
        () {
      // 1. Daily: GH₵ 20/day * 365 days * 10 years = 73,000 cedis = 7,300,000 pesewas
      final daily = WealthCalculatorService.calculateSusu(
        goal: SusuGoal.expandBusiness,
        years: 10,
        frequency: SusuFrequency.daily,
        dropPesewas: 2000,
      );
      expect(daily.totalCashDepositedPesewas, 7300000);
      expect(daily.futureValuePesewas, greaterThan(daily.totalCashDepositedPesewas));
      expect(daily.yearlyBreakdown.length, 11); // Year 0 to 10

      // 2. Weekly: GH₵ 100/week * 52 weeks * 10 years = 52,000 cedis = 5,200,000 pesewas
      final weekly = WealthCalculatorService.calculateSusu(
        goal: SusuGoal.expandBusiness,
        years: 10,
        frequency: SusuFrequency.weekly,
        dropPesewas: 10000,
      );
      expect(weekly.totalCashDepositedPesewas, 5200000);
      expect(weekly.futureValuePesewas, greaterThan(weekly.totalCashDepositedPesewas));

      // 3. Monthly: GH₵ 500/month * 12 months * 10 years = 60,000 cedis = 6,000,000 pesewas
      final monthly = WealthCalculatorService.calculateSusu(
        goal: SusuGoal.expandBusiness,
        years: 10,
        frequency: SusuFrequency.monthly,
        dropPesewas: 50000,
      );
      expect(monthly.totalCashDepositedPesewas, 6000000);
      expect(monthly.monthlyEquivalentPesewas, 50000);
      expect(monthly.futureValuePesewas, greaterThan(monthly.totalCashDepositedPesewas));
    });

    test('Compounding calculation respects customizable yield rate and up to 50 years', () {
      final res10 = WealthCalculatorService.calculateSusu(
        goal: SusuGoal.retirement,
        years: 10,
        frequency: SusuFrequency.monthly,
        dropPesewas: 10000,
        annualRate: 0.13,
      );
      final res50 = WealthCalculatorService.calculateSusu(
        goal: SusuGoal.retirement,
        years: 50,
        frequency: SusuFrequency.monthly,
        dropPesewas: 10000,
        annualRate: 0.13,
      );

      expect(res50.years, 50);
      expect(res50.futureValuePesewas, greaterThan(res10.futureValuePesewas));
      expect(res50.yearlyBreakdown.length, 51);
    });
  });
}
