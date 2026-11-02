// Generated from Standard_reports/monthly_midwives_returns_form_a.html
abstract final class FormATemplate {
  static const String html = r"""<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>MONTHLY MIDWIVES RETURNS (FORM A) - A3</title>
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
      .report-sheet {
        box-shadow: none !important;
        border: none !important;
        margin: 0 auto !important;
        padding: 8mm 10mm !important;
        width: 297mm !important;
        min-height: 420mm !important;
        max-width: 100% !important;
      }
      @page {
        size: A3 portrait;
        margin: 8mm 8mm;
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
      border: 1.25px solid #111827;
      padding: 4px 3px;
      font-size: 10.5px;
      line-height: 1.2;
      text-align: center;
      vertical-align: middle;
      color: #000000;
      word-wrap: break-word;
      overflow-wrap: break-word;
    }

    th {
      font-weight: 700;
      background-color: #f1f3f5;
    }

    .section-title {
      background-color: #d1d5db;
      font-weight: 800;
      text-transform: uppercase;
      font-size: 11.5px;
      letter-spacing: 0.06em;
      padding: 4px 0;
      border: 1.25px solid #111827;
    }

    .solid-line {
      border-bottom: 1.5px dotted #111827;
      display: inline-block;
      height: 18px;
      vertical-align: bottom;
    }

    .cell-data {
      height: 26px;
      font-size: 12px;
      font-weight: 600;
    }

    .text-left-custom {
      text-align: left !important;
      padding-left: 6px !important;
    }

    .shaded-na {
      background-color: #4b5563;
    }

    .light-na {
      background-color: #f3f4f6;
    }
  </style>
</head>
<body class="py-6 px-2 flex flex-col items-center">

  <!-- Action Bar -->
  <div class="no-print w-full max-w-[1180px] mb-3 flex items-center justify-between bg-white px-4 py-2.5 rounded-lg border border-gray-300 shadow-sm text-sm">
    <div class="flex items-center space-x-2 text-gray-800 font-medium">
      <span class="w-3 h-3 rounded-full bg-emerald-600 inline-block"></span>
      <span class="font-bold">GHS Monthly Midwives Returns - Form A (High Clarity A3 Portrait)</span>
    </div>
    <div class="flex items-center gap-3">
      <span class="text-xs text-gray-500 bg-gray-100 px-2 py-1 rounded">Page Size: A3 Portrait (297 × 420 mm)</span>
      <button onclick="window.print()" class="px-4 py-1.5 bg-neutral-900 hover:bg-black text-white rounded-md font-semibold shadow-sm transition flex items-center gap-2">
        <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24"><path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M17 17h2a2 2 0 002-2v-4a2 2 0 00-2-2H5a2 2 0 00-2 2v4a2 2 0 002 2h2m2 4h6a2 2 0 002-2v-4H7v4a2 2 0 002 2zm8-12V5a2 2 0 00-2-2H9a2 2 0 00-2 2v4h10z" /></svg>
        Print / Save A3 PDF
      </button>
    </div>
  </div>

  <!-- Main Document Container -->
  <div class="report-sheet w-full max-w-[1180px] bg-white p-7 shadow-xl border border-gray-400">
    
    <!-- Title -->
    <div class="text-center mb-2">
      <h1 class="text-[20px] font-extrabold uppercase tracking-widest text-black">MONTHLY MIDWIVES RETURNS</h1>
    </div>

    <!-- Metadata Header Fields -->
    <div class="text-[12px] font-bold text-black mb-2 flex items-end justify-between flex-wrap gap-y-1">
      <div class="flex items-end w-[26%]">
        <span class="whitespace-nowrap mr-1">Facility Name:</span>
        <span class="solid-line flex-grow"></span>
      </div>
      <div class="flex items-end w-[18%]">
        <span class="whitespace-nowrap mr-1">Sub-District:</span>
        <span class="solid-line flex-grow"></span>
      </div>
      <div class="flex items-end w-[18%]">
        <span class="whitespace-nowrap mr-1">District:</span>
        <span class="solid-line flex-grow"></span>
      </div>
      <div class="flex items-end w-[18%]">
        <span class="whitespace-nowrap mr-1">Region:</span>
        <span class="solid-line flex-grow"></span>
      </div>
      <div class="flex items-end w-[10%]">
        <span class="whitespace-nowrap mr-1">Month:</span>
        <span class="solid-line flex-grow"></span>
      </div>
      <div class="flex items-end w-[7%]">
        <span class="whitespace-nowrap mr-1">Year:</span>
        <span class="solid-line flex-grow"></span>
      </div>
    </div>

    <!-- Service Capability Indicator Row -->
    <div class="border-[1.25px] border-black px-3 py-1.5 text-[10.5px] flex justify-between items-center bg-gray-50 mb-2 font-medium">
      <div>
        <span class="font-bold">EmONC Service:</span>
        <span class="ml-1">None</span> / <span>Basic</span> / <span>Comprehensive</span>
      </div>
      <div>
        <span class="font-bold">Blood Transfusion:</span>
        <span class="ml-1">Yes</span> / <span>No</span>
      </div>
      <div>
        <span class="font-bold">PMTCT:</span>
        <span class="ml-1">Yes</span> / <span>No</span>
      </div>
      <div>
        <span class="font-bold">EID Services:</span>
        <span class="ml-1">Yes</span> / <span>No</span>
      </div>
      <div>
        <span class="font-bold">Conduct Delivery:</span>
        <span class="ml-1">Yes</span> / <span>No</span>
      </div>
      <div>
        <span class="font-bold">Baby Friendly Services:</span>
        <span class="ml-1">Yes</span> / <span>No</span>
      </div>
    </div>

    <!-- ==================== ANTENATAL SECTION ==================== -->
    <div class="section-title text-center">ANTENATAL</div>
    <table class="mb-2 border-t-0">
      <thead>
        <tr>
          <!-- Widened and balanced columns with explicit break tags so text displays without crowding -->
          <th rowspan="2" class="w-[6.2%] leading-tight text-[10px] py-1 font-bold">#<br>Registrants</th>
          <th rowspan="2" class="w-[6.2%] leading-tight text-[10px] py-1 font-bold">#<br>Attendances</th>
          <th rowspan="2" class="w-[5.2%] leading-tight text-[10px] py-1 font-bold">Making<br>4th visit</th>
          <th rowspan="2" class="w-[5.2%] leading-tight text-[10px] py-1 font-bold">Making<br>8th visit</th>
          <th rowspan="2" class="w-[4%] font-bold">TD2+</th>
          <th rowspan="2" class="w-[6.4%] leading-tight text-[10px] py-1 font-bold">Mothers below<br>150 cm / 5 ft</th>
          <th rowspan="2" class="w-[7.2%] leading-tight text-[10px] py-1 font-bold"># Pregnant women<br>seen at 36 weeks</th>
          <th colspan="6" class="font-bold">IPT</th>
          <th colspan="2" class="font-bold">IFA SUPPLEMENTATION</th>
          <th colspan="3" class="font-bold">Duration of pregnancy at registration</th>
        </tr>
        <tr>
          <th class="w-[3.8%] font-semibold text-[10px]">IPT1</th>
          <th class="w-[3.8%] font-semibold text-[10px]">IPT2</th>
          <th class="w-[3.8%] font-semibold text-[10px]">IPT3</th>
          <th class="w-[3.8%] font-semibold text-[10px]">IPT4</th>
          <th class="w-[3.8%] font-semibold text-[10px]">IPT5</th>
          <th class="w-[5.8%] font-semibold text-[9.5px] leading-tight">with reaction</th>
          <th class="w-[4.8%] font-semibold text-[10px]">IFA 3</th>
          <th class="w-[4.8%] font-semibold text-[10px]">IFA 6</th>
          <th class="w-[5%] font-semibold text-[9.5px] leading-tight">1st trimester</th>
          <th class="w-[5%] font-semibold text-[9.5px] leading-tight">2nd trimester</th>
          <th class="w-[5.4%] font-semibold text-[9.5px] leading-tight">3rd trimester</th>
        </tr>
      </thead>
      <tbody>
        <tr>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
        </tr>
      </tbody>
    </table>

    <!-- Age, Parity, Syphilis, TB, ITN -->
    <table class="mb-2">
      <thead>
        <tr>
          <th colspan="6">Age of mother at registration</th>
          <th colspan="4">Parity</th>
          <th colspan="3">Syphilis screening</th>
          <th colspan="3">TB Screening</th>
          <th rowspan="2" class="w-[7%] leading-tight text-[10px] font-bold"># ITN<br>Distributed</th>
        </tr>
        <tr>
          <th class="w-[5.5%] font-semibold">10-14</th>
          <th class="w-[5.5%] font-semibold">15-19</th>
          <th class="w-[5.5%] font-semibold">20-24</th>
          <th class="w-[5.5%] font-semibold">25-29</th>
          <th class="w-[5.5%] font-semibold">30-34</th>
          <th class="w-[5.5%] font-semibold">&ge; 35</th>
          <th class="w-[4.5%] font-semibold">0</th>
          <th class="w-[4.5%] font-semibold">1-2</th>
          <th class="w-[4.5%] font-semibold">3-4</th>
          <th class="w-[4.5%] font-semibold">5+</th>
          <th class="w-[5.5%] font-semibold"># Tested</th>
          <th class="w-[5.5%] font-semibold"># Positive</th>
          <th class="w-[5.5%] font-semibold"># Treated</th>
          <th class="w-[5.5%] font-semibold"># Screen</th>
          <th class="w-[5.5%] font-semibold"># Positive</th>
          <th class="w-[5.5%] font-semibold"># Treated</th>
        </tr>
      </thead>
      <tbody>
        <tr>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td class="cell-data"></td><td class="cell-data"></td>
        </tr>
      </tbody>
    </table>

    <!-- Anaemia & PMTCT -->
    <table class="mb-2">
      <thead>
        <tr>
          <th colspan="8">Anaemia at Registration and 36 weeks</th>
          <th colspan="9">PMTCT</th>
        </tr>
        <tr>
          <th class="w-[6%] font-semibold text-[9.5px] leading-tight">Hb Checked at registration</th>
          <th class="w-[6%] font-semibold text-[9.5px] leading-tight">&lt; 11 gm/dl at registration</th>
          <th class="w-[6%] font-semibold text-[9.5px] leading-tight">&lt; 7 gm/dl at registration</th>
          <th class="w-[6%] font-semibold text-[9.5px] leading-tight">Hb Checked at 36 weeks</th>
          <th class="w-[6%] font-semibold text-[9.5px] leading-tight">&lt; 11 gm/dl at 36 weeks</th>
          <th class="w-[6%] font-semibold text-[9.5px] leading-tight">&lt; 7 gm/dl at 36 weeks</th>
          <th class="w-[6%] font-semibold text-[9.5px] leading-tight">Primigravidae Hb checked at 36 weeks</th>
          <th class="w-[6%] font-semibold text-[9.5px] leading-tight">Primigravidae with Hb &lt; 7 gm/dl at 36 wks</th>
          <th class="w-[5.5%] font-semibold text-[9.5px] leading-tight"># Mothers Counseled at Reg.</th>
          <th class="w-[5.5%] font-semibold text-[9.5px] leading-tight"># Mothers Tested at Reg.</th>
          <th class="w-[5.5%] font-semibold text-[9.5px] leading-tight"># Mothers Positive at Reg.</th>
          <th class="w-[5%] font-semibold text-[9.5px] leading-tight"># Mothers on ARV</th>
          <th class="w-[5.5%] font-semibold text-[9.5px] leading-tight"># Mothers Retested at 34 wks</th>
          <th class="w-[5.5%] font-semibold text-[9.5px] leading-tight"># Positive Mothers at 34 wks</th>
          <th class="w-[5%] font-semibold text-[9.5px] leading-tight"># Babies on ARV</th>
          <th class="w-[5%] font-semibold text-[9.5px] leading-tight"># Babies EID at 6 wks</th>
          <th class="w-[5%] font-semibold text-[9.5px] leading-tight"># Positive at 6 wks</th>
        </tr>
      </thead>
      <tbody>
        <tr>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td class="cell-data"></td><td class="cell-data"></td>
        </tr>
      </tbody>
    </table>

    <!-- ==================== DELIVERIES SECTION ==================== -->
    <div class="section-title text-center">DELIVERIES</div>
    <table class="mb-2 border-t-0">
      <thead>
        <tr>
          <th colspan="6">Age group of mother at delivery</th>
          <th colspan="5">Essential Newborn Care</th>
          <th colspan="4">Birth weight</th>
          <th colspan="3">Primigravidae outcomes</th>
        </tr>
        <tr>
          <th class="w-[5%] font-semibold">10-14</th>
          <th class="w-[5%] font-semibold">15-19</th>
          <th class="w-[5%] font-semibold">20-24</th>
          <th class="w-[5%] font-semibold">25-29</th>
          <th class="w-[5%] font-semibold">30-34</th>
          <th class="w-[5%] font-semibold">&ge; 35</th>
          <th class="w-[6%] font-semibold text-[9.5px] leading-tight">Breastfeeding within first 30 minutes</th>
          <th class="w-[6.5%] font-semibold text-[9.5px] leading-tight"># babies receiving Chloramphenicol / Tetracycline Eye drops</th>
          <th class="w-[6%] font-semibold text-[9.5px] leading-tight"># Babies receiving cord care with Chlorhexidine</th>
          <th class="w-[6%] font-semibold text-[9.5px] leading-tight"># Babies receiving cord care with Methylated Spirit</th>
          <th class="w-[6%] font-semibold text-[9.5px] leading-tight">Exclusive breastfeeding at discharge</th>
          <th class="w-[5%] font-semibold text-[9.5px] leading-tight">Below 2.5 kg Primipara</th>
          <th class="w-[5%] font-semibold text-[9.5px] leading-tight">Below 2.5 kg Multipara</th>
          <th class="w-[5%] font-semibold text-[9.5px] leading-tight">Below 2.5 kg Total</th>
          <th class="w-[5.5%] font-semibold text-[9.5px] leading-tight">2.5 kg and above</th>
          <th class="w-[5%] font-semibold text-[9.5px] leading-tight">Live Births Male</th>
          <th class="w-[5%] font-semibold text-[9.5px] leading-tight">Live Births Female</th>
          <th class="w-[5%] font-semibold text-[9.5px] leading-tight">Still births</th>
        </tr>
      </thead>
      <tbody>
        <tr>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
        </tr>
      </tbody>
    </table>

    <!-- Outcome of delivery, Morbidities, Total Births -->
    <table class="mb-2">
      <thead>
        <tr>
          <th rowspan="2" class="w-[8%]">Outcome of delivery</th>
          <th rowspan="2" class="w-[5%]">Mothers</th>
          <th rowspan="2" class="w-[5%]">Children</th>
          <th rowspan="2" class="w-[7%] text-[9.5px] leading-tight"># Eligible Women Receiving Corticosteroids at 28-34 weeks</th>
          <th colspan="3">Vesico-vaginal fistula</th>
          <th rowspan="2" class="w-[6%] text-[10px]">Drop foot cases</th>
          <th rowspan="2" class="w-[6%] text-[10px]">Puerperal psychosis</th>
          <th rowspan="2" class="w-[6.5%] text-[10px] leading-tight">Endometritis (Infection)</th>
          <th rowspan="2" class="w-[5.5%] text-[10px]">Mastitis</th>
          <th colspan="2">Live</th>
          <th colspan="3">Total births</th>
        </tr>
        <tr>
          <th class="w-[4.5%] font-semibold">Seen</th>
          <th class="w-[4.5%] font-semibold">Repaired</th>
          <th class="w-[4.5%] font-semibold">Referred</th>
          <th class="w-[5%] font-semibold">Male</th>
          <th class="w-[5%] font-semibold">Female</th>
          <th class="w-[5%] font-semibold">Macerated</th>
          <th class="w-[5%] font-semibold">Fresh</th>
          <th class="w-[5%] font-semibold">Total</th>
        </tr>
      </thead>
      <tbody>
        <tr>
          <td class="text-left-custom font-semibold">Single</td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
        </tr>
        <tr>
          <td class="text-left-custom font-semibold">Twin</td>
          <td class="cell-data"></td><td class="cell-data"></td>
          <td colspan="13" rowspan="3" class="light-na"></td>
        </tr>
        <tr>
          <td class="text-left-custom font-semibold">Triplet</td>
          <td class="cell-data"></td><td class="cell-data"></td>
        </tr>
        <tr>
          <td class="text-left-custom font-semibold">Others</td>
          <td class="cell-data"></td><td class="cell-data"></td>
        </tr>
        <tr class="font-bold bg-gray-50">
          <td class="text-left-custom font-bold">Total</td>
          <td class="cell-data font-bold"></td><td class="cell-data font-bold"></td>
          <td colspan="13"></td>
        </tr>
      </tbody>
    </table>

    <!-- Maternal & Neonatal Mortality / Baby Weight -->
    <table class="mb-2">
      <thead>
        <tr>
          <th colspan="6">Age group of maternal deaths</th>
          <th rowspan="2" class="w-[7%] text-[10px] leading-tight">Total Maternal deaths</th>
          <th rowspan="2" class="w-[7%] text-[10px] leading-tight">Maternal deaths audited</th>
          <th rowspan="2" class="w-[8%] text-[9.5px] leading-tight">Early Neonatal deaths (birth to 7 days)</th>
          <th rowspan="2" class="w-[8%] text-[9.5px] leading-tight">Late Neonatal deaths (8 to 28 days)</th>
          <th rowspan="2" class="w-[8%] text-[9.5px] leading-tight">Total Neonatal deaths (&lt;1 month)</th>
          <th rowspan="2" class="w-[8%] text-[9.5px] leading-tight">Post neonatal deaths (1-11 months)</th>
          <th colspan="2">Baby's weight (6-10 days)</th>
        </tr>
        <tr>
          <th class="w-[5%] font-semibold">10-14</th>
          <th class="w-[5%] font-semibold">15-19</th>
          <th class="w-[5%] font-semibold">20-24</th>
          <th class="w-[5%] font-semibold">25-29</th>
          <th class="w-[5%] font-semibold">30-34</th>
          <th class="w-[5%] font-semibold">&ge; 35</th>
          <th class="w-[6%] font-semibold">&lt; 2.5 kg</th>
          <th class="w-[6%] font-semibold">&ge; 2.5 kg</th>
        </tr>
      </thead>
      <tbody>
        <tr>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
        </tr>
      </tbody>
    </table>

    <!-- Type of delivery & Postnatal Grid -->
    <div class="flex gap-2 mb-2 items-start">
      <table class="w-[18%]">
        <thead>
          <tr>
            <th colspan="2">Type of delivery</th>
          </tr>
        </thead>
        <tbody>
          <tr><td class="text-left-custom font-semibold">Normal</td><td class="cell-data"></td></tr>
          <tr><td class="text-left-custom font-semibold">C/section</td><td class="cell-data"></td></tr>
          <tr><td class="text-left-custom font-semibold">Vacuum</td><td class="cell-data"></td></tr>
          <tr><td class="text-left-custom font-semibold">Forceps</td><td class="cell-data"></td></tr>
          <tr class="font-bold bg-gray-50"><td class="text-left-custom">Total</td><td class="cell-data font-bold"></td></tr>
        </tbody>
      </table>

      <div class="w-[82%]">
        <div class="section-title text-center">POSTNATAL</div>
        <table class="border-t-0">
          <thead>
            <tr>
              <th colspan="3">Registrants</th>
              <th colspan="6">Age group of postnatal registrants</th>
              <th rowspan="2" class="w-[10%] text-[9.5px] leading-tight">Post Partum FP Acceptors</th>
              <th rowspan="2" class="w-[12%] text-[9.5px] leading-tight">Mother / Infant Pairs Exclusively Breastfeeding at Discharge</th>
              <th rowspan="2" class="w-[10%] text-[9.5px] leading-tight">IFA SUPPLEMENTATION No. with IFA given</th>
            </tr>
            <tr>
              <th class="w-[9%] font-semibold text-[9.5px] leading-tight">1st PNC on day 1 or 2</th>
              <th class="w-[9%] font-semibold text-[9.5px] leading-tight">1st PNC on day 3-7</th>
              <th class="w-[9%] font-semibold text-[9.5px] leading-tight">1st PNC day 8 &amp; above</th>
              <th class="w-[5.5%] font-semibold">10-14</th>
              <th class="w-[5.5%] font-semibold">15-19</th>
              <th class="w-[5.5%] font-semibold">20-24</th>
              <th class="w-[5.5%] font-semibold">25-29</th>
              <th class="w-[5.5%] font-semibold">30-34</th>
              <th class="w-[5.5%] font-semibold">&ge; 35</th>
            </tr>
          </thead>
          <tbody>
            <tr>
              <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
              <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
              <td class="cell-data"></td><td class="cell-data"></td>
            </tr>
          </tbody>
        </table>
      </div>
    </div>

    <!-- Site of Delivery & Male Involvement -->
    <table class="mb-2">
      <thead>
        <tr>
          <th colspan="8">Site of Delivery</th>
          <th colspan="5">Male involvement</th>
        </tr>
        <tr>
          <th class="w-[8%] font-semibold text-[9.5px] leading-tight">TBA (Trained / Untrained)</th>
          <th class="w-[8%] font-semibold text-[9.5px] leading-tight">Government HC &amp; HP</th>
          <th class="w-[8%] font-semibold text-[9.5px] leading-tight">Teaching Hospital</th>
          <th class="w-[9%] font-semibold text-[9.5px] leading-tight">Government Hospital (Region / District)</th>
          <th class="w-[7%] font-semibold text-[9.5px] leading-tight">Private Hospital</th>
          <th class="w-[7%] font-semibold text-[9.5px] leading-tight">Private Midwife</th>
          <th class="w-[6%] font-semibold text-[9.5px] leading-tight">CHAG</th>
          <th class="w-[9%] font-semibold text-[9.5px] leading-tight">Quasi Govt Institution / Mines</th>
          <th class="w-[6.5%] font-semibold">ANC</th>
          <th class="w-[6.5%] font-semibold">Delivery</th>
          <th class="w-[6.5%] font-semibold">PNC</th>
          <th class="w-[6.5%] font-semibold">FP</th>
          <th class="w-[6%] font-semibold">CWC</th>
        </tr>
      </thead>
      <tbody>
        <tr>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
          <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
        </tr>
      </tbody>
    </table>

    <!-- Birth Abnormalities, Newborn Complications, Referrals, and Abortions -->
    <div class="flex gap-2 mb-2 items-start">
      <table class="w-[22%]">
        <thead>
          <tr><th class="text-left-custom">Birth Abnormalities</th><th class="w-[32%]">Number</th></tr>
        </thead>
        <tbody>
          <tr><td class="text-left-custom">Hare lip / Cleft palate</td><td class="cell-data"></td></tr>
          <tr><td class="text-left-custom">Anencephaly</td><td class="cell-data"></td></tr>
          <tr><td class="text-left-custom">Talipes</td><td class="cell-data"></td></tr>
          <tr><td class="text-left-custom">Hydrocephalus</td><td class="cell-data"></td></tr>
          <tr><td class="text-left-custom">Undescended Testes</td><td class="cell-data"></td></tr>
          <tr><td class="text-left-custom">Spina Bifida</td><td class="cell-data"></td></tr>
          <tr><td class="text-left-custom">Exomphalus</td><td class="cell-data"></td></tr>
          <tr><td class="text-left-custom">Downs syndrome</td><td class="cell-data"></td></tr>
          <tr><td class="text-left-custom">Imperforate Anus</td><td class="cell-data"></td></tr>
          <tr><td class="text-left-custom">Others</td><td class="cell-data"></td></tr>
        </tbody>
      </table>

      <div class="w-[78%] flex flex-col gap-2">
        <div class="flex gap-2">
          <!-- Newborn Complications -->
          <table class="w-[36%]">
            <thead>
              <tr><th class="text-left-custom">Newborn Complication</th><th class="w-[28%]">Number</th></tr>
            </thead>
            <tbody>
              <tr><td class="text-left-custom">Asphyxia</td><td class="cell-data"></td></tr>
              <tr><td class="text-left-custom">Jaundice</td><td class="cell-data"></td></tr>
              <tr><td class="text-left-custom">Sepsis of Cord</td><td class="cell-data"></td></tr>
              <tr><td class="text-left-custom">Ophthalmia Neonatorum</td><td class="cell-data"></td></tr>
              <tr><td class="text-left-custom">Others</td><td class="cell-data"></td></tr>
            </tbody>
          </table>

          <!-- Referrals -->
          <table class="w-[64%]">
            <thead>
              <tr>
                <th colspan="6">Referrals</th>
                <th colspan="6">Age group for referrals</th>
              </tr>
              <tr>
                <th colspan="2">Antenatal</th>
                <th colspan="2">Labour</th>
                <th colspan="2">Postnatal</th>
                <th rowspan="2" class="w-[7%]">10-14</th>
                <th rowspan="2" class="w-[7%]">15-19</th>
                <th rowspan="2" class="w-[7%]">20-24</th>
                <th rowspan="2" class="w-[7%]">25-29</th>
                <th rowspan="2" class="w-[7%]">30-34</th>
                <th rowspan="2" class="w-[7%]">&ge; 35</th>
              </tr>
              <tr>
                <th class="w-[8%]">In</th><th class="w-[8%]">Out</th>
                <th class="w-[8%]">In</th><th class="w-[8%]">Out</th>
                <th class="w-[8%]">In</th><th class="w-[8%]">Out</th>
              </tr>
            </thead>
            <tbody>
              <tr>
                <td class="cell-data"></td><td class="cell-data"></td>
                <td class="cell-data"></td><td class="cell-data"></td>
                <td class="cell-data"></td><td class="cell-data"></td>
                <td class="cell-data"></td><td class="cell-data"></td>
                <td class="cell-data"></td><td class="cell-data"></td>
                <td class="cell-data"></td><td class="cell-data"></td>
              </tr>
            </tbody>
          </table>
        </div>

        <!-- ==================== ABORTIONS SECTION ==================== -->
        <div>
          <div class="section-title text-center">ABORTIONS</div>
          <table class="border-t-0">
            <thead>
              <tr>
                <th colspan="3">Type</th>
                <th colspan="3">Method</th>
                <th rowspan="2" class="w-[9%] text-[9.5px] leading-tight">Deaths from post-abortion complications</th>
                <th colspan="3">Post abortion complications recorded</th>
                <th colspan="2">PAC - FP</th>
              </tr>
              <tr>
                <th class="w-[7%] font-semibold">Elective</th>
                <th class="w-[8%] font-semibold">Spontaneous</th>
                <th class="w-[7%] font-semibold">Induced</th>
                <th class="w-[12%] font-semibold text-[9.5px] leading-tight">Electric / Manual Vacuum Aspiration</th>
                <th class="w-[6%] font-semibold">D&amp;C</th>
                <th class="w-[7%] font-semibold">Medical</th>
                <th class="w-[9%] font-semibold">Haemorrhage</th>
                <th class="w-[7%] font-semibold">Sepsis</th>
                <th class="w-[7%] font-semibold">Perforations</th>
                <th class="w-[7%] font-semibold">Counselled</th>
                <th class="w-[7%] font-semibold">Acceptors</th>
              </tr>
            </thead>
            <tbody>
              <tr>
                <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
                <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
                <td class="cell-data"></td><td class="cell-data"></td>
              </tr>
            </tbody>
          </table>

          <table class="mt-1">
            <thead>
              <tr>
                <th colspan="6">Age group of mothers performing abortions (Years)</th>
              </tr>
              <tr>
                <th class="w-[16.66%] font-semibold">10-14</th>
                <th class="w-[16.66%] font-semibold">15-19</th>
                <th class="w-[16.66%] font-semibold">20-24</th>
                <th class="w-[16.66%] font-semibold">25-29</th>
                <th class="w-[16.66%] font-semibold">30-34</th>
                <th class="w-[16.66%] font-semibold">&ge; 35</th>
              </tr>
            </thead>
            <tbody>
              <tr>
                <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
              </tr>
            </tbody>
          </table>
        </div>
      </div>
    </div>

    <!-- Footer Sign-off Block -->
    <div class="mt-3 text-[11px] text-black">
      <div class="flex items-end justify-between w-full">
        <div class="flex items-end w-[36%]">
          <span class="whitespace-nowrap mr-1 font-bold">Facility In-Charge:</span>
          <span class="solid-line flex-grow"></span>
        </div>
        <div class="flex items-end w-[34%]">
          <span class="whitespace-nowrap mr-1 font-bold">Signature:</span>
          <span class="solid-line flex-grow"></span>
        </div>
        <div class="flex items-end w-[24%]">
          <span class="whitespace-nowrap mr-1 font-bold">Date:</span>
          <span class="solid-line flex-grow"></span>
        </div>
      </div>
    </div>

  </div>

</body>
</html>""";
}
