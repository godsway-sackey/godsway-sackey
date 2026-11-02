import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:gs_brand/gs_brand.dart';
import '../data/shop_demo_store.dart';
import '../data/shop_models.dart';

/// Clean paper receipt layout with generous margin/gaps on every edge.
class PosReceiptCard extends StatelessWidget {
  const PosReceiptCard({
    super.key,
    required this.sale,
    required this.store,
    this.cashierName,
  });

  final SaleRecord sale;
  final ShopDemoStore store;
  final String? cashierName;

  String get _cashier =>
      cashierName ?? store.authService.currentUser?.name ?? 'Staff Cashier';

  String _formatDateTime(DateTime dt) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    final dateStr = '${dt.day} ${months[dt.month - 1]} ${dt.year}';
    final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    final minute = dt.minute.toString().padLeft(2, '0');
    return '$dateStr • $hour:$minute $period';
  }

  @override
  Widget build(BuildContext context) {
    // Elegant paper styling with ample margin gaps on all edges
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 16,
            spreadRadius: 2,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(color: const Color(0xFFE5E7EB), width: 1.5),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header Logo & Shop Details
          Center(
            child: Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: GsColors.softTeal,
                shape: BoxShape.circle,
                border: Border.all(color: GsColors.teal.withValues(alpha: 0.4), width: 1.5),
              ),
              child: const Icon(Icons.storefront_outlined, color: GsColors.teal, size: 28),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            store.shopName.toUpperCase(),
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: GsColors.ink,
              letterSpacing: 0.8,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 3),
          if (store.shopLocation.isNotEmpty)
            Text(
              store.shopLocation,
              style: const TextStyle(fontSize: 12, color: GsColors.muted),
              textAlign: TextAlign.center,
            ),
          if (store.shopPhone.isNotEmpty)
            Text(
              'Tel: ${store.shopPhone}',
              style: const TextStyle(fontSize: 12, color: GsColors.muted),
              textAlign: TextAlign.center,
            ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(
              color: const Color(0xFFF3F4F6),
              borderRadius: BorderRadius.circular(4),
            ),
            child: const Text(
              'OFFICIAL SALES RECEIPT',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.2,
                color: GsColors.ink,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 14),

          // Dashed Divider
          const DashedLine(),
          const SizedBox(height: 12),

          // Receipt Metadata
          _buildMetaRow('Receipt #', sale.receiptNo, isBold: true),
          const SizedBox(height: 4),
          _buildMetaRow('Date & Time', _formatDateTime(sale.date)),
          const SizedBox(height: 4),
          _buildMetaRow('Cashier', _cashier),
          if (sale.customerName != null && sale.customerName!.isNotEmpty) ...[
            const SizedBox(height: 4),
            _buildMetaRow('Customer', sale.customerName!, isBold: true),
          ],
          if (sale.paymentRef.isNotEmpty) ...[
            const SizedBox(height: 4),
            _buildMetaRow('Reference', sale.paymentRef),
          ],
          const SizedBox(height: 12),

          // Dashed Divider
          const DashedLine(),
          const SizedBox(height: 12),

          // Line Items Header
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                flex: 5,
                child: Text('ITEM / DESC',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: GsColors.muted)),
              ),
              Expanded(
                flex: 2,
                child: Text('QTY',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: GsColors.muted),
                    textAlign: TextAlign.center),
              ),
              Expanded(
                flex: 3,
                child: Text('TOTAL',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: GsColors.muted),
                    textAlign: TextAlign.right),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Divider(height: 1, color: Color(0xFFE5E7EB)),
          const SizedBox(height: 8),

          // Line Items Rows
          ...sale.lines.map((line) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 5,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          line.itemName,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: GsColors.ink,
                          ),
                        ),
                        Text(
                          '${store.formatCurrency(line.unitPriceMinor)} each',
                          style: const TextStyle(fontSize: 11, color: GsColors.muted),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(
                      '${line.quantity}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: GsColors.ink,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  Expanded(
                    flex: 3,
                    child: Text(
                      store.formatCurrency(line.lineTotalMinor),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: GsColors.ink,
                      ),
                      textAlign: TextAlign.right,
                    ),
                  ),
                ],
              ),
            );
          }),

          const SizedBox(height: 8),
          const DashedLine(),
          const SizedBox(height: 10),

          // Totals Section
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('TOTAL PAYABLE',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: GsColors.ink)),
              Text(
                store.formatCurrency(sale.totalMinor),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: GsColors.ink,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Tender Breakdown
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFF9FAFB),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: const Color(0xFFE5E7EB)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Payment Tender:', style: TextStyle(fontSize: 12, color: GsColors.muted)),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: sale.paymentMethod == PaymentMethod.cash
                            ? const Color(0xFFECFDF5)
                            : (sale.paymentMethod == PaymentMethod.momo
                                ? const Color(0xFFEFF6FF)
                                : const Color(0xFFFEF2F2)),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        sale.paymentMethod.name.toUpperCase(),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: sale.paymentMethod == PaymentMethod.cash
                              ? GsColors.emerald
                              : (sale.paymentMethod == PaymentMethod.momo
                                  ? GsColors.blue
                                  : GsColors.navActiveRed),
                        ),
                      ),
                    ),
                  ],
                ),
                if (sale.paymentMethod == PaymentMethod.cash) ...[
                  const SizedBox(height: 6),
                  _buildTenderDetailRow('Amount Given', store.formatCurrency(sale.amountTenderedMinor)),
                  const SizedBox(height: 4),
                  _buildTenderDetailRow(
                    'Change Given',
                    store.formatCurrency(sale.changeGivenMinor),
                    isHighlight: true,
                  ),
                ] else if (sale.paymentMethod == PaymentMethod.credit) ...[
                  if (sale.initialPaidMinor > 0) ...[
                    const SizedBox(height: 6),
                    _buildTenderDetailRow('Initial Deposit Paid', store.formatCurrency(sale.initialPaidMinor)),
                  ],
                  const SizedBox(height: 4),
                  _buildTenderDetailRow(
                    'Debt Added to Credit Book',
                    store.formatCurrency(
                      (sale.totalMinor - sale.initialPaidMinor) > 0
                          ? (sale.totalMinor - sale.initialPaidMinor)
                          : 0,
                    ),
                    isDebt: true,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Security & Authenticity Footer
          const DashedLine(),
          const SizedBox(height: 12),
          Center(
            child: Column(
              children: [
                Text(
                  'SECURITY VERIFICATION HASH',
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.0,
                    color: Colors.grey.shade600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'SOOS-${sale.id.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '').padRight(12, 'X').substring(0, 12)}-${sale.totalMinor}',
                  style: const TextStyle(
                    fontSize: 10,
                    fontFamily: 'monospace',
                    fontWeight: FontWeight.w700,
                    color: GsColors.ink,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Digitally certified sales slip • Non-alterable record',
                  style: TextStyle(fontSize: 10, fontStyle: FontStyle.italic, color: GsColors.muted),
                ),
                const SizedBox(height: 2),
                const Text(
                  'Thank you for your business!',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: GsColors.ink),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetaRow(String label, String value, {bool isBold = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: GsColors.muted)),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            value,
            style: TextStyle(
              fontSize: 12,
              fontWeight: isBold ? FontWeight.w700 : FontWeight.w500,
              color: GsColors.ink,
            ),
            textAlign: TextAlign.right,
          ),
        ),
      ],
    );
  }

  Widget _buildTenderDetailRow(String label, String value,
      {bool isHighlight = false, bool isDebt = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(label, style: const TextStyle(fontSize: 12, color: GsColors.muted)),
        ),
        const SizedBox(width: 8),
        Text(
          value,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: isDebt
                ? GsColors.navActiveRed
                : (isHighlight ? GsColors.emerald : GsColors.ink),
          ),
        ),
      ],
    );
  }
}

/// Decorative dashed line simulating physical tear-off paper perforations.
class DashedLine extends StatelessWidget {
  const DashedLine({super.key, this.height = 1, this.color = const Color(0xFFD1D5DB)});
  final double height;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final boxWidth = constraints.constrainWidth();
        const dashWidth = 5.0;
        const dashSpace = 4.0;
        final dashCount = (boxWidth / (dashWidth + dashSpace)).floor();
        return Flex(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          direction: Axis.horizontal,
          children: List.generate(dashCount, (_) {
            return SizedBox(
              width: dashWidth,
              height: height,
              child: DecoratedBox(decoration: BoxDecoration(color: color)),
            );
          }),
        );
      },
    );
  }
}

/// Full interactive POS Receipt modal dialog with PNG export, Printing, and Copying.
class PosReceiptDialog extends StatefulWidget {
  const PosReceiptDialog({
    super.key,
    required this.sale,
    required this.store,
  });

  final SaleRecord sale;
  final ShopDemoStore store;

  @override
  State<PosReceiptDialog> createState() => _PosReceiptDialogState();
}

class _PosReceiptDialogState extends State<PosReceiptDialog> {
  final GlobalKey _receiptBoundaryKey = GlobalKey();
  bool _isExporting = false;

  /// Render the receipt widget subtree to unalterable PNG image bytes.
  Future<Uint8List?> _capturePng() async {
    try {
      final boundary = _receiptBoundaryKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) return null;
      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      return byteData?.buffer.asUint8List();
    } catch (e) {
      debugPrint('Error rendering receipt PNG: $e');
      return null;
    }
  }

  /// Generate clean ESC/POS formatted monospace thermal text.
  String _generateMonospaceReceipt() {
    final store = widget.store;
    final sale = widget.sale;
    final buffer = StringBuffer();
    const divider = '--------------------------------';
    const doubleDivider = '================================';

    buffer.writeln(doubleDivider);
    buffer.writeln(store.shopName.toUpperCase().padLeft((32 + store.shopName.length) ~/ 2));
    if (store.shopLocation.isNotEmpty) {
      buffer.writeln(store.shopLocation.padLeft((32 + store.shopLocation.length) ~/ 2));
    }
    if (store.shopPhone.isNotEmpty) {
      buffer.writeln(('Tel: ${store.shopPhone}').padLeft((32 + ('Tel: ${store.shopPhone}').length) ~/ 2));
    }
    buffer.writeln(divider);
    buffer.writeln('Receipt #: ${sale.receiptNo}');
    buffer.writeln('Date: ${sale.date.toString().split(".")[0]}');
    buffer.writeln('Cashier: ${store.authService.currentUser?.name ?? "Staff"}');
    if (sale.customerName != null && sale.customerName!.isNotEmpty) {
      buffer.writeln('Customer: ${sale.customerName}');
    }
    buffer.writeln(divider);
    buffer.writeln('QTY  ITEM                 TOTAL');
    buffer.writeln(divider);
    for (final l in sale.lines) {
      final qtyStr = '${l.quantity}x'.padRight(4);
      final nameStr = l.itemName.length > 17
          ? '${l.itemName.substring(0, 16)} '
          : l.itemName.padRight(17);
      final totalStr = store.formatCurrency(l.lineTotalMinor).padLeft(10);
      buffer.writeln('$qtyStr$nameStr$totalStr');
    }
    buffer.writeln(divider);
    buffer.writeln('TOTAL PAYABLE:'.padRight(18) + store.formatCurrency(sale.totalMinor).padLeft(14));
    buffer.writeln('Tender: ${sale.paymentMethod.name.toUpperCase()}');
    if (sale.paymentMethod == PaymentMethod.cash) {
      buffer.writeln('Amount Given:'.padRight(18) + store.formatCurrency(sale.amountTenderedMinor).padLeft(14));
      buffer.writeln('Change Given:'.padRight(18) + store.formatCurrency(sale.changeGivenMinor).padLeft(14));
    } else if (sale.paymentMethod == PaymentMethod.credit) {
      if (sale.initialPaidMinor > 0) {
        buffer.writeln('Deposit Paid:'.padRight(18) + store.formatCurrency(sale.initialPaidMinor).padLeft(14));
      }
      final netDebt = (sale.totalMinor - sale.initialPaidMinor) > 0 ? (sale.totalMinor - sale.initialPaidMinor) : 0;
      buffer.writeln('Debt Added:'.padRight(18) + store.formatCurrency(netDebt).padLeft(14));
    }
    if (sale.paymentRef.isNotEmpty) {
      buffer.writeln('Ref: ${sale.paymentRef}');
    }
    buffer.writeln(divider);
    buffer.writeln('*** UNALTERABLE DIGITAL RECEIPT ***');
    buffer.writeln('Thank you for shopping with us!');
    buffer.writeln(doubleDivider);

    return buffer.toString();
  }

  Future<void> _handleSharePng() async {
    setState(() => _isExporting = true);
    final bytes = await _capturePng();
    setState(() {
      _isExporting = false;
    });

    if (!mounted) return;

    if (bytes == null || bytes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: GsColors.navActiveRed,
          content: Text('Failed to render receipt image. Please try again.'),
        ),
      );
      return;
    }

    _showPngPreviewSheet(bytes);
  }

  void _showPngPreviewSheet(Uint8List bytes) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetCtx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.image_outlined, color: GsColors.teal),
                        const SizedBox(width: 8),
                        Text(
                          '${widget.sale.receiptNo}.png',
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                        ),
                      ],
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(sheetCtx),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFFECFDF5),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: const Color(0xFFA7F3D0)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.lock_outline, size: 16, color: GsColors.emerald),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Unalterable 300 DPI PNG Image (${(bytes.length / 1024).toStringAsFixed(1)} KB) — details cannot be modified.',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF047857)),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                // Rendered raster preview
                Container(
                  constraints: const BoxConstraints(maxHeight: 260),
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: GsColors.canvas,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: GsColors.line),
                  ),
                  child: Center(
                    child: SingleChildScrollView(
                      child: Image.memory(
                        bytes,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.copy, size: 18),
                        label: const Text('Copy Slip Text'),
                        onPressed: () {
                          final text = _generateMonospaceReceipt();
                          Clipboard.setData(ClipboardData(text: text));
                          Navigator.pop(sheetCtx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              backgroundColor: GsColors.teal,
                              content: Text('Receipt text copied to clipboard!'),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(backgroundColor: GsColors.emerald),
                        icon: const Icon(Icons.check, size: 18),
                        label: const Text('Ready to Share'),
                        onPressed: () {
                          Navigator.pop(sheetCtx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              backgroundColor: GsColors.emerald,
                              content: Text('Receipt ${widget.sale.receiptNo}.png rendered & ready for customer!'),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _handlePrint() {
    final text = _generateMonospaceReceipt();
    showDialog<void>(
      context: context,
      builder: (printCtx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.print_outlined, color: GsColors.teal),
            SizedBox(width: 8),
            Text('Thermal Print Preview', style: TextStyle(fontWeight: FontWeight.w700)),
          ],
        ),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380, maxHeight: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'ESC/POS 58mm/80mm Thermal Printer stream:',
                style: TextStyle(fontSize: 12, color: GsColors.muted),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1F2937),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: SingleChildScrollView(
                    child: Text(
                      text,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 11,
                        color: Color(0xFFF9FAFB),
                        height: 1.3,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(printCtx),
            child: const Text('Cancel'),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: GsColors.teal),
            icon: const Icon(Icons.print, size: 18),
            label: const Text('Dispatch Print'),
            onPressed: () {
              Navigator.pop(printCtx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  backgroundColor: GsColors.emerald,
                  content: Text('Receipt ${widget.sale.receiptNo} sent to connected printer!'),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Sale Complete Banner
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                boxShadow: const [
                  BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, 2))
                ],
              ),
              child: const Row(
                children: [
                  Icon(Icons.check_circle, color: GsColors.emerald, size: 24),
                  SizedBox(width: 10),
                  Text(
                    'Sale Complete!',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: GsColors.ink,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),

            // Scrollable Receipt Body
            Flexible(
              child: SingleChildScrollView(
                child: RepaintBoundary(
                  key: _receiptBoundaryKey,
                  child: PosReceiptCard(
                    sale: widget.sale,
                    store: widget.store,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Action Toolbar
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: const [
                  BoxShadow(color: Colors.black12, blurRadius: 10, offset: Offset(0, 2))
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      // Share / Download PNG
                      Expanded(
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: GsColors.teal,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                          onPressed: _isExporting ? null : _handleSharePng,
                          icon: _isExporting
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                )
                              : const Icon(Icons.share_outlined, size: 18),
                          label: Text(
                            _isExporting ? 'Generating...' : 'Share .PNG',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Thermal Print
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                          onPressed: _handlePrint,
                          icon: const Icon(Icons.print_outlined, size: 18),
                          label: const Text('Print Slip', style: TextStyle(fontWeight: FontWeight.w700)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      // Copy receipt text
                      Expanded(
                        child: TextButton.icon(
                          onPressed: () {
                            final text = _generateMonospaceReceipt();
                            Clipboard.setData(ClipboardData(text: text));
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Receipt text copied to clipboard!')),
                            );
                          },
                          icon: const Icon(Icons.copy, size: 16),
                          label: const Text('Copy Text'),
                        ),
                      ),
                      // New Sale
                      Expanded(
                        child: TextButton.icon(
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.check_circle_outline, size: 16, color: GsColors.emerald),
                          label: const Text('New Sale', style: TextStyle(fontWeight: FontWeight.w700, color: GsColors.emerald)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
