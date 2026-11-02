import '../domain/idsr_reports.dart';

/// Generates authentic, high-fidelity A4 portrait HTML documents for IDSR returns.
///
/// Designed to exactly replicate the scanned physical GHS DHIMS2 layouts:
/// - Weekly: NOTIFIABLE DISEASES AND EVENTS (SUSPECTED) with 24 conditions.
/// - Monthly: MONTHLY IDSR REPORT / NOTIFIABLE DISEASES AND EVENTS with 44 conditions.
abstract final class IdsrPrintLayout {
  /// Generates the complete, self-contained A4 portrait HTML document for Weekly IDSR.
  static String generateWeeklyA4Html(
    IdsrWeeklyReport report, {
    String region = '',
    String district = '',
    String subdistrict = '',
  }) {
    final buffer = StringBuffer();
    buffer.writeln('''<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <title>IDSR Weekly Epidemic-Prone Diseases Return - ${report.epiWeekLabel}</title>
  <style>
    @page {
      size: A4 portrait;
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
    .header-title {
      font-size: 17px;
      font-weight: 800;
      text-align: center;
      text-transform: uppercase;
      letter-spacing: 0.5px;
      color: #0f172a;
      margin-top: 8px;
      margin-bottom: 16px;
    }
    .meta-row {
      display: flex;
      justify-content: space-between;
      align-items: flex-end;
      margin-bottom: 12px;
      font-size: 13px;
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
      padding: 0 8px 2px 8px;
      margin-left: 6px;
      min-width: 140px;
    }
    .divider {
      height: 1.5px;
      background: #cbd5e1;
      margin-bottom: 14px;
    }
    table {
      width: 100%;
      border-collapse: collapse;
      border: 1px solid #cbd5e1;
      font-size: 11px;
    }
    th {
      background-color: #efece6;
      border: 1px solid #cbd5e1;
      padding: 8px 6px;
      font-weight: 800;
      color: #0f172a;
      text-align: center;
    }
    td {
      border: 1px solid #cbd5e1;
      padding: 5px 6px;
      color: #0f172a;
    }
    .col-num { width: 36px; text-align: center; font-weight: 700; }
    .col-condition { text-align: left; font-weight: 600; }
    .col-val { width: 105px; text-align: center; font-weight: 500; }
    .col-deaths { width: 80px; text-align: center; font-weight: 500; }
    .col-lab { width: 120px; text-align: center; font-weight: 500; }
    .val-active { font-weight: 800; color: #0f172a; }
    .death-active { font-weight: 800; color: #b91c1c; }
    .total-row td {
      background-color: #f8fafc;
      font-weight: 800;
      padding: 8px 6px;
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
    <div class="header-title">NOTIFIABLE DISEASES AND EVENTS (SUSPECTED)</div>
    <div class="meta-row" style="flex-wrap: wrap; gap: 10px; font-size: 11.5px;">
      <div class="meta-col">
        <span class="meta-label">Facility Name:</span>
        <span class="meta-value" style="min-width: 110px;">${report.facilityName}</span>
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
        <span class="meta-label">Epi Week / Year:</span>
        <span class="meta-value" style="min-width: 100px;">${report.epiWeekLabel}</span>
      </div>
    </div>
    <div class="divider"></div>
    <table>
      <thead>
        <tr>
          <th class="col-num">#</th>
          <th class="col-condition">Notifiable Diseases and Events</th>
          <th class="col-val">Suspected<br>Cases</th>
          <th class="col-deaths">Deaths</th>
          <th class="col-lab">Lab confirmed<br>cases</th>
        </tr>
      </thead>
      <tbody>''');

    for (final row in report.rows) {
      final valClass = row.suspected > 0 ? 'col-val val-active' : 'col-val';
      final deathClass =
          row.deaths > 0 ? 'col-deaths death-active' : 'col-deaths';
      final labClass = row.labConfirmed > 0 ? 'col-lab val-active' : 'col-lab';

      buffer.writeln('''        <tr>
          <td class="col-num">${row.number}</td>
          <td class="col-condition">${row.condition}</td>
          <td class="$valClass">${row.suspected}</td>
          <td class="$deathClass">${row.deaths}</td>
          <td class="$labClass">${row.labConfirmed}</td>
        </tr>''');
    }

    buffer.writeln('''        <tr class="total-row">
          <td class="col-num"></td>
          <td class="col-condition">TOTAL</td>
          <td class="col-val">${report.totalSuspected}</td>
          <td class="col-deaths">${report.totalDeaths}</td>
          <td class="col-lab">${report.totalLabConfirmed}</td>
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

  /// Generates the complete, self-contained A4 portrait HTML document for Monthly IDSR.
  static String generateMonthlyA4Html(
    IdsrMonthlyReport report, {
    String region = '',
    String district = '',
    String subdistrict = '',
  }) {
    final buffer = StringBuffer();
    buffer.writeln('''<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <title>Monthly IDSR Report - ${report.monthLabel}</title>
  <style>
    @page {
      size: A4 portrait;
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
      font-size: 10px;
      line-height: 1.2;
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
        padding: 8mm 12mm;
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
    .header-title {
      font-size: 18px;
      font-weight: 800;
      text-align: center;
      text-transform: uppercase;
      letter-spacing: 0.5px;
      color: #0f172a;
      margin-top: 4px;
      margin-bottom: 2px;
    }
    .header-subtitle {
      font-size: 12px;
      font-weight: 700;
      text-align: center;
      text-transform: uppercase;
      letter-spacing: 0.5px;
      color: #1e293b;
      margin-bottom: 12px;
    }
    .meta-row {
      display: flex;
      justify-content: space-between;
      align-items: flex-end;
      margin-bottom: 10px;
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
      padding: 0 8px 2px 8px;
      margin-left: 6px;
      min-width: 140px;
    }
    .divider {
      height: 1.5px;
      background: #cbd5e1;
      margin-bottom: 10px;
    }
    table {
      width: 100%;
      border-collapse: collapse;
      border: 1px solid #cbd5e1;
      font-size: 10px;
    }
    th {
      background-color: #efece6;
      border: 1px solid #cbd5e1;
      padding: 5px 4px;
      font-weight: 800;
      color: #0f172a;
      text-align: center;
    }
    td {
      border: 1px solid #cbd5e1;
      padding: 3px 5px;
      color: #0f172a;
    }
    .col-num { width: 32px; text-align: center; font-weight: 700; }
    .col-condition { text-align: left; font-weight: 600; }
    .col-val { width: 95px; text-align: center; font-weight: 500; }
    .col-deaths { width: 75px; text-align: center; font-weight: 500; }
    .col-lab { width: 110px; text-align: center; font-weight: 500; }
    .val-active { font-weight: 800; color: #0f172a; }
    .death-active { font-weight: 800; color: #b91c1c; }
    .total-row td {
      background-color: #f8fafc;
      font-weight: 800;
      padding: 6px 4px;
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
      min-width: 150px;
      margin-left: 8px;
      height: 15px;
    }
  </style>
</head>
<body>
  <div class="page-container">
    <div class="header-title">MONTHLY IDSR REPORT</div>
    <div class="header-subtitle">NOTIFIABLE DISEASES AND EVENTS</div>
    <div class="meta-row" style="flex-wrap: wrap; gap: 10px; font-size: 11px;">
      <div class="meta-col">
        <span class="meta-label">Facility Name:</span>
        <span class="meta-value" style="min-width: 110px;">${report.facilityName}</span>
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
        <span class="meta-label">Month/Year:</span>
        <span class="meta-value" style="min-width: 100px;">${report.monthLabel}</span>
      </div>
    </div>
    <div class="divider"></div>
    <table>
      <thead>
        <tr>
          <th class="col-num">#</th>
          <th class="col-condition">Notifiable Diseases and Events</th>
          <th class="col-val">Suspected<br>Cases</th>
          <th class="col-deaths">Deaths</th>
          <th class="col-lab">Lab confirmed<br>cases</th>
        </tr>
      </thead>
      <tbody>''');

    for (final row in report.rows) {
      final valClass = row.suspected > 0 ? 'col-val val-active' : 'col-val';
      final deathClass =
          row.deaths > 0 ? 'col-deaths death-active' : 'col-deaths';
      final labClass = row.labConfirmed > 0 ? 'col-lab val-active' : 'col-lab';

      buffer.writeln('''        <tr>
          <td class="col-num">${row.number}</td>
          <td class="col-condition">${row.condition}</td>
          <td class="$valClass">${row.suspected}</td>
          <td class="$deathClass">${row.deaths}</td>
          <td class="$labClass">${row.labConfirmed}</td>
        </tr>''');
    }

    buffer.writeln('''        <tr class="total-row">
          <td class="col-num"></td>
          <td class="col-condition">TOTAL</td>
          <td class="col-val">${report.totalSuspected}</td>
          <td class="col-deaths">${report.totalDeaths}</td>
          <td class="col-lab">${report.totalLabConfirmed}</td>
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
}

