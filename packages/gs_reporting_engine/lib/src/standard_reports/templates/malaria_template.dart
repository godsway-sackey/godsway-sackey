// Generated from Standard_reports/ghana_nmcp_monthly_malaria_data_returns_report.html
abstract final class MalariaTemplate {
  static const String html = r"""<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>Ministry of Health - Monthly Malaria Data Returns</title>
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
        padding: 4mm 6mm !important;
        width: 100% !important;
        max-width: 100% !important;
      }
      @page {
        size: A3 portrait;
        margin: 8mm 10mm;
      }
    }

    body {
      font-family: Arial, "Liberation Sans", Helvetica, sans-serif;
      color: #000000;
      background-color: #e5e7eb;
      -webkit-font-smoothing: antialiased;
    }

    /* Crisp solid lines matching printed forms */
    .report-table {
      border-collapse: collapse;
      width: 100%;
    }

    .report-table th, 
    .report-table td {
      border: 1px solid #1f2937;
      padding: 2.5px 5px;
      font-size: 11px;
      line-height: 1.2;
      vertical-align: middle;
      color: #000;
    }

    .report-table th {
      background-color: #bfbfbf;
      font-weight: bold;
      text-align: center;
    }

    .cell-data {
      height: 20px;
    }

    .solid-line {
      border-bottom: 1px solid #111827;
      display: inline-block;
      height: 14px;
      vertical-align: bottom;
    }

    .shaded-row td {
      background-color: #c4c4c4;
      height: 16px;
      padding: 0;
    }
  </style>
</head>
<body class="py-4 px-2 sm:px-4">

  <!-- Action Bar -->
  <div class="no-print max-w-[780px] mx-auto mb-2 flex items-center justify-between bg-white px-3 py-2 rounded border border-gray-300 shadow-sm text-xs">
    <div class="flex items-center space-x-2 text-gray-700 font-medium">
      <span class="w-2.5 h-2.5 rounded-full bg-emerald-600 inline-block"></span>
      <span>Ghana NMCP Exact Format Replica</span>
    </div>
    <button onclick="window.print()" class="px-3 py-1 bg-neutral-800 hover:bg-neutral-900 text-white rounded font-medium shadow-sm transition flex items-center gap-1.5">
      <svg class="w-3.5 h-3.5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
        <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M17 17h2a2 2 0 002-2v-4a2 2 0 00-2-2H5a2 2 0 00-2 2v4a2 2 0 002 2h2m2 4h6a2 2 0 002-2v-4H7v4a2 2 0 002 2zm8-12V5a2 2 0 00-2-2H9a2 2 0 00-2 2v4h10z" />
      </svg>
      Print / PDF
    </button>
  </div>

  <!-- Main Document Container -->
  <div class="report-sheet max-w-[780px] mx-auto bg-white px-7 py-5 sm:px-9 sm:py-6 shadow border border-gray-300">
    
    <!-- Top Header: Titles with tight vertical spacing -->
    <header class="flex items-center justify-center mb-2">
      <!-- Ministry & Programme Titles -->
      <div class="w-full text-center">
        <h1 class="text-[15px] sm:text-[16px] font-bold uppercase tracking-tight leading-tight text-black">
          MINISTRY OF HEALTH
        </h1>
        <h2 class="text-[12px] sm:text-[13px] font-bold uppercase tracking-tight leading-tight text-black mt-0.5">
          NATIONAL MALARIA CONTROL PROGRAMME
        </h2>
        <h3 class="text-[12px] sm:text-[13px] font-bold uppercase tracking-tight leading-tight text-black mt-0.5">
          MONTHLY MALARIA DATA RETURNS
        </h3>
      </div>
    </header>

    <!-- Facility & Geographic Period Information Fields -->
    <div class="text-[11.5px] font-bold text-black mb-1.5 leading-snug">
      <!-- Row 1: Health Facility, Sub-District & District -->
      <div class="flex items-end justify-between w-full mb-1">
        <div class="flex items-end w-[42%]">
          <span class="whitespace-nowrap pr-1">Name of Health Facility:</span>
          <span class="solid-line flex-grow"></span>
        </div>
        <div class="flex items-end w-[28%]">
          <span class="whitespace-nowrap pr-1">Sub-District:</span>
          <span class="solid-line flex-grow"></span>
        </div>
        <div class="flex items-end w-[27%]">
          <span class="whitespace-nowrap pr-1">District:</span>
          <span class="solid-line flex-grow"></span>
        </div>
      </div>

      <!-- Row 2: Region, Month & Year -->
      <div class="flex items-end justify-between w-full">
        <div class="flex items-end w-[52%]">
          <span class="whitespace-nowrap pr-1">Region:</span>
          <span class="solid-line flex-grow"></span>
        </div>
        <div class="flex items-end w-[23%]">
          <span class="whitespace-nowrap pr-1">Month:</span>
          <span class="solid-line flex-grow"></span>
        </div>
        <div class="flex items-end w-[21%]">
          <span class="whitespace-nowrap pr-1">Year:</span>
          <span class="solid-line flex-grow"></span>
        </div>
      </div>
    </div>

    <!-- Combined Seamless Tables matching original document layout -->
    <table class="report-table">
      <!-- Section 1: Health Facility Monthly Records - Malaria -->
      <thead>
        <tr>
          <th rowspan="2" class="text-left font-bold pl-2 w-[44%] border-b border-black">
            Health Facility Monthly Records - Malaria
          </th>
          <th colspan="4" class="font-bold py-0.5 text-center border-b border-black">
            Number
          </th>
        </tr>
        <tr>
          <th colspan="2" class="w-[28%] font-bold text-[10.5px] leading-tight py-1 border-b border-black">
            Under five<br>years
          </th>
          <th colspan="2" class="w-[28%] font-bold text-[10.5px] leading-tight py-1 border-b border-black">
            5 years<br>and Above
          </th>
        </tr>
      </thead>
      <tbody>
        <tr>
          <td class="pl-2">Number of OPD malaria cases put on Anti-malarials</td>
          <td colspan="2" class="cell-data"></td>
          <td colspan="2" class="cell-data"></td>
        </tr>
        <tr>
          <td class="pl-2">Number of OPD cases put on ACTs</td>
          <td colspan="2" class="cell-data"></td>
          <td colspan="2" class="cell-data"></td>
        </tr>
        <tr>
          <td class="pl-2">Number of confirmed cases(Tested Positive) put on ACTs</td>
          <td colspan="2" class="cell-data"></td>
          <td colspan="2" class="cell-data"></td>
        </tr>
        <tr>
          <td class="pl-2">Number of OPD malaria cases tested for malaria parasites using microscopy</td>
          <td colspan="2" class="cell-data"></td>
          <td colspan="2" class="cell-data"></td>
        </tr>
        <tr>
          <td class="pl-2">Number of OPD malaria cases tested for malaria parasites using RDT</td>
          <td colspan="2" class="cell-data"></td>
          <td colspan="2" class="cell-data"></td>
        </tr>
        <tr>
          <td class="pl-2">Number of OPD malaria cases tested positive using microscopy</td>
          <td colspan="2" class="cell-data"></td>
          <td colspan="2" class="cell-data"></td>
        </tr>
        <tr>
          <td class="pl-2">Number of OPD malaria cases tested positive using RDTs</td>
          <td colspan="2" class="cell-data"></td>
          <td colspan="2" class="cell-data"></td>
        </tr>
      </tbody>

      <!-- Section 2: Drugs and other commodities (connected seamlessly with no vertical gap) -->
      <thead>
        <tr>
          <th class="text-left font-bold pl-2 w-[44%] py-1 border-t-2 border-black">
            Drugs and other commodities
          </th>
          <th class="w-[13%] font-bold text-[10px] leading-tight py-1 border-t-2 border-black">
            Opening<br>Stock
          </th>
          <th class="w-[15%] font-bold text-[10px] leading-tight py-1 border-t-2 border-black">
            Treatment<br>dispensed<br>(Consumed)
          </th>
          <th class="w-[14%] font-bold text-[10px] leading-tight py-1 border-t-2 border-black">
            Balance at<br>the end of<br>the month
          </th>
          <th class="w-[14%] font-bold text-[10px] leading-tight py-1 border-t-2 border-black">
            Stock out<br>for more<br>than 7<br>days
          </th>
        </tr>
      </thead>
      <tbody>
        <!-- Group 1: Artesunate-Amodiaquine -->
        <tr>
          <td class="pl-2">Artesunate-Amodiaquine Below 1 yr</td>
          <td class="cell-data"></td>
          <td class="cell-data"></td>
          <td class="cell-data"></td>
          <td class="cell-data"></td>
        </tr>
        <tr>
          <td class="pl-2">Artesunate-Amodiaquine 1-5 yrs</td>
          <td class="cell-data"></td>
          <td class="cell-data"></td>
          <td class="cell-data"></td>
          <td class="cell-data"></td>
        </tr>
        <tr>
          <td class="pl-2">Artesunate-Amodiaquine 6-13 yrs</td>
          <td class="cell-data"></td>
          <td class="cell-data"></td>
          <td class="cell-data"></td>
          <td class="cell-data"></td>
        </tr>
        <tr>
          <td class="pl-2">Artesunate-Amodiaquine14+ yrs</td>
          <td class="cell-data"></td>
          <td class="cell-data"></td>
          <td class="cell-data"></td>
          <td class="cell-data"></td>
        </tr>

        <!-- Shaded spacer row between drug groups -->
        <tr class="shaded-row">
          <td colspan="5"></td>
        </tr>

        <!-- Group 2: Artemether-Lumefantrine -->
        <tr>
          <td class="pl-2">Artemether-Lumefantrine 0-3 yrs</td>
          <td class="cell-data"></td>
          <td class="cell-data"></td>
          <td class="cell-data"></td>
          <td class="cell-data"></td>
        </tr>
        <tr>
          <td class="pl-2">Artemether-Lumefantrine 4-8 yrs</td>
          <td class="cell-data"></td>
          <td class="cell-data"></td>
          <td class="cell-data"></td>
          <td class="cell-data"></td>
        </tr>
        <tr>
          <td class="pl-2">Artemether-Lumefantrine 9-13 yrs</td>
          <td class="cell-data"></td>
          <td class="cell-data"></td>
          <td class="cell-data"></td>
          <td class="cell-data"></td>
        </tr>
        <tr>
          <td class="pl-2">Artemether-Lumefantrine 14+ yrs</td>
          <td class="cell-data"></td>
          <td class="cell-data"></td>
          <td class="cell-data"></td>
          <td class="cell-data"></td>
        </tr>

        <!-- Shaded spacer row between drug groups -->
        <tr class="shaded-row">
          <td colspan="5"></td>
        </tr>

        <!-- Group 3: Other anti-malarials, injectables, tests & preventative -->
        <tr>
          <td class="pl-2 leading-tight py-0.5">
            Dihydroartemisinin Piperaquine (DHAP)<br>40/320mg
          </td>
          <td class="cell-data"></td>
          <td class="cell-data"></td>
          <td class="cell-data"></td>
          <td class="cell-data"></td>
        </tr>
        <tr>
          <td class="pl-2">Quinine Tablets 300mg</td>
          <td class="cell-data"></td>
          <td class="cell-data"></td>
          <td class="cell-data"></td>
          <td class="cell-data"></td>
        </tr>
        <tr>
          <td class="pl-2">Quinine Injection 300mg/ml in 2ml</td>
          <td class="cell-data"></td>
          <td class="cell-data"></td>
          <td class="cell-data"></td>
          <td class="cell-data"></td>
        </tr>
        <tr>
          <td class="pl-2">Artesunate Injection 30mg</td>
          <td class="cell-data"></td>
          <td class="cell-data"></td>
          <td class="cell-data"></td>
          <td class="cell-data"></td>
        </tr>
        <tr>
          <td class="pl-2">Artesunate Injection 60mg</td>
          <td class="cell-data"></td>
          <td class="cell-data"></td>
          <td class="cell-data"></td>
          <td class="cell-data"></td>
        </tr>
        <tr>
          <td class="pl-2">Artesunate Injection 120mg</td>
          <td class="cell-data"></td>
          <td class="cell-data"></td>
          <td class="cell-data"></td>
          <td class="cell-data"></td>
        </tr>
        <tr>
          <td class="pl-2">Arthemeter Injection 40mg</td>
          <td class="cell-data"></td>
          <td class="cell-data"></td>
          <td class="cell-data"></td>
          <td class="cell-data"></td>
        </tr>
        <tr>
          <td class="pl-2">Arthemeter Injection 80mg</td>
          <td class="cell-data"></td>
          <td class="cell-data"></td>
          <td class="cell-data"></td>
          <td class="cell-data"></td>
        </tr>
        <tr>
          <td class="pl-2">Rectal Artesunate 50mg</td>
          <td class="cell-data"></td>
          <td class="cell-data"></td>
          <td class="cell-data"></td>
          <td class="cell-data"></td>
        </tr>
        <tr>
          <td class="pl-2">Rectal Artesunate 200mg</td>
          <td class="cell-data"></td>
          <td class="cell-data"></td>
          <td class="cell-data"></td>
          <td class="cell-data"></td>
        </tr>
        <tr>
          <td class="pl-2">Rapid Diagnostic Test Kits (RDT)</td>
          <td class="cell-data"></td>
          <td class="cell-data"></td>
          <td class="cell-data"></td>
          <td class="cell-data"></td>
        </tr>
        <tr>
          <td class="pl-2">Sulphurdoxine Perimethamine (SP)</td>
          <td class="cell-data"></td>
          <td class="cell-data"></td>
          <td class="cell-data"></td>
          <td class="cell-data"></td>
        </tr>
      </tbody>
    </table>

    <!-- Footer Verification, Comments and Submission Section -->
    <footer class="mt-2 text-[11px] text-black">
      <!-- Comment check line -->
      <div class="flex items-center text-[11px] mb-1">
        <span class="font-bold mr-1">COMMENT</span>
        <span>(Indicate whether original data</span>
        <span class="inline-block w-3.5 h-3.5 border border-black mx-1.5 align-middle bg-white"></span>
        <span>or updated</span>
        <span class="inline-block w-3.5 h-3.5 border border-black mx-1.5 align-middle bg-white"></span>
        <span>)</span>
      </div>

      <!-- Summary lines -->
      <div class="flex items-end w-full mb-1">
        <span class="font-bold mr-1">SUMMARY</span>
        <span class="solid-line flex-grow"></span>
      </div>
      <div class="w-full mb-2">
        <span class="solid-line w-full block"></span>
      </div>

      <!-- Signatures Row 1 -->
      <div class="flex justify-between items-end w-full mb-1.5">
        <div class="flex items-end w-[47%]">
          <span class="whitespace-nowrap pr-1">Date of Submission</span>
          <span class="solid-line flex-grow"></span>
        </div>
        <div class="flex items-end w-[51%]">
          <span class="whitespace-nowrap pr-1">Name and signature of head of BMC</span>
          <span class="solid-line flex-grow"></span>
        </div>
      </div>

      <!-- Signatures Row 2 & Stamp -->
      <div class="flex justify-between items-start w-full">
        <div class="flex items-end w-[47%] pt-1">
          <span class="whitespace-nowrap pr-1">Submitted by</span>
          <span class="solid-line flex-grow"></span>
        </div>
        <div class="w-[51%]">
          <div class="flex items-end w-full">
            <span class="whitespace-nowrap pr-1">Received by</span>
            <span class="solid-line flex-grow"></span>
            <span class="px-1 text-xs">/</span>
            <span class="solid-line flex-grow"></span>
          </div>
          <div class="text-right text-[10px] text-gray-800 pr-3 mt-0.5">
            (Stamp &amp; Signature)
          </div>
        </div>
      </div>
    </footer>

  </div>

</body>
</html>""";
}
