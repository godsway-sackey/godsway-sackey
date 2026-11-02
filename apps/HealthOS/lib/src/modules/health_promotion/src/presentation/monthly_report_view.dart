import 'package:flutter/material.dart';
import '../models/health_promotion_models.dart';
import '../services/source_catalog.dart';
import '../services/health_promotion_store.dart';

/// Generates source-aligned 2-page A4 landscape HTML for the Monthly Health Promotion Return
class MonthlyHealthPromotionHtmlBuilder {
  static String build({
    required MonthlyHealthPromotionProjection projection,
  }) {
    final facilitySnapshot = projection.facilitySnapshot;
    final facilityName = facilitySnapshot['facilityName'] ?? '';
    final subdistrict = facilitySnapshot['subdistrict'] ?? '';
    final district = facilitySnapshot['district'] ?? '';
    final region = facilitySnapshot['region'] ?? '';
    final parts = projection.reportingMonth.split('-');
    final year = parts[0];
    final month = parts.length > 1 ? parts[1] : '';

    final buffer = StringBuffer();
    buffer
        .writeln('<!doctype html><html lang="en"><head><meta charset="utf-8">');
    buffer.writeln('<title>Monthly Health Promotion Return</title>');
    buffer.writeln('''<style>
@page { size: A4 landscape; margin: 6mm; }
* { box-sizing: border-box; }
body { font: 9px Arial, sans-serif; color: #111; background: white; margin: 0; }
.page { break-after: page; page-break-after: always; width: 100%; margin-bottom: 20px; }
.page:last-child { break-after: auto; page-break-after: auto; }
h1 { font-size: 13px; text-align: center; margin: 4px 0 8px; font-weight: bold; }
h2 { font-size: 10px; margin: 6px 0 4px; font-weight: bold; }
.meta { display: grid; grid-template-columns: repeat(3, 1fr); gap: 4px; font-size: 9px; margin-bottom: 6px; }
.meta b { border-bottom: 1px dotted #333; padding: 1px 4px; }
table { border-collapse: collapse; width: 100%; table-layout: fixed; font-size: 7.5px; }
td, th { border: 1px solid #444; padding: 2.5px 2px; vertical-align: middle; text-align: center; overflow-wrap: anywhere; }
th { background: #f3f4f6; font-weight: bold; }
td.topic, th.topic { text-align: left; width: 22%; white-space: normal; }
td.section { font-weight: bold; text-align: left; background: #e5e7eb; padding: 3px 4px; }
.discrepancy { background: #ffedd5; color: #c2410c; font-style: italic; }
.two { display: grid; grid-template-columns: 1fr 1fr; gap: 8px; margin-top: 8px; }
.twocol table { font-size: 7.5px; }
</style></head><body>''');

    // --- Page 1: Topic Matrix ---
    buffer.writeln('<section class="page">');
    buffer.writeln(
        '<h1>MONTHLY HEALTH WORKER REPORTING FORM FOR HEALTH PROMOTION ACTIVITIES — PAGE 1/2</h1>');
    buffer.writeln('<div class="meta">');
    buffer.writeln('<div>NAME OF HEALTH FACILITY: <b>$facilityName</b></div>');
    buffer.writeln('<div>SUB-DISTRICT: <b>$subdistrict</b></div>');
    buffer.writeln('<div>DISTRICT: <b>$district</b></div>');
    buffer.writeln('<div>REGION: <b>$region</b></div>');
    buffer.writeln('<div>MONTH: <b>$month</b></div>');
    buffer.writeln('<div>YEAR: <b>$year</b></div>');
    buffer.writeln('</div>');

    buffer.writeln('<table><thead><tr>');
    buffer.writeln('<th class="topic">Category of Health Topic</th>');
    buffer.writeln(
        '<th>Advocacy</th><th>Education</th><th>Pregnant</th><th>Nursing</th><th>Disability</th><th>Opinion Leaders</th><th>Others</th>');
    buffer.writeln(
        '<th>5-9 M</th><th>5-9 F</th><th>10-19 M</th><th>10-19 F</th><th>20-59 M</th><th>20-59 F</th><th>60+ M</th><th>60+ F</th>');
    buffer.writeln('</tr></thead><tbody>');

    for (final category in HealthPromotionSourceCatalog.categories) {
      final topics = HealthPromotionSourceCatalog.topicsForCategory(category);
      if (topics.isEmpty) continue;

      buffer
          .writeln('<tr><td class="section" colspan="16">$category</td></tr>');

      for (final topic in topics) {
        final code = topic.registerCode;
        final label = topic.registerLabel;

        buffer.writeln('<tr>');
        buffer.writeln('<td class="topic">$label ($code)</td>');

        final dims = [
          'sessions_advocacy',
          'sessions_education',
          'audience_pregnant_women',
          'audience_nursing_mothers',
          'audience_persons_with_disability',
          'audience_opinion_leaders',
          'audience_others',
          'age_5_9_male',
          'age_5_9_female',
          'age_10_19_male',
          'age_10_19_female',
          'age_20_59_male',
          'age_20_59_female',
          'age_60_plus_male',
          'age_60_plus_female',
        ];

        for (final dim in dims) {
          final cell = projection.findCell('HP.$code.$dim');
          if (cell == null || cell.isBlocked) {
            buffer.writeln(
                '<td class="discrepancy" title="Discrepancy: ${cell?.explanation ?? ''}">[Review]</td>');
          } else if (cell.isConfirmedZero) {
            buffer.writeln('<td>0</td>');
          } else {
            buffer.writeln('<td>${cell.value ?? 0}</td>');
          }
        }

        buffer.writeln('</tr>');
      }
    }

    buffer.writeln('</tbody></table></section>');

    // --- Page 2: Summary Grids ---
    buffer.writeln('<section class="page">');
    buffer.writeln(
        '<h1>MONTHLY HEALTH WORKER REPORTING FORM FOR HEALTH PROMOTION ACTIVITIES — PAGE 2/2</h1>');
    buffer.writeln('<div class="meta">');
    buffer.writeln('<div>NAME OF HEALTH FACILITY: <b>$facilityName</b></div>');
    buffer.writeln('<div>SUB-DISTRICT: <b>$subdistrict</b></div>');
    buffer.writeln('<div>DISTRICT: <b>$district</b></div>');
    buffer.writeln('<div>REGION: <b>$region</b></div>');
    buffer.writeln('<div>MONTH: <b>$month</b></div>');
    buffer.writeln('<div>YEAR: <b>$year</b></div>');
    buffer.writeln('</div>');

    buffer.writeln('<div class="two">');

    // 1. Communication Channel
    buffer.writeln(
        '<div class="twocol"><h2>COMMUNICATION CHANNEL</h2><table><thead><tr><th>Channel</th><th>Number</th></tr></thead><tbody>');
    for (final ch in HealthPromotionSession.validChannels) {
      final cell = projection.findCell('HP.summary.channel.$ch');
      buffer.writeln(
          '<tr><td>${HealthPromotionSession.channelLabel(ch)}</td><td>${cell?.value ?? 0}</td></tr>');
    }
    buffer.writeln('</tbody></table></div>');

    // 2. Venue - Community
    buffer.writeln(
        '<div class="twocol"><h2>VENUE — COMMUNITY</h2><table><thead><tr><th>Venue</th><th>Number</th></tr></thead><tbody>');
    for (final v in VenueSpecification.communityVenues) {
      final cell = projection.findCell('HP.summary.venue_community.$v');
      buffer.writeln(
          '<tr><td>${HealthPromotionSession.venueLabel(v)}</td><td>${cell?.value ?? 0}</td></tr>');
    }
    buffer.writeln('</tbody></table></div>');

    // 3. Venue - Health Facility
    buffer.writeln(
        '<div class="twocol"><h2>VENUE — HEALTH FACILITY</h2><table><thead><tr><th>Venue</th><th>Number</th></tr></thead><tbody>');
    for (final v in VenueSpecification.facilityVenues) {
      final cell = projection.findCell('HP.summary.venue_facility.$v');
      buffer.writeln(
          '<tr><td>${HealthPromotionSession.venueLabel(v)}</td><td>${cell?.value ?? 0}</td></tr>');
    }
    buffer.writeln('</tbody></table></div>');

    // 4. SBC Materials
    buffer.writeln(
        '<div class="twocol"><h2>SBC MATERIALS</h2><table><thead><tr><th>Material</th><th>Number</th></tr></thead><tbody>');
    for (final mat in ['print', 'audio', 'audiovisual', 'models', 'other']) {
      final cell = projection.findCell('HP.summary.materials.$mat');
      buffer.writeln(
          '<tr><td>${mat.toUpperCase()}</td><td>${cell?.value ?? 0}</td></tr>');
    }
    buffer.writeln('</tbody></table></div>');

    // 5. Session Types
    buffer.writeln(
        '<div class="twocol"><h2>TYPE OF SESSIONS HELD</h2><table><thead><tr><th>Type</th><th>Number</th></tr></thead><tbody>');
    final adv = projection.findCell('HP.summary.session_types.advocacy');
    final edu = projection.findCell('HP.summary.session_types.education');
    buffer.writeln('<tr><td>Advocacy</td><td>${adv?.value ?? 0}</td></tr>');
    buffer.writeln('<tr><td>Education</td><td>${edu?.value ?? 0}</td></tr>');
    buffer.writeln('</tbody></table></div>');

    // 6. Community Engagement
    buffer.writeln(
        '<div class="twocol"><h2>COMMUNITY ENGAGEMENT</h2><table><thead><tr><th>Activity</th><th>Planned</th><th>Conducted</th></tr></thead><tbody>');
    final engagements = [
      const MapEntry('community_durbar', 'Community Durbar'),
      const MapEntry('health_committee_meeting', 'Health Committee Meeting'),
      const MapEntry('household_visit', 'Household Visit'),
      const MapEntry('social_group_meeting', 'Social Group Meeting'),
    ];
    for (final e in engagements) {
      final planCell = projection
          .findCell('HP.summary.community_engagement.${e.key}.planned');
      final condCell = projection
          .findCell('HP.summary.community_engagement.${e.key}.conducted');
      buffer.writeln(
          '<tr><td>${e.value}</td><td>${planCell?.value ?? 0}</td><td>${condCell?.value ?? 0}</td></tr>');
    }
    buffer.writeln('</tbody></table></div>');

    // 7. Wellness Clinic
    buffer.writeln(
        '<div class="twocol"><h2>WELLNESS CLINIC</h2><table><thead><tr><th>Indicator</th><th>Number</th></tr></thead><tbody>');
    final nm =
        projection.findCell('HP.summary.wellness_clinic.new_attendance_male');
    final nf =
        projection.findCell('HP.summary.wellness_clinic.new_attendance_female');
    final tm =
        projection.findCell('HP.summary.wellness_clinic.total_attendance_male');
    final tf = projection
        .findCell('HP.summary.wellness_clinic.total_attendance_female');
    buffer.writeln(
        '<tr><td>New Attendance Male</td><td>${nm?.value ?? 0}</td></tr>');
    buffer.writeln(
        '<tr><td>New Attendance Female</td><td>${nf?.value ?? 0}</td></tr>');
    buffer.writeln(
        '<tr><td>Total Attendance Male</td><td>${tm?.value ?? 0}</td></tr>');
    buffer.writeln(
        '<tr><td>Total Attendance Female</td><td>${tf?.value ?? 0}</td></tr>');
    buffer.writeln('</tbody></table></div>');

    // 8. Community Health Screening
    buffer.writeln(
        '<div class="twocol"><h2>COMMUNITY HEALTH SCREENING</h2><table><thead><tr><th>Indicator</th><th>Number</th></tr></thead><tbody>');
    final sAct =
        projection.findCell('HP.summary.community_screening.number_activities');
    final sM =
        projection.findCell('HP.summary.community_screening.participants_male');
    final sF = projection
        .findCell('HP.summary.community_screening.participants_female');
    buffer.writeln(
        '<tr><td>Number of Screening Activities</td><td>${sAct?.value ?? 0}</td></tr>');
    buffer.writeln(
        '<tr><td>Participants Male</td><td>${sM?.value ?? 0}</td></tr>');
    buffer.writeln(
        '<tr><td>Participants Female</td><td>${sF?.value ?? 0}</td></tr>');
    buffer.writeln('</tbody></table></div>');

    buffer.writeln('</div>'); // end .two
    buffer.writeln('</section></body></html>');

    return buffer.toString();
  }
}

/// In-App View for Monthly Health Promotion Projection
class MonthlyHealthPromotionReportView extends StatefulWidget {
  final HealthPromotionStore store;
  final String facilityId;
  final Map<String, String> facilitySnapshot;

  const MonthlyHealthPromotionReportView({
    super.key,
    required this.store,
    required this.facilityId,
    required this.facilitySnapshot,
  });

  @override
  State<MonthlyHealthPromotionReportView> createState() =>
      _MonthlyHealthPromotionReportViewState();
}

/// Dedicated statutory-return screen. It intentionally exposes reporting only;
/// session and community-activity entry remains in the authorised workspace.
class HealthPromotionMonthlyReturnScreen extends StatelessWidget {
  final HealthPromotionStore? store;
  final String facilityId;
  final Map<String, String> facilitySnapshot;
  final VoidCallback onBack;

  const HealthPromotionMonthlyReturnScreen({
    super.key,
    this.store,
    required this.facilityId,
    required this.facilitySnapshot,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('Monthly Health Promotion Return'),
          leading: BackButton(onPressed: onBack),
        ),
        body: MonthlyHealthPromotionReportView(
          store: store ?? HealthPromotionStore.instance,
          facilityId: facilityId,
          facilitySnapshot: facilitySnapshot,
        ),
      );
}

class _MonthlyHealthPromotionReportViewState
    extends State<MonthlyHealthPromotionReportView> {
  late String _selectedMonth; // YYYY-MM
  MonthlyHealthPromotionProjection? _projection;
  bool _isCompiling = false;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedMonth = '${now.year}-${now.month.toString().padLeft(2, '0')}';
    _loadReport();
  }

  Future<void> _loadReport() async {
    await widget.store.initialize();
    if (!mounted) return;
    final cached = widget.store.getMonthlyReport(
      facilityId: widget.facilityId,
      reportingMonth: _selectedMonth,
    );
    if (cached != null) {
      setState(() => _projection = cached);
    } else {
      await _recompile();
    }
  }

  Future<void> _recompile() async {
    setState(() => _isCompiling = true);
    try {
      final res = await widget.store.compileMonthlyReport(
        facilityId: widget.facilityId,
        reportingMonth: _selectedMonth,
        facilitySnapshot: widget.facilitySnapshot,
      );
      if (mounted) setState(() => _projection = res);
    } finally {
      if (mounted) setState(() => _isCompiling = false);
    }
  }

  void _openPrintPreview() {
    if (_projection == null) return;
    final html =
        MonthlyHealthPromotionHtmlBuilder.build(projection: _projection!);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('GHS Monthly Return 2-Page Landscape (HTML)'),
        content: SizedBox(
          width: 700,
          height: 500,
          child: SingleChildScrollView(
            child: SelectableText(html),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Controls Header
        Container(
          padding: const EdgeInsets.all(12),
          color: const Color(0xFFF8FAFC),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Reporting Month: $_selectedMonth',
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 15),
                ),
              ),
              ElevatedButton.icon(
                icon: _isCompiling
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh, size: 16),
                label: const Text('Recompile Projections'),
                onPressed: _isCompiling ? null : _recompile,
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                icon: const Icon(Icons.print, size: 16),
                label: const Text('Print Form'),
                onPressed: _projection == null ? null : _openPrintPreview,
              ),
            ],
          ),
        ),

        // Discrepancy banner if status is needs_review
        if (_projection?.status == 'needs_review')
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: const Color(0xFFFFFBEB),
            child: const Row(
              children: [
                Icon(Icons.warning_amber_rounded,
                    color: Color(0xFFD97706), size: 20),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Discrepancies preserved: Unverified mappings (CD06/CD07, NT04-NT06, PE06/PE07, CH02-CH05) are blocked from fabricating official values.',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF92400E),
                    ),
                  ),
                ),
              ],
            ),
          ),

        // Body Content
        Expanded(
          child: _projection == null
              ? const Center(child: CircularProgressIndicator())
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    const Text(
                      'Page 1: Category Topic Matrix',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 8),
                    _buildTopicMatrixTable(),
                    const SizedBox(height: 24),
                    const Text(
                      'Page 2: Summary Indicators',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 8),
                    _buildSummaryCards(),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _buildTopicMatrixTable() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        headingRowColor: WidgetStateProperty.all(const Color(0xFFF1F5F9)),
        columnSpacing: 12,
        dataRowMinHeight: 32,
        dataRowMaxHeight: 40,
        columns: const [
          DataColumn(
              label: Text('Code / Topic',
                  style: TextStyle(fontWeight: FontWeight.bold))),
          DataColumn(
              label:
                  Text('Adv', style: TextStyle(fontWeight: FontWeight.bold))),
          DataColumn(
              label:
                  Text('Edu', style: TextStyle(fontWeight: FontWeight.bold))),
          DataColumn(
              label:
                  Text('Preg', style: TextStyle(fontWeight: FontWeight.bold))),
          DataColumn(
              label:
                  Text('Nurs', style: TextStyle(fontWeight: FontWeight.bold))),
          DataColumn(
              label:
                  Text('PWD', style: TextStyle(fontWeight: FontWeight.bold))),
          DataColumn(
              label:
                  Text('Lead', style: TextStyle(fontWeight: FontWeight.bold))),
          DataColumn(
              label:
                  Text('Oth', style: TextStyle(fontWeight: FontWeight.bold))),
          DataColumn(
              label:
                  Text('5-9 M', style: TextStyle(fontWeight: FontWeight.bold))),
          DataColumn(
              label:
                  Text('5-9 F', style: TextStyle(fontWeight: FontWeight.bold))),
          DataColumn(
              label: Text('10-19 M',
                  style: TextStyle(fontWeight: FontWeight.bold))),
          DataColumn(
              label: Text('10-19 F',
                  style: TextStyle(fontWeight: FontWeight.bold))),
          DataColumn(
              label: Text('20-59 M',
                  style: TextStyle(fontWeight: FontWeight.bold))),
          DataColumn(
              label: Text('20-59 F',
                  style: TextStyle(fontWeight: FontWeight.bold))),
          DataColumn(
              label:
                  Text('60+ M', style: TextStyle(fontWeight: FontWeight.bold))),
          DataColumn(
              label:
                  Text('60+ F', style: TextStyle(fontWeight: FontWeight.bold))),
        ],
        rows: HealthPromotionSourceCatalog.topics.map((t) {
          final code = t.registerCode;
          final adv = _projection?.findCell('HP.$code.sessions_advocacy');
          final isBlocked = adv?.isBlocked ?? false;

          String cellText(String dim) {
            final c = _projection?.findCell('HP.$code.$dim');
            if (c == null) return '0';
            if (c.isBlocked) return '-';
            return '${c.value ?? 0}';
          }

          return DataRow(
            color: isBlocked
                ? WidgetStateProperty.all(const Color(0xFFFFF7ED))
                : null,
            cells: [
              DataCell(
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isBlocked)
                      const Tooltip(
                        message:
                            'Discrepant GHS code - blocked from auto-mapping',
                        child: Icon(Icons.block,
                            size: 14, color: Colors.deepOrange),
                      ),
                    const SizedBox(width: 4),
                    Text('$code ${t.registerLabel}'),
                  ],
                ),
              ),
              DataCell(Text(cellText('sessions_advocacy'))),
              DataCell(Text(cellText('sessions_education'))),
              DataCell(Text(cellText('audience_pregnant_women'))),
              DataCell(Text(cellText('audience_nursing_mothers'))),
              DataCell(Text(cellText('audience_persons_with_disability'))),
              DataCell(Text(cellText('audience_opinion_leaders'))),
              DataCell(Text(cellText('audience_others'))),
              DataCell(Text(cellText('age_5_9_male'))),
              DataCell(Text(cellText('age_5_9_female'))),
              DataCell(Text(cellText('age_10_19_male'))),
              DataCell(Text(cellText('age_10_19_female'))),
              DataCell(Text(cellText('age_20_59_male'))),
              DataCell(Text(cellText('age_20_59_female'))),
              DataCell(Text(cellText('age_60_plus_male'))),
              DataCell(Text(cellText('age_60_plus_female'))),
            ],
          );
        }).toList(),
      ),
    );
  }

  Widget _buildSummaryCards() {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        _buildSummaryBox('Session Types', [
          'Advocacy: ${_projection?.findCell("HP.summary.session_types.advocacy")?.value ?? 0}',
          'Education: ${_projection?.findCell("HP.summary.session_types.education")?.value ?? 0}',
        ]),
        _buildSummaryBox('Channels Active', [
          ...HealthPromotionSession.validChannels
              .map((c) =>
                  '${HealthPromotionSession.channelLabel(c)}: ${_projection?.findCell("HP.summary.channel.$c")?.value ?? 0}')
              .take(5),
        ]),
        _buildSummaryBox('Community Engagement', [
          'Durbars: ${_projection?.findCell("HP.summary.community_engagement.community_durbar.conducted")?.value ?? 0} held',
          'Committee Mtg: ${_projection?.findCell("HP.summary.community_engagement.health_committee_meeting.conducted")?.value ?? 0} held',
          'Household Visits: ${_projection?.findCell("HP.summary.community_engagement.household_visit.conducted")?.value ?? 0} held',
          'Social Groups: ${_projection?.findCell("HP.summary.community_engagement.social_group_meeting.conducted")?.value ?? 0} held',
        ]),
        _buildSummaryBox('Wellness & Screenings', [
          'Wellness Male: ${_projection?.findCell("HP.summary.wellness_clinic.total_attendance_male")?.value ?? 0}',
          'Wellness Female: ${_projection?.findCell("HP.summary.wellness_clinic.total_attendance_female")?.value ?? 0}',
          'Screenings Held: ${_projection?.findCell("HP.summary.community_screening.number_activities")?.value ?? 0}',
        ]),
      ],
    );
  }

  Widget _buildSummaryBox(String title, List<String> lines) {
    return Container(
      width: 260,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style:
                  const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
          const Divider(height: 12),
          ...lines.map((l) => Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Text(l, style: const TextStyle(fontSize: 12)),
              )),
        ],
      ),
    );
  }
}
