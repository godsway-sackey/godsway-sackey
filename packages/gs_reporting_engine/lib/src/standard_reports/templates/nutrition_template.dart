// Generated from Standard_reports/monthly_nutrition_and_child_health_report.html
abstract final class NutritionTemplate {
  static const String html = r"""<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>Monthly Nutrition and Child Health Report</title>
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
        padding: 6mm 8mm !important;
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

    /* Core table styling */
    .report-table {
      border-collapse: collapse;
      width: 100%;
      table-layout: fixed;
    }

    .report-table th, 
    .report-table td {
      border: 1px solid #111827;
      padding: 3.5px 4px;
      font-size: 10.5px;
      line-height: 1.15;
      vertical-align: middle;
      color: #000;
    }

    .report-table th {
      font-weight: bold;
      text-align: center;
    }

    .text-left-cell {
      text-align: left !important;
      padding-left: 6px !important;
    }

    .cell-data {
      height: 20px;
      text-align: center;
      font-family: 'Comic Sans MS', cursive; /* Optional: adds a handwritten feel if populated */
      color: #1d4ed8;
      font-size: 14px;
    }

    /* Clean section headers (shadings removed) */
    .pattern-bg {
      background-color: #f3f4f6;
      text-transform: uppercase;
      font-weight: bold;
      text-align: left !important;
      padding-left: 6px !important;
      letter-spacing: 0.02em;
    }

    /* Clear out shaded data cells */
    .report-table td.bg-gray-50, 
    .report-table td.bg-gray-100 {
      background-color: #ffffff !important;
    }
    .report-table th.bg-gray-100 {
      background-color: #f3f4f6 !important;
    }

    /* Removing outer double borders for the seamless grid */
    .left-col .report-table th:first-child,
    .left-col .report-table td:first-child {
      border-left: none;
    }
    .right-col .report-table th:last-child,
    .right-col .report-table td:last-child {
      border-right: none;
    }
    .report-table tr:first-child th, 
    .report-table tr:first-child td {
      border-top: none;
    }
    .report-table tr:last-child th, 
    .report-table tr:last-child td {
      border-bottom: none;
    }

    .dotted-line {
      border-bottom: 1.5px dotted #111827;
      display: inline-block;
      height: 14px;
      vertical-align: bottom;
    }
  </style>
</head>
<body class="py-4 px-2 sm:px-4 flex flex-col items-center">

  <!-- Action Bar -->
  <div class="no-print w-full max-w-[1100px] mb-3 flex items-center justify-between bg-white px-4 py-2.5 rounded border border-gray-300 shadow-sm text-sm">
    <div class="flex items-center space-x-2 text-gray-700 font-medium">
      <span class="w-3 h-3 rounded-full bg-emerald-600 inline-block"></span>
      <span>Monthly Nutrition and Child Health Report (A4 Landscape)</span>
    </div>
    <button onclick="window.print()" class="px-4 py-1.5 bg-neutral-800 hover:bg-neutral-900 text-white rounded font-medium shadow-sm transition flex items-center gap-1.5">
      <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24"><path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M17 17h2a2 2 0 002-2v-4a2 2 0 00-2-2H5a2 2 0 00-2 2v4a2 2 0 002 2h2m2 4h6a2 2 0 002-2v-4H7v4a2 2 0 002 2zm8-12V5a2 2 0 00-2-2H9a2 2 0 00-2 2v4h10z" /></svg>
      Print Landscape
    </button>
  </div>

  <!-- Main Document Container -->
  <div class="report-sheet w-full max-w-[1100px] bg-white p-4 sm:p-6 shadow-md border border-gray-400">
    
    <!-- Top Header & Metadata -->
    <div class="text-center font-bold text-[16px] mb-3 tracking-wide">
      MONTHLY NUTRITION AND CHILD HEALTH REPORT
    </div>

    <div class="text-[12px] font-bold text-black mb-3 px-1">
      <div class="flex items-end justify-between w-full mb-1.5">
        <div class="flex items-end w-[38%]">
          <span class="whitespace-nowrap mr-1">Region:</span>
          <span class="dotted-line flex-grow"></span>
        </div>
        <div class="flex items-end w-[30%]">
          <span class="whitespace-nowrap mr-1">District:</span>
          <span class="dotted-line flex-grow"></span>
        </div>
        <div class="flex items-end w-[30%]">
          <span class="whitespace-nowrap mr-1">Sub-district:</span>
          <span class="dotted-line flex-grow"></span>
        </div>
      </div>
      <div class="flex items-end justify-between w-full">
        <div class="flex items-end w-[46%]">
          <span class="whitespace-nowrap mr-1">Facility:</span>
          <span class="dotted-line flex-grow"></span>
        </div>
        <div class="flex items-end w-[28%]">
          <span class="whitespace-nowrap mr-1">Month:</span>
          <span class="dotted-line flex-grow"></span>
        </div>
        <div class="flex items-end w-[22%]">
          <span class="whitespace-nowrap mr-1">Year:</span>
          <span class="dotted-line flex-grow"></span>
        </div>
      </div>
    </div>

    <!-- 2-Column Grid Layout (Seamless Borders) -->
    <div class="grid grid-cols-2 border-[1.5px] border-black">
      
      <!-- ================= LEFT COLUMN ================= -->
      <div class="left-col border-r-[1.5px] border-black flex flex-col">
        
        <!-- Section 1: Growth Monitoring and Promotion -->
        <table class="report-table">
          <colgroup>
            <col style="width: 14%;">
            <col style="width: 14%;">
            <col style="width: 14%;">
            <col style="width: 18%;">
            <col style="width: 13%;">
            <col style="width: 14%;">
            <col style="width: 13%;">
          </colgroup>
          <tbody>
            <tr><th colspan="7" class="pattern-bg">GROWTH MONITORING AND PROMOTION</th></tr>
            <tr><th colspan="7" class="text-left-cell bg-gray-100 uppercase text-[10px]">REGISTRANTS</th></tr>
            
            <!-- Registrants Headers -->
            <tr>
              <th colspan="4" class="text-left-cell text-[9.5px]">
                NUTRITIONAL STATUS OF CHILDREN 0-59 MONTHS<br>REGISTRANTS (First time attendants within a month)
              </th>
              <th colspan="2" class="text-[10px]">UNDERWEIGHT</th>
              <th rowspan="2" class="text-[10px]">Normal</th>
            </tr>
            <tr>
              <th rowspan="2" class="text-[10px]">AGE<br>(Months)</th>
              <th colspan="2" class="text-[10px]">Registrant</th>
              <th rowspan="2" class="text-[10px] leading-tight">TOTAL<br>CHILDREN<br>WEIGHED</th>
              <th class="text-[9.5px]">Severe</th>
              <th class="text-[9.5px]">Moderate</th>
            </tr>
            <tr>
              <th class="text-[10px]">Male</th>
              <th class="text-[10px]">Female</th>
              <th class="text-[9.5px]">&lt; -3SD</th>
              <th class="text-[9.5px] leading-tight">&gt;= -3SD to<br>&lt; -2SD</th>
              <th class="text-[9.5px]">&gt;= -2SD</th>
            </tr>
            
            <!-- Registrants Data Rows -->
            <tr><td>0-11</td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data bg-gray-50"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td></tr>
            <tr><td>12-23</td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data bg-gray-50"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td></tr>
            <tr><td>24-59</td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data bg-gray-50"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td></tr>
            <tr><th class="uppercase text-[10px]">Total</th><td class="cell-data font-bold bg-gray-50"></td><td class="cell-data font-bold bg-gray-50"></td><td class="cell-data font-bold bg-gray-100"></td><td class="cell-data font-bold bg-gray-50"></td><td class="cell-data font-bold bg-gray-50"></td><td class="cell-data font-bold bg-gray-50"></td></tr>
            
            <!-- ATTENDANCE -->
            <tr><th colspan="7" class="text-left-cell bg-gray-100 uppercase text-[10px]">ATTENDANCE</th></tr>
            <tr>
              <th colspan="4" class="text-left-cell text-[9.5px]">
                NUTRITIONAL STATUS OF CHILDREN 0-59 MONTHS<br>-ATTENDANTS (Registrants + Existing children in register)
              </th>
              <th colspan="2" class="text-[10px]">UNDERWEIGHT</th>
              <th rowspan="2" class="text-[10px]">Normal</th>
            </tr>
            <tr>
              <th rowspan="2" class="text-[10px]">AGE<br>(Months)</th>
              <th colspan="2" class="text-[10px]">Attendance</th>
              <th rowspan="2" class="text-[10px] leading-tight">TOTAL<br>CHILDREN<br>WEIGHED</th>
              <th class="text-[9.5px]">Severe</th>
              <th class="text-[9.5px]">Moderate</th>
            </tr>
            <tr>
              <th class="text-[10px]">Male</th>
              <th class="text-[10px]">Female</th>
              <th class="text-[9.5px]">&lt; -3SD</th>
              <th class="text-[9.5px] leading-tight">&gt;= -3SD to<br>&lt; -2SD</th>
              <th class="text-[9.5px]">&gt;= -2SD</th>
            </tr>
            
            <!-- Attendance Data Rows -->
            <tr><td>0-11</td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data bg-gray-50"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td></tr>
            <tr><td>12-23</td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data bg-gray-50"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td></tr>
            <tr><td>24-59</td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data bg-gray-50"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td></tr>
            <tr><th class="uppercase text-[10px]">Total</th><td class="cell-data font-bold bg-gray-50"></td><td class="cell-data font-bold bg-gray-50"></td><td class="cell-data font-bold bg-gray-100"></td><td class="cell-data font-bold bg-gray-50"></td><td class="cell-data font-bold bg-gray-50"></td><td class="cell-data font-bold bg-gray-50"></td></tr>
            
            <!-- LENGTH/HEIGHT MEASUREMENT -->
            <tr><th colspan="7" class="pattern-bg">LENGTH/HEIGHT MEASUREMENT</th></tr>
            <tr>
              <th colspan="4" class="text-left-cell text-[9.5px]">NUTRITIONAL STATUS OF CHILDREN 0-59 MONTHS</th>
              <th colspan="2" class="text-[10px]">STUNTING STATUS</th>
              <th rowspan="2" class="text-[10px]">Normal</th>
            </tr>
            <tr>
              <th rowspan="2" class="text-[10px]">AGE<br>(Months)</th>
              <th colspan="2" class="text-[10px]">ATTENDANCE</th>
              <th rowspan="2" class="text-[10px] leading-tight">TOTAL<br>CHILDREN<br>MEASURE<br>D</th>
              <th class="text-[9.5px]">Severe</th>
              <th class="text-[9.5px]">Moderate</th>
            </tr>
            <tr>
              <th class="text-[10px]">Male</th>
              <th class="text-[10px]">Female</th>
              <th class="text-[9.5px]">&lt; -3SD</th>
              <th class="text-[9.5px] leading-tight">&gt;= -3SD<br>to &lt; -2SD</th>
              <th class="text-[9.5px]">&gt;= -2SD</th>
            </tr>
            
            <!-- Length/Height Data Rows -->
            <tr><td>0-11</td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data bg-gray-50"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td></tr>
            <tr><td>12-23</td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data bg-gray-50"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td></tr>
            <tr><td>24-59</td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data bg-gray-50"></td><td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td></tr>
            <tr><th class="uppercase text-[10px]">Total</th><td class="cell-data font-bold bg-gray-50"></td><td class="cell-data font-bold bg-gray-50"></td><td class="cell-data font-bold bg-gray-100"></td><td class="cell-data font-bold bg-gray-50"></td><td class="cell-data font-bold bg-gray-50"></td><td class="cell-data font-bold bg-gray-50"></td></tr>
            
            <!-- NUTRITION REHABILITATION -->
            <tr><th colspan="7" class="pattern-bg">NUTRITION REHABILITATION</th></tr>
            <tr>
              <th colspan="5" class="text-left-cell text-[10.5px]">CMAM</th>
              <th class="text-[10px]">IPC</th>
              <th class="text-[10px]">OPC</th>
            </tr>
            <tr><td colspan="5" class="text-left-cell">Total Cases at the Start of Month</td><td class="cell-data"></td><td class="cell-data"></td></tr>
            <tr><td colspan="5" class="text-left-cell">Total number of new case (Admissions)</td><td class="cell-data"></td><td class="cell-data"></td></tr>
            <tr><td colspan="5" class="text-left-cell">A. Number cured</td><td class="cell-data"></td><td class="cell-data"></td></tr>
            <tr><td colspan="5" class="text-left-cell">B. Number died</td><td class="cell-data"></td><td class="cell-data"></td></tr>
            <tr><td colspan="5" class="text-left-cell">C. Number defaulted</td><td class="cell-data"></td><td class="cell-data"></td></tr>
            <tr><td colspan="5" class="text-left-cell">D. Number Non recovered</td><td class="cell-data"></td><td class="cell-data"></td></tr>
            <tr><td colspan="5" class="text-left-cell font-bold bg-gray-50">E. Total Discharged (E=A+B+C+D)</td><td class="cell-data font-bold bg-gray-50"></td><td class="cell-data font-bold bg-gray-50"></td></tr>
            
            <!-- GIFTS -->
            <tr><th colspan="7" class="pattern-bg">GIRL'S IRON AND FOLATE TABLET SUPPLEMENTATION (GIFTS)</th></tr>
            <tr><td colspan="6" class="text-left-cell">Number of girls in the register (Old + New)</td><td class="cell-data"></td></tr>
            <tr><td colspan="6" class="text-left-cell">Number of girls registered this month (New)</td><td class="cell-data"></td></tr>
            <tr><td colspan="6" class="text-left-cell">Number of girls exited this month (attained 20 years)</td><td class="cell-data"></td></tr>
            <tr><td colspan="6" class="text-left-cell">Number of girls given IFA this month</td><td class="cell-data"></td></tr>
            <tr><td colspan="6" class="text-left-cell">Number of girls screened for anaemia this month</td><td class="cell-data"></td></tr>
          </tbody>
        </table>
      </div>
      
      <!-- ================= RIGHT COLUMN ================= -->
      <div class="right-col flex flex-col">
        
        <table class="report-table">
          <colgroup>
            <col style="width: 55%;">
            <col style="width: 15%;">
            <col style="width: 15%;">
            <col style="width: 15%;">
          </colgroup>
          <tbody>
            <!-- VITAMIN A -->
            <tr>
              <th rowspan="2" class="text-[10px]">AGE<br>(Months)</th>
              <th colspan="3" class="pattern-bg text-center" style="padding-left: 0 !important;">VITAMIN A SUPPLMENTATION</th>
            </tr>
            <tr>
              <th class="text-[10px]">6-11months</th>
              <th class="text-[10px]">12-59months</th>
              <th class="text-[10px]">Total (6-59months)</th>
            </tr>
            <tr>
              <td class="text-left-cell font-bold text-[10px]">No. of Children Dosed</td>
              <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data font-bold bg-gray-50"></td>
            </tr>
            
            <!-- PMTCT -->
            <tr><th colspan="4" class="pattern-bg">PMTCT</th></tr>
            <tr><td colspan="3" class="text-left-cell">No. HIV Exposed</td><td class="cell-data"></td></tr>
            <tr><td colspan="3" class="text-left-cell">No. given Co-trimoxazole prophylaxis</td><td class="cell-data"></td></tr>
            <tr><td colspan="3" class="text-left-cell">No. with EID done</td><td class="cell-data"></td></tr>
            <tr><td colspan="3" class="text-left-cell">No. with positive results</td><td class="cell-data"></td></tr>
            <tr><td colspan="3" class="text-left-cell">No. of HIV Exposed children evaluated at 18 months</td><td class="cell-data"></td></tr>
            <tr><td colspan="3" class="text-left-cell">No. with positive results</td><td class="cell-data"></td></tr>
            
            <!-- IYCF -->
            <tr><th colspan="4" class="pattern-bg">INFANT AND YOUNG CHILD FEEDING</th></tr>
            
            <tr><th colspan="4" class="text-left-cell bg-gray-100 text-[10px]">BREASTFEEDING AT DELIVERY</th></tr>
            <tr><td colspan="3" class="text-left-cell">Total Live Birth</td><td class="cell-data"></td></tr>
            <tr><td colspan="3" class="text-left-cell">Number of babies put to breast within 30minutes of birth</td><td class="cell-data"></td></tr>
            <tr><td colspan="3" class="text-left-cell">Number Exclusively Breastfed at Discharge</td><td class="cell-data"></td></tr>
            
            <tr><th colspan="4" class="text-left-cell bg-gray-100 text-[10px]">FEEDING STATUS OF CHILD AT 3 MONTHS</th></tr>
            <tr><td colspan="3" class="text-left-cell">A. Exclusive breastfeeding</td><td class="cell-data"></td></tr>
            <tr><td colspan="3" class="text-left-cell">B. Other</td><td class="cell-data"></td></tr>
            <tr><td colspan="3" class="text-left-cell font-bold bg-gray-50">C. Total Assessed (C=A+B)</td><td class="cell-data font-bold bg-gray-50"></td></tr>
            
            <tr><th colspan="4" class="text-left-cell bg-gray-100 text-[10px]">FEEDING STATUS OF CHILD AT 6 MONTHS (Introduction to Complementary foods)</th></tr>
            <tr><td colspan="3" class="text-left-cell">A. Other (Introduction to CF)</td><td class="cell-data"></td></tr>
            <tr><td colspan="3" class="text-left-cell">B. Exclusive breastfeeding</td><td class="cell-data"></td></tr>
            <tr><td colspan="3" class="text-left-cell font-bold bg-gray-50">C. Total Assessed (C=A+B)</td><td class="cell-data font-bold bg-gray-50"></td></tr>
            
            <tr><th colspan="4" class="text-left-cell bg-gray-100 text-[10px]">CONTINUED BREASTFEEDING AT 1 YEAR (12 MONTHS)</th></tr>
            <tr><td colspan="3" class="text-left-cell">Number of children breastfeeding</td><td class="cell-data"></td></tr>
            <tr><td colspan="3" class="text-left-cell">Number of children Assessed</td><td class="cell-data"></td></tr>
            
            <!-- Community IYCF -->
            <tr><th colspan="4" class="pattern-bg">COMMUNITY INFANT AND YOUNG CHILD FEEDING (Home Visit)</th></tr>
            <tr><td colspan="3" class="text-left-cell">Number of new registrants in C-IYCF Register</td><td class="cell-data"></td></tr>
            <tr><td colspan="3" class="text-left-cell">Total number of children in C-IYCF register (new + old)</td><td class="cell-data"></td></tr>
            <tr><td colspan="3" class="text-left-cell">Total number of children visited at least once in the month</td><td class="cell-data"></td></tr>
            <tr><td colspan="3" class="text-left-cell">Total number of children discharged from home visit</td><td class="cell-data"></td></tr>
          </tbody>
        </table>
        
        <!-- Anaemia & IFA (Different col spans) -->
        <table class="report-table">
          <colgroup>
            <col style="width: 25%;">
            <col style="width: 25%;">
            <col style="width: 25%;">
            <col style="width: 25%;">
          </colgroup>
          <tbody>
            <tr><th colspan="4" class="pattern-bg">ANAEMIA CONTROL (ANC &amp; PNC)</th></tr>
            <tr>
              <th class="text-left-cell text-[10px]">ANC</th>
              <th class="text-[10px] leading-tight">Number with<br>Hb Checked</th>
              <th class="text-[10px] leading-tight">Number with Hb<br>Less than 11g/dl</th>
              <th class="text-[10px] leading-tight">Number with Hb<br>Less than 7g/dl</th>
            </tr>
            <tr>
              <td class="text-left-cell font-bold text-[10.5px]">At Registration</td>
              <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
            </tr>
            <tr>
              <td class="text-left-cell font-bold text-[10.5px]">At term (36weeks)</td>
              <td class="cell-data"></td><td class="cell-data"></td><td class="cell-data"></td>
            </tr>
            
            <tr><th colspan="4" class="pattern-bg">IFA SUPPLMENTATION AT ANC &amp; PNC</th></tr>
            <tr><td colspan="3" class="text-left-cell">No given IFA for 3 times (IFA3)</td><td class="cell-data"></td></tr>
            <tr><td colspan="3" class="text-left-cell">No given IFA for 6 times (IFA6)</td><td class="cell-data"></td></tr>
            <tr><td colspan="3" class="text-left-cell">Number with IFA given at PNC</td><td class="cell-data"></td></tr>
          </tbody>
        </table>

      </div>
    </div> <!-- End Grid -->

    <!-- Endorsement Footer -->
    <div class="mt-4 pt-2 text-[11px] font-bold text-black flex items-end justify-between w-full">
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

  </div> <!-- End Report Sheet -->
</body>
</html>""";
}
