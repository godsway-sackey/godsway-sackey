import 'package:flutter_test/flutter_test.dart';
import 'package:soos_wealth/data/models.dart';
import 'package:soos_wealth/data/wealth_store.dart';

void main() {
  group('WealthStore Tests', () {
    test('initializes with susu mode and default goals', () {
      final store = WealthStore();
      expect(store.activeMode, WealthMode.susu);
      expect(store.susuYears, 10);
      expect(store.susuDropPesewas, 2000);
      expect(store.savedGoals.length, 2);
    });

    test('toggles mode and recalculates outputs', () {
      final store = WealthStore();
      store.setActiveMode(WealthMode.pension);
      expect(store.activeMode, WealthMode.pension);

      store.setPensionBasicSalary(500000); // GH₵ 5,000
      expect(store.pensionResult.basicSalaryPesewas, 500000);
      expect(store.pensionResult.monthlyTaxSavingsPesewas, greaterThan(0));
    });

    test('saves and deletes wealth goals', () {
      final store = WealthStore();
      final initialCount = store.savedGoals.length;
      store.saveCurrentGoal('New Accra Warehouse');
      expect(store.savedGoals.length, initialCount + 1);
      expect(store.savedGoals.first.title, 'New Accra Warehouse');

      final savedId = store.savedGoals.first.id;
      store.deleteGoal(savedId);
      expect(store.savedGoals.length, initialCount);
    });

    test('submits advisory inquiries and stores locally', () {
      final store = WealthStore();
      store.submitInquiry(
        fullName: 'Kofi Manu',
        phone: '0244123456',
        occupationOrEmployer: 'Kumasi Central Market Trader',
      );
      expect(store.inquiries.length, 1);
      expect(store.inquiries.first['fullName'], 'Kofi Manu');
    });
  });
}

