import 'package:flutter/material.dart';

import '../../../theme/gs_brand.dart';
import '../../../theme/gs_spacing.dart';
import '../../../core/data/health_centre_local_store.dart';
import '../../../core/domain/facility.dart';
import '../../../core/domain/worker.dart';
import '../../../shared/widgets/responsive_scaffold.dart';
import '../../../shared/widgets/guard_banner.dart';
import '../domain/epi_management.dart';
import 'epi_annual_target_form_screen.dart';

class EpiManagementScreen extends StatefulWidget {
  final ValueChanged<HealthCentreWorkspace> onNavigate;
  final bool configurationOnly;
  const EpiManagementScreen({
    super.key,
    required this.onNavigate,
    this.configurationOnly = false,
  });
  @override
  State<EpiManagementScreen> createState() => _EpiManagementScreenState();
}

class _EpiManagementScreenState extends State<EpiManagementScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  Facility? _facility;
  Worker? _worker;
  List<EpiAnnualTargets> _targets = [];
  List<EpiSessionPlan> _plans = [];
  List<EpiSessionExecution> _executions = [];
  @override
  void initState() {
    super.initState();
    _tabs = TabController(
      length: widget.configurationOnly ? 1 : 3,
      vsync: this,
    );
    _load();
  }

  Future<void> _load() async {
    final s = HealthCentreLocalStore.instance;
    final data = await Future.wait([
      s.facility.getFacility(),
      s.workers.getActiveWorker(),
      s.childHealth.getEpiAnnualTargets(),
      s.childHealth.getEpiSessionPlans(),
      s.childHealth.getEpiSessionExecutions(),
    ]);
    if (mounted) {
      setState(() {
        _facility = data[0] as Facility?;
        _worker = data[1] as Worker?;
        _targets = data[2] as List<EpiAnnualTargets>;
        _plans = data[3] as List<EpiSessionPlan>;
        _executions = data[4] as List<EpiSessionExecution>;
      });
    }
  }

  bool get _canManage =>
      _worker?.hasPermission(WorkerPermission.facilityManage) ?? false;
  String get _monthKey =>
      '${_month.year}-${_month.month.toString().padLeft(2, '0')}';
  @override
  Widget build(BuildContext context) => ResponsiveScaffold(
    title: widget.configurationOnly
        ? 'Facility Configuration · EPI Targets'
        : 'Vaccination Sessions & Report',
    activeWorkspace: widget.configurationOnly
        ? HealthCentreWorkspace.settings
        : HealthCentreWorkspace.childHealth,
    onWorkspaceSelected: widget.onNavigate,
    showBack: true,
    onBack: () {
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      } else {
        widget.onNavigate(
          widget.configurationOnly
              ? HealthCentreWorkspace.settings
              : HealthCentreWorkspace.childHealth,
        );
      }
    },
    body: Column(
      children: [
        if (!widget.configurationOnly)
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(child: Text('Reporting month: $_monthKey')),
                IconButton(
                  icon: const Icon(Icons.chevron_left),
                  onPressed: () => setState(
                    () => _month = DateTime(_month.year, _month.month - 1),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_right),
                  onPressed: () => setState(
                    () => _month = DateTime(_month.year, _month.month + 1),
                  ),
                ),
              ],
            ),
          ),
        TabBar(
          controller: _tabs,
          isScrollable: true,
          tabs: [
            const Tab(text: 'Annual Targets'),
            if (!widget.configurationOnly) ...const [
              Tab(text: 'Session Planner'),
              Tab(text: 'Monthly Report'),
            ],
          ],
        ),
        Expanded(
          child: TabBarView(
            controller: _tabs,
            children: [
              _targetsTab(),
              if (!widget.configurationOnly) _sessionsTab(),
              if (!widget.configurationOnly) _reportTab(),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _targetsTab() {
    final brand =
        Theme.of(context).extension<GSBrandExtension>() ??
        GSBrandExtension.godsway;
    final yearTargets = _targets
        .where((t) => t.targetYear == _month.year)
        .toList();
    final hasTarget = yearTargets.isNotEmpty;
    final currentTarget = hasTarget ? yearTargets.first : null;

    return ListView(
      padding: const EdgeInsets.all(GSSpacing.md),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'EPI Annual Demographic Targets · ${_month.year}',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'District-provided denominators; setup once per year for vaccination coverage calculations.',
                    style: TextStyle(fontSize: 12, color: brand.muted),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: GSSpacing.md),
        if (!_canManage) ...[
          const GuardBanner(
            title: 'READ ONLY · FACILITY ADMIN ACCESS REQUIRED',
            message:
                'Only facility administrators with configuration permissions can setup or update annual EPI target allocations to avoid conflicting records.',
            severity: GuardBannerSeverity.info,
          ),
          const SizedBox(height: GSSpacing.md),
        ],
        if (hasTarget && currentTarget != null) ...[
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(brand.cardRadius),
              side: BorderSide(color: brand.border),
            ),
            child: Padding(
              padding: const EdgeInsets.all(GSSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: currentTarget.isApproved
                              ? const Color(0xFFDCFCE7)
                              : const Color(0xFFFEF3C7),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: currentTarget.isApproved
                                ? const Color(0xFF16A34A)
                                : const Color(0xFFD97706),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              currentTarget.isApproved
                                  ? Icons.verified
                                  : Icons.pending_outlined,
                              size: 14,
                              color: currentTarget.isApproved
                                  ? const Color(0xFF166534)
                                  : const Color(0xFF92400E),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${currentTarget.version} · ${currentTarget.status.toUpperCase()}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: currentTarget.isApproved
                                    ? const Color(0xFF166534)
                                    : const Color(0xFF92400E),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      Text(
                        'Ref: ${currentTarget.allocationReference}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: brand.muted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: GSSpacing.md),
                  Text(
                    'Source: ${currentTarget.sourceAgency}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  Text(
                    'Effective from: ${currentTarget.effectiveFrom.toIso8601String().substring(0, 10)}',
                    style: TextStyle(fontSize: 12, color: brand.muted),
                  ),
                  const SizedBox(height: GSSpacing.md),
                  const Divider(),
                  const SizedBox(height: GSSpacing.sm),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      _targetStatChip('A: Total Population', currentTarget.inputs.totalPopulation?.toString() ?? '—', brand),
                      _targetStatChip('B: Infants 0–11 Annual', currentTarget.inputs.infants011AnnualTarget?.toString() ?? '—', brand),
                      _targetStatChip('C: Infants 0–11 Monthly', currentTarget.inputs.infants011MonthlyTarget?.toString() ?? '—', brand),
                      _targetStatChip('D: Expected Preg. Annual', currentTarget.inputs.expectedPregnancy?.toString() ?? '—', brand),
                      _targetStatChip('E: Expected Preg. Monthly', currentTarget.inputs.expectedPregnancyMonthlyTarget?.toString() ?? '—', brand),
                      _targetStatChip('Children 12–23 Annual', currentTarget.inputs.children1223AnnualTarget?.toString() ?? '—', brand),
                      _targetStatChip('Children 12–23 Monthly', currentTarget.inputs.children1223MonthlyTarget?.toString() ?? '—', brand),
                      _targetStatChip('Persons 15+ Target', currentTarget.inputs.persons15PlusTarget?.toString() ?? '—', brand),
                      _targetStatChip(
                        'Fixed Sessions (Annual / Monthly)',
                        currentTarget.inputs.plannedFixedSessionsAnnual == null
                            ? '—'
                            : '${currentTarget.inputs.plannedFixedSessionsAnnual} yr (${currentTarget.inputs.plannedFixedSessionsMonthly}/mo)',
                        brand,
                      ),
                      _targetStatChip(
                        'Outreach Sessions (Annual / Monthly)',
                        currentTarget.inputs.plannedOutreachSessionsAnnual == null
                            ? '—'
                            : '${currentTarget.inputs.plannedOutreachSessionsAnnual} yr (${currentTarget.inputs.plannedOutreachSessionsMonthly}/mo)',
                        brand,
                      ),
                      _targetStatChip(
                        'School Sessions (Annual / Monthly)',
                        currentTarget.inputs.plannedSchoolSessionsAnnual == null
                            ? '—'
                            : '${currentTarget.inputs.plannedSchoolSessionsAnnual} yr (${currentTarget.inputs.plannedSchoolSessionsMonthly}/mo)',
                        brand,
                      ),
                    ],
                  ),
                  if (_canManage) ...[
                    const SizedBox(height: GSSpacing.md),
                    const Divider(),
                    const SizedBox(height: GSSpacing.sm),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        if (currentTarget.status == 'draft') ...[
                          OutlinedButton.icon(
                            onPressed: () async {
                              await HealthCentreLocalStore.instance.childHealth
                                  .saveEpiAnnualTargets(
                                    currentTarget.copyWith(
                                      status: 'approved',
                                      approvedByWorkerId: _worker!.id,
                                      approvedAt: DateTime.now(),
                                    ),
                                  );
                              await _load();
                            },
                            icon: const Icon(Icons.verified, size: 16),
                            label: const Text('Approve Allocation'),
                          ),
                          const SizedBox(width: 8),
                        ],
                        FilledButton.icon(
                          onPressed: () => _openTargetForm(currentTarget),
                          icon: const Icon(Icons.edit_outlined, size: 16),
                          label: Text('Update Annual Allocation (${_month.year})'),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ] else ...[
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(brand.cardRadius),
              side: BorderSide(color: brand.border),
            ),
            child: Padding(
              padding: const EdgeInsets.all(GSSpacing.lg),
              child: Column(
                children: [
                  Icon(Icons.calendar_today_outlined, size: 48, color: brand.muted),
                  const SizedBox(height: GSSpacing.sm),
                  Text(
                    'No EPI Target Allocation for ${_month.year}',
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'EPI target denominators are configured once per year to support vaccination coverage calculations and monthly returns.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: brand.muted),
                  ),
                  if (_canManage) ...[
                    const SizedBox(height: GSSpacing.md),
                    FilledButton.icon(
                      onPressed: () => _openTargetForm(),
                      icon: const Icon(Icons.add, size: 16),
                      label: Text('Setup Annual Allocation (${_month.year})'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _targetStatChip(String label, String value, GSBrandExtension brand) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: brand.background,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: brand.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: brand.muted,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: brand.text,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openTargetForm([EpiAnnualTargets? existing]) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => EpiAnnualTargetFormScreen(
          targetYear: _month.year,
          existing: existing,
          worker: _worker,
          facility: _facility,
          targetsCountForYear:
              _targets.where((t) => t.targetYear == _month.year).length,
          onNavigate: widget.onNavigate,
        ),
      ),
    );
    if (saved == true) {
      await _load();
    }
  }

  Widget _sessionsTab() {
    final inMonth = _plans
        .where((p) => p.plannedDate.startsWith(_monthKey))
        .toList();
    final now = DateTime.now();
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Text(
          'Monthly session calendar · $_monthKey',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const Text(
          'Due sessions require an actual outcome. Passing the planned date never marks a session conducted.',
        ),
        const SizedBox(height: 8),
        for (final p in inMonth)
          Card(
            child: ListTile(
              title: Text(
                '${p.plannedDate} · ${p.sessionType.toUpperCase()} · ${p.locationLabel}',
              ),
              subtitle: Text(
                '${p.status}${DateTime.tryParse(p.plannedDate)?.isBefore(now) == true && p.status == 'planned' ? ' · OVERDUE — reconcile' : ''}${p.rescheduleHistory.isEmpty ? '' : ' · ${p.rescheduleHistory.length} reschedule(s)'}',
              ),
              trailing: PopupMenuButton<String>(
                onSelected: (value) => _act(p, value),
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: 'conduct',
                    child: Text('Record conducted'),
                  ),
                  PopupMenuItem(value: 'postpone', child: Text('Postpone')),
                  PopupMenuItem(value: 'miss', child: Text('Mark missed')),
                ],
              ),
            ),
          ),
        FilledButton.icon(
          onPressed: _newSession,
          icon: const Icon(Icons.add),
          label: const Text('Plan vaccination session'),
        ),
      ],
    );
  }

  Future<void> _newSession() async {
    var type = 'fixed';
    final date = TextEditingController(text: '$_monthKey-01'),
        location = TextEditingController(),
        communityPlan = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Plan vaccination session'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: type,
                items: const [
                  DropdownMenuItem(value: 'fixed', child: Text('Fixed')),
                  DropdownMenuItem(value: 'outreach', child: Text('Outreach')),
                  DropdownMenuItem(value: 'school', child: Text('School')),
                ],
                onChanged: (v) => setState(() => type = v!),
              ),
              TextField(
                controller: date,
                decoration: const InputDecoration(
                  labelText: 'Planned date (YYYY-MM-DD)',
                ),
              ),
              TextField(
                controller: location,
                decoration: const InputDecoration(labelText: 'Location'),
              ),
              TextField(
                controller: communityPlan,
                decoration: const InputDecoration(
                  labelText: 'Linked CHPS Community Plan ID (optional)',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Save plan'),
            ),
          ],
        ),
      ),
    );
    if (ok != true || DateTime.tryParse(date.text) == null) return;
    final now = DateTime.now();
    await HealthCentreLocalStore.instance.childHealth.saveEpiSessionPlan(
      EpiSessionPlan(
        id: 'epi-session-${now.microsecondsSinceEpoch}',
        facilityId: _facility?.id ?? 'facility-unknown',
        sessionType: type,
        originalPlannedDate: date.text,
        plannedDate: date.text,
        locationLabel: location.text,
        assignedWorkerIds: [_worker?.id ?? 'system'],
        linkedCommunityPlanId: communityPlan.text.trim().isEmpty
            ? null
            : communityPlan.text.trim(),
        createdByWorkerId: _worker?.id ?? 'system',
        createdAt: now,
      ),
    );
    await _load();
  }

  Future<void> _act(EpiSessionPlan plan, String action) async {
    final worker = _worker?.id ?? 'system';
    if (action == 'conduct') {
      final ids = TextEditingController();
      final actualDate = TextEditingController(
        text: DateTime.now().toIso8601String().substring(0, 10),
      );
      final confirm = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Record actual EPI session'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: actualDate,
                decoration: const InputDecoration(
                  labelText: 'Actual date (YYYY-MM-DD)',
                ),
              ),
              TextField(
                controller: ids,
                decoration: const InputDecoration(
                  labelText: 'Vaccination dose IDs (comma-separated)',
                ),
                minLines: 2,
              ),
              const Text(
                'Only linked, documented doses support a verified conducted count.',
                style: TextStyle(fontSize: 12),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Verify conducted'),
            ),
          ],
        ),
      );
      if (confirm != true ||
          DateTime.tryParse(actualDate.text) == null ||
          ids.text.trim().isEmpty) {
        return;
      }
      try {
        await HealthCentreLocalStore.instance.childHealth.recordEpiSessionExecution(
          EpiSessionExecution(
            id: 'epi-exec-${DateTime.now().microsecondsSinceEpoch}',
            facilityId: plan.facilityId,
            plannedSessionId: plan.id,
            sessionType: plan.sessionType,
            actualDate: actualDate.text,
            status: 'conducted',
            clinicalServiceConfirmed: true,
            vaccinationEventIds: ids.text
                .split(',')
                .map((id) => id.trim())
                .where((id) => id.isNotEmpty)
                .toSet()
                .toList(),
            reportCountStatus: 'verified_conducted',
            verifiedByWorkerId: worker,
            verifiedAt: DateTime.now(),
          ),
        );
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text('$e')));
        }
      }
    } else {
      final reason = TextEditingController();
      final newDate = TextEditingController(text: plan.plannedDate);
      final ok = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(action == 'miss' ? 'Missed session' : 'Postpone session'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: reason,
                decoration: const InputDecoration(labelText: 'Reason'),
              ),
              if (action == 'postpone')
                TextField(
                  controller: newDate,
                  decoration: const InputDecoration(
                    labelText: 'Rescheduled date',
                  ),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Save'),
            ),
          ],
        ),
      );
      if (ok != true || reason.text.trim().isEmpty) return;
      if (action == 'miss') {
        await HealthCentreLocalStore.instance.childHealth.saveEpiSessionPlan(
          plan.copyWith(
            status: 'missed',
            reasonCode: 'other',
            reasonDetails: reason.text,
          ),
        );
      } else {
        await HealthCentreLocalStore.instance.childHealth.saveEpiSessionPlan(
          plan.copyWith(
            status: 'rescheduled',
            plannedDate: newDate.text,
            reasonCode: 'other',
            reasonDetails: reason.text,
            rescheduleHistory: [
              ...plan.rescheduleHistory,
              EpiReschedule(
                previousDate: plan.plannedDate,
                newDate: newDate.text,
                changedAt: DateTime.now(),
                workerId: worker,
                reason: reason.text,
              ),
            ],
          ),
        );
      }
    }
    await _load();
  }

  Widget _reportTab() {
    final allocation = EpiReportEngine.allocationFor(
      _targets,
      _facility?.id ?? '',
      _month,
    );
    final types = ['fixed', 'outreach', 'school'];
    final counts = {
      for (final type in types)
        type: EpiReportEngine.countsFor(
          type,
          _month,
          _plans,
          _executions,
          DateTime.now(),
        ),
    };
    final issues = <String>[
      if (allocation == null) 'No approved annual target allocation is effective for this facility and year.',
      for (final e in counts.entries)
        if (e.value.unreconciled > 0)
          '${e.key} has ${e.value.unreconciled} overdue/unreconciled session(s).',
    ];
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Text(
          'GHS Monthly Vaccination Report · Sections 1 & 2',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const Text(
          'Read-only automatic projection from approved allocations and verified session evidence.',
        ),
        const Divider(),
        const Text(
          'SECTION 1 — Demographic targets',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        Text(
          allocation == null
              ? 'No approved allocation.'
              : 'Allocation ${allocation.version} (${allocation.allocationReference})\nA Total population: ${allocation.inputs.totalPopulation}\nB Infants 0–11 annual: ${allocation.inputs.infants011AnnualTarget}\nC B/12: ${allocation.inputs.infants011MonthlyTarget}\nD Expected pregnancy: ${allocation.inputs.expectedPregnancy}\nE D/12: ${allocation.inputs.expectedPregnancyMonthlyTarget}\nChildren 12–23 annual/monthly: ${allocation.inputs.children1223AnnualTarget} / ${allocation.inputs.children1223MonthlyTarget}\nPersons 15+: ${allocation.inputs.persons15PlusTarget}',
        ),
        const Divider(),
        const Text(
          'SECTION 2 — Vaccination sessions',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        DataTable(
          columns: const [
            DataColumn(label: Text('Type')),
            DataColumn(label: Text('Planned')),
            DataColumn(label: Text('Conducted')),
            DataColumn(label: Text('Unreconciled')),
          ],
          rows: types.map((type) {
            final c = counts[type]!;
            return DataRow(
              cells: [
                DataCell(Text(type)),
                DataCell(Text('${c.planned}')),
                DataCell(Text('${c.conducted}')),
                DataCell(Text('${c.unreconciled}')),
              ],
            );
          }).toList(),
        ),
        if (issues.isNotEmpty) ...[
          const Divider(),
          Text(
            'Approval blocked:',
            style: TextStyle(
              color: Theme.of(context).colorScheme.error,
              fontWeight: FontWeight.bold,
            ),
          ),
          ...issues.map(Text.new),
        ] else
          const Text(
            'Sections 1 and 2 have supporting allocation and reconciled sessions. Approval workflow remains review-only in this pilot.',
          ),
      ],
    );
  }
}
