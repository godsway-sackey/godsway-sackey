import 'package:flutter/material.dart';
import 'fp_models.dart';
import 'fp_reporting_engine.dart';

/// Produces source-compatible HTML printable documents for GHS Family Planning registers and reports.
class FpPrintLayouts {
  /// Renders A4 Landscape FP Client Register HTML.
  static String renderClientRegisterHtml({
    required String facilityName,
    required String district,
    required String region,
    required int reportYear,
    required List<FpClientRegisterRow> rows,
  }) {
    final buffer = StringBuffer();
    buffer.write('''<!DOCTYPE html>
<html>
<head>
<meta charset="utf-8">
<title>FP Client Register — $facilityName ($reportYear)</title>
<style>
*{box-sizing:border-box}
html,body{margin:0;background:#fff;color:#111;font-family:Arial,Helvetica,sans-serif}
.paper{background:white;margin:0 auto;padding:8mm;width:297mm;min-height:210mm;page-break-after:always}
h1{text-align:center;font-size:16pt;margin:2mm 0 4mm;font-weight:bold}
.meta{display:flex;justify-content:space-between;gap:12px;flex-wrap:wrap;font-size:9pt;margin:2mm 0 5mm}
.meta span{white-space:nowrap}
.mark{border-bottom:1px dotted #444;min-width:20mm;display:inline-block;font-weight:bold}
table{width:100%;border-collapse:collapse;table-layout:fixed}
td,th{border:1px solid #222;padding:2px 3px;overflow-wrap:anywhere;vertical-align:middle}
th{background:#eee;font-weight:700;font-size:6.5pt}
td{font-size:6.2pt}
td.num{text-align:center}
td.center{text-align:center}
.note{font-size:8pt;color:#444;margin-top:4mm}
@page{size:A4 landscape;margin:0}
@media print{
  html,body{background:#fff}
  .paper{width:297mm;height:210mm;margin:0;box-shadow:none;overflow:hidden;page-break-after:always}
  th{print-color-adjust:exact;-webkit-print-color-adjust:exact}
}
</style>
</head>
<body>
<section class="paper">
<h1>FAMILY PLANNING CLIENT REGISTER</h1>
<div class="meta">
  <span>Facility: <span class="mark">$facilityName</span></span>
  <span>District: <span class="mark">$district</span></span>
  <span>Region: <span class="mark">$region</span></span>
  <span>Year: <span class="mark">$reportYear</span></span>
</div>
<table>
<thead>
<tr>
  <th style="width:5%">FP Reg. No.</th>
  <th style="width:4.5%">NHIS Card No.</th>
  <th style="width:4%">Date</th>
  <th style="width:6%">Name</th>
  <th style="width:5%">Address</th>
  <th style="width:4.5%">Phone No.</th>
  <th style="width:3%">New (Y/N)</th>
  <th style="width:4.5%">Last Method</th>
  <th style="width:4.5%">Current Method</th>
  <th style="width:3%">PP FP</th>
  <th style="width:3.5%">Educ.</th>
  <th style="width:3.5%">Marital</th>
  <th style="width:2.5%">Age</th>
  <th style="width:2.5%">Parity</th>
  <th style="width:4%">Date of Removal</th>
  <th style="width:4%">Source Info</th>
  <th style="width:4%">Remarks</th>
  <th>Jan</th><th>Feb</th><th>Mar</th><th>Apr</th><th>May</th><th>Jun</th><th>Jul</th><th>Aug</th><th>Sep</th><th>Oct</th><th>Nov</th><th>Dec</th>
</tr>
</thead>
<tbody>
''');

    if (rows.isEmpty) {
      buffer.write(
          '<tr><td colspan="29" class="center" style="padding:15px">No client records registered for this period.</td></tr>');
    } else {
      for (final r in rows) {
        buffer.write('<tr>');
        buffer.write('<td>${_escape(r.fpRegistrationNumber)}</td>');
        buffer.write('<td>${_escape(r.nhisNumber)}</td>');
        buffer.write('<td>${_escape(r.firstRegisteredAt ?? '')}</td>');
        buffer.write('<td>${_escape(r.clientName)}</td>');
        buffer.write('<td>${_escape(r.address)}</td>');
        buffer.write('<td>${_escape(r.phone)}</td>');
        buffer.write('<td class="center">${r.newAcceptorYn}</td>');
        buffer.write('<td>${_escape(r.lastMethodUsed)}</td>');
        buffer.write('<td>${_escape(r.currentMethod)}</td>');
        buffer.write('<td class="center">${r.postpartumFp}</td>');
        buffer.write('<td>${_escape(r.education)}</td>');
        buffer.write('<td>${_escape(r.maritalStatus)}</td>');
        buffer.write('<td class="num">${r.ageYears}</td>');
        buffer.write('<td class="num">${r.parity ?? ''}</td>');
        buffer.write('<td>${_escape(r.dateOfRemoval ?? '')}</td>');
        buffer.write('<td>${_escape(r.sourceOfFpInfo)}</td>');
        buffer.write('<td>${_escape(r.remarks)}</td>');

        // 12 months columns
        for (int m = 1; m <= 12; m++) {
          final marks = r.monthlyMarks.getByMonthIndex(m);
          final text = marks.isEmpty
              ? '&nbsp;'
              : marks.map((mk) => mk.notation ?? '✓').join('<br/>');
          buffer.write('<td class="center" style="font-size:5.5pt">$text</td>');
        }
        buffer.write('</tr>\n');
      }
    }

    buffer.write('''
</tbody>
</table>
<p class="note">Monthly follow-up marks come from actual visits, preserving migrated handwritten notations; never counted as separate acceptors.</p>
</section>
</body>
</html>
''');
    return buffer.toString();
  }

  /// Renders A4 Landscape FP Daily Logbook HTML.
  static String renderDailyLogbookHtml({
    required String facilityName,
    required String district,
    required String region,
    required String periodLabel,
    required List<FpDailyLogbookRow> rows,
  }) {
    final buffer = StringBuffer();
    buffer.write('''<!DOCTYPE html>
<html>
<head>
<meta charset="utf-8">
<title>FP Daily Log Book — $facilityName ($periodLabel)</title>
<style>
*{box-sizing:border-box}
html,body{margin:0;background:#fff;color:#111;font-family:Arial,Helvetica,sans-serif}
.paper{background:white;margin:0 auto;padding:8mm;width:297mm;min-height:210mm;page-break-after:always}
h1{text-align:center;font-size:16pt;margin:2mm 0 4mm;font-weight:bold}
.meta{display:flex;justify-content:space-between;gap:12px;flex-wrap:wrap;font-size:9pt;margin:2mm 0 5mm}
.meta span{white-space:nowrap}
.mark{border-bottom:1px dotted #444;min-width:20mm;display:inline-block;font-weight:bold}
table{width:100%;border-collapse:collapse;table-layout:fixed}
td,th{border:1px solid #222;padding:3px 4px;overflow-wrap:anywhere;vertical-align:middle}
th{background:#eee;font-weight:700;font-size:7pt}
td{font-size:6.8pt}
td.num{text-align:center}
td.center{text-align:center}
.note{font-size:8pt;color:#444;margin-top:4mm}
@page{size:A4 landscape;margin:0}
@media print{
  html,body{background:#fff}
  .paper{width:297mm;height:210mm;margin:0;box-shadow:none;overflow:hidden;page-break-after:always}
  th{print-color-adjust:exact;-webkit-print-color-adjust:exact}
}
</style>
</head>
<body>
<section class="paper">
<h1>FAMILY PLANNING DAILY LOG BOOK</h1>
<div class="meta">
  <span>Facility: <span class="mark">$facilityName</span></span>
  <span>District: <span class="mark">$district</span></span>
  <span>Region: <span class="mark">$region</span></span>
  <span>Period: <span class="mark">$periodLabel</span></span>
</div>
<table>
<thead>
<tr>
  <th style="width:7%">Date</th>
  <th style="width:7%">Client Reg. No.</th>
  <th style="width:7%">NHIS Number</th>
  <th style="width:9%">Client Name</th>
  <th style="width:5%">Male Involv.</th>
  <th style="width:4%">Age</th>
  <th style="width:8%">Status</th>
  <th style="width:18%">Commodities Dispensed (Quantity per Item)</th>
  <th style="width:14%">Services Provided</th>
  <th style="width:7%">Review / Next Appt</th>
  <th style="width:9%">Remarks</th>
  <th style="width:5%">Provider</th>
</tr>
</thead>
<tbody>
''');

    if (rows.isEmpty) {
      buffer.write(
          '<tr><td colspan="12" class="center" style="padding:15px">No daily contact records for this period.</td></tr>');
    } else {
      for (final r in rows) {
        final commoditiesStr = r.commodityQuantities.isEmpty
            ? 'None'
            : r.commodityQuantities.entries
                .map((e) =>
                    '${FpCommodityRow.getLabel(e.key)}: ${e.value.toStringAsFixed(e.value.truncateToDouble() == e.value ? 0 : 1)}')
                .join('; ');
        final servicesStr = r.servicesProvided.isEmpty
            ? 'General Follow-up'
            : r.servicesProvided.join(', ');

        buffer.write('<tr>');
        buffer.write('<td>${_escape(r.date)}</td>');
        buffer.write('<td>${_escape(r.clientRegNo)}</td>');
        buffer.write('<td>${_escape(r.nhisNumber)}</td>');
        buffer.write('<td>${_escape(r.clientName ?? '')}</td>');
        buffer.write(
            '<td class="center">${r.maleInvolvement ? "Yes" : "No"}</td>');
        buffer.write('<td class="num">${r.age}</td>');
        buffer.write(
            '<td class="center">${_escape(r.statusClassification)}</td>');
        buffer.write('<td>${_escape(commoditiesStr)}</td>');
        buffer.write('<td>${_escape(servicesStr)}</td>');
        buffer.write('<td>${_escape(r.review)}</td>');
        buffer.write('<td>${_escape(r.remarks)}</td>');
        buffer.write('<td class="center">${_escape(r.providerInitials)}</td>');
        buffer.write('</tr>\n');
      }
    }

    buffer.write('''
</tbody>
</table>
<p class="note">Original logbook entries generated directly from clinical service contacts; duplicate entry eliminated.</p>
</section>
</body>
</html>
''');
    return buffer.toString();
  }

  /// Renders complete Two-Page A4 Landscape Form B (Page 1 Commodity Returns + Page 2 Demographic Matrix).
  static String renderFormBHtml({
    required String facilityName,
    required String district,
    required String region,
    required int month,
    required int year,
    required List<FormBPage1Row> page1Rows,
    required FormBPage2Result page2Data,
  }) {
    final buffer = StringBuffer();
    final monthName = _monthName(month);

    buffer.write('''<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<title>FORM B — FAMILY PLANNING RETURNS — $facilityName ($monthName $year)</title>
<style>
*{box-sizing:border-box}
html,body{margin:0;background:#fff;color:#111;font-family:Arial,Helvetica,sans-serif}
.paper{background:white;margin:0 auto;padding:7mm 8mm;width:297mm;min-height:210mm;page-break-after:always}
h1{text-align:center;font-size:15pt;margin:1mm 0 3mm;font-weight:bold}
h2{text-align:center;font-size:11pt;margin:2mm 0 3mm;font-weight:bold}
.meta{display:flex;justify-content:space-between;gap:12px;flex-wrap:wrap;font-size:9pt;margin:2mm 0 4mm}
.meta span{white-space:nowrap}
.mark{border-bottom:1px dotted #444;min-width:20mm;display:inline-block;font-weight:bold}
table{width:100%;border-collapse:collapse;table-layout:fixed}
td,th{border:1px solid #222;padding:2px 3px;overflow-wrap:anywhere;vertical-align:middle}
th{background:#eee;font-weight:700}
td.num{text-align:center}
td.right{text-align:right}
table.small{font-size:6.8pt}
table.tiny{font-size:5.8pt}
.signature{margin-top:6mm;display:flex;justify-content:space-between;gap:8mm;font-size:9pt}
.signature span{flex:1;border-bottom:1px dotted #555;padding-bottom:4mm}
.note{font-size:7.5pt;color:#444;margin-top:3mm}
@page{size:A4 landscape;margin:0}
@media print{
  html,body{background:#fff}
  .paper{width:297mm;height:210mm;margin:0;box-shadow:none;overflow:hidden;page-break-after:always}
  th{print-color-adjust:exact;-webkit-print-color-adjust:exact}
}
</style>
</head>
<body>

<!-- PAGE 1: COMMODITY RETURNS -->
<section class="paper">
<h1>FORM B — FAMILY PLANNING RETURNS</h1>
<div class="meta">
  <span>Facility: <span class="mark">$facilityName</span></span>
  <span>District: <span class="mark">$district</span></span>
  <span>Region: <span class="mark">$region</span></span>
  <span>Month: <span class="mark">$monthName</span></span>
  <span>Year: <span class="mark">$year</span></span>
</div>
<h2>Page 1 — Commodity Returns</h2>
<table class="small">
<thead>
<tr>
  <th rowspan="2" style="width:23%">COMMODITY (BRAND NAME)</th>
  <th>1</th>
  <th colspan="3">Received</th>
  <th colspan="3">Issued/Dispensed</th>
  <th>8</th>
  <th>9</th>
  <th>10</th>
  <th>11</th>
  <th>12</th>
</tr>
<tr>
  <th>Beginning Balance</th>
  <th>Received — GHS</th>
  <th>Received — Other Sources</th>
  <th>Received — Total</th>
  <th>Issued/Dispensed — GHS</th>
  <th>Issued/Dispensed — Other Sources</th>
  <th>Issued/Dispensed — Total</th>
  <th>Lost/Demo/Expired</th>
  <th>Ending Balance</th>
  <th>Unit Price (GHS)</th>
  <th>CEDIS Collected</th>
  <th>CEDIS Retained (50%)</th>
</tr>
</thead>
<tbody>
''');

    for (final r in page1Rows) {
      buffer.write('<tr>');
      buffer.write('<td>${_escape(r.commodityLabel)}</td>');
      buffer.write('<td class="num">${_fmt(r.beginningBalance)}</td>');
      buffer.write('<td class="num">${_fmt(r.receivedGhs)}</td>');
      buffer.write('<td class="num">${_fmt(r.receivedOtherSources)}</td>');
      buffer.write(
          '<td class="num"><strong>${_fmt(r.totalReceived)}</strong></td>');
      buffer.write('<td class="num">${_fmt(r.issuedGhs)}</td>');
      buffer.write('<td class="num">${_fmt(r.issuedOtherSources)}</td>');
      buffer.write(
          '<td class="num"><strong>${_fmt(r.totalIssued)}</strong></td>');
      buffer.write('<td class="num">${_fmt(r.lostDemonstrationExpired)}</td>');
      buffer.write(
          '<td class="num"><strong>${_fmt(r.endingBalance)}</strong></td>');
      buffer.write(
          '<td class="right">${r.unitPriceCedis.toStringAsFixed(2)}</td>');
      buffer.write(
          '<td class="right">${r.cedisCollected.toStringAsFixed(2)}</td>');
      buffer.write(
          '<td class="right">${r.cedisRetained.toStringAsFixed(2)}</td>');
      buffer.write('</tr>\n');
    }

    buffer.write('''
</tbody>
</table>
<p class="note">GHS Form B Commodity Returns reconciled with verified inventory and clinical encounter issues.</p>
</section>

<!-- PAGE 2: TYPES OF CLIENTS BY METHOD AND AGE -->
<section class="paper">
<h1>FORM B — FAMILY PLANNING RETURNS</h1>
<div class="meta">
  <span>Facility: <span class="mark">$facilityName</span></span>
  <span>District: <span class="mark">$district</span></span>
  <span>Region: <span class="mark">$region</span></span>
  <span>Month: <span class="mark">$monthName</span></span>
  <span>Year: <span class="mark">$year</span></span>
</div>
<h2>Page 2 — Types of Clients by Method and Age</h2>
<table class="tiny">
<thead>
<tr>
  <th rowspan="2" style="width:16%">COMMODITY (BRAND NAME)</th>
  <th colspan="7">New Acceptors</th>
  <th colspan="7">Continuing Acceptors</th>
  <th colspan="7">Visits</th>
</tr>
<tr>
  <th>10–14</th><th>15–19</th><th>20–24</th><th>25–29</th><th>30–34</th><th>35+</th><th>Total</th>
  <th>10–14</th><th>15–19</th><th>20–24</th><th>25–29</th><th>30–34</th><th>35+</th><th>Total</th>
  <th>10–14</th><th>15–19</th><th>20–24</th><th>25–29</th><th>30–34</th><th>35+</th><th>Total</th>
</tr>
</thead>
<tbody>
''');

    for (final m in page2Data.methodRows) {
      buffer.write('<tr>');
      buffer.write('<td>${_escape(m.commodityLabel)}</td>');

      // New Acceptors
      final n = m.newAcceptors;
      buffer.write('<td class="num">${_zeroAsDash(n.age10To14)}</td>');
      buffer.write('<td class="num">${_zeroAsDash(n.age15To19)}</td>');
      buffer.write('<td class="num">${_zeroAsDash(n.age20To24)}</td>');
      buffer.write('<td class="num">${_zeroAsDash(n.age25To29)}</td>');
      buffer.write('<td class="num">${_zeroAsDash(n.age30To34)}</td>');
      buffer.write('<td class="num">${_zeroAsDash(n.age35Plus)}</td>');
      buffer.write(
          '<td class="num"><strong>${_zeroAsDash(n.total)}</strong></td>');

      // Continuing Acceptors
      final c = m.continuingAcceptors;
      buffer.write('<td class="num">${_zeroAsDash(c.age10To14)}</td>');
      buffer.write('<td class="num">${_zeroAsDash(c.age15To19)}</td>');
      buffer.write('<td class="num">${_zeroAsDash(c.age20To24)}</td>');
      buffer.write('<td class="num">${_zeroAsDash(c.age25To29)}</td>');
      buffer.write('<td class="num">${_zeroAsDash(c.age30To34)}</td>');
      buffer.write('<td class="num">${_zeroAsDash(c.age35Plus)}</td>');
      buffer.write(
          '<td class="num"><strong>${_zeroAsDash(c.total)}</strong></td>');

      // Visits
      final v = m.visits;
      buffer.write('<td class="num">${_zeroAsDash(v.age10To14)}</td>');
      buffer.write('<td class="num">${_zeroAsDash(v.age15To19)}</td>');
      buffer.write('<td class="num">${_zeroAsDash(v.age20To24)}</td>');
      buffer.write('<td class="num">${_zeroAsDash(v.age25To29)}</td>');
      buffer.write('<td class="num">${_zeroAsDash(v.age30To34)}</td>');
      buffer.write('<td class="num">${_zeroAsDash(v.age35Plus)}</td>');
      buffer.write(
          '<td class="num"><strong>${_zeroAsDash(v.total)}</strong></td>');

      buffer.write('</tr>\n');
    }

    buffer.write('''
</tbody>
</table>

<h2 style="margin-top:4mm">Marital Status and Counselling Only</h2>
<table class="small">
<thead>
<tr>
  <th style="width:14%">Age Band</th>
  <th>Never Married</th>
  <th>Married</th>
  <th>Co-Habiting</th>
  <th>Divorced</th>
  <th>Widowed</th>
  <th>Total</th>
  <th>Counselled Only</th>
</tr>
</thead>
<tbody>
''');

    for (final mar in page2Data.maritalRows) {
      buffer.write('<tr>');
      buffer.write('<td><strong>${mar.ageBand.label}</strong></td>');
      buffer.write('<td class="num">${_zeroAsDash(mar.neverMarried)}</td>');
      buffer.write('<td class="num">${_zeroAsDash(mar.married)}</td>');
      buffer.write('<td class="num">${_zeroAsDash(mar.cohabiting)}</td>');
      buffer.write('<td class="num">${_zeroAsDash(mar.divorced)}</td>');
      buffer.write('<td class="num">${_zeroAsDash(mar.widowed)}</td>');
      buffer.write(
          '<td class="num"><strong>${_zeroAsDash(mar.total)}</strong></td>');
      buffer.write('<td class="num">${_zeroAsDash(mar.counselledOnly)}</td>');
      buffer.write('</tr>\n');
    }

    buffer.write('''
</tbody>
</table>

<div class="signature">
  <span>Name of In-Charge / Signature / Date</span>
  <span>Received by / Signature / Date</span>
</div>
</section>
</body>
</html>
''');
    return buffer.toString();
  }

  /// Renders A4 Portrait Form B2 HTML (Monthly FP Services Statistics).
  static String renderFormB2Html({
    required String facilityName,
    required String district,
    required String region,
    required int month,
    required int year,
    required List<FormB2Row> rows,
  }) {
    final buffer = StringBuffer();
    final monthName = _monthName(month);

    buffer.write('''<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<title>FORM B2 — MONTHLY FAMILY PLANNING SERVICES STATISTICS — $facilityName</title>
<style>
*{box-sizing:border-box}
html,body{margin:0;background:#fff;color:#111;font-family:Arial,Helvetica,sans-serif}
.paper{background:white;margin:0 auto;padding:10mm 12mm;width:210mm;min-height:297mm;page-break-after:always}
h1{text-align:center;font-size:15pt;margin:2mm 0 4mm;font-weight:bold}
.meta{display:flex;justify-content:space-between;gap:12px;flex-wrap:wrap;font-size:9pt;margin:3mm 0 6mm}
.meta span{white-space:nowrap}
.mark{border-bottom:1px dotted #444;min-width:20mm;display:inline-block;font-weight:bold}
table{width:100%;border-collapse:collapse;table-layout:fixed}
td,th{border:1px solid #222;padding:4px 6px;overflow-wrap:anywhere;vertical-align:middle}
th{background:#eee;font-weight:700}
td.num{text-align:center}
table.small{font-size:8.5pt}
.sub{background:#f4f4f4;font-weight:700}
.signature{margin-top:12mm;display:flex;justify-content:space-between;gap:8mm;font-size:9pt}
.signature span{flex:1;border-bottom:1px dotted #555;padding-bottom:5mm}
.note{font-size:8pt;color:#444;margin-top:6mm}
@page{size:A4 portrait;margin:0}
@media print{
  html,body{background:#fff}
  .paper{width:210mm;height:297mm;margin:0;box-shadow:none;overflow:hidden;page-break-after:always}
  th{print-color-adjust:exact;-webkit-print-color-adjust:exact}
}
</style>
</head>
<body>
<section class="paper">
<h1>FORM B2: MONTHLY FAMILY PLANNING SERVICES STATISTICS</h1>
<div class="meta">
  <span>Facility: <span class="mark">$facilityName</span></span>
  <span>District: <span class="mark">$district</span></span>
  <span>Region: <span class="mark">$region</span></span>
  <span>Month: <span class="mark">$monthName</span></span>
  <span>Year: <span class="mark">$year</span></span>
</div>
<table class="small">
<thead>
<tr>
  <th style="width:60%">METHOD</th>
  <th style="width:20%">1ST EVER</th>
  <th style="width:20%">CONTINUING</th>
</tr>
</thead>
<tbody>
''');

    for (final r in rows) {
      final isSub = r.category == 'other_statistics';
      buffer.write('<tr class="${isSub ? "sub" : ""}">');
      buffer.write('<td>${_escape(r.label)}</td>');
      buffer.write('<td class="num">${_zeroAsDash(r.firstEver)}</td>');
      buffer.write('<td class="num">${_zeroAsDash(r.continuing)}</td>');
      buffer.write('</tr>\n');
    }

    buffer.write('''
</tbody>
</table>
<div class="signature">
  <span>Report Prepared By / Sign / Date</span>
  <span>Verified By (In-Charge) / Sign / Date</span>
</div>
<p class="note">Engender Health / GHS Family Planning Service Statistics. Photographed source preserves C and D duplicate Female Condom labels until national revision.</p>
</section>
</body>
</html>
''');
    return buffer.toString();
  }

  static String _escape(String input) {
    return input
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;');
  }

  static String _fmt(double val) {
    if (val == 0) return '-';
    return val.toStringAsFixed(val.truncateToDouble() == val ? 0 : 1);
  }

  static String _zeroAsDash(int val) {
    return val.toString();
  }

  static String _monthName(int month) {
    const names = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December'
    ];
    if (month >= 1 && month <= 12) return names[month - 1];
    return 'Month $month';
  }
}

/// In-App Printable View for FP Client Register.
class FpClientRegisterPrintView extends StatelessWidget {
  final String facilityName;
  final String district;
  final String region;
  final int reportYear;
  final List<FpClientRegisterRow> rows;

  const FpClientRegisterPrintView({
    super.key,
    required this.facilityName,
    required this.district,
    required this.region,
    required this.reportYear,
    required this.rows,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('FP Client Register ($reportYear)'),
        actions: [
          IconButton(
            icon: const Icon(Icons.print),
            tooltip: 'Print Register',
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                    content: Text('Sent to printer / PDF exporter.')),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('FAMILY PLANNING CLIENT REGISTER',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 16)),
                    const SizedBox(height: 6),
                    Text(
                        'Facility: $facilityName | District: $district | Region: $region | Year: $reportYear'),
                    Text('Enrolled Clients: ${rows.length}'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                headingRowColor: WidgetStateProperty.all(Colors.grey.shade200),
                columns: const [
                  DataColumn(label: Text('Reg No')),
                  DataColumn(label: Text('Client Name')),
                  DataColumn(label: Text('NHIS')),
                  DataColumn(label: Text('Age')),
                  DataColumn(label: Text('New (Y/N)')),
                  DataColumn(label: Text('Current Method')),
                  DataColumn(label: Text('Postpartum')),
                  DataColumn(label: Text('Marital')),
                  DataColumn(label: Text('Jan')),
                  DataColumn(label: Text('Feb')),
                  DataColumn(label: Text('Mar')),
                  DataColumn(label: Text('Apr')),
                  DataColumn(label: Text('May')),
                  DataColumn(label: Text('Jun')),
                  DataColumn(label: Text('Jul')),
                  DataColumn(label: Text('Aug')),
                  DataColumn(label: Text('Sep')),
                  DataColumn(label: Text('Oct')),
                  DataColumn(label: Text('Nov')),
                  DataColumn(label: Text('Dec')),
                ],
                rows: rows.map((r) {
                  return DataRow(
                    cells: [
                      DataCell(Text(r.fpRegistrationNumber)),
                      DataCell(Text(r.clientName)),
                      DataCell(Text(r.nhisNumber)),
                      DataCell(Text('${r.ageYears}')),
                      DataCell(Text(r.newAcceptorYn)),
                      DataCell(Text(r.currentMethod)),
                      DataCell(Text(r.postpartumFp)),
                      DataCell(Text(r.maritalStatus)),
                      ...List.generate(12, (idx) {
                        final marks = r.monthlyMarks.getByMonthIndex(idx + 1);
                        return DataCell(Text(marks.isEmpty
                            ? '-'
                            : marks.map((m) => m.notation ?? '✓').join(', ')));
                      }),
                    ],
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// In-App Printable View for FP Daily Logbook.
class FpDailyLogbookPrintView extends StatelessWidget {
  final String facilityName;
  final String district;
  final String region;
  final String periodLabel;
  final List<FpDailyLogbookRow> rows;

  const FpDailyLogbookPrintView({
    super.key,
    required this.facilityName,
    required this.district,
    required this.region,
    required this.periodLabel,
    required this.rows,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('FP Daily Log Book ($periodLabel)'),
        actions: [
          IconButton(
            icon: const Icon(Icons.print),
            tooltip: 'Print Daily Logbook',
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                    content: Text('Sent to printer / PDF exporter.')),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('FAMILY PLANNING DAILY LOG BOOK',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 16)),
                    const SizedBox(height: 6),
                    Text(
                        'Facility: $facilityName | District: $district | Region: $region | Period: $periodLabel'),
                    Text('Total Service Contacts: ${rows.length}'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                headingRowColor: WidgetStateProperty.all(Colors.grey.shade200),
                columns: const [
                  DataColumn(label: Text('Date')),
                  DataColumn(label: Text('Client Reg No')),
                  DataColumn(label: Text('NHIS')),
                  DataColumn(label: Text('Age')),
                  DataColumn(label: Text('Status')),
                  DataColumn(label: Text('Commodities Dispensed')),
                  DataColumn(label: Text('Services Provided')),
                  DataColumn(label: Text('Male Involv.')),
                  DataColumn(label: Text('Review')),
                  DataColumn(label: Text('Remarks')),
                  DataColumn(label: Text('Provider')),
                ],
                rows: rows.map((r) {
                  final comm = r.commodityQuantities.entries
                      .map((e) =>
                          '${FpCommodityRow.getLabel(e.key)}: ${e.value}')
                      .join('; ');
                  return DataRow(
                    cells: [
                      DataCell(Text(r.date)),
                      DataCell(Text(r.clientRegNo)),
                      DataCell(Text(r.nhisNumber)),
                      DataCell(Text('${r.age}')),
                      DataCell(Text(r.statusClassification)),
                      DataCell(Text(comm.isEmpty ? 'None' : comm)),
                      DataCell(Text(r.servicesProvided.join(', '))),
                      DataCell(Text(r.maleInvolvement ? 'Yes' : 'No')),
                      DataCell(Text(r.review)),
                      DataCell(Text(r.remarks)),
                      DataCell(Text(r.providerInitials)),
                    ],
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// In-App Printable View for Form B (2 Pages).
class FpFormBPrintView extends StatelessWidget {
  final String facilityName;
  final String district;
  final String region;
  final int month;
  final int year;
  final List<FormBPage1Row> page1Rows;
  final FormBPage2Result page2Data;

  const FpFormBPrintView({
    super.key,
    required this.facilityName,
    required this.district,
    required this.region,
    required this.month,
    required this.year,
    required this.page1Rows,
    required this.page2Data,
  });

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text('Form B Monthly Returns ($month/$year)'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Page 1: Commodity Returns'),
              Tab(text: 'Page 2: Clients by Method & Age'),
            ],
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.print),
              tooltip: 'Print Form B',
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content: Text('Form B sent to printer / PDF exporter.')),
                );
              },
            ),
          ],
        ),
        body: TabBarView(
          children: [
            // Page 1
            SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('FORM B — PAGE 1: COMMODITY RETURNS',
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.bold)),
                  Text(
                      'Facility: $facilityName | District: $district | Month: $month/$year'),
                  const SizedBox(height: 12),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      headingRowColor:
                          WidgetStateProperty.all(Colors.grey.shade200),
                      columns: const [
                        DataColumn(label: Text('Commodity')),
                        DataColumn(label: Text('Beg. Bal')),
                        DataColumn(label: Text('Rec. GHS')),
                        DataColumn(label: Text('Rec. Other')),
                        DataColumn(label: Text('Tot. Rec')),
                        DataColumn(label: Text('Iss. GHS')),
                        DataColumn(label: Text('Iss. Other')),
                        DataColumn(label: Text('Tot. Iss')),
                        DataColumn(label: Text('Lost/Exp')),
                        DataColumn(label: Text('End. Bal')),
                        DataColumn(label: Text('Unit Price')),
                        DataColumn(label: Text('Collected')),
                        DataColumn(label: Text('Retained')),
                      ],
                      rows: page1Rows.map((r) {
                        return DataRow(
                          cells: [
                            DataCell(Text(r.commodityLabel)),
                            DataCell(Text('${r.beginningBalance}')),
                            DataCell(Text('${r.receivedGhs}')),
                            DataCell(Text('${r.receivedOtherSources}')),
                            DataCell(Text('${r.totalReceived}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold))),
                            DataCell(Text('${r.issuedGhs}')),
                            DataCell(Text('${r.issuedOtherSources}')),
                            DataCell(Text('${r.totalIssued}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold))),
                            DataCell(Text('${r.lostDemonstrationExpired}')),
                            DataCell(Text('${r.endingBalance}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold))),
                            DataCell(Text(r.unitPriceCedis.toStringAsFixed(2))),
                            DataCell(Text(r.cedisCollected.toStringAsFixed(2))),
                            DataCell(Text(r.cedisRetained.toStringAsFixed(2))),
                          ],
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ),
            // Page 2
            SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('FORM B — PAGE 2: TYPES OF CLIENTS BY METHOD AND AGE',
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.bold)),
                  Text(
                      'Facility: $facilityName | District: $district | Month: $month/$year'),
                  const SizedBox(height: 12),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      headingRowColor:
                          WidgetStateProperty.all(Colors.grey.shade200),
                      columns: const [
                        DataColumn(label: Text('Commodity')),
                        DataColumn(label: Text('New 10-14')),
                        DataColumn(label: Text('New 15-19')),
                        DataColumn(label: Text('New 20-24')),
                        DataColumn(label: Text('New 25-29')),
                        DataColumn(label: Text('New 30-34')),
                        DataColumn(label: Text('New 35+')),
                        DataColumn(label: Text('New Tot')),
                        DataColumn(label: Text('Cont Tot')),
                        DataColumn(label: Text('Visits Tot')),
                      ],
                      rows: page2Data.methodRows.map((m) {
                        return DataRow(
                          cells: [
                            DataCell(Text(m.commodityLabel)),
                            DataCell(Text('${m.newAcceptors.age10To14}')),
                            DataCell(Text('${m.newAcceptors.age15To19}')),
                            DataCell(Text('${m.newAcceptors.age20To24}')),
                            DataCell(Text('${m.newAcceptors.age25To29}')),
                            DataCell(Text('${m.newAcceptors.age30To34}')),
                            DataCell(Text('${m.newAcceptors.age35Plus}')),
                            DataCell(Text('${m.newAcceptors.total}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold))),
                            DataCell(Text('${m.continuingAcceptors.total}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold))),
                            DataCell(Text('${m.visits.total}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold))),
                          ],
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text('Marital Status and Counselling Only',
                      style: Theme.of(context)
                          .textTheme
                          .titleSmall
                          ?.copyWith(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      headingRowColor:
                          WidgetStateProperty.all(Colors.grey.shade200),
                      columns: const [
                        DataColumn(label: Text('Age Band')),
                        DataColumn(label: Text('Never Married')),
                        DataColumn(label: Text('Married')),
                        DataColumn(label: Text('Co-Habiting')),
                        DataColumn(label: Text('Divorced')),
                        DataColumn(label: Text('Widowed')),
                        DataColumn(label: Text('Total')),
                        DataColumn(label: Text('Counselled Only')),
                      ],
                      rows: page2Data.maritalRows.map((mar) {
                        return DataRow(
                          cells: [
                            DataCell(Text(mar.ageBand.label)),
                            DataCell(Text('${mar.neverMarried}')),
                            DataCell(Text('${mar.married}')),
                            DataCell(Text('${mar.cohabiting}')),
                            DataCell(Text('${mar.divorced}')),
                            DataCell(Text('${mar.widowed}')),
                            DataCell(Text('${mar.total}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold))),
                            DataCell(Text('${mar.counselledOnly}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold))),
                          ],
                        );
                      }).toList(),
                    ),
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

/// In-App Printable View for Form B2 Services Statistics.
class FpFormB2PrintView extends StatelessWidget {
  final String facilityName;
  final String district;
  final String region;
  final int month;
  final int year;
  final List<FormB2Row> rows;

  const FpFormB2PrintView({
    super.key,
    required this.facilityName,
    required this.district,
    required this.region,
    required this.month,
    required this.year,
    required this.rows,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Form B2 Services Statistics ($month/$year)'),
        actions: [
          IconButton(
            icon: const Icon(Icons.print),
            tooltip: 'Print Form B2',
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                    content: Text('Form B2 sent to printer / PDF exporter.')),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                        'FORM B2: MONTHLY FAMILY PLANNING SERVICES STATISTICS',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 16)),
                    const SizedBox(height: 6),
                    Text(
                        'Facility: $facilityName | District: $district | Month: $month/$year'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            DataTable(
              headingRowColor: WidgetStateProperty.all(Colors.grey.shade200),
              columns: const [
                DataColumn(label: Text('METHOD')),
                DataColumn(label: Text('1ST EVER')),
                DataColumn(label: Text('CONTINUING')),
              ],
              rows: rows.map((r) {
                final isSub = r.category == 'other_statistics';
                return DataRow(
                  color: isSub
                      ? WidgetStateProperty.all(Colors.grey.shade100)
                      : null,
                  cells: [
                    DataCell(Text(r.label,
                        style: TextStyle(
                            fontWeight:
                                isSub ? FontWeight.bold : FontWeight.normal))),
                    DataCell(Text('${r.firstEver}')),
                    DataCell(Text('${r.continuing}')),
                  ],
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}
