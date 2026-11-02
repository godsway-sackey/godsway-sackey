import 'package:flutter/material.dart';
import 'package:health_centre_app/gs_healthos_ui.dart';

import '../../../theme/gs_brand.dart';
import '../../../theme/gs_spacing.dart';
import '../../../core/data/health_centre_local_store.dart';
import '../../../core/domain/facility.dart';
import '../../../core/domain/worker.dart';
import '../../../shared/widgets/responsive_scaffold.dart';
import '../../../shared/widgets/guard_banner.dart';
import '../domain/epi_management.dart';

class EpiAnnualTargetFormScreen extends StatefulWidget {
  final int targetYear;
  final EpiAnnualTargets? existing;
  final Worker? worker;
  final Facility? facility;
  final int targetsCountForYear;
  final ValueChanged<HealthCentreWorkspace>? onNavigate;

  const EpiAnnualTargetFormScreen({
    super.key,
    required this.targetYear,
    this.existing,
    this.worker,
    this.facility,
    this.targetsCountForYear = 0,
    this.onNavigate,
  });

  @override
  State<EpiAnnualTargetFormScreen> createState() =>
      _EpiAnnualTargetFormScreenState();
}

class _EpiAnnualTargetFormScreenState extends State<EpiAnnualTargetFormScreen> {
  final _refCtrl = TextEditingController();
  final _sourceCtrl = TextEditingController(text: 'District Health Directorate');
  final _effectiveDateCtrl = TextEditingController();

  final _totalPopCtrl = TextEditingController();
  final _infants011AnnualCtrl = TextEditingController();
  final _infants011MonthlyCtrl = TextEditingController();
  final _pregnancyAnnualCtrl = TextEditingController();
  final _pregnancyMonthlyCtrl = TextEditingController();
  final _children1223AnnualCtrl = TextEditingController();
  final _children1223MonthlyCtrl = TextEditingController();
  final _persons15PlusCtrl = TextEditingController();
  final _plannedFixedAnnualCtrl = TextEditingController();
  final _plannedOutreachAnnualCtrl = TextEditingController();
  final _plannedSchoolAnnualCtrl = TextEditingController();

  bool _isApproved = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final ex = widget.existing;
    if (ex != null) {
      _refCtrl.text = ex.allocationReference;
      _sourceCtrl.text = ex.sourceAgency;
      _effectiveDateCtrl.text = HealthOSDatePickerField.formatDate(ex.effectiveFrom);
      _totalPopCtrl.text = ex.inputs.totalPopulation?.toString() ?? '';
      _infants011AnnualCtrl.text = ex.inputs.infants011AnnualTarget?.toString() ?? '';
      _infants011MonthlyCtrl.text = ex.inputs.infants011MonthlyTarget?.toString() ?? '';
      _pregnancyAnnualCtrl.text = ex.inputs.expectedPregnancy?.toString() ?? '';
      _pregnancyMonthlyCtrl.text =
          ex.inputs.expectedPregnancyMonthlyTarget?.toString() ?? '';
      _children1223AnnualCtrl.text =
          ex.inputs.children1223AnnualTarget?.toString() ?? '';
      _children1223MonthlyCtrl.text =
          ex.inputs.children1223MonthlyTarget?.toString() ?? '';
      _persons15PlusCtrl.text = ex.inputs.persons15PlusTarget?.toString() ?? '';
      _plannedFixedAnnualCtrl.text =
          ex.inputs.plannedFixedSessionsAnnual?.toString() ?? '';
      _plannedOutreachAnnualCtrl.text =
          ex.inputs.plannedOutreachSessionsAnnual?.toString() ?? '';
      _plannedSchoolAnnualCtrl.text =
          ex.inputs.plannedSchoolSessionsAnnual?.toString() ?? '';
      _isApproved = ex.isApproved;
    } else {
      _refCtrl.text = 'GHS/EPI/${widget.targetYear}/01';
      _effectiveDateCtrl.text = HealthOSDatePickerField.formatDate(
        DateTime(widget.targetYear, 1, 1),
      );
    }
  }

  @override
  void dispose() {
    _refCtrl.dispose();
    _sourceCtrl.dispose();
    _effectiveDateCtrl.dispose();
    _totalPopCtrl.dispose();
    _infants011AnnualCtrl.dispose();
    _infants011MonthlyCtrl.dispose();
    _pregnancyAnnualCtrl.dispose();
    _pregnancyMonthlyCtrl.dispose();
    _children1223AnnualCtrl.dispose();
    _children1223MonthlyCtrl.dispose();
    _persons15PlusCtrl.dispose();
    _plannedFixedAnnualCtrl.dispose();
    _plannedOutreachAnnualCtrl.dispose();
    _plannedSchoolAnnualCtrl.dispose();
    super.dispose();
  }

  void _onInfantsAnnualChanged(double? val) {
    if (val != null && val > 0) {
      final monthly = (val / 12.0).ceil();
      _infants011MonthlyCtrl.text = monthly.toString();
    }
  }

  void _onPregnancyAnnualChanged(double? val) {
    if (val != null && val > 0) {
      final monthly = (val / 12.0).ceil();
      _pregnancyMonthlyCtrl.text = monthly.toString();
    }
  }

  void _onChildren1223AnnualChanged(double? val) {
    if (val != null && val > 0) {
      final monthly = (val / 12.0).ceil();
      _children1223MonthlyCtrl.text = monthly.toString();
    }
  }

  String _monthlySessionHelper(String rawAnnual) {
    final annual = int.tryParse(rawAnnual.trim());
    if (annual == null || annual <= 0) {
      return 'Auto-displays on monthly report as Annual / 12';
    }
    final monthly = (annual / 12.0).ceil();
    return 'Monthly Planned on Forms (Annual / 12): $monthly sessions / month';
  }

  Future<void> _save() async {
    final ref = _refCtrl.text.trim();
    if (ref.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter an Allocation Reference.')),
      );
      return;
    }

    final effectiveDate =
        HealthOSDatePickerField.parseDate(_effectiveDateCtrl.text) ??
        DateTime(widget.targetYear, 1, 1);

    setState(() => _saving = true);

    try {
      final now = DateTime.now();
      final workerId = widget.worker?.id ?? 'system';
      final facilityId = widget.facility?.id ?? 'facility-unknown';

      final version = widget.existing != null
          ? widget.existing!.version
          : 'v${widget.targetsCountForYear + 1}';

      final target = EpiAnnualTargets(
        id: widget.existing?.id ?? 'epi-target-${now.microsecondsSinceEpoch}',
        facilityId: facilityId,
        targetYear: widget.targetYear,
        version: version,
        sourceAgency: _sourceCtrl.text.trim().isEmpty
            ? 'District Health Directorate'
            : _sourceCtrl.text.trim(),
        allocationReference: ref,
        effectiveFrom: effectiveDate,
        effectiveTo: widget.existing?.effectiveTo,
        status: _isApproved ? 'approved' : 'draft',
        enteredByWorkerId: widget.existing?.enteredByWorkerId ?? workerId,
        enteredAt: widget.existing?.enteredAt ?? now,
        approvedByWorkerId: _isApproved ? workerId : null,
        approvedAt: _isApproved ? now : null,
        inputs: EpiAnnualTargetInputs(
          totalPopulation: int.tryParse(_totalPopCtrl.text.trim()),
          infants011AnnualTarget: int.tryParse(_infants011AnnualCtrl.text.trim()),
          expectedPregnancy: int.tryParse(_pregnancyAnnualCtrl.text.trim()),
          children1223AnnualTarget:
              int.tryParse(_children1223AnnualCtrl.text.trim()),
          children1223MonthlyTarget:
              int.tryParse(_children1223MonthlyCtrl.text.trim()),
          persons15PlusTarget: int.tryParse(_persons15PlusCtrl.text.trim()),
          plannedFixedSessionsAnnual:
              int.tryParse(_plannedFixedAnnualCtrl.text.trim()),
          plannedOutreachSessionsAnnual:
              int.tryParse(_plannedOutreachAnnualCtrl.text.trim()),
          plannedSchoolSessionsAnnual:
              int.tryParse(_plannedSchoolAnnualCtrl.text.trim()),
        ),
      );

      await HealthCentreLocalStore.instance.childHealth
          .saveEpiAnnualTargets(target);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'EPI Annual Allocation for ${widget.targetYear} saved successfully.',
            ),
            backgroundColor: const Color(0xFF16A34A),
          ),
        );
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to save allocation: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final brand =
        Theme.of(context).extension<GSBrandExtension>() ??
        GSBrandExtension.godsway;

    final isUpdate = widget.existing != null;

    return ResponsiveScaffold(
      title: isUpdate
          ? 'Update EPI Annual Allocation (${widget.targetYear})'
          : 'Setup EPI Annual Allocation (${widget.targetYear})',
      activeWorkspace: HealthCentreWorkspace.settings,
      onWorkspaceSelected: widget.onNavigate,
      showBack: true,
      onBack: () => Navigator.of(context).pop(),
      body: ListView(
        padding: const EdgeInsets.all(GSSpacing.md),
        children: [
          GuardBanner(
            title: 'DISTRICT EPI DEMOGRAPHIC TARGETS & DENOMINATORS',
            message:
                'Demographic targets for year ${widget.targetYear} are established once per year by the District Health Directorate. '
                'Monthly targets (B/12 and D/12) are derived automatically and drive facility vaccination coverage calculation.',
            severity: GuardBannerSeverity.info,
          ),
          const SizedBox(height: GSSpacing.md),

          // Section 1: Allocation Metadata
          _buildCard(
            context: context,
            brand: brand,
            title: '1. ALLOCATION DETAILS & AUTHORITY',
            children: [
              TextField(
                controller: _refCtrl,
                decoration: const InputDecoration(
                  labelText: 'Allocation Reference *',
                  hintText: 'e.g. GHS/EPI/2026/01',
                  prefixIcon: Icon(Icons.tag_outlined),
                ),
              ),
              const SizedBox(height: GSSpacing.md),
              TextField(
                controller: _sourceCtrl,
                decoration: const InputDecoration(
                  labelText: 'Source Organisation / Directorate *',
                  hintText: 'District Health Directorate',
                  prefixIcon: Icon(Icons.account_balance_outlined),
                ),
              ),
              const SizedBox(height: GSSpacing.md),
              HealthOSDatePickerField(
                controller: _effectiveDateCtrl,
                label: 'Effective Date',
                isRequired: true,
                onDateSelected: (_) => setState(() {}),
              ),
            ],
          ),
          const SizedBox(height: GSSpacing.md),

          // Section 2: Cohort Population Denominators
          _buildCard(
            context: context,
            brand: brand,
            title: '2. POPULATION COHORT DENOMINATORS',
            children: [
              HealthOSNumberField(
                label: 'A: Total Catchment Population',
                controller: _totalPopCtrl,
                icon: Icons.people_outline,
                unit: 'persons',
                onChanged: (val) => setState(() {}),
              ),
              const SizedBox(height: GSSpacing.md),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: HealthOSNumberField(
                      label: 'B: Infants 0–11 Months (Annual)',
                      controller: _infants011AnnualCtrl,
                      icon: Icons.child_care_outlined,
                      unit: 'infants',
                      onChanged: _onInfantsAnnualChanged,
                    ),
                  ),
                  const SizedBox(width: GSSpacing.md),
                  Expanded(
                    child: HealthOSNumberField(
                      label: 'C: Infants 0–11 Months (Monthly)',
                      controller: _infants011MonthlyCtrl,
                      icon: Icons.calendar_today_outlined,
                      unit: 'per month',
                      helperText: 'Auto-calculated: B / 12 (rounded forward)',
                      onChanged: (val) => setState(() {}),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: GSSpacing.md),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: HealthOSNumberField(
                      label: 'D: Expected Pregnancies (Annual)',
                      controller: _pregnancyAnnualCtrl,
                      icon: Icons.pregnant_woman_outlined,
                      unit: 'women',
                      onChanged: _onPregnancyAnnualChanged,
                    ),
                  ),
                  const SizedBox(width: GSSpacing.md),
                  Expanded(
                    child: HealthOSNumberField(
                      label: 'E: Expected Pregnancies (Monthly)',
                      controller: _pregnancyMonthlyCtrl,
                      icon: Icons.calendar_today_outlined,
                      unit: 'per month',
                      helperText: 'Auto-calculated: D / 12 (rounded forward)',
                      onChanged: (val) => setState(() {}),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: GSSpacing.md),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: HealthOSNumberField(
                      label: 'Children 12–23 Months (Annual)',
                      controller: _children1223AnnualCtrl,
                      icon: Icons.escalator_warning_outlined,
                      unit: 'children',
                      onChanged: _onChildren1223AnnualChanged,
                    ),
                  ),
                  const SizedBox(width: GSSpacing.md),
                  Expanded(
                    child: HealthOSNumberField(
                      label: 'Children 12–23 Months (Monthly)',
                      controller: _children1223MonthlyCtrl,
                      icon: Icons.calendar_today_outlined,
                      unit: 'per month',
                      helperText: 'Auto-calculated: Annual / 12 (rounded forward)',
                      onChanged: (val) => setState(() {}),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: GSSpacing.md),
              HealthOSNumberField(
                label: 'Persons 15+ Target (Td Cohort)',
                controller: _persons15PlusCtrl,
                icon: Icons.person_outline,
                unit: 'persons',
                onChanged: (val) => setState(() {}),
              ),
            ],
          ),
          const SizedBox(height: GSSpacing.md),

          // Section 3: Planned Vaccination Sessions (Annual Values Only)
          _buildCard(
            context: context,
            brand: brand,
            title: '3. PLANNED VACCINATION SESSIONS (ANNUAL VALUES ONLY)',
            children: [
              Text(
                'Enter only the annual planned vaccination sessions for the year. The Monthly Vaccination Report will automatically display the monthly planned value (Annual / 12).',
                style: TextStyle(fontSize: 12, color: brand.muted),
              ),
              const SizedBox(height: GSSpacing.md),
              HealthOSNumberField(
                label: '2.1 Fixed Vaccination Sessions (Annual Planned)',
                controller: _plannedFixedAnnualCtrl,
                icon: Icons.local_hospital_outlined,
                unit: 'sessions / yr',
                helperText: _monthlySessionHelper(_plannedFixedAnnualCtrl.text),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: GSSpacing.md),
              HealthOSNumberField(
                label: '2.2 Outreach Vaccination Sessions (Annual Planned)',
                controller: _plannedOutreachAnnualCtrl,
                icon: Icons.directions_walk_outlined,
                unit: 'sessions / yr',
                helperText:
                    _monthlySessionHelper(_plannedOutreachAnnualCtrl.text),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: GSSpacing.md),
              HealthOSNumberField(
                label: '2.3 School Vaccination Sessions (Annual Planned)',
                controller: _plannedSchoolAnnualCtrl,
                icon: Icons.school_outlined,
                unit: 'sessions / yr',
                helperText:
                    _monthlySessionHelper(_plannedSchoolAnnualCtrl.text),
                onChanged: (_) => setState(() {}),
              ),
            ],
          ),
          const SizedBox(height: GSSpacing.md),

          // Section 4: Status & Approval
          _buildCard(
            context: context,
            brand: brand,
            title: '4. APPROVAL STATUS',
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Approve and Activate Allocation',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: const Text(
                  'Approved allocations are immediately used for monthly routine reporting and vaccination coverage calculations.',
                  style: TextStyle(fontSize: 12),
                ),
                value: _isApproved,
                activeThumbColor: brand.primary,
                onChanged: (val) => setState(() => _isApproved = val),
              ),
            ],
          ),
          const SizedBox(height: GSSpacing.lg),

          // Save / Cancel buttons
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: _saving ? null : () => Navigator.of(context).pop(),
                child: const Text('Cancel'),
              ),
              const SizedBox(width: GSSpacing.sm),
              FilledButton.icon(
                onPressed: _saving ? null : _save,
                icon: _saving
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.check, size: 16),
                label: Text(
                  isUpdate
                      ? 'Update Annual Allocation'
                      : 'Save Annual Allocation',
                ),
              ),
            ],
          ),
          const SizedBox(height: GSSpacing.xl),
        ],
      ),
    );
  }

  Widget _buildCard({
    required BuildContext context,
    required GSBrandExtension brand,
    required String title,
    required List<Widget> children,
  }) {
    return Material(
      color: brand.cardSolid,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(brand.cardRadius),
        side: BorderSide(color: brand.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(GSSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: brand.muted,
                letterSpacing: 0.6,
              ),
            ),
            const SizedBox(height: GSSpacing.md),
            ...children,
          ],
        ),
      ),
    );
  }
}
