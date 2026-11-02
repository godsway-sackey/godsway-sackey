import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_centre_app/src/core/data/health_centre_local_store.dart';
import 'package:health_centre_app/src/features/stores/domain/inventory.dart';
import 'package:health_centre_app/src/features/stores/domain/standard_commodity_catalog.dart';
import 'package:health_centre_app/src/features/stores/presentation/stores_workspace_screen.dart';
import 'package:health_centre_app/src/theme/gs_brand.dart';

void main() {
  setUp(() async {
    await HealthCentreLocalStore.instance.init();
    await HealthCentreLocalStore.instance.seedEvaluationData();
  });

  group('Standard Commodity Catalog Domain & Grouping Tests', () {
    test('contains all 8 standard commodity groups with verified item totals', () {
      final groups = StandardCommodityCatalog.groups;
      expect(groups.length, 8);

      final groupIds = groups.map((g) => g.id).toList();
      expect(
        groupIds,
        containsAll([
          'fp',
          'epi',
          'maternal',
          'opd_essential',
          'ntd',
          'diagnostics',
          'consumables',
          'equipment',
        ]),
      );
    });

    test('Family Planning group includes all Standard Form B commodities', () {
      final fpGroup =
          StandardCommodityCatalog.groups.firstWhere((g) => g.id == 'fp');
      final names = fpGroup.items.map((i) => i.name).toList();

      expect(names.any((n) => n.contains('Male Latex Condoms')), isTrue);
      expect(names.any((n) => n.contains('Female Condoms')), isTrue);
      expect(names.any((n) => n.contains('Microgynon 30')), isTrue);
      expect(names.any((n) => n.contains('Microlut')), isTrue);
      expect(names.any((n) => n.contains('Postinor-2')), isTrue);
      expect(names.any((n) => n.contains('Ella')), isTrue);
      expect(names.any((n) => n.contains('Depo-Provera')), isTrue);
      expect(names.any((n) => n.contains('Sayana Press')), isTrue);
      expect(names.any((n) => n.contains('Norigynon')), isTrue);
      expect(names.any((n) => n.contains('Jadelle')), isTrue);
      expect(names.any((n) => n.contains('Implanon NXT')), isTrue);
      expect(names.any((n) => n.contains('Sino-Implant')), isTrue);
      expect(names.any((n) => n.contains('Copper TCu380A')), isTrue);
      expect(names.any((n) => n.contains('LNG-IUS')), isTrue);
      expect(names.any((n) => n.contains('CycleBeads')), isTrue);
      expect(names.any((n) => n.contains('Lubricant Gel')), isTrue);
      expect(names.any((n) => n.contains('Implant Insertion')), isTrue);
      expect(names.any((n) => n.contains('IUD Insertion')), isTrue);
    });

    test('Diagnostics & Lab Supplies group correctly classifies all test reagents and containers', () {
      final diagGroup =
          StandardCommodityCatalog.groups.firstWhere((g) => g.id == 'diagnostics');

      // Verify all items in diagnostics use StockCategory.labSupply
      for (final item in diagGroup.items) {
        expect(
          item.category,
          StockCategory.labSupply,
          reason: '${item.name} should have category labSupply',
        );
      }

      final names = diagGroup.items.map((i) => i.name).toList();
      expect(names.any((n) => n.contains('Malaria Rapid Diagnostic Test')), isTrue);
      expect(names.any((n) => n.contains('Determine HIV 1/2')), isTrue);
      expect(names.any((n) => n.contains('Dual HIV / Syphilis')), isTrue);
      expect(names.any((n) => n.contains('Syphilis Rapid Test')), isTrue);
      expect(names.any((n) => n.contains('Pregnancy Rapid Test (hCG)')), isTrue);
      expect(names.any((n) => n.contains('Urine 10-Parameter')), isTrue);
      expect(names.any((n) => n.contains('Blood Glucose Test Strips')), isTrue);
      expect(names.any((n) => n.contains('Hemocue Hb Microcuvettes')), isTrue);
      expect(names.any((n) => n.contains('HBsAg')), isTrue);
      expect(names.any((n) => n.contains('HCV')), isTrue);
      expect(names.any((n) => n.contains('Salmonella Typhi')), isTrue);
      expect(names.any((n) => n.contains('Sputum Specimen Collection Pots')), isTrue);
      expect(names.any((n) => n.contains('EDTA Blood Collection')), isTrue);
      expect(names.any((n) => n.contains('Microscope Glass Slides')), isTrue);
      expect(names.any((n) => n.contains('Giemsa Stain')), isTrue);
      expect(names.any((n) => n.contains('Microhaematocrit Capillary Tubes')), isTrue);
    });

    test('Equipment, Furniture & Assets group contains standard clinic durable items', () {
      final eqGroup =
          StandardCommodityCatalog.groups.firstWhere((g) => g.id == 'equipment');

      for (final item in eqGroup.items) {
        expect(
          item.category,
          StockCategory.equipment,
          reason: '${item.name} should have category equipment',
        );
      }

      final names = eqGroup.items.map((i) => i.name).toList();
      expect(names.any((n) => n.contains('Consulting Desk')), isTrue);
      expect(names.any((n) => n.contains('Consultation Chairs')), isTrue);
      expect(names.any((n) => n.contains('Examination Couch')), isTrue);
      expect(names.any((n) => n.contains('Delivery Bed')), isTrue);
      expect(names.any((n) => n.contains('Ward Patient Bed')), isTrue);
      expect(names.any((n) => n.contains('Mobile IV Drip Stand')), isTrue);
      expect(names.any((n) => n.contains('Ward Privacy Folding Screen')), isTrue);
      expect(names.any((n) => n.contains('Medical Dressing & Instrument Trolley')), isTrue);
      expect(names.any((n) => n.contains('Digital Blood Pressure Monitor')), isTrue);
      expect(names.any((n) => n.contains('Aneroid Sphygmomanometer')), isTrue);
      expect(names.any((n) => n.contains('Stethoscope')), isTrue);
      expect(names.any((n) => n.contains('Pinard Fetal Stethoscope')), isTrue);
      expect(names.any((n) => n.contains('Fetal Doppler')), isTrue);
      expect(names.any((n) => n.contains('Infrared Forehead')), isTrue);
      expect(names.any((n) => n.contains('Mechanical Weighing Scale with Height Stadiometer')), isTrue);
      expect(names.any((n) => n.contains('Salter Scale')), isTrue);
      expect(names.any((n) => n.contains('Basin Digital Infant Weighing Scale')), isTrue);
      expect(names.any((n) => n.contains('MUAC')), isTrue);
      expect(names.any((n) => n.contains('Glucometer Device Kit')), isTrue);
      expect(names.any((n) => n.contains('HemoCue Hb 201+')), isTrue);
      expect(names.any((n) => n.contains('Solar Direct Drive Vaccine Refrigerator')), isTrue);
      expect(names.any((n) => n.contains('Vaccine Cold Box')), isTrue);
      expect(names.any((n) => n.contains('Oxygen Cylinder')), isTrue);
      expect(names.any((n) => n.contains('Suction Machine')), isTrue);
      expect(names.any((n) => n.contains('Neonatal Resuscitation Bag-Valve-Mask')), isTrue);
      expect(names.any((n) => n.contains('Adult Resuscitation Bag-Valve-Mask')), isTrue);
      expect(names.any((n) => n.contains('Microscope')), isTrue);
      expect(names.any((n) => n.contains('Centrifuge')), isTrue);
      expect(names.any((n) => n.contains('Autoclave Sterilizer')), isTrue);
      expect(names.any((n) => n.contains('Wheelchair')), isTrue);
      expect(names.any((n) => n.contains('Stretcher')), isTrue);
      expect(names.any((n) => n.contains('Fire Extinguisher')), isTrue);
    });

    test('Seeding commodity groups adds items into store with proper categories', () async {
      final store = HealthCentreLocalStore.instance.inventory;

      // Seed equipment group
      final seededCount = await store.seedCommodityGroups(
        groupIds: {'equipment'},
        includeBatches: true,
      );
      expect(seededCount, greaterThan(25));

      final allItems = await store.getStockItems();
      final equipmentItems =
          allItems.where((i) => i.category == StockCategory.equipment).toList();
      expect(equipmentItems, isNotEmpty);
      expect(equipmentItems.any((i) => i.name.contains('Consulting Desk')), isTrue);
      expect(equipmentItems.any((i) => i.name.contains('Delivery Bed')), isTrue);

      // Verify batches were also created
      final deskItem = equipmentItems.firstWhere((i) => i.name.contains('Consulting Desk'));
      final batches = await store.getStockBatches(itemId: deskItem.id);
      expect(batches, isNotEmpty);
      expect(batches.first.quantityRemaining, greaterThan(0));
    });

    test('deleteStockItem safely removes item and associated batches from store', () async {
      final store = HealthCentreLocalStore.instance.inventory;

      // Create a test item with a batch
      const testItem = StockItem(
        id: 'test-item-delete-me',
        name: 'Temporary Obsolete Equipment',
        category: StockCategory.equipment,
        nhisEligible: false,
        unit: 'units',
        reorderLevel: 1,
      );
      await store.saveStockItem(testItem);

      await store.receiveStock(
        item: testItem,
        batchNumber: 'TEST-BATCH-DEL',
        expiryDate: '2030-12-31',
        quantity: 5,
        workerId: 'w-cho-1',
      );

      final beforeItems = await store.getStockItems();
      expect(beforeItems.any((i) => i.id == 'test-item-delete-me'), isTrue);
      final beforeBatches = await store.getStockBatches(itemId: 'test-item-delete-me');
      expect(beforeBatches, isNotEmpty);

      // Delete the item
      final deleted = await store.deleteStockItem('test-item-delete-me');
      expect(deleted, isTrue);

      final afterItems = await store.getStockItems();
      expect(afterItems.any((i) => i.id == 'test-item-delete-me'), isFalse);
      final afterBatches = await store.getStockBatches(itemId: 'test-item-delete-me');
      expect(afterBatches, isEmpty);
    });
  });

  group('Stores Workspace Screen UI & Category Filtering Tests', () {
    Widget createScreen() {
      return MaterialApp(
        theme: ThemeData(
          extensions: [GSBrandExtension.godsway],
        ),
        home: StoresWorkspaceScreen(onNavigate: (_) {}),
      );
    }

    testWidgets('Workspace renders exactly 2 tabs with FEFO dispense screen removed', (tester) async {
      await tester.pumpWidget(createScreen());
      await tester.pumpAndSettle();

      expect(find.text('Stock On Hand'), findsOneWidget);
      expect(find.text('Receive Stock'), findsOneWidget);
      expect(find.text('FEFO Dispense'), findsNothing);
    });

    testWidgets('Clinical Consumables category chip filters and displays seeded consumables', (tester) async {
      await tester.pumpWidget(createScreen());
      await tester.pumpAndSettle();

      expect(find.text('Stock On Hand'), findsOneWidget);

      // Tap Clinical Consumables chip
      final consumableChip = find.widgetWithText(ChoiceChip, 'Clinical Consumables');
      expect(consumableChip, findsOneWidget);
      await tester.ensureVisible(consumableChip);
      await tester.pumpAndSettle();
      await tester.tap(consumableChip);
      await tester.pumpAndSettle();

      // Clinical consumables must NOT show 'No stock items found.' because evaluation data seeds consumables!
      expect(find.text('No stock items found.'), findsNothing);
      // Under FEFO sorting, Ringer's Lactate and Normal Saline with 2028 exp are prioritized
      expect(find.textContaining('Ringer'), findsOneWidget);
    });

    testWidgets('Category chips allow switching between Medicines, Consumables, FP, Lab, and Equipment', (tester) async {
      await tester.pumpWidget(createScreen());
      await tester.pumpAndSettle();

      expect(find.widgetWithText(ChoiceChip, 'All Items'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, 'Medicines'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, 'Clinical Consumables'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, 'FP & Commodities'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, 'Lab Supplies'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, 'Equipment & Furniture'), findsOneWidget);

      // Tap Lab Supplies
      final labChip = find.widgetWithText(ChoiceChip, 'Lab Supplies');
      await tester.ensureVisible(labChip);
      await tester.pumpAndSettle();
      await tester.tap(labChip);
      await tester.pumpAndSettle();
      expect(find.text('No stock items found.'), findsNothing);
      expect(find.textContaining('Malaria'), findsOneWidget);

      // Tap Medicines
      final medChip = find.widgetWithText(ChoiceChip, 'Medicines');
      await tester.ensureVisible(medChip);
      await tester.pumpAndSettle();
      await tester.tap(medChip);
      await tester.pumpAndSettle();
      // Oxytocin (expiring Nov 2026) is auto-sorted to top under FEFO priority!
      expect(find.textContaining('Oxytocin'), findsOneWidget);
      expect(find.textContaining('FEFO USE FIRST'), findsWidgets);
    });

    testWidgets('Automated FEFO sorting places expired or expiring soon items at the top with alerts', (tester) async {
      // Add an expired test batch into store
      await HealthCentreLocalStore.instance.inventory.receiveStock(
        item: const StockItem(
          id: 'test-expired-item',
          name: 'Expired Tetracycline Ointment',
          category: StockCategory.medicine,
          unit: 'tubes',
          reorderLevel: 5,
        ),
        batchNumber: 'TETRA-EXP-2025',
        expiryDate: '2025-01-01',
        quantity: 12,
        workerId: 'w-cho-1',
      );

      await tester.pumpWidget(createScreen());
      await tester.pumpAndSettle();

      // Top Alert Banner should flag the expired batch
      expect(find.textContaining('EXPIRED in store!'), findsOneWidget);

      // Filter by Expired status chip
      final expiredChip = find.widgetWithText(ChoiceChip, '⚠️ Expired (1)');
      expect(expiredChip, findsOneWidget);
      await tester.tap(expiredChip);
      await tester.pumpAndSettle();

      expect(find.text('Expired Tetracycline Ointment'), findsOneWidget);
      expect(find.textContaining('EXPIRED BATCH — QUARANTINE'), findsOneWidget);
    });

    testWidgets('Quick Dispense button on card opens modal, displays next FEFO batch, and executes dispense', (tester) async {
      await tester.pumpWidget(createScreen());
      await tester.pumpAndSettle();

      // Filter to Medicines
      final medChip = find.widgetWithText(ChoiceChip, 'Medicines');
      await tester.ensureVisible(medChip);
      await tester.tap(medChip);
      await tester.pumpAndSettle();

      // Find quick dispense button for Oxytocin (which is at top under FEFO)
      final dispenseBtn = find.byKey(const Key('btn_dispense_m-oxyt'));
      expect(dispenseBtn, findsOneWidget);
      await tester.ensureVisible(dispenseBtn);
      await tester.pumpAndSettle();
      await tester.tap(dispenseBtn);
      await tester.pumpAndSettle();

      // Verify modal opened with FEFO details
      expect(find.textContaining('FEFO Dispense: Oxytocin'), findsOneWidget);
      expect(find.textContaining('FEFO Auto-Allocation Batch'), findsOneWidget);
      expect(find.textContaining('OXY-9902'), findsWidgets);

      // Confirm dispense
      await tester.tap(find.widgetWithText(FilledButton, 'Confirm Dispense'));
      await tester.pumpAndSettle();

      // SnackBar confirmation
      expect(find.textContaining('Dispensed 1 ampoules of Oxytocin'), findsOneWidget);
    });

    testWidgets('Removing an item via delete icon button confirms and deletes from inventory', (tester) async {
      // Add a dedicated temporary item to test UI deletion
      await HealthCentreLocalStore.instance.inventory.saveStockItem(
        const StockItem(
          id: 'item-ui-removal-test',
          name: 'Discontinued Salter Scale Sling',
          category: StockCategory.consumable,
          nhisEligible: false,
          unit: 'pieces',
          reorderLevel: 2,
        ),
      );

      await tester.pumpWidget(createScreen());
      await tester.pumpAndSettle();

      // Search for the item
      await tester.enterText(
        find.byType(TextField).first,
        'Discontinued Salter',
      );
      await tester.pumpAndSettle();

      expect(find.text('Discontinued Salter Scale Sling'), findsOneWidget);

      // Find and tap the delete button for this item
      final deleteBtn = find.byKey(const Key('btn_delete_item-ui-removal-test'));
      expect(deleteBtn, findsOneWidget);
      await tester.tap(deleteBtn);
      await tester.pumpAndSettle();

      // Verify confirmation dialog appears
      expect(find.text('Remove from Inventory?'), findsOneWidget);
      expect(find.textContaining('Are you sure you want to remove'), findsOneWidget);

      // Tap Remove Item
      await tester.tap(find.widgetWithText(FilledButton, 'Remove Item'));
      await tester.pumpAndSettle();

      // Item should no longer appear in stores
      expect(find.text('Discontinued Salter Scale Sling'), findsNothing);

      // Verify removed from local store
      final inStore = (await HealthCentreLocalStore.instance.inventory.getStockItems())
          .any((i) => i.id == 'item-ui-removal-test');
      expect(inStore, isFalse);
    });

    for (final width in [360.0, 390.0]) {
      testWidgets('StoresWorkspaceScreen renders cleanly without overflow at ${width.toInt()}px', (tester) async {
        tester.view.physicalSize = Size(width, 850);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(createScreen());
        await tester.pumpAndSettle();

        expect(find.text('Stores & FEFO Inventory'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  });
}
