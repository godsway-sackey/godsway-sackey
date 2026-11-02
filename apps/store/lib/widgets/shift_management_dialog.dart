import 'package:flutter/material.dart';
import 'package:gs_brand/gs_brand.dart';
import 'package:gs_ui/gs_ui.dart';
import '../data/shop_demo_store.dart';
import '../data/shop_models.dart';

/// Shows the Shift & Cash Drawer management dialog/sheet.
void showShiftManagementSheet(BuildContext context, ShopDemoStore store) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => ShiftManagementSheet(store: store),
  );
}

class ShiftManagementSheet extends StatefulWidget {
  const ShiftManagementSheet({super.key, required this.store});

  final ShopDemoStore store;

  @override
  State<ShiftManagementSheet> createState() => _ShiftManagementSheetState();
}

class _ShiftManagementSheetState extends State<ShiftManagementSheet> {
  int _currentTab = 0; // 0: Active / Start Shift, 1: Shift History

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        final shift = widget.store.activeShift;

        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.9,
          ),
          padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + bottomInset),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Top drag handle
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: GsColors.line,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Title bar
              Row(
                children: [
                  const Icon(Icons.point_of_sale, size: 24, color: GsColors.teal),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Shift & Cash Drawer',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: GsColors.ink),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 22, color: GsColors.muted),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Tab Selector
              SegmentedButton<int>(
                segments: [
                  ButtonSegment<int>(
                    value: 0,
                    label: Text(shift != null ? 'Active Shift' : 'Current Status'),
                    icon: const Icon(Icons.schedule, size: 18),
                  ),
                  ButtonSegment<int>(
                    value: 1,
                    label: Text('History (${widget.store.shiftHistory.length})'),
                    icon: const Icon(Icons.history, size: 18),
                  ),
                ],
                selected: {_currentTab},
                onSelectionChanged: (set) => setState(() => _currentTab = set.first),
                style: SegmentedButton.styleFrom(
                  selectedBackgroundColor: GsColors.softTeal,
                  selectedForegroundColor: GsColors.teal,
                ),
              ),
              const SizedBox(height: 16),

              Expanded(
                child: _currentTab == 0
                    ? (shift != null
                        ? _ActiveShiftView(store: widget.store, shift: shift)
                        : _NoShiftView(store: widget.store))
                    : _ShiftHistoryView(store: widget.store),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Active shift live view
class _ActiveShiftView extends StatelessWidget {
  const _ActiveShiftView({required this.store, required this.shift});

  final ShopDemoStore store;
  final ShiftRecord shift;

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: [
        // Status header
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFECFDF5),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: GsColors.emerald.withValues(alpha: 0.3)),
          ),
          child: Row(
            children: [
              const Icon(Icons.check_circle, size: 20, color: GsColors.emerald),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Shift ${shift.shiftNo} In Progress',
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: GsColors.ink),
                    ),
                    Text(
                      'Cashier: ${shift.cashierName} • Started ${_formatTime(shift.startTime)}',
                      style: const TextStyle(fontSize: 12, color: GsColors.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Live Drawer Cash Audit Panel
        GsPanel(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Live Cash Drawer Reconciliation',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: GsColors.ink),
              ),
              const SizedBox(height: 12),
              _drawerRow('Opening Cash Float', store.formatCurrency(shift.openingFloatMinor), isPositive: true),
              const Divider(height: 16, color: GsColors.line),
              _drawerRow('(+) Cash Sales (${shift.salesCount} txns)', store.formatCurrency(shift.cashSalesMinor), isPositive: true),
              if (shift.cashRepaymentsMinor > 0) ...[
                const SizedBox(height: 6),
                _drawerRow('(+) Debt Cash Repayments', store.formatCurrency(shift.cashRepaymentsMinor), isPositive: true),
              ],
              if (shift.otherCashIncomeMinor > 0) ...[
                const SizedBox(height: 6),
                _drawerRow('(+) Other Cash In', store.formatCurrency(shift.otherCashIncomeMinor), isPositive: true),
              ],
              if (shift.cashExpensesMinor > 0) ...[
                const SizedBox(height: 6),
                _drawerRow('(-) Drawer Cash Expenses / Drops', '-${store.formatCurrency(shift.cashExpensesMinor)}', isNegative: true),
              ],
              const Divider(height: 18, thickness: 1.5, color: GsColors.ink),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Expected Cash in Drawer',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: GsColors.ink),
                  ),
                  Text(
                    store.formatCurrency(shift.expectedCashMinor),
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: GsColors.emerald),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Auxiliary sales volume summary (MoMo & Credit)
        GsPanel(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('MoMo Sales', style: TextStyle(fontSize: 12, color: GsColors.muted)),
                    const SizedBox(height: 2),
                    Text(
                      store.formatCurrency(shift.momoSalesMinor),
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: GsColors.ink),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Credit Sales', style: TextStyle(fontSize: 12, color: GsColors.muted)),
                    const SizedBox(height: 2),
                    Text(
                      store.formatCurrency(shift.creditSalesMinor),
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: GsColors.ink),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Total Volume', style: TextStyle(fontSize: 12, color: GsColors.muted)),
                    const SizedBox(height: 2),
                    Text(
                      store.formatCurrency(shift.totalSalesVolumeMinor),
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: GsColors.blue),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Action Buttons
        Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 52,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: GsColors.ink,
                    side: const BorderSide(color: GsColors.line, width: 1.5),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () => _showCashDropDialog(context),
                  icon: const Icon(Icons.outbox, size: 20),
                  label: const Text('Cash Out / Drop', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: SizedBox(
                height: 52,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: GsColors.navActiveRed,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () => _showCloseShiftDialog(context),
                  icon: const Icon(Icons.check_circle_outline, size: 20),
                  label: const Text('Close Shift', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _drawerRow(String label, String value, {bool isPositive = false, bool isNegative = false}) {
    Color color = GsColors.ink;
    if (isNegative) color = GsColors.navActiveRed;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontSize: 13, color: GsColors.muted)),
        Text(
          value,
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: color),
        ),
      ],
    );
  }

  void _showCashDropDialog(BuildContext context) {
    final amountCtrl = TextEditingController();
    final reasonCtrl = TextEditingController();
    final payeeCtrl = TextEditingController();

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Drawer Cash Out / Drop'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Record cash disbursed directly from the drawer (e.g. paying delivery driver or petty cash).',
                style: TextStyle(fontSize: 13, color: GsColors.muted),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: amountCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: 'Amount to Take (${store.currencyCode})',
                  prefixText: '${store.currencySymbol} ',
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: reasonCtrl,
                decoration: const InputDecoration(
                  labelText: 'Reason for Cash Out',
                  hintText: 'e.g. Driver transport fee',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: payeeCtrl,
                decoration: const InputDecoration(
                  labelText: 'Paid To (Payee Name)',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: GsColors.teal,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              final raw = double.tryParse(amountCtrl.text.trim()) ?? 0;
              final reason = reasonCtrl.text.trim();
              if (raw <= 0 || reason.isEmpty) return;
              store.recordShiftCashOut(
                amountMinor: (raw * 100).round(),
                reason: reason,
                payee: payeeCtrl.text.trim(),
              );
              Navigator.of(ctx).pop();
            },
            child: const Text('Confirm Cash Out'),
          ),
        ],
      ),
    );
  }

  void _showCloseShiftDialog(BuildContext context) {
    final countCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    int? countedMinor;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final expected = shift.expectedCashMinor;
          int? variance;
          if (countedMinor != null) {
            variance = countedMinor! - expected;
          }

          return AlertDialog(
            title: const Text('End Shift & Reconcile'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Expected cash in drawer is ${store.formatCurrency(expected)}. Please physically count the cash.',
                    style: const TextStyle(fontSize: 13, color: GsColors.muted),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: countCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: 'Actual Counted Cash (${store.currencyCode})',
                      prefixText: '${store.currencySymbol} ',
                      border: const OutlineInputBorder(),
                    ),
                    onChanged: (val) {
                      final parsed = double.tryParse(val.trim());
                      setDialogState(() {
                        countedMinor = parsed != null ? (parsed * 100).round() : null;
                      });
                    },
                  ),
                  const SizedBox(height: 12),
                  if (variance != null) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: variance == 0
                            ? const Color(0xFFECFDF5)
                            : (variance < 0 ? const Color(0xFFFEF2F2) : const Color(0xFFEFF6FF)),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            variance == 0
                                ? Icons.check_circle
                                : (variance < 0 ? Icons.error_outline : Icons.info_outline),
                            color: variance == 0
                                ? GsColors.emerald
                                : (variance < 0 ? GsColors.navActiveRed : GsColors.blue),
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              variance == 0
                                  ? 'Drawer is Balanced (Exact match!)'
                                  : (variance < 0
                                      ? 'Cash Short: ${store.formatCurrency(variance.abs())} missing'
                                      : 'Cash Over: +${store.formatCurrency(variance)} excess'),
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                                color: variance == 0
                                    ? GsColors.emerald
                                    : (variance < 0 ? GsColors.navActiveRed : GsColors.blue),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  TextField(
                    controller: notesCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Handover Notes / Variance Reason',
                      hintText: 'e.g. Balanced handover to Evening attendant',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: GsColors.navActiveRed,
                  foregroundColor: Colors.white,
                ),
                onPressed: countedMinor == null
                    ? null
                    : () {
                        store.closeShift(
                          actualCashCountedMinor: countedMinor!,
                          notes: notesCtrl.text.trim(),
                        );
                        Navigator.of(ctx).pop();
                      },
                child: const Text('Finalize Close Shift'),
              ),
            ],
          );
        },
      ),
    );
  }

  static String _formatTime(DateTime dt) {
    final hour = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '$hour:$min';
  }
}

/// No active shift view with start shift action
class _NoShiftView extends StatefulWidget {
  const _NoShiftView({required this.store});

  final ShopDemoStore store;

  @override
  State<_NoShiftView> createState() => _NoShiftViewState();
}

class _NoShiftViewState extends State<_NoShiftView> {
  final _floatCtrl = TextEditingController(text: '50.00');
  final _notesCtrl = TextEditingController();

  @override
  void dispose() {
    _floatCtrl.disposeWidget();
    _notesCtrl.disposeWidget();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFFFFFBEB),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFF59E0B).withValues(alpha: 0.4)),
          ),
          child: const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.warning_amber_rounded, size: 24, color: Color(0xFFD97706)),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'No Active Cashier Shift',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: GsColors.ink),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Starting a cashier shift creates a trackable cash drawer session with your opening float. This enables strict accountability for counter cash.',
                      style: TextStyle(fontSize: 13, color: GsColors.ink, height: 1.3),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        const GsSectionTitle('Start New Shift'),
        TextField(
          controller: _floatCtrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: 'Opening Cash Float (${widget.store.currencyCode})',
            hintText: 'e.g. 50.00',
            prefixText: '${widget.store.currencySymbol} ',
            border: const OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _notesCtrl,
          decoration: const InputDecoration(
            labelText: 'Shift Notes (Optional)',
            hintText: 'e.g. Morning counter session',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 24),
        SizedBox(
          height: 56,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: GsColors.teal,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () {
              final raw = double.tryParse(_floatCtrl.text.trim()) ?? 0;
              widget.store.startShift(
                openingFloatMinor: (raw * 100).round(),
                notes: _notesCtrl.text.trim(),
              );
            },
            icon: const Icon(Icons.play_circle_outline, size: 22),
            label: const Text(
              'Open Drawer & Start Shift',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ],
    );
  }
}

extension on TextEditingController {
  void disposeWidget() => dispose();
}

/// Shift history view
class _ShiftHistoryView extends StatelessWidget {
  const _ShiftHistoryView({required this.store});

  final ShopDemoStore store;

  @override
  Widget build(BuildContext context) {
    final list = store.shiftHistory.reversed.toList();
    if (list.isEmpty) {
      return const Center(
        child: Text('No closed shift history recorded yet.', style: TextStyle(color: GsColors.muted)),
      );
    }

    return ListView.separated(
      itemCount: list.length,
      separatorBuilder: (_, __) => const Divider(height: 1, color: GsColors.line),
      itemBuilder: (context, i) {
        final shift = list[i];
        final variance = shift.varianceMinor ?? 0;
        final isBalanced = shift.isBalanced;

        return ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          title: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                shift.shiftNo,
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: isBalanced
                      ? const Color(0xFFECFDF5)
                      : (variance < 0 ? const Color(0xFFFEF2F2) : const Color(0xFFEFF6FF)),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  isBalanced
                      ? 'BALANCED'
                      : (variance < 0
                          ? 'SHORT -${store.formatCurrency(variance.abs())}'
                          : 'OVER +${store.formatCurrency(variance)}'),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: isBalanced
                        ? GsColors.emerald
                        : (variance < 0 ? GsColors.navActiveRed : GsColors.blue),
                  ),
                ),
              ),
            ],
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 3),
              Text(
                'Cashier: ${shift.cashierName} • ${_formatDateTime(shift.startTime)}',
                style: const TextStyle(fontSize: 12, color: GsColors.muted),
              ),
              const SizedBox(height: 3),
              Text(
                'Expected: ${store.formatCurrency(shift.expectedCashMinor)} | Counted: ${shift.actualCashCountedMinor != null ? store.formatCurrency(shift.actualCashCountedMinor!) : "-"} (${shift.salesCount} sales)',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: GsColors.ink),
              ),
              if (shift.notes.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  shift.notes,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11, fontStyle: FontStyle.italic, color: GsColors.muted),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  static String _formatDateTime(DateTime dt) {
    return '${dt.day}/${dt.month}/${dt.year} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }
}
