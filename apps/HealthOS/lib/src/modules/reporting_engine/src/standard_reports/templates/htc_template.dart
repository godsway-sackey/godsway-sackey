// Generated from Standard_reports/monthly_htc_report.html
abstract final class HtcTemplate {
  static const String html = r"""<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>Monthly HTC Report</title>
  <script src="https://cdn.tailwindcss.com"></script>
  <style>
    /* Print-specific styles for A4 Landscape */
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
        margin: 6mm 8mm;
      }
    }

    body {
      font-family: Arial, "Liberation Sans", Helvetica, sans-serif;
      color: #000000;
      background-color: #e5e7eb;
      -webkit-font-smoothing: antialiased;
    }

    /* Core table styles matching the printed form */
    .form-table th, 
    .form-table td {
      border: 1px solid #000;
      padding: 2px 4px;
      font-size: 11px;
      line-height: 1.2;
      vertical-align: middle;
      color: #000;
    }

    .form-table th {
      text-align: center;
      font-weight: normal; /* Headers in this form are mostly unbolded except the main title */
    }

    .cell-data {
      height: 20px;
    }

    /* Enforce exact column alignments across separate tables */
    .col-indicator {
      width: 20%;
    }
    .col-gender {
      width: 6%;
    }
  </style>
</head>
<body class="py-4 px-2 sm:px-4 flex flex-col items-center">

  <!-- Action Bar -->
  <div class="no-print w-full max-w-[1050px] mb-3 flex items-center justify-between bg-white px-3 py-2 rounded border border-gray-300 shadow-sm text-xs">
    <div class="flex items-center space-x-2 text-gray-700 font-medium">
      <span class="w-2.5 h-2.5 rounded-full bg-blue-600 inline-block"></span>
      <span>National AIDS/STI Control Programme - HTC Format (A4 Landscape)</span>
    </div>
    <button onclick="window.print()" class="px-3 py-1 bg-neutral-800 hover:bg-neutral-900 text-white rounded font-medium shadow-sm transition flex items-center gap-1.5">
      <svg class="w-3.5 h-3.5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
        <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M17 17h2a2 2 0 002-2v-4a2 2 0 00-2-2H5a2 2 0 00-2 2v4a2 2 0 002 2h2m2 4h6a2 2 0 002-2v-4H7v4a2 2 0 002 2zm8-12V5a2 2 0 00-2-2H9a2 2 0 00-2 2v4h10z" />
      </svg>
      Print Landscape
    </button>
  </div>

  <!-- Main Document Container (A4 Landscape Proportions) -->
  <div class="report-sheet w-full max-w-[1050px] bg-white p-2 shadow-md border border-gray-400">
    
    <!-- Outer Grid Wrapping the Entire Form -->
    <div class="border-[1.5px] border-black">
      
      <!-- Top Title and Metadata Section -->
      <div class="border-b-[1.5px] border-black">
        <div class="text-center font-bold text-[15px] py-1.5 border-b border-black tracking-wide">
          NATIONAL AIDS/ STI CONTROL PROGRAMME HIV TESTING AND COUNSELLING (HTC)
        </div>
        
        <!-- Row 1: Region, District, Month, Year -->
        <div class="flex border-b border-black text-[11px]">
          <div class="flex-1 flex px-1 py-1 border-r border-black">
             <span class="whitespace-nowrap mr-2 text-[10px]">Name of Region:</span>
             <span class="flex-grow"></span>
          </div>
          <div class="flex-1 flex px-1 py-1 border-r border-black">
             <span class="whitespace-nowrap mr-2 text-[10px]">Name of District:</span>
             <span class="flex-grow"></span>
          </div>
          <div class="w-[18%] flex px-1 py-1 border-r border-black">
             <span class="whitespace-nowrap mr-2 text-[10px]">Month:</span>
             <span class="flex-grow"></span>
          </div>
          <div class="w-[12%] flex px-1 py-1">
             <span class="whitespace-nowrap mr-2 text-[10px]">Year:</span>
             <span class="flex-grow"></span>
          </div>
        </div>

        <!-- Row 2: Sub-district, Facility -->
        <div class="flex text-[11px]">
          <div class="flex-1 flex px-1 py-1 border-r border-black">
             <span class="whitespace-nowrap mr-2 text-[10px]">Name of Sub-district:</span>
             <span class="flex-grow"></span>
          </div>
          <div class="flex-1 flex px-1 py-1">
             <span class="whitespace-nowrap mr-2 text-[10px]">Name of Facility:</span>
             <span class="flex-grow"></span>
          </div>
        </div>
      </div>

      <!-- Table 1: Age Group -->
      <table class="w-full form-table border-collapse border-b-[1.5px] border-black" style="table-layout: fixed;">
        <colgroup>
          <col class="col-indicator">
          <col class="col-gender">
          <col span="12"> <!-- 11 ages + 1 total -->
        </colgroup>
        <thead>
          <tr>
            <th rowspan="2" colspan="2" class="border-b border-r border-black py-0">Indicators</th>
            <th colspan="11" class="border-b border-black">AGE GROUP</th>
            <th rowspan="2" class="border-b border-black">Total</th>
          </tr>
          <tr>
            <th class="text-[10px]">0-4</th>
            <th class="text-[10px]">5-9</th>
            <th class="text-[10px]">10-14</th>
            <th class="text-[10px]">15-19</th>
            <th class="text-[10px]">20-24</th>
            <th class="text-[10px]">25-29</th>
            <th class="text-[10px]">30-34</th>
            <th class="text-[10px]">35-39</th>
            <th class="text-[10px]">40-44</th>
            <th class="text-[10px]">45-49</th>
            <th class="text-[10px]">50+</th>
          </tr>
        </thead>
        <tbody>
          <!-- Indicator 1 -->
          <tr>
            <td rowspan="2" class="text-center font-normal px-1 py-0"># Tested for HIV</td>
            <td class="text-left px-1">Male</td>
            <td class="cell-data"></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td>
          </tr>
          <tr>
            <td class="text-left px-1">Female</td>
            <td class="cell-data"></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td>
          </tr>
          <!-- Indicator 2 -->
          <tr>
            <td rowspan="2" class="text-center font-normal px-1 py-0"># Tested HIV Positive</td>
            <td class="text-left px-1">Male</td>
            <td class="cell-data"></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td>
          </tr>
          <tr>
            <td class="text-left px-1">Female</td>
            <td class="cell-data"></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td>
          </tr>
          <!-- Indicator 3 -->
          <tr>
            <td rowspan="2" class="text-center font-normal px-1 py-0 text-[10px]"># Previously Tested Positive</td>
            <td class="text-left px-1">Male</td>
            <td class="cell-data"></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td>
          </tr>
          <tr>
            <td class="text-left px-1">Female</td>
            <td class="cell-data"></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td>
          </tr>
          <!-- Indicator 4 -->
          <tr>
            <td rowspan="2" class="text-center font-normal px-1 py-0">Actual Positive</td>
            <td class="text-left px-1">Male</td>
            <td class="cell-data"></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td>
          </tr>
          <tr>
            <td class="text-left px-1">Female</td>
            <td class="cell-data"></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td>
          </tr>
          <!-- Indicator 5 -->
          <tr>
            <td rowspan="2" class="text-center font-normal px-1 py-0">#Linked into HIV Care</td>
            <td class="text-left px-1">Male</td>
            <td class="cell-data"></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td>
          </tr>
          <tr>
            <td class="text-left px-1">Female</td>
            <td class="cell-data"></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td>
          </tr>
        </tbody>
      </table>

      <!-- Table 2: Populations -->
      <table class="w-full form-table border-collapse border-b-[1.5px] border-black" style="table-layout: fixed;">
        <colgroup>
          <col class="col-indicator">
          <col class="col-gender">
          <col span="11"> <!-- 11 data cols in Populations section -->
        </colgroup>
        <thead>
          <tr>
            <th rowspan="3" colspan="2" class="border-b border-r border-black text-center">Indicators</th>
            <th colspan="2" class="border-b border-black text-[10px]">INDEX TESTING</th>
            <th rowspan="3" class="border-b border-black text-[10px] w-[5%]">STI</th>
            <th rowspan="3" class="border-b border-black text-[10px] w-[6%]">High Risk</th>
            <th colspan="6" class="border-b border-black text-[10px]">POPULATIONS</th>
            <th rowspan="3" class="border-b border-black text-[10px]">Total</th>
          </tr>
          <tr>
            <th rowspan="2" class="border-b border-black text-[10px] leading-tight">Partners of IC</th>
            <th rowspan="2" class="border-b border-black text-[10px] leading-tight">Children of IC</th>
            <th colspan="4" class="border-b border-black text-[10px]">PKP's</th>
            <th rowspan="2" class="border-b border-black text-[10px]">TB</th>
            <th rowspan="2" class="border-b border-black text-[10px] leading-tight">Other Pop</th>
          </tr>
          <tr>
            <th class="text-[10px]">MSM</th>
            <th class="text-[10px]">FSW</th>
            <th class="text-[10px]">Prisoners</th>
            <th class="text-[10px]">PWID</th>
          </tr>
        </thead>
        <tbody>
          <!-- Indicator 1 -->
          <tr>
            <td rowspan="2" class="text-center font-normal px-1 py-0"># Tested for HIV</td>
            <td class="text-left px-1">Male</td>
            <td class="cell-data"></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td>
          </tr>
          <tr>
            <td class="text-left px-1">Female</td>
            <td class="cell-data"></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td>
          </tr>
          <!-- Indicator 2 -->
          <tr>
            <td rowspan="2" class="text-center font-normal px-1 py-0"># Tested HIV Positive</td>
            <td class="text-left px-1">Male</td>
            <td class="cell-data"></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td>
          </tr>
          <tr>
            <td class="text-left px-1">Female</td>
            <td class="cell-data"></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td>
          </tr>
          <!-- Indicator 3 -->
          <tr>
            <td rowspan="2" class="text-center font-normal px-1 py-0 text-[10px]"># Previously Tested Positive</td>
            <td class="text-left px-1">Male</td>
            <td class="cell-data"></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td>
          </tr>
          <tr>
            <td class="text-left px-1">Female</td>
            <td class="cell-data"></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td>
          </tr>
          <!-- Indicator 4 -->
          <tr>
            <td rowspan="2" class="text-center font-normal px-1 py-0">Actual Positive</td>
            <td class="text-left px-1">Male</td>
            <td class="cell-data"></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td>
          </tr>
          <tr>
            <td class="text-left px-1">Female</td>
            <td class="cell-data"></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td>
          </tr>
          <!-- Indicator 5 -->
          <tr>
            <td rowspan="2" class="text-center font-normal px-1 py-0">#Linked into HIV Care</td>
            <td class="text-left px-1">Male</td>
            <td class="cell-data"></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td>
          </tr>
          <tr>
            <td class="text-left px-1">Female</td>
            <td class="cell-data"></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td><td></td>
          </tr>
        </tbody>
      </table>

      <!-- Table 3: Entry Points -->
      <table class="w-full form-table border-collapse border-b-[1.5px] border-black" style="table-layout: fixed;">
        <colgroup>
          <col class="col-indicator">
          <col class="col-gender">
          <col span="6"> <!-- 5 Entry points + 1 total -->
        </colgroup>
        <thead>
          <tr>
            <th rowspan="2" colspan="2" class="border-b border-r border-black text-center text-[10px]">Indicators</th>
            <th colspan="5" class="border-b border-black text-[10px]">ENTRY POINTS</th>
            <th rowspan="2" class="border-b border-black text-[10px]">Total</th>
          </tr>
          <tr>
            <th class="text-[10px]">OPD</th>
            <th class="text-[10px]">IPD</th>
            <th class="text-[10px]">CWC</th>
            <th class="text-[10px]">FP</th>
            <th class="text-[10px]">Other</th>
          </tr>
        </thead>
        <tbody>
          <!-- Indicator 1 -->
          <tr>
            <td rowspan="2" class="text-center font-normal px-1 py-0"># Tested for HIV</td>
            <td class="text-left px-1">Male</td>
            <td class="cell-data"></td><td></td><td></td><td></td><td></td><td></td>
          </tr>
          <tr>
            <td class="text-left px-1">Female</td>
            <td class="cell-data"></td><td></td><td></td><td></td><td></td><td></td>
          </tr>
          <!-- Indicator 2 -->
          <tr>
            <td rowspan="2" class="text-center font-normal px-1 py-0"># Tested HIV Positive</td>
            <td class="text-left px-1">Male</td>
            <td class="cell-data"></td><td></td><td></td><td></td><td></td><td></td>
          </tr>
          <tr>
            <td class="text-left px-1">Female</td>
            <td class="cell-data"></td><td></td><td></td><td></td><td></td><td></td>
          </tr>
          <!-- Indicator 3 -->
          <tr>
            <td rowspan="2" class="text-center font-normal px-1 py-0 text-[10px]"># Previously Tested Positive</td>
            <td class="text-left px-1">Male</td>
            <td class="cell-data"></td><td></td><td></td><td></td><td></td><td></td>
          </tr>
          <tr>
            <td class="text-left px-1">Female</td>
            <td class="cell-data"></td><td></td><td></td><td></td><td></td><td></td>
          </tr>
          <!-- Indicator 4 -->
          <tr>
            <td rowspan="2" class="text-center font-normal px-1 py-0">Actual Positive</td>
            <td class="text-left px-1">Male</td>
            <td class="cell-data"></td><td></td><td></td><td></td><td></td><td></td>
          </tr>
          <tr>
            <td class="text-left px-1">Female</td>
            <td class="cell-data"></td><td></td><td></td><td></td><td></td><td></td>
          </tr>
          <!-- Indicator 5 -->
          <tr>
            <td rowspan="2" class="text-center font-normal px-1 py-0">#Linked into HIV Care</td>
            <td class="text-left px-1">Male</td>
            <td class="cell-data"></td><td></td><td></td><td></td><td></td><td></td>
          </tr>
          <tr>
            <td class="text-left px-1">Female</td>
            <td class="cell-data"></td><td></td><td></td><td></td><td></td><td></td>
          </tr>
        </tbody>
      </table>

      <!-- Footer Section -->
      <div class="text-[11px]">
        <!-- Compiled Row -->
        <div class="flex border-b border-black">
          <div class="flex-1 flex px-1 py-1 border-r border-black">
             <span class="whitespace-nowrap mr-2 text-[10px]">Compiled by:</span>
             <span class="flex-grow border-b border-dotted border-gray-400 mx-1"></span>
          </div>
          <div class="w-[30%] flex px-1 py-1 border-r border-black">
             <span class="whitespace-nowrap mr-2 text-[10px]">Rank:</span>
             <span class="flex-grow border-b border-dotted border-gray-400 mx-1"></span>
          </div>
          <div class="w-[30%] flex px-1 py-1">
             <span class="whitespace-nowrap mr-2 text-[10px]">Contact:</span>
             <span class="flex-grow border-b border-dotted border-gray-400 mx-1"></span>
          </div>
        </div>

        <!-- Endorsed Row -->
        <div class="flex px-1 py-1">
          <span class="whitespace-nowrap mr-2 text-[10px]">Endorsed by (In-charge):</span>
          <span class="flex-grow border-b border-dotted border-gray-400 mx-1"></span>
        </div>
      </div>

    </div> <!-- End Outer Grid -->
  </div> <!-- End Main Document Container -->

</body>
</html>""";
}
