import '../domain/hts_models.dart';
import '../domain/hts_logistics.dart';
import '../domain/hts_summary.dart';

class HtsPrintTemplates {
  HtsPrintTemplates._();

  /// Formats the HTC 28-column register as a printable HTML document or plain layout.
  static String formatHtcRegisterHtml({
    required String facilityName,
    required List<HtcRegisterRow2025> rows,
    required String period,
  }) {
    final buffer = StringBuffer();
    buffer.writeln('<!DOCTYPE html>');
    buffer.writeln('<html><head><meta charset="utf-8">');
    buffer.writeln('<title>HTC Register - $facilityName</title>');
    buffer.writeln('<style>');
    buffer.writeln('body { font-family: -apple-system, sans-serif; margin: 20px; font-size: 11px; color: #111; }');
    buffer.writeln('h1, h2 { margin: 0 0 6px 0; }');
    buffer.writeln('table { width: 100%; border-collapse: collapse; margin-top: 12px; }');
    buffer.writeln('th, td { border: 1px solid #999; padding: 4px 6px; text-align: left; }');
    buffer.writeln('th { background: #f0f4f8; font-size: 10px; font-weight: bold; }');
    buffer.writeln('.reactive { color: #d32f2f; font-weight: bold; }');
    buffer.writeln('.non-reactive { color: #2e7d32; }');
    buffer.writeln('</style></head><body>');
    buffer.writeln('<h2>GHANA HEALTH SERVICE — NATIONAL AIDS/STI CONTROL PROGRAMME</h2>');
    buffer.writeln('<h3>HIV TESTING AND COUNSELLING (HTC) REGISTER</h3>');
    buffer.writeln('<p><strong>Facility:</strong> $facilityName &nbsp;&nbsp;|&nbsp;&nbsp; <strong>Period:</strong> $period &nbsp;&nbsp;|&nbsp;&nbsp; <strong>Total Records:</strong> ${rows.length}</p>');

    buffer.writeln('<table>');
    buffer.writeln('<thead><tr>');
    buffer.writeln('<th>No</th>');
    buffer.writeln('<th>Date of Visit</th>');
    buffer.writeln('<th>Name of Client</th>');
    buffer.writeln('<th>Phone</th>');
    buffer.writeln('<th>Address</th>');
    buffer.writeln('<th>Reg / Folder No</th>');
    buffer.writeln('<th>Sex</th>');
    buffer.writeln('<th>Age</th>');
    buffer.writeln('<th>Marital Status</th>');
    buffer.writeln('<th>Entry Point</th>');
    buffer.writeln('<th>Testing Point</th>');
    buffer.writeln('<th>Modality</th>');
    buffer.writeln('<th>Client Type</th>');
    buffer.writeln('<th>Assay 1 (Standard Q)</th>');
    buffer.writeln('<th>Assay 2 (OraQuick)</th>');
    buffer.writeln('<th>Assay 3 (Abbott)</th>');
    buffer.writeln('<th>Final Result</th>');
    buffer.writeln('<th>HIV Type</th>');
    buffer.writeln('<th>Prev Pos</th>');
    buffer.writeln('<th>Linked Care</th>');
    buffer.writeln('<th>Linked Prev</th>');
    buffer.writeln('<th>Provider</th>');
    buffer.writeln('</tr></thead>');
    buffer.writeln('<tbody>');

    int counter = 1;
    for (final r in rows) {
      final resClass = r.finalTestResult.toLowerCase().contains('pos')
          ? 'reactive'
          : (r.finalTestResult.toLowerCase().contains('neg') ? 'non-reactive' : '');
      buffer.writeln('<tr>');
      buffer.writeln('<td>${r.serialNo ?? counter++}</td>');
      buffer.writeln('<td>${r.dateOfVisit}</td>');
      buffer.writeln('<td>${r.clientName}</td>');
      buffer.writeln('<td>${r.phoneNumber ?? "-"}</td>');
      buffer.writeln('<td>${r.traceableAddress ?? "-"}</td>');
      buffer.writeln('<td>${r.registrationNumber}</td>');
      buffer.writeln('<td>${r.sex}</td>');
      buffer.writeln('<td>${r.dateOfBirthOrAge}</td>');
      buffer.writeln('<td>${r.maritalStatus}</td>');
      buffer.writeln('<td>${r.entryPoint}</td>');
      buffer.writeln('<td>${r.testingPoint}</td>');
      buffer.writeln('<td>${r.testingModality}</td>');
      buffer.writeln('<td>${r.clientType}</td>');
      buffer.writeln('<td>${r.assay1StandardQ}</td>');
      buffer.writeln('<td>${r.assay2OraQuick ?? "-"}</td>');
      buffer.writeln('<td>${r.assay3AbbottBioline ?? "-"}</td>');
      buffer.writeln('<td class="$resClass">${r.finalTestResult}</td>');
      buffer.writeln('<td>${r.hivType ?? "-"}</td>');
      buffer.writeln('<td>${r.previouslyTestedPositive ? "Y" : "N"}</td>');
      buffer.writeln('<td>${r.linkedToHivCare ? "Y" : "N"}</td>');
      buffer.writeln('<td>${r.linkedToPrevention ? "Y" : "N"}</td>');
      buffer.writeln('<td>${r.serviceProviderName}</td>');
      buffer.writeln('</tr>');
    }

    buffer.writeln('</tbody></table>');
    buffer.writeln('</body></html>');
    return buffer.toString();
  }

  /// Formats the October 2025 National AIDS/STI Control Programme Monthly Returns Form.
  static String formatMonthlyReturnsHtml({required HtsMonthlyReport report}) {
    final buffer = StringBuffer();
    buffer.writeln('<!DOCTYPE html>');
    buffer.writeln('<html><head><meta charset="utf-8">');
    buffer.writeln('<title>NASCP Monthly HIV Returns - ${report.facilityName}</title>');
    buffer.writeln('<style>');
    buffer.writeln('body { font-family: -apple-system, sans-serif; margin: 20px; font-size: 11px; color: #111; }');
    buffer.writeln('table { width: 100%; border-collapse: collapse; margin-bottom: 20px; }');
    buffer.writeln('th, td { border: 1px solid #777; padding: 4px 6px; text-align: center; }');
    buffer.writeln('th { background: #e3edf7; font-weight: bold; }');
    buffer.writeln('th.cat { text-align: left; }');
    buffer.writeln('td.cat { text-align: left; font-weight: 500; }');
    buffer.writeln('tr.total { background: #f0f0f0; font-weight: bold; }');
    buffer.writeln('</style></head><body>');
    buffer.writeln('<h2>GHANA HEALTH SERVICE — NATIONAL AIDS/STI CONTROL PROGRAMME</h2>');
    buffer.writeln('<h3>MONTHLY HIV TESTING SERVICES (HTS) RETURNS FORM (OCTOBER 2025)</h3>');
    buffer.writeln('<p><strong>Facility:</strong> ${report.facilityName} &nbsp;|&nbsp; <strong>Subdistrict:</strong> ${report.subdistrict} &nbsp;|&nbsp; <strong>District:</strong> ${report.district} &nbsp;|&nbsp; <strong>Region:</strong> ${report.region} &nbsp;|&nbsp; <strong>Period:</strong> ${report.month}/${report.year}</p>');

    buffer.writeln('<div style="display:flex;gap:12px;margin:12px 0;">');
    buffer.writeln('<div style="border:1px solid #ccc;padding:8px 12px;border-radius:4px;"><strong>Total Tests:</strong> ${report.totalTests}</div>');
    buffer.writeln('<div style="border:1px solid #ccc;padding:8px 12px;border-radius:4px;"><strong>Clients Tested:</strong> ${report.totalClientsTested}</div>');
    buffer.writeln('<div style="border:1px solid #ccc;padding:8px 12px;border-radius:4px;"><strong>Newly Positive:</strong> ${report.totalNewlyPositive}</div>');
    buffer.writeln('<div style="border:1px solid #ccc;padding:8px 12px;border-radius:4px;"><strong>Total Negative:</strong> ${report.totalNegative}</div>');
    buffer.writeln('<div style="border:1px solid #ccc;padding:8px 12px;border-radius:4px;"><strong>Linked to Care:</strong> ${report.totalLinkedCare}</div>');
    buffer.writeln('</div>');

    void renderTable(String title, Map<String, HtsCategoryMetrics> metrics, List<String> categories) {
      buffer.writeln('<h4>$title</h4>');
      buffer.writeln('<table>');
      buffer.writeln('<thead>');
      buffer.writeln('<tr><th rowspan="2" class="cat">Category</th><th rowspan="2">Sex</th><th>HIV Tests</th><th>Clients Tested</th><th>Tested Positive</th><th>Previously Pos</th><th>Newly Pos</th><th>Tested Negative</th><th>Linked Care</th><th>Linked Prev</th></tr>');
      buffer.writeln('</thead><tbody>');

      for (final cat in categories) {
        for (final sex in ['Male', 'Female']) {
          final m = metrics['${cat}_$sex'] ?? HtsCategoryMetrics.empty(cat, sex);
          buffer.writeln('<tr>');
          if (sex == 'Male') {
            buffer.writeln('<td rowspan="2" class="cat">${m.category}</td>');
          }
          buffer.writeln('<td>$sex</td>');
          buffer.writeln('<td>${m.hivTests}</td>');
          buffer.writeln('<td>${m.clientsTested}</td>');
          buffer.writeln('<td>${m.testedPositive}</td>');
          buffer.writeln('<td>${m.previouslyPositive}</td>');
          buffer.writeln('<td>${m.newlyPositive}</td>');
          buffer.writeln('<td>${m.testedNegative}</td>');
          buffer.writeln('<td>${m.linkedHivCare}</td>');
          buffer.writeln('<td>${m.linkedPrevention}</td>');
          buffer.writeln('</tr>');
        }
      }
      buffer.writeln('</tbody></table>');
    }

    renderTable('1. HIV Testing by Age Group and Sex', report.ageSexMetrics, HtsSummaryCompiler.ageGroups);
    renderTable('2. HIV Testing by Population Category', report.populationMetrics, HtsSummaryCompiler.populations);
    renderTable('3. HIV Testing by Testing Point', report.testingPointMetrics, HtsSummaryCompiler.testingPoints);
    renderTable('4. HIV Testing by Entry Point', report.entryPointMetrics, HtsSummaryCompiler.entryPoints);
    renderTable('5. HIV Testing by Organisation', report.organisationMetrics, HtsSummaryCompiler.organisations);

    buffer.writeln('</body></html>');
    return buffer.toString();
  }

  /// Formats the Monthly Test Kit Consumption Register.
  static String formatMonthlyConsumptionHtml({
    required HtsMonthlyConsumption consumption,
  }) {
    final buffer = StringBuffer();
    buffer.writeln('<!DOCTYPE html>');
    buffer.writeln('<html><head><meta charset="utf-8">');
    buffer.writeln('<title>Monthly Test Kit Consumption Register - ${consumption.facilityName}</title>');
    buffer.writeln('<style>');
    buffer.writeln('body { font-family: -apple-system, sans-serif; margin: 20px; font-size: 11px; }');
    buffer.writeln('table { width: 100%; border-collapse: collapse; margin-top: 12px; }');
    buffer.writeln('th, td { border: 1px solid #777; padding: 6px; text-align: center; }');
    buffer.writeln('th { background: #e8eaf6; font-weight: bold; }');
    buffer.writeln('.disc { background: #ffebee; color: #c62828; font-weight: bold; }');
    buffer.writeln('</style></head><body>');
    buffer.writeln('<h2>GHANA HEALTH SERVICE — COMMODITY MANAGEMENT</h2>');
    buffer.writeln('<h3>MONTHLY HIV RAPID TEST KIT CONSUMPTION REGISTER</h3>');
    buffer.writeln('<p><strong>Facility:</strong> ${consumption.facilityName} &nbsp;|&nbsp; <strong>Period:</strong> ${consumption.month}/${consumption.year} &nbsp;|&nbsp; <strong>Reporting Officer:</strong> ${consumption.reportingWorker}</p>');

    buffer.writeln('<table>');
    buffer.writeln('<thead><tr>');
    buffer.writeln('<th>Product Description</th>');
    buffer.writeln('<th>Beginning Balance</th>');
    buffer.writeln('<th>Received</th>');
    buffer.writeln('<th>Used (Testing)</th>');
    buffer.writeln('<th>Transfers Out</th>');
    buffer.writeln('<th>Losses / Wastage</th>');
    buffer.writeln('<th>Calculated Closing</th>');
    buffer.writeln('<th>Physical Ending Balance</th>');
    buffer.writeln('<th>Discrepancy</th>');
    buffer.writeln('</tr></thead>');
    buffer.writeln('<tbody>');

    for (final item in consumption.items) {
      final discClass = item.hasDiscrepancy ? 'class="disc"' : '';
      buffer.writeln('<tr>');
      buffer.writeln('<td style="text-align:left;"><strong>${item.displayName}</strong></td>');
      buffer.writeln('<td>${item.beginningBalance}</td>');
      buffer.writeln('<td>${item.received}</td>');
      buffer.writeln('<td>${item.used}</td>');
      buffer.writeln('<td>${item.transfersOut}</td>');
      buffer.writeln('<td>${item.wastedDamagedExpired}</td>');
      buffer.writeln('<td>${item.calculatedBalance}</td>');
      buffer.writeln('<td>${item.endingBalance}</td>');
      buffer.writeln('<td $discClass>${item.discrepancy == 0 ? "0 (Match)" : item.discrepancy}</td>');
      buffer.writeln('</tr>');
    }

    buffer.writeln('</tbody></table>');
    buffer.writeln('</body></html>');
    return buffer.toString();
  }
}

