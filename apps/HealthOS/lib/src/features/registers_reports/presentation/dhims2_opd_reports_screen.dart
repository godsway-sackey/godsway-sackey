import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gs_healthos_onboarding/gs_healthos_onboarding.dart';

import '../../../core/data/health_centre_local_store.dart';
import '../../../core/domain/facility.dart';
import '../../../shared/services/print_service.dart';
import '../../../shared/widgets/responsive_scaffold.dart';
import '../../nhis/domain/claims.dart';
import '../../opd/domain/encounter.dart';
import '../../patients/domain/patient.dart';
import '../domain/idsr_reports.dart';
import '../domain/opd_dhims2.dart';
import 'idsr_print_layout.dart';
import 'opd_print_layout.dart';

({String name, String region, String district, String subdistrict})
    _resolveFacilityMeta(Facility? facility) {
  final onboarded = OnboardingService.instance.facility;
  final name = facility?.name.trim().isNotEmpty == true
      ? facility!.name.trim()
      : (onboarded?.name.trim().isNotEmpty == true
          ? onboarded!.name.trim()
          : 'Nkwanta Health Centre');
  final region = facility?.region.trim().isNotEmpty == true
      ? facility!.region.trim()
      : (onboarded?.region.trim().isNotEmpty == true
          ? onboarded!.region.trim()
          : '');
  final district = facility?.district.trim().isNotEmpty == true
      ? facility!.district.trim()
      : (onboarded?.district.trim().isNotEmpty == true
          ? onboarded!.district.trim()
          : '');
  final subdistrict = facility?.subdistrict.trim().isNotEmpty == true
      ? facility!.subdistrict.trim()
      : (onboarded?.subdistrict.trim().isNotEmpty == true
          ? onboarded!.subdistrict.trim()
          : (facility?.community.trim() ?? ''));
  return (
    name: name,
    region: region,
    district: district,
    subdistrict: subdistrict,
  );
}

Widget _buildReportHeaderMeta({
  required String facilityName,
  required String region,
  required String district,
  required String subdistrict,
  required String periodLabelTitle,
  required String periodLabelValue,
}) {
  Widget item(String label, String val, {double minWidth = 70}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '$label: ',
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 12,
            color: Color(0xFF0F172A),
          ),
        ),
        Container(
          constraints: BoxConstraints(minWidth: minWidth),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
          decoration: const BoxDecoration(
            border: Border(
              bottom: BorderSide(color: Color(0xFF0D766E), width: 1.5),
            ),
          ),
          child: Text(
            val.isEmpty ? '—' : val,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 12,
              color: Color(0xFF0D766E),
            ),
          ),
        ),
      ],
    );
  }

  return Wrap(
    alignment: WrapAlignment.spaceBetween,
    spacing: 16,
    runSpacing: 8,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      item('Facility Name', facilityName, minWidth: 110),
      item('Region', region, minWidth: 70),
      item('District', district, minWidth: 80),
      item('Sub-District', subdistrict, minWidth: 80),
      item(periodLabelTitle, periodLabelValue, minWidth: 100),
    ],
  );
}

Widget _buildReportEndorsementFooter() {
  Widget field(String label, double lineWidth) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          '$label: ',
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: Color(0xFF0F172A),
          ),
        ),
        Container(
          width: lineWidth,
          height: 16,
          decoration: const BoxDecoration(
            border: Border(
              bottom: BorderSide(color: Color(0xFF0F172A), width: 1.2),
            ),
          ),
        ),
      ],
    );
  }

  return Padding(
    padding: const EdgeInsets.only(top: 24),
    child: Wrap(
      alignment: WrapAlignment.spaceBetween,
      spacing: 24,
      runSpacing: 14,
      crossAxisAlignment: WrapCrossAlignment.end,
      children: [
        field('Facility In-Charge', 180),
        field('Signature', 140),
        field('Date', 110),
      ],
    ),
  );
}

/// Top-level router / container for DHIMS2 reports in Health Centre.
/// Dispatches to the dedicated single-report screen based on [initialTab] or [requestedTab],
/// with NO tabs for other reports and explicit back navigation.
class Dhims2OpdReportsScreen extends StatelessWidget {
  final ValueChanged<HealthCentreWorkspace> onNavigate;
  final int initialTab;
  final VoidCallback? onBack;

  static int requestedTab = 0;

  const Dhims2OpdReportsScreen({
    super.key,
    required this.onNavigate,
    this.initialTab = 0,
    this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    final tab = initialTab != 0 ? initialTab : requestedTab;
    final back =
        onBack ?? () => onNavigate(HealthCentreWorkspace.monthlyReports);

    return switch (tab) {
      1 => MonthlyMorbidityReportScreen(
          onNavigate: onNavigate,
          onBack: back,
        ),
      2 => IdsrWeeklyReportScreen(
          onNavigate: onNavigate,
          onBack: back,
        ),
      3 => IdsrMonthlyReportScreen(
          onNavigate: onNavigate,
          onBack: back,
        ),
      _ => OutpatientStatementReportScreen(
          onNavigate: onNavigate,
          onBack: back,
        ),
    };
  }
}

// =============================================================================
// 1. STATEMENT OF OUTPATIENT ATTENDANCE SCREEN (GHS-DHIMS2-ATT-01)
// =============================================================================

class OutpatientStatementReportScreen extends StatefulWidget {
  final ValueChanged<HealthCentreWorkspace> onNavigate;
  final VoidCallback? onBack;

  const OutpatientStatementReportScreen({
    super.key,
    required this.onNavigate,
    this.onBack,
  });

  @override
  State<OutpatientStatementReportScreen> createState() =>
      _OutpatientStatementReportScreenState();
}

class _OutpatientStatementReportScreenState
    extends State<OutpatientStatementReportScreen> {
  DateTime _month = DateTime(2026, 10);

  String get _monthLabel =>
      '${_month.year}-${_month.month.toString().padLeft(2, '0')}';

  Future<void> _pickMonth() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _month,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
      helpText: 'Select reporting month',
    );
    if (picked != null) {
      setState(() => _month = DateTime(picked.year, picked.month));
    }
  }

  Future<void> _printA4(
    ({String name, String region, String district, String subdistrict}) meta,
    Map<int, Map<String, int>> cells,
    int totalAttendance,
    int excludedSex,
  ) async {
    final html = OpdPrintLayout.generateStatementA4Html(
      facilityName: meta.name,
      region: meta.region,
      district: meta.district,
      subdistrict: meta.subdistrict,
      month: _month,
      monthLabel: '${IdsrReports.formatMonthYear(_month)} ($_monthLabel)',
      cells: cells,
      totalAttendance: totalAttendance,
      excludedSex: excludedSex,
    );
    await PrintService.printHtmlDocument(
      html,
      jobTitle: 'Statement of Outpatient Attendance - $_monthLabel',
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Statement of Outpatient Attendance ($_monthLabel) sent to A4 print / PDF export.',
          ),
          backgroundColor: const Color(0xFF0D766E),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<dynamic>>(
      future: Future.wait([
        HealthCentreLocalStore.instance.encounters.getEncounters(),
        HealthCentreLocalStore.instance.patients.getPatients(),
        HealthCentreLocalStore.instance.facility.getFacility(),
      ]),
      builder: (context, snapshot) {
        final encounters =
            snapshot.data?[0] as List<Encounter>? ?? const <Encounter>[];
        final patients =
            snapshot.data?[1] as List<Patient>? ?? const <Patient>[];
        final facility = snapshot.data?[2] as Facility?;
        final meta = _resolveFacilityMeta(facility);

        final monthEntries = OpdDhims2Reports.completedInMonth(
          encounters,
          _month,
        );
        final patientById = {
          for (final patient in patients) patient.id: patient
        };

        final uniqueAttendances =
            OpdDhims2Reports.uniqueDailyAttendance(monthEntries);
        final cells = <int, Map<String, int>>{};
        var excludedSex = 0;

        for (final encounter in uniqueAttendances) {
          final patient = patientById[encounter.patientId];
          if (patient == null ||
              (patient.sex != 'Male' && patient.sex != 'Female')) {
            excludedSex++;
            continue;
          }
          final band = OpdDhims2Reports.ageBandFor(
            patient.dateOfBirth,
            encounter.completedAt,
          );
          if (band < 0) continue;

          final cell = AttendanceCell(
            band,
            patient.sponsorType == 'NHIS',
            encounter.caseClassification == 'NEW',
            patient.sex,
          );
          final row = cells.putIfAbsent(band, () => <String, int>{});
          row[cell.key] = (row[cell.key] ?? 0) + 1;
        }

        return ResponsiveScaffold(
          title: 'Statement of Outpatient Attendance',
          activeWorkspace: HealthCentreWorkspace.dhims2Reports,
          onWorkspaceSelected: widget.onNavigate,
          showBack: true,
          onBack: widget.onBack ??
              () => widget.onNavigate(HealthCentreWorkspace.monthlyReports),
          actions: [
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              onPressed: _pickMonth,
              icon: const Icon(Icons.calendar_month, size: 14),
              label: Text(
                _monthLabel,
                style: const TextStyle(fontSize: 12),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF111827),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
              onPressed: () => _printA4(
                meta,
                cells,
                uniqueAttendances.length,
                excludedSex,
              ),
              icon: const Icon(Icons.print_outlined, size: 16),
              label: const Text(
                'Print / Save A3 PDF',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 12),
          ],
          body: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Center(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: _statementDocument(
                        meta: meta,
                        cells: cells,
                        uniqueAttendancesCount: uniqueAttendances.length,
                        excludedSex: excludedSex,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _statementDocument({
    required ({
      String name,
      String region,
      String district,
      String subdistrict
    }) meta,
    required Map<int, Map<String, int>> cells,
    required int uniqueAttendancesCount,
    required int excludedSex,
  }) {
    const keys = [
      'ins_new_m',
      'ins_new_f',
      'ins_old_m',
      'ins_old_f',
      'non_new_m',
      'non_new_f',
      'non_old_m',
      'non_old_f',
    ];

    final colTotals = List<int>.filled(keys.length, 0);
    var grandTotal = 0;

    return Container(
      width: 794,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: const Color(0xFFCBD5E1)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'MINISTRY OF HEALTH • GHANA HEALTH SERVICE',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 1,
              color: Color(0xFF475569),
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'STATEMENT OF OUTPATIENT ATTENDANCE',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.5,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 16),
          _buildReportHeaderMeta(
            facilityName: meta.name,
            region: meta.region,
            district: meta.district,
            subdistrict: meta.subdistrict,
            periodLabelTitle: 'Month / Year',
            periodLabelValue:
                '${IdsrReports.formatMonthYear(_month)} ($_monthLabel)',
          ),
          const SizedBox(height: 12),
          Container(height: 1.5, color: const Color(0xFFCBD5E1)),
          const SizedBox(height: 12),
          Table(
            border: TableBorder.all(color: const Color(0xFFCBD5E1), width: 1),
            columnWidths: const {
              0: FixedColumnWidth(110),
              1: FixedColumnWidth(60),
              2: FixedColumnWidth(60),
              3: FixedColumnWidth(60),
              4: FixedColumnWidth(60),
              5: FixedColumnWidth(64),
              6: FixedColumnWidth(64),
              7: FixedColumnWidth(64),
              8: FixedColumnWidth(64),
              9: FixedColumnWidth(68),
            },
            children: [
              const TableRow(
                decoration: BoxDecoration(color: Color(0xFFE2E8F0)),
                children: [
                  _ThCell('AGE GROUP'),
                  _ThCell('INS NEW\nM'),
                  _ThCell('INS NEW\nF'),
                  _ThCell('INS OLD\nM'),
                  _ThCell('INS OLD\nF'),
                  _ThCell('NON NEW\nM'),
                  _ThCell('NON NEW\nF'),
                  _ThCell('NON OLD\nM'),
                  _ThCell('NON OLD\nF'),
                  _ThCell('ROW\nTOTAL'),
                ],
              ),
              ...List.generate(OpdDhims2Reports.ageBands.length, (band) {
                final bandName = OpdDhims2Reports.ageBands[band];
                final values = keys.map((k) => cells[band]?[k] ?? 0).toList();
                final rowTotal = values.fold(0, (a, b) => a + b);
                grandTotal += rowTotal;

                for (var i = 0; i < values.length; i++) {
                  colTotals[i] += values[i];
                }

                return TableRow(
                  children: [
                    _TdCell(bandName, align: TextAlign.left, isBold: true),
                    ...values.map(
                      (v) => _TdCell(
                        '$v',
                        isBold: v > 0,
                        textColor: v > 0
                            ? const Color(0xFF0F172A)
                            : const Color(0xFF94A3B8),
                      ),
                    ),
                    _TdCell(
                      '$rowTotal',
                      isBold: true,
                      textColor: rowTotal > 0
                          ? const Color(0xFF0F172A)
                          : const Color(0xFF94A3B8),
                    ),
                  ],
                );
              }),
              TableRow(
                decoration: const BoxDecoration(color: Color(0xFFF1F5F9)),
                children: [
                  const _TdCell('TOTAL', align: TextAlign.left, isBold: true),
                  ...colTotals.map((ct) => _TdCell('$ct', isBold: true)),
                  _TdCell('$grandTotal', isBold: true),
                ],
              ),
            ],
          ),
          if (excludedSex > 0) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFBEB),
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: const Color(0xFFFDE68A)),
              ),
              child: Text(
                '$excludedSex encounter(s) excluded from sex-disaggregated cells because recorded sex is not Male or Female.',
                style: const TextStyle(fontSize: 11, color: Color(0xFF92400E)),
              ),
            ),
          ],
          _buildReportEndorsementFooter(),
        ],
      ),
    );
  }
}

// =============================================================================
// 2. MONTHLY OUTPATIENT MORBIDITY RETURN SCREEN (GHS-DHIMS2-MOB-01)
// =============================================================================

class MonthlyMorbidityReportScreen extends StatefulWidget {
  final ValueChanged<HealthCentreWorkspace> onNavigate;
  final VoidCallback? onBack;

  const MonthlyMorbidityReportScreen({
    super.key,
    required this.onNavigate,
    this.onBack,
  });

  @override
  State<MonthlyMorbidityReportScreen> createState() =>
      _MonthlyMorbidityReportScreenState();
}

class _MonthlyMorbidityReportScreenState
    extends State<MonthlyMorbidityReportScreen> {
  DateTime _month = DateTime(2026, 10);

  String get _monthLabel =>
      '${_month.year}-${_month.month.toString().padLeft(2, '0')}';

  Future<void> _pickMonth() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _month,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
      helpText: 'Select reporting month',
    );
    if (picked != null) {
      setState(() => _month = DateTime(picked.year, picked.month));
    }
  }

  Future<void> _printA4(
    ({String name, String region, String district, String subdistrict}) meta,
    Map<String, List<int>> counts,
    int unmappedCount,
  ) async {
    final html = OpdPrintLayout.generateMorbidityA4Html(
      facilityName: meta.name,
      region: meta.region,
      district: meta.district,
      subdistrict: meta.subdistrict,
      month: _month,
      monthLabel: '${IdsrReports.formatMonthYear(_month)} ($_monthLabel)',
      counts: counts,
      unmappedCount: unmappedCount,
    );
    await PrintService.printHtmlDocument(
      html,
      jobTitle: 'Monthly Outpatient Morbidity Return - $_monthLabel',
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Monthly Morbidity Return ($_monthLabel) sent to A4 print / PDF export.',
          ),
          backgroundColor: const Color(0xFF0D766E),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<dynamic>>(
      future: Future.wait([
        HealthCentreLocalStore.instance.encounters.getEncounters(),
        HealthCentreLocalStore.instance.patients.getPatients(),
        HealthCentreLocalStore.instance.nhisClaims.getClaimDrafts(),
        HealthCentreLocalStore.instance.facility.getFacility(),
      ]),
      builder: (context, snapshot) {
        final encounters =
            snapshot.data?[0] as List<Encounter>? ?? const <Encounter>[];
        final patients =
            snapshot.data?[1] as List<Patient>? ?? const <Patient>[];
        final claims = snapshot.data?[2] as List<NhisClaimDraft>? ??
            const <NhisClaimDraft>[];
        final facility = snapshot.data?[3] as Facility?;
        final meta = _resolveFacilityMeta(facility);

        final monthEntries = OpdDhims2Reports.completedInMonth(
          encounters,
          _month,
        );
        final patientById = {
          for (final patient in patients) patient.id: patient
        };
        final gdrgByEncounter = {
          for (final claim in claims) claim.encounterId: claim.gdrgCandidate,
        };

        final counts = <String, List<int>>{};
        final unmapped = <Encounter>[];

        for (final encounter in monthEntries) {
          final patient = patientById[encounter.patientId];
          if (patient == null ||
              (patient.sex != 'Male' && patient.sex != 'Female')) {
            continue;
          }
          final band = OpdDhims2Reports.ageBandFor(
            patient.dateOfBirth,
            encounter.completedAt,
          );
          if (band < 0) continue;

          void record(String condition) {
            final values = counts.putIfAbsent(
              condition,
              () => List<int>.filled(24, 0),
            );
            values[(patient.sex == 'Male' ? 0 : 12) + band]++;
          }

          for (final condition
              in OpdDhims2Reports.morbidityConditions(encounter)) {
            record(condition);
          }
          if (OpdDhims2Reports.isReattendance(encounter)) {
            record('Re-Attendances');
          }
          if (OpdDhims2Reports.isInboundReferral(encounter)) {
            record('Referrals');
          }
          if (OpdDhims2Reports.isUnmappedNewDiagnosis(
            icd10Code: encounter.icd10Code,
            diagnosis: encounter.diagnosis,
          )) {
            unmapped.add(encounter);
          }
          for (final diagnosis in encounter.additionalDiagnoses) {
            if (diagnosis.status == 'NEW' &&
                OpdDhims2Reports.isUnmappedNewDiagnosis(
                  icd10Code: diagnosis.icd10Code,
                  diagnosis: diagnosis.diagnosis,
                )) {
              unmapped.add(encounter);
              break;
            }
          }
        }

        return ResponsiveScaffold(
          title: 'Monthly Outpatient Morbidity Return',
          activeWorkspace: HealthCentreWorkspace.dhims2Reports,
          onWorkspaceSelected: widget.onNavigate,
          showBack: true,
          onBack: widget.onBack ??
              () => widget.onNavigate(HealthCentreWorkspace.monthlyReports),
          actions: [
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              onPressed: _pickMonth,
              icon: const Icon(Icons.calendar_month, size: 14),
              label: Text(
                _monthLabel,
                style: const TextStyle(fontSize: 12),
              ),
            ),
            if (unmapped.isNotEmpty) ...[
              const SizedBox(width: 8),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                icon: const Icon(Icons.copy, size: 14),
                label: Text(
                  'Unmapped (${unmapped.length})',
                  style: const TextStyle(fontSize: 12),
                ),
                onPressed: () async {
                  final text = [
                    'encounter_id,icd10_code,diagnosis,nhis_claim_classification',
                    ...unmapped.map(
                      (e) =>
                          '${e.id},${e.icd10Code ?? ''},${e.diagnosis},${OpdDhims2Reports.nhisClassFor(e, gdrgByEncounter) ?? ''}',
                    ),
                  ].join('\n');
                  await Clipboard.setData(ClipboardData(text: text));
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Unmapped diagnosis review copied to clipboard.',
                        ),
                      ),
                    );
                  }
                },
              ),
            ],
            const SizedBox(width: 8),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF111827),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
              onPressed: () => _printA4(meta, counts, unmapped.length),
              icon: const Icon(Icons.print_outlined, size: 16),
              label: const Text(
                'Print / Save A3 PDF',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 12),
          ],
          body: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Center(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: _morbidityDocument(
                        meta: meta,
                        counts: counts,
                        unmappedCount: unmapped.length,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _morbidityDocument({
    required ({
      String name,
      String region,
      String district,
      String subdistrict
    }) meta,
    required Map<String, List<int>> counts,
    required int unmappedCount,
  }) {
    return Container(
      width: 1040,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: const Color(0xFFCBD5E1)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'MINISTRY OF HEALTH • GHANA HEALTH SERVICE',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 1,
              color: Color(0xFF475569),
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'MONTHLY OUTPATIENT MORBIDITY RETURN',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.5,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 12),
          _buildReportHeaderMeta(
            facilityName: meta.name,
            region: meta.region,
            district: meta.district,
            subdistrict: meta.subdistrict,
            periodLabelTitle: 'Month / Year',
            periodLabelValue:
                '${IdsrReports.formatMonthYear(_month)} ($_monthLabel)',
          ),
          const SizedBox(height: 10),
          Container(height: 1, color: const Color(0xFFCBD5E1)),
          const SizedBox(height: 10),
          Table(
            border: TableBorder.all(color: const Color(0xFFCBD5E1), width: 1),
            columnWidths: const {
              0: FixedColumnWidth(210),
              // Male 12 bands
              1: FixedColumnWidth(28), 2: FixedColumnWidth(28),
              3: FixedColumnWidth(28),
              4: FixedColumnWidth(28), 5: FixedColumnWidth(28),
              6: FixedColumnWidth(28),
              7: FixedColumnWidth(28), 8: FixedColumnWidth(28),
              9: FixedColumnWidth(28),
              10: FixedColumnWidth(28), 11: FixedColumnWidth(28),
              12: FixedColumnWidth(28),
              // Female 12 bands
              13: FixedColumnWidth(28), 14: FixedColumnWidth(28),
              15: FixedColumnWidth(28),
              16: FixedColumnWidth(28), 17: FixedColumnWidth(28),
              18: FixedColumnWidth(28),
              19: FixedColumnWidth(28), 20: FixedColumnWidth(28),
              21: FixedColumnWidth(28),
              22: FixedColumnWidth(28), 23: FixedColumnWidth(28),
              24: FixedColumnWidth(28),
              // Totals
              25: FixedColumnWidth(38),
              26: FixedColumnWidth(38),
              27: FixedColumnWidth(42),
            },
            children: [
              const TableRow(
                decoration: BoxDecoration(color: Color(0xFFE2E8F0)),
                children: [
                  _ThCell('Disease / Condition', align: TextAlign.left),
                  _ThCell('M\n<28d'),
                  _ThCell('M\n1-11'),
                  _ThCell('M\n1-4'),
                  _ThCell('M\n5-9'),
                  _ThCell('M\n10-14'),
                  _ThCell('M\n15-17'),
                  _ThCell('M\n18-19'),
                  _ThCell('M\n20-34'),
                  _ThCell('M\n35-49'),
                  _ThCell('M\n50-59'),
                  _ThCell('M\n60-69'),
                  _ThCell('M\n70+'),
                  _ThCell('F\n<28d'),
                  _ThCell('F\n1-11'),
                  _ThCell('F\n1-4'),
                  _ThCell('F\n5-9'),
                  _ThCell('F\n10-14'),
                  _ThCell('F\n15-17'),
                  _ThCell('F\n18-19'),
                  _ThCell('F\n20-34'),
                  _ThCell('F\n35-49'),
                  _ThCell('F\n50-59'),
                  _ThCell('F\n60-69'),
                  _ThCell('F\n70+'),
                  _ThCell('Tot\nM'),
                  _ThCell('Tot\nF'),
                  _ThCell('Grand\nTotal'),
                ],
              ),
              for (final group in OpdDhims2Reports.morbidityGroups) ...[
                TableRow(
                  decoration: const BoxDecoration(color: Color(0xFFF1F5F9)),
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 4),
                      child: Text(
                        group.name,
                        style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 10.5,
                            color: Color(0xFF1E293B)),
                      ),
                    ),
                    ...List.generate(27, (_) => const _TdCell('')),
                  ],
                ),
                for (final condition in group.conditions) ...[
                  () {
                    final values = counts[condition] ?? List<int>.filled(24, 0);
                    final totM = values.take(12).fold(0, (a, b) => a + b);
                    final totF = values.skip(12).fold(0, (a, b) => a + b);
                    final grand = totM + totF;
                    final hasCount = grand > 0;

                    return TableRow(
                      children: [
                        _TdCell(condition,
                            align: TextAlign.left, isBold: hasCount),
                        ...values.map(
                          (v) => _TdCell(
                            '$v',
                            isBold: v > 0,
                            textColor: v > 0
                                ? const Color(0xFF0F172A)
                                : const Color(0xFFCBD5E1),
                          ),
                        ),
                        _TdCell('$totM',
                            isBold: totM > 0,
                            textColor: totM > 0
                                ? const Color(0xFF0F172A)
                                : const Color(0xFFCBD5E1)),
                        _TdCell('$totF',
                            isBold: totF > 0,
                            textColor: totF > 0
                                ? const Color(0xFF0F172A)
                                : const Color(0xFFCBD5E1)),
                        _TdCell('$grand',
                            isBold: true,
                            textColor: grand > 0
                                ? const Color(0xFF0F172A)
                                : const Color(0xFFCBD5E1)),
                      ],
                    );
                  }(),
                ],
              ],
            ],
          ),
          _buildReportEndorsementFooter(),
        ],
      ),
    );
  }
}

// =============================================================================
// 3. IDSR WEEKLY RETURN SCREEN (NOTIFIABLE DISEASES AND EVENTS - SUSPECTED)
// =============================================================================

class IdsrWeeklyReportScreen extends StatefulWidget {
  final ValueChanged<HealthCentreWorkspace> onNavigate;
  final VoidCallback? onBack;

  const IdsrWeeklyReportScreen({
    super.key,
    required this.onNavigate,
    this.onBack,
  });

  @override
  State<IdsrWeeklyReportScreen> createState() => _IdsrWeeklyReportScreenState();
}

class _IdsrWeeklyReportScreenState extends State<IdsrWeeklyReportScreen> {
  DateTime _referenceDate = DateTime(2026, 10, 12);

  Future<void> _pickWeekDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _referenceDate,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
      helpText: 'Choose date to view its Epidemiological Week',
    );
    if (picked != null) {
      setState(() => _referenceDate = picked);
    }
  }

  void _previousWeek() {
    setState(() =>
        _referenceDate = _referenceDate.subtract(const Duration(days: 7)));
  }

  void _nextWeek() {
    setState(
        () => _referenceDate = _referenceDate.add(const Duration(days: 7)));
  }

  Future<void> _printA4(
    IdsrWeeklyReport report,
    ({String name, String region, String district, String subdistrict}) meta,
  ) async {
    final html = IdsrPrintLayout.generateWeeklyA4Html(
      report,
      region: meta.region,
      district: meta.district,
      subdistrict: meta.subdistrict,
    );
    await PrintService.printHtmlDocument(
      html,
      jobTitle: 'IDSR Weekly Return - ${report.epiWeekLabel}',
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'IDSR Weekly Return (${report.epiWeekLabel}) sent to A4 print / PDF export.',
          ),
          backgroundColor: const Color(0xFF0D766E),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<dynamic>>(
      future: Future.wait([
        HealthCentreLocalStore.instance.encounters.getEncounters(),
        HealthCentreLocalStore.instance.patients.getPatients(),
        HealthCentreLocalStore.instance.facility.getFacility(),
      ]),
      builder: (context, snapshot) {
        final encounters =
            snapshot.data?[0] as List<Encounter>? ?? const <Encounter>[];
        final patients =
            snapshot.data?[1] as List<Patient>? ?? const <Patient>[];
        final facility = snapshot.data?[2] as Facility?;
        final meta = _resolveFacilityMeta(facility);

        final patientById = {
          for (final patient in patients) patient.id: patient
        };

        final weeklyReport = IdsrReports.compileWeekly(
          encounters: encounters,
          patients: patientById,
          facilityName: meta.name,
          referenceDate: _referenceDate,
        );

        return ResponsiveScaffold(
          title: 'IDSR Weekly Return (Suspected)',
          activeWorkspace: HealthCentreWorkspace.dhims2Reports,
          onWorkspaceSelected: widget.onNavigate,
          showBack: true,
          onBack: widget.onBack ??
              () => widget.onNavigate(HealthCentreWorkspace.monthlyReports),
          actions: [
            IconButton(
              tooltip: 'Previous week',
              icon: const Icon(Icons.chevron_left, size: 18),
              onPressed: _previousWeek,
            ),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              onPressed: _pickWeekDate,
              icon: const Icon(Icons.calendar_today, size: 14),
              label: Text(
                weeklyReport.epiWeekLabel,
                style: const TextStyle(fontSize: 12),
              ),
            ),
            IconButton(
              tooltip: 'Next week',
              icon: const Icon(Icons.chevron_right, size: 18),
              onPressed: _nextWeek,
            ),
            const SizedBox(width: 4),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF111827),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
              onPressed: () => _printA4(weeklyReport, meta),
              icon: const Icon(Icons.print_outlined, size: 16),
              label: const Text(
                'Print / Save A3 PDF',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 12),
          ],
          body: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Center(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: _weeklyDocument(weeklyReport, meta),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _weeklyDocument(
    IdsrWeeklyReport report,
    ({String name, String region, String district, String subdistrict}) meta,
  ) {
    return Container(
      width: 794,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: const Color(0xFFCBD5E1)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'MINISTRY OF HEALTH • GHANA HEALTH SERVICE',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 1,
              color: Color(0xFF475569),
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'NOTIFIABLE DISEASES AND EVENTS (SUSPECTED)',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.5,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 18),
          _buildReportHeaderMeta(
            facilityName: report.facilityName,
            region: meta.region,
            district: meta.district,
            subdistrict: meta.subdistrict,
            periodLabelTitle: 'Epi Week / Year',
            periodLabelValue: report.epiWeekLabel,
          ),
          const SizedBox(height: 12),
          Container(height: 1.5, color: const Color(0xFFCBD5E1)),
          const SizedBox(height: 14),
          Table(
            border: TableBorder.all(color: const Color(0xFFCBD5E1), width: 1),
            columnWidths: const {
              0: FixedColumnWidth(42),
              1: FlexColumnWidth(4.2),
              2: FixedColumnWidth(110),
              3: FixedColumnWidth(85),
              4: FixedColumnWidth(125),
            },
            children: [
              const TableRow(
                decoration: BoxDecoration(color: Color(0xFFEFECE6)),
                children: [
                  _ThCell('#'),
                  _ThCell('Notifiable Diseases and Events',
                      align: TextAlign.left),
                  _ThCell('Suspected\nCases'),
                  _ThCell('Deaths'),
                  _ThCell('Lab confirmed\ncases'),
                ],
              ),
              ...report.rows.map((r) => TableRow(
                    children: [
                      _TdCell('${r.number}', isBold: true),
                      _TdCell(r.condition, align: TextAlign.left),
                      _TdCell(
                        '${r.suspected}',
                        isBold: r.suspected > 0,
                        textColor:
                            r.suspected > 0 ? const Color(0xFF0F172A) : null,
                      ),
                      _TdCell(
                        '${r.deaths}',
                        isBold: r.deaths > 0,
                        textColor:
                            r.deaths > 0 ? const Color(0xFFB91C1C) : null,
                      ),
                      _TdCell(
                        '${r.labConfirmed}',
                        isBold: r.labConfirmed > 0,
                        textColor:
                            r.labConfirmed > 0 ? const Color(0xFF0F172A) : null,
                      ),
                    ],
                  )),
              TableRow(
                decoration: const BoxDecoration(color: Color(0xFFF8FAFC)),
                children: [
                  const _TdCell('', isBold: true),
                  const _TdCell('TOTAL', align: TextAlign.left, isBold: true),
                  _TdCell('${report.totalSuspected}', isBold: true),
                  _TdCell(
                    '${report.totalDeaths}',
                    isBold: true,
                    textColor:
                        report.totalDeaths > 0 ? const Color(0xFFB91C1C) : null,
                  ),
                  _TdCell('${report.totalLabConfirmed}', isBold: true),
                ],
              ),
            ],
          ),
          _buildReportEndorsementFooter(),
        ],
      ),
    );
  }
}

// =============================================================================
// 4. MONTHLY IDSR REPORT SCREEN (NOTIFIABLE DISEASES AND EVENTS - MONTHLY)
// =============================================================================

class IdsrMonthlyReportScreen extends StatefulWidget {
  final ValueChanged<HealthCentreWorkspace> onNavigate;
  final VoidCallback? onBack;

  const IdsrMonthlyReportScreen({
    super.key,
    required this.onNavigate,
    this.onBack,
  });

  @override
  State<IdsrMonthlyReportScreen> createState() =>
      _IdsrMonthlyReportScreenState();
}

class _IdsrMonthlyReportScreenState extends State<IdsrMonthlyReportScreen> {
  DateTime _month = DateTime(2026, 10);

  String get _monthLabel =>
      '${_month.year}-${_month.month.toString().padLeft(2, '0')}';

  Future<void> _pickMonth() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _month,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
      helpText: 'Select reporting month',
    );
    if (picked != null) {
      setState(() => _month = DateTime(picked.year, picked.month));
    }
  }

  Future<void> _printA4(
    IdsrMonthlyReport report,
    ({String name, String region, String district, String subdistrict}) meta,
  ) async {
    final html = IdsrPrintLayout.generateMonthlyA4Html(
      report,
      region: meta.region,
      district: meta.district,
      subdistrict: meta.subdistrict,
    );
    await PrintService.printHtmlDocument(
      html,
      jobTitle: 'Monthly IDSR Report - ${report.monthLabel}',
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Monthly IDSR Report (${report.monthLabel}) sent to A4 print / PDF export.',
          ),
          backgroundColor: const Color(0xFF0D766E),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<dynamic>>(
      future: Future.wait([
        HealthCentreLocalStore.instance.encounters.getEncounters(),
        HealthCentreLocalStore.instance.patients.getPatients(),
        HealthCentreLocalStore.instance.facility.getFacility(),
      ]),
      builder: (context, snapshot) {
        final encounters =
            snapshot.data?[0] as List<Encounter>? ?? const <Encounter>[];
        final patients =
            snapshot.data?[1] as List<Patient>? ?? const <Patient>[];
        final facility = snapshot.data?[2] as Facility?;
        final meta = _resolveFacilityMeta(facility);

        final patientById = {
          for (final patient in patients) patient.id: patient
        };

        final monthlyReport = IdsrReports.compileMonthly(
          encounters: encounters,
          patients: patientById,
          facilityName: meta.name,
          month: _month,
        );

        return ResponsiveScaffold(
          title: 'Monthly IDSR Report',
          activeWorkspace: HealthCentreWorkspace.dhims2Reports,
          onWorkspaceSelected: widget.onNavigate,
          showBack: true,
          onBack: widget.onBack ??
              () => widget.onNavigate(HealthCentreWorkspace.monthlyReports),
          actions: [
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              onPressed: _pickMonth,
              icon: const Icon(Icons.calendar_month, size: 14),
              label: Text(
                _monthLabel,
                style: const TextStyle(fontSize: 12),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF111827),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
              onPressed: () => _printA4(monthlyReport, meta),
              icon: const Icon(Icons.print_outlined, size: 16),
              label: const Text(
                'Print / Save A3 PDF',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 12),
          ],
          body: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Center(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: _monthlyDocument(monthlyReport, meta),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _monthlyDocument(
    IdsrMonthlyReport report,
    ({String name, String region, String district, String subdistrict}) meta,
  ) {
    return Container(
      width: 794,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: const Color(0xFFCBD5E1)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'MINISTRY OF HEALTH • GHANA HEALTH SERVICE',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 1,
              color: Color(0xFF475569),
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'MONTHLY IDSR REPORT',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.5,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 2),
          const Text(
            'NOTIFIABLE DISEASES AND EVENTS',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
              color: Color(0xFF1E293B),
            ),
          ),
          const SizedBox(height: 16),
          _buildReportHeaderMeta(
            facilityName: report.facilityName,
            region: meta.region,
            district: meta.district,
            subdistrict: meta.subdistrict,
            periodLabelTitle: 'Month / Year',
            periodLabelValue: report.monthLabel,
          ),
          const SizedBox(height: 10),
          Container(height: 1.5, color: const Color(0xFFCBD5E1)),
          const SizedBox(height: 12),
          Table(
            border: TableBorder.all(color: const Color(0xFFCBD5E1), width: 1),
            columnWidths: const {
              0: FixedColumnWidth(38),
              1: FlexColumnWidth(4.2),
              2: FixedColumnWidth(105),
              3: FixedColumnWidth(80),
              4: FixedColumnWidth(120),
            },
            children: [
              const TableRow(
                decoration: BoxDecoration(color: Color(0xFFEFECE6)),
                children: [
                  _ThCell('#'),
                  _ThCell('Notifiable Diseases and Events',
                      align: TextAlign.left),
                  _ThCell('Suspected\nCases'),
                  _ThCell('Deaths'),
                  _ThCell('Lab confirmed\ncases'),
                ],
              ),
              ...report.rows.map((r) => TableRow(
                    children: [
                      _TdCell('${r.number}', isBold: true),
                      _TdCell(r.condition, align: TextAlign.left),
                      _TdCell(
                        '${r.suspected}',
                        isBold: r.suspected > 0,
                        textColor:
                            r.suspected > 0 ? const Color(0xFF0F172A) : null,
                      ),
                      _TdCell(
                        '${r.deaths}',
                        isBold: r.deaths > 0,
                        textColor:
                            r.deaths > 0 ? const Color(0xFFB91C1C) : null,
                      ),
                      _TdCell(
                        '${r.labConfirmed}',
                        isBold: r.labConfirmed > 0,
                        textColor:
                            r.labConfirmed > 0 ? const Color(0xFF0F172A) : null,
                      ),
                    ],
                  )),
              TableRow(
                decoration: const BoxDecoration(color: Color(0xFFF8FAFC)),
                children: [
                  const _TdCell('', isBold: true),
                  const _TdCell('TOTAL', align: TextAlign.left, isBold: true),
                  _TdCell('${report.totalSuspected}', isBold: true),
                  _TdCell(
                    '${report.totalDeaths}',
                    isBold: true,
                    textColor:
                        report.totalDeaths > 0 ? const Color(0xFFB91C1C) : null,
                  ),
                  _TdCell('${report.totalLabConfirmed}', isBold: true),
                ],
              ),
            ],
          ),
          _buildReportEndorsementFooter(),
        ],
      ),
    );
  }
}

// =============================================================================
// REUSABLE TABLE CELLS
// =============================================================================

class _ThCell extends StatelessWidget {
  final String text;
  final TextAlign align;

  const _ThCell(this.text, {this.align = TextAlign.center});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 6),
      child: Text(
        text,
        textAlign: align,
        style: const TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w800,
          color: Color(0xFF0F172A),
        ),
      ),
    );
  }
}

class _TdCell extends StatelessWidget {
  final String text;
  final TextAlign align;
  final bool isBold;
  final Color? textColor;

  const _TdCell(
    this.text, {
    this.align = TextAlign.center,
    this.isBold = false,
    this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 4),
      child: Text(
        text,
        textAlign: align,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: isBold ? FontWeight.w700 : FontWeight.w400,
          color: textColor ?? const Color(0xFF1E293B),
        ),
      ),
    );
  }
}
