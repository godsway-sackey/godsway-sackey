// Generated from Standard_reports/monthly_health_promotion_report.html
abstract final class HpTemplate {
  static const String html = r"""<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>Monthly Health Promotion Report</title>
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
        margin: 0 auto !important;
        padding: 5mm 6mm !important;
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

    /* Core table styling */
    .report-table {
      border-collapse: collapse;
      width: 100%;
      table-layout: fixed;
    }

    .report-table th, 
    .report-table td {
      border: 1px solid #111827;
      padding: 3px 4px;
      font-size: 9px;
      line-height: 1.15;
      vertical-align: middle;
      color: #000;
    }

    .report-table th {
      font-weight: bold;
      text-align: center;
      background-color: #ffffff;
    }

    .section-header td {
      font-weight: bold;
      text-align: left !important;
      padding-left: 6px !important;
      font-size: 9.5px;
      background-color: #ffffff;
    }

    .text-left-cell {
      text-align: left !important;
      padding-left: 6px !important;
    }

    /* Simulating handwritten entries */
    .cell-data {
      height: 16px;
      text-align: center;
      font-family: 'Comic Sans MS', 'Chalkboard SE', cursive;
      color: #1e3a8a; /* Blue pen color */
      font-size: 11px;
    }

    .dotted-line {
      border-bottom: 1.5px dotted #111827;
      display: inline-block;
      height: 12px;
      vertical-align: bottom;
    }

    /* Complex Bottom Section Table Reset */
    .sub-table {
      border-collapse: collapse;
      width: 100%;
      height: 100%;
    }
    .sub-table th, .sub-table td {
      border: 1px solid #111827;
      padding: 2px 4px;
      font-size: 8.5px;
      text-align: left;
    }
    .sub-table th {
      text-align: center;
      font-weight: bold;
    }
    
    /* Flawless border integration for nested tables */
    .seamless-table tr:first-child th, .seamless-table tr:first-child td { border-top: none; }
    .seamless-table tr:last-child th, .seamless-table tr:last-child td { border-bottom: none; }
    .seamless-table tr th:first-child, .seamless-table tr td:first-child { border-left: none; }
    .seamless-table tr th:last-child, .seamless-table tr td:last-child { border-right: none; }
  </style>
</head>
<body class="py-4 px-2 sm:px-4 flex flex-col items-center">

  <!-- Action Bar -->
  <div class="no-print w-full max-w-[1140px] mb-3 flex items-center justify-between bg-white px-4 py-2.5 rounded border border-gray-300 shadow-sm text-sm">
    <div class="flex items-center space-x-2 text-gray-700 font-medium">
      <span class="w-3 h-3 rounded-full bg-indigo-600 inline-block"></span>
      <span>Monthly Health Promotion Report (A4 Landscape)</span>
    </div>
    <button onclick="window.print()" class="px-4 py-1.5 bg-neutral-800 hover:bg-neutral-900 text-white rounded font-medium shadow-sm transition flex items-center gap-1.5">
      <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24"><path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M17 17h2a2 2 0 002-2v-4a2 2 0 00-2-2H5a2 2 0 00-2 2v4a2 2 0 002 2h2m2 4h6a2 2 0 002-2v-4H7v4a2 2 0 002 2zm8-12V5a2 2 0 00-2-2H9a2 2 0 00-2 2v4h10z" /></svg>
      Print Landscape
    </button>
  </div>

  <!-- ==================== PAGE 1 ==================== -->
  <div class="report-sheet w-full max-w-[1140px] bg-white p-4 shadow-md border border-gray-400 mb-6">
    
    <!-- Header Titles & Metadata -->
    <div class="text-center mb-3">
      <h1 class="text-[13px] font-bold uppercase tracking-wide">MONTHLY HEALTH WORKER REPORTING FORM FOR HEALTH PROMOTION ACTIVITIES</h1>
    </div>

    <div class="text-[10px] font-bold text-black mb-3 px-2 flex flex-col gap-2">
      <div class="flex items-end justify-between w-full">
        <div class="flex items-end w-[40%]">
          <span class="whitespace-nowrap mr-2">NAME OF HEALTH FACILITY:</span>
          <span class="dotted-line flex-grow"></span>
        </div>
        <div class="flex items-end w-[28%]">
          <span class="whitespace-nowrap mr-2">SUB-DISTRICT:</span>
          <span class="dotted-line flex-grow"></span>
        </div>
        <div class="flex items-end w-[28%]">
          <span class="whitespace-nowrap mr-2">DISTRICT:</span>
          <span class="dotted-line flex-grow"></span>
        </div>
      </div>
      <div class="flex items-end justify-between w-full">
        <div class="flex items-end w-[35%]">
          <span class="whitespace-nowrap mr-2">REGION:</span>
          <span class="dotted-line flex-grow"></span>
        </div>
        <div class="flex items-end w-[30%]">
          <span class="whitespace-nowrap mr-2">MONTH:</span>
          <span class="dotted-line flex-grow"></span>
        </div>
        <div class="flex items-end w-[30%]">
          <span class="whitespace-nowrap mr-2">YEAR:</span>
          <span class="dotted-line flex-grow"></span>
        </div>
      </div>
    </div>

    <!-- MAIN TABLE - PAGE 1 -->
    <table class="report-table">
      <colgroup>
        <col style="width: 24%;"> <!-- Category -->
        <col style="width: 4.8%;"> <!-- Advocacy -->
        <col style="width: 4.8%;"> <!-- Education -->
        <col style="width: 4.8%;"> <!-- Pregnant -->
        <col style="width: 4.8%;"> <!-- Nursing -->
        <col style="width: 4.8%;"> <!-- PWD -->
        <col style="width: 4.8%;"> <!-- Opinion -->
        <col style="width: 4.8%;"> <!-- Others -->
        <col style="width: 4.25%;"> <!-- 5-9 M -->
        <col style="width: 4.25%;"> <!-- 5-9 F -->
        <col style="width: 4.25%;"> <!-- 10-19 M -->
        <col style="width: 4.25%;"> <!-- 10-19 F -->
        <col style="width: 4.25%;"> <!-- 20-59 M -->
        <col style="width: 4.25%;"> <!-- 20-59 F -->
        <col style="width: 4.25%;"> <!-- 60+ M -->
        <col style="width: 4.25%;"> <!-- 60+ F -->
      </colgroup>
      <thead>
        <tr>
          <th rowspan="3" class="text-[10px]">Category of Health Topics</th>
          <th colspan="2" class="text-[9px]">Total number of Sessions held</th>
          <th colspan="5" class="text-[9px]">Audience by Category</th>
          <th colspan="8" class="text-[9px]">Audience by Age</th>
        </tr>
        <tr>
          <th rowspan="2" class="font-normal">Advocacy</th>
          <th rowspan="2" class="font-normal">Education</th>
          <th rowspan="2" class="font-normal text-[8px] leading-tight">Pregnant<br>women</th>
          <th rowspan="2" class="font-normal text-[8px] leading-tight">Nursing<br>Mothers</th>
          <th rowspan="2" class="font-normal text-[8px] leading-tight">Persons with<br>Disability</th>
          <th rowspan="2" class="font-normal text-[8px] leading-tight">Opinion<br>Leaders</th>
          <th rowspan="2" class="font-normal text-[8px]">Others</th>
          <th colspan="2" class="text-[8px]">5-9 years</th>
          <th colspan="2" class="text-[8px]">10-19 years</th>
          <th colspan="2" class="text-[8px]">20-59 years</th>
          <th colspan="2" class="text-[8px]">60 years +</th>
        </tr>
        <tr>
          <th class="font-normal text-[8px]">Male</th><th class="font-normal text-[8px]">Female</th>
          <th class="font-normal text-[8px]">Male</th><th class="font-normal text-[8px]">Female</th>
          <th class="font-normal text-[8px]">Male</th><th class="font-normal text-[8px]">Female</th>
          <th class="font-normal text-[8px]">Male</th><th class="font-normal text-[8px]">Female</th>
        </tr>
      </thead>
      <tbody>
        <!-- COMMUNICABLE DISEASES -->
        <tr class="section-header"><td colspan="16">Communicable Diseases</td></tr>
        <tr><td class="text-left-cell">Malaria (CD 01)</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td></tr>
        <tr><td class="text-left-cell">Tuberculosis (CD 02)</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td></tr>
        <tr><td class="text-left-cell">Emerging Infectious Disease (COVID, Monkey Pox, Lassa Fever)</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td></tr>
        <tr><td class="text-left-cell">HIV/AIDS (CD 04)</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td></tr>
        <tr><td class="text-left-cell">Other Communicable Diseases (CD 05)</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td></tr>
        
        <!-- NTDs -->
        <tr class="section-header"><td colspan="16">Neglected Tropical Diseases (NTDs)</td></tr>
        <tr><td class="text-left-cell">Leprosy (NTD 01)</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td></tr>
        <tr><td class="text-left-cell">Buruli Ulcer/Yaws (NTD 02)</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td></tr>
        <tr><td class="text-left-cell">Snakebite (NTD 03)</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td></tr>
        <tr><td class="text-left-cell">Rabies (NTD 04)</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td></tr>
        <tr><td class="text-left-cell">Onchocerciasis/Lymphatic Filariasis (NTD 05)</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td></tr>
        <tr><td class="text-left-cell">Schistosomiasis/Soil Transmitted Helminths (NTD 06)</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td></tr>

        <!-- NCDs -->
        <tr class="section-header"><td colspan="16">Non-Communicable Diseases</td></tr>
        <tr><td class="text-left-cell">Diabetes Mellitus (NCD 01)</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td></tr>
        <tr><td class="text-left-cell">Hypertension (NCD 02)</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td></tr>
        <tr><td class="text-left-cell">Stroke (NCD 03)</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td></tr>
        <tr><td class="text-left-cell">Cancers (NCD 04)</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td></tr>
        <tr><td class="text-left-cell">Other NCDs (NCD 05)</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td></tr>

        <!-- REPRODUCTIVE HEALTH (SAFE MOTHERHOOD) -->
        <tr class="section-header"><td colspan="16">Reproductive Health (Safe Motherhood)</td></tr>
        <tr><td class="text-left-cell">Antenatal (SM 01)</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td></tr>
        <tr><td class="text-left-cell">Skilled Delivery (SM 02)</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td></tr>
        <tr><td class="text-left-cell">Postnatal (SM 03)</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td></tr>
        <tr><td class="text-left-cell">PMTCT (SM 04)</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td></tr>
        <tr><td class="text-left-cell">Anaemia in Pregnancy (SM 05)</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td></tr>
        <tr><td class="text-left-cell">Comprehensive Abortion Care (SM 06)</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td></tr>
        <tr><td class="text-left-cell">Premature Delivery Below 36 Weeks (SM 07)</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td></tr>
        <tr><td class="text-left-cell">Other Reproductive Health Issues (SM 08)</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td></tr>

        <!-- REPRODUCTIVE HEALTH (FAMILY PLANNING) -->
        <tr class="section-header"><td colspan="16">Reproductive Health (Family Planning)</td></tr>
        <tr><td class="text-left-cell">FP Methods (FP 01)</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td></tr>
        <tr><td class="text-left-cell">Teenage Pregnancy (FP 02)</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td></tr>
        <tr><td class="text-left-cell">Adolescent Health (FP 03)</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td></tr>
        <tr><td class="text-left-cell">Other Family Planning Issues (FP 04)</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td></tr>

        <!-- NUTRITION & LIFESTYLE -->
        <tr class="section-header"><td colspan="16">Nutrition & Lifestyle</td></tr>
        <tr><td class="text-left-cell">Breastfeeding Initiation (NT 01)</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td></tr>
        <tr><td class="text-left-cell">Exclusive Breastfeeding (NT 02)</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td></tr>
        <tr><td class="text-left-cell">Complementary Feeding (NT 03)</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td></tr>
        <tr><td class="text-left-cell">Supplementation - IFA, Vitamin A (NT 04)</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td></tr>
        <tr><td class="text-left-cell">Diet & Healthy Eating Habit (NT 05)</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td></tr>
        <tr><td class="text-left-cell">Exercise and Healthy Lifestyle (NT 06)</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td></tr>
        <tr><td class="text-left-cell">Malnutrition (NT 07)</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td></tr>
        <tr><td class="text-left-cell">Other Nutritional Issues (NT 08)</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td></tr>
      </tbody>
    </table>
  </div>

  <!-- ==================== PAGE 2 ==================== -->
  <div class="report-sheet page-break w-full max-w-[1140px] bg-white p-4 shadow-md border border-gray-400">
    
    <!-- MAIN TABLE CONTINUATION - PAGE 2 -->
    <table class="report-table mb-2">
      <colgroup>
        <col style="width: 24%;"> <!-- Category -->
        <col style="width: 4.8%;"> <!-- Advocacy -->
        <col style="width: 4.8%;"> <!-- Education -->
        <col style="width: 4.8%;"> <!-- Pregnant -->
        <col style="width: 4.8%;"> <!-- Nursing -->
        <col style="width: 4.8%;"> <!-- PWD -->
        <col style="width: 4.8%;"> <!-- Opinion -->
        <col style="width: 4.8%;"> <!-- Others -->
        <col style="width: 4.25%;"> <!-- 5-9 M -->
        <col style="width: 4.25%;"> <!-- 5-9 F -->
        <col style="width: 4.25%;"> <!-- 10-19 M -->
        <col style="width: 4.25%;"> <!-- 10-19 F -->
        <col style="width: 4.25%;"> <!-- 20-59 M -->
        <col style="width: 4.25%;"> <!-- 20-59 F -->
        <col style="width: 4.25%;"> <!-- 60+ M -->
        <col style="width: 4.25%;"> <!-- 60+ F -->
      </colgroup>
      <thead>
        <tr>
          <th rowspan="3" class="text-[10px]">Category of Health Topics</th>
          <th colspan="2" class="text-[9px]">Total number of Sessions held</th>
          <th colspan="5" class="text-[9px]">Audience by Category</th>
          <th colspan="8" class="text-[9px]">Audience by Age</th>
        </tr>
        <tr>
          <th rowspan="2" class="font-normal">Advocacy</th>
          <th rowspan="2" class="font-normal">Education</th>
          <th rowspan="2" class="font-normal text-[8px] leading-tight">Pregnant<br>women</th>
          <th rowspan="2" class="font-normal text-[8px] leading-tight">Nursing<br>Mothers</th>
          <th rowspan="2" class="font-normal text-[8px] leading-tight">Persons with<br>Disability</th>
          <th rowspan="2" class="font-normal text-[8px] leading-tight">Opinion<br>Leaders</th>
          <th rowspan="2" class="font-normal text-[8px]">Others</th>
          <th colspan="2" class="text-[8px]">5-9 years</th>
          <th colspan="2" class="text-[8px]">10-19 years</th>
          <th colspan="2" class="text-[8px]">20-59 years</th>
          <th colspan="2" class="text-[8px]">60 years +</th>
        </tr>
        <tr>
          <th class="font-normal text-[8px]">Male</th><th class="font-normal text-[8px]">Female</th>
          <th class="font-normal text-[8px]">Male</th><th class="font-normal text-[8px]">Female</th>
          <th class="font-normal text-[8px]">Male</th><th class="font-normal text-[8px]">Female</th>
          <th class="font-normal text-[8px]">Male</th><th class="font-normal text-[8px]">Female</th>
        </tr>
      </thead>
      <tbody>
        <!-- CHILD HEALTH -->
        <tr class="section-header"><td colspan="16">Child Health</td></tr>
        <tr><td class="text-left-cell">Newborn Care (CH 02)</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td></tr>
        <tr><td class="text-left-cell">CWC (CH 03)</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td></tr>
        <tr><td class="text-left-cell">Child Clothing (CH 04)</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td></tr>
        <tr><td class="text-left-cell">Other Child Health Issues (CH 05)</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td></tr>

        <!-- PERSONAL HYGIENE -->
        <tr class="section-header"><td colspan="16">Personal Hygiene / Environmental Health</td></tr>
        <tr><td class="text-left-cell">Oral Health (PE 01)</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td></tr>
        <tr><td class="text-left-cell">Environmental Health (PE 02)</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td></tr>
        <tr><td class="text-left-cell">Hand Washing (PE 03)</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td></tr>
        <tr><td class="text-left-cell">Body Hygiene (PE 04)</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td></tr>
        <tr><td class="text-left-cell">Heavy Metals Poison Control (PE 05)</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td></tr>
        <tr><td class="text-left-cell">Occupational Health (PE 06)</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td></tr>
        <tr><td class="text-left-cell">Other Personal & Environment Health (PE 07)</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td></tr>

        <!-- MENTAL HEALTH -->
        <tr class="section-header"><td colspan="16">Mental Health</td></tr>
        <tr><td class="text-left-cell">Alcohol Abuse (MH 01)</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td></tr>
        <tr><td class="text-left-cell">Drug Use (MH 02)</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td></tr>
        <tr><td class="text-left-cell">Smoking - Weed/Tobacco Use (MH 03)</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td></tr>
        <tr><td class="text-left-cell">Psycho Conditions (MH 04)</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td></tr>
        <tr><td class="text-left-cell">Other Mental Health Conditions (MH 05)</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td></tr>

        <!-- OTHER HEALTH TOPICS -->
        <tr class="section-header"><td colspan="16">Other Health Topics</td></tr>
        <tr><td class="text-left-cell">Gender Based Violence (OT 01)</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td></tr>
        <tr><td class="text-left-cell">Home Accidents (OT 02)</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td></tr>
        <tr><td class="text-left-cell">ENT (OT 03)</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td></tr>
        <tr><td class="text-left-cell">Eye (OT 04)</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td></tr>
        <tr><td class="text-left-cell">NHIS (OT 05)</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td></tr>
        <tr><td class="text-left-cell">Bites from Animals - Reptiles & Insect (OT 06)</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td></tr>
        <tr><td class="text-left-cell">Other Health Conditions (OT 07)</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td></tr>
      </tbody>
    </table>

    <!-- BOTTOM COMPLEX GRID SECTION -->
    <div class="border-[1px] border-black flex flex-row w-full text-[9px] bg-white">
      
      <!-- Box 1: Communication Channel -->
      <div class="w-[26%] border-r border-black">
        <table class="sub-table seamless-table">
          <thead>
            <tr><th colspan="2" class="border-b border-black font-bold">COMMUNICATION CHANNEL</th></tr>
            <tr><th class="w-[70%] border-b border-black font-semibold text-left pl-1">Types of Channels</th><th class="w-[30%] border-b border-black font-semibold border-r-0">Number</th></tr>
          </thead>
          <tbody>
            <tr><td class="text-left pl-1">Group Meetings</td><td class="cell-data border-r-0">0</td></tr>
            <tr><td class="text-left pl-1">Radio</td><td class="cell-data border-r-0">0</td></tr>
            <tr><td class="text-left pl-1">One-on-One</td><td class="cell-data border-r-0">0</td></tr>
            <tr><td class="text-left pl-1">Drama</td><td class="cell-data border-r-0">0</td></tr>
            <tr><td class="text-left pl-1">Community Information Centre (CIC)</td><td class="cell-data border-r-0">0</td></tr>
            <tr><td class="text-left pl-1">Video Show</td><td class="cell-data border-r-0">0</td></tr>
            <tr><td class="text-left pl-1">Television (TV)</td><td class="cell-data border-r-0">0</td></tr>
            <tr><td class="text-left pl-1">Social media</td><td class="cell-data border-r-0">0</td></tr>
            <tr><td class="text-left pl-1">PA System</td><td class="cell-data border-r-0">0</td></tr>
            <tr><td class="text-left pl-1 border-b-0">Others</td><td class="cell-data border-r-0 border-b-0">0</td></tr>
          </tbody>
        </table>
      </div>

      <!-- Box 2: Middle (Venues & Community Engagement) -->
      <div class="w-[44%] border-r border-black flex flex-col">
        <!-- Top Half: Venues -->
        <div class="flex-1 flex flex-row border-b border-black">
          <table class="sub-table seamless-table">
            <thead>
              <tr><th colspan="4" class="border-b border-black font-bold border-r-0">VENUE</th></tr>
              <tr>
                <th class="w-[30%] font-semibold border-b border-black text-left pl-1">Community Level</th><th class="w-[20%] font-semibold border-b border-black">Number</th>
                <th class="w-[30%] font-semibold border-b border-black text-left pl-1">Health Facility Level</th><th class="w-[20%] font-semibold border-b border-black border-r-0">Number</th>
              </tr>
            </thead>
            <tbody>
              <tr><td class="text-left pl-1">School</td><td class="cell-data">0</td><td class="text-left pl-1">Static - CWC</td><td class="cell-data border-r-0">0</td></tr>
              <tr><td class="text-left pl-1">Community Centre</td><td class="cell-data">0</td><td class="text-left pl-1">OPD</td><td class="cell-data border-r-0">0</td></tr>
              <tr><td class="text-left pl-1">Outreach CWC</td><td class="cell-data">0</td><td class="text-left pl-1">RCH (ANC/FP/PNC)</td><td class="cell-data border-r-0">0</td></tr>
              <tr><td class="text-left pl-1">Church</td><td class="cell-data">0</td><td class="text-left pl-1">Others</td><td class="cell-data border-r-0">0</td></tr>
              <tr><td class="text-left pl-1">Mosque</td><td class="cell-data">0</td><td colspan="2" class="cell-dark-na border-r-0"></td></tr>
              <tr><td class="text-left pl-1">Home</td><td class="cell-data">0</td><td colspan="2" class="cell-dark-na border-r-0"></td></tr>
              <tr><td class="text-left pl-1">Market</td><td class="cell-data">0</td><td colspan="2" class="cell-dark-na border-r-0"></td></tr>
              <tr><td class="text-left pl-1 border-b-0">Others</td><td class="cell-data border-b-0">0</td><td colspan="2" class="cell-dark-na border-r-0 border-b-0"></td></tr>
            </tbody>
          </table>
        </div>
        <!-- Bottom Half: Community Engagement -->
        <div>
          <table class="sub-table seamless-table">
            <thead>
              <tr><th colspan="5" class="border-b border-black font-bold border-r-0">COMMUNITY ENGAGEMENT</th></tr>
              <tr>
                <th rowspan="2" class="w-[40%] font-semibold border-b border-black text-left pl-1">Key activity</th>
                <th colspan="2" class="w-[30%] font-semibold border-b border-black">Number of Sessions</th>
                <th colspan="2" class="w-[30%] font-semibold border-b border-black border-r-0">Number of Participants</th>
              </tr>
              <tr>
                <th class="font-normal text-[8px] border-b border-black">Planned</th><th class="font-normal text-[8px] border-b border-black">Conducted</th>
                <th class="font-normal text-[8px] border-b border-black">Male</th><th class="font-normal text-[8px] border-b border-black border-r-0">Female</th>
              </tr>
            </thead>
            <tbody>
              <tr><td class="text-left pl-1">Community Durbar</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data border-r-0">0</td></tr>
              <tr><td class="text-left pl-1">Health Committee Meeting</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data border-r-0">0</td></tr>
              <tr><td class="text-left pl-1">Household Visit</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data">0</td><td class="cell-data border-r-0">0</td></tr>
              <tr><td class="text-left pl-1 border-b-0">Professional / Social Group Meeting</td><td class="cell-data border-b-0">0</td><td class="cell-data border-b-0">0</td><td class="cell-data border-b-0">0</td><td class="cell-data border-r-0 border-b-0">0</td></tr>
            </tbody>
          </table>
        </div>
      </div>

      <!-- Box 3: Right (SBCC, Wellness Clinic, Screening) -->
      <div class="w-[30%] flex flex-col">
        <!-- Top Half: SBCC & Collab & Sessions -->
        <div class="flex-1 flex flex-row border-b border-black">
          <table class="sub-table seamless-table">
            <thead>
              <tr>
                <th colspan="2" class="w-[45%] font-semibold border-b border-black border-r border-black">Type of SBCC Material Used</th>
                <th rowspan="2" class="w-[25%] font-semibold border-b border-black border-r border-black">Number of Collaborative Activities</th>
                <th colspan="2" class="w-[30%] font-semibold border-b border-black border-r-0">Type of Sessions Held</th>
              </tr>
              <tr>
                <th class="font-normal text-[8px] border-b border-black border-r border-black">Type</th>
                <th class="font-normal text-[8px] border-b border-black border-r border-black">Number</th>
                <th class="font-normal text-[8px] border-b border-black border-r border-black">Type</th>
                <th class="font-normal text-[8px] border-b border-black border-r-0">Number</th>
              </tr>
            </thead>
            <tbody>
              <tr>
                <td class="text-left pl-1 border-r border-black">Prints</td>
                <td class="cell-data border-r border-black">0</td>
                <td rowspan="5" class="cell-data border-r border-black align-middle border-b-0 font-bold">0</td>
                <td class="text-left pl-1 border-r border-black">Advocacy</td>
                <td class="cell-data border-r-0">0</td>
              </tr>
              <tr>
                <td class="text-left pl-1 border-r border-black">Audio</td>
                <td class="cell-data border-r border-black">0</td>
                <td class="text-left pl-1 border-r border-black">Education</td>
                <td class="cell-data border-r-0">0</td>
              </tr>
              <tr>
                <td class="text-left pl-1 border-r border-black">Audio-visual</td>
                <td class="cell-data border-r border-black">0</td>
                <td colspan="2" class="cell-dark-na border-r-0"></td>
              </tr>
              <tr>
                <td class="text-left pl-1 border-r border-black">Modules</td>
                <td class="cell-data border-r border-black">0</td>
                <td colspan="2" class="cell-dark-na border-r-0"></td>
              </tr>
              <tr>
                <td class="text-left pl-1 border-r border-black border-b-0">Others</td>
                <td class="cell-data border-r border-black border-b-0">0</td>
                <td colspan="2" class="cell-dark-na border-r-0 border-b-0"></td>
              </tr>
            </tbody>
          </table>
        </div>
        <!-- Bottom Half: Wellness Clinic & Health Screening -->
        <div>
          <table class="sub-table seamless-table">
            <thead>
              <tr>
                <th colspan="4" class="w-[55%] border-r border-black border-b border-black font-bold">WELLNESS CLINIC</th>
                <th colspan="3" class="w-[45%] border-b border-black border-r-0 font-bold">COMMUNITY HEALTH SCREENING</th>
              </tr>
              <tr>
                <th colspan="2" class="font-semibold text-[8px] border-r border-black border-b border-black">New Attendance</th>
                <th colspan="2" class="font-semibold text-[8px] border-r border-black border-b border-black">Total Attendance</th>
                <th rowspan="2" class="font-semibold text-[8px] leading-tight border-r border-black border-b border-black">Number of<br>Sessions</th>
                <th colspan="2" class="font-semibold text-[8px] leading-tight border-b border-black border-r-0">Participants</th>
              </tr>
              <tr>
                <th class="font-normal text-[8px] border-r border-black border-b border-black">Male</th>
                <th class="font-normal text-[8px] border-r border-black border-b border-black">Female</th>
                <th class="font-normal text-[8px] border-r border-black border-b border-black">Male</th>
                <th class="font-normal text-[8px] border-r border-black border-b border-black">Female</th>
                <th class="font-normal text-[8px] border-r border-black border-b border-black">Male</th>
                <th class="font-normal text-[8px] border-b border-black border-r-0">Female</th>
              </tr>
            </thead>
            <tbody>
              <tr>
                <td class="cell-data border-r border-black border-b-0 h-[40px] align-middle">0</td>
                <td class="cell-data border-r border-black border-b-0 align-middle">0</td>
                <td class="cell-data border-r border-black border-b-0 align-middle">0</td>
                <td class="cell-data border-r border-black border-b-0 align-middle">0</td>
                <td class="cell-data border-r border-black border-b-0 align-middle">0</td>
                <td class="cell-data border-r border-black border-b-0 align-middle">0</td>
                <td class="cell-data border-r-0 border-b-0 align-middle">0</td>
              </tr>
            </tbody>
          </table>
        </div>
      </div>

    </div> <!-- End Bottom Complex Grid -->

    <!-- Endorsement Footer -->
    <div class="mt-4 pt-2 text-[10px] font-bold text-black flex items-end justify-between w-full">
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
  </div> <!-- End Page 2 -->

</body>
</html>""";
}
