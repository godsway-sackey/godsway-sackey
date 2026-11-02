import 'package:flutter/material.dart';
import 'package:gs_brand/gs_brand.dart';
import 'package:gs_ui/gs_ui.dart';
import '../data/shop_demo_store.dart';
import '../data/shop_models.dart';
import '../widgets/shop_logo.dart';
import '../widgets/shift_management_dialog.dart';
import 'finance_page.dart';

class HomePage extends StatelessWidget {
  const HomePage({
    super.key,
    required this.store,
    required this.onNavigateToTab,
  });

  final ShopDemoStore store;
  final ValueChanged<int> onNavigateToTab;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final dssItems = store.getDssActionItems();
        final recentSales = store.sales.reversed.take(5).toList();
        final shift = store.activeShift;

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Shop Banner / Profile Summary & Active Shift Pill
            GsPanel(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    children: [
                      ShopLogoDisplay(logoValue: store.shopLogo, size: 52),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              store.shopName,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: GsColors.ink,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${store.shopLocation} • ${store.shopPhone}',
                              style: const TextStyle(
                                fontSize: 13,
                                color: GsColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: GsColors.softTeal,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          store.currencyCode,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: GsColors.teal,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Divider(height: 1, color: GsColors.line),
                  const SizedBox(height: 10),
                  // Active Shift & Cash Drawer Status Banner
                  InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => showShiftManagementSheet(context, store),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: shift != null ? const Color(0xFFECFDF5) : const Color(0xFFFFFBEB),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: shift != null
                              ? GsColors.emerald.withValues(alpha: 0.3)
                              : const Color(0xFFF59E0B).withValues(alpha: 0.3),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            shift != null ? Icons.point_of_sale : Icons.schedule,
                            size: 18,
                            color: shift != null ? GsColors.emerald : const Color(0xFFD97706),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              shift != null
                                  ? '${shift.shiftNo} (${shift.cashierName}) • Drawer: ${store.formatCurrency(shift.expectedCashMinor)}'
                                  : 'No Cashier Shift Active • Tap to Start Shift',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: shift != null ? const Color(0xFF065F46) : const Color(0xFF92400E),
                              ),
                            ),
                          ),
                          const Icon(Icons.chevron_right, size: 18, color: GsColors.muted),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Today's Key Financial Overview
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Expanded(child: GsSectionTitle("Today's Overview")),
                TextButton.icon(
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    foregroundColor: GsColors.teal,
                  ),
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => FinancePage(store: store)),
                    );
                  },
                  icon: const Icon(Icons.account_balance_wallet_outlined, size: 16),
                  label: const Text('Cashbook', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                ),
              ],
            ),
            Row(
              children: [
                Expanded(
                  child: GsPanel(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.payments_outlined, size: 16, color: GsColors.emerald),
                            SizedBox(width: 4),
                            Text(
                              'Gross Sales',
                              style: TextStyle(fontSize: 12, color: GsColors.muted, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          store.formatCurrency(store.todaySalesMinor),
                          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: GsColors.ink),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${store.todaySalesCount} transactions',
                          style: const TextStyle(fontSize: 11, color: GsColors.emerald, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: GsPanel(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.inventory_2_outlined, size: 16, color: Color(0xFFD97706)),
                            SizedBox(width: 4),
                            Text(
                              'Low Stock Alert',
                              style: TextStyle(fontSize: 12, color: GsColors.muted, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${store.lowStockCount}',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: store.lowStockCount > 0 ? const Color(0xFFD97706) : GsColors.ink,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          store.lowStockCount > 0 ? 'Needs restock' : 'Stock healthy',
                          style: TextStyle(
                            fontSize: 11,
                            color: store.lowStockCount > 0 ? const Color(0xFFD97706) : GsColors.muted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            GsPanel(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.outbox_outlined, size: 18, color: GsColors.navActiveRed),
                      const SizedBox(width: 8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Today Expenses', style: TextStyle(fontSize: 11, color: GsColors.muted)),
                          Text(
                            store.formatCurrency(store.todayExpensesMinor),
                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: GsColors.navActiveRed),
                          ),
                        ],
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Icon(
                        Icons.savings_outlined,
                        size: 18,
                        color: store.todayNetCashFlowMinor >= 0 ? GsColors.emerald : GsColors.navActiveRed,
                      ),
                      const SizedBox(width: 8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Net Cash Flow', style: TextStyle(fontSize: 11, color: GsColors.muted)),
                          Text(
                            store.formatCurrency(store.todayNetCashFlowMinor),
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: store.todayNetCashFlowMinor >= 0 ? GsColors.emerald : GsColors.navActiveRed,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Quick Actions (2x2 Grid)
            const GsSectionTitle('Quick Actions'),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 54,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: GsColors.teal,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () => onNavigateToTab(1), // Sell Tab
                      icon: const Icon(Icons.point_of_sale, size: 20),
                      label: const Text(
                        'New Sale',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SizedBox(
                    height: 54,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: GsColors.ink,
                        side: const BorderSide(color: GsColors.line, width: 1.5),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () => onNavigateToTab(2), // Stock Tab
                      icon: const Icon(Icons.add_box_outlined, size: 20),
                      label: const Text(
                        'Stock In',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 54,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: GsColors.ink,
                        side: const BorderSide(color: GsColors.line, width: 1.5),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(builder: (_) => FinancePage(store: store)),
                        );
                      },
                      icon: const Icon(Icons.account_balance_wallet_outlined, size: 20, color: GsColors.navActiveRed),
                      label: const Text(
                        'Record Expense',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SizedBox(
                    height: 54,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: GsColors.ink,
                        side: const BorderSide(color: GsColors.line, width: 1.5),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () => showShiftManagementSheet(context, store),
                      icon: const Icon(Icons.meeting_room_outlined, size: 20, color: GsColors.teal),
                      label: const Text(
                        'Shift Drawer',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // DSS / Decision Support System Intelligence Cards
            if (dssItems.isNotEmpty) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: GsSectionTitle('Shop Intelligence (DSS)'),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: GsColors.softTeal,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '${dssItems.length} Insights',
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: GsColors.teal),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              ...dssItems.map((item) {
                Color borderClr;
                Color bgClr;
                IconData iconData;

                switch (item.severity) {
                  case DssSeverity.critical:
                    borderClr = GsColors.navActiveRed;
                    bgClr = const Color(0xFFFEF2F2);
                    iconData = Icons.error_outline;
                    break;
                  case DssSeverity.warning:
                    borderClr = const Color(0xFFF59E0B);
                    bgClr = const Color(0xFFFFFBEB);
                    iconData = Icons.warning_amber_rounded;
                    break;
                  case DssSeverity.opportunity:
                    borderClr = GsColors.emerald;
                    bgClr = const Color(0xFFECFDF5);
                    iconData = Icons.trending_up;
                    break;
                  case DssSeverity.info:
                    borderClr = GsColors.blue;
                    bgClr = const Color(0xFFEFF6FF);
                    iconData = Icons.lightbulb_outline;
                    break;
                }

                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: bgClr,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: borderClr.withValues(alpha: 0.4)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(iconData, size: 20, color: borderClr),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              item.title,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: GsColors.ink,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.8),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              item.category.label,
                              style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: borderClr),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        item.description,
                        style: const TextStyle(
                          fontSize: 13,
                          color: GsColors.ink,
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        height: 38,
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: borderClr,
                            side: BorderSide(color: borderClr, width: 1.2),
                            backgroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          onPressed: () {
                            if (item.category == DssCategory.shift) {
                              showShiftManagementSheet(context, store);
                            } else if (item.category == DssCategory.margin && item.targetTab == 0) {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(builder: (_) => FinancePage(store: store)),
                              );
                            } else {
                              onNavigateToTab(item.targetTab);
                            }
                          },
                          child: Text(
                            item.actionLabel,
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
              const SizedBox(height: 8),
            ],

            // Recent Counter Sales
            const GsSectionTitle('Recent Counter Transactions'),
            if (recentSales.isEmpty)
              const GsPanel(
                padding: EdgeInsets.all(20),
                child: Center(
                  child: Text(
                    'No sales recorded yet. Ring up a customer via the Sell tab.',
                    style: TextStyle(color: GsColors.muted, fontSize: 13),
                  ),
                ),
              )
            else
              GsPanel(
                padding: EdgeInsets.zero,
                child: ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: recentSales.length,
                  separatorBuilder: (_, __) => const Divider(height: 1, color: GsColors.line),
                  itemBuilder: (context, i) => _SaleListTile(sale: recentSales[i], store: store),
                ),
              ),

            // Scrollable bottom spacing and GsFooter inside scroll view
            const SizedBox(height: 24),
            const Center(
              child: Text(
                'Verify all cash reconciliations before close of business.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: GsColors.muted),
              ),
            ),
            const SizedBox(height: 16),
            const GsFooter(),
            const SizedBox(height: 16),
          ],
        );
      },
    );
  }
}

class _SaleListTile extends StatelessWidget {
  const _SaleListTile({required this.sale, required this.store});

  final SaleRecord sale;
  final ShopDemoStore store;

  @override
  Widget build(BuildContext context) {
    final linesDesc = sale.lines.map((l) => '${l.quantity}x ${l.itemName}').join(', ');
    final hour = sale.date.hour.toString().padLeft(2, '0');
    final min = sale.date.minute.toString().padLeft(2, '0');
    final timeStr = '$hour:$min';

    Color methodColor;
    switch (sale.paymentMethod) {
      case PaymentMethod.cash:
        methodColor = GsColors.emerald;
        break;
      case PaymentMethod.momo:
        methodColor = GsColors.teal;
        break;
      case PaymentMethod.credit:
        methodColor = GsColors.blue;
        break;
    }

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      title: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            sale.receiptNo,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
          ),
          Text(
            store.formatCurrency(sale.totalMinor),
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: GsColors.ink),
          ),
        ],
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 2),
          Text(
            linesDesc,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, color: GsColors.muted),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: methodColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  sale.paymentMethod.name.toUpperCase(),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: methodColor,
                  ),
                ),
              ),
              if (sale.customerName != null) ...[
                const SizedBox(width: 8),
                Text(
                  '• ${sale.customerName}',
                  style: const TextStyle(fontSize: 11, color: GsColors.muted),
                ),
              ],
              const Spacer(),
              Text(
                timeStr,
                style: const TextStyle(fontSize: 11, color: GsColors.muted),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
