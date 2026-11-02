import 'package:flutter/material.dart';
import 'package:health_centre_app/gs_healthos_hts.dart';
import 'package:health_centre_app/gs_healthos_onboarding.dart';

import '../../../core/data/health_centre_local_store.dart';
import '../../../core/security/clinical_licence_access.dart';
import '../../opd/domain/encounter.dart';
import '../../patients/domain/patient.dart';
import '../../family_planning/domain/family_planning.dart';
import '../../maternal/domain/maternal.dart';
import '../../child_health/domain/child_health.dart';
import '../../screening/domain/screening.dart';
import '../../diagnostics/domain/diagnostics.dart';
import '../../../shared/widgets/responsive_scaffold.dart';
import '../../../theme/gs_brand.dart';
import '../../../theme/gs_spacing.dart';

/// Source-compatible GHS continuous daily and longitudinal registers.
/// Rows are clean projections of saved clinical delivery events only;
/// staff never transcribe a second clinical record here.
class StandardRegistersScreen extends StatefulWidget {
  final ValueChanged<HealthCentreWorkspace> onNavigate;
  const StandardRegistersScreen({super.key, required this.onNavigate});

  @override
  State<StandardRegistersScreen> createState() =>
      _StandardRegistersScreenState();
}

class _StandardRegistersScreenState extends State<StandardRegistersScreen> {
  DateTime _date = DateTime.now();
  bool _showAllDates = false;
  _RegisterType? _selectedRegister;
  final ScrollController _tableScrollCtrl = ScrollController();
  final HtsEvaluationRepository _htsRepo = HtsEvaluationRepository();
  bool _htsInitialised = false;

  @override
  void dispose() {
    _tableScrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() {
        _date = picked;
        _showAllDates = false;
      });
    }
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  bool _matchesDate(DateTime d) => _showAllDates || _sameDay(d, _date);

  Future<List<HtsEpisode>> _loadHtsEpisodes() async {
    final fac = OnboardingService.instance.facility;
    final facId = fac?.id ?? 'fac-hc-01';
    if (!_htsInitialised) {
      await _htsRepo.init(facId);
      _htsInitialised = true;
    }
    return _htsRepo.getEpisodes(facilityId: facId);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<dynamic>>(
      future: Future.wait([
        HealthCentreLocalStore.instance.encounters.getEncounters(),
        HealthCentreLocalStore.instance.patients.getPatients(),
        HealthCentreLocalStore.instance.familyPlanning.getFpRecords(),
        _loadHtsEpisodes(),
        HealthCentreLocalStore.instance.maternal.getPregnancies(),
        HealthCentreLocalStore.instance.maternal.getAncVisits(),
        HealthCentreLocalStore.instance.maternal.getDeliveries(),
        HealthCentreLocalStore.instance.maternal.getPncVisits(),
        HealthCentreLocalStore.instance.childHealth.getChildRecords(),
        HealthCentreLocalStore.instance.childHealth.getVaccineDoses(),
        HealthCentreLocalStore.instance.screening.getTbScreenings(),
        HealthCentreLocalStore.instance.diagnostics.getOrders(),
        HealthCentreLocalStore.instance.diagnostics.getResults(),
      ]),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return ResponsiveScaffold(
            title: 'Registers',
            activeWorkspace: HealthCentreWorkspace.reports,
            onWorkspaceSelected: widget.onNavigate,
            body: const Center(child: CircularProgressIndicator()),
          );
        }

        final encounters =
            snapshot.data?[0] as List<Encounter>? ?? const <Encounter>[];
        final patients =
            snapshot.data?[1] as List<Patient>? ?? const <Patient>[];
        final fpRecords = snapshot.data?[2] as List<FpClientRecord>? ??
            const <FpClientRecord>[];
        final htcEpisodes =
            snapshot.data?[3] as List<HtsEpisode>? ?? const <HtsEpisode>[];
        final pregnancies = snapshot.data?[4] as List<PregnancyRecord>? ??
            const <PregnancyRecord>[];
        final ancVisits =
            snapshot.data?[5] as List<AncVisit>? ?? const <AncVisit>[];
        final deliveries = snapshot.data?[6] as List<DeliveryRecord>? ??
            const <DeliveryRecord>[];
        final pncVisits =
            snapshot.data?[7] as List<PncVisit>? ?? const <PncVisit>[];
        final childRecords = snapshot.data?[8] as List<ChildHealthRecord>? ??
            const <ChildHealthRecord>[];
        final vaccineDoses =
            snapshot.data?[9] as List<VaccineDose>? ?? const <VaccineDose>[];
        final tbScreenings = snapshot.data?[10] as List<TbScreeningRecord>? ??
            const <TbScreeningRecord>[];
        final diagnosticOrders = snapshot.data?[11] as List<DiagnosticOrder>? ??
            const <DiagnosticOrder>[];
        final diagnosticResults =
            snapshot.data?[12] as List<DiagnosticResult>? ??
                const <DiagnosticResult>[];

        Patient? patientForId(String id) =>
            patients.where((p) => p.id == id).firstOrNull;

        if (_selectedRegister == null) {
          return ResponsiveScaffold(
            title: 'Continuous Registers',
            activeWorkspace: HealthCentreWorkspace.reports,
            onWorkspaceSelected: widget.onNavigate,
            body: _registerHome(
              context,
              opdCount: encounters.where((e) => !e.isDraft).length,
              consultingCount: encounters
                  .where((e) =>
                      !e.isDraft &&
                      (e.diagnosis.isNotEmpty || e.icd10Code != null))
                  .length,
              ancCount: ancVisits.length,
              deliveryCount: deliveries.length,
              pncCount: pncVisits.length,
              cwcCount: childRecords.length + vaccineDoses.length,
              fpDailyCount: fpRecords.length,
              fpNewCount: fpRecords
                  .where((r) => r.acceptorType == AcceptorType.newAcceptor)
                  .length,
              tbCount: tbScreenings.length,
              htcCount: htcEpisodes.length,
              labCount: diagnosticOrders.length,
            ),
          );
        }

        return ResponsiveScaffold(
          title: _selectedRegister!.title,
          activeWorkspace: HealthCentreWorkspace.reports,
          onWorkspaceSelected: widget.onNavigate,
          showBack: true,
          onBack: () => setState(() => _selectedRegister = null),
          body: Column(
            children: [
              _dateBar(),
              Expanded(
                child: switch (_selectedRegister!) {
                  _RegisterType.opd => _opdRegister(encounters, patientForId),
                  _RegisterType.consulting => _consultingRegister(
                      encounters,
                      patientForId,
                    ),
                  _RegisterType.anc => _ancRegister(
                      ancVisits,
                      pregnancies,
                      patientForId,
                    ),
                  _RegisterType.delivery => _deliveryRegister(
                      deliveries,
                      patientForId,
                    ),
                  _RegisterType.pnc => _pncRegister(
                      pncVisits,
                      patientForId,
                    ),
                  _RegisterType.cwc => _cwcRegister(
                      childRecords,
                      vaccineDoses,
                      patientForId,
                    ),
                  _RegisterType.fpDailyLog => _fpDailyLogRegister(
                      fpRecords,
                      patientForId,
                    ),
                  _RegisterType.fpClientRegister => _fpClientRegister(
                      fpRecords,
                      patientForId,
                    ),
                  _RegisterType.tbScreening => _tbScreeningRegister(
                      tbScreenings,
                      patientForId,
                    ),
                  _RegisterType.htc => _htcRegister(
                      context,
                      htcEpisodes,
                    ),
                  _RegisterType.lab => _labRegister(
                      diagnosticOrders,
                      diagnosticResults,
                      patientForId,
                    ),
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _registerHome(
    BuildContext context, {
    required int opdCount,
    required int consultingCount,
    required int ancCount,
    required int deliveryCount,
    required int pncCount,
    required int cwcCount,
    required int fpDailyCount,
    required int fpNewCount,
    required int tbCount,
    required int htcCount,
    required int labCount,
  }) {
    final brand = context.gsBrand;
    final policy = ClinicalLicenceAccess.instance;
    final registers = [
      (
        _RegisterType.opd,
        Icons.medical_services_outlined,
        'OPD Attendance Register',
        'Official GHS notebook register ($opdCount total line-list entries)',
      ),
      (
        _RegisterType.consulting,
        Icons.assignment_outlined,
        'Consulting Room Register',
        'Clinical triage, diagnosis & medicines register ($consultingCount entries)',
      ),
      (
        _RegisterType.anc,
        Icons.pregnant_woman_outlined,
        'Antenatal Care (ANC) Register',
        'GHS maternal registration, dating, IPTp & visits ($ancCount records)',
      ),
      (
        _RegisterType.delivery,
        Icons.child_friendly_outlined,
        'Labor & Delivery Register',
        'Maternal birth outcomes & essential newborn care ($deliveryCount deliveries)',
      ),
      (
        _RegisterType.pnc,
        Icons.baby_changing_station_outlined,
        'Postnatal Care (PNC) Register',
        'Early 48h, Day 6 and 6-week mother & infant care ($pncCount visits)',
      ),
      (
        _RegisterType.cwc,
        Icons.vaccines_outlined,
        'Child Health (CWC) Register',
        'Child Welfare Clinic vaccinations & WHO growth monitoring ($cwcCount events)',
      ),
      (
        _RegisterType.fpDailyLog,
        Icons.calendar_today_outlined,
        'FP Daily Log Book (Attendance)',
        'Routine family planning client visits & commodities ($fpDailyCount entries)',
      ),
      (
        _RegisterType.fpClientRegister,
        Icons.person_add_alt_1_outlined,
        'FP Client Register (New Acceptors)',
        'New acceptor enrolments & 12-month follow-up grid ($fpNewCount clients)',
      ),
      if (policy.isGroupActive('healthos_tb'))
        (
          _RegisterType.tbScreening,
          Icons.health_and_safety_outlined,
          'TB Screening & Presumptive Register',
          'NTP adult/child screening, presumptive & specimen dispatch ($tbCount records)',
        ),
      if (policy.isGroupActive('healthos_hiv'))
        (
          _RegisterType.htc,
          Icons.biotech_outlined,
          'HIV Testing & Counselling (HTC) Register',
          'NACP official 28-column client testing line list ($htcCount records)',
        ),
      (
        _RegisterType.lab,
        Icons.science_outlined,
        'GHS Laboratory Register',
        'Specimen collection, bench results & verification line list ($labCount records)',
      ),
    ];

    return ListView(
      padding: const EdgeInsets.all(GSSpacing.phonePagePadding),
      children: [
        Text(
          'GHS Continuous Source Registers',
          style: Theme.of(context)
              .textTheme
              .titleLarge
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: GSSpacing.xs),
        Text(
          'Select an official register below to view its continuous line list.',
          style: TextStyle(color: brand.muted),
        ),
        const SizedBox(height: GSSpacing.base),
        ...registers.map(
          (reg) => Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: Icon(reg.$2, color: brand.primary),
              title: Text(reg.$3,
                  style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text(reg.$4),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => setState(() => _selectedRegister = reg.$1),
            ),
          ),
        ),
      ],
    );
  }

  Widget _dateBar() => Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        color: const Color(0xFFF3F0EA),
        child: Row(
          children: [
            Icon(
              _showAllDates ? Icons.view_list_outlined : Icons.event_available,
              size: 20,
              color: Colors.brown.shade800,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                _showAllDates
                    ? 'Showing ALL records across all dates'
                    : 'Date: ${_date.day}/${_date.month}/${_date.year}',
                style:
                    const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
              ),
            ),
            if (!_showAllDates) ...[
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  visualDensity: VisualDensity.compact,
                ),
                onPressed: _pickDate,
                icon: const Icon(Icons.calendar_month, size: 16),
                label: const Text('Change Date'),
              ),
              const SizedBox(width: 8),
            ],
            FilterChip(
              label: Text(_showAllDates ? 'Filter by Date' : 'Show All'),
              selected: _showAllDates,
              onSelected: (val) => setState(() => _showAllDates = val),
              visualDensity: VisualDensity.compact,
            ),
          ],
        ),
      );

  Widget _table(List<DataColumn> columns, List<DataRow> rows) {
    if (rows.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.inbox_outlined, size: 48, color: Colors.grey),
              const SizedBox(height: 12),
              Text(
                _showAllDates
                    ? 'No records found in this register'
                    : 'No entries for ${_date.day}/${_date.month}/${_date.year}',
                style: const TextStyle(
                    fontWeight: FontWeight.w600, color: Colors.grey),
              ),
              const SizedBox(height: 8),
              if (!_showAllDates)
                TextButton.icon(
                  onPressed: () => setState(() => _showAllDates = true),
                  icon: const Icon(Icons.visibility_outlined),
                  label: const Text('Show all dates'),
                ),
            ],
          ),
        ),
      );
    }
    return Scrollbar(
      controller: _tableScrollCtrl,
      thumbVisibility: true,
      child: SingleChildScrollView(
        controller: _tableScrollCtrl,
        scrollDirection: Axis.horizontal,
        child: DataTable(
          showCheckboxColumn: false,
          columnSpacing: 18,
          horizontalMargin: 20,
          headingRowHeight: 48,
          dataRowMinHeight: 50,
          dataRowMaxHeight: 68,
          headingRowColor: const WidgetStatePropertyAll(Color(0xFFF3F0EA)),
          dividerThickness: 1,
          showBottomBorder: true,
          columns: columns,
          rows: rows,
        ),
      ),
    );
  }

  String _sex(Patient? p) => p?.sex == 'Female'
      ? 'F'
      : p?.sex == 'Male'
          ? 'M'
          : '—';

  String _age(Patient? p) => p?.formattedAge ?? '—';

  Widget _wrappedText(String value, {double width = 160}) => SizedBox(
        width: width,
        child: Text(
          value,
          maxLines: 2,
          softWrap: true,
          overflow: TextOverflow.ellipsis,
        ),
      );

  // ==============================================================
  // 1. OPD ATTENDANCE REGISTER (OPD register.jpg)
  // ==============================================================
  Widget _opdRegister(
    List<Encounter> encounters,
    Patient? Function(String) patientForId,
  ) {
    final rows = encounters
        .where((e) => !e.isDraft && _matchesDate(e.completedAt))
        .toList()
      ..sort((a, b) => b.completedAt.compareTo(a.completedAt));

    return _table(
      const [
        DataColumn(label: Text('S/N')),
        DataColumn(label: Text('DATE')),
        DataColumn(label: Text('FOLDER NO')),
        DataColumn(label: Text('NAME')),
        DataColumn(label: Text('ADDRESS')),
        DataColumn(label: Text('AGE')),
        DataColumn(label: Text('SEX')),
        DataColumn(label: Text('STATUS')),
        DataColumn(label: Text('NHIS')),
      ],
      rows.asMap().entries.map((entry) {
        final enc = entry.value;
        final p = patientForId(enc.patientId);
        final dt = enc.completedAt;
        return DataRow(
          onSelectChanged: (_) => _showDetailModal(
            title: 'OPD Attendance Entry',
            fields: {
              'Serial Number': '${entry.key + 1}',
              'Date of Visit': '${dt.day}/${dt.month}/${dt.year}',
              'Folder Number': p?.folderNumber ?? enc.patientId,
              'Patient Full Name': p?.fullName ?? 'Unknown',
              'Community / Address': p?.community ?? '—',
              'Age': p?.formattedAge ?? '—',
              'Sex': p?.sex ?? '—',
              'Attendance Status':
                  enc.caseClassification == 'NEW' ? 'New Case' : 'Old Case',
              'Insurance Status':
                  p?.sponsorType == 'NHIS' ? 'Insured (NHIS)' : 'Non-Insured',
              'Service Point': 'General OPD / Consulting',
            },
          ),
          cells: [
            DataCell(Text('${entry.key + 1}')),
            DataCell(Text('${dt.day}/${dt.month}/${dt.year % 100}')),
            DataCell(Text(p?.folderNumber ?? '—')),
            DataCell(_wrappedText(p?.fullName ?? 'Unknown', width: 170)),
            DataCell(_wrappedText(p?.community ?? '—', width: 150)),
            DataCell(Text(_age(p))),
            DataCell(Text(_sex(p))),
            DataCell(Text(enc.caseClassification == 'NEW' ? 'New' : 'Old')),
            DataCell(Text(p?.sponsorType == 'NHIS' ? 'Yes' : 'No')),
          ],
        );
      }).toList(),
    );
  }

  // ==============================================================
  // 2. CONSULTING ROOM REGISTER (Consulting room register.jpg)
  // ==============================================================
  Widget _consultingRegister(
    List<Encounter> encounters,
    Patient? Function(String) patientForId,
  ) {
    final rows = encounters
        .where((e) => !e.isDraft && _matchesDate(e.completedAt))
        .toList()
      ..sort((a, b) => b.completedAt.compareTo(a.completedAt));

    return _table(
      const [
        DataColumn(label: Text('S/N')),
        DataColumn(label: Text('DATE')),
        DataColumn(label: Text('FOLDER NO')),
        DataColumn(label: Text('PATIENT NAME')),
        DataColumn(label: Text('AGE')),
        DataColumn(label: Text('SEX')),
        DataColumn(label: Text('PROVISIONAL DIAGNOSIS')),
        DataColumn(label: Text('PRINCIPAL DIAGNOSIS')),
        DataColumn(label: Text('MEDICINES PRESCRIBED')),
        DataColumn(label: Text('MEDICINES DISPENSED')),
      ],
      rows.asMap().entries.map((entry) {
        final enc = entry.value;
        final p = patientForId(enc.patientId);
        final dt = enc.completedAt;
        final rx =
            enc.prescribedMedicines.map((m) => m.medicineName).join(', ');
        final disp =
            enc.dispensedMedicines.map((m) => m.medicineName).join(', ');
        return DataRow(
          onSelectChanged: (_) => _showDetailModal(
            title: 'Consulting Room Encounter',
            fields: {
              'Date': '${dt.day}/${dt.month}/${dt.year}',
              'Folder / ID': p?.folderNumber ?? enc.patientId,
              'Patient Name': p?.fullName ?? 'Unknown',
              'Age / Sex': '${p?.formattedAge ?? "—"} • ${p?.sex ?? "—"}',
              'Address': p?.community ?? '—',
              'Provisional Diagnosis': enc.provisionalDiagnosis ?? '—',
              'Principal Diagnosis': '${enc.icd10Code ?? "—"} ${enc.diagnosis}',
              'Principal Status': enc.principalDiagnosisStatus ?? '—',
              'Secondary Diagnosis': enc.secondaryDiagnosis ?? '—',
              'Prescriptions': rx.isEmpty ? 'None' : rx,
              'Dispensed Medicines': disp.isEmpty ? 'None' : disp,
              'Outcome': enc.outcome,
            },
          ),
          cells: [
            DataCell(Text('${entry.key + 1}')),
            DataCell(Text('${dt.day}/${dt.month}/${dt.year % 100}')),
            DataCell(Text(p?.folderNumber ?? '—')),
            DataCell(_wrappedText(p?.fullName ?? 'Unknown', width: 160)),
            DataCell(Text(_age(p))),
            DataCell(Text(_sex(p))),
            DataCell(_wrappedText(enc.provisionalDiagnosis ?? '—', width: 160)),
            DataCell(_wrappedText('${enc.icd10Code ?? "—"} ${enc.diagnosis}',
                width: 170)),
            DataCell(_wrappedText(rx.isEmpty ? '—' : rx, width: 160)),
            DataCell(_wrappedText(disp.isEmpty ? '—' : disp, width: 160)),
          ],
        );
      }).toList(),
    );
  }

  // ==============================================================
  // 3. ANTENATAL CARE (ANC) REGISTER (ANC Register.jpg)
  // ==============================================================
  Widget _ancRegister(
    List<AncVisit> visits,
    List<PregnancyRecord> pregnancies,
    Patient? Function(String) patientForId,
  ) {
    final rows = visits.where((v) => _matchesDate(v.visitDate)).toList()
      ..sort((a, b) => b.visitDate.compareTo(a.visitDate));

    return _table(
      const [
        DataColumn(label: Text('S/N')),
        DataColumn(label: Text('DATE')),
        DataColumn(label: Text('ANC REG NO')),
        DataColumn(label: Text('CLIENT NAME')),
        DataColumn(label: Text('AGE')),
        DataColumn(label: Text('GRAV/PAR')),
        DataColumn(label: Text('GA (WKS)')),
        DataColumn(label: Text('BP')),
        DataColumn(label: Text('WEIGHT')),
        DataColumn(label: Text('HB (G/DL)')),
        DataColumn(label: Text('URINE')),
        DataColumn(label: Text('IPTp')),
        DataColumn(label: Text('TT/Td')),
        DataColumn(label: Text('LLIN')),
        DataColumn(label: Text('HIV / SYPH')),
        DataColumn(label: Text('NEXT APPT')),
      ],
      rows.asMap().entries.map((entry) {
        final v = entry.value;
        final p = patientForId(v.patientId);
        final preg =
            pregnancies.where((pr) => pr.id == v.pregnancyId).firstOrNull;
        final dt = v.visitDate;
        return DataRow(
          onSelectChanged: (_) => _showDetailModal(
            title: 'ANC Register Record',
            fields: {
              'Visit Date': '${dt.day}/${dt.month}/${dt.year}',
              'Pregnancy ID': preg?.id ?? '—',
              'Client Name': p?.fullName ?? 'Unknown',
              'Age': p?.formattedAge ?? '—',
              'Gravida / Parity':
                  'G${preg?.gravida ?? "—"} P${preg?.parity ?? "—"}',
              'Gestational Age': '${v.gestationalAgeWeeks} weeks',
              'Blood Pressure':
                  v.systolic != null ? '${v.systolic}/${v.diastolic}' : '—',
              'Weight': v.weightKg != null ? '${v.weightKg} kg' : '—',
              'Fundal Height':
                  v.fundalHeightCm != null ? '${v.fundalHeightCm} cm' : '—',
              'Hemoglobin (Hb)': v.visitHb != null ? '${v.visitHb} g/dL' : '—',
              'Urine Test':
                  'Alb: ${v.urineProtein ?? "—"}, Sug: ${v.urineSugar ?? "—"}',
              'IPTp / SP Dose':
                  v.iptpDose != null ? 'IPTp-${v.iptpDose}' : 'None',
              'TT / Td Vaccine':
                  v.tetanusDose != null ? '${v.tetanusDose}' : 'None',
              'LLIN Distributed': v.llinGiven ? 'Yes' : 'No',
              'Syphilis Screening': v.syphilisTestResult ?? 'Not done',
              'Next Appointment Date': v.nextVisitDate ?? '—',
            },
          ),
          cells: [
            DataCell(Text('${entry.key + 1}')),
            DataCell(Text('${dt.day}/${dt.month}/${dt.year % 100}')),
            DataCell(Text(preg != null
                ? (p?.folderNumber ?? preg.id.substring(0, 6))
                : '—')),
            DataCell(_wrappedText(p?.fullName ?? 'Unknown', width: 160)),
            DataCell(Text(_age(p))),
            DataCell(Text('G${preg?.gravida ?? "—"} P${preg?.parity ?? "—"}')),
            DataCell(Text('${v.gestationalAgeWeeks}')),
            DataCell(Text(
                v.systolic != null ? '${v.systolic}/${v.diastolic}' : '—')),
            DataCell(Text(v.weightKg != null ? '${v.weightKg}' : '—')),
            DataCell(Text(v.visitHb != null ? '${v.visitHb}' : '—')),
            DataCell(Text(v.urineProtein ?? '—')),
            DataCell(Text(v.iptpDose != null ? 'SP${v.iptpDose}' : '—')),
            DataCell(Text(v.tetanusDose ?? '—')),
            DataCell(Text(v.llinGiven ? 'Yes' : 'No')),
            DataCell(Text(v.syphilisTestResult ?? '—')),
            DataCell(Text(v.nextVisitDate ?? '—')),
          ],
        );
      }).toList(),
    );
  }

  // ==============================================================
  // 4. LABOR & DELIVERY REGISTER
  // ==============================================================
  Widget _deliveryRegister(
    List<DeliveryRecord> deliveries,
    Patient? Function(String) patientForId,
  ) {
    final rows = deliveries.where((d) => _matchesDate(d.deliveryDate)).toList()
      ..sort((a, b) => b.deliveryDate.compareTo(a.deliveryDate));

    return _table(
      const [
        DataColumn(label: Text('S/N')),
        DataColumn(label: Text('DATE/TIME')),
        DataColumn(label: Text("MOTHER'S NAME")),
        DataColumn(label: Text('AGE')),
        DataColumn(label: Text('GA')),
        DataColumn(label: Text('MODE')),
        DataColumn(label: Text('OUTCOME')),
        DataColumn(label: Text('BABY SEX')),
        DataColumn(label: Text('WEIGHT (KG)')),
        DataColumn(label: Text('APGAR')),
        DataColumn(label: Text('VIT K1')),
        DataColumn(label: Text('STATUS')),
        DataColumn(label: Text('ATTENDANT')),
      ],
      rows.asMap().entries.map((entry) {
        final d = entry.value;
        final p = patientForId(d.patientId);
        final dt = d.deliveryDate;
        return DataRow(
          onSelectChanged: (_) => _showDetailModal(
            title: 'Delivery Register Entry',
            fields: {
              'Delivery Date': '${dt.day}/${dt.month}/${dt.year}',
              "Mother's Name": p?.fullName ?? 'Unknown',
              'Age': p?.formattedAge ?? '—',
              'Gestational Age': d.gestationalAgeWeeks != null
                  ? '${d.gestationalAgeWeeks} weeks'
                  : '—',
              'Delivery Mode': d.deliveryMode,
              'Outcome': d.outcome,
              'Baby Sex': d.babySex,
              'Birth Weight': '${d.birthWeightKg} kg',
              'APGAR Scores':
                  '1m: ${d.apgarScore1Min} • 5m: ${d.apgarScore5Min}',
              'Vitamin K1 Given': d.babyVitaminKDate != null ? 'Yes' : 'No',
              'Eye Care (Prophylaxis)': d.babyEyeCareGiven ? 'Yes' : 'No',
              'Chlorhexidine Cord Care': d.babyCordCareGiven ? 'Yes' : 'No',
              'Immediate Breastfeeding':
                  d.earlyBreastfeedingInitiated ? 'Yes (within 30m)' : 'No',
              'Mother Status': d.uterusCondition ?? 'Alive & Well',
              'Attendant / Midwife': d.attendantName ?? d.workerId,
            },
          ),
          cells: [
            DataCell(Text('${entry.key + 1}')),
            DataCell(Text('${dt.day}/${dt.month}/${dt.year % 100}')),
            DataCell(_wrappedText(p?.fullName ?? 'Unknown', width: 160)),
            DataCell(Text(_age(p))),
            DataCell(Text(d.gestationalAgeWeeks != null
                ? '${d.gestationalAgeWeeks}'
                : '—')),
            DataCell(Text(d.deliveryMode)),
            DataCell(Text(d.outcome)),
            DataCell(Text(d.babySex)),
            DataCell(Text('${d.birthWeightKg}')),
            DataCell(Text('${d.apgarScore1Min}/${d.apgarScore5Min}')),
            DataCell(Text(d.babyVitaminKDate != null ? 'Yes' : 'No')),
            DataCell(Text(d.uterusCondition ?? 'Well')),
            DataCell(Text(d.attendantName ?? d.workerId)),
          ],
        );
      }).toList(),
    );
  }

  // ==============================================================
  // 5. POSTNATAL CARE (PNC) REGISTER
  // ==============================================================
  Widget _pncRegister(
    List<PncVisit> visits,
    Patient? Function(String) patientForId,
  ) {
    final rows = visits.where((v) => _matchesDate(v.visitDate)).toList()
      ..sort((a, b) => b.visitDate.compareTo(a.visitDate));

    return _table(
      const [
        DataColumn(label: Text('S/N')),
        DataColumn(label: Text('VISIT DATE')),
        DataColumn(label: Text("CLIENT NAME")),
        DataColumn(label: Text('AGE')),
        DataColumn(label: Text('TARGET')),
        DataColumn(label: Text('PNC TIMING')),
        DataColumn(label: Text('BP')),
        DataColumn(label: Text('HB (G/DL)')),
        DataColumn(label: Text('VITAMIN A')),
        DataColumn(label: Text('PPFP ACCEPTED')),
        DataColumn(label: Text('STAFF')),
      ],
      rows.asMap().entries.map((entry) {
        final v = entry.value;
        final p = patientForId(v.patientId);
        final dt = v.visitDate;
        return DataRow(
          onSelectChanged: (_) => _showDetailModal(
            title: 'PNC Register Entry',
            fields: {
              'Visit Date': '${dt.day}/${dt.month}/${dt.year}',
              'Client Name': p?.fullName ?? 'Unknown',
              'Age': p?.formattedAge ?? '—',
              'Target Checkup':
                  v.target == 'MOTHER' ? 'Mother' : 'Newborn Baby',
              'PNC Timing': v.timing,
              'Blood Pressure': v.maternalSys != null
                  ? '${v.maternalSys}/${v.maternalDia}'
                  : '—',
              'Hemoglobin (Hb)':
                  v.postpartumHb != null ? '${v.postpartumHb} g/dL' : '—',
              'Lochia / Involution': v.lochia ?? v.fundalInvolution ?? 'Normal',
              'Vitamin A Given':
                  v.birthImmunizationsGiven == true ? 'Yes' : '—',
              'Postpartum FP Accepted': v.fpMethodOfChoice ??
                  (v.familyPlanningCounseling != null ? 'Yes' : 'No'),
              'Remarks': v.notes ?? 'None',
            },
          ),
          cells: [
            DataCell(Text('${entry.key + 1}')),
            DataCell(Text('${dt.day}/${dt.month}/${dt.year % 100}')),
            DataCell(_wrappedText(p?.fullName ?? 'Unknown', width: 160)),
            DataCell(Text(_age(p))),
            DataCell(Text(v.target)),
            DataCell(Text(v.timing)),
            DataCell(Text(v.maternalSys != null
                ? '${v.maternalSys}/${v.maternalDia}'
                : '—')),
            DataCell(Text(v.postpartumHb != null ? '${v.postpartumHb}' : '—')),
            DataCell(Text(v.birthImmunizationsGiven == true ? 'Yes' : '—')),
            DataCell(Text(v.fpMethodOfChoice ??
                (v.familyPlanningCounseling != null ? 'Yes' : 'No'))),
            DataCell(Text(v.workerId)),
          ],
        );
      }).toList(),
    );
  }

  // ==============================================================
  // 6. CHILD HEALTH (CWC) REGISTER
  // ==============================================================
  Widget _cwcRegister(
    List<ChildHealthRecord> childRecords,
    List<VaccineDose> vaccineDoses,
    Patient? Function(String) patientForId,
  ) {
    final rows = childRecords.where((c) => _matchesDate(c.visitDate)).toList()
      ..sort((a, b) => b.visitDate.compareTo(a.visitDate));

    return _table(
      const [
        DataColumn(label: Text('S/N')),
        DataColumn(label: Text('DATE')),
        DataColumn(label: Text('CHILD NAME')),
        DataColumn(label: Text('AGE (M)')),
        DataColumn(label: Text('SEX')),
        DataColumn(label: Text('WEIGHT (KG)')),
        DataColumn(label: Text('HEIGHT (CM)')),
        DataColumn(label: Text('GROWTH STATUS')),
        DataColumn(label: Text('VACCINES GIVEN')),
        DataColumn(label: Text('VITAMIN A')),
        DataColumn(label: Text('NEXT APPT')),
      ],
      rows.asMap().entries.map((entry) {
        final c = entry.value;
        final p = patientForId(c.patientId);
        final dt = c.visitDate;
        final dosesOnVisit = vaccineDoses
            .where((vd) =>
                vd.patientId == c.patientId &&
                vd.givenDate.startsWith(dt.toIso8601String().substring(0, 10)))
            .map((vd) => vd.vaccineCode)
            .join(', ');
        final ageMonths = p?.ageMonths;
        final ageStr = ageMonths != null ? '$ageMonths' : '—';
        return DataRow(
          onSelectChanged: (_) => _showDetailModal(
            title: 'CWC Register Entry',
            fields: {
              'Date of Visit': '${dt.day}/${dt.month}/${dt.year}',
              'Child Name': p?.fullName ?? 'Unknown',
              'Date of Birth': p?.dateOfBirth ?? '—',
              'Age (Months)': ageMonths != null ? '$ageMonths months' : '—',
              'Sex': p?.sex ?? '—',
              'Caregiver / Mother': p?.nextOfKinName ?? '—',
              'Weight': '${c.weightKg} kg',
              'Height / Length': c.heightCm != null ? '${c.heightCm} cm' : '—',
              'Growth Status (WHO)': c.growthStatus,
              'Vaccines Administered':
                  dosesOnVisit.isNotEmpty ? dosesOnVisit : 'None today',
              'Vitamin A Supplement': c.vitaminAGiven ? 'Yes' : 'No',
              'Next Appointment': c.nextVisitDate ?? '—',
            },
          ),
          cells: [
            DataCell(Text('${entry.key + 1}')),
            DataCell(Text('${dt.day}/${dt.month}/${dt.year % 100}')),
            DataCell(_wrappedText(p?.fullName ?? 'Unknown', width: 160)),
            DataCell(Text(ageStr)),
            DataCell(Text(_sex(p))),
            DataCell(Text('${c.weightKg}')),
            DataCell(Text(c.heightCm != null ? '${c.heightCm}' : '—')),
            DataCell(Text(c.growthStatus)),
            DataCell(_wrappedText(dosesOnVisit.isEmpty ? '—' : dosesOnVisit,
                width: 150)),
            DataCell(Text(c.vitaminAGiven ? 'Yes' : 'No')),
            DataCell(Text(c.nextVisitDate ?? '—')),
          ],
        );
      }).toList(),
    );
  }

  // ==============================================================
  // 7. FAMILY PLANNING DAILY LOG BOOK (ATTENDANCE) (FP dialy Log.jpg)
  // ==============================================================
  Widget _fpDailyLogRegister(
    List<FpClientRecord> records,
    Patient? Function(String) patientForId,
  ) {
    final rows = records.where((r) => _matchesDate(r.registeredDate)).toList()
      ..sort((a, b) => b.registeredDate.compareTo(a.registeredDate));

    return _table(
      const [
        DataColumn(label: Text('S/N')),
        DataColumn(label: Text('DATE')),
        DataColumn(label: Text('FOLDER / FP NO')),
        DataColumn(label: Text('CLIENT NAME')),
        DataColumn(label: Text('AGE')),
        DataColumn(label: Text('CATEGORY')),
        DataColumn(label: Text('METHOD PROVIDED')),
        DataColumn(label: Text('QTY')),
        DataColumn(label: Text('BP')),
        DataColumn(label: Text('WT (KG)')),
        DataColumn(label: Text('NEXT APPT')),
      ],
      rows.asMap().entries.map((entry) {
        final r = entry.value;
        final p = patientForId(r.patientId);
        final dt = r.registeredDate;
        final bp = (r.bloodPressureSys != null && r.bloodPressureDia != null)
            ? '${r.bloodPressureSys!.toInt()}/${r.bloodPressureDia!.toInt()}'
            : (r.bloodPressureSys != null
                ? '${r.bloodPressureSys!.toInt()}'
                : '—');
        final wt = r.weightKg != null ? '${r.weightKg} kg' : '—';
        return DataRow(
          onSelectChanged: (_) => _showDetailModal(
            title: 'FP Daily Log Book Entry',
            fields: {
              'Date of Visit': '${dt.day}/${dt.month}/${dt.year}',
              'Client Name': p?.fullName ?? 'Unknown',
              'Folder Number': p?.folderNumber ?? r.patientId,
              'Age': p?.formattedAge ?? '—',
              'Acceptor Category': r.acceptorType.label,
              'Method Provided': r.primaryMethod.label,
              'Quantity Dispensed': '${r.quantityDispensed}',
              'Batch Number': r.batchNumber ?? '—',
              'Blood Pressure': bp,
              'Weight': wt,
              'Next Appointment Date': r.nextAppointmentDate ?? '—',
              'Officer / Provider': r.workerId,
              'Notes': r.notes ?? 'None',
            },
          ),
          cells: [
            DataCell(Text('${entry.key + 1}')),
            DataCell(Text('${dt.day}/${dt.month}/${dt.year % 100}')),
            DataCell(Text(p?.folderNumber ?? '—')),
            DataCell(_wrappedText(p?.fullName ?? 'Unknown', width: 160)),
            DataCell(Text(_age(p))),
            DataCell(Text(r.acceptorType == AcceptorType.newAcceptor
                ? 'New'
                : 'Continuing')),
            DataCell(_wrappedText(r.primaryMethod.label, width: 160)),
            DataCell(Text('${r.quantityDispensed}')),
            DataCell(Text(bp)),
            DataCell(Text(r.weightKg != null ? '${r.weightKg}' : '—')),
            DataCell(Text(r.nextAppointmentDate ?? '—')),
          ],
        );
      }).toList(),
    );
  }

  // ==============================================================
  // 8. FAMILY PLANNING CLIENT REGISTER (NEW ACCEPTORS) (FP register.jpg)
  // ==============================================================
  Widget _fpClientRegister(
    List<FpClientRecord> records,
    Patient? Function(String) patientForId,
  ) {
    final rows = records
        .where((r) =>
            r.acceptorType == AcceptorType.newAcceptor &&
            _matchesDate(r.registeredDate))
        .toList()
      ..sort((a, b) => b.registeredDate.compareTo(a.registeredDate));

    return _table(
      const [
        DataColumn(label: Text('S/N')),
        DataColumn(label: Text('REG. DATE')),
        DataColumn(label: Text('CLIENT NAME')),
        DataColumn(label: Text('AGE')),
        DataColumn(label: Text('MARITAL STATUS')),
        DataColumn(label: Text('FIRST EVER')),
        DataColumn(label: Text('METHOD CHOSEN')),
        DataColumn(label: Text('QTY')),
        DataColumn(label: Text('NEXT APPT')),
      ],
      rows.asMap().entries.map((entry) {
        final r = entry.value;
        final p = patientForId(r.patientId);
        final dt = r.registeredDate;
        return DataRow(
          onSelectChanged: (_) => _showDetailModal(
            title: 'FP New Acceptor Register Entry',
            fields: {
              'Registration Date': '${dt.day}/${dt.month}/${dt.year}',
              'Client Name': p?.fullName ?? 'Unknown',
              'Folder Number': p?.folderNumber ?? r.patientId,
              'Age': p?.formattedAge ?? '—',
              'Marital Status': 'Married / In Union',
              'Acceptor Status': 'First Time In Life (New Acceptor)',
              'Method Chosen': r.primaryMethod.label,
              'Quantity Issued': '${r.quantityDispensed}',
              'Next Scheduled Visit': r.nextAppointmentDate ?? '—',
              '12-Month Follow-Up Status': 'Active User (Month 1)',
            },
          ),
          cells: [
            DataCell(Text('${entry.key + 1}')),
            DataCell(Text('${dt.day}/${dt.month}/${dt.year % 100}')),
            DataCell(_wrappedText(p?.fullName ?? 'Unknown', width: 160)),
            DataCell(Text(_age(p))),
            const DataCell(Text('Married')),
            const DataCell(Text('Yes (First Time)')),
            DataCell(_wrappedText(r.primaryMethod.label, width: 160)),
            DataCell(Text('${r.quantityDispensed}')),
            DataCell(Text(r.nextAppointmentDate ?? '—')),
          ],
        );
      }).toList(),
    );
  }

  // ==============================================================
  // 9. TB SCREENING & PRESUMPTIVE REGISTER (TB screening1.jpg & 2)
  // ==============================================================
  Widget _tbScreeningRegister(
    List<TbScreeningRecord> records,
    Patient? Function(String) patientForId,
  ) {
    final rows = records.where((r) => _matchesDate(r.screeningDate)).toList()
      ..sort((a, b) => b.screeningDate.compareTo(a.screeningDate));

    return _table(
      const [
        DataColumn(label: Text('S/N')),
        DataColumn(label: Text('DATE')),
        DataColumn(label: Text('CLIENT NAME')),
        DataColumn(label: Text('AGE')),
        DataColumn(label: Text('SEX')),
        DataColumn(label: Text('POPULATION')),
        DataColumn(label: Text('SYMPTOMS')),
        DataColumn(label: Text('PRESUMPTIVE TB')),
        DataColumn(label: Text('SAMPLE COLLECTED')),
        DataColumn(label: Text('DESTINATION LAB')),
        DataColumn(label: Text('DISPATCH DATE')),
      ],
      rows.asMap().entries.map((entry) {
        final r = entry.value;
        final p = patientForId(r.patientId);
        final dt = r.screeningDate;
        final symptoms = [
          if (r.cough) 'Cough (${r.coughDuration ?? ">=2w"})',
          if (r.fever || r.childFever) 'Fever',
          if (r.lossOfWeight || r.malnutrition) 'Weight Loss',
          if (r.nightSweats) 'Night Sweats',
          if (r.contactOfPtbPatient || r.childContactOfPtbPatient) 'TB Contact',
        ].join(', ');
        final sampleDt = r.sampleCollectionDate;
        final sentDt = r.sampleSentDate;
        return DataRow(
          onSelectChanged: (_) => _showDetailModal(
            title: 'TB Screening & Presumptive Record',
            fields: {
              'Screening Date': '${dt.day}/${dt.month}/${dt.year}',
              'Client Name': p?.fullName ?? 'Unknown',
              'Age / Sex': '${p?.formattedAge ?? "—"} • ${p?.sex ?? "—"}',
              'Population Group':
                  r.isChild ? 'Child (<15 yrs)' : 'Adult (>=15 yrs)',
              'Screened Symptoms':
                  symptoms.isEmpty ? 'No active symptoms' : symptoms,
              'Presumptive TB Status':
                  r.isPresumptiveTb ? 'PRESUMPTIVE TB CASE' : 'Not Presumptive',
              'Sputum Sample Collected': r.sampleCollected ? 'Yes' : 'No',
              'Sample Collection Date': sampleDt != null
                  ? '${sampleDt.day}/${sampleDt.month}/${sampleDt.year}'
                  : '—',
              'Destination Laboratory': r.sampleSentToLabDestination ?? '—',
              'Sample Dispatch Date': sentDt != null
                  ? '${sentDt.day}/${sentDt.month}/${sentDt.year}'
                  : '—',
              'Outcome': r.outcome,
              'Screening Officer': r.workerId,
            },
          ),
          cells: [
            DataCell(Text('${entry.key + 1}')),
            DataCell(Text('${dt.day}/${dt.month}/${dt.year % 100}')),
            DataCell(_wrappedText(p?.fullName ?? 'Unknown', width: 160)),
            DataCell(Text(_age(p))),
            DataCell(Text(_sex(p))),
            DataCell(Text(r.isChild ? 'Child' : 'Adult')),
            DataCell(
                _wrappedText(symptoms.isEmpty ? 'None' : symptoms, width: 160)),
            DataCell(Text(
              r.isPresumptiveTb ? 'PRESUMPTIVE' : 'Negative',
              style: TextStyle(
                fontWeight:
                    r.isPresumptiveTb ? FontWeight.bold : FontWeight.normal,
                color: r.isPresumptiveTb
                    ? Colors.red.shade900
                    : Colors.green.shade900,
              ),
            )),
            DataCell(Text(r.sampleCollected ? 'Yes' : 'No')),
            DataCell(
                _wrappedText(r.sampleSentToLabDestination ?? '—', width: 140)),
            DataCell(Text(sentDt != null
                ? '${sentDt.day}/${sentDt.month}/${sentDt.year % 100}'
                : '—')),
          ],
        );
      }).toList(),
    );
  }

  // ==============================================================
  // 10. HIV TESTING & COUNSELLING (HTC) REGISTER (28 Columns)
  // ==============================================================
  Widget _htcRegister(BuildContext context, List<HtsEpisode> episodes) {
    final rows = episodes.where((e) {
      if (_showAllDates) return true;
      final parts = e.registerRow.dateOfVisit.split('/');
      if (parts.length >= 3) {
        final d = int.tryParse(parts[0]);
        final m = int.tryParse(parts[1]);
        final y = int.tryParse(parts[2]);
        if (d != null && m != null && y != null) {
          final year = y < 100 ? 2000 + y : y;
          return _date.day == d && _date.month == m && _date.year == year;
        }
      }
      return false;
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          color: const Color(0xFFF9F7F3),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'GHS / NACP Standard 28-Column Line List (${rows.length} records)',
                style:
                    const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              ),
              FilledButton.tonalIcon(
                onPressed: () {
                  final fac = OnboardingService.instance.facility;
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => HtsWorkspaceScreen(
                        facilityId: fac?.id ?? 'fac-hc-01',
                        facilityName: fac?.name ?? 'Kpassa Health Centre',
                        isHealthCentre: false,
                        canInitiateArt: false,
                        onBack: () => Navigator.of(context).pop(),
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.open_in_new, size: 16),
                label: const Text('Open HIV Service'),
              ),
            ],
          ),
        ),
        Expanded(
          child: _table(
            const [
              DataColumn(label: Text('1. S/N')),
              DataColumn(label: Text('2. VISIT DATE')),
              DataColumn(label: Text('3. CLIENT NAME')),
              DataColumn(label: Text('4. PHONE')),
              DataColumn(label: Text('5. ADDRESS')),
              DataColumn(label: Text('6. FOLDER NO')),
              DataColumn(label: Text('7. NHIS (HIN) NO')),
              DataColumn(label: Text('8. GHANA CARD')),
              DataColumn(label: Text('9. SEX')),
              DataColumn(label: Text('10. AGE')),
              DataColumn(label: Text('11. MARITAL')),
              DataColumn(label: Text('12. ENTRY POINT')),
              DataColumn(label: Text('13. LOCATION')),
              DataColumn(label: Text('14. TESTING POINT')),
              DataColumn(label: Text('15. MODALITY')),
              DataColumn(label: Text('16. CLIENT TYPE')),
              DataColumn(label: Text('17. STANDARD Q')),
              DataColumn(label: Text('18. ORAQUICK')),
              DataColumn(label: Text('19. BIOLINE')),
              DataColumn(label: Text('20. FINAL RESULT')),
              DataColumn(label: Text('21. HIV TYPE')),
              DataColumn(label: Text('22. PREV POS')),
              DataColumn(label: Text('23. LINKED CARE')),
              DataColumn(label: Text('24. LINKED PREV')),
              DataColumn(label: Text('25. PREV TYPE')),
              DataColumn(label: Text('26. COMMENTS')),
              DataColumn(label: Text('27. PROVIDER')),
              DataColumn(label: Text('28. ORGANISATION')),
            ],
            rows.asMap().entries.map((entry) {
              final ep = entry.value;
              final r = ep.registerRow;
              final isPos = r.finalTestResult.toUpperCase().contains('POS');
              final isNeg = r.finalTestResult.toUpperCase().contains('NEG');
              return DataRow(
                onSelectChanged: (_) => _showHtc28ColumnModal(context, r),
                cells: [
                  DataCell(Text('${r.serialNo ?? entry.key + 1}')),
                  DataCell(Text(r.dateOfVisit)),
                  DataCell(_wrappedText(r.clientName, width: 160)),
                  DataCell(Text(r.phoneNumber ?? '—')),
                  DataCell(_wrappedText(r.traceableAddress ?? '—', width: 140)),
                  DataCell(Text(r.registrationNumber)),
                  DataCell(Text(r.nhisNumber ?? '—')),
                  DataCell(Text(r.ecowasGhanaCardNumber ?? '—')),
                  DataCell(Text(r.sex)),
                  DataCell(Text(r.dateOfBirthOrAge)),
                  DataCell(Text(r.maritalStatus)),
                  DataCell(Text(r.entryPoint)),
                  DataCell(Text(r.serviceLocation)),
                  DataCell(Text(r.testingPoint)),
                  DataCell(Text(r.testingModality)),
                  DataCell(Text(r.clientType)),
                  DataCell(Text(r.assay1StandardQ)),
                  DataCell(Text(r.assay2OraQuick ?? '—')),
                  DataCell(Text(r.assay3AbbottBioline ?? '—')),
                  DataCell(
                    Text(
                      r.finalTestResult,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: isPos
                            ? Colors.red.shade900
                            : (isNeg
                                ? Colors.green.shade900
                                : Colors.amber.shade900),
                      ),
                    ),
                  ),
                  DataCell(Text(r.hivType ?? '—')),
                  DataCell(Text(r.previouslyTestedPositive ? 'Yes' : 'No')),
                  DataCell(Text(r.linkedToHivCare ? 'Yes' : 'No')),
                  DataCell(Text(r.linkedToPrevention ? 'Yes' : 'No')),
                  DataCell(Text(r.preventionServiceType ?? '—')),
                  DataCell(_wrappedText(r.comments ?? '—', width: 140)),
                  DataCell(Text(r.serviceProviderName)),
                  DataCell(_wrappedText(r.organisation, width: 160)),
                ],
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  void _showDetailModal({
    required String title,
    required Map<String, String> fields,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        height: MediaQuery.of(ctx).size.height * 0.8,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 18),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(ctx).pop(),
                ),
              ],
            ),
            const Divider(),
            Expanded(
              child: ListView(
                children: fields.entries.map((entry) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 150,
                          child: Text(
                            entry.key,
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: Colors.grey.shade700,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            entry.value,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton.tonal(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Close Details'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showHtc28ColumnModal(BuildContext ctx, HtcRegisterRow2025 r) {
    final theme = Theme.of(ctx);
    final isPos = r.finalTestResult.toUpperCase().contains('POS');
    final isNeg = r.finalTestResult.toUpperCase().contains('NEG');

    Widget buildRow(String colNo, String colLabel, String value,
        {bool isHighlight = false, Color? valColor}) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 28,
              child: Text(
                '$colNo.',
                style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                    color: Colors.grey),
              ),
            ),
            Expanded(
              flex: 4,
              child: Text(
                colLabel,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: isHighlight ? FontWeight.w700 : FontWeight.w500,
                  color: isHighlight ? Colors.black87 : Colors.black54,
                ),
              ),
            ),
            Expanded(
              flex: 5,
              child: Text(
                value,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: isHighlight ? FontWeight.w800 : FontWeight.w600,
                  color: valColor ??
                      (isHighlight
                          ? theme.colorScheme.primary
                          : Colors.black87),
                ),
              ),
            ),
          ],
        ),
      );
    }

    showModalBottomSheet(
      context: ctx,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        height: MediaQuery.of(ctx).size.height * 0.85,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        padding: const EdgeInsets.all(20),
        child: ListView(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'HTC Register — 28 Columns',
                        style: theme.textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        'NASCP Official Client Line List (October 2025)',
                        style: theme.textTheme.bodySmall
                            ?.copyWith(color: Colors.grey.shade600),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(ctx).pop(),
                ),
              ],
            ),
            const Divider(),
            buildRow('1', 'Serial Number', '${r.serialNo ?? 1}'),
            buildRow('2', 'Date of Visit', r.dateOfVisit),
            buildRow('3', 'Name of Client', r.clientName, isHighlight: true),
            buildRow('4', 'Phone Number', r.phoneNumber ?? 'None recorded'),
            buildRow('5', 'Traceable Address',
                r.traceableAddress ?? 'None recorded'),
            buildRow('6', 'Registration / Folder Number', r.registrationNumber,
                isHighlight: true),
            buildRow('7', 'NHIS Number (HIN)', r.nhisNumber ?? 'None'),
            buildRow('8', 'ECOWAS ID Number (Ghana Card)',
                r.ecowasGhanaCardNumber ?? 'None'),
            buildRow('9', 'Sex (M/F)', r.sex),
            buildRow('10', 'Date of Birth / Age', r.dateOfBirthOrAge),
            buildRow('11', 'Marital Status', r.maritalStatus),
            buildRow('12', 'Entry Point', r.entryPoint),
            buildRow('13', 'Service Location', r.serviceLocation),
            buildRow('14', 'Testing Point', r.testingPoint),
            buildRow('15', 'Testing Modality', r.testingModality),
            buildRow('16', 'Type of Client', r.clientType),
            buildRow('17', 'Standard Q', r.assay1StandardQ, isHighlight: true),
            buildRow('18', 'OraQuick', r.assay2OraQuick ?? 'Not indicated'),
            buildRow('19', 'Abbott Bioline',
                r.assay3AbbottBioline ?? 'Not indicated'),
            buildRow(
              '20',
              'Final Test Result',
              r.finalTestResult,
              isHighlight: true,
              valColor: isPos
                  ? Colors.red.shade900
                  : (isNeg ? Colors.green.shade900 : Colors.amber.shade900),
            ),
            buildRow('21', 'HIV Type', r.hivType ?? 'N/A'),
            buildRow('22', 'Previously Tested Positive',
                r.previouslyTestedPositive ? 'Yes' : 'No'),
            buildRow(
                '23', 'Linked to HIV Care', r.linkedToHivCare ? 'Yes' : 'No',
                isHighlight: r.linkedToHivCare),
            buildRow('24', 'Linked to HIV Prevention Service',
                r.linkedToPrevention ? 'Yes' : 'No'),
            buildRow('25', 'Type of HIV Prevention Service',
                r.preventionServiceType ?? 'None'),
            buildRow('26', 'Comments / Remarks', r.comments ?? 'None'),
            buildRow('27', 'Service Provider Name', r.serviceProviderName),
            buildRow('28', 'Organisation', r.organisation),
            const SizedBox(height: 20),
            FilledButton.tonal(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Close'),
            ),
          ],
        ),
      ),
    );
  }

  // ==============================================================
  // 11. GHS LABORATORY REGISTER
  // ==============================================================
  Widget _labRegister(
    List<DiagnosticOrder> orders,
    List<DiagnosticResult> results,
    Patient? Function(String) patientForId,
  ) {
    final rows = orders.where((o) => _matchesDate(o.orderedAt)).toList()
      ..sort((a, b) => b.orderedAt.compareTo(a.orderedAt));

    return _table(
      const [
        DataColumn(label: Text('S/N')),
        DataColumn(label: Text('DATE/TIME')),
        DataColumn(label: Text('ACCESSION / ID')),
        DataColumn(label: Text('FOLDER NO')),
        DataColumn(label: Text('PATIENT NAME')),
        DataColumn(label: Text('AGE / SEX')),
        DataColumn(label: Text('REQUESTING SERVICE')),
        DataColumn(label: Text('INVESTIGATION(S)')),
        DataColumn(label: Text('SPECIMEN')),
        DataColumn(label: Text('RESULTS')),
        DataColumn(label: Text('STATUS')),
        DataColumn(label: Text('VERIFIED BY / REFERRAL')),
      ],
      rows.asMap().entries.map((entry) {
        final order = entry.value;
        final res = results.where((r) => r.orderId == order.id).firstOrNull;
        final resultText = res != null && res.items.isNotEmpty
            ? res.items.map((i) => '${i.testName}: ${i.resultValue}').join('; ')
            : (order.isReferredOut
                ? 'Referred to ${order.referredToFacility ?? "External Lab"}'
                : (order.status == LabOrderStatus.completed ||
                        order.status == LabOrderStatus.verified
                    ? 'Completed'
                    : 'Pending analysis'));

        return DataRow(
          cells: [
            DataCell(Text('${entry.key + 1}')),
            DataCell(Text(
              '${order.orderedAt.day.toString().padLeft(2, '0')}/${order.orderedAt.month.toString().padLeft(2, '0')}/${order.orderedAt.year} ${order.orderedAt.hour.toString().padLeft(2, '0')}:${order.orderedAt.minute.toString().padLeft(2, '0')}',
            )),
            DataCell(Text(order.accessionNumber ?? order.id)),
            DataCell(Text(order.patientFolderNumber)),
            DataCell(Text(order.patientName)),
            DataCell(Text('${order.patientAge} / ${order.patientGender}')),
            DataCell(Text(order.requestingService)),
            DataCell(_wrappedText(
              order.tests.map((t) => t.shortLabel).join(', '),
              width: 180,
            )),
            DataCell(Text(order.specimenDetails ??
                order.tests.map((t) => t.specimen).toSet().join(', '))),
            DataCell(_wrappedText(resultText, width: 220)),
            DataCell(Text(order.status.label)),
            DataCell(Text(order.isReferredOut
                ? 'Referred: ${order.referredToFacility ?? ""}'
                : (res?.verifiedBy ?? '—'))),
          ],
        );
      }).toList(),
    );
  }
}

enum _RegisterType {
  opd('OPD Attendance Register'),
  consulting('Consulting Room Register'),
  anc('Antenatal Care (ANC) Register'),
  delivery('Labor & Delivery Register'),
  pnc('Postnatal Care (PNC) Register'),
  cwc('Child Health (CWC) Register'),
  fpDailyLog('FP Daily Log Book (Attendance)'),
  fpClientRegister('FP Client Register (New Acceptors)'),
  tbScreening('TB Screening & Presumptive Register'),
  htc('HIV Testing & Counselling (HTC) Register'),
  lab('GHS Laboratory Register');

  const _RegisterType(this.title);
  final String title;
}
