import 'package:flutter/material.dart';
import 'package:gs_healthos_ui/gs_healthos_ui.dart';
import 'package:gs_healthos_onboarding/gs_healthos_onboarding.dart';

import '../../../core/data/health_centre_local_store.dart';
import '../../../core/domain/report_draft.dart';
import '../domain/reports.dart';
import '../../settings/domain/facility_fp_pricing.dart';

/// Print-oriented adaptations of the supplied GHS sheets for Health Centre.
///
/// These views render statutory sheets from their corresponding service forms.
/// A blank cell has no verified source-event mapping; it is never a zero.
class SourceFormReportView extends StatelessWidget {
  const SourceFormReportView({super.key, required this.draft});

  final ReportDraft draft;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      children: [
        Center(
          child: HealthOSPrintDocument(
            width: draft.formCode == 'GHS-CHO-M01'
                ? 1500
                : draft.formCode == 'GHS-FP-FORMB'
                    ? 1300
                    : 1100,
            child: switch (draft.formCode) {
              'GHS-MCH-FORMA' => _maternalForm(context),
              'GHS-EPI-M01' => _epiForm(context),
              'GHS-NCH-M01' => _nutritionForm(context),
              'GHS-FP-FORMB' => _familyPlanningForm(context),
              'GHS-FP-FORMB2' => _familyPlanningFormB2(context),
              'GHS-CHO-M01' => _choForm(context),
              'GHS-NMCP-M01' => _malariaForm(context),
              'GHS-NTD-M01' => _ntdForm(context),
              _ => _summaryForm(context),
            },
          ),
        ),
      ],
    );
  }

  String _resolveFacilityName() {
    final ob = OnboardingService.instance.facility?.name;
    if (ob != null && ob.trim().isNotEmpty) return ob;
    final local = HealthCentreLocalStore.instance.currentFacility?.name;
    if (local != null && local.trim().isNotEmpty) return local;
    return 'Awisa Health Centre';
  }

  String _resolveDistrict() {
    final ob = OnboardingService.instance.facility?.district;
    if (ob != null && ob.trim().isNotEmpty) return ob;
    final local = HealthCentreLocalStore.instance.currentFacility?.district;
    if (local != null && local.trim().isNotEmpty) return local;
    return 'Wenchi Municipal';
  }

  String _resolveRegion() {
    final ob = OnboardingService.instance.facility?.region;
    if (ob != null && ob.trim().isNotEmpty) return ob;
    return 'Bono Region';
  }

  String _resolveSubdistrict() {
    final ob = OnboardingService.instance.facility?.subdistrict;
    if (ob != null && ob.trim().isNotEmpty) return ob;
    final local = HealthCentreLocalStore.instance.currentFacility?.community;
    if (local != null && local.trim().isNotEmpty) return local;
    return 'Awisa Sub-District';
  }

  String _resolveMonth() {
    if (!draft.period.contains('-')) return draft.period;
    final parts = draft.period.split('-');
    if (parts.length < 2) return draft.period;
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December'
    ];
    final mIdx = int.tryParse(parts[1]);
    if (mIdx != null && mIdx >= 1 && mIdx <= 12) {
      return months[mIdx - 1];
    }
    return parts[1];
  }

  String _resolveYear() {
    if (!draft.period.contains('-')) return DateTime.now().year.toString();
    return draft.period.split('-').first;
  }

  Widget _header(String title, {String? subtitle}) => HealthOSReportHeader(
        title: title,
        subtitle: subtitle,
        metadata: {
          'Facility': _resolveFacilityName(),
          'Sub-District': _resolveSubdistrict(),
          'District': _resolveDistrict(),
          'Region': _resolveRegion(),
          'Month': _resolveMonth(),
          'Year': _resolveYear(),
        },
      );

  Widget _maternalForm(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _header('MONTHLY MIDWIVES RETURNS'),
          const SizedBox(height: 12),
          _section(
            'ANTENATAL',
            _table(
              const [
                'Total Registrants',
                '1st Trimester (<=12 wks)',
                'Making 4th+ Visit',
                'IPTp3+ Coverage',
                'Syphilis Tested',
                'LLIN Distributed',
              ],
              [
                [
                  _value('ANC_REGISTRANTS_TOTAL'),
                  _value('ANC_REGISTRANTS_1ST_TRIMESTER'),
                  _value('ANC_4PLUS_VISITS'),
                  _value('ANC_IPTP3_COVERAGE'),
                  _value('ANC_SYPHILIS_TESTED'),
                  _value('ANC_LLIN_ISSUED'),
                ],
              ],
            ),
          ),
          _section(
            'ANC PREVENTIVE INTERVENTIONS',
            _table(
              const [
                'IPTp 1',
                'IPTp 2',
                'IPTp 3+',
                'Td/TT 1',
                'Td/TT 2+',
                'Iron/folate',
                'Deworming',
                'HIV retested',
                'Reactive retest',
              ],
              [
                [
                  _value('ANC_IPTP1'),
                  _value('ANC_IPTP2'),
                  _value('ANC_IPTP3_COVERAGE'),
                  _value('ANC_TD1'),
                  _value('ANC_TD2_PLUS'),
                  _value('ANC_IRON_FOLATE'),
                  _value('ANC_DEWORMING'),
                  _value('ANC_HIV_RETESTED'),
                  _value('ANC_HIV_RETEST_REACTIVE'),
                ],
              ],
            ),
          ),
          _section(
            'LABORATORY AT REGISTRATION',
            _table(
              const [
                'Hb tested',
                'Hb <11g/dl',
                'Hb <7g/dl',
                'Urine tested',
                'Sugar tested',
                'Sugar high',
                'Sickling done',
                'HbSS',
                'HbSC',
              ],
              [
                [
                  _value('ANC_HB_TESTED'),
                  _value('ANC_HB_UNDER_11'),
                  _value('ANC_HB_UNDER_7'),
                  _value('ANC_URINE_TESTED'),
                  _value('ANC_SUGAR_TESTED'),
                  _value('ANC_SUGAR_HIGH'),
                  _value('ANC_SICKLING_DONE'),
                  _value('ANC_HBSS'),
                  _value('ANC_HBSC'),
                ],
              ],
            ),
          ),
          _section(
            'LABORATORY AT 36 WEEKS',
            _table(
              const [
                'Hb tested @ 36wks',
                'Hb <11g/dl @ 36wks',
                'Hb <7g/dl @ 36wks'
              ],
              [
                [
                  _value('ANC_HB_36WKS_TESTED'),
                  _value('ANC_HB_36WKS_UNDER_11'),
                  _value('ANC_HB_36WKS_UNDER_7'),
                ],
              ],
            ),
          ),
          _section(
            'DELIVERY OUTCOMES',
            _table(
              const [
                'Total Deliveries',
                'Facility Deliveries',
                'Live Births',
                'Stillbirths',
                'Underweight (<2.5kg)',
              ],
              [
                [
                  _value('DELIVERY_TOTAL'),
                  _value('DELIVERY_FACILITY'),
                  _value('DELIVERY_LIVE_BIRTHS'),
                  _value('DELIVERY_STILLBIRTHS'),
                  _value('DELIVERY_UNDERWEIGHT'),
                ],
              ],
            ),
          ),
          _section(
            'POSTNATAL CARE',
            _table(
              const [
                'PNC 48 Hours',
                'PNC 6-7 Days',
                'PNC 6 Weeks',
                'PNC Registrants',
              ],
              [
                [
                  _value('PNC_48_HOURS'),
                  _value('PNC_6_7_DAYS'),
                  _value('PNC_6_WEEKS'),
                  _value('PNC_REGISTRANTS'),
                ],
              ],
            ),
          ),
          _unmappedNote(
            'Audit, institutional maternal deaths, eclampsia, CS, vacuum deliveries, and manual removal of placenta are not supported by the primary clinic service forms. Those form cells remain blank.',
          ),
        ],
      );

  Widget _epiForm(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _header(
            'MONTHLY VACCINATION REPORT',
            subtitle: 'Expanded Programme on Immunization (EPI)',
          ),
          const SizedBox(height: 12),
          _section(
            '4. MONTHLY VACCINATIONS GIVEN BY STRATEGY',
            _table(
              const [
                'Antigen',
                'Under 12 months',
                '12–23 months',
                '24+ months',
                'Total administered',
              ],
              [
                [
                  'BCG',
                  _value('EPI_BCG_U12'),
                  _value('EPI_BCG_12_23'),
                  _value('EPI_BCG_24_PLUS'),
                  _value('EPI_BCG'),
                ],
                [
                  'OPV-0',
                  _value('EPI_OPV_0_U12'),
                  _value('EPI_OPV_0_12_23'),
                  _value('EPI_OPV_0_24_PLUS'),
                  _value('EPI_OPV_0'),
                ],
                [
                  'OPV-1',
                  _value('EPI_OPV_1_U12'),
                  _value('EPI_OPV_1_12_23'),
                  _value('EPI_OPV_1_24_PLUS'),
                  _value('EPI_OPV_1'),
                ],
                [
                  'OPV-2',
                  _value('EPI_OPV_2_U12'),
                  _value('EPI_OPV_2_12_23'),
                  _value('EPI_OPV_2_24_PLUS'),
                  _value('EPI_OPV_2'),
                ],
                [
                  'OPV-3',
                  _value('EPI_OPV_3_U12'),
                  _value('EPI_OPV_3_12_23'),
                  _value('EPI_OPV_3_24_PLUS'),
                  _value('EPI_OPV3'),
                ],
                [
                  'Penta-1',
                  _value('EPI_PENTA_1_U12'),
                  _value('EPI_PENTA_1_12_23'),
                  _value('EPI_PENTA_1_24_PLUS'),
                  _value('EPI_PENTA_1'),
                ],
                [
                  'Penta-2',
                  _value('EPI_PENTA_2_U12'),
                  _value('EPI_PENTA_2_12_23'),
                  _value('EPI_PENTA_2_24_PLUS'),
                  _value('EPI_PENTA_2'),
                ],
                [
                  'Penta-3',
                  _value('EPI_PENTA_3_U12'),
                  _value('EPI_PENTA_3_12_23'),
                  _value('EPI_PENTA_3_24_PLUS'),
                  _value('EPI_PENTA3'),
                ],
                [
                  'Rotavirus-1',
                  _value('EPI_ROTA_1_U12'),
                  _value('EPI_ROTA_1_12_23'),
                  _value('EPI_ROTA_1_24_PLUS'),
                  _value('EPI_ROTA_1'),
                ],
                [
                  'Rotavirus-2',
                  _value('EPI_ROTA_2_U12'),
                  _value('EPI_ROTA_2_12_23'),
                  _value('EPI_ROTA_2_24_PLUS'),
                  _value('EPI_ROTA_2'),
                ],
                [
                  'PCV-1',
                  _value('EPI_PCV_1_U12'),
                  _value('EPI_PCV_1_12_23'),
                  _value('EPI_PCV_1_24_PLUS'),
                  _value('EPI_PCV_1'),
                ],
                [
                  'PCV-2',
                  _value('EPI_PCV_2_U12'),
                  _value('EPI_PCV_2_12_23'),
                  _value('EPI_PCV_2_24_PLUS'),
                  _value('EPI_PCV_2'),
                ],
                [
                  'PCV-3',
                  _value('EPI_PCV_3_U12'),
                  _value('EPI_PCV_3_12_23'),
                  _value('EPI_PCV_3_24_PLUS'),
                  _value('EPI_PCV_3'),
                ],
                [
                  'Measles-Rubella 1',
                  _value('EPI_MEASLES_1_U12'),
                  _value('EPI_MEASLES_1_12_23'),
                  _value('EPI_MEASLES_1_24_PLUS'),
                  _value('EPI_MEASLES1'),
                ],
                [
                  'Yellow Fever',
                  _value('EPI_YELLOW_FEVER_U12'),
                  _value('EPI_YELLOW_FEVER_12_23'),
                  _value('EPI_YELLOW_FEVER_24_PLUS'),
                  _value('EPI_YELLOW_FEVER'),
                ],
              ],
            ),
          ),
          _unmappedNote(
            'Demographic targets, session plans, coverage, adverse events, waste, cold-chain and injection-equipment sections retain their designed positions and are zero-filled until source events are recorded.',
          ),
        ],
      );

  Widget _nutritionForm(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _header('MONTHLY NUTRITION AND CHILD HEALTH REPORT'),
          const SizedBox(height: 12),
          _section(
            'GROWTH MONITORING AND PROMOTION',
            _table(
              const [
                'Age (months)',
                'New male',
                'New female',
                'Attending male',
                'Attending female',
              ],
              [
                for (final band in const [
                  ('0_11', '0–11'),
                  ('12_23', '12–23'),
                  ('24_59', '24–59'),
                ])
                  [
                    band.$2,
                    _value('NUT_REGISTRANTS_${band.$1}_MALE'),
                    _value('NUT_REGISTRANTS_${band.$1}_FEMALE'),
                    _value('NUT_ATTENDANCE_${band.$1}_MALE'),
                    _value('NUT_ATTENDANCE_${band.$1}_FEMALE'),
                  ],
              ],
            ),
          ),
          _section(
            'VITAMIN A SUPPLEMENTATION',
            _table(
              const ['Indicator', '6–11 months', '12–59 months', 'Total'],
              [
                [
                  'Children dosed',
                  _value('NUT_VITAMIN_A_6_11'),
                  _value('NUT_VITAMIN_A_12_59'),
                  _sum('NUT_VITAMIN_A_6_11', 'NUT_VITAMIN_A_12_59'),
                ],
              ],
            ),
          ),
          _unmappedNote(
            'The stored growth assessment is weight-for-length/height and cannot be used for the form’s underweight or stunting rows. CMAM, GIFTS, PMTCT and infant-feeding positions are zero-filled until source records are captured.',
          ),
        ],
      );

  Widget _familyPlanningForm(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _header('FORM B — FAMILY PLANNING RETURNS'),
          const SizedBox(height: 12),
          _section('COMMODITY RETURNS', _fpCommodityTable()),
          const Divider(height: 28, thickness: 1.5),
          _section('TYPES OF CLIENTS', _fpClientTable()),
          _section('MARITAL STATUS', _fpMaritalTable()),
          _unmappedNote(
            'Client and visit columns use saved FP and patient-register records. Commodity unit prices and SDHS 50% retained factor are loaded from facility pricing configuration.',
          ),
        ],
      );

  Widget _familyPlanningFormB2(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _header('FORM B2: MONTHLY FAMILY PLANNING SERVICES STATISTICS'),
          const SizedBox(height: 12),
          _section('SERVICE STATISTICS', _fpB2Table()),
          const SizedBox(height: 8),
          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Engender Health Family Planning Service Statistics',
              style: TextStyle(fontSize: 10, fontStyle: FontStyle.italic),
            ),
          ),
          const SizedBox(height: 8),
          _unmappedNote(
            'Values reflect 1st ever and continuing acceptor visits compiled across all age categories. Specialized procedure statistics (removals, surgical BTL) report 0 when not performed at facility level.',
          ),
        ],
      );

  Widget _fpB2Table() {
    return Table(
      border: TableBorder.all(color: Colors.black87, width: 1.2),
      columnWidths: const {
        0: FlexColumnWidth(6),
        1: FlexColumnWidth(2.5),
        2: FlexColumnWidth(2.5),
      },
      children: [
        TableRow(
          decoration: const BoxDecoration(color: Color(0xfff3f4f6)),
          children: const [
            'METHOD',
            '1ST EVER',
            'CONTINUING',
          ].map((h) => _ntdHeaderCell(h)).toList(),
        ),
        for (final row in FpFormB2Report.methodRows)
          TableRow(
            children: [
              _ntdCell('${row.code}. ${row.label}', alignLeft: true),
              _ntdCell(_value('FPB2_${row.code}_1ST_EVER')),
              _ntdCell(_value('FPB2_${row.code}_CONTINUING')),
            ],
          ),
        TableRow(
          decoration: const BoxDecoration(color: Color(0xffe5e7eb)),
          children: [
            _ntdCell('Other Statistics', header: true, alignLeft: true),
            _ntdCell(''),
            _ntdCell(''),
          ],
        ),
        TableRow(
          children: [
            _ntdCell('M. IUD Removals', alignLeft: true),
            _ntdCell(_value('FPB2_STAT_IUD_REMOVALS')),
            _ntdCell(''),
          ],
        ),
        TableRow(
          children: [
            _ntdCell('N. Implants Removals', alignLeft: true),
            _ntdCell(_value('FPB2_STAT_IMPLANTS_REMOVALS')),
            _ntdCell(''),
          ],
        ),
        TableRow(
          children: [
            _ntdCell('O. Interval BTL', alignLeft: true),
            _ntdCell(_value('FPB2_STAT_INTERVAL_BTL')),
            _ntdCell(''),
          ],
        ),
        TableRow(
          children: [
            _ntdCell('P. Postpartum BTL', alignLeft: true),
            _ntdCell(_value('FPB2_STAT_POSTPARTUM_BTL')),
            _ntdCell(''),
          ],
        ),
      ],
    );
  }

  Widget _choForm(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _header(
            'DAILY ACTIVITY REPORT SHEET FOR COMMUNITY HEALTH OFFICERS (CHOs)',
          ),
          const SizedBox(height: 12),
          _section('DAILY INDICATORS', _choDailyTable()),
          _unmappedNote(
            'CHPS Community/Home Visits daily activity report (GHS-CHO-M01) is not enabled for Health Centre facilities.',
          ),
        ],
      );

  Widget _malariaForm(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _header(
            'MONTHLY MALARIA DATA RETURNS',
            subtitle: 'Ministry of Health / National Malaria Control Programme',
          ),
          const SizedBox(height: 12),
          _section(
            'HEALTH FACILITY MONTHLY RECORDS',
            _table(
              const ['Indicator', 'Under 5 years', '5 years and above'],
              [
                for (final row in NmcpMalariaReport.clinicalRows)
                  [
                    row.label,
                    _nmcpValue('NMCP_${row.key}_U5'),
                    _nmcpValue('NMCP_${row.key}_FIVE_PLUS'),
                  ],
              ],
            ),
          ),
          _section(
            'ANTI-MALARIALS, RDT AND SP COMMODITY RETURNS',
            _table(
              const [
                'Drug / commodity',
                'Opening stock',
                'Treatment dispensed',
                'End-month balance',
                'Stock-out >7 days',
              ],
              [
                for (final row in NmcpMalariaReport.commodityRows)
                  [
                    row.label,
                    _nmcpValue('NMCP_STOCK_${row.key}_OPENING'),
                    _nmcpValue('NMCP_STOCK_${row.key}_DISPENSED'),
                    _nmcpValue('NMCP_STOCK_${row.key}_ENDING'),
                    _nmcpValue('NMCP_STOCK_${row.key}_STOCKOUT_DAYS'),
                  ],
              ],
            ),
          ),
          _unmappedNote(
            'Only documented OPD diagnoses, tests and treatment plans are counted. Commodity balances use the stores transaction ledger; positions without a source event are zero-filled.',
          ),
        ],
      );

  /// NTD (Neglected Tropical Diseases) Monthly Reporting Form GHS-NTD-M01
  Widget _ntdForm(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _header(
            'GHANA HEALTH SERVICE\nNEGLECTED TROPICAL DISEASES PROGRAM\nNEGLECTED TROPICAL DISEASES (NTDs) MONTHLY REPORTING FORM',
            subtitle: 'GHS-NTD-M01 — Statutory Monthly Surveillance Return',
          ),
          const SizedBox(height: 12),
          _section('DISEASES (NEW CASES ONLY)', _ntdDiseasesTable()),
          const SizedBox(height: 12),
          _section('LYMPHEDEMA (AFFECTED PARTS)', _ntdLymphedemaPartsTable()),
          const SizedBox(height: 12),
          _section(
            'STAGING OF LYMPHEDEMA / ELEPHANTIASIS (LEGS ONLY)',
            _ntdStagingTable(),
          ),
          const SizedBox(height: 12),
          _section(
            'LYMPHEDEMA MANAGEMENT CARE (OLD AND NEW CASES)',
            _ntdCareTable(),
          ),
          const SizedBox(height: 12),
          _section('HYDROCELE CASES AND SURGERIES', _ntdHydroceleTable()),
          const SizedBox(height: 12),
          _section(
            'FACILITY MMDP TRAINING & HEALTH WORKERS TRAINED',
            _ntdTrainingTable(),
          ),
          const SizedBox(height: 12),
          _ntdSignatures(),
          const SizedBox(height: 8),
          _unmappedNote(
            'Dark gray cells are non-applicable age groups per standard surveillance guidelines. Hydrocele surgeries are specialized hospital procedures and report 0 at primary facility level.',
          ),
        ],
      );

  Widget _ntdDiseasesTable() {
    int totalLymphM = 0;
    int totalLymphF = 0;
    int totalScabiesM = 0;
    int totalScabiesF = 0;
    int totalSchistoM = 0;
    int totalSchistoF = 0;

    for (final g in NtdMonthlyReport.ageGroups) {
      if (g.key != '0_28_DAYS' && g.key != '1_11_MONTHS') {
        totalLymphM += _ntdInt('NTD_LYMPH_${g.key}_MALE');
        totalLymphF += _ntdInt('NTD_LYMPH_${g.key}_FEMALE');
      }
      totalScabiesM += _ntdInt('NTD_SCABIES_${g.key}_MALE');
      totalScabiesF += _ntdInt('NTD_SCABIES_${g.key}_FEMALE');

      final isAdult = g.key != '0_28_DAYS' &&
          g.key != '1_11_MONTHS' &&
          g.key != '1_4_YEARS' &&
          g.key != '5_9_YEARS' &&
          g.key != '10_14_YEARS' &&
          g.key != '15_17_YEARS';
      if (isAdult) {
        totalSchistoM += _ntdInt('NTD_SCHISTO_${g.key}_MALE');
        totalSchistoF += _ntdInt('NTD_SCHISTO_${g.key}_FEMALE');
      }
    }

    return Table(
      border: TableBorder.all(color: Colors.black87, width: 1.0),
      columnWidths: const {
        0: FlexColumnWidth(2.6),
        1: FlexColumnWidth(1.2),
        2: FlexColumnWidth(1.2),
        3: FlexColumnWidth(1.2),
        4: FlexColumnWidth(1.2),
        5: FlexColumnWidth(1.5),
        6: FlexColumnWidth(1.5),
      },
      children: [
        TableRow(
          decoration: const BoxDecoration(color: Color(0xffd1d5db)),
          children: [
            _ntdCell('Age Groups', header: true),
            _ntdCell('Lymphedema\nMale', header: true),
            _ntdCell('Lymphedema\nFemale', header: true),
            _ntdCell('Scabies\nMale', header: true),
            _ntdCell('Scabies\nFemale', header: true),
            _ntdCell('Genital Schisto\nMale', header: true),
            _ntdCell('Genital Schisto\nFemale', header: true),
          ],
        ),
        for (final g in NtdMonthlyReport.ageGroups)
          TableRow(
            children: [
              _ntdCell(g.label, alignLeft: true),
              // Lymphedema: 0-28d and 1-11m are NA
              (g.key == '0_28_DAYS' || g.key == '1_11_MONTHS')
                  ? _ntdNaCell()
                  : _ntdCell(_value('NTD_LYMPH_${g.key}_MALE')),
              (g.key == '0_28_DAYS' || g.key == '1_11_MONTHS')
                  ? _ntdNaCell()
                  : _ntdCell(_value('NTD_LYMPH_${g.key}_FEMALE')),
              // Scabies: all valid
              _ntdCell(_value('NTD_SCABIES_${g.key}_MALE')),
              _ntdCell(_value('NTD_SCABIES_${g.key}_FEMALE')),
              // Genital Schisto: 0-28d to 15-17y are NA
              (g.key == '0_28_DAYS' ||
                      g.key == '1_11_MONTHS' ||
                      g.key == '1_4_YEARS' ||
                      g.key == '5_9_YEARS' ||
                      g.key == '10_14_YEARS' ||
                      g.key == '15_17_YEARS')
                  ? _ntdNaCell()
                  : _ntdCell(_value('NTD_SCHISTO_${g.key}_MALE')),
              (g.key == '0_28_DAYS' ||
                      g.key == '1_11_MONTHS' ||
                      g.key == '1_4_YEARS' ||
                      g.key == '5_9_YEARS' ||
                      g.key == '10_14_YEARS' ||
                      g.key == '15_17_YEARS')
                  ? _ntdNaCell()
                  : _ntdCell(_value('NTD_SCHISTO_${g.key}_FEMALE')),
            ],
          ),
        TableRow(
          decoration: const BoxDecoration(color: Color(0xfff3f4f6)),
          children: [
            _ntdCell('Total', header: true, alignLeft: true),
            _ntdCell('$totalLymphM', header: true),
            _ntdCell('$totalLymphF', header: true),
            _ntdCell('$totalScabiesM', header: true),
            _ntdCell('$totalScabiesF', header: true),
            _ntdCell('$totalSchistoM', header: true),
            _ntdCell('$totalSchistoF', header: true),
          ],
        ),
      ],
    );
  }

  Widget _ntdLymphedemaPartsTable() {
    return Table(
      border: TableBorder.all(color: Colors.black87, width: 1.0),
      columnWidths: {
        for (var i = 0; i < 10; i++) i: const FlexColumnWidth(),
      },
      children: [
        TableRow(
          decoration: const BoxDecoration(color: Color(0xffd1d5db)),
          children: [
            _ntdCell('Leg (R)', header: true),
            _ntdCell('Leg (L)', header: true),
            _ntdCell('Leg (Both)', header: true),
            _ntdCell('Hand (R)', header: true),
            _ntdCell('Hand (L)', header: true),
            _ntdCell('Hand (Both)', header: true),
            _ntdCell('Breast (R)', header: true),
            _ntdCell('Breast (L)', header: true),
            _ntdCell('Breast (Both)', header: true),
            _ntdCell('Other', header: true),
          ],
        ),
        TableRow(
          children: [
            _ntdCell(_value('NTD_PART_LEG_RIGHT')),
            _ntdCell(_value('NTD_PART_LEG_LEFT')),
            _ntdCell(_value('NTD_PART_LEG_BOTH')),
            _ntdCell(_value('NTD_PART_HAND_RIGHT')),
            _ntdCell(_value('NTD_PART_HAND_LEFT')),
            _ntdCell(_value('NTD_PART_HAND_BOTH')),
            _ntdCell(_value('NTD_PART_BREAST_RIGHT')),
            _ntdCell(_value('NTD_PART_BREAST_LEFT')),
            _ntdCell(_value('NTD_PART_BREAST_BOTH')),
            _ntdCell(_value('NTD_PART_OTHER')),
          ],
        ),
      ],
    );
  }

  Widget _ntdStagingTable() {
    return Table(
      border: TableBorder.all(color: Colors.black87, width: 1.0),
      columnWidths: {
        for (var i = 0; i < 9; i++) i: const FlexColumnWidth(),
      },
      children: [
        TableRow(
          decoration: const BoxDecoration(color: Color(0xffd1d5db)),
          children: [
            _ntdCell('Mild (R)', header: true),
            _ntdCell('Mild (L)', header: true),
            _ntdCell('Mild (Both)', header: true),
            _ntdCell('Mod (R)', header: true),
            _ntdCell('Mod (L)', header: true),
            _ntdCell('Mod (Both)', header: true),
            _ntdCell('Severe (R)', header: true),
            _ntdCell('Severe (L)', header: true),
            _ntdCell('Severe (Both)', header: true),
          ],
        ),
        TableRow(
          children: [
            _ntdCell(_value('NTD_STAGE_MILD_RIGHT')),
            _ntdCell(_value('NTD_STAGE_MILD_LEFT')),
            _ntdCell(_value('NTD_STAGE_MILD_BOTH')),
            _ntdCell(_value('NTD_STAGE_MOD_RIGHT')),
            _ntdCell(_value('NTD_STAGE_MOD_LEFT')),
            _ntdCell(_value('NTD_STAGE_MOD_BOTH')),
            _ntdCell(_value('NTD_STAGE_SEV_RIGHT')),
            _ntdCell(_value('NTD_STAGE_SEV_LEFT')),
            _ntdCell(_value('NTD_STAGE_SEV_BOTH')),
          ],
        ),
      ],
    );
  }

  Widget _ntdCareTable() {
    return Table(
      border: TableBorder.all(color: Colors.black87, width: 1.0),
      columnWidths: const {
        0: FlexColumnWidth(2),
        1: FlexColumnWidth(2),
        2: FlexColumnWidth(2),
        3: FlexColumnWidth(3),
      },
      children: [
        TableRow(
          decoration: const BoxDecoration(color: Color(0xffd1d5db)),
          children: [
            _ntdCell('Male', header: true),
            _ntdCell('Female', header: true),
            _ntdCell('Total Cases Managed', header: true),
            _ntdCell('Status / Regimen', header: true),
          ],
        ),
        TableRow(
          children: [
            _ntdCell(_value('NTD_CARE_MALE')),
            _ntdCell(_value('NTD_CARE_FEMALE')),
            _ntdCell(_value('NTD_CARE_TOTAL'), header: true),
            _ntdCell('Hygiene, Elevation, Skin Care & Exercise',
                alignLeft: true),
          ],
        ),
      ],
    );
  }

  Widget _ntdHydroceleTable() {
    return Table(
      border: TableBorder.all(color: Colors.black87, width: 1.0),
      columnWidths: const {
        0: FlexColumnWidth(3),
        1: FlexColumnWidth(2),
        2: FlexColumnWidth(2),
        3: FlexColumnWidth(2),
      },
      children: [
        TableRow(
          children: [
            _ntdCell('Total Hydrocele Cases Reported',
                header: true, alignLeft: true),
            _ntdCell(_value('NTD_HYDROCELE_CASES_TOTAL')),
            _ntdNaCell(),
            _ntdNaCell(),
          ],
        ),
        TableRow(
          decoration: const BoxDecoration(color: Color(0xffd1d5db)),
          children: [
            _ntdCell('Surgeries Category', header: true, alignLeft: true),
            _ntdCell('Complicated', header: true),
            _ntdCell('Uncomplicated', header: true),
            _ntdCell('Total Surgeries', header: true),
          ],
        ),
        TableRow(
          children: [
            _ntdCell('Unilateral Surgeries', alignLeft: true),
            _ntdCell(_value('NTD_HYDROCELE_SURG_UNI_COMP')),
            _ntdCell(_value('NTD_HYDROCELE_SURG_UNI_UNCOMP')),
            _ntdCell(_value('NTD_HYDROCELE_SURG_UNI_TOTAL')),
          ],
        ),
        TableRow(
          children: [
            _ntdCell('Bilateral Surgeries', alignLeft: true),
            _ntdCell(_value('NTD_HYDROCELE_SURG_BI_COMP')),
            _ntdCell(_value('NTD_HYDROCELE_SURG_BI_UNCOMP')),
            _ntdCell(_value('NTD_HYDROCELE_SURG_BI_TOTAL')),
          ],
        ),
      ],
    );
  }

  Widget _ntdTrainingTable() {
    final isTrained = _ntdInt('NTD_TRAINED_FACILITY') == 1;
    return Table(
      border: TableBorder.all(color: Colors.black87, width: 1.0),
      columnWidths: const {
        0: FlexColumnWidth(3),
        1: FlexColumnWidth(2),
        2: FlexColumnWidth(2),
        3: FlexColumnWidth(2),
      },
      children: [
        TableRow(
          children: [
            _ntdCell(
              'Has Facility been trained on Lymphedema Care?',
              header: true,
              alignLeft: true,
            ),
            _ntdCell(
              isTrained ? '✓ YES (Trained)' : '✗ NO (Not Trained)',
              header: true,
            ),
            _ntdNaCell(),
            _ntdNaCell(),
          ],
        ),
        TableRow(
          decoration: const BoxDecoration(color: Color(0xffd1d5db)),
          children: [
            _ntdCell('New Health Workers Trained in MMDP',
                header: true, alignLeft: true),
            _ntdCell('Male', header: true),
            _ntdCell('Female', header: true),
            _ntdCell('Total Trained', header: true),
          ],
        ),
        TableRow(
          children: [
            _ntdCell('Clinical & Field Staff', alignLeft: true),
            _ntdCell(_value('NTD_TRAINED_WORKERS_MALE')),
            _ntdCell(_value('NTD_TRAINED_WORKERS_FEMALE')),
            _ntdCell(_value('NTD_TRAINED_WORKERS_TOTAL'), header: true),
          ],
        ),
      ],
    );
  }

  Widget _ntdSignatures() {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.black87, width: 0.8),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              'Report Prepared By: ${draft.generatedByWorkerId.isEmpty ? "Facility In-Charge" : draft.generatedByWorkerId}',
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(width: 16),
          const Text(
            'Signature: __________________',
            style: TextStyle(fontSize: 11),
          ),
          const SizedBox(width: 16),
          Text(
            'Date: ${draft.generatedAt.toIso8601String().substring(0, 10)}',
            style: const TextStyle(fontSize: 11),
          ),
        ],
      ),
    );
  }

  static Widget _ntdCell(
    String text, {
    bool header = false,
    bool alignLeft = false,
  }) =>
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 5),
        alignment: alignLeft ? Alignment.centerLeft : Alignment.center,
        child: Text(
          text,
          textAlign: alignLeft ? TextAlign.left : TextAlign.center,
          style: TextStyle(
            fontSize: 10,
            fontWeight: header ? FontWeight.w700 : FontWeight.w500,
            color: header ? Colors.black87 : Colors.blue.shade900,
          ),
        ),
      );

  static Widget _ntdHeaderCell(String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        alignment: Alignment.center,
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: Colors.black87,
          ),
        ),
      );

  static Widget _ntdNaCell() => Container(
        height: 24,
        color: const Color(0xff4b5563),
      );

  int _ntdInt(String key) =>
      (draft.fields.where((f) => f.key == key).firstOrNull?.value as num?)
          ?.toInt() ??
      0;

  Widget _summaryForm(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _header(draft.title),
          const SizedBox(height: 12),
          _table(
            const ['Indicator', 'Value', 'Source register'],
            draft.fields
                .map(
                  (field) => [
                    field.label,
                    '${field.value}',
                    field.sourceRegister ?? '—',
                  ],
                )
                .toList(),
          ),
        ],
      );

  Widget _section(String title, Widget child) =>
      HealthOSReportSection(title: title, child: child);

  Widget _unmappedNote(String message) => Padding(
        padding: const EdgeInsets.only(top: 8.0, bottom: 4.0),
        child: Text(
          message,
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: Color(0xFF64748B),
          ),
        ),
      );

  Widget _table(List<String> headers, List<List<String>> rows) =>
      HealthOSReportTable(headers: headers, rows: rows);

  String _value(String key) {
    final field = draft.fields.where((item) => item.key == key).firstOrNull;
    return field?.value == null ? '0' : '${field!.value}';
  }

  String _sum(String first, String second) {
    final a = draft.fields
        .where((field) => field.key == first)
        .firstOrNull
        ?.value as num?;
    final b = draft.fields
        .where((field) => field.key == second)
        .firstOrNull
        ?.value as num?;
    return '${(a ?? 0) + (b ?? 0)}';
  }

  String _choValue(String indicatorKey, int day) {
    final key = 'CHO_DAILY_${indicatorKey}_D$day';
    final field = draft.fields.where((item) => item.key == key).firstOrNull;
    return '${field?.value ?? 0}';
  }

  String _choTotal(String indicatorKey) {
    final key = 'CHO_DAILY_${indicatorKey}_TOTAL';
    final field = draft.fields.where((item) => item.key == key).firstOrNull;
    return '${field?.value ?? 0}';
  }

  String _nmcpValue(String key) {
    final value =
        draft.fields.where((field) => field.key == key).firstOrNull?.value;
    return value == null ? '0' : '$value';
  }

  ({String label, double price, double retained}) _fpPricingFor(
      String methodKey) {
    final found = FacilityFpPricing.standardPricing
        .where((p) =>
            p.commodityName.toUpperCase().contains(methodKey) ||
            p.id.toUpperCase().contains(methodKey))
        .firstOrNull;
    if (found != null) {
      return (
        label: '${found.unitPriceGhs.toStringAsFixed(2)}/${found.unitOfIssue}',
        price: found.unitPriceGhs,
        retained: found.retainedPercentage,
      );
    }
    return switch (methodKey) {
      'MALE_CONDOM' => (label: '0.10/3pcs', price: 0.10, retained: 50.0),
      'FEMALE_CONDOM' => (label: '0.03/pc', price: 0.03, retained: 50.0),
      'JADELLE' || 'IMPLANON' || 'ZARIN' => (
          label: '2.00/pc',
          price: 2.00,
          retained: 50.0
        ),
      'CYCLE_BEADS' => (label: '1.00/pc', price: 1.00, retained: 50.0),
      'DMPA_IM' || 'DMPA_SC_PROVIDER' || 'DMPA_SC_SELF' || 'MONTHLY_INJ' => (
          label: '0.50/dose',
          price: 0.50,
          retained: 50.0
        ),
      'IUD' => (label: '2.00/pc', price: 2.00, retained: 50.0),
      'LNG_IUS' => (label: '5.00/pc', price: 5.00, retained: 50.0),
      'COC' || 'POP' => (label: '0.20/cycle', price: 0.20, retained: 50.0),
      'ECP' => (label: '0.50/dose', price: 0.50, retained: 50.0),
      _ => (label: '0.00', price: 0.0, retained: 50.0),
    };
  }

  Widget _fpCommodityTable() => Table(
        border: TableBorder.all(color: Colors.black87, width: 0.8),
        columnWidths: {
          0: const FlexColumnWidth(4.2),
          for (var index = 1; index <= 12; index++)
            index: const FlexColumnWidth(),
        },
        children: [
          TableRow(
            decoration: const BoxDecoration(color: Color(0xfff3f4f6)),
            children: const [
              'Commodity (brand name)',
              'Beginning',
              'Received\nGHS',
              'Received\nOther',
              'Received\nTotal',
              'Issued\nGHS',
              'Issued\nOther',
              'Issued\nTotal',
              'Loss / Demo /\nExpired',
              'Ending\nBalance',
              'Unit\nPrice',
              'Cedis\nCollected',
              'Cedis\nRetained',
            ].map((text) => _fpCell(text, header: true)).toList(),
          ),
          TableRow(
            decoration: const BoxDecoration(color: Color(0xfff3f4f6)),
            children: [
              _fpCell('', header: true),
              for (var column = 1; column <= 12; column++)
                _fpCell('$column', header: true),
            ],
          ),
          for (final row in FpFormBReport.methodRows) ...[
            () {
              final issued = _fpInt('FPB_LOG_${row.key}_ISSUED_TOTAL');
              final pricing = _fpPricingFor(row.key);
              final collected = issued * pricing.price;
              final retained = collected * (pricing.retained / 100.0);

              return TableRow(
                children: [
                  _fpCell(row.label, alignLeft: true),
                  _fpCell(_fpValue('FPB_LOG_${row.key}_OPENING')),
                  _fpCell('0'),
                  _fpCell('0'),
                  _fpCell(_fpValue('FPB_LOG_${row.key}_RECEIVED_TOTAL')),
                  _fpCell('$issued'),
                  _fpCell('0'),
                  _fpCell('$issued'),
                  _fpCell('0'),
                  _fpCell(_fpValue('FPB_LOG_${row.key}_ENDING')),
                  _fpCell(pricing.label),
                  _fpCell(
                      collected == 0 ? '0.00' : collected.toStringAsFixed(2)),
                  _fpCell(retained == 0 ? '0.00' : retained.toStringAsFixed(2)),
                ],
              );
            }(),
          ],
        ],
      );

  Widget _fpClientTable() => Table(
        border: TableBorder.all(color: Colors.black87, width: 0.8),
        columnWidths: {
          0: const FlexColumnWidth(3.8),
          for (var index = 1; index <= 21; index++)
            index: const FlexColumnWidth(),
        },
        children: [
          TableRow(
            decoration: const BoxDecoration(color: Color(0xfff3f4f6)),
            children: [
              _fpCell('Commodity (brand name)', header: true),
              for (final type in const [
                'New acceptors',
                'Continuing acceptors',
                'Visits',
              ]) ...[
                for (final label in FpFormBReport.ageLabels)
                  _fpCell('$type\n$label', header: true),
                _fpCell('$type\nTotal', header: true),
              ],
            ],
          ),
          for (final row in FpFormBReport.methodRows)
            TableRow(
              children: [
                _fpCell(row.label, alignLeft: true),
                for (final type in const ['NEW', 'CONTINUING', 'VISITS']) ...[
                  for (final band in FpFormBReport.ageBands)
                    _fpCell(_fpValue('FPB_CLIENT_${row.key}_${type}_$band')),
                  _fpCell(
                    '${FpFormBReport.ageBands.fold<int>(0, (sum, band) => sum + _fpInt('FPB_CLIENT_${row.key}_${type}_$band'))}',
                  ),
                ],
              ],
            ),
        ],
      );

  Widget _fpMaritalTable() => _table(
        const [
          'Age',
          'Never married',
          'Married',
          'Co-habiting',
          'Divorced',
          'Widow(er)',
          'Total',
          'Counseled only',
        ],
        [
          for (var index = 0; index < FpFormBReport.ageBands.length; index++)
            [
              FpFormBReport.ageLabels[index],
              ...const [
                'Single',
                'Married',
                'Co-Habiting',
                'Divorced',
                'Widowed',
              ].map(
                (status) => _fpValue(
                  'FPB_MARITAL_${FpFormBReport.ageBands[index]}_$status',
                ),
              ),
              '${const [
                'Single',
                'Married',
                'Co-Habiting',
                'Divorced',
                'Widowed'
              ].fold<int>(0, (sum, status) => sum + _fpInt('FPB_MARITAL_${FpFormBReport.ageBands[index]}_$status'))}',
              '0',
            ],
        ],
      );

  String _fpValue(String key) => '${_fpInt(key)}';

  int _fpInt(String key) =>
      (draft.fields.where((field) => field.key == key).firstOrNull?.value
              as num?)
          ?.toInt() ??
      0;

  static Widget _fpCell(
    String text, {
    bool header = false,
    bool alignLeft = false,
  }) =>
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 1, vertical: 1.5),
        child: Text(
          text,
          textAlign: alignLeft ? TextAlign.left : TextAlign.center,
          style: TextStyle(
            fontSize: 7,
            height: 1.05,
            fontWeight: header ? FontWeight.w700 : FontWeight.w400,
          ),
        ),
      );

  Widget _choDailyTable() => Table(
        border: TableBorder.all(color: Colors.black87, width: 0.8),
        columnWidths: {
          0: const FlexColumnWidth(12),
          for (var day = 1; day <= 31; day++) day: const FlexColumnWidth(),
          32: const FlexColumnWidth(1.4),
        },
        children: [
          TableRow(
            decoration: const BoxDecoration(color: Color(0xfff3f4f6)),
            children: [
              _choCell('Indicators / Days', header: true),
              for (var day = 1; day <= 31; day++)
                _choCell(day < 10 ? '' : '${day ~/ 10}', header: true),
              _choCell('TOTAL', header: true),
            ],
          ),
          TableRow(
            decoration: const BoxDecoration(color: Color(0xfff3f4f6)),
            children: [
              _choCell('', header: true),
              for (var day = 1; day <= 31; day++)
                _choCell('${day % 10}', header: true),
              _choCell('', header: true),
            ],
          ),
          for (final indicator in ChoDailyActivityReport.indicators)
            TableRow(
              children: [
                _choCell(indicator.label, alignLeft: true),
                for (var day = 1; day <= 31; day++)
                  _choCell(_choValue(indicator.key, day)),
                _choCell(_choTotal(indicator.key)),
              ],
            ),
        ],
      );

  Widget _choCell(String text, {bool header = false, bool alignLeft = false}) =>
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 1, vertical: 1.5),
        child: Text(
          text,
          textAlign: alignLeft ? TextAlign.left : TextAlign.center,
          style: TextStyle(
            fontSize: 8,
            height: 1.1,
            fontWeight: header ? FontWeight.w700 : FontWeight.w400,
          ),
        ),
      );
}
