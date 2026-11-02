// Generated from Standard_reports/form_b2_monthly_family_planning_services_statistics.html
abstract final class FormB2Template {
  static const String html = r"""<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>FORM B2: MONTHLY FAMILY PLANNING SERVICES STATISTICS</title>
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
      .form-sheet {
        box-shadow: none !important;
        border: none !important;
        margin: 0 !important;
        padding: 8mm 12mm !important;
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

    table {
      border-collapse: collapse;
      width: 100%;
      table-layout: fixed;
    }

    th, td {
      border: 1.5px solid #111827;
      padding: 5px 8px;
      font-size: 13.5px;
      line-height: 1.25;
      color: #000;
      vertical-align: middle;
    }

    th {
      font-weight: bold;
      background-color: #f3f4f6;
      text-transform: uppercase;
    }

    .dotted-line {
      border-bottom: 1.5px dotted #111827;
      display: inline-block;
      height: 16px;
      vertical-align: bottom;
    }

    .cell-data {
      text-align: center;
      font-size: 14px;
      height: 28px;
    }

    .section-header-cell {
      background-color: #f9fafb;
      font-weight: bold;
    }
  </style>
</head>
<body class="py-6 px-2 flex flex-col items-center">

  <!-- Action Bar -->
  <div class="no-print w-full max-w-[760px] mb-3 flex items-center justify-between bg-white px-4 py-2 rounded border border-gray-300 shadow-sm text-xs">
    <div class="flex items-center space-x-2 text-gray-700 font-medium">
      <span class="w-2.5 h-2.5 rounded-full bg-emerald-600 inline-block"></span>
      <span>FORM B2: Monthly Family Planning Services Statistics (A4 Portrait)</span>
    </div>
    <button onclick="window.print()" class="px-3 py-1 bg-neutral-800 hover:bg-neutral-900 text-white rounded font-medium shadow-sm transition flex items-center gap-1.5">
      <svg class="w-3.5 h-3.5" fill="none" stroke="currentColor" viewBox="0 0 24 24"><path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M17 17h2a2 2 0 002-2v-4a2 2 0 00-2-2H5a2 2 0 00-2 2v4a2 2 0 002 2h2m2 4h6a2 2 0 002-2v-4H7v4a2 2 0 002 2zm8-12V5a2 2 0 00-2-2H9a2 2 0 00-2 2v4h10z" /></svg>
      Print Form (Portrait)
    </button>
  </div>

  <!-- Main Document Container -->
  <div class="form-sheet w-full max-w-[760px] bg-white px-8 py-8 shadow-md border border-gray-300 flex flex-col justify-between min-h-[1020px]">
    <div>
      <!-- Header Title -->
      <div class="text-center mb-6">
        <h1 class="text-[17px] font-bold uppercase tracking-tight text-black">
          FORM B2: MONTHLY FAMILY PLANNING SERVICES STATISTICS
        </h1>
      </div>

      <!-- Metadata Header Fields -->
      <div class="text-[13px] font-bold text-black mb-4 space-y-2">
        <!-- Row 1: Facility Name -->
        <div class="flex items-end w-full">
          <span class="whitespace-nowrap mr-1">FACILITY NAME:</span>
          <span class="dotted-line flex-grow"></span>
        </div>
        <!-- Row 2: Sub-District, District & Region -->
        <div class="flex items-end justify-between w-full">
          <div class="flex items-end w-[32%]">
            <span class="whitespace-nowrap mr-1">SUB-DISTRICT:</span>
            <span class="dotted-line flex-grow"></span>
          </div>
          <div class="flex items-end w-[32%]">
            <span class="whitespace-nowrap mr-1">DISTRICT:</span>
            <span class="dotted-line flex-grow"></span>
          </div>
          <div class="flex items-end w-[32%]">
            <span class="whitespace-nowrap mr-1">REGION:</span>
            <span class="dotted-line flex-grow"></span>
          </div>
        </div>
        <!-- Row 3: Month & Year -->
        <div class="flex items-end justify-between w-full">
          <div class="flex items-end w-[52%]">
            <span class="whitespace-nowrap mr-1">MONTH:</span>
            <span class="dotted-line flex-grow"></span>
          </div>
          <div class="flex items-end w-[44%]">
            <span class="whitespace-nowrap mr-1">YEAR:</span>
            <span class="dotted-line flex-grow"></span>
          </div>
        </div>
      </div>

      <!-- Main Statistics Table -->
      <table>
        <colgroup>
          <col style="width: 54%;">
          <col style="width: 23%;">
          <col style="width: 23%;">
        </colgroup>
        <thead>
          <tr>
            <th class="text-left font-bold pl-2">METHOD</th>
            <th class="text-center font-bold">1ST EVER</th>
            <th class="text-center font-bold">CONTINUING</th>
          </tr>
        </thead>
        <tbody>
          <tr>
            <td class="pl-2">A. Combined Oral Pill(Lo-Femenal)</td>
            <td class="cell-data"></td>
            <td class="cell-data"></td>
          </tr>
          <tr>
            <td class="pl-2">B. Progesterone Only Pill (Ovrette)</td>
            <td class="cell-data"></td>
            <td class="cell-data"></td>
          </tr>
          <tr>
            <td class="pl-2">C. Female Condom</td>
            <td class="cell-data"></td>
            <td class="cell-data"></td>
          </tr>
          <tr>
            <td class="pl-2">D. Female Condom</td>
            <td class="cell-data"></td>
            <td class="cell-data"></td>
          </tr>
          <tr>
            <td class="pl-2">E. IUD</td>
            <td class="cell-data"></td>
            <td class="cell-data"></td>
          </tr>
          <tr>
            <td class="pl-2">F. Microgynon</td>
            <td class="cell-data"></td>
            <td class="cell-data"></td>
          </tr>
          <tr>
            <td class="pl-2">G. Microlut</td>
            <td class="cell-data"></td>
            <td class="cell-data"></td>
          </tr>
          <tr>
            <td class="pl-2">H. Emergency contraceptives(Postinor 2)</td>
            <td class="cell-data"></td>
            <td class="cell-data"></td>
          </tr>
          <tr>
            <td class="pl-2">I. Spermicides</td>
            <td class="cell-data"></td>
            <td class="cell-data"></td>
          </tr>
          <tr>
            <td class="pl-2">J. Depo Provera</td>
            <td class="cell-data"></td>
            <td class="cell-data"></td>
          </tr>
          <tr>
            <td class="pl-2">K1. Bilateral tubal Ligation</td>
            <td class="cell-data"></td>
            <td class="cell-data"></td>
          </tr>
          <tr>
            <td class="pl-2">K2. Cesarean Section with BTL</td>
            <td class="cell-data"></td>
            <td class="cell-data"></td>
          </tr>
          <tr>
            <td class="pl-2">L. Vacsectomy</td>
            <td class="cell-data"></td>
            <td class="cell-data"></td>
          </tr>
          <tr>
            <td class="pl-2">M. Lactational Amenorrhea</td>
            <td class="cell-data"></td>
            <td class="cell-data"></td>
          </tr>
          <tr>
            <td class="pl-2">N. Natural Family Planning</td>
            <td class="cell-data"></td>
            <td class="cell-data"></td>
          </tr>
          <tr>
            <td class="pl-2">O. Norigynon</td>
            <td class="cell-data"></td>
            <td class="cell-data"></td>
          </tr>
          <tr>
            <td class="pl-2">P. Implants</td>
            <td class="cell-data"></td>
            <td class="cell-data"></td>
          </tr>

          <!-- Other Statistics Section Header -->
          <tr class="section-header-cell">
            <td class="pl-2 font-bold">Other Statistics</td>
            <td class="cell-data"></td>
            <td class="cell-data"></td>
          </tr>
          <tr>
            <td class="pl-2">M. IUD Removals</td>
            <td class="cell-data">
              <span class="mr-1 inline-block text-[12px] font-normal">Number</span>
            </td>
            <td class="cell-data"></td>
          </tr>
          <tr>
            <td class="pl-2">N. Implants Removals</td>
            <td class="cell-data"></td>
            <td class="cell-data"></td>
          </tr>
          <tr>
            <td class="pl-2">O. Interval BTL</td>
            <td class="cell-data"></td>
            <td class="cell-data"></td>
          </tr>
          <tr>
            <td class="pl-2">P. Postpartum BTL</td>
            <td class="cell-data"></td>
            <td class="cell-data"></td>
          </tr>
        </tbody>
      </table>
    </div>

    <!-- Bottom Endorsement Footer -->
    <div class="mt-6 text-[11px] font-bold text-black flex items-end justify-between w-full">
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
  </div>

</body>
</html>""";
}
