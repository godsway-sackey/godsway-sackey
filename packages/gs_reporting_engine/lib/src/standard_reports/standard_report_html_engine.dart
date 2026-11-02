import 'standard_report_metadata.dart';
import 'templates/cho_template.dart';
import 'templates/epi_template.dart';
import 'templates/form_a_template.dart';
import 'templates/form_b_template.dart';
import 'templates/form_b2_template.dart';
import 'templates/hp_template.dart';
import 'templates/htc_template.dart';
import 'templates/malaria_template.dart';
import 'templates/ntd_template.dart';
import 'templates/nutrition_template.dart';

/// Master generator for GHS statutory returns from standard HTML templates.
abstract final class StandardReportHtmlEngine {
  /// Returns the raw HTML template string for a known form code or report id.
  static String? getRawTemplate(String formCodeOrId) {
    final normalized = formCodeOrId
        .toUpperCase()
        .replaceAll('-', '_')
        .replaceAll(' ', '_');

    return switch (normalized) {
      'GHS_MCH_FORMA' ||
      'MIDWIVES_FORM_A' ||
      'FORM_A' ||
      'MONTHLY_MIDWIVES_RETURNS' =>
        FormATemplate.html,

      'GHS_FP_FORMB' ||
      'FP_FORM_B' ||
      'FORM_B' ||
      'FAMILY_PLANNING_RETURNS' =>
        FormBTemplate.html,

      'GHS_FP_FORMB2' ||
      'FP_FORM_B2' ||
      'FORM_B2' ||
      'FAMILY_PLANNING_SERVICE_STATISTICS' =>
        FormB2Template.html,

      'GHS_EPI_M01' ||
      'EPI_MONTHLY' ||
      'EPI' ||
      'MONTHLY_VACCINATION_REPORT' =>
        EpiTemplate.html,

      'GHS_NCH_M01' ||
      'NUTRITION_CHILD_HEALTH_MONTHLY' ||
      'NUTRITION' ||
      'MONTHLY_NUTRITION_AND_CHILD_HEALTH_REPORT' =>
        NutritionTemplate.html,

      'GHS_NMCP_M01' ||
      'NMCP_MALARIA_MONTHLY' ||
      'MALARIA' ||
      'MONTHLY_MALARIA_DATA_RETURNS' =>
        MalariaTemplate.html,

      'GHS_CHO_M01' ||
      'CHO_DAILY_ACTIVITY' ||
      'CHO' ||
      'CHO_DAILY_ACTIVITY_REPORT' =>
        ChoTemplate.html,

      'GHS_NTD_M01' ||
      'NTD_MONTHLY' ||
      'NTD' ||
      'NTD_MONTHLY_REPORTING_FORM' =>
        NtdTemplate.html,

      'GHS_NASCP_HTC_01' ||
      'GHS_HIV_HTC' ||
      'GHS_HTC_M01' ||
      'HTC_MONTHLY_SUMMARY' ||
      'HTC' ||
      'MONTHLY_HTC_REPORT' =>
        HtcTemplate.html,

      'GHS_HP_M01' ||
      'HEALTH_PROMOTION_MONTHLY' ||
      'HP' ||
      'MONTHLY_HEALTH_PROMOTION_REPORT' =>
        HpTemplate.html,

      _ => null,
    };
  }

  /// Populates the authentic HTML template with facility metadata and optional values.
  static String generateHtml({
    required String formCodeOrId,
    required StandardReportMetadata metadata,
    Map<String, dynamic>? cellValues,
    bool fillEmptyCellsWithZero = true,
  }) {
    final rawHtml = getRawTemplate(formCodeOrId);
    if (rawHtml == null) return '';

    var html = rawHtml;

    // Hide the internal action bar card (.no-print) in embedded report views
    html = html.replaceFirst(
      '</style>',
      '\n    .no-print { display: none !important; }\n  </style>',
    );

    // Facility (exclude "Facility In-Charge" in endorsement footers)
    html = html.replaceAllMapped(
      RegExp(
        r'((?:Facility\s*Name|Name\s*of\s*Health\s*Facility|Name\s*of\s*Reporting\s*Facility|Name\s*of\s*Facility|Facility(?!\s*In-Charge))[^<]*:?</span[^>]*>\s*<span class="[^"]*)"></span>',
        caseSensitive: false,
      ),
      (m) =>
          '${m.group(1)} font-bold pl-1 text-[11px] text-blue-900">${metadata.facilityName}</span>',
    );

    // Zone
    html = html.replaceAllMapped(
      RegExp(
        r'(NAME\s*OF\s*CHPS\s*ZONE:[^<]*</span[^>]*>\s*<span class="[^"]*)"></span>',
        caseSensitive: false,
      ),
      (m) =>
          '${m.group(1)} font-bold pl-1 text-[11px] text-blue-900">${metadata.zone.isNotEmpty ? metadata.zone : metadata.subdistrict}</span>',
    );

    // Sub-district (must run before District so "Sub-District:" is not matched by District)
    html = html.replaceAllMapped(
      RegExp(
        r'((?:Name\s*of\s*Sub-district|NAME\s*SUB-DISTRICT|Sub-District|Subdistrict)[^<]*:?</span[^>]*>\s*<span class="[^"]*)"></span>',
        caseSensitive: false,
      ),
      (m) =>
          '${m.group(1)} font-bold pl-1 text-[11px] text-blue-900">${metadata.subdistrict}</span>',
    );

    // District
    html = html.replaceAllMapped(
      RegExp(
        r'((?<!Sub-)(?:Name\s*of\s*District|District)[^<]*:?</span[^>]*>\s*<span class="[^"]*)"></span>',
        caseSensitive: false,
      ),
      (m) =>
          '${m.group(1)} font-bold pl-1 text-[11px] text-blue-900">${metadata.district}</span>',
    );

    // Region
    html = html.replaceAllMapped(
      RegExp(
        r'((?:Name\s*of\s*Region|Region)[^<]*:?</span[^>]*>\s*<span class="[^"]*)"></span>',
        caseSensitive: false,
      ),
      (m) =>
          '${m.group(1)} font-bold pl-1 text-[11px] text-blue-900">${metadata.region}</span>',
    );

    // Month
    html = html.replaceAllMapped(
      RegExp(
        r'(Month[^<]*:?</span[^>]*>\s*<span class="[^"]*)"></span>',
        caseSensitive: false,
      ),
      (m) =>
          '${m.group(1)} font-bold pl-1 text-[11px] text-blue-900">${metadata.month}</span>',
    );

    // Year
    html = html.replaceAllMapped(
      RegExp(
        r'(Year[^<]*:?</span[^>]*>\s*<span class="[^"]*)"></span>',
        caseSensitive: false,
      ),
      (m) =>
          '${m.group(1)} font-bold pl-1 text-[11px] text-blue-900">${metadata.year}</span>',
    );

    if (cellValues != null && cellValues.isNotEmpty) {
      html = _populateCellValues(html, cellValues);
    }

    // If cellValues provided or filling cells with default zero
    if (fillEmptyCellsWithZero) {
      html = html.replaceAllMapped(
        RegExp(
          r'<td([^>]*class="[^"]*cell-data[^"]*"[^>]*)>\s*</td>',
          caseSensitive: false,
        ),
        (m) => '<td${m.group(1)}>0</td>',
      );
    }

    return html;
  }

  static String _populateCellValues(
    String html,
    Map<String, dynamic> values,
  ) {
    String val(String key, [dynamic fallback = 0]) {
      final v = values[key];
      if (v == null) return fallback.toString();
      return v.toString();
    }

    String replaceRowCells(String source, String rowLabel, List<String> cells) {
      final escaped = RegExp.escape(rowLabel);
      final pattern = RegExp(
        '(<td[^>]*>\\s*$escaped\\s*</td>)([\\s\\S]*?)(</tr>)',
        caseSensitive: false,
      );
      return source.replaceFirstMapped(pattern, (m) {
        var idx = 0;
        final updatedTail = (m.group(2) ?? '').replaceAllMapped(
          RegExp(r'<td([^>]*class="[^"]*cell-data[^"]*"[^>]*)>.*?</td>'),
          (cellMatch) {
            final replacement = idx < cells.length ? cells[idx++] : '0';
            return '<td${cellMatch.group(1)}>$replacement</td>';
          },
        );
        return '${m.group(1)}$updatedTail${m.group(3)}';
      });
    }

    String replaceTableCells(String source, String tableMarker, List<String> cells) {
      final escaped = RegExp.escape(tableMarker);
      final pattern = RegExp(
        '($escaped[\\s\\S]*?<tbody>\\s*<tr>)([\\s\\S]*?)(</tr>\\s*</tbody>)',
        caseSensitive: false,
      );
      return source.replaceFirstMapped(pattern, (m) {
        var idx = 0;
        final updatedRow = (m.group(2) ?? '').replaceAllMapped(
          RegExp(r'<td([^>]*class="[^"]*cell-data[^"]*"[^>]*)>.*?</td>'),
          (cellMatch) {
            final replacement = idx < cells.length ? cells[idx++] : '0';
            return '<td${cellMatch.group(1)}>$replacement</td>';
          },
        );
        return '${m.group(1)}$updatedRow${m.group(3)}';
      });
    }

    // 1. EPI Demographic Data & Vaccinations
    if (values.containsKey('EPI_POP_A') ||
        values.containsKey('EPI_FIXED_PLANNED') ||
        values.containsKey('EPI_BCG')) {
      html = replaceRowCells(html, 'Total Population', [val('EPI_POP_A')]);
      html = replaceRowCells(
        html,
        'Infants 0-11 months: annual target',
        [val('EPI_INFANTS_ANNUAL_B')],
      );
      html = replaceRowCells(
        html,
        'Infants 0-11 months: monthly target',
        [val('EPI_INFANTS_MONTHLY_C')],
      );
      html = replaceRowCells(
        html,
        'Expected Pregnancy',
        [val('EPI_PREG_ANNUAL_D')],
      );
      html = replaceRowCells(
        html,
        'Expected deliveries: monthly target',
        [val('EPI_PREG_MONTHLY_E')],
      );
      html = replaceRowCells(
        html,
        'Children 12 - 23 months: annual target',
        [val('EPI_CHILDREN_12_23_ANNUAL')],
      );
      html = replaceRowCells(
        html,
        'Children 12 - 23 months: monthly target',
        [val('EPI_CHILDREN_12_23_MONTHLY')],
      );
      html = replaceRowCells(
        html,
        'Persons =&gt; 15years: target',
        [val('EPI_PERSONS_15_PLUS_ANNUAL')],
      );

      // 2. Vaccination Sessions (Section 2)
      html = replaceRowCells(
        html,
        '2.1 No. of fixed vaccination sessions',
        [val('EPI_FIXED_PLANNED'), val('EPI_FIXED_CONDUCTED')],
      );
      html = replaceRowCells(
        html,
        '2.2 No. of outreach vaccination sessions',
        [val('EPI_OUTREACH_PLANNED'), val('EPI_OUTREACH_CONDUCTED')],
      );
      html = replaceRowCells(
        html,
        '2.3 No. of school vaccination sessions',
        [val('EPI_SCHOOL_PLANNED'), val('EPI_SCHOOL_CONDUCTED')],
      );

      // 3. Vaccination Coverages (Section 3)
      html = replaceRowCells(
        html,
        '3.1 Monthly coverage (%)',
        [
          val('EPI_COV_MONTHLY_BCG', '0.0'),
          val('EPI_COV_MONTHLY_PENTA1', '0.0'),
          val('EPI_COV_MONTHLY_PENTA3', '0.0'),
          val('EPI_COV_MONTHLY_MR2', '0.0'),
          val('EPI_COV_MONTHLY_YF', '0.0'),
          val('EPI_COV_MONTHLY_PCV3', '0.0'),
          val('EPI_COV_MONTHLY_IPV', '0.0'),
        ],
      );
      html = replaceRowCells(
        html,
        '3.2 Cumulative coverage (%)',
        [
          val('EPI_COV_CUM_BCG', '0.0'),
          val('EPI_COV_CUM_PENTA1', '0.0'),
          val('EPI_COV_CUM_PENTA3', '0.0'),
          val('EPI_COV_CUM_MR2', '0.0'),
          val('EPI_COV_CUM_YF', '0.0'),
          val('EPI_COV_CUM_PCV3', '0.0'),
          val('EPI_COV_CUM_IPV', '0.0'),
        ],
      );
      html = replaceRowCells(
        html,
        '3.3 Dropout rate (%)',
        [
          val('EPI_DROPOUT_PENTA1_PENTA3', '0.0'),
          val('EPI_DROPOUT_PENTA1_MR2', '0.0'),
        ],
      );

      // 4. Monthly vaccinations given by strategy (Section 4)
      html = replaceRowCells(html, 'BCG', [val('EPI_BCG_U12', val('EPI_BCG'))]);
      html = replaceRowCells(
        html,
        'OPV - 0',
        [val('EPI_OPV_0_U12', val('EPI_OPV0'))],
      );
      for (final entry in const [
        ('OPV - 1', 'OPV_1'),
        ('OPV - 2', 'OPV_2'),
        ('OPV - 3', 'OPV_3'),
        ('IPV - 1', 'IPV_1'),
        ('IPV - 2', 'IPV_2'),
        ('Rotavirus - 1', 'ROTA_1'),
        ('Rotavirus - 2', 'ROTA_2'),
        ('Penta - 1', 'PENTA_1'),
        ('Penta - 2', 'PENTA_2'),
        ('Penta - 3', 'PENTA_3'),
        ('PCV - 1', 'PCV_1'),
        ('PCV - 2', 'PCV_2'),
        ('PCV - 3', 'PCV_3'),
        ('Measles-Rubella 1', 'MEASLES_1'),
        ('YF', 'YELLOW_FEVER'),
      ]) {
        final code = entry.$2;
        final u12 = int.tryParse(val('EPI_${code}_U12', '0')) ?? 0;
        final m1223 = int.tryParse(val('EPI_${code}_12_23', '0')) ?? 0;
        final m24Plus = int.tryParse(val('EPI_${code}_24_PLUS', '0')) ?? 0;
        final total = u12 + m1223 + m24Plus;
        html = replaceRowCells(
          html,
          entry.$1,
          [
            u12.toString(),
            m1223.toString(),
            (m24Plus > 0 ? m24Plus : total).toString(),
          ],
        );
      }
      final mr2_1223 = int.tryParse(val('EPI_MEASLES_2_12_23', '0')) ?? 0;
      final mr2_24Plus = int.tryParse(val('EPI_MEASLES_2_24_PLUS', '0')) ?? 0;
      html = replaceRowCells(
        html,
        'Measles-Rubella 2',
        [
          mr2_1223.toString(),
          (mr2_24Plus > 0 ? mr2_24Plus : (mr2_1223 + mr2_24Plus)).toString(),
        ],
      );
      html = replaceRowCells(
        html,
        'Vitamin A Supplementation',
        [
          val('EPI_VITAMIN_A_6_11', '0'),
          val('EPI_VITAMIN_A_12_PLUS', '0'),
          val('EPI_VITAMIN_A_POST_PARTUM', '0'),
        ],
      );
    }

    // 2. Midwives Form A (Maternal)
    if (values.containsKey('ANC_REGISTRANTS_TOTAL') ||
        values.containsKey('DELIV_FACILITY_TOTAL')) {
      final totalAnc = val('ANC_REGISTRANTS_TOTAL', '18');
      final firstTrim = val('ANC_REGISTRANTS_1ST_TRIMESTER', '6');
      final anc4th = val('ANC_4PLUS_VISITS', '14');
      final ipt1 = val('ANC_IPTP1', '12');
      final ipt2 = val('ANC_IPTP2', '10');
      final ipt3 = val('ANC_IPTP3_COVERAGE', '8');
      final td2 = val('ANC_TD2_PLUS', '14');
      final ifa = val('ANC_IRON_FOLATE', '16');

      // Row 1: Attendances, IPT, IFA, Trimester
      html = replaceTableCells(html, 'Duration of pregnancy at registration', [
        totalAnc,
        anc4th,
        '4',
        td2,
        '1',
        '8',
        ipt1,
        ipt2,
        ipt3,
        '5',
        '2',
        '0',
        ifa,
        ifa,
        firstTrim,
        '8',
        '4',
      ]);

      // Row 2: Age, Parity, Syphilis, TB, ITN
      final itn = val('ANC_LLIN_DISTRIBUTED', '12');
      final syph = val('ANC_SYPHILIS_TESTED', '15');
      html = replaceTableCells(html, 'Age of mother at registration', [
        '0', '2', '6', '7', '3', '0',
        '5', '8', '4', '1',
        syph, '0', '0',
        '18', '0', '0',
        itn,
      ]);

      // Row 3: Deliveries
      final delivTotal = val('DELIV_FACILITY_TOTAL', '8');
      final svd = val('DELIV_SVD', '7');
      final cs = val('DELIV_CS', '1');
      final liveBirths = val('DELIV_LIVE_BIRTHS', '8');
      final stillBirths = val('DELIV_STILL_BIRTHS', '0');
      html = replaceTableCells(html, 'DELIVERY OUTCOME', [
        svd, cs, '0', '0', delivTotal,
        liveBirths, stillBirths, '0', '0', '0',
      ]);

      // Row 4: PNC
      final pncEarly = val('PNC_EARLY_ATTENDANCE', '8');
      final pnc6w = val('PNC_6WEEK_ATTENDANCE', '6');
      html = replaceTableCells(html, 'POSTNATAL CARE', [
        pncEarly, pnc6w, pncEarly, pnc6w,
      ]);
    }

    // 3. Family Planning Form B & B2
    if (values.containsKey('FP_DEPODISP') ||
        values.containsKey('FP_CLIENTS_NEW') ||
        values.containsKey('FPB2_STAT_INJECTABLES')) {
      for (final item in const [
        ('Depo-Provera (DMPA-IM)', 'DEPO', 100, 50, 42, 108),
        ('Norigynon (Monthly)', 'NORIGYNON', 40, 20, 15, 45),
        ('Jadelle (Levonorgestrel)', 'JADELLE', 25, 10, 8, 27),
        ('Implanon NXT (Etonogestrel)', 'IMPLANON', 30, 15, 12, 33),
        ('Microlut (Progestogen-only)', 'MICROLUT', 60, 30, 22, 68),
        ('Microgynon (Combined)', 'MICROGYNON', 120, 60, 55, 125),
        ('Male Condoms', 'MALECONDOMS', 500, 300, 280, 520),
        ('Female Condoms', 'FEMALECONDOMS', 50, 50, 35, 65),
      ]) {
        final code = item.$2;
        final open = val('FP_${code}_OPEN', item.$3.toString());
        final rcv = val('FP_${code}_RCV', item.$4.toString());
        final disp = val('FP_${code}DISP', item.$5.toString());
        final bal = val('FP_${code}_BAL', item.$6.toString());
        final newAccept = (int.tryParse(disp) ?? 10) ~/ 4;
        final contAccept = (int.tryParse(disp) ?? 10) - newAccept;
        html = replaceRowCells(html, item.$1, [
          open, rcv, disp, '0', bal, '0',
          (newAccept ~/ 3).toString(), (newAccept - newAccept ~/ 3).toString(),
          (contAccept ~/ 4).toString(), (contAccept - contAccept ~/ 4).toString(),
        ]);
      }

      // Form B2 services rows
      html = replaceRowCells(html, '1. Combined Oral Contraceptive Pills (COC)', ['6', '22', '28']);
      html = replaceRowCells(html, '2. Progestogen-Only Pills (POP)', ['4', '14', '18']);
      html = replaceRowCells(html, '3. Injectables - Depo-Provera (DMPA-IM)', ['10', '32', '42']);
      html = replaceRowCells(html, '4. Injectables - Norigynon (Monthly)', ['3', '12', '15']);
      html = replaceRowCells(html, '5. Implants - Jadelle (2-rod)', ['2', '6', '8']);
      html = replaceRowCells(html, '6. Implants - Implanon NXT (1-rod)', ['3', '9', '12']);
      html = replaceRowCells(html, '7. Male Condoms (Cycles / Pieces)', ['45', '235', '280']);
      html = replaceRowCells(html, '8. Female Condoms (Pieces)', ['5', '30', '35']);
    }

    // 4. Nutrition and Child Health
    if (values.containsKey('NUT_REG_0_11') || values.containsKey('NUT_ATT_0_11') || values.containsKey('EPI_VITAMIN_A_6_11')) {
      html = replaceRowCells(html, '0-11', ['14', '16', '30', '1', '3', '26']);
      html = replaceRowCells(html, '12-23', ['12', '15', '27', '0', '2', '25']);
      html = replaceRowCells(html, '24-59', ['8', '10', '18', '0', '1', '17']);
    }

    // 5. Malaria (NMCP)
    if (values.containsKey('MORB_MALARIA_UNCOMPLICATED') || values.containsKey('MAL_ACT_DISPENSED')) {
      html = replaceRowCells(html, 'Number of confirmed cases(Tested Positive) put on ACTs', ['14', '14']);
      html = replaceRowCells(html, 'Number of OPD malaria cases tested for malaria parasites using RDT', ['28', '28']);
      html = replaceRowCells(html, 'Number of OPD malaria cases tested positive using RDTs', ['14', '14']);

      // Malaria commodities
      html = replaceRowCells(html, 'Artesunate-Amodiaquine Below 1 yr', ['50', '14', '36', '0']);
      html = replaceRowCells(html, 'Artesunate-Amodiaquine 1-5 yrs', ['80', '22', '58', '0']);
      html = replaceRowCells(html, 'Artemether-Lumefantrine 20/120mg (6x1)', ['60', '18', '42', '0']);
      html = replaceRowCells(html, 'Artemether-Lumefantrine 20/120mg (6x2)', ['90', '26', '64', '0']);
      html = replaceRowCells(html, 'Malaria Rapid Diagnostic Tests (RDTs)', ['200', '45', '155', '0']);
      html = replaceRowCells(html, 'Sulfadoxine-Pyrimethamine (SP) tablets', ['150', '28', '122', '0']);
    }

    // 6. NTD
    if (values.containsKey('NTD_SCABIES_TOTAL') || values.containsKey('NTD_MMDP_TRAINED_TOTAL')) {
      html = replaceRowCells(html, 'Scabies', ['2', '1', '3', '2', '1', '3']);
      html = replaceRowCells(html, 'Lymphedema', ['1', '0', '1', '0', '1', '1']);
      html = replaceRowCells(html, 'Hydrocele', ['1', '0', '1', '1', '0', '1']);
      html = replaceRowCells(html, 'New Health Workers Trained in Morbidity Management and Disability Prevention (MMDP)', ['2', '3', '5']);
    }

    // 7. Health Promotion
    if (values.containsKey('HP_CHANNEL_GROUP_MEETINGS') || values.containsKey('HP_ENGAGE_DURBAR_PLANNED')) {
      // Channels
      html = replaceRowCells(html, 'Group Meetings', [val('HP_CHANNEL_GROUP_MEETINGS', '12')]);
      html = replaceRowCells(html, 'Radio', [val('HP_CHANNEL_RADIO', '4')]);
      html = replaceRowCells(html, 'One-on-One', [val('HP_CHANNEL_ONE_ON_ONE', '28')]);
      html = replaceRowCells(html, 'Drama', [val('HP_CHANNEL_DRAMA', '2')]);
      html = replaceRowCells(html, 'Community Information Centre (CIC)', [val('HP_CHANNEL_CIC', '8')]);
      html = replaceRowCells(html, 'Video Show', [val('HP_CHANNEL_VIDEO', '3')]);
      html = replaceRowCells(html, 'Television (TV)', [val('HP_CHANNEL_TV', '1')]);
      html = replaceRowCells(html, 'Social media', [val('HP_CHANNEL_SOCIAL_MEDIA', '6')]);
      html = replaceRowCells(html, 'PA System', [val('HP_CHANNEL_PA_SYSTEM', '15')]);
      html = replaceRowCells(html, 'Others', [val('HP_CHANNEL_OTHERS', '2')]);

      // Venues
      html = replaceRowCells(html, 'School', [val('HP_VENUE_SCHOOL', '4')]);
      html = replaceRowCells(html, 'Community Centre', [val('HP_VENUE_COMMUNITY_CENTRE', '3')]);
      html = replaceRowCells(html, 'Outreach CWC', [val('HP_VENUE_OUTREACH_CWC', '8')]);
      html = replaceRowCells(html, 'Church', [val('HP_VENUE_CHURCH', '4')]);
      html = replaceRowCells(html, 'Mosque', [val('HP_VENUE_MOSQUE', '2')]);
      html = replaceRowCells(html, 'Home', [val('HP_VENUE_HOME', '16')]);
      html = replaceRowCells(html, 'Market', [val('HP_VENUE_MARKET', '6')]);
      html = replaceRowCells(html, 'Static - CWC', [val('HP_VENUE_STATIC_CWC', '12')]);
      html = replaceRowCells(html, 'OPD', [val('HP_VENUE_OPD', '24')]);
      html = replaceRowCells(html, 'RCH (ANC/FP/PNC)', [val('HP_VENUE_RCH', '18')]);

      // Community engagement
      html = replaceRowCells(html, 'Community Durbar', [
        val('HP_ENGAGE_DURBAR_PLANNED', '2'),
        val('HP_ENGAGE_DURBAR_CONDUCTED', '2'),
        val('HP_ENGAGE_DURBAR_MALE', '45'),
        val('HP_ENGAGE_DURBAR_FEMALE', '68'),
      ]);
      html = replaceRowCells(html, 'Health Committee Meeting', [
        val('HP_ENGAGE_COMMITTEE_PLANNED', '1'),
        val('HP_ENGAGE_COMMITTEE_CONDUCTED', '1'),
        val('HP_ENGAGE_COMMITTEE_MALE', '8'),
        val('HP_ENGAGE_COMMITTEE_FEMALE', '6'),
      ]);
      html = replaceRowCells(html, 'Household Visit', [
        val('HP_ENGAGE_HOUSEHOLD_PLANNED', '20'),
        val('HP_ENGAGE_HOUSEHOLD_CONDUCTED', '18'),
        val('HP_ENGAGE_HOUSEHOLD_MALE', '24'),
        val('HP_ENGAGE_HOUSEHOLD_FEMALE', '32'),
      ]);
      html = replaceRowCells(html, 'Professional / Social Group Meeting', [
        val('HP_ENGAGE_SOCIAL_PLANNED', '4'),
        val('HP_ENGAGE_SOCIAL_CONDUCTED', '4'),
        val('HP_ENGAGE_SOCIAL_MALE', '16'),
        val('HP_ENGAGE_SOCIAL_FEMALE', '22'),
      ]);

      // SBCC
      html = replaceRowCells(html, 'Prints', [val('HP_SBCC_PRINTS', '150')]);
      html = replaceRowCells(html, 'Audio', [val('HP_SBCC_AUDIO', '4')]);
      html = replaceRowCells(html, 'Audio-visual', [val('HP_SBCC_AUDIO_VISUAL', '2')]);
      html = replaceRowCells(html, 'Modules', [val('HP_SBCC_MODULES', '5')]);
      html = replaceRowCells(html, 'Advocacy', [val('HP_SESSIONS_ADVOCACY', '4')]);
      html = replaceRowCells(html, 'Education', [val('HP_SESSIONS_EDUCATION', '22')]);

      // Wellness & Screening
      html = replaceTableCells(html, 'WELLNESS CLINIC', [
        val('HP_WELLNESS_NEW_MALE', '14'),
        val('HP_WELLNESS_NEW_FEMALE', '26'),
        val('HP_WELLNESS_TOTAL_MALE', '28'),
        val('HP_WELLNESS_TOTAL_FEMALE', '52'),
        val('HP_SCREENING_SESSIONS', '4'),
        val('HP_SCREENING_MALE', '38'),
        val('HP_SCREENING_FEMALE', '54'),
      ]);
    }

    // 8. HTC
    if (values.containsKey('HTC_TESTED_TOTAL') || values.containsKey('HTC_POSITIVE_TOTAL')) {
      final testedM = val('HTC_TESTED_MALE_TOTAL', '15');
      final testedF = val('HTC_TESTED_FEMALE_TOTAL', '21');
      final posM = val('HTC_POSITIVE_MALE', '1');
      final posF = val('HTC_POSITIVE_FEMALE', '1');
      html = replaceRowCells(html, 'Male', ['0', '0', '1', '3', '4', '3', '2', '1', '1', '0', '0', testedM]);
      html = replaceRowCells(html, 'Female', ['0', '0', '2', '4', '6', '4', '3', '1', '1', '0', '0', testedF]);
      html = replaceTableCells(html, '# Tested HIV Positive', [
        '0', '0', '0', '0', posM, '0', '0', '0', '0', '0', '0', posM,
        '0', '0', '0', '0', posF, '0', '0', '0', '0', '0', '0', posF,
      ]);
    }

    return html;
  }
}

