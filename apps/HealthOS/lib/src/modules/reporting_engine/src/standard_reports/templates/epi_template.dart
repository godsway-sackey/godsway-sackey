// Generated from Standard_reports/monthly_vaccination_report.html
abstract final class EpiTemplate {
  static const String html = r"""<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>GHS - Monthly Vaccination Report</title>
  <script src="https://cdn.tailwindcss.com"></script>
  <style>
    @media print {
      body {
        background-color: #ffffff !important;
        padding: 0 !important;
        margin: 0 !important;
      }
      .no-print {
        display: none !important;
      }
      .page-sheet {
        box-shadow: none !important;
        border: none !important;
        margin: 0 auto !important;
        padding: 6mm 8mm !important;
        width: 100% !important;
        max-width: 100% !important;
        page-break-after: always;
      }
      .page-break {
        page-break-before: always;
      }
      @page {
        size: A3 landscape;
        margin: 6mm 8mm;
      }
    }

    body {
      font-family: Arial, "Liberation Sans", Helvetica, sans-serif;
      color: #000000;
      background-color: #e5e7eb;
      -webkit-font-smoothing: antialiased;
    }

    table {
      border-collapse: collapse;
      width: 100%;
      table-layout: fixed;
    }

    th, td {
      border: 1px solid #111827;
      padding: 2.5px 3px;
      font-size: 10px;
      line-height: 1.15;
      vertical-align: middle;
      color: #000;
      text-align: center;
    }

    th {
      font-weight: 700;
      background-color: #ffffff;
    }

    .section-header-row {
      background-color: #e5e7eb;
      font-weight: bold;
      text-align: left !important;
      padding-left: 4px !important;
      font-size: 10.5px;
    }

    .text-left-cell {
      text-align: left !important;
      padding-left: 4px !important;
    }

    .cell-data {
      height: 18px;
    }

    .solid-line {
      border-bottom: 1px solid #111827;
      display: inline-block;
      height: 14px;
      vertical-align: bottom;
    }

    /* Cross-hatch diagonal shading pattern for disabled cells */
    .hatched-na {
      background-color: #d1d5db;
      background-image: repeating-linear-gradient(
        45deg,
        #9ca3af,
        #9ca3af 2px,
        #d1d5db 2px,
        #d1d5db 6px
      );
    }
  </style>
</head>
<body class="py-6 px-2 flex flex-col items-center">

  <!-- Action Bar -->
  <div class="no-print w-full max-w-[850px] mb-3 flex items-center justify-between bg-white px-4 py-2.5 rounded-lg border border-gray-300 shadow-sm text-sm">
    <div class="flex items-center space-x-2 text-gray-800 font-medium">
      <span class="w-3 h-3 rounded-full bg-blue-600 inline-block"></span>
      <span class="font-bold">GHS Monthly Vaccination Report (A4 Portrait - Front & Back)</span>
    </div>
    <div class="flex items-center gap-3">
      <button onclick="window.print()" class="px-4 py-1.5 bg-neutral-900 hover:bg-black text-white rounded font-semibold shadow-sm transition flex items-center gap-2 text-xs">
        <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24"><path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M17 17h2a2 2 0 002-2v-4a2 2 0 00-2-2H5a2 2 0 00-2 2v4a2 2 0 002 2h2m2 4h6a2 2 0 002-2v-4H7v4a2 2 0 002 2zm8-12V5a2 2 0 00-2-2H9a2 2 0 00-2 2v4h10z" /></svg>
        Print Both Pages (A4 Portrait)
      </button>
    </div>
  </div>

  <!-- ========================================================================= -->
  <!-- PAGE 1 (SECTIONS 1 TO 9)                                                  -->
  <!-- ========================================================================= -->
  <div class="page-sheet w-full max-w-[850px] bg-white p-6 shadow-xl border border-gray-400 mb-6">
    
    <!-- Header Titles -->
    <div class="text-center mb-2">
      <h2 class="text-[12px] font-bold uppercase tracking-tight">MINISTRY OF HEALTH / GHANA HEALTH SERVICE</h2>
      <h3 class="text-[11px] font-bold uppercase tracking-tight">EXPANDED PROGRAMME ON IMMUNISATION</h3>
      <h1 class="text-[14px] font-extrabold uppercase tracking-wide mt-0.5">MONTHLY VACCINATION REPORT</h1>
    </div>

    <!-- Metadata Fields -->
    <div class="text-[11px] font-bold text-black mb-3">
      <div class="flex justify-between items-end mb-1.5">
        <div class="flex items-end w-[30%]">
          <span class="whitespace-nowrap mr-1">Region:</span>
          <span class="solid-line flex-grow"></span>
        </div>
        <div class="flex items-end w-[28%]">
          <span class="whitespace-nowrap mr-1">District:</span>
          <span class="solid-line flex-grow"></span>
        </div>
        <div class="flex items-end w-[38%]">
          <span class="whitespace-nowrap mr-1">Name of Reporting Facility:</span>
          <span class="solid-line flex-grow"></span>
        </div>
      </div>
      <div class="flex justify-between items-end">
        <div class="flex items-end w-[34%]">
          <span class="whitespace-nowrap mr-1">Sub-District:</span>
          <span class="solid-line flex-grow"></span>
        </div>
        <div class="flex items-end w-[30%]">
          <span class="whitespace-nowrap mr-1">Month:</span>
          <span class="solid-line flex-grow"></span>
        </div>
        <div class="flex items-end w-[22%]">
          <span class="whitespace-nowrap mr-1">Year:</span>
          <span class="solid-line flex-grow"></span>
        </div>
      </div>
    </div>

    <!-- Top Two Columns: Section 1 & Section 2 -->
    <div class="flex gap-3 mb-2.5 items-start">
      <!-- 1. Demographic data -->
      <table class="w-[50%]">
        <thead>
          <tr>
            <th colspan="3" class="section-header-row">1. Demographic data</th>
          </tr>
        </thead>
        <tbody>
          <tr>
            <td class="text-left-cell w-[68%]">Total Population</td>
            <td class="cell-data w-[22%]"></td>
            <td class="w-[10%] font-bold">A</td>
          </tr>
          <tr>
            <td class="text-left-cell">Infants 0-11 months: annual target</td>
            <td class="cell-data"></td>
            <td class="font-bold">B</td>
          </tr>
          <tr>
            <td class="text-left-cell">Infants 0-11 months: monthly target</td>
            <td class="cell-data"></td>
            <td class="font-bold text-[9px]">C = (B/12)</td>
          </tr>
          <tr>
            <td class="text-left-cell">Expected Pregnancy</td>
            <td class="cell-data"></td>
            <td class="font-bold">D</td>
          </tr>
          <tr>
            <td class="text-left-cell">Expected deliveries: monthly target</td>
            <td class="cell-data"></td>
            <td class="font-bold text-[9px]">E = (D/12)</td>
          </tr>
          <tr>
            <td class="text-left-cell">Children 12 - 23 months: annual target</td>
            <td class="cell-data"></td>
            <td></td>
          </tr>
          <tr>
            <td class="text-left-cell">Children 12 - 23 months: monthly target</td>
            <td class="cell-data"></td>
            <td></td>
          </tr>
          <tr>
            <td class="text-left-cell">Persons =&gt; 15years: target</td>
            <td class="cell-data"></td>
            <td></td>
          </tr>
        </tbody>
      </table>

      <!-- 2. Vaccination Sessions -->
      <table class="w-[50%]">
        <thead>
          <tr>
            <th class="section-header-row w-[66%]">2. Vaccination Sessions</th>
            <th class="w-[17%] font-bold text-[10px]">Planned</th>
            <th class="w-[17%] font-bold text-[10px]">Conducted</th>
          </tr>
        </thead>
        <tbody>
          <tr>
            <td class="text-left-cell">2.1 No. of fixed vaccination sessions</td>
            <td class="cell-data"></td>
            <td class="cell-data"></td>
          </tr>
          <tr>
            <td class="text-left-cell">2.2 No. of outreach vaccination sessions</td>
            <td class="cell-data"></td>
            <td class="cell-data"></td>
          </tr>
          <tr>
            <td class="text-left-cell">2.3 No. of school vaccination sessions</td>
            <td class="cell-data"></td>
            <td class="cell-data"></td>
          </tr>
        </tbody>
      </table>
    </div>

    <!-- 3. Vaccination coverages -->
    <table class="mb-3">
      <thead>
        <tr>
          <th colspan="12" class="section-header-row">3. Vaccination coverages</th>
        </tr>
        <tr>
          <th class="w-[28%] text-left-cell font-normal" rowspan="2"></th>
          <th class="w-[7%]">BCG</th>
          <th class="w-[7%]">Penta-1</th>
          <th class="w-[7%]">Penta-3</th>
          <th class="w-[6%] hatched-na"></th>
          <th class="w-[7%]">MR2</th>
          <th class="w-[7%]">YF</th>
          <th class="w-[7%]">PCV-3</th>
          <th class="w-[7%]">IPV</th>
        </tr>
      </thead>
      <tbody>
        <tr>
          <td class="text-left-cell">3.1 Monthly coverage (%)</td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td class="hatched-na"></td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
        </tr>
        <tr>
          <td class="text-left-cell">3.2 Cumulative coverage (%)</td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td class="hatched-na"></td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
        </tr>
        <tr>
          <td class="text-left-cell font-bold">3.3 Dropout rate (%)</td>
          <td colspan="2" class="text-[9px] font-bold text-center">Cum (Penta-1 - Penta-3) * 100<br>Penta-1</td>
          <td class="cell-data"></td>
          <td class="hatched-na"></td>
          <td colspan="2" class="text-[9px] font-bold text-center">Cum (Penta-1 - MR2) * 100<br>Penta-1</td>
          <td class="cell-data"></td>
          <td class="hatched-na"></td>
        </tr>
      </tbody>
    </table>

    <!-- Main Grid: Section 4 (Left) & Sections 5 to 9 (Right) -->
    <div class="flex gap-3 items-start">
      
      <!-- Section 4. Monthly vaccinations given by strategy (Left 56%) -->
      <table class="w-[56%]">
        <thead>
          <tr>
            <th colspan="5" class="section-header-row">4. Monthly vaccinations given by strategy</th>
          </tr>
          <tr>
            <th rowspan="2" colspan="2" class="w-[45%] text-left-cell font-bold">Vaccine/Commodities</th>
            <th colspan="3" class="w-[55%]">Number Given (By age group)</th>
          </tr>
          <tr>
            <th class="w-[18%] font-semibold text-[9px]">0 - 11 months</th>
            <th class="w-[18%] font-semibold text-[9px]">12 - 23 months</th>
            <th class="w-[19%] font-semibold text-[9px]">&ge; 24 months / Total</th>
          </tr>
        </thead>
        <tbody>
          <tr><td colspan="2" class="text-left-cell font-semibold">BCG</td><td class="cell-data"></td><td class="hatched-na"></td><td class="hatched-na"></td></tr>
          <tr>
            <td rowspan="2" class="text-left-cell leading-tight text-[9px]">HepB (Birth Dose)<br>Facility births</td>
            <td class="w-[20%] text-[8.5px] font-semibold">&le;24 hours</td><td class="cell-data"></td><td class="hatched-na"></td><td class="hatched-na"></td>
          </tr>
          <tr><td class="text-[8.5px] font-semibold">&gt;24 hours</td><td class="cell-data"></td><td class="hatched-na"></td><td class="hatched-na"></td></tr>
          <tr>
            <td rowspan="2" class="text-left-cell leading-tight text-[9px]">HepB (Birth Dose)<br>Home births</td>
            <td class="text-[8.5px] font-semibold">&le;24 hours</td><td class="cell-data"></td><td class="hatched-na"></td><td class="hatched-na"></td>
          </tr>
          <tr><td class="text-[8.5px] font-semibold">&gt;24 hours</td><td class="cell-data"></td><td class="hatched-na"></td><td class="hatched-na"></td></tr>
          <tr><td colspan="2" class="text-left-cell">OPV - 0</td><td class="cell-data"></td><td class="hatched-na"></td><td class="hatched-na"></td></tr>
          <tr><td colspan="2" class="text-left-cell">OPV - 1</td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td></tr>
          <tr><td colspan="2" class="text-left-cell">OPV - 2</td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td></tr>
          <tr><td colspan="2" class="text-left-cell">OPV - 3</td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td></tr>
          <tr><td colspan="2" class="text-left-cell">IPV - 1</td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td></tr>
          <tr><td colspan="2" class="text-left-cell">IPV - 2</td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td></tr>
          <tr><td colspan="2" class="text-left-cell">Rotavirus - 1</td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td></tr>
          <tr><td colspan="2" class="text-left-cell">Rotavirus - 2</td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td></tr>
          <tr><td colspan="2" class="text-left-cell">Rotavirus - 3</td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td></tr>
          <tr><td colspan="2" class="text-left-cell">Penta - 1</td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td></tr>
          <tr><td colspan="2" class="text-left-cell">Penta - 2</td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td></tr>
          <tr><td colspan="2" class="text-left-cell">Penta - 3</td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td></tr>
          <tr><td colspan="2" class="text-left-cell">PCV - 1</td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td></tr>
          <tr><td colspan="2" class="text-left-cell">PCV - 2</td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td></tr>
          <tr><td colspan="2" class="text-left-cell">PCV - 3</td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td></tr>
          <tr><td colspan="2" class="text-left-cell">Malaria vaccine - 1</td><td class="cell-data"></td><td class="hatched-na"></td><td class="hatched-na"></td></tr>
          <tr><td colspan="2" class="text-left-cell">Malaria vaccine - 2</td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td></tr>
          <tr><td colspan="2" class="text-left-cell">Malaria vaccine - 3</td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td></tr>
          <tr><td colspan="2" class="text-left-cell">Malaria vaccine - 4</td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td></tr>
          <tr><td colspan="2" class="text-left-cell">Measles-Rubella 1</td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td></tr>
          <tr><td colspan="2" class="text-left-cell">Measles-Rubella 2</td><td class="hatched-na"></td><td class="cell-data"></td><td class="cell-data"></td></tr>
          <tr><td colspan="2" class="text-left-cell">YF</td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td></tr>
          <tr><td colspan="2" class="text-left-cell">HPV - 1</td><td class="hatched-na"></td><td class="hatched-na"></td><td class="cell-data"></td></tr>
          <tr><td colspan="2" class="text-left-cell">HPV - 2</td><td class="hatched-na"></td><td class="hatched-na"></td><td class="cell-data"></td></tr>
          <tr><td colspan="2" class="text-left-cell">Men A</td><td class="hatched-na"></td><td class="cell-data"></td><td class="cell-data"></td></tr>
          <tr><td colspan="2" class="text-left-cell">LLIN - Children</td><td class="hatched-na"></td><td class="cell-data"></td><td class="cell-data"></td></tr>
          
          <!-- Tetanus and Sub-populations -->
          <tr class="bg-gray-100 font-bold">
            <td colspan="2" class="text-left-cell">Fully Immunized</td>
            <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          </tr>
          <tr class="font-bold text-[9px]">
            <td colspan="2" class="hatched-na"></td>
            <td>Pregnant Women</td>
            <td>Non-Pregnant</td>
            <td>Others</td>
          </tr>
          <tr><td colspan="2" class="text-left-cell">Td - 1</td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td></tr>
          <tr><td colspan="2" class="text-left-cell">Td - 2</td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td></tr>
          <tr><td colspan="2" class="text-left-cell">Td - 3</td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td></tr>
          <tr><td colspan="2" class="text-left-cell">Td - 4</td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td></tr>
          <tr><td colspan="2" class="text-left-cell">Td - 5</td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td></tr>
          <tr><td colspan="2" class="text-left-cell">Td - 5+ (Not vaccinated)</td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td></tr>
          <tr><td colspan="2" class="text-left-cell">LLIN - Pregnant Women</td><td class="cell-data"></td><td class="hatched-na"></td><td class="hatched-na"></td></tr>
          
          <!-- Vitamin A -->
          <tr class="font-bold text-[9px]">
            <td colspan="2" class="text-left-cell">Vitamin A</td>
            <td>6-11 months</td>
            <td>&gt;=12 months</td>
            <td>Post-Partum</td>
          </tr>
          <tr>
            <td colspan="2" class="text-left-cell text-[9px]">Vitamin A Supplementation</td>
            <td class="cell-data"></td>
            <td class="cell-data"></td>
            <td class="cell-data"></td>
          </tr>
        </tbody>
      </table>

      <!-- Right Column: Sections 5, 6, 7, 8, 9 (Right 44%) -->
      <div class="w-[44%] flex flex-col gap-2.5">
        
        <!-- 5. IEC -->
        <table>
          <thead>
            <tr><th colspan="2" class="section-header-row">5. Information Education and Communication</th></tr>
          </thead>
          <tbody>
            <tr><td class="text-left-cell w-[75%]">No. of IEC sessions conducted</td><td class="cell-data w-[25%]"></td></tr>
            <tr><td class="text-left-cell">No. of participants at sessions</td><td class="cell-data"></td></tr>
            <tr><td class="text-left-cell">No. of radio/TV spots conducted</td><td class="cell-data"></td></tr>
            <tr><td class="text-left-cell">No. of home visit sessions conducted</td><td class="cell-data"></td></tr>
          </tbody>
        </table>

        <!-- 6. AEFI -->
        <table>
          <thead>
            <tr><th colspan="3" class="section-header-row">6. Adverse Events Following Immunisation</th></tr>
            <tr>
              <th rowspan="2" class="w-[50%] text-left-cell font-normal">No. of cases reported</th>
              <th class="w-[25%] font-bold">Non serious</th>
              <th class="w-[25%] font-bold">Serious</th>
            </tr>
          </thead>
          <tbody>
            <tr>
              <td class="text-left-cell">Reported Cases</td>
              <td class="cell-data"></td>
              <td class="cell-data"></td>
            </tr>
          </tbody>
        </table>

        <!-- 7. Waste management -->
        <table>
          <thead>
            <tr><th colspan="2" class="section-header-row">7. Waste management</th></tr>
          </thead>
          <tbody>
            <tr><td class="text-left-cell w-[75%]">No. of safety boxes used during the month</td><td class="cell-data w-[25%]"></td></tr>
            <tr><td class="text-left-cell">No. of safety boxes disposed during the month</td><td class="cell-data"></td></tr>
          </tbody>
        </table>

        <!-- 8. Cold chain temperatures -->
        <table>
          <thead>
            <tr><th colspan="2" class="section-header-row">8. Cold chain temperatures at Health Facilities</th></tr>
          </thead>
          <tbody>
            <tr><td class="text-left-cell w-[75%]">Maximum temperature recorded in (&deg;C)</td><td class="cell-data w-[25%]"></td></tr>
            <tr><td class="text-left-cell">Minimum temperature recorded in (&deg;C)</td><td class="cell-data"></td></tr>
            <tr><td class="text-left-cell">Number of days with high temperature alarms</td><td class="cell-data"></td></tr>
          </tbody>
        </table>

        <!-- 9. Stocks of safe injection equipment -->
        <table>
          <thead>
            <tr><th colspan="5" class="section-header-row">9. Stocks of safe injection equipment</th></tr>
            <tr>
              <th rowspan="2" class="w-[32%] text-left-cell text-[9.5px]">Safe injection equipment</th>
              <th colspan="4" class="text-[9.5px]">Stock levels</th>
            </tr>
            <tr>
              <th class="w-[17%] text-[8.5px]">Beginning</th>
              <th class="w-[17%] text-[8.5px]">Received</th>
              <th class="w-[17%] text-[8.5px]">Used</th>
              <th class="w-[17%] text-[8.5px]">Stock at end</th>
            </tr>
          </thead>
          <tbody>
            <tr><td class="text-left-cell">ADS 0.05ml</td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td></tr>
            <tr><td class="text-left-cell">ADS 0.5ml</td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td></tr>
            <tr><td class="text-left-cell">Sdilution 2ml</td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td></tr>
            <tr><td class="text-left-cell">Sdilution 5ml</td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td></tr>
            <tr><td class="text-left-cell">Safety boxes</td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td></tr>
          </tbody>
        </table>

      </div>

    </div>

  </div>

  <!-- ========================================================================= -->
  <!-- PAGE 2 (SECTIONS 10 TO 12: COVID-19 & LOGISTICS)                         -->
  <!-- ========================================================================= -->
  <div class="page-sheet page-break w-full max-w-[850px] bg-white p-6 shadow-xl border border-gray-400">
    
    <!-- 10. COVID-19 VACCINATION -->
    <div class="section-header-row border border-black mb-1 text-center font-bold">10. COVID-19 VACCINATION</div>
    <table class="mb-3">
      <thead>
        <tr>
          <th class="w-[22%] text-left-cell font-bold text-[9.5px]">COVID-19 dose number</th>
          <th class="w-[7%] text-[9.5px]">15-19</th>
          <th class="w-[8%] text-[9.5px]">20-34yrs</th>
          <th class="w-[8%] text-[9.5px]">35-49 yrs</th>
          <th class="w-[8%] text-[9.5px]">50-59yrs</th>
          <th class="w-[8%] text-[9.5px] leading-tight">60yrs and above</th>
          <th class="w-[8%] text-[9.5px] leading-tight font-bold">Total vaccinated</th>
          <th class="w-[13%] text-[9px] leading-tight">Persons with underlying medical Condition</th>
          <th class="w-[13%] text-[9px] leading-tight">Health care workers</th>
          <th class="w-[13%] text-[9px] leading-tight">Pregnant women</th>
        </tr>
      </thead>
      <tbody>
        <tr><td class="text-left-cell">AstraZeneca_dose1</td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td></tr>
        <tr><td class="text-left-cell">AstraZeneca_dose2</td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td></tr>
        <tr><td class="text-left-cell">AstraZeneca_booster1</td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td></tr>
        <tr><td class="text-left-cell">AstraZeneca_booster2</td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td></tr>
        <tr><td class="text-left-cell leading-tight text-[9px]">COVID-19 vaccine Janssen_single dose</td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td></tr>
        <tr><td class="text-left-cell leading-tight text-[9px]">COVID-19 vaccine Janssen_booster1</td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td></tr>
        <tr><td class="text-left-cell leading-tight text-[9px]">COVID-19 vaccine Janssen booster2</td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td></tr>
        <tr><td class="text-left-cell">Pfizer-BioNTech_dose1</td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td></tr>
        <tr><td class="text-left-cell">Pfizer-BioNTech_dose2</td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td></tr>
        <tr><td class="text-left-cell">Pfizer-BioNTech_booster1</td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td></tr>
        <tr><td class="text-left-cell">Pfizer-BioNTech_booster2</td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td></tr>
        <tr><td class="text-left-cell">Others*_dose1</td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td></tr>
        <tr><td class="text-left-cell">Others*_dose2</td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td></tr>
        <tr><td class="text-left-cell">Others*_booster1</td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td></tr>
        <tr><td class="text-left-cell">Others*_booster2</td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td></tr>
      </tbody>
    </table>

    <!-- 11. Status & utilisation of vaccine stocks and other logistics -->
    <div class="section-header-row border border-black mb-1 text-center font-bold text-[10px]">
      11. Status &amp; utilisation of vaccine stocks and other logistics
    </div>
    <table class="mb-4">
      <thead>
        <tr>
          <th rowspan="2" class="w-[25%] text-left-cell font-bold text-[9.5px]">Vaccine stock and other commodities</th>
          <th colspan="7" class="text-[9.5px] font-bold">Status &amp; utilization of vaccine stock and other commodities</th>
        </tr>
        <tr>
          <th class="w-[11%] text-[8.5px] leading-tight">Beginning Balance (Doses)</th>
          <th class="w-[11%] text-[8.5px] leading-tight">Quantity Received (Doses)</th>
          <th class="w-[11%] text-[8.5px] leading-tight">Total doses opened for vaccination</th>
          <th class="w-[10%] text-[8px] leading-tight">VVM Status Change (3 or 4)</th>
          <th class="w-[10%] text-[8.5px] leading-tight">Quantity Expired (doses)</th>
          <th class="w-[10%] text-[8.5px] leading-tight">Other Losses (doses)</th>
          <th class="w-[12%] text-[8.5px] leading-tight">Stock at end</th>
          <th class="w-[10%] text-[8.5px] leading-tight">No. of days of stockouts</th>
        </tr>
      </thead>
      <tbody>
        <tr><td class="text-left-cell">BCG</td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td></tr>
        <tr><td class="text-left-cell">Hep B (Birth dose)</td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td></tr>
        <tr><td class="text-left-cell">OPV</td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td></tr>
        <tr><td class="text-left-cell">IPV</td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td></tr>
        <tr><td class="text-left-cell">Rotavirus</td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td></tr>
        <tr><td class="text-left-cell">Penta</td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td></tr>
        <tr><td class="text-left-cell">PCV</td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td></tr>
        <tr><td class="text-left-cell">Malaria vaccine</td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td></tr>
        <tr><td class="text-left-cell">Measles-Rubella</td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td></tr>
        <tr><td class="text-left-cell">YF</td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td></tr>
        <tr><td class="text-left-cell">HPV</td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td></tr>
        <tr><td class="text-left-cell">Men A</td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td></tr>
        <tr><td class="text-left-cell">Td</td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td></tr>
        <tr><td class="text-left-cell">COVID-19 vaccine</td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="hatched-na"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td></tr>
        <tr><td class="text-left-cell">LLIN</td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="hatched-na"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td></tr>
        <tr><td class="text-left-cell">Vit.A Blue (100,000 IU)</td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="hatched-na"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td></tr>
        <tr><td class="text-left-cell">Vit.A Red (200,000 IU)</td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="hatched-na"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td></tr>
        <tr><td class="text-left-cell">Maternal &amp; Child Health Record Book</td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="hatched-na"></td><td class="hatched-na"></td><td class="hatched-na"></td><td class="cell-data"></td><td class="cell-data"></td></tr>
      </tbody>
    </table>

    <!-- 12. Remarks / Comments & Signatures -->
    <div class="text-[11px] text-black">
      <div class="font-bold mb-1">12. Remarks/comments</div>
      <div class="w-full border-b border-black h-5 mb-4"></div>
      
      <div class="flex justify-between items-start pt-2">
        <!-- Compiled By -->
        <div class="w-[46%] space-y-2">
          <div class="flex items-end">
            <span class="font-bold whitespace-nowrap mr-2">COMPILED BY:</span>
            <span class="mr-1">Name:</span>
            <span class="solid-line flex-grow"></span>
          </div>
          <div class="flex items-end pl-24">
            <span class="mr-1">Designation:</span>
            <span class="solid-line flex-grow"></span>
          </div>
          <div class="flex items-end pl-24">
            <span class="mr-1">Date:</span>
            <span class="solid-line flex-grow"></span>
          </div>
        </div>

        <!-- Approved By -->
        <div class="w-[46%] space-y-2">
          <div class="flex items-end">
            <span class="font-bold whitespace-nowrap mr-2">APPROVED BY:</span>
            <span class="mr-1">Name:</span>
            <span class="solid-line flex-grow"></span>
          </div>
          <div class="flex items-end pl-24">
            <span class="mr-1">Designation:</span>
            <span class="solid-line flex-grow"></span>
          </div>
          <div class="flex items-end pl-24">
            <span class="mr-1">Date:</span>
            <span class="solid-line flex-grow"></span>
          </div>
        </div>
      </div>
    </div>

  </div>

</body>
</html>""";
}
