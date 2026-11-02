import '../domain/opd_dhims2.dart';

/// Printable HTML generator for OPD DHIMS2 statutory returns:
/// - GHS-DHIMS2-ATT-01: Statement of Outpatient Attendance (A4 Portrait)
/// - GHS-DHIMS2-MOB-01: Monthly Outpatient Morbidity Return (A4 Landscape)
abstract final class OpdPrintLayout {
  /// Generates the complete, self-contained A4 portrait HTML document for Statement of Outpatient Attendance.
  static String generateStatementA4Html({
    required String facilityName,
    String region = '',
    String district = '',
    String subdistrict = '',
    required DateTime month,
    required String monthLabel,
    required Map<int, Map<String, int>> cells,
    required int totalAttendance,
    int excludedSex = 0,
  }) {
    const keys = [
      'ins_new_m',
      'ins_new_f',
      'ins_old_m',
      'ins_old_f',
      'non_new_m',
      'non_new_f',
      'non_old_m',
      'non_old_f',
    ];

    // Compute column totals
    final colTotals = List<int>.filled(keys.length, 0);
    var grandTotal = 0;

    final buffer = StringBuffer();
    buffer.writeln('''<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <title>Statement of Outpatient Attendance - $monthLabel</title>
  <style>
    @page {
      size: A3 portrait;
      margin: 8mm 10mm;
    }
    * {
      box-sizing: border-box;
      -webkit-print-color-adjust: exact !important;
      print-color-adjust: exact !important;
    }
    body {
      font-family: Arial, Helvetica, sans-serif;
      margin: 0;
      padding: 0;
      color: #0f172a;
      background: #ffffff;
      font-size: 11px;
      line-height: 1.25;
    }
    .page-container {
      width: 190mm;
      margin: 0 auto;
      background: #ffffff;
    }
    @media screen {
      body {
        background: #f1f5f9;
        padding: 24px 0;
      }
      .page-container {
        padding: 10mm 12mm;
        box-shadow: 0 4px 6px -1px rgba(0, 0, 0, 0.1), 0 2px 4px -1px rgba(0, 0, 0, 0.06);
        border: 1px solid #cbd5e1;
        border-radius: 4px;
        margin-bottom: 24px;
      }
    }
    @media print {
      body { background: #ffffff; }
      .no-print { display: none !important; }
      .page-container { padding: 0; box-shadow: none; border: none; }
    }
    .ghs-header {
      text-align: center;
      margin-bottom: 12px;
    }
    .ghs-sub {
      font-size: 10px;
      font-weight: 700;
      letter-spacing: 1px;
      color: #475569;
      text-transform: uppercase;
    }
    .header-title {
      font-size: 16px;
      font-weight: 800;
      text-align: center;
      text-transform: uppercase;
      letter-spacing: 0.5px;
      color: #0f172a;
      margin: 4px 0 2px 0;
    }
    .form-code {
      font-size: 10px;
      font-weight: 700;
      color: #64748b;
      letter-spacing: 0.5px;
    }
    .meta-row {
      display: flex;
      justify-content: space-between;
      align-items: flex-end;
      margin: 12px 0 10px 0;
      font-size: 12px;
    }
    .meta-col {
      display: flex;
      align-items: baseline;
    }
    .meta-label {
      color: #0f172a;
      font-weight: 700;
    }
    .meta-value {
      color: #0d766e;
      font-weight: 700;
      border-bottom: 1.5px solid #0d766e;
      padding: 0 8px 1px 8px;
      margin-left: 6px;
      min-width: 120px;
    }
    .divider {
      height: 1.5px;
      background: #cbd5e1;
      margin-bottom: 12px;
    }
    table {
      width: 100%;
      border-collapse: collapse;
      border: 1px solid #cbd5e1;
      font-size: 10.5px;
    }
    th, td {
      border: 1px solid #cbd5e1;
      padding: 5px 6px;
      text-align: center;
    }
    th {
      background-color: #efece6;
      color: #0f172a;
      font-weight: 800;
      font-size: 10.5px;
      vertical-align: middle;
    }
    th.group-th {
      background-color: #e2e8f0;
      font-size: 11px;
      letter-spacing: 0.3px;
    }
    .col-age {
      text-align: left;
      font-weight: 700;
      white-space: nowrap;
    }
    .num {
      text-align: right;
      padding-right: 8px;
    }
    .nonzero {
      font-weight: 700;
      color: #0f172a;
    }
    .zero {
      color: #94a3b8;
    }
    .row-total {
      font-weight: 700;
      background-color: #f8fafc;
    }
    .total-row td {
      background-color: #f1f5f9;
      font-weight: 800;
      border-top: 2px solid #94a3b8;
      border-bottom: 2px solid #94a3b8;
      font-size: 11px;
    }
    .endorsement-row {
      margin-top: 24px;
      padding-top: 12px;
      display: flex;
      justify-content: space-between;
      align-items: flex-end;
      font-size: 11px;
      font-weight: 700;
      color: #0f172a;
    }
    .endorsement-field {
      display: flex;
      align-items: baseline;
    }
    .endorsement-line {
      display: inline-block;
      border-bottom: 1.5px solid #0f172a;
      min-width: 150px;
      margin-left: 8px;
      height: 16px;
    }
  </style>
</head>
<body>
  <div class="page-container">
    <div class="ghs-header">
      <div class="ghs-sub">Ministry of Health &bull; Ghana Health Service</div>
      <div class="header-title">Statement of Outpatient Attendance</div>
    </div>

    <div class="meta-row" style="flex-wrap: wrap; gap: 10px;">
      <div class="meta-col">
        <span class="meta-label">Facility Name:</span>
        <span class="meta-value" style="min-width: 110px;">$facilityName</span>
      </div>
      <div class="meta-col">
        <span class="meta-label">Region:</span>
        <span class="meta-value" style="min-width: 80px;">$region</span>
      </div>
      <div class="meta-col">
        <span class="meta-label">District:</span>
        <span class="meta-value" style="min-width: 90px;">$district</span>
      </div>
      <div class="meta-col">
        <span class="meta-label">Sub-District:</span>
        <span class="meta-value" style="min-width: 90px;">$subdistrict</span>
      </div>
      <div class="meta-col">
        <span class="meta-label">Month / Year:</span>
        <span class="meta-value" style="min-width: 100px;">$monthLabel</span>
      </div>
    </div>

    <div class="divider"></div>

    <table>
      <thead>
        <tr>
          <th rowspan="2" style="width: 100px;">Age Group</th>
          <th colspan="2" class="group-th">Insured New</th>
          <th colspan="2" class="group-th">Insured Old (Re-att)</th>
          <th colspan="2" class="group-th">Non-Insured New</th>
          <th colspan="2" class="group-th">Non-Insured Old</th>
          <th rowspan="2" class="row-total" style="width: 60px;">Total</th>
        </tr>
        <tr>
          <th>M</th>
          <th>F</th>
          <th>M</th>
          <th>F</th>
          <th>M</th>
          <th>F</th>
          <th>M</th>
          <th>F</th>
        </tr>
      </thead>
      <tbody>''');

    for (var band = 0; band < OpdDhims2Reports.ageBands.length; band++) {
      final bandName = OpdDhims2Reports.ageBands[band];
      final values = keys.map((k) => cells[band]?[k] ?? 0).toList();
      final rowTotal = values.fold(0, (a, b) => a + b);
      grandTotal += rowTotal;

      for (var i = 0; i < values.length; i++) {
        colTotals[i] += values[i];
      }

      buffer.writeln('''        <tr>
          <td class="col-age">$bandName</td>''');
      for (final v in values) {
        final cls = v > 0 ? 'num nonzero' : 'num zero';
        buffer.writeln('          <td class="$cls">$v</td>');
      }
      buffer.writeln('''          <td class="num row-total">${rowTotal > 0 ? "<strong>$rowTotal</strong>" : '<span class="zero">0</span>'}</td>
        </tr>''');
    }

    buffer.writeln('''        <tr class="total-row">
          <td class="col-age"><strong>TOTAL</strong></td>''');
    for (final ct in colTotals) {
      buffer.writeln('          <td class="num">$ct</td>');
    }
    buffer.writeln('''          <td class="num"><strong>$grandTotal</strong></td>
        </tr>
      </tbody>
    </table>

    <div class="endorsement-row">
      <div class="endorsement-field">
        <span>Facility In-Charge:</span>
        <span class="endorsement-line" style="min-width: 180px;"></span>
      </div>
      <div class="endorsement-field">
        <span>Signature:</span>
        <span class="endorsement-line" style="min-width: 140px;"></span>
      </div>
      <div class="endorsement-field">
        <span>Date:</span>
        <span class="endorsement-line" style="min-width: 110px;"></span>
      </div>
    </div>
  </div>
</body>
</html>''');

    return buffer.toString();
  }

  /// Generates the complete, self-contained A4 landscape HTML document for Monthly Outpatient Morbidity Return.
  static String generateMorbidityA4Html({
    required String facilityName,
    String region = '',
    String district = '',
    String subdistrict = '',
    required DateTime month,
    required String monthLabel,
    required Map<String, List<int>> counts,
    required int unmappedCount,
  }) {
    final buffer = StringBuffer();
    buffer.writeln('''<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <title>Monthly Outpatient Morbidity Return - $monthLabel</title>
  <style>
    @page {
      size: A3 landscape;
      margin: 6mm 8mm;
    }
    * {
      box-sizing: border-box;
      -webkit-print-color-adjust: exact !important;
      print-color-adjust: exact !important;
    }
    body {
      font-family: Arial, Helvetica, sans-serif;
      margin: 0;
      padding: 0;
      color: #0f172a;
      background: #ffffff;
      font-size: 9.5px;
      line-height: 1.2;
    }
    .page-container {
      width: 280mm;
      margin: 0 auto;
      background: #ffffff;
    }
    @media screen {
      body {
        background: #f1f5f9;
        padding: 20px 0;
      }
      .page-container {
        padding: 8mm 10mm;
        box-shadow: 0 4px 6px -1px rgba(0, 0, 0, 0.1);
        border: 1px solid #cbd5e1;
        border-radius: 4px;
        margin-bottom: 20px;
      }
    }
    @media print {
      body { background: #ffffff; }
      .page-container { padding: 0; box-shadow: none; border: none; }
    }
    .ghs-header {
      text-align: center;
      margin-bottom: 8px;
    }
    .ghs-sub {
      font-size: 9px;
      font-weight: 700;
      letter-spacing: 1px;
      color: #475569;
      text-transform: uppercase;
    }
    .header-title {
      font-size: 15px;
      font-weight: 800;
      text-transform: uppercase;
      letter-spacing: 0.5px;
      color: #0f172a;
      margin: 2px 0;
    }
    .form-code {
      font-size: 9px;
      font-weight: 700;
      color: #64748b;
    }
    .meta-row {
      display: flex;
      justify-content: space-between;
      align-items: flex-end;
      margin: 8px 0 8px 0;
      font-size: 11px;
    }
    .meta-col {
      display: flex;
      align-items: baseline;
    }
    .meta-label {
      color: #0f172a;
      font-weight: 700;
    }
    .meta-value {
      color: #0d766e;
      font-weight: 700;
      border-bottom: 1.5px solid #0d766e;
      padding: 0 8px 1px 8px;
      margin-left: 6px;
    }
    .divider {
      height: 1px;
      background: #cbd5e1;
      margin-bottom: 8px;
    }
    table {
      width: 100%;
      border-collapse: collapse;
      border: 1px solid #cbd5e1;
      font-size: 8.5px;
    }
    th, td {
      border: 1px solid #cbd5e1;
      padding: 3px 2px;
      text-align: center;
    }
    th {
      background-color: #efece6;
      color: #0f172a;
      font-weight: 700;
    }
    .group-hdr td {
      background-color: #e2e8f0;
      font-weight: 800;
      text-align: left;
      font-size: 9px;
      padding: 4px 6px;
    }
    .cond-name {
      text-align: left;
      white-space: nowrap;
      padding-left: 5px;
      font-weight: 600;
      max-width: 180px;
      overflow: hidden;
      text-overflow: ellipsis;
    }
    .num {
      text-align: right;
      padding-right: 3px;
    }
    .nonzero {
      font-weight: 700;
      color: #0f172a;
    }
    .zero {
      color: #cbd5e1;
    }
    .total-col {
      font-weight: 700;
      background-color: #f8fafc;
    }
    .endorsement-row {
      margin-top: 20px;
      padding-top: 10px;
      display: flex;
      justify-content: space-between;
      align-items: flex-end;
      font-size: 10.5px;
      font-weight: 700;
      color: #0f172a;
    }
    .endorsement-field {
      display: flex;
      align-items: baseline;
    }
    .endorsement-line {
      display: inline-block;
      border-bottom: 1.5px solid #0f172a;
      min-width: 160px;
      margin-left: 8px;
      height: 14px;
    }
  </style>
</head>
<body>
  <div class="page-container">
    <div class="ghs-header">
      <div class="ghs-sub">Ministry of Health &bull; Ghana Health Service</div>
      <div class="header-title">Monthly Outpatient Morbidity Return</div>
    </div>

    <div class="meta-row" style="flex-wrap: wrap; gap: 10px;">
      <div class="meta-col">
        <span class="meta-label">Facility Name:</span>
        <span class="meta-value">$facilityName</span>
      </div>
      <div class="meta-col">
        <span class="meta-label">Region:</span>
        <span class="meta-value" style="min-width: 80px;">$region</span>
      </div>
      <div class="meta-col">
        <span class="meta-label">District:</span>
        <span class="meta-value" style="min-width: 90px;">$district</span>
      </div>
      <div class="meta-col">
        <span class="meta-label">Sub-District:</span>
        <span class="meta-value" style="min-width: 90px;">$subdistrict</span>
      </div>
      <div class="meta-col">
        <span class="meta-label">Month / Year:</span>
        <span class="meta-value">$monthLabel</span>
      </div>
    </div>

    <div class="divider"></div>

    <table>
      <thead>
        <tr>
          <th rowspan="2" style="width: 180px;">Disease / Condition</th>
          <th colspan="12" style="background: #e0f2fe;">MALE (Age Bands)</th>
          <th colspan="12" style="background: #fce7f3;">FEMALE (Age Bands)</th>
          <th rowspan="2" class="total-col" style="width: 32px;">Tot M</th>
          <th rowspan="2" class="total-col" style="width: 32px;">Tot F</th>
          <th rowspan="2" class="total-col" style="width: 36px;">Grand</th>
        </tr>
        <tr>
          <th>&lt;28d</th><th>1-11m</th><th>1-4y</th><th>5-9y</th><th>10-14</th><th>15-17</th>
          <th>18-19</th><th>20-34</th><th>35-49</th><th>50-59</th><th>60-69</th><th>70+</th>
          <th>&lt;28d</th><th>1-11m</th><th>1-4y</th><th>5-9y</th><th>10-14</th><th>15-17</th>
          <th>18-19</th><th>20-34</th><th>35-49</th><th>50-59</th><th>60-69</th><th>70+</th>
        </tr>
      </thead>
      <tbody>''');

    for (final group in OpdDhims2Reports.morbidityGroups) {
      buffer.writeln('''        <tr class="group-hdr">
          <td colspan="28">${group.name}</td>
        </tr>''');

      for (final condition in group.conditions) {
        final values = counts[condition] ?? List<int>.filled(24, 0);
        final totM = values.take(12).fold(0, (a, b) => a + b);
        final totF = values.skip(12).fold(0, (a, b) => a + b);
        final grand = totM + totF;

        buffer.writeln('''        <tr>
          <td class="cond-name">$condition</td>''');
        for (final v in values) {
          final cls = v > 0 ? 'num nonzero' : 'num zero';
          buffer.writeln('          <td class="$cls">$v</td>');
        }
        buffer.writeln('''          <td class="num total-col">${totM > 0 ? totM : '<span class="zero">0</span>'}</td>
          <td class="num total-col">${totF > 0 ? totF : '<span class="zero">0</span>'}</td>
          <td class="num total-col" style="font-weight: 800;">${grand > 0 ? grand : '<span class="zero">0</span>'}</td>
        </tr>''');
      }
    }

    // Calculate column totals across all conditions
    final colTotals = List<int>.filled(24, 0);
    for (final values in counts.values) {
      for (var i = 0; i < 24 && i < values.length; i++) {
        colTotals[i] += values[i];
      }
    }
    final grandTotM = colTotals.take(12).fold(0, (a, b) => a + b);
    final grandTotF = colTotals.skip(12).fold(0, (a, b) => a + b);
    final overallGrand = grandTotM + grandTotF;

    buffer.writeln('''        <tr class="total-row" style="background-color: #f1f5f9; font-weight: 800; border-top: 2px solid #94a3b8; border-bottom: 2px solid #94a3b8;">
          <td class="cond-name" style="font-weight: 800;">TOTAL</td>''');
    for (final v in colTotals) {
      final cls = v > 0 ? 'num nonzero' : 'num zero';
      buffer.writeln('          <td class="$cls" style="font-weight: 800;">$v</td>');
    }
    buffer.writeln('''          <td class="num total-col" style="font-weight: 800;">$grandTotM</td>
          <td class="num total-col" style="font-weight: 800;">$grandTotF</td>
          <td class="num total-col" style="font-weight: 800; background-color: #e2e8f0;">$overallGrand</td>
        </tr>''');

    buffer.writeln('''      </tbody>
    </table>

    <div class="endorsement-row">
      <div class="endorsement-field">
        <span>Facility In-Charge:</span>
        <span class="endorsement-line" style="min-width: 200px;"></span>
      </div>
      <div class="endorsement-field">
        <span>Signature:</span>
        <span class="endorsement-line" style="min-width: 160px;"></span>
      </div>
      <div class="endorsement-field">
        <span>Date:</span>
        <span class="endorsement-line" style="min-width: 120px;"></span>
      </div>
    </div>
  </div>
</body>
</html>''');

    return buffer.toString();
  }
}
