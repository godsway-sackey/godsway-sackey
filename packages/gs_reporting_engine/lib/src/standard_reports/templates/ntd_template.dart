// Generated from Standard_reports/ntd_monthly_reporting_form.html
abstract final class NtdTemplate {
  static const String html = r"""<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>NTD Monthly Reporting Form</title>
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
        padding: 6mm 8mm !important;
        width: 100% !important;
        max-width: 100% !important;
      }
      @page {
        size: A3 portrait;
        margin: 8mm 10mm;
      }
    }

    body {
      font-family: 'Times New Roman', Times, serif; /* Form appears to use a serif font for headers */
      color: #000000;
      background-color: #e5e7eb;
      -webkit-font-smoothing: antialiased;
    }

    /* Core Table Styling */
    table {
      border-collapse: collapse;
      width: 100%;
    }
    
    th, td {
      border: 1px solid #000;
      padding: 3px 6px;
      font-size: 13px;
      line-height: 1.2;
      vertical-align: middle;
      font-family: Arial, sans-serif; /* Tables use sans-serif */
    }

    /* Dark shaded cells for N/A fields */
    .cell-dark-na {
      background-color: #4b5563; /* Dark gray */
    }

    /* Light shaded cells for section headers */
    .section-header {
      background-color: #d1d5db; /* Light gray */
      font-weight: bold;
      text-align: left;
    }

    .cell-data {
      height: 22px;
      text-align: center;
      color: #1d4ed8; /* Blue handwriting simulation color */
      font-family: 'Comic Sans MS', cursive; /* To simulate the handwritten zeros */
    }

    .dotted-line {
      border-bottom: 1.5px dotted #000;
      display: inline-block;
      height: 14px;
      vertical-align: bottom;
    }
  </style>
</head>
<body class="py-6 px-2 sm:px-4 flex flex-col items-center">

  <!-- Action Bar -->
  <div class="no-print w-full max-w-[800px] mb-4 flex items-center justify-between bg-white px-4 py-2.5 rounded border border-gray-300 shadow-sm text-sm">
    <div class="flex items-center space-x-2 text-gray-700 font-medium">
      <span class="w-3 h-3 rounded-full bg-purple-600 inline-block"></span>
      <span>GHS NTD Monthly Reporting Form (A4 Portrait)</span>
    </div>
    <button onclick="window.print()" class="px-4 py-1.5 bg-neutral-800 hover:bg-neutral-900 text-white rounded font-medium shadow-sm transition flex items-center gap-2">
      <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24"><path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M17 17h2a2 2 0 002-2v-4a2 2 0 00-2-2H5a2 2 0 00-2 2v4a2 2 0 002 2h2m2 4h6a2 2 0 002-2v-4H7v4a2 2 0 002 2zm8-12V5a2 2 0 00-2-2H9a2 2 0 00-2 2v4h10z" /></svg>
      Print Portrait
    </button>
  </div>

  <!-- Main Document Container -->
  <div class="report-sheet w-full max-w-[800px] bg-white px-8 py-10 shadow-lg border border-gray-400">
    
    <!-- Header Titles -->
    <div class="text-center mb-6">
      <h1 class="text-[20px] font-bold leading-tight">Ghana Health Service</h1>
      <h2 class="text-[18px] font-bold leading-tight mt-1">Neglected Tropical Diseases Program</h2>
      <h3 class="text-[17px] font-bold leading-tight mt-1 underline decoration-[1.5px] underline-offset-4">
        Neglected Tropical Diseases (NTDs) Monthly Reporting Form
      </h3>
    </div>

    <!-- Metadata Fields -->
    <div class="font-sans text-[14px] mb-2">
      <!-- Row 1 -->
      <div class="flex items-end justify-between w-full mb-3">
        <div class="flex items-end w-[35%]">
          <span class="mr-2">Region</span>
          <span class="dotted-line flex-grow"></span>
        </div>
        <div class="flex items-end w-[30%]">
          <span class="mr-2">District</span>
          <span class="dotted-line flex-grow"></span>
        </div>
        <div class="flex items-end w-[32%]">
          <span class="mr-2">Sub-District</span>
          <span class="dotted-line flex-grow"></span>
        </div>
      </div>
      <!-- Row 2 -->
      <div class="flex items-end justify-between w-full mb-1">
        <div class="flex items-end w-[60%]">
          <span class="mr-2">Facility Name</span>
          <span class="dotted-line flex-grow"></span>
        </div>
        <div class="flex items-end w-[22%]">
          <span class="mr-2">Month</span>
          <span class="dotted-line flex-grow"></span>
        </div>
        <div class="flex items-end w-[15%]">
          <span class="mr-2">Year</span>
          <span class="dotted-line flex-grow"></span>
        </div>
      </div>
    </div>

    <!-- Wrapping container to make all tables look like one seamless block -->
    <div class="border-[1.5px] border-black border-b-0">
      
      <!-- TABLE 1: Diseases (New Cases Only) -->
      <table class="border-t-0 border-l-0 border-r-0">
        <colgroup>
          <col style="width: 20%;">
          <col style="width: 13.33%;">
          <col style="width: 13.33%;">
          <col style="width: 13.33%;">
          <col style="width: 13.33%;">
          <col style="width: 13.33%;">
          <col style="width: 13.33%;">
        </colgroup>
        <thead>
          <tr>
            <th colspan="7" class="section-header border-t-0 border-l-0 border-r-0 pl-2">Diseases (New Cases Only)</th>
          </tr>
          <tr>
            <th rowspan="2" class="text-left font-bold border-l-0">Age Groups</th>
            <th colspan="2" class="font-bold text-left pl-2">Lymphedema</th>
            <th colspan="2" class="font-bold text-left pl-2">Scabies</th>
            <th colspan="2" class="font-bold text-left pl-2 border-r-0">Genital Schistosomiasis</th>
          </tr>
          <tr>
            <th class="font-bold">Male</th>
            <th class="font-bold">Female</th>
            <th class="font-bold">Male</th>
            <th class="font-bold">Female</th>
            <th class="font-bold">Male</th>
            <th class="font-bold border-r-0">Female</th>
          </tr>
        </thead>
        <tbody>
          <tr>
            <td class="border-l-0">0-28 days</td>
            <td class="cell-dark-na"></td><td class="cell-dark-na"></td>
            <td class="cell-data"></td><td class="cell-data"></td>
            <td class="cell-dark-na"></td><td class="cell-dark-na border-r-0"></td>
          </tr>
          <tr>
            <td class="border-l-0">1-11 months</td>
            <td class="cell-dark-na"></td><td class="cell-dark-na"></td>
            <td class="cell-data"></td><td class="cell-data"></td>
            <td class="cell-dark-na"></td><td class="cell-dark-na border-r-0"></td>
          </tr>
          <tr>
            <td class="border-l-0">1-4 Years</td>
            <td class="cell-data"></td><td class="cell-data"></td>
            <td class="cell-data"></td><td class="cell-data"></td>
            <td class="cell-dark-na"></td><td class="cell-dark-na border-r-0"></td>
          </tr>
          <tr>
            <td class="border-l-0">5-9 Years</td>
            <td class="cell-data"></td><td class="cell-data"></td>
            <td class="cell-data"></td><td class="cell-data"></td>
            <td class="cell-dark-na"></td><td class="cell-dark-na border-r-0"></td>
          </tr>
          <tr>
            <td class="border-l-0">10-14 Years</td>
            <td class="cell-data"></td><td class="cell-data"></td>
            <td class="cell-data"></td><td class="cell-data"></td>
            <td class="cell-dark-na"></td><td class="cell-dark-na border-r-0"></td>
          </tr>
          <tr>
            <td class="border-l-0">15-17 Years</td>
            <td class="cell-data"></td><td class="cell-data"></td>
            <td class="cell-data"></td><td class="cell-data"></td>
            <td class="cell-dark-na"></td><td class="cell-dark-na border-r-0"></td>
          </tr>
          <tr>
            <td class="border-l-0">18-19 Years</td>
            <td class="cell-data"></td><td class="cell-data"></td>
            <td class="cell-data"></td><td class="cell-data"></td>
            <td class="cell-data"></td><td class="cell-data border-r-0"></td>
          </tr>
          <tr>
            <td class="border-l-0">20-34 Years</td>
            <td class="cell-data"></td><td class="cell-data"></td>
            <td class="cell-data"></td><td class="cell-data"></td>
            <td class="cell-data"></td><td class="cell-data border-r-0"></td>
          </tr>
          <tr>
            <td class="border-l-0">35- 49 Years</td>
            <td class="cell-data"></td><td class="cell-data"></td>
            <td class="cell-data"></td><td class="cell-data"></td>
            <td class="cell-data"></td><td class="cell-data border-r-0"></td>
          </tr>
          <tr>
            <td class="border-l-0">50-59 Years</td>
            <td class="cell-data"></td><td class="cell-data"></td>
            <td class="cell-data"></td><td class="cell-data"></td>
            <td class="cell-data"></td><td class="cell-data border-r-0"></td>
          </tr>
          <tr>
            <td class="border-l-0">60-69 Years</td>
            <td class="cell-data"></td><td class="cell-data"></td>
            <td class="cell-data"></td><td class="cell-data"></td>
            <td class="cell-data"></td><td class="cell-data border-r-0"></td>
          </tr>
          <tr>
            <td class="border-l-0">70 Years +</td>
            <td class="cell-data"></td><td class="cell-data"></td>
            <td class="cell-data"></td><td class="cell-data"></td>
            <td class="cell-data"></td><td class="cell-data border-r-0"></td>
          </tr>
          <tr>
            <td class="border-l-0">Total</td>
            <td class="cell-data"></td><td class="cell-data"></td>
            <td class="cell-data"></td><td class="cell-data"></td>
            <td class="cell-data"></td><td class="cell-data border-r-0"></td>
          </tr>
        </tbody>
      </table>

      <!-- TABLE 2: Lymphedema (Affected Parts) -->
      <table class="border-t-0 border-l-0 border-r-0">
        <colgroup>
          <col style="width: 10%;"><col style="width: 10%;"><col style="width: 10%;">
          <col style="width: 10%;"><col style="width: 10%;"><col style="width: 10%;">
          <col style="width: 10%;"><col style="width: 10%;"><col style="width: 10%;">
          <col style="width: 10%;">
        </colgroup>
        <thead>
          <tr>
            <th colspan="10" class="section-header border-t-0 border-l-0 border-r-0 pl-2">Lymphedema (Affected Parts)</th>
          </tr>
          <tr>
            <th colspan="3" class="text-left pl-2 border-l-0 font-bold">Leg</th>
            <th colspan="3" class="text-left pl-2 font-bold">Hand</th>
            <th colspan="3" class="text-left pl-2 font-bold">Breast</th>
            <th class="text-left pl-2 font-bold border-r-0">Other</th>
          </tr>
          <tr>
            <th class="font-normal border-l-0">Right</th><th class="font-normal">Left</th><th class="font-normal">Both</th>
            <th class="font-normal">Right</th><th class="font-normal">Left</th><th class="font-normal">Both</th>
            <th class="font-normal">Right</th><th class="font-normal">Left</th><th class="font-normal">Both</th>
            <th class="font-normal border-r-0"></th>
          </tr>
        </thead>
        <tbody>
          <tr>
            <td class="cell-data border-l-0"></td><td class="cell-data"></td><td class="cell-data"></td>
            <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
            <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
            <td class="cell-data border-r-0"></td>
          </tr>
        </tbody>
      </table>

      <!-- TABLE 3: Staging of Lymphedema -->
      <table class="border-t-0 border-l-0 border-r-0">
        <colgroup>
          <col style="width: 11.11%;"><col style="width: 11.11%;"><col style="width: 11.11%;">
          <col style="width: 11.11%;"><col style="width: 11.11%;"><col style="width: 11.11%;">
          <col style="width: 11.11%;"><col style="width: 11.11%;"><col style="width: 11.11%;">
        </colgroup>
        <thead>
          <tr>
            <th colspan="9" class="section-header border-t-0 border-l-0 border-r-0 pl-2">Staging of Lymphedema/Elephantiasis (Legs Only)</th>
          </tr>
          <tr>
            <th colspan="3" class="text-left pl-2 border-l-0 font-bold">Mild</th>
            <th colspan="3" class="text-left pl-2 font-bold">Moderate</th>
            <th colspan="3" class="text-left pl-2 border-r-0 font-bold">Severe</th>
          </tr>
          <tr>
            <th class="font-normal border-l-0">Right</th><th class="font-normal">Left</th><th class="font-normal">Both</th>
            <th class="font-normal">Right</th><th class="font-normal">Left</th><th class="font-normal">Both</th>
            <th class="font-normal">Right</th><th class="font-normal">Left</th><th class="font-normal border-r-0">Both</th>
          </tr>
        </thead>
        <tbody>
          <tr>
            <td class="cell-data border-l-0"></td><td class="cell-data"></td><td class="cell-data"></td>
            <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
            <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data border-r-0"></td>
          </tr>
        </tbody>
      </table>

      <!-- TABLE 4: Management Care -->
      <table class="border-t-0 border-l-0 border-r-0">
        <colgroup>
          <col style="width: 22%;">
          <col style="width: 22%;">
          <col style="width: 22%;">
          <col style="width: 34%;">
        </colgroup>
        <thead>
          <tr>
            <th colspan="4" class="section-header border-t-0 border-l-0 border-r-0 pl-2">Lymphedema Management Care (Old and New Cases)</th>
          </tr>
          <tr>
            <th class="text-left pl-2 border-l-0 font-bold">Male</th>
            <th class="text-left pl-2 font-bold">Female</th>
            <th class="text-left pl-2 font-bold">Total</th>
            <th class="cell-dark-na border-r-0"></th>
          </tr>
        </thead>
        <tbody>
          <tr>
            <td class="cell-data border-l-0"></td>
            <td class="cell-data"></td>
            <td class="cell-data"></td>
            <td class="cell-dark-na border-r-0"></td>
          </tr>
        </tbody>
      </table>

      <!-- TABLE 5: Hydrocele -->
      <table class="border-t-0 border-l-0 border-r-0">
        <colgroup>
          <col style="width: 25%;">
          <col style="width: 25%;">
          <col style="width: 25%;">
          <col style="width: 25%;">
        </colgroup>
        <thead>
          <tr>
            <th colspan="4" class="section-header border-t-0 border-l-0 border-r-0 pl-2">Hydrocele Cases and Surgeries</th>
          </tr>
        </thead>
        <tbody>
          <tr>
            <td class="font-bold border-l-0">Total Hydrocele Cases Reported</td>
            <td class="cell-data"></td>
            <td colspan="2" class="cell-dark-na border-r-0"></td>
          </tr>
          <tr>
            <td colspan="4" class="section-header border-l-0 border-r-0 pl-2">Hydrocele Surgeries</td>
          </tr>
          <tr>
            <td class="border-l-0"></td>
            <td class="font-bold text-center">Complicated</td>
            <td class="font-bold text-center">Uncomplicated</td>
            <td class="font-bold text-center border-r-0">Total</td>
          </tr>
          <tr>
            <td class="font-bold border-l-0">Unilateral</td>
            <td class="cell-data"></td>
            <td class="cell-data"></td>
            <td class="cell-data border-r-0"></td>
          </tr>
          <tr>
            <td class="font-bold border-l-0">Bilateral</td>
            <td class="cell-data"></td>
            <td class="cell-data"></td>
            <td class="cell-data border-r-0"></td>
          </tr>
        </tbody>
      </table>

      <!-- TABLE 6: Training -->
      <table class="border-t-0 border-l-0 border-r-0 border-b-0">
        <colgroup>
          <col style="width: 25%;">
          <col style="width: 25%;">
          <col style="width: 25%;">
          <col style="width: 25%;">
        </colgroup>
        <tbody>
          <tr>
            <td colspan="3" class="font-bold border-l-0 py-2">Has This Facility been trained on Lymphedema Management Care</td>
            <td class="border-r-0 text-center font-bold">
              <span class="mr-4"><input type="checkbox" class="mr-1 align-middle"> Yes</span>
              <span><input type="checkbox" class="mr-1 align-middle"> No</span>
            </td>
          </tr>
          <tr>
            <td colspan="4" class="section-header border-l-0 border-r-0 pl-2">New Health Workers Trained in Morbidity Management and Disability Prevention (MMDP)</td>
          </tr>
          <tr>
            <th class="font-bold border-l-0 text-center">Male</th>
            <th class="font-bold text-center">Female</th>
            <th class="font-bold text-center">Total</th>
            <th class="cell-dark-na border-r-0"></th>
          </tr>
          <tr>
            <td class="cell-data border-l-0 border-b-0 text-center font-bold">0</td>
            <td class="cell-data border-b-0 text-center font-bold">0</td>
            <td class="cell-data border-b-0 text-center font-bold">0</td>
            <td class="cell-dark-na border-r-0 border-b-0"></td>
          </tr>
        </tbody>
      </table>

    </div> <!-- End seamless table container -->

    <!-- Endorsement Footer -->
    <div class="mt-6 pt-2 text-[11px] font-bold text-black flex items-end justify-between w-full">
      <div class="flex items-end w-[36%]">
        <span class="whitespace-nowrap mr-1">Facility In-Charge:</span>
        <span class="dotted-line flex-grow"></span>
      </div>
      <div class="flex items-end w-[34%]">
        <span class="whitespace-nowrap mr-1">Signature:</span>
        <span class="dotted-line flex-grow"></span>
      </div>
      <div class="flex items-end w-[24%]">
        <span class="whitespace-nowrap mr-1">Date:</span>
        <span class="dotted-line flex-grow"></span>
      </div>
    </div>

  </div> <!-- End Main Container -->

</body>
</html>""";
}
