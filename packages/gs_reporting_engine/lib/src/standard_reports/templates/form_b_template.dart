// Generated from Standard_reports/family_planning_monthly_returns.html
abstract final class FormBTemplate {
  static const String html = r"""<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>Form B - Family Planning Returns</title>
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
      .page-sheet {
        box-shadow: none !important;
        border: none !important;
        margin: 0 !important;
        padding: 4mm 6mm !important;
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
      padding: 1.5px 2px;
      font-size: 9.5px;
      line-height: 1.1;
      vertical-align: middle;
      color: #000;
      text-align: center;
    }

    th {
      font-weight: bold;
      background-color: #ffffff;
    }

    .shaded-na {
      background-color: #9ca3af; /* Gray out non-applicable cells like C/S BTL stock */
    }

    .dotted-line {
      border-bottom: 1px dotted #111827;
      display: inline-block;
      height: 12px;
      vertical-align: bottom;
    }

    .cell-data {
      height: 16px;
      font-size: 10px;
    }

    .text-left-custom {
      text-align: left !important;
      padding-left: 3px !important;
    }
  </style>
</head>
<body class="py-4 px-2 flex flex-col items-center">

  <!-- Action Bar -->
  <div class="no-print w-full max-w-[1100px] mb-3 flex items-center justify-between bg-white px-4 py-2 rounded border border-gray-300 shadow-sm text-xs">
    <div class="flex items-center space-x-2 text-gray-700 font-medium">
      <span class="w-2.5 h-2.5 rounded-full bg-emerald-600 inline-block"></span>
      <span>Ghana Health Service - Form B: Family Planning Returns (A4 Landscape - Front & Back)</span>
    </div>
    <button onclick="window.print()" class="px-3 py-1 bg-neutral-800 hover:bg-neutral-900 text-white rounded font-medium shadow-sm transition flex items-center gap-1.5">
      <svg class="w-3.5 h-3.5" fill="none" stroke="currentColor" viewBox="0 0 24 24"><path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M17 17h2a2 2 0 002-2v-4a2 2 0 00-2-2H5a2 2 0 00-2 2v4a2 2 0 002 2h2m2 4h6a2 2 0 002-2v-4H7v4a2 2 0 002 2zm8-12V5a2 2 0 00-2-2H9a2 2 0 00-2 2v4h10z" /></svg>
      Print Both Pages (Landscape)
    </button>
  </div>

  <!-- ==================== PAGE 1: COMMODITY & LOGISTICS ==================== -->
  <div class="page-sheet w-full max-w-[1100px] bg-white p-4 shadow-md border border-gray-300 mb-6">
    
    <!-- Title -->
    <div class="text-center mb-2">
      <h1 class="text-[13px] font-bold uppercase tracking-wide">FORM B - FAMILY PLANNING RETURNS</h1>
    </div>

    <!-- Metadata Header Fields -->
    <div class="text-[11px] font-bold text-black mb-2 flex items-end justify-between flex-wrap gap-y-1">
      <div class="flex items-end w-[22%]">
        <span class="whitespace-nowrap mr-1">Facility:</span>
        <span class="dotted-line flex-grow"></span>
      </div>
      <div class="flex items-end w-[17%]">
        <span class="whitespace-nowrap mr-1">Sub-District:</span>
        <span class="dotted-line flex-grow"></span>
      </div>
      <div class="flex items-end w-[17%]">
        <span class="whitespace-nowrap mr-1">District:</span>
        <span class="dotted-line flex-grow"></span>
      </div>
      <div class="flex items-end w-[17%]">
        <span class="whitespace-nowrap mr-1">Region:</span>
        <span class="dotted-line flex-grow"></span>
      </div>
      <div class="flex items-end w-[13%]">
        <span class="whitespace-nowrap mr-1">Month:</span>
        <span class="dotted-line flex-grow"></span>
      </div>
      <div class="flex items-end w-[10%]">
        <span class="whitespace-nowrap mr-1">Year:</span>
        <span class="dotted-line flex-grow"></span>
      </div>
    </div>

    <!-- Main Table Page 1 -->
    <table>
      <colgroup>
        <col style="width: 17%;"> <!-- Commodity name -->
        <col style="width: 5.5%;"> <!-- Col 1: Beginning Balance -->
        <col style="width: 5%;">   <!-- Col 2: GHS -->
        <col style="width: 5.5%;"> <!-- Col 3: Other Sources -->
        <col style="width: 5%;">   <!-- Col 4: Total -->
        <col style="width: 5%;">   <!-- Col 5: GHS -->
        <col style="width: 5.5%;"> <!-- Col 6: Other Sources -->
        <col style="width: 5%;">   <!-- Col 7: Total -->
        <col style="width: 6.5%;"> <!-- Col 8: Loss/Demo/Expired -->
        <col style="width: 6.5%;"> <!-- Col 9: Ending Balance -->
        <col style="width: 9.5%;"> <!-- Col 10: Unit Price -->
        <col style="width: 7%;">   <!-- Col 11: CEDIS collected -->
        <col style="width: 7%;">   <!-- Col 12: CEDIS Retained -->
      </colgroup>
      <thead>
        <tr>
          <th rowspan="2">COMMODITY (BRAND NAME)</th>
          <th rowspan="2" class="text-[9px] leading-tight">Beginning<br>Balance</th>
          <th colspan="3">Received</th>
          <th colspan="3">Issued/Dispensed</th>
          <th rowspan="2" class="text-[8.5px] leading-tight">Loss/<br>Demonstration/<br>Expired</th>
          <th rowspan="2" class="text-[8.5px] leading-tight">Ending Balance<br>(1+4)-(7+8)</th>
          <th rowspan="2" class="text-[8.5px] leading-tight">Unit Price<br><span class="font-normal text-[7.5px]">(Cedis) [if not an MOH agency]</span></th>
          <th rowspan="2" class="text-[8.5px] leading-tight">CEDIS collected<br><span class="font-normal text-[7.5px]">Col 5 x Col 10</span></th>
          <th rowspan="2" class="text-[8.5px] leading-tight">CEDIS Retained<br><span class="font-normal text-[7.5px]">SDHS 50% x Col 11</span></th>
        </tr>
        <tr>
          <th class="text-[8.5px]">GHS</th>
          <th class="text-[8.5px]">Other Sources</th>
          <th class="text-[8.5px]">Total</th>
          <th class="text-[8.5px]">GHS</th>
          <th class="text-[8.5px]">Other Sources</th>
          <th class="text-[8.5px]">Total</th>
        </tr>
        <tr class="bg-gray-100 text-[8px] font-bold">
          <td></td>
          <td>1</td>
          <td>2</td>
          <td>3</td>
          <td>4</td>
          <td>5</td>
          <td>6</td>
          <td>7</td>
          <td>8</td>
          <td>9</td>
          <td>10</td>
          <td>11</td>
          <td>12</td>
        </tr>
      </thead>
      <tbody>
        <tr>
          <td class="text-left-custom uppercase font-semibold text-[8.5px]">Male Condom (Latex)</td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td class="text-[8.5px]">0.1/3pieces</td><td class="cell-data"></td><td class="cell-data"></td>
        </tr>
        <tr>
          <td class="text-left-custom uppercase font-semibold text-[8.5px]">Female Condom</td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td class="text-[8.5px]">0.03/piece</td><td class="cell-data"></td><td class="cell-data"></td>
        </tr>
        <tr>
          <td class="text-left-custom uppercase font-semibold text-[8.5px] leading-tight">Levonorgestrel 75 mg 2 Rod (Jadelle)</td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td class="text-[8.5px]">2.0/piece</td><td class="cell-data"></td><td class="cell-data"></td>
        </tr>
        <tr>
          <td class="text-left-custom uppercase font-semibold text-[8.5px] leading-tight">Etonogestrel 68mg 1 Rod (Implanon NXT)</td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td class="text-[8.5px]">2.0/piece</td><td class="cell-data"></td><td class="cell-data"></td>
        </tr>
        <tr>
          <td class="text-left-custom uppercase font-semibold text-[8.5px]">Sino-Implant (Zarin)</td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td class="text-[8.5px]">2.0/piece</td><td class="cell-data"></td><td class="cell-data"></td>
        </tr>
        <!-- Natural -->
        <tr>
          <td rowspan="2" class="text-left-custom uppercase font-semibold text-[8.5px]">
            <div class="flex items-center justify-between">
              <span>Natural</span>
              <div class="text-[8px] font-normal border-l border-black pl-1 text-right">
                <div>Cycle Beads</div>
                <div class="border-t border-black mt-0.5 pt-0.5">Others</div>
              </div>
            </div>
          </td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td class="text-[8.5px]">1.0/piece</td><td class="cell-data"></td><td class="cell-data"></td>
        </tr>
        <tr>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td class="shaded-na"></td><td class="cell-data"></td><td class="cell-data"></td>
        </tr>
        <tr>
          <td class="text-left-custom uppercase font-semibold text-[8.5px]">DMPA 150 mg (Depo Provera)</td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td class="text-[8.5px]">0.5/dose</td><td class="cell-data"></td><td class="cell-data"></td>
        </tr>
        <!-- DMPA-SC -->
        <tr>
          <td rowspan="2" class="text-left-custom uppercase font-semibold text-[8.5px]">
            <div class="flex items-center justify-between">
              <span>DMPA - SC (Sayana Press)</span>
              <div class="text-[7.5px] font-normal border-l border-black pl-1 text-right leading-tight">
                <div>Provider Admin</div>
                <div class="border-t border-black mt-0.5 pt-0.5">Self-Inject</div>
              </div>
            </div>
          </td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td class="text-[8.5px]">0.5/dose</td><td class="cell-data"></td><td class="cell-data"></td>
        </tr>
        <tr>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td class="text-[8.5px]">0.5/dose</td><td class="cell-data"></td><td class="cell-data"></td>
        </tr>
        <tr>
          <td class="text-left-custom uppercase font-semibold text-[8.5px]">CIC (Norigynon)</td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td class="text-[8.5px]">0.5/dose</td><td class="cell-data"></td><td class="cell-data"></td>
        </tr>
        <tr>
          <td class="text-left-custom uppercase font-semibold text-[8px] leading-tight">Copper TCu380A Intrauterine Device</td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td class="text-[8.5px]">2.0/unit</td><td class="cell-data"></td><td class="cell-data"></td>
        </tr>
        <tr>
          <td class="text-left-custom uppercase font-semibold text-[8px] leading-tight">Levonorgestrel Intra-uterine System (LNG/IUS)</td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td class="text-[8.5px]">2.0/cycle</td><td class="cell-data"></td><td class="cell-data"></td>
        </tr>
        <!-- Surgical procedures with shaded non-applicable fields -->
        <tr>
          <td class="text-left-custom uppercase font-semibold text-[8.5px]">C/S BTL</td>
          <td colspan="3" class="shaded-na"></td><td class="shaded-na"></td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td colspan="2" class="shaded-na"></td>
          <td class="text-[8.5px]">10</td><td class="cell-data"></td><td class="cell-data"></td>
        </tr>
        <tr>
          <td class="text-left-custom uppercase font-semibold text-[8.5px]">BTL</td>
          <td colspan="3" class="shaded-na"></td><td class="shaded-na"></td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td colspan="2" class="shaded-na"></td>
          <td class="text-[8.5px]">10</td><td class="cell-data"></td><td class="cell-data"></td>
        </tr>
        <tr>
          <td class="text-left-custom uppercase font-semibold text-[8.5px]">Vasectomy</td>
          <td colspan="3" class="shaded-na"></td><td class="shaded-na"></td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td colspan="2" class="shaded-na"></td>
          <td class="text-[8.5px]">10</td><td class="cell-data"></td><td class="cell-data"></td>
        </tr>
        <tr>
          <td class="text-left-custom uppercase font-semibold text-[8.5px]">LAM</td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td class="shaded-na"></td><td class="cell-data"></td><td class="cell-data"></td>
        </tr>
        <tr>
          <td class="text-left-custom uppercase font-semibold text-[8px] leading-tight">Ethinylestradiol/Iron/Levonorgestrel 0.03/75/0.15 mg (Micro G)</td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td class="text-[8.5px]">0.20/cycle</td><td class="cell-data"></td><td class="cell-data"></td>
        </tr>
        <tr>
          <td class="text-left-custom uppercase font-semibold text-[8px] leading-tight">Levonorgestrel 0.75 mg (All Emergency Contraceptive Pills)</td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td class="text-[8.5px]">2.0/pack</td><td class="cell-data"></td><td class="cell-data"></td>
        </tr>
        <tr>
          <td class="text-left-custom uppercase font-semibold text-[8px] leading-tight">Levonorgestrel 30mcg (Microlut)</td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td class="text-[8.5px]">0.2/cycle</td><td class="cell-data"></td><td class="cell-data"></td>
        </tr>
      </tbody>
    </table>
  </div>

  <!-- ==================== PAGE 2: CLIENT DEMOGRAPHICS & VISITS ==================== -->
  <div class="page-sheet page-break w-full max-w-[1100px] bg-white p-4 shadow-md border border-gray-300">
    
    <!-- Title Page 2 -->
    <div class="text-center mb-1">
      <h2 class="text-[12px] font-bold uppercase tracking-wider">TYPES OF CLIENTS</h2>
    </div>

    <!-- Main Demographics Table -->
    <table class="mb-3">
      <thead>
        <tr>
          <th rowspan="3" style="width: 17%;">COMMODITY (BRAND NAME)</th>
          <th colspan="14">ACCEPTORS</th>
          <th colspan="7" style="width: 25.5%;">VISITS</th>
        </tr>
        <tr>
          <th colspan="7">NEW ACCEPTORS</th>
          <th colspan="7">CONTINUING ACCEPTORS</th>
          <th rowspan="2" class="text-[8px]">10-14yrs</th>
          <th rowspan="2" class="text-[8px]">15-19yrs</th>
          <th rowspan="2" class="text-[8px]">20-24yrs</th>
          <th rowspan="2" class="text-[8px]">25-29yrs</th>
          <th rowspan="2" class="text-[8px]">30-34yrs</th>
          <th rowspan="2" class="text-[8px]">35yrs &<br>Above</th>
          <th rowspan="2" class="text-[8px]">Total</th>
        </tr>
        <tr class="text-[8px]">
          <th>10-14yrs</th><th>15-19yrs</th><th>20-24yrs</th><th>25-29yrs</th><th>30-34yrs</th><th>35yrs &<br>Above</th><th>Total</th>
          <th>10-14yrs</th><th>15-19yrs</th><th>20-24yrs</th><th>25-29yrs</th><th>30-34yrs</th><th>35yrs &<br>Above</th><th>Total</th>
        </tr>
      </thead>
      <tbody>
        <tr>
          <td class="text-left-custom uppercase font-semibold text-[8.5px]">Male Condom (Latex)</td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
        </tr>
        <tr>
          <td class="text-left-custom uppercase font-semibold text-[8.5px]">Female Condom</td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
        </tr>
        <tr>
          <td class="text-left-custom uppercase font-semibold text-[8px]">Levonorgestrel 75 mg 2 Rod (Jadelle)</td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
        </tr>
        <tr>
          <td class="text-left-custom uppercase font-semibold text-[8px]">Etonogestrel 68mg 1 Rod (Implanon NXT)</td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
        </tr>
        <tr>
          <td class="text-left-custom uppercase font-semibold text-[8.5px]">Sino-Implant (Zarin)</td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
        </tr>
        <!-- Natural -->
        <tr>
          <td rowspan="2" class="text-left-custom uppercase font-semibold text-[8.5px]">
            <div class="flex items-center justify-between">
              <span>Natural</span>
              <div class="text-[8px] font-normal border-l border-black pl-1 text-right">
                <div>Cycle Beads</div>
                <div class="border-t border-black mt-0.5 pt-0.5">Others</div>
              </div>
            </div>
          </td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
        </tr>
        <tr>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
        </tr>
        <tr>
          <td class="text-left-custom uppercase font-semibold text-[8.5px]">DMPA 150 mg (Depo Provera)</td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
        </tr>
        <!-- DMPA-SC -->
        <tr>
          <td rowspan="2" class="text-left-custom uppercase font-semibold text-[8.5px]">
            <div class="flex items-center justify-between">
              <span>DMPA - SC (Sayana Press)</span>
              <div class="text-[7.5px] font-normal border-l border-black pl-1 text-right leading-tight">
                <div>Provider Admin</div>
                <div class="border-t border-black mt-0.5 pt-0.5">Self-Inject</div>
              </div>
            </div>
          </td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
        </tr>
        <tr>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
        </tr>
        <tr>
          <td class="text-left-custom uppercase font-semibold text-[8.5px]">CIC (Norigynon)</td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
        </tr>
        <tr>
          <td class="text-left-custom uppercase font-semibold text-[8px] leading-tight">Copper TCu380A Intrauterine Device</td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
        </tr>
        <tr>
          <td class="text-left-custom uppercase font-semibold text-[8px] leading-tight">Levonorgestrel Intra-uterine System (LNG/IUS)</td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
        </tr>
        <tr>
          <td class="text-left-custom uppercase font-semibold text-[8.5px]">C/S BTL</td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
        </tr>
        <tr>
          <td class="text-left-custom uppercase font-semibold text-[8.5px]">BTL</td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
        </tr>
        <tr>
          <td class="text-left-custom uppercase font-semibold text-[8.5px]">Vasectomy</td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
        </tr>
        <tr>
          <td class="text-left-custom uppercase font-semibold text-[8.5px]">LAM</td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
        </tr>
        <tr>
          <td class="text-left-custom uppercase font-semibold text-[8px] leading-tight">Ethinylestradiol/Iron/Levonorgestrel 0.03/75/0.15 mg (Micro G)</td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
        </tr>
        <tr>
          <td class="text-left-custom uppercase font-semibold text-[8px] leading-tight">Levonorgestrel 0.75 mg (All Emergency Contraceptive Pills)</td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
        </tr>
        <tr>
          <td class="text-left-custom uppercase font-semibold text-[8px] leading-tight">Levonorgestrel 30mcg (Microlut)</td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
        </tr>
      </tbody>
    </table>

    <!-- Bottom Section: Marital Status Table + Sign-off Block -->
    <div class="flex justify-between items-start gap-4">
      
      <!-- Table 2: Marital Status & Counseled Only -->
      <div class="w-[62%]">
        <div class="text-center font-bold text-[10px] mb-1 uppercase">MARITAL STATUS</div>
        <table>
          <thead>
            <tr class="text-[9px]">
              <th style="width: 20%;">Age</th>
              <th>Never Married</th>
              <th>Married</th>
              <th>Co-Habiting</th>
              <th>Divorced</th>
              <th>Window(er)</th>
              <th>Total</th>
              <th style="width: 18%;" class="bg-gray-100 font-bold">COUNSELED ONLY</th>
            </tr>
          </thead>
          <tbody>
            <tr>
              <td class="font-semibold text-[9px]">10-14yrs</td>
              <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
            </tr>
            <tr>
              <td class="font-semibold text-[9px]">15-19yrs</td>
              <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
            </tr>
            <tr>
              <td class="font-semibold text-[9px]">20-24yrs</td>
              <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
            </tr>
            <tr>
              <td class="font-semibold text-[9px]">25-29yrs</td>
              <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
            </tr>
            <tr>
              <td class="font-semibold text-[9px]">30-34yrs</td>
              <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
            </tr>
            <tr>
              <td class="font-semibold text-[9px]">35yrs & Above</td>
              <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
            </tr>
            <tr class="font-bold bg-gray-50">
              <td>Total</td>
              <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
            </tr>
          </tbody>
        </table>
      </div>

      <!-- Sign-off Block -->
      <div class="w-[36%] text-[10px] space-y-2 pt-2">
        <div class="flex items-end">
          <span class="whitespace-nowrap mr-1">Name of In-Charge:</span>
          <span class="dotted-line flex-grow"></span>
        </div>
        <div class="flex items-end">
          <span class="whitespace-nowrap mr-1">Date of Submission:</span>
          <span class="dotted-line flex-grow"></span>
        </div>
        <div class="flex items-end">
          <span class="whitespace-nowrap mr-1">Signature/Stamp:</span>
          <span class="dotted-line flex-grow"></span>
        </div>
        <div class="pt-2">
          <div class="flex items-end mb-2">
            <span class="whitespace-nowrap mr-1">Received by:</span>
            <span class="dotted-line flex-grow"></span>
          </div>
          <div class="flex items-end mb-2">
            <span class="whitespace-nowrap mr-1">Date Received:</span>
            <span class="dotted-line flex-grow"></span>
          </div>
          <div class="flex items-end">
            <span class="whitespace-nowrap mr-1">Sign:</span>
            <span class="dotted-line flex-grow"></span>
          </div>
        </div>
      </div>

    </div>

  </div>

</body>
</html>""";
}
