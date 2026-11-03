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

        void openCashbook() {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => FinancePage(store: store),
            ),
          );
        }

        return ListView(
          key: const Key('store_grouped_home'),
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 740),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(8, 0, 8, 18),
                      child: Row(
                        children: [
                          ShopLogoDisplay(logoValue: store.shopLogo, size: 44),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  store.shopName,
                                  style: Theme.of(context).textTheme.titleLarge,
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '${store.shopLocation} • ${store.shopPhone} • ${store.currencyCode}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: GsColors.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8),
                      child: Text(
                        "Today's Overview",
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                      ),
                    ),
                    const SizedBox(height: 12),
                    GsWorkstationGroup(
                      children: [
                        GsWorkstationRow(
                          key: const Key('store_shift_status'),
                          icon: Icons.point_of_sale_outlined,
                          label: 'Cashier Shift',
                          description: shift == null
                              ? 'No active shift • Tap to manage'
                              : '${shift.shiftNo} • ${shift.cashierName} • Drawer: ${store.formatCurrency(shift.expectedCashMinor)}',
                          value: shift == null ? 'Not opened' : 'Active',
                          onTap: () => showShiftManagementSheet(context, store),
                        ),
                        GsWorkstationRow(
                          icon: Icons.payments_outlined,
                          label: 'Gross Sales',
                          value: store.formatCurrency(store.todaySalesMinor),
                          description: '${store.todaySalesCount} transactions today',
                          onTap: openCashbook,
                        ),
                        GsWorkstationRow(
                          icon: Icons.inventory_2_outlined,
                          label: 'Low Stock Alert',
                          value: '${store.lowStockCount}',
                          description: store.lowStockCount > 0
                              ? 'Items require restocking'
                              : 'No low-stock items',
                          onTap: () => onNavigateToTab(2),
                        ),
                        GsWorkstationRow(
                          icon: Icons.outbox_outlined,
                          label: 'Today Expenses',
                          value: store.formatCurrency(store.todayExpensesMinor),
                          onTap: openCashbook,
                        ),
                        GsWorkstationRow(
                          icon: Icons.savings_outlined,
                          label: 'Net Cash Flow',
                          value: store.formatCurrency(store.todayNetCashFlowMinor),
                          onTap: openCashbook,
                        ),
                      ],
                    ),
                    const SizedBox(height: 26),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8),
                      child: Text(
                        'Quick Actions',
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                      ),
                    ),
                    const SizedBox(height: 12),
                    GsWorkstationShortcuts(
                      actions: [
                        GsWorkstationAction(
                          key: const Key('store_quick_sale'),
                          icon: Icons.point_of_sale_outlined,
                          label: 'New Sale',
                          onTap: () => onNavigateToTab(1),
                        ),
                        GsWorkstationAction(
                          key: const Key('store_quick_stock'),
                          icon: Icons.inventory_2_outlined,
                          label: 'Stock In',
                          onTap: () => onNavigateToTab(2),
                        ),
                        GsWorkstationAction(
                          key: const Key('store_quick_cashbook'),
                          icon: Icons.account_balance_wallet_outlined,
                          label: 'Cashbook',
                          onTap: openCashbook,
                        ),
                        GsWorkstationAction(
                          key: const Key('store_quick_shift'),
                          icon: Icons.receipt_long_outlined,
                          label: 'Shift Drawer',
                          onTap: () => showShiftManagementSheet(context, store),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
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
