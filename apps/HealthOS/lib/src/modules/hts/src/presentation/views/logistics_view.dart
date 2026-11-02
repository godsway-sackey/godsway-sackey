import 'package:flutter/material.dart';
import '../../domain/hts_logistics.dart';
import '../../data/hts_repository.dart';
import '../../print/hts_print_templates.dart';
import '../widgets/hts_form_widgets.dart';

class LogisticsView extends StatefulWidget {
  final HtsRepository repository;
  final String facilityId;
  final String facilityName;
  final String currentWorkerName;

  const LogisticsView({
    super.key,
    required this.repository,
    required this.facilityId,
    required this.facilityName,
    required this.currentWorkerName,
  });

  @override
  State<LogisticsView> createState() => _LogisticsViewState();
}

class _LogisticsViewState extends State<LogisticsView> {
  List<HtsKitLot> _lots = [];
  List<HtsStockTransaction> _transactions = [];
  HtsMonthlyConsumption? _monthlyConsumption;
  bool _loading = true;
  int _selectedTab = 0; // 0 = Inventory & Lots, 1 = Monthly Consumption Register

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    final lots = await widget.repository.getKitLots(facilityId: widget.facilityId);
    final txs = await widget.repository.getStockTransactions(facilityId: widget.facilityId);
    final now = DateTime.now();
    final mc = await widget.repository.getMonthlyConsumption(
      facilityId: widget.facilityId,
      year: now.year,
      month: now.month,
    );
    if (mounted) {
      setState(() {
        _lots = lots;
        _transactions = txs;
        _monthlyConsumption = mc;
        _loading = false;
      });
    }
  }

  void _showAddStockModal(HtsKitLot lot) {
    final qtyCtrl = TextEditingController(text: '50');
    final reasonCtrl = TextEditingController(text: 'Periodic GHS medical stores replenishment');
    String kind = 'receipt';

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                top: 20,
                left: 16,
                right: 16,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Record Commodity Transaction',
                    style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  Text(
                    '${lot.displayName} (Lot ${lot.lotNumber})',
                    style: Theme.of(ctx).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    initialValue: kind,
                    decoration: const InputDecoration(labelText: 'Transaction Type', border: OutlineInputBorder()),
                    items: const [
                      DropdownMenuItem(value: 'receipt', child: Text('Receipt from District Stores (+)')),
                      DropdownMenuItem(value: 'adjustment_add', child: Text('Positive Inventory Count (+)')),
                      DropdownMenuItem(value: 'waste', child: Text('Damaged / Defective Kit (-)')),
                      DropdownMenuItem(value: 'expired', child: Text('Expired Kits Written Off (-)')),
                      DropdownMenuItem(value: 'transfers_out', child: Text('Transfer Out to Facility (-)')),
                    ],
                    onChanged: (v) {
                      if (v != null) setModalState(() => kind = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: qtyCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Quantity (Tests) *', border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: reasonCtrl,
                    decoration: const InputDecoration(labelText: 'Reason / Requisition Reference', border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 18),
                  FilledButton(
                    onPressed: () async {
                      final q = int.tryParse(qtyCtrl.text.trim()) ?? 0;
                      if (q <= 0) return;
                      final tx = HtsStockTransaction(
                        id: 'tx-adj-${DateTime.now().millisecondsSinceEpoch}',
                        facilityId: widget.facilityId,
                        lotId: lot.id,
                        kind: kind,
                        quantity: q,
                        reason: reasonCtrl.text.trim(),
                        authorisedBy: widget.currentWorkerName,
                        createdAt: DateTime.now(),
                      );
                      await widget.repository.recordStockTransaction(tx);
                      Navigator.of(ctx).pop();
                      await _loadData();
                    },
                    child: const Text('Save Stock Transaction'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showPrintConsumptionModal() {
    if (_monthlyConsumption == null) return;
    final html = HtsPrintTemplates.formatMonthlyConsumptionHtml(
      consumption: _monthlyConsumption!,
    );

    showDialog<void>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('Monthly Consumption Register Print Layout'),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('GHS Photographed Legacy-Compatible Commodity Layout:'),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: SelectableText(
                      html,
                      style: const TextStyle(fontFamily: 'monospace', fontSize: 11),
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Close'),
            ),
            FilledButton.icon(
              icon: const Icon(Icons.print),
              label: const Text('Simulate Print'),
              onPressed: () {
                Navigator.of(ctx).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Monthly Consumption Register sent to print.')),
                );
              },
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Logistics & Commodities',
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
                Text(
                  'FEFO batch tracking & monthly consumption register',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
            if (_selectedTab == 1)
              FilledButton.tonalIcon(
                onPressed: _showPrintConsumptionModal,
                icon: const Icon(Icons.print_outlined, size: 18),
                label: const Text('Print Register'),
              ),
          ],
        ),
        const SizedBox(height: 12),

        // Tab Selector
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 0, label: Text('Stock & Lots'), icon: Icon(Icons.inventory_2_outlined)),
              ButtonSegment(value: 1, label: Text('Monthly Register'), icon: Icon(Icons.table_chart_outlined)),
            ],
            selected: {_selectedTab},
            onSelectionChanged: (set) => setState(() => _selectedTab = set.first),
          ),
        ),
        const SizedBox(height: 14),

        if (_selectedTab == 0) ...[
          // Tab 0: Lots and inventory
          const HtsInfoBanner(
            message: 'First Expired, First Out (FEFO) rules automatically prioritise lots closest to expiry.',
            icon: Icons.timer_outlined,
          ),
          const SizedBox(height: 6),
          ..._lots.map((lot) {
            final isExpired = lot.isExpired;
            final isLow = lot.quantityOnHand < 20;

            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        Text(
                          lot.displayName,
                          style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: isExpired
                                ? Colors.red.shade100
                                : (isLow ? Colors.amber.shade100 : Colors.green.shade100),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '${lot.quantityOnHand} tests',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color: isExpired
                                  ? Colors.red.shade900
                                  : (isLow ? Colors.amber.shade900 : Colors.green.shade900),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Lot Number: ${lot.lotNumber}  •  Expires: ${lot.expiryDate.toIso8601String().split('T').first}',
                      style: theme.textTheme.bodySmall,
                    ),
                    Text(
                      'Location: ${lot.storageLocation}',
                      style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                    ),
                    const Divider(height: 16),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (lot.catalogueId == 'STANDARD_Q_HIV')
                          const Chip(
                            label: Text('Primary Screening', style: TextStyle(fontSize: 11)),
                            visualDensity: VisualDensity.compact,
                          )
                        else if (lot.catalogueId == 'ORAQUICK_HIV')
                          const Chip(
                            label: Text('Confirmatory A2', style: TextStyle(fontSize: 11)),
                            visualDensity: VisualDensity.compact,
                          )
                        else
                          const Chip(
                            label: Text('Tie-Breaker A3', style: TextStyle(fontSize: 11)),
                            visualDensity: VisualDensity.compact,
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () => _showAddStockModal(lot),
                        icon: const Icon(Icons.edit_note, size: 16),
                        label: const Text('Adjust / Receive Stock'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
          if (_transactions.isNotEmpty) ...[
            const HtsSectionTitle('Recent Commodity Ledger Entries', icon: Icons.receipt_long_outlined),
            ..._transactions.take(5).map((t) {
              return Card(
                margin: const EdgeInsets.only(bottom: 6),
                child: ListTile(
                  dense: true,
                  leading: Icon(
                    t.kind == 'receipt' ? Icons.add_circle_outline : Icons.remove_circle_outline,
                    color: t.kind == 'receipt' ? Colors.green : Colors.orange,
                  ),
                  title: Text('${t.kind.toUpperCase()}: ${t.quantity} test(s)'),
                  subtitle: Text(t.reason ?? t.lotId),
                  trailing: Text(
                    t.createdAt.toIso8601String().split('T').first,
                    style: const TextStyle(fontSize: 11),
                  ),
                ),
              );
            }),
          ],
        ] else ...[
          // Tab 1: Monthly Consumption Register
          if (_monthlyConsumption != null) ...[
            if (_monthlyConsumption!.hasDiscrepancies)
              const HtsGuardBanner(
                title: 'Discrepancy Detected in Physical Count',
                message:
                    'Discrepancy detected between recorded tests and physical closing stock. Investigate potential unrecorded tests, kit wastage or breakages.',
                icon: Icons.error_outline,
              ),

            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'October 2026 Monthly Consumption Summary',
                      style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Reporting Officer: ${_monthlyConsumption!.reportingWorker}  •  Status: ${_monthlyConsumption!.status.toUpperCase()}',
                      style: theme.textTheme.bodySmall,
                    ),
                    const Divider(height: 18),
                    ..._monthlyConsumption!.items.map((item) {
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: item.hasDiscrepancy ? Colors.red.shade50 : theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: item.hasDiscrepancy ? Colors.red.shade300 : theme.colorScheme.outlineVariant,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              item.displayName,
                              style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 6),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('Beginning Balance: ${item.beginningBalance}'),
                                Text('Received: +${item.received}'),
                              ],
                            ),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('Used in Testing: -${item.used}'),
                                Text('Loss / Waste: -${item.wastedDamagedExpired}'),
                              ],
                            ),
                            const Divider(height: 12),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('Calculated Closing: ${item.calculatedBalance}', style: const TextStyle(fontWeight: FontWeight.w600)),
                                Text('Physical Count: ${item.endingBalance}', style: const TextStyle(fontWeight: FontWeight.w600)),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              item.hasDiscrepancy
                                  ? 'Discrepancy: ${item.discrepancy} units discrepancy'
                                  : 'Balance Reconciled: 0 discrepancy',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: item.hasDiscrepancy ? Colors.red.shade900 : Colors.green.shade800,
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ),
          ],
        ],
      ],
    );
  }
}
