import 'package:flutter_test/flutter_test.dart';
import 'package:health_centre_app/src/core/data/health_centre_local_store.dart';
import 'package:health_centre_app/src/features/settings/domain/facility_lab.dart';
import 'package:health_centre_app/src/features/finance/domain/finance.dart';
import 'package:health_centre_app/src/features/stores/domain/inventory.dart';

void main() {
  group('Health Centre Facility Laboratory & Internal Charges', () {
    setUp(() async {
      await HealthCentreLocalStore.instance.seedEvaluationData();
    });

    test('loads default facility lab tests with non-NHIS and internal charges', () async {
      final tests = await HealthCentreLocalStore.instance.getFacilityLabs();
      expect(tests.length, greaterThanOrEqualTo(10));

      final hcg = tests.firstWhere((t) => t.id == 'lab-hcg');
      expect(hcg.isNhisCovered, isFalse);
      expect(hcg.internalChargeGhs, greaterThan(0));

      final widal = tests.firstWhere((t) => t.id == 'lab-widal');
      expect(widal.isNhisCovered, isFalse);

      final rdt = tests.firstWhere((t) => t.id == 'lab-mrdt');
      expect(rdt.isNhisCovered, isTrue);
    });

    test('adds and updates custom facility lab test with internal charge', () async {
      const customTest = FacilityLabTest(
        id: 'lab-custom-001',
        name: 'Rapid Syphilis Screen (TPHA)',
        category: 'Serology / STI',
        specimen: 'Capillary Whole Blood',
        internalChargeGhs: 25.0,
        isNhisCovered: false,
        nhisTariffGhs: 0.0,
      );

      await HealthCentreLocalStore.instance.saveFacilityLab(customTest);
      final allLabs = await HealthCentreLocalStore.instance.getFacilityLabs();
      final retrieved = allLabs.firstWhere((t) => t.id == 'lab-custom-001');
      expect(retrieved.name, 'Rapid Syphilis Screen (TPHA)');
      expect(retrieved.internalChargeGhs, 25.0);

      // Update internal fee
      final updated = retrieved.copyWith(internalChargeGhs: 30.0);
      await HealthCentreLocalStore.instance.saveFacilityLab(updated);

      final allLabsAfter = await HealthCentreLocalStore.instance.getFacilityLabs();
      final afterUpdate = allLabsAfter.firstWhere((t) => t.id == 'lab-custom-001');
      expect(afterUpdate.internalChargeGhs, 30.0);
    });
  });

  group('Health Centre Finance & Cash Flow Module', () {
    setUp(() async {
      await HealthCentreLocalStore.instance.seedEvaluationData();
    });

    test('computes cashflow summary and aggregates income & expenditures', () async {
      final repo = HealthCentreLocalStore.instance.finance;
      final txs = await repo.getTransactions();
      expect(txs.isNotEmpty, isTrue);

      final summary = await repo.getSummary();
      expect(summary.totalIncomeGhs, greaterThan(0));
      expect(summary.totalExpenditureGhs, greaterThan(0));
      expect(summary.netBalanceGhs, summary.totalIncomeGhs - summary.totalExpenditureGhs);
      expect(summary.nhisCashGhs, greaterThan(0));
      expect(summary.igfCashGhs, greaterThan(0));
      expect(summary.donationsGhs, greaterThanOrEqualTo(0));
    });

    test('records income and disbursement transactions and exports CSV', () async {
      final repo = HealthCentreLocalStore.instance.finance;
      final income = FinanceTransaction(
        id: 'ft-test-in',
        date: DateTime.now(),
        type: FinanceType.income,
        category: FinanceCategory.igfUserFees,
        amountGhs: 75.0,
        paymentMethod: PaymentMethod.cash,
        payerOrPayee: 'Patient Private Co-Pay',
        description: 'Payment for non-NHIS rapid diagnostics and dressings',
        recordedBy: 'Facility In-Charge',
        recordedAt: DateTime.now(),
      );
      await repo.recordTransaction(income);

      final disbursement = FinanceTransaction(
        id: 'ft-test-out',
        date: DateTime.now(),
        type: FinanceType.expenditure,
        category: FinanceCategory.consumablesProcurement,
        amountGhs: 120.0,
        paymentMethod: PaymentMethod.momo,
        payerOrPayee: 'Local Medical Supplies Co.',
        description: 'Purchase of disposable nitrile examination gloves',
        recordedBy: 'Facility In-Charge',
        recordedAt: DateTime.now(),
      );
      await repo.recordTransaction(disbursement);

      final allTxs = await repo.getTransactions();
      expect(allTxs.any((t) => t.id == 'ft-test-in'), isTrue);
      expect(allTxs.any((t) => t.id == 'ft-test-out'), isTrue);

      final csv = await repo.exportTransactionsCsv();
      expect(csv, contains('"Transaction ID"'));
      expect(csv, contains('"Amount (GHS)"'));
      expect(csv, contains('ft-test-in'));
      expect(csv, contains('ft-test-out'));
      expect(csv, contains('Purchase of disposable nitrile examination gloves'));
    });
  });

  group('Health Centre Stores Curated Formulary & Consumables Catalog', () {
    setUp(() async {
      await HealthCentreLocalStore.instance.seedEvaluationData();
    });

    test('contains comprehensive essential medicines, consumables, and commodities', () async {
      final items = await HealthCentreLocalStore.instance.inventory.getStockItems();
      expect(items.length, greaterThanOrEqualTo(45));

      // Essential Medicines
      expect(items.any((i) => i.name.contains('Artemether-Lumefantrine')), isTrue);
      expect(items.any((i) => i.name.contains('Amoxicillin')), isTrue);
      expect(items.any((i) => i.name.contains('Paracetamol')), isTrue);
      expect(items.any((i) => i.name.contains('Oral Rehydration Salts')), isTrue);

      // Clinical Consumables
      expect(items.any((i) => i.name.contains('Examination Gloves')), isTrue);
      expect(items.any((i) => i.name.contains('Gauze')), isTrue);
      expect(items.any((i) => i.name.contains('Absorbent Cotton Wool')), isTrue);
      expect(items.any((i) => i.name.contains('Syringes')), isTrue);
      expect(items.any((i) => i.name.contains('IV Cannula')), isTrue);
      expect(items.any((i) => i.name.contains('Safety Sharps Disposal Box')), isTrue);

      // Programme Commodities
      expect(items.any((i) => i.name.contains('Rapid Diagnostic Test')), isTrue);
      expect(items.any((i) => i.name.contains('Insecticidal Nets')), isTrue);
    });

    test('can add and edit stock item details', () async {
      final repo = HealthCentreLocalStore.instance.inventory;
      const newItem = StockItem(
        id: 'item-custom-test',
        name: 'Digital Oral Thermometer',
        category: StockCategory.consumable,
        nhisEligible: false,
        unit: 'pieces',
        reorderLevel: 5,
      );
      await repo.saveStockItem(newItem);

      final retrieved = (await repo.getStockItems()).firstWhere((i) => i.id == 'item-custom-test');
      expect(retrieved.name, 'Digital Oral Thermometer');
      expect(retrieved.reorderLevel, 5);

      // Edit item details
      final updated = StockItem(
        id: retrieved.id,
        name: 'Digital Oral / Axillary Thermometer',
        category: retrieved.category,
        nhisEligible: true,
        unit: 'pieces',
        reorderLevel: 10,
      );
      await repo.saveStockItem(updated);

      final afterUpdate = (await repo.getStockItems()).firstWhere((i) => i.id == 'item-custom-test');
      expect(afterUpdate.name, 'Digital Oral / Axillary Thermometer');
      expect(afterUpdate.nhisEligible, isTrue);
      expect(afterUpdate.reorderLevel, 10);
    });
  });

  group('Health Centre NHIS Claims Line-List XML & CSV Export', () {
    setUp(() async {
      await HealthCentreLocalStore.instance.seedEvaluationData();
    });

    test('exports claims line-list CSV with valid headers and data', () async {
      final csv = await HealthCentreLocalStore.instance.nhisClaims.exportClaimLineListCsv();
      expect(csv, contains('"claim_id"'));
      expect(csv, contains('"nhis_number"'));
      expect(csv, contains('"ccc_number"'));
      expect(csv, contains('clm-'));
    });

    test('exports validated electronic claims XML in NHIA Claim-it format', () async {
      final xml = await HealthCentreLocalStore.instance.nhisClaims.exportClaimLineListXml(validatedOnly: true);
      expect(xml, contains('<?xml version="1.0" encoding="UTF-8"?>'));
      expect(xml, contains('<claimBatch'));
      expect(xml, contains('<batchHeader>'));
      expect(xml, contains('<claims>'));
      expect(xml, contains('<claim id="'));
      expect(xml, contains('<claimCheckCode>CCC-'));
      expect(xml, contains('<nhisNumber>NHIS-'));
      expect(xml, contains('<claimTotalGhs>'));
      expect(xml, contains('</claimBatch>'));
    });
  });
}
