import 'package:flutter/material.dart';
import 'package:health_centre_app/gs_reporting_engine.dart';

import '../../../theme/gs_brand.dart';
import '../../../core/data/health_centre_local_store.dart';
import '../../../core/security/clinical_licence_access.dart';
import '../../../core/domain/facility.dart';
import '../../../core/domain/report_draft.dart';
import '../../../shared/widgets/responsive_scaffold.dart';
import '../../../shared/services/print_service.dart';
import 'package:health_centre_app/gs_healthos_onboarding.dart';
import 'dhims2_opd_reports_screen.dart';
import 'widgets/embedded_html_report_view.dart';

class ReportsWorkspaceScreen extends StatefulWidget {
  final ValueChanged<HealthCentreWorkspace> onNavigate;

  const ReportsWorkspaceScreen({super.key, required this.onNavigate});

  @override
  State<ReportsWorkspaceScreen> createState() => _ReportsWorkspaceScreenState();
}

class _ReportsWorkspaceScreenState extends State<ReportsWorkspaceScreen> {
  final String _period = '2026-10';
  String? _selectedReportId;
  ReportDraft? _maternalReport;
  ReportDraft? _epiReport;
  ReportDraft? _nutritionReport;
  ReportDraft? _fpReport;
  ReportDraft? _fpFormB2Report;
  ReportDraft? _malariaReport;
  ReportDraft? _ntdReport;
  ReportDraft? _hpReport;
  ReportDraft? _htcReport;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _compileReports();
  }

  Future<void> _compileReports() async {
    setState(() => _loading = true);
    final s = HealthCentreLocalStore.instance;
    final worker = await s.workers.getActiveWorker();
    final wid = worker?.id ?? 'w-pa-1';

    final mch = await s.reports.generateMaternalReport(_period, wid);
    final epi = await s.reports.generateEpiReport(_period, wid);
    final nutrition = await s.reports.generateNutritionReport(_period, wid);
    final fp = await s.reports.generateFpReport(_period, wid);
    final fpb2 = await s.reports.generateFpFormB2Report(_period, wid);
    final malaria = await s.reports.generateMalariaReport(_period, wid);
    final ntd = await s.reports.generateNtdReport(_period, wid);
    final hp = await s.reports.generateHpReport(_period, wid);
    final htc = await s.reports.generateHtcReport(_period, wid);

    if (mounted) {
      setState(() {
        _maternalReport = mch;
        _epiReport = epi;
        _nutritionReport = nutrition;
        _fpReport = fp;
        _fpFormB2Report = fpb2;
        _malariaReport = malaria;
        _ntdReport = ntd;
        _hpReport = hp;
        _htcReport = htc;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return ResponsiveScaffold(
        title: 'Reports Home',
        activeWorkspace: HealthCentreWorkspace.monthlyReports,
        onWorkspaceSelected: widget.onNavigate,
        showBack: true,
        onBack: () => widget.onNavigate(HealthCentreWorkspace.services),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_selectedReportId != null) {
      return _buildSelectedReport(_selectedReportId!);
    }

    final brand = Theme.of(context).extension<GSBrandExtension>() ??
        GSBrandExtension.godsway;

    return ResponsiveScaffold(
      title: 'Reports Home',
      activeWorkspace: HealthCentreWorkspace.monthlyReports,
      onWorkspaceSelected: widget.onNavigate,
      showBack: true,
      onBack: () => widget.onNavigate(HealthCentreWorkspace.services),
      body: _home(context, brand),
    );
  }

  Widget _buildSelectedReport(String id) {
    return switch (id) {
      'outpatient_statement' => OutpatientStatementReportScreen(
          onNavigate: widget.onNavigate,
          onBack: () => setState(() => _selectedReportId = null),
        ),
      'monthly_morbidity' => MonthlyMorbidityReportScreen(
          onNavigate: widget.onNavigate,
          onBack: () => setState(() => _selectedReportId = null),
        ),
      'idsr_weekly' => IdsrWeeklyReportScreen(
          onNavigate: widget.onNavigate,
          onBack: () => setState(() => _selectedReportId = null),
        ),
      'idsr_monthly' => IdsrMonthlyReportScreen(
          onNavigate: widget.onNavigate,
          onBack: () => setState(() => _selectedReportId = null),
        ),
      'midwives_form_a' => StandardReportViewerScreen(
          title: 'Monthly Midwives Returns (Form A)',
          draft: _maternalReport,
          onNavigate: widget.onNavigate,
          onBack: () => setState(() => _selectedReportId = null),
        ),
      'epi_monthly' => StandardReportViewerScreen(
          title: 'Monthly Vaccination Report (EPI)',
          draft: _epiReport,
          onNavigate: widget.onNavigate,
          onBack: () => setState(() => _selectedReportId = null),
        ),
      'nutrition_child_health_monthly' => StandardReportViewerScreen(
          title: 'Monthly Nutrition and Child Health Report',
          draft: _nutritionReport,
          onNavigate: widget.onNavigate,
          onBack: () => setState(() => _selectedReportId = null),
        ),
      'fp_form_b' => StandardReportViewerScreen(
          title: 'Family Planning Returns (Form B)',
          draft: _fpReport,
          onNavigate: widget.onNavigate,
          onBack: () => setState(() => _selectedReportId = null),
        ),
      'fp_form_b2' => StandardReportViewerScreen(
          title: 'Family Planning Service Statistics (Form B2)',
          draft: _fpFormB2Report,
          onNavigate: widget.onNavigate,
          onBack: () => setState(() => _selectedReportId = null),
        ),
      'ntd_monthly' => StandardReportViewerScreen(
          title: 'Neglected Tropical Diseases (NTDs) Monthly Reporting Form',
          draft: _ntdReport,
          onNavigate: widget.onNavigate,
          onBack: () => setState(() => _selectedReportId = null),
        ),
      'nmcp_malaria_monthly' => StandardReportViewerScreen(
          title: 'Monthly Malaria Data Returns',
          draft: _malariaReport,
          onNavigate: widget.onNavigate,
          onBack: () => setState(() => _selectedReportId = null),
        ),
      'health_promotion_monthly' => StandardReportViewerScreen(
          title: 'Monthly Health Promotion Report (HP-M01)',
          draft: _hpReport,
          printButtonLabel: 'Print / Save A3 PDF',
          onNavigate: widget.onNavigate,
          onBack: () => setState(() => _selectedReportId = null),
        ),
      'htc_monthly_summary' => StandardReportViewerScreen(
          title: 'Monthly HTC / HIV Testing & Counselling Return',
          draft: _htcReport,
          printButtonLabel: 'Print / Save A3 PDF',
          onNavigate: widget.onNavigate,
          onBack: () => setState(() => _selectedReportId = null),
        ),
      _ => _home(
          context,
          Theme.of(context).extension<GSBrandExtension>() ??
              GSBrandExtension.godsway,
        ),
    };
  }

  Widget _home(BuildContext context, GSBrandExtension brand) {
    final routes = <String, VoidCallback>{
      'outpatient_statement': () {
        Dhims2OpdReportsScreen.requestedTab = 0;
        setState(() => _selectedReportId = 'outpatient_statement');
      },
      'monthly_morbidity': () {
        Dhims2OpdReportsScreen.requestedTab = 1;
        setState(() => _selectedReportId = 'monthly_morbidity');
      },
      'idsr_weekly': () {
        Dhims2OpdReportsScreen.requestedTab = 2;
        setState(() => _selectedReportId = 'idsr_weekly');
      },
      'idsr_monthly': () {
        Dhims2OpdReportsScreen.requestedTab = 3;
        setState(() => _selectedReportId = 'idsr_monthly');
      },
      'midwives_form_a': () =>
          setState(() => _selectedReportId = 'midwives_form_a'),
      'epi_monthly': () =>
          setState(() => _selectedReportId = 'epi_monthly'),
      'nutrition_child_health_monthly': () =>
          setState(() => _selectedReportId = 'nutrition_child_health_monthly'),
      'fp_form_b': () =>
          setState(() => _selectedReportId = 'fp_form_b'),
      'fp_form_b2': () =>
          setState(() => _selectedReportId = 'fp_form_b2'),
      'ntd_monthly': () =>
          setState(() => _selectedReportId = 'ntd_monthly'),
      'nmcp_malaria_monthly': () =>
          setState(() => _selectedReportId = 'nmcp_malaria_monthly'),
      'health_promotion_monthly': () =>
          setState(() => _selectedReportId = 'health_promotion_monthly'),
      'htc_monthly_summary': () =>
          setState(() => _selectedReportId = 'htc_monthly_summary'),
    };

    const status = <String, String>{
      'outpatient_statement':
          'A4 complete portrait return — populated from OPD',
      'monthly_morbidity': 'Complete morbidity return — populated from OPD',
      'idsr_weekly': 'A4 complete portrait return — populated from OPD',
      'idsr_monthly': 'A4 complete portrait return — populated from OPD',
      'midwives_form_a': 'Source-backed ANC, delivery and PNC sections',
      'epi_monthly': 'Recorded vaccine doses with verified age bands',
      'nutrition_child_health_monthly':
          'CWC attendance, new registrants and vitamin A doses',
      'fp_form_b':
          'GHS Form B — 12-column commodity stock ledger & client demographics',
      'fp_form_b2':
          'GHS Form B2 — Monthly Family Planning Services Statistics',
      'ntd_monthly':
          'GHS-NTD-M01 — Lymphedema, Scabies, Genital Schistosomiasis & MMDP',
      'nmcp_malaria_monthly':
          'NMCP monthly return — populated from OPD and stores service forms',
      'health_promotion_monthly':
          'GHS-HP-M01 — Health-promotion return in high clarity A3 landscape',
      'htc_monthly_summary':
          'GHS-HTC-M01 — NASCP monthly summary return in high clarity A3 landscape',
    };

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'Open a report to view its available source-form output, line list, or claims workspace.',
          style: TextStyle(color: brand.muted),
        ),
        const SizedBox(height: 16),
        ...HealthReportingCatalog.reports
            .where((definition) {
              if (definition.id == 'nhis_claims') return false;
              if (definition.id == 'htc_monthly_summary' &&
                  !ClinicalLicenceAccess.instance.isGroupActive('healthos_hiv')) {
                return false;
              }
              if (definition.id == 'health_promotion_monthly' &&
                  !ClinicalLicenceAccess.instance.isGroupActive('healthos_health_promotion')) {
                return false;
              }
              return true;
            })
            .map(
              (definition) => Card(
                child: ListTile(
                  leading: Icon(_reportIcon(definition.id)),
                  title: Text(definition.title),
                  subtitle: Text(
                    status[definition.id] ??
                        'Unavailable — source mapping pending',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: routes[definition.id],
                ),
              ),
            ),
      ],
    );
  }

  IconData _reportIcon(String id) => switch (id) {
        'outpatient_statement' ||
        'monthly_morbidity' =>
          Icons.table_chart_outlined,
        'epi_monthly' => Icons.vaccines_outlined,
        'nutrition_child_health_monthly' => Icons.monitor_weight_outlined,
        'midwives_form_a' => Icons.pregnant_woman_outlined,
        'fp_form_b' || 'fp_form_b2' => Icons.family_restroom_outlined,
        'ntd_monthly' => Icons.healing_outlined,
        'nmcp_malaria_monthly' => Icons.bug_report_outlined,
        'health_promotion_monthly' => Icons.campaign_outlined,
        'idsr_weekly' || 'idsr_monthly' => Icons.monitor_heart_outlined,
        'htc_monthly_summary' => Icons.biotech_outlined,
        _ => Icons.summarize_outlined,
      };
}

/// Dedicated single-report viewer for standard GHS statutory returns.
/// Displays the official statutory GHS return sheet with full styling,
/// period selector, and direct Print / Save A3 PDF action in the top bar.
class StandardReportViewerScreen extends StatefulWidget {
  final String title;
  final ReportDraft? draft;
  final VoidCallback onBack;
  final ValueChanged<HealthCentreWorkspace>? onNavigate;
  final String? printButtonLabel;

  const StandardReportViewerScreen({
    super.key,
    required this.title,
    required this.draft,
    required this.onBack,
    this.onNavigate,
    this.printButtonLabel,
  });

  @override
  State<StandardReportViewerScreen> createState() =>
      _StandardReportViewerScreenState();
}

class _StandardReportViewerScreenState
    extends State<StandardReportViewerScreen> {
  static const List<String> _availablePeriods = [
    '2026-10',
    '2026-09',
    '2026-08',
    '2026-07',
    '2026-06',
    '2026-05',
    '2026-04',
    '2026-03',
    '2026-02',
    '2026-01',
  ];

  late String _selectedPeriod;
  ReportDraft? _activeDraft;
  Facility? _localFacility;

  @override
  void initState() {
    super.initState();
    _activeDraft = widget.draft;
    _selectedPeriod = widget.draft?.period ?? '2026-10';
    _refreshReportForPeriod(_selectedPeriod);
  }

  Future<void> _refreshReportForPeriod(String period) async {
    final s = HealthCentreLocalStore.instance;
    final fac = await s.facility.getFacility();
    final worker = await s.workers.getActiveWorker();
    final wid = worker?.id ?? widget.draft?.generatedByWorkerId ?? 'w-pa-1';
    final formCode = (widget.draft?.formCode ?? '')
        .toUpperCase()
        .replaceAll('-', '_');

    ReportDraft? updated = _activeDraft;
    if (formCode.contains('EPI')) {
      updated = await s.reports.generateEpiReport(period, wid);
    } else if (formCode.contains('FORMA') || formCode.contains('MCH')) {
      updated = await s.reports.generateMaternalReport(period, wid);
    } else if (formCode.contains('NCH')) {
      updated = await s.reports.generateNutritionReport(period, wid);
    } else if (formCode.contains('FORMB2')) {
      updated = await s.reports.generateFpFormB2Report(period, wid);
    } else if (formCode.contains('FORMB')) {
      updated = await s.reports.generateFpReport(period, wid);
    } else if (formCode.contains('NMCP')) {
      updated = await s.reports.generateMalariaReport(period, wid);
    } else if (formCode.contains('NTD')) {
      updated = await s.reports.generateNtdReport(period, wid);
    } else if (_activeDraft != null) {
      updated = ReportDraft(
        id: _activeDraft!.id,
        title: _activeDraft!.title,
        formCode: _activeDraft!.formCode,
        period: period,
        generatedAt: DateTime.now(),
        generatedByWorkerId: wid,
        fields: _activeDraft!.fields,
      );
    }

    if (mounted) {
      setState(() {
        _localFacility = fac;
        _selectedPeriod = period;
        _activeDraft = updated;
      });
    }
  }

  StandardReportMetadata _buildMetadata(String period) {
    final ob = OnboardingService.instance.facility;
    final local = _localFacility ?? HealthCentreLocalStore.instance.currentFacility;
    final facilityName = ob?.name.trim().isNotEmpty == true
        ? ob!.name
        : (local?.name.trim().isNotEmpty == true
            ? local!.name
            : 'Kpassa Health Centre');
    final district = ob?.district.trim().isNotEmpty == true
        ? ob!.district
        : (local?.district.trim().isNotEmpty == true
            ? local!.district
            : 'Nkwanta North');
    final region = ob?.region.trim().isNotEmpty == true
        ? ob!.region
        : (local?.region.trim().isNotEmpty == true
            ? local!.region
            : 'Oti Region');
    final subdistrict = ob?.subdistrict.trim().isNotEmpty == true
        ? ob!.subdistrict
        : (local?.subdistrict.trim().isNotEmpty == true
            ? local!.subdistrict
            : (local?.community.trim().isNotEmpty == true
                ? local!.community
                : 'Kpassa Sub-District'));

    final parts = period.split('-');
    const months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    var month = 'October';
    var year = '2026';
    if (parts.length >= 2) {
      year = parts[0];
      final mIdx = int.tryParse(parts[1]);
      if (mIdx != null && mIdx >= 1 && mIdx <= 12) {
        month = months[mIdx - 1];
      }
    }

    return StandardReportMetadata(
      facilityName: facilityName,
      subdistrict: subdistrict,
      district: district,
      region: region,
      month: month,
      year: year,
      zone: subdistrict,
    );
  }

  Map<String, dynamic> _buildCellValues(ReportDraft? draft) {
    if (draft == null) return const {};
    return {
      for (final field in draft.fields) field.key: field.value,
    };
  }

  void _printReport() {
    final draft = _activeDraft;
    if (draft == null) return;
    final meta = _buildMetadata(_selectedPeriod);
    final html = StandardReportHtmlEngine.generateHtml(
      formCodeOrId: draft.formCode,
      metadata: meta,
      cellValues: _buildCellValues(draft),
    );
    if (html.isNotEmpty) {
      PrintService.printHtmlDocument(html, jobTitle: widget.title);
    } else {
      PrintService.openPrintDialog();
    }
  }

  @override
  Widget build(BuildContext context) {
    final brand =
        Theme.of(context).extension<GSBrandExtension>() ??
        GSBrandExtension.godsway;

    final draft = _activeDraft;

    final hasOfficialHtml = draft != null &&
        StandardReportHtmlEngine.getRawTemplate(draft.formCode) != null;

    final populatedHtml = hasOfficialHtml
        ? StandardReportHtmlEngine.generateHtml(
            formCodeOrId: draft.formCode,
            metadata: _buildMetadata(_selectedPeriod),
            cellValues: _buildCellValues(draft),
          )
        : '';

    return ResponsiveScaffold(
      title: widget.title,
      activeWorkspace: HealthCentreWorkspace.monthlyReports,
      onWorkspaceSelected: widget.onNavigate,
      showBack: true,
      onBack: widget.onBack,
      actions: [
        PopupMenuButton<String>(
          initialValue: _selectedPeriod,
          tooltip: 'Select Reporting Month',
          onSelected: _refreshReportForPeriod,
          itemBuilder: (context) => _availablePeriods
              .map(
                (p) => PopupMenuItem<String>(
                  value: p,
                  child: Text(p),
                ),
              )
              .toList(),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: brand.cardSolid,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: brand.divider),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.calendar_month, size: 15, color: brand.muted),
                const SizedBox(width: 6),
                Text(
                  _selectedPeriod,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: brand.text,
                  ),
                ),
                const SizedBox(width: 4),
                Icon(Icons.arrow_drop_down, size: 16, color: brand.muted),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFF111827),
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 10,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(6),
            ),
          ),
          onPressed: _printReport,
          icon: const Icon(Icons.print_outlined, size: 16),
          label: Text(
            widget.printButtonLabel ?? 'Print / Save PDF',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
      body: draft == null
          ? const Center(child: Text('Report not generated'))
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Container(
                    margin: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: EmbeddedHtmlReportView(
                      html: populatedHtml,
                      viewKey: '${draft.formCode}-$_selectedPeriod',
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
