import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:screenshot/screenshot.dart';
import 'package:share_plus/share_plus.dart';

import '../../../theme/gs_brand.dart';
import '../../../theme/gs_spacing.dart';
import '../../patients/domain/patient.dart';
import '../domain/encounter.dart';

class OpdReceiptDialog extends StatelessWidget {
  final Patient patient;
  final List<PrescribedMedicine> medicines;
  final String facilityName;
  final String? district;
  final String dispenserName;
  final DateTime issuedAt;
  final ScreenshotController _screenshotController = ScreenshotController();

  OpdReceiptDialog({
    super.key,
    required this.patient,
    required this.medicines,
    required this.facilityName,
    this.district,
    required this.dispenserName,
  }) : issuedAt = DateTime.now();

  static Future<void> show(
    BuildContext context, {
    required Patient patient,
    required List<PrescribedMedicine> medicines,
    required String facilityName,
    String? district,
    required String dispenserName,
  }) {
    return showDialog(
      context: context,
      builder: (ctx) => OpdReceiptDialog(
        patient: patient,
        medicines: medicines,
        facilityName: facilityName,
        district: district,
        dispenserName: dispenserName,
      ),
    );
  }

  double get totalBill => medicines.fold(
        0.0,
        (sum, m) =>
            sum +
            (m.totalLinePrice > 0
                ? m.totalLinePrice
                : (m.nhisTariff ?? 0.0) * m.quantity),
      );

  double get totalNhisCovered => medicines.fold(
        0.0,
        (sum, m) => sum + m.totalLineNhis,
      );

  double get totalCopayment => medicines.fold(
        0.0,
        (sum, m) => sum + m.totalLineCopayment,
      );

  String _formatReceiptText() {
    final receiptNo =
        'REC-${issuedAt.millisecondsSinceEpoch.toString().substring(5)}';
    final dateStr =
        '${issuedAt.day.toString().padLeft(2, '0')}-${issuedAt.month.toString().padLeft(2, '0')}-${issuedAt.year} ${issuedAt.hour.toString().padLeft(2, '0')}:${issuedAt.minute.toString().padLeft(2, '0')}';

    final buffer = StringBuffer();
    buffer.writeln('====================================');
    buffer.writeln('🏥 $facilityName');
    if (district != null) buffer.writeln('📍 District: $district');
    buffer.writeln('GHANA HEALTH SERVICE');
    buffer.writeln('OFFICIAL PATIENT PAYMENT & DISPENSING RECEIPT');
    buffer.writeln('Receipt #: $receiptNo');
    buffer.writeln('Date: $dateStr');
    buffer.writeln('------------------------------------');
    buffer.writeln('👤 Patient: ${patient.fullName}');
    buffer
        .writeln('Age/Sex: ${patient.age} yrs / ${patient.sex.toUpperCase()}');
    buffer.writeln(
        'NHIS (HIN) #: ${patient.nhisNumber != null && patient.nhisNumber!.isNotEmpty ? patient.nhisNumber! : "Uninsured / Cash"}');
    buffer.writeln('------------------------------------');
    buffer.writeln('DISPENSED ITEMS & MEDICINES:');
    for (int i = 0; i < medicines.length; i++) {
      final m = medicines[i];
      final itemPrice =
          m.totalLinePrice > 0 ? m.totalLinePrice : m.totalLineNhis;
      buffer.writeln('${i + 1}. ${m.medicineName} (Qty: ${m.quantity})');
      buffer.writeln('   Dosage: ${m.dosage}');
      buffer.writeln(
          '   Price: GHS ${itemPrice.toStringAsFixed(2)} | NHIS Covered: GHS ${m.totalLineNhis.toStringAsFixed(2)} | Co-pay: GHS ${m.totalLineCopayment.toStringAsFixed(2)}');
    }
    buffer.writeln('------------------------------------');
    buffer.writeln('TOTAL BILL: GHS ${totalBill.toStringAsFixed(2)}');
    buffer
        .writeln('NHIS REIMBURSED: GHS ${totalNhisCovered.toStringAsFixed(2)}');
    buffer.writeln(
        '👉 PATIENT CO-PAYMENT DUE/PAID: GHS ${totalCopayment.toStringAsFixed(2)}');
    buffer.writeln('------------------------------------');
    buffer.writeln('Dispensed & Verified by: $dispenserName');
    buffer.writeln('Thank you for visiting $facilityName.');
    buffer.writeln('====================================');
    return buffer.toString();
  }

  String get _exportFileStem =>
      'co-payment-receipt-${issuedAt.millisecondsSinceEpoch}';

  Future<void> _printPdf(BuildContext context) async {
    final document = pw.Document();
    document.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (_) => pw.Padding(
          padding: const pw.EdgeInsets.all(24),
          child: pw.Text(
            _formatReceiptText(),
            style: const pw.TextStyle(fontSize: 10),
          ),
        ),
      ),
    );
    await Printing.layoutPdf(onLayout: (_) => document.save());
  }

  Widget _pngReceipt() => Material(
        color: Colors.white,
        child: Container(
          width: 680,
          padding: const EdgeInsets.all(28),
          color: Colors.white,
          child: Text(
            _formatReceiptText(),
            style: const TextStyle(
              color: Colors.black,
              fontFamily: 'monospace',
              fontSize: 14,
              height: 1.35,
            ),
          ),
        ),
      );

  Future<void> _shareReceiptPng(BuildContext context) async {
    final Uint8List image = await _screenshotController.captureFromWidget(
      _pngReceipt(),
      pixelRatio: 2,
      context: context,
    );
    await Share.shareXFiles(
      [
        XFile.fromData(
          image,
          mimeType: 'image/png',
          name: '$_exportFileStem.png',
        ),
      ],
      text: 'Co-payment receipt from $facilityName',
    );
  }

  @override
  Widget build(BuildContext context) {
    final brand = Theme.of(context).extension<GSBrandExtension>() ??
        GSBrandExtension.godsway;
    final receiptNo =
        'REC-${issuedAt.millisecondsSinceEpoch.toString().substring(5)}';

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600, maxHeight: 750),
        child: Padding(
          padding: const EdgeInsets.all(GSSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: brand.primary,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.receipt_long,
                        color: Colors.white, size: 28),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          facilityName,
                          style: const TextStyle(
                              fontWeight: FontWeight.w800, fontSize: 16),
                        ),
                        Text(
                          'Patient Co-Payment & Dispensing Receipt',
                          style: TextStyle(fontSize: 12, color: brand.muted),
                        ),
                        Text(
                          'Receipt #: $receiptNo',
                          style: TextStyle(
                              fontSize: 11,
                              color: brand.primary,
                              fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const Divider(height: 24),

              // Patient Info Card
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: brand.canvas,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: brand.border),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            patient.fullName,
                            style: const TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 14),
                          ),
                          Text(
                            'Age: ${patient.age} yrs • Sex: ${patient.sex.toUpperCase()}',
                            style: TextStyle(fontSize: 12, color: brand.muted),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Chip(
                          label: Text(
                            (patient.nhisNumber != null &&
                                    patient.nhisNumber!.isNotEmpty)
                                ? 'NHIS Insured'
                                : 'Uninsured / Cash',
                            style: const TextStyle(
                                fontSize: 11, fontWeight: FontWeight.bold),
                          ),
                          backgroundColor: (patient.nhisNumber != null &&
                                  patient.nhisNumber!.isNotEmpty)
                              ? Colors.green.shade100
                              : Colors.orange.shade100,
                          visualDensity: VisualDensity.compact,
                        ),
                        if (patient.nhisNumber != null &&
                            patient.nhisNumber!.isNotEmpty)
                          Text(
                            'NHIS (HIN) # ${patient.nhisNumber}',
                            style: TextStyle(fontSize: 11, color: brand.muted),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: GSSpacing.md),

              // Items Line List
              const Text(
                'Prescribed & Dispensed Medicines:',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              ),
              const SizedBox(height: 8),

              Expanded(
                child: ListView.separated(
                  itemCount: medicines.length,
                  separatorBuilder: (context, index) =>
                      const Divider(height: 12),
                  itemBuilder: (ctx, i) {
                    final med = medicines[i];
                    final price = med.totalLinePrice > 0
                        ? med.totalLinePrice
                        : med.totalLineNhis;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${i + 1}. ${med.medicineName}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700, fontSize: 13),
                              ),
                            ),
                            Text(
                              'GHS ${price.toStringAsFixed(2)}',
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 13),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Dosage: ${med.dosage} (${med.durationDays} days) • Qty: ${med.quantity}',
                          style: TextStyle(fontSize: 11, color: brand.muted),
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Text(
                              'NHIS Tariff: GHS ${med.totalLineNhis.toStringAsFixed(2)}',
                              style: TextStyle(
                                  fontSize: 11, color: Colors.green.shade800),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              'Co-payment: GHS ${med.totalLineCopayment.toStringAsFixed(2)}',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: med.totalLineCopayment > 0
                                    ? Colors.deepOrange.shade800
                                    : brand.muted,
                              ),
                            ),
                          ],
                        ),
                      ],
                    );
                  },
                ),
              ),
              const Divider(height: 20),

              // Financial Totals Summary
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: brand.cardSolid,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: brand.border),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Total Bill:',
                            style: TextStyle(color: brand.muted, fontSize: 13)),
                        Text('GHS ${totalBill.toStringAsFixed(2)}',
                            style: const TextStyle(fontSize: 13)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('NHIS Covered Reimbursement:',
                            style: TextStyle(
                                color: Colors.green.shade800, fontSize: 13)),
                        Text(
                          '- GHS ${totalNhisCovered.toStringAsFixed(2)}',
                          style: TextStyle(
                              color: Colors.green.shade800,
                              fontWeight: FontWeight.bold,
                              fontSize: 13),
                        ),
                      ],
                    ),
                    const Divider(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Net Patient Co-Payment Paid:',
                          style: TextStyle(
                              fontWeight: FontWeight.w800, fontSize: 14),
                        ),
                        Text(
                          'GHS ${totalCopayment.toStringAsFixed(2)}',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                            color: totalCopayment > 0
                                ? brand.primary
                                : Colors.green.shade800,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: GSSpacing.md),

              // Action Buttons: Print & WhatsApp
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _printPdf(context),
                      icon: const Icon(Icons.picture_as_pdf_outlined),
                      label: const Text('Print PDF'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor:
                            const Color(0xFF25D366), // WhatsApp Green
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      onPressed: () => _shareReceiptPng(context),
                      icon: const Icon(Icons.share),
                      label: const Text(
                        'Share PNG to WhatsApp',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
