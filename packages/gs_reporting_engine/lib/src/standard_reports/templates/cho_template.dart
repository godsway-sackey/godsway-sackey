// Generated from Standard_reports/cho_daily_activity_report.html
abstract final class ChoTemplate {
  static const String html = r"""<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>CHO Daily Activity Report</title>
  <script src="https://cdn.tailwindcss.com"></script>
  <style>
    @media print {
      body {
        background-color: #ffffff !important;
        padding: 0 !important;
      }
      .no-print {
        display: none !important;
      }
      .report-sheet {
        box-shadow: none !important;
        border: none !important;
        margin: 0 !important;
        padding: 5mm !important;
        width: 100% !important;
        max-width: 100% !important;
      }
      @page {
        size: A3 landscape;
        margin: 5mm;
      }
    }

    body {
      font-family: Arial, "Liberation Sans", Helvetica, sans-serif;
      color: #000000;
      background-color: #e5e7eb;
      -webkit-font-smoothing: antialiased;
    }

    /* Table borders and ultra-compact sizing for A4 Landscape fit */
    .cho-table {
      border-collapse: collapse;
      width: 100%;
      table-layout: fixed;
    }

    .cho-table th, 
    .cho-table td {
      border: 1px solid #111;
      padding: 1px 2px;
      font-size: 10px;
      line-height: 1.1;
      vertical-align: middle;
      color: #000;
    }

    .cho-table th {
      font-weight: bold;
      text-align: center;
      background-color: #f3f4f6; /* Very light gray for header */
    }

    /* Fixed widths to ensure the grid aligns perfectly */
    .col-indicator { width: 23%; }
    .col-day { width: 2.3%; }
    .col-total { width: 3.4%; }
    
    .row-data td { height: 13.5px; } /* Strictly controls height to fit 45 rows on one page */
    
    .dotted-line {
      border-bottom: 1.5px dotted #111;
      display: inline-block;
      height: 12px;
      vertical-align: bottom;
    }
  </style>
</head>
<body class="py-4 px-2 flex flex-col items-center">

  <!-- Action Bar -->
  <div class="no-print w-full max-w-[1050px] mb-3 flex items-center justify-between bg-white px-3 py-2 rounded border border-gray-300 shadow-sm text-xs">
    <div class="flex items-center space-x-2 text-gray-700 font-medium">
      <span class="w-2.5 h-2.5 rounded-full bg-blue-800 inline-block"></span>
      <span>CHO Daily Activity Report (A4 Landscape)</span>
    </div>
    <button onclick="window.print()" class="px-3 py-1 bg-neutral-800 hover:bg-neutral-900 text-white rounded font-medium shadow-sm transition flex items-center gap-1.5">
      <svg class="w-3.5 h-3.5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
        <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M17 17h2a2 2 0 002-2v-4a2 2 0 00-2-2H5a2 2 0 00-2 2v4a2 2 0 002 2h2m2 4h6a2 2 0 002-2v-4H7v4a2 2 0 002 2zm8-12V5a2 2 0 00-2-2H9a2 2 0 00-2 2v4h10z" />
      </svg>
      Print Landscape
    </button>
  </div>

  <!-- Main Report Container -->
  <div class="report-sheet w-full max-w-[1050px] bg-white p-3 shadow-md border border-gray-400">
    
    <!-- Title -->
    <div class="text-center mb-3">
      <h1 class="text-[13px] font-bold uppercase tracking-wide text-black">
        DAILY ACTIVITY REPORT SHEET FOR THE COMMUNITY HEALTH OFFICER (CHOs)
      </h1>
    </div>

    <!-- Metadata Header Fields -->
    <div class="flex flex-col gap-2 mb-2 text-[11px] font-bold">
      <!-- Row 1 -->
      <div class="flex justify-between w-full">
        <div class="flex items-end w-[48%]">
          <span class="whitespace-nowrap mr-2">NAME OF CHPS ZONE:</span>
          <span class="dotted-line flex-grow"></span>
        </div>
        <div class="flex items-end w-[48%]">
          <span class="whitespace-nowrap mr-2">NAME OF COMMUNITY HEALTH OFFICERS (CHOs):</span>
          <span class="dotted-line flex-grow"></span>
        </div>
      </div>
      <!-- Row 2 -->
      <div class="flex justify-between w-full">
        <div class="flex items-end w-[24%]">
          <span class="whitespace-nowrap mr-2">REGION:</span>
          <span class="dotted-line flex-grow"></span>
        </div>
        <div class="flex items-end w-[24%]">
          <span class="whitespace-nowrap mr-2">DISTRICT:</span>
          <span class="dotted-line flex-grow"></span>
        </div>
        <div class="flex items-end w-[24%]">
          <span class="whitespace-nowrap mr-2">NAME SUB-DISTRICT:</span>
          <span class="dotted-line flex-grow"></span>
        </div>
        <div class="flex w-[24%] gap-3">
          <div class="flex items-end flex-grow">
            <span class="whitespace-nowrap mr-1">MONTH:</span>
            <span class="dotted-line flex-grow"></span>
          </div>
          <div class="flex items-end flex-grow">
            <span class="whitespace-nowrap mr-1">YEAR:</span>
            <span class="dotted-line flex-grow"></span>
          </div>
        </div>
      </div>
    </div>

    <!-- Main Grid Table -->
    <table class="cho-table">
      <!-- 1 Indicator Col + 31 Day Cols + 1 Total Col = 33 Columns -->
      <colgroup>
        <col class="col-indicator">
        <!-- 31 Days -->
        <col class="col-day"><col class="col-day"><col class="col-day"><col class="col-day"><col class="col-day">
        <col class="col-day"><col class="col-day"><col class="col-day"><col class="col-day"><col class="col-day">
        <col class="col-day"><col class="col-day"><col class="col-day"><col class="col-day"><col class="col-day">
        <col class="col-day"><col class="col-day"><col class="col-day"><col class="col-day"><col class="col-day">
        <col class="col-day"><col class="col-day"><col class="col-day"><col class="col-day"><col class="col-day">
        <col class="col-day"><col class="col-day"><col class="col-day"><col class="col-day"><col class="col-day">
        <col class="col-day">
        <col class="col-total">
      </colgroup>
      
      <!-- Day Headers (Split into two rows for tens/units exactly like the image) -->
      <thead>
        <tr>
          <th rowspan="2" class="text-left pl-1">Indicators/Days</th>
          <!-- Days 1-9 top empty -->
          <th></th><th></th><th></th><th></th><th></th><th></th><th></th><th></th><th></th>
          <!-- Days 10-19 top '1' -->
          <th>1</th><th>1</th><th>1</th><th>1</th><th>1</th><th>1</th><th>1</th><th>1</th><th>1</th><th>1</th>
          <!-- Days 20-29 top '2' -->
          <th>2</th><th>2</th><th>2</th><th>2</th><th>2</th><th>2</th><th>2</th><th>2</th><th>2</th><th>2</th>
          <!-- Days 30-31 top '3' -->
          <th>3</th><th>3</th>
          <th rowspan="2" class="leading-tight">TOTA<br>L</th>
        </tr>
        <tr>
          <!-- Days 1-9 bottom -->
          <th>1</th><th>2</th><th>3</th><th>4</th><th>5</th><th>6</th><th>7</th><th>8</th><th>9</th>
          <!-- Days 10-19 bottom -->
          <th>0</th><th>1</th><th>2</th><th>3</th><th>4</th><th>5</th><th>6</th><th>7</th><th>8</th><th>9</th>
          <!-- Days 20-29 bottom -->
          <th>0</th><th>1</th><th>2</th><th>3</th><th>4</th><th>5</th><th>6</th><th>7</th><th>8</th><th>9</th>
          <!-- Days 30-31 bottom -->
          <th>0</th><th>1</th>
        </tr>
      </thead>
      
      <tbody>
        <!-- JS injected rows will go here visually, but we hardcode for HTML generation -->
        <!-- Row data class applies tight heights -->
        <script>
          const indicators = [
            "No. of Households visited", "No. of Pgt. Women visited", "No. of Post-natal clients visited",
            "No. of Pgt. women using ITN", "No. of Chn using ITN", "No. of Households using iodated salt",
            "No. counseled on FP", "No. of FP acceptors", "No. of Pgt women given IPT1",
            "No. of Pgt women given IPT2", "No. of Pgt women given IPT3", "Pgt women counseled (PMTCT)",
            "Pgt women rec Post test counseling", "No. (0-11) OPV 3 immunised", "No. (0-11) DPT Heb Hib 3 immunised",
            "No. (0-11) PCV 3 immunised", "No. of BCG immunised", "No. of Chn vaccinated with rotarix",
            "No. immunized on YF", "No. immunized on Measles Rubella", "No. of TT2+", "No. of OPD cases seen",
            "No. of OPD case referred", "No. of OPD case < 5", "No. of malaria cases < 5",
            "No. insured under NHIS", "No. attending CWC", "No. of malnourished (-2 to +2)",
            "No. of malnourished (-3 to -2)", "No. of malnourished below -3", "No. of suspected TB cases detected",
            "No. of referred for sputum examination", "No. diagnosed as TB", "No. of TB clients put on treatment",
            "No. of TB clients who are lost to follow up", "No. of clients pos. @ month 5 referred for culture DDST",
            "No. of durbars held in the zone", "Health C'tee meeting held", "No. of deaths in the comm in the zone",
            "No. of Yaws cases", "Emergency Del. conducted", "No. of U15 deaths in the comm",
            "No. of Onchocerciases cases"
          ];
          
          indicators.forEach(indicator => {
            document.write(`<tr class="row-data">`);
            document.write(`<td class="text-left pl-1">${indicator}</td>`);
            for(let i=1; i<=31; i++) { document.write(`<td></td>`); }
            document.write(`<td></td>`);
            document.write(`</tr>`);
          });
        </script>
        
        <!-- The Final "Other" row requires manual string specification space -->
        <tr class="row-data">
          <td class="text-left pl-1">Other cases specify ....................................</td>
          <!-- 31 empty day columns -->
          <td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td>
          <td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td>
          <td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td>
          <td></td>
          <td></td>
        </tr>
      </tbody>
    </table>

    <!-- Footer Remarks & Signatures -->
    <div class="mt-3 text-[11px] text-black">
      <div class="flex items-end mb-2">
        <span class="mr-2">Remarks/Comment:</span>
        <span class="dotted-line flex-grow"></span>
      </div>
      <div class="flex flex-col gap-2 mt-4">
        <div class="flex items-end w-[40%]">
          <span class="mr-2">Sign :</span>
          <span class="dotted-line flex-grow"></span>
        </div>
        <div class="flex items-end w-[70%]">
          <span class="mr-2">Name of CHO/CHN Signing:</span>
          <span class="dotted-line flex-grow"></span>
        </div>
      </div>
    </div>

  </div> <!-- End Main Container -->

</body>
</html>""";
}
