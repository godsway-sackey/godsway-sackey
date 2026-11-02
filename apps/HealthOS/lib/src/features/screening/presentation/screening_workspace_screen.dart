import 'package:flutter/material.dart';
import 'package:gs_healthos_onboarding/gs_healthos_onboarding.dart';

import '../../../core/data/health_centre_local_store.dart';
import '../../../shared/widgets/clinical_module_home.dart';
import '../../../shared/widgets/responsive_scaffold.dart';
import '../../../shared/widgets/section_card.dart';
import '../../../shared/widgets/shared_client_summary.dart';
import '../../../shared/widgets/stat_badge.dart';
import '../../../theme/gs_brand.dart';
import '../../../theme/gs_spacing.dart';
import '../../patients/domain/patient.dart';
import '../../patients/presentation/patient_register_screen.dart';
import '../domain/screening.dart';

class ScreeningWorkspaceScreen extends StatefulWidget {
  final ValueChanged<HealthCentreWorkspace> onNavigate;
  final Patient? initialPatient;

  const ScreeningWorkspaceScreen({
    super.key,
    required this.onNavigate,
    this.initialPatient,
  });

  @override
  State<ScreeningWorkspaceScreen> createState() =>
      _ScreeningWorkspaceScreenState();
}

class _ScreeningWorkspaceScreenState extends State<ScreeningWorkspaceScreen> {
  List<Patient> _patients = [];
  Patient? _selectedPatient;
  List<TbScreeningRecord> _tbRecords = [];
  bool _loading = true;
  bool _isFormOpen = false;

  // Screening context metadata
  String _screeningSite = 'GENERAL_OPD';
  String _referralBy = 'SELF_OTHERS';
  String _riskPopulation = 'GENERAL_POPULATION';
  bool _isChild = false;

  // 5a. Adult parameters (Age >= 15)
  bool _cough = false;
  final _coughDurationCtrl = TextEditingController();
  bool _lossOfWeight = false;
  final _weightLossDurationCtrl = TextEditingController();
  bool _nightSweats = false;
  final _nightSweatsDurationCtrl = TextEditingController();
  bool _fever = false;
  final _feverDurationCtrl = TextEditingController();
  bool _chestPain = false;
  final _chestPainDurationCtrl = TextEditingController();
  bool _contactOfPtbPatient = false;
  final _contactDurationCtrl = TextEditingController();

  // 5b. Child parameters (Age < 15)
  bool _childCough = false;
  final _childCoughDurationCtrl = TextEditingController();
  bool _failureToThrive = false;
  final _failureToThriveDurationCtrl = TextEditingController();
  bool _malnutrition = false;
  final _malnutritionDurationCtrl = TextEditingController();
  bool _childFever = false;
  final _childFeverDurationCtrl = TextEditingController();
  bool _difficultyBreathing = false;
  final _difficultyBreathingDurationCtrl = TextEditingController();
  bool _childContactOfPtbPatient = false;
  final _childContactDurationCtrl = TextEditingController();

  // 5c. Chest X-Ray
  String _xrayResult = 'NOT_DONE';

  // 6. Specimen / Sample Collection
  bool _sampleCollected = false;
  DateTime _sampleCollectionDate = DateTime.now();
  final _sampleSentDestCtrl = TextEditingController();
  DateTime _sampleSentDate = DateTime.now();
  final _notesCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.initialPatient != null) {
      _selectedPatient = widget.initialPatient;
      _isChild = widget.initialPatient!.ageYears < 15;
      _isFormOpen = false;
    }
    _loadData();
  }

  @override
  void dispose() {
    _coughDurationCtrl.dispose();
    _weightLossDurationCtrl.dispose();
    _nightSweatsDurationCtrl.dispose();
    _feverDurationCtrl.dispose();
    _chestPainDurationCtrl.dispose();
    _contactDurationCtrl.dispose();
    _childCoughDurationCtrl.dispose();
    _failureToThriveDurationCtrl.dispose();
    _malnutritionDurationCtrl.dispose();
    _childFeverDurationCtrl.dispose();
    _difficultyBreathingDurationCtrl.dispose();
    _childContactDurationCtrl.dispose();
    _sampleSentDestCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    final s = HealthCentreLocalStore.instance;
    final all = await s.patients.getPatients();
    final tbs = await s.screening.getTbScreenings();

    if (mounted) {
      setState(() {
        _patients = all;
        if (_selectedPatient != null) {
          _selectedPatient = all
              .where((p) => p.id == _selectedPatient!.id)
              .firstOrNull;
        }
        _tbRecords = tbs;
        _loading = false;
      });
    }
  }

  Future<void> _selectPatient(Patient patient) async {
    await HealthCentreLocalStore.instance.recordClientInteraction(
      patient.id,
      module: 'tb',
    );
    setState(() {
      _selectedPatient = patient;
      _isChild = patient.ageYears < 15;
      _isFormOpen = false;
    });
  }

  void _resetForm() {
    _screeningSite = 'GENERAL_OPD';
    _referralBy = 'SELF_OTHERS';
    _riskPopulation = 'GENERAL_POPULATION';
    _cough = false;
    _coughDurationCtrl.clear();
    _lossOfWeight = false;
    _weightLossDurationCtrl.clear();
    _nightSweats = false;
    _nightSweatsDurationCtrl.clear();
    _fever = false;
    _feverDurationCtrl.clear();
    _chestPain = false;
    _chestPainDurationCtrl.clear();
    _contactOfPtbPatient = false;
    _contactDurationCtrl.clear();

    _childCough = false;
    _childCoughDurationCtrl.clear();
    _failureToThrive = false;
    _failureToThriveDurationCtrl.clear();
    _malnutrition = false;
    _malnutritionDurationCtrl.clear();
    _childFever = false;
    _childFeverDurationCtrl.clear();
    _difficultyBreathing = false;
    _difficultyBreathingDurationCtrl.clear();
    _childContactOfPtbPatient = false;
    _childContactDurationCtrl.clear();

    _xrayResult = 'NOT_DONE';
    _sampleCollected = false;
    _sampleCollectionDate = DateTime.now();
    _sampleSentDestCtrl.clear();
    _sampleSentDate = DateTime.now();
    _notesCtrl.clear();
  }

  bool get _isPresumptiveTb {
    return TbScreeningRecord.evaluatePresumptive(
      isChild: _isChild,
      cough: _cough,
      coughDuration: _coughDurationCtrl.text.trim(),
      lossOfWeight: _lossOfWeight,
      weightLossDuration: _weightLossDurationCtrl.text.trim(),
      nightSweats: _nightSweats,
      nightSweatsDuration: _nightSweatsDurationCtrl.text.trim(),
      fever: _fever,
      feverDuration: _feverDurationCtrl.text.trim(),
      chestPain: _chestPain,
      chestPainDuration: _chestPainDurationCtrl.text.trim(),
      contactOfPtbPatient: _contactOfPtbPatient,
      riskPopulation: _riskPopulation,
      childCough: _childCough,
      childCoughDuration: _childCoughDurationCtrl.text.trim(),
      failureToThrive: _failureToThrive,
      malnutrition: _malnutrition,
      childFever: _childFever,
      childFeverDuration: _childFeverDurationCtrl.text.trim(),
      difficultyBreathing: _difficultyBreathing,
      childContactOfPtbPatient: _childContactOfPtbPatient,
      xrayResult: _xrayResult,
    );
  }

  Future<void> _saveTbScreening() async {
    if (_selectedPatient == null) return;
    final worker =
        await HealthCentreLocalStore.instance.workers.getActiveWorker();
    final isPresumptive = _isPresumptiveTb;

    // Encourage specimen collection for presumptive TB cases
    if (isPresumptive && !_sampleCollected) {
      final proceedWithoutSample = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Row(
            children: [
              Icon(Icons.science_outlined, color: Colors.amber.shade900),
              const SizedBox(width: 8),
              const Expanded(
                child: Text('Collect Sputum Specimen?'),
              ),
            ],
          ),
          content: const Text(
            'This client meets the criteria for Presumptive TB. Ghana Health Service TB Programme guidelines strongly recommend collecting an immediate spot sputum sample before referral or departure.\n\nWould you like to record specimen collection now?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Proceed Without Specimen'),
            ),
            FilledButton.icon(
              onPressed: () {
                Navigator.of(ctx).pop(false);
                setState(() {
                  _sampleCollected = true;
                  _sampleCollectionDate = DateTime.now();
                  _sampleSentDate = DateTime.now();
                  if (_sampleSentDestCtrl.text.isEmpty) {
                    _sampleSentDestCtrl.text =
                        'District Hospital (GeneXpert Lab)';
                  }
                });
              },
              icon: const Icon(Icons.add),
              label: const Text('Record Specimen Now'),
            ),
          ],
        ),
      );
      if (proceedWithoutSample != true) return;
    }

    final rec = TbScreeningRecord(
      id: 'tb-${DateTime.now().millisecondsSinceEpoch}',
      patientId: _selectedPatient!.id,
      screeningDate: DateTime.now(),
      workerId: worker?.id ?? 'w-cho-1',
      screeningSite: _screeningSite,
      referralBy: _referralBy,
      riskPopulation: _riskPopulation,
      isChild: _isChild,
      // Adult parameters
      cough: _cough,
      coughDuration: _cough ? _coughDurationCtrl.text.trim() : null,
      lossOfWeight: _lossOfWeight,
      weightLossDuration:
          _lossOfWeight ? _weightLossDurationCtrl.text.trim() : null,
      nightSweats: _nightSweats,
      nightSweatsDuration:
          _nightSweats ? _nightSweatsDurationCtrl.text.trim() : null,
      fever: _fever,
      feverDuration: _fever ? _feverDurationCtrl.text.trim() : null,
      chestPain: _chestPain,
      chestPainDuration:
          _chestPain ? _chestPainDurationCtrl.text.trim() : null,
      contactOfPtbPatient: _contactOfPtbPatient,
      contactDuration:
          _contactOfPtbPatient ? _contactDurationCtrl.text.trim() : null,
      // Child parameters
      childCough: _childCough,
      childCoughDuration:
          _childCough ? _childCoughDurationCtrl.text.trim() : null,
      failureToThrive: _failureToThrive,
      failureToThriveDuration: _failureToThrive
          ? _failureToThriveDurationCtrl.text.trim()
          : null,
      malnutrition: _malnutrition,
      malnutritionDuration:
          _malnutrition ? _malnutritionDurationCtrl.text.trim() : null,
      childFever: _childFever,
      childFeverDuration:
          _childFever ? _childFeverDurationCtrl.text.trim() : null,
      difficultyBreathing: _difficultyBreathing,
      difficultyBreathingDuration: _difficultyBreathing
          ? _difficultyBreathingDurationCtrl.text.trim()
          : null,
      childContactOfPtbPatient: _childContactOfPtbPatient,
      childContactDuration: _childContactOfPtbPatient
          ? _childContactDurationCtrl.text.trim()
          : null,
      // X-Ray
      xrayResult: _xrayResult,
      // Evaluation & outcome
      isPresumptiveTb: isPresumptive,
      outcome: isPresumptive ? 'REFERRED_FOR_TESTING' : 'NEGATIVE',
      // Specimen collection
      sampleCollected: _sampleCollected,
      sampleCollectionDate: _sampleCollected ? _sampleCollectionDate : null,
      sampleSentToLabDestination: _sampleCollected &&
              _sampleSentDestCtrl.text.trim().isNotEmpty
          ? _sampleSentDestCtrl.text.trim()
          : null,
      sampleSentDate: _sampleCollected ? _sampleSentDate : null,
      referralDestination: _sampleCollected &&
              _sampleSentDestCtrl.text.trim().isNotEmpty
          ? _sampleSentDestCtrl.text.trim()
          : null,
      specimenCollected: _sampleCollected ? 'SPUTUM_COLLECTED' : null,
      notes: _notesCtrl.text.trim().isNotEmpty ? _notesCtrl.text.trim() : null,
    );

    await HealthCentreLocalStore.instance.screening.recordTbScreening(rec);
    await HealthCentreLocalStore.instance.recordClientInteraction(
      _selectedPatient!.id,
      module: 'tb',
    );

    _resetForm();
    await _loadData();
    if (!mounted) return;

    final brand =
        Theme.of(context).extension<GSBrandExtension>() ??
        GSBrandExtension.godsway;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isPresumptive
              ? (_sampleCollected
                  ? 'Presumptive TB recorded with sputum collection.'
                  : 'Presumptive TB identified. Specimen collection pending.')
              : 'TB Screening recorded (Negative).',
          style: TextStyle(color: brand.background),
        ),
        backgroundColor: brand.primary,
      ),
    );

    // Auto move back to home screen of TB
    setState(() {
      _selectedPatient = null;
      _isFormOpen = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return ResponsiveScaffold(
        title: 'TB',
        activeWorkspace: HealthCentreWorkspace.screening,
        onWorkspaceSelected: widget.onNavigate,
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final fac = OnboardingService.instance.facility;
    final facName = fac?.name ?? 'Awisa Health Centre';

    // 1. Clinical Screening Form
    if (_selectedPatient != null && _isFormOpen) {
      return ResponsiveScaffold(
        title: 'TB',
        activeWorkspace: HealthCentreWorkspace.screening,
        onWorkspaceSelected: widget.onNavigate,
        showBack: true,
        onBack: () => setState(() => _isFormOpen = false),
        body: _buildScreeningForm(context),
      );
    }

    // 2. Client Summary / Patient Dossier
    if (_selectedPatient != null) {
      return ResponsiveScaffold(
        title: 'TB',
        activeWorkspace: HealthCentreWorkspace.screening,
        onWorkspaceSelected: widget.onNavigate,
        showBack: true,
        onBack: () => setState(() => _selectedPatient = null),
        body: _buildClientSummary(context),
      );
    }

    // 3. TB Module Home Dashboard (matching FP)
    return ResponsiveScaffold(
      title: 'TB',
      activeWorkspace: HealthCentreWorkspace.screening,
      onWorkspaceSelected: widget.onNavigate,
      body: _buildTbHome(context, facName),
    );
  }

  // ==============================================================
  // VIEW 1: TB MODULE HOME (Matching FP Cards & Recent Activity)
  // ==============================================================
  Widget _buildTbHome(BuildContext context, String facilityName) {
    final brand =
        Theme.of(context).extension<GSBrandExtension>() ??
        GSBrandExtension.godsway;

    final totalScreened = _tbRecords.length;
    final presumptiveCount = _tbRecords.where((t) => t.isPresumptiveTb).length;
    final sputumCollectedCount =
        _tbRecords.where((t) => t.sampleCollected).length;
    final sentToLabCount = _tbRecords
        .where(
          (t) =>
              (t.sampleSentToLabDestination != null &&
                  t.sampleSentToLabDestination!.isNotEmpty) ||
              (t.referralDestination != null &&
                  t.referralDestination!.isNotEmpty),
        )
        .length;

    final metrics = [
      ClinicalModuleMetric(
        label: 'Total Screened',
        value: '$totalScreened',
        subtitle: 'TB active case findings',
        icon: Icons.people_outline,
        color: Colors.blue.shade700,
      ),
      ClinicalModuleMetric(
        label: 'Presumptive TB',
        value: '$presumptiveCount',
        subtitle: 'Referred for testing',
        icon: Icons.warning_amber_rounded,
        color: Colors.orange.shade700,
      ),
      ClinicalModuleMetric(
        label: 'Sputum Collected',
        value: '$sputumCollectedCount',
        subtitle: 'Specimens obtained',
        icon: Icons.science_outlined,
        color: Colors.teal.shade700,
      ),
      ClinicalModuleMetric(
        label: 'Sent to Lab',
        value: '$sentToLabCount',
        subtitle: 'Dispatched for testing',
        icon: Icons.local_shipping_outlined,
        color: Colors.purple.shade700,
      ),
    ];

    // Presumptive follow-up queue cards
    final queueCards = <Widget>[];
    final seenPresumptivePatientIds = <String>{};

    for (final rec in _tbRecords.where((t) => t.isPresumptiveTb)) {
      if (seenPresumptivePatientIds.add(rec.patientId)) {
        final patient =
            _patients.where((p) => p.id == rec.patientId).firstOrNull;
        if (patient != null) {
          queueCards.add(
            _buildPresumptiveQueueCard(context, patient, rec, brand),
          );
        }
      }
    }

    return ClinicalModuleHome(
      moduleKey: 'tb',
      title: 'TB Screening & Case Finding',
      subtitle: '$facilityName • National TB Control Programme',
      moduleIcon: Icons.science,
      metrics: metrics,
      searchLabel: 'Search Patient for TB Screening',
      searchHint: 'Type patient name, folder number, phone, or Ghana Card...',
      queueTitle:
          queueCards.isNotEmpty ? 'Presumptive TB Follow-up Queue' : null,
      queueCards: queueCards,
      onSelectPatient: _selectPatient,
      supportingActions: [
        FilledButton.icon(
          onPressed: () {
            showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              useSafeArea: true,
              builder: (ctx) => PatientRegisterScreen(
                onNavigate: widget.onNavigate,
                onCancel: () => Navigator.of(ctx).pop(),
                onRegistered: (newPatient) {
                  Navigator.of(ctx).pop();
                  _loadData();
                  _selectPatient(newPatient);
                },
              ),
            );
          },
          icon: const Icon(Icons.person_add),
          label: const Text('New Patient Registration'),
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(GSSpacing.primaryButtonHeight),
          ),
        ),
      ],
    );
  }

  Widget _buildPresumptiveQueueCard(
    BuildContext context,
    Patient patient,
    TbScreeningRecord rec,
    GSBrandExtension brand,
  ) {
    final sampleStatus = rec.sampleCollected
        ? 'Sputum Collected: ${rec.sampleCollectionDate?.toIso8601String().substring(0, 10) ?? ""} → ${rec.sampleSentToLabDestination ?? rec.referralDestination ?? "GeneXpert Lab"}'
        : 'Specimen Collection Pending (GeneXpert/Smear)';

    return Card(
      margin: const EdgeInsets.only(bottom: GSSpacing.sm),
      color: brand.cardSolid,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.orange.shade300),
      ),
      child: InkWell(
        onTap: () => _selectPatient(patient),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(GSSpacing.base),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: Colors.orange.shade100,
                child: Icon(
                  Icons.warning_amber_rounded,
                  color: Colors.orange.shade800,
                ),
              ),
              const SizedBox(width: GSSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            patient.fullName,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                              color: brand.text,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.orange.shade700,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            'PRESUMPTIVE TB',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Folder: ${patient.folderNumber} • Age: ${patient.formattedAge}',
                      style: TextStyle(fontSize: 12, color: brand.muted),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      sampleStatus,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: rec.sampleCollected
                            ? Colors.teal.shade800
                            : Colors.orange.shade900,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: Colors.grey),
            ],
          ),
        ),
      ),
    );
  }

  // ==============================================================
  // VIEW 2: SHARED CLIENT SUMMARY / TB DOSSIER
  // ==============================================================
  Widget _buildClientSummary(BuildContext context) {
    final patient = _selectedPatient!;
    final brand =
        Theme.of(context).extension<GSBrandExtension>() ??
        GSBrandExtension.godsway;

    final patientRecords = _tbRecords
        .where((t) => t.patientId == patient.id)
        .toList()
      ..sort((a, b) => b.screeningDate.compareTo(a.screeningDate));
    final latest = patientRecords.firstOrNull;

    final badges = <ClientSummaryBadge>[
      ClientSummaryBadge(
        label: _isChild ? 'Child (<15 yrs)' : 'Adult (≥15 yrs)',
        icon: _isChild ? Icons.child_care : Icons.person,
        color: Colors.blue,
      ),
      if (latest != null) ...[
        if (latest.isPresumptiveTb)
          const ClientSummaryBadge(
            label: 'Presumptive TB',
            icon: Icons.warning_amber_rounded,
            color: Colors.orange,
          )
        else
          const ClientSummaryBadge(
            label: 'Screen: Negative',
            icon: Icons.check_circle_outline,
            color: Colors.teal,
          ),
        if (latest.sampleCollected)
          const ClientSummaryBadge(
            label: 'Sputum Secured',
            icon: Icons.science,
            color: Colors.teal,
          ),
      ] else
        const ClientSummaryBadge(
          label: 'No Prior TB Screening',
          icon: Icons.info_outline,
          color: Colors.grey,
        ),
    ];

    return SharedClientSummary(
      patient: patient,
      moduleTitle: 'TB',
      onBackToModuleHome: () => setState(() => _selectedPatient = null),
      primaryAddRecordLabel: 'Screen Patient for TB',
      primaryAddRecordIcon: Icons.add_circle_outline,
      onAddRecord: () => setState(() => _isFormOpen = true),
      statusBadges: badges,
      episodeSummarySection: _buildTbEpisodeSummaryCard(
        context,
        brand,
        patientRecords,
        latest,
      ),
      followUpAndReferralSection: (latest != null && latest.isPresumptiveTb)
          ? _buildPresumptiveFollowUpCard(context, latest, brand)
          : null,
      historySection: _buildTbHistoryTimeline(context, brand, patientRecords),
    );
  }

  Widget _buildTbEpisodeSummaryCard(
    BuildContext context,
    GSBrandExtension brand,
    List<TbScreeningRecord> patientRecords,
    TbScreeningRecord? latest,
  ) {
    if (latest == null) {
      return Card(
        color: brand.cardSolid,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: brand.border),
        ),
        child: Padding(
          padding: const EdgeInsets.all(GSSpacing.base),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.info_outline, color: brand.primary, size: 20),
                  const SizedBox(width: GSSpacing.sm),
                  Text(
                    'No Prior TB Screening on File',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                      color: brand.text,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: GSSpacing.sm),
              Text(
                'This client has no recorded TB active case finding encounters at this facility. Tap "Screen Patient for TB" above to evaluate clinical symptoms, chest X-ray, and collect sputum if indicated.',
                style: TextStyle(color: brand.muted, height: 1.4),
              ),
            ],
          ),
        ),
      );
    }

    return Card(
      color: brand.cardSolid,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: brand.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(GSSpacing.base),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.assignment_ind, color: brand.primary, size: 20),
                const SizedBox(width: GSSpacing.sm),
                Text(
                  'GHS TB Case Finding Summary',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                    color: brand.text,
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            _summaryRow('Total Screenings', '${patientRecords.length} recorded'),
            _summaryRow(
              'Last Screened',
              latest.screeningDate.toIso8601String().substring(0, 10),
            ),
            _summaryRow(
              'Latest Outcome',
              latest.isPresumptiveTb ? 'PRESUMPTIVE TB' : 'NEGATIVE',
            ),
            _summaryRow('Screening Site', latest.screeningSite),
            _summaryRow('Risk Category', latest.riskPopulation ?? 'General Population'),
            _summaryRow('Referral Source', latest.referralBy ?? 'Self / Routine'),
            _summaryRow(
              'Specimen Status',
              latest.sampleCollected
                  ? 'Sputum Secured (${latest.sampleSentToLabDestination ?? "Lab"})'
                  : 'No sample collected',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPresumptiveFollowUpCard(
    BuildContext context,
    TbScreeningRecord latest,
    GSBrandExtension brand,
  ) {
    return Card(
      color: Colors.orange.shade50,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.orange.shade300),
      ),
      child: Padding(
        padding: const EdgeInsets.all(GSSpacing.base),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.warning_amber_rounded,
              color: Colors.orange.shade800,
              size: 28,
            ),
            const SizedBox(width: GSSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Presumptive TB Follow-up Active',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: Colors.orange.shade900,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    latest.sampleCollected
                        ? 'Sputum specimen secured on ${latest.sampleCollectionDate?.toIso8601String().substring(0, 10) ?? ""}. Dispatched to ${latest.sampleSentToLabDestination ?? latest.referralDestination ?? "GeneXpert Lab"} on ${latest.sampleSentDate?.toIso8601String().substring(0, 10) ?? ""}. Follow up for GeneXpert MTB/RIF lab result.'
                        : 'Client meets Ghana NTP presumptive criteria. Sputum specimen has not yet been documented. Please collect sputum sample and dispatch to laboratory.',
                    style: TextStyle(
                      color: Colors.orange.shade900,
                      fontSize: 13,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTbHistoryTimeline(
    BuildContext context,
    GSBrandExtension brand,
    List<TbScreeningRecord> patientRecords,
  ) {
    Widget content;
    if (patientRecords.isEmpty) {
      content = Padding(
        padding: const EdgeInsets.symmetric(vertical: GSSpacing.base),
        child: Center(
          child: Text(
            'No previous TB screenings recorded for this client. Tap "Screen Patient for TB" to evaluate.',
            textAlign: TextAlign.center,
            style: TextStyle(color: brand.muted),
          ),
        ),
      );
    } else {
      final items = <Widget>[];
      for (final rec in patientRecords) {
        final positiveSymptoms = <String>[];
        if (rec.cough) {
          positiveSymptoms.add(
            'Cough${rec.coughDuration != null ? " (${rec.coughDuration})" : ""}',
          );
        }
        if (rec.lossOfWeight) {
          positiveSymptoms.add(
            'Weight Loss${rec.weightLossDuration != null ? " (${rec.weightLossDuration})" : ""}',
          );
        }
        if (rec.nightSweats) {
          positiveSymptoms.add(
            'Night Sweats${rec.nightSweatsDuration != null ? " (${rec.nightSweatsDuration})" : ""}',
          );
        }
        if (rec.fever) {
          positiveSymptoms.add(
            'Fever${rec.feverDuration != null ? " (${rec.feverDuration})" : ""}',
          );
        }
        if (rec.chestPain) positiveSymptoms.add('Chest Pain');
        if (rec.contactOfPtbPatient) positiveSymptoms.add('Contact of PTB');

        if (rec.childCough) {
          positiveSymptoms.add(
            'Child Cough${rec.childCoughDuration != null ? " (${rec.childCoughDuration})" : ""}',
          );
        }
        if (rec.failureToThrive) positiveSymptoms.add('Failure to Thrive');
        if (rec.malnutrition) positiveSymptoms.add('Malnutrition');
        if (rec.childFever) positiveSymptoms.add('Child Fever');
        if (rec.difficultyBreathing) {
          positiveSymptoms.add('Difficulty Breathing');
        }
        if (rec.childContactOfPtbPatient) {
          positiveSymptoms.add('Child Contact of PTB');
        }

        items.add(
          Card(
            color: brand.cardSolid,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(
                color: rec.isPresumptiveTb
                    ? Colors.orange.shade300
                    : brand.border,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(GSSpacing.base),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.event_note, color: brand.primary, size: 18),
                      const SizedBox(width: GSSpacing.xs),
                      Text(
                        rec.screeningDate.toIso8601String().substring(0, 10),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const Spacer(),
                      if (rec.isPresumptiveTb)
                        StatBadge.presumptiveTb(context)
                      else
                        StatBadge.status(context, 'NEGATIVE'),
                    ],
                  ),
                  const SizedBox(height: GSSpacing.xs),
                  Text(
                    rec.isChild
                        ? 'Child Parameter Set (< 15 years)'
                        : 'Adult Parameter Set (≥ 15 years)',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: brand.text,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: GSSpacing.xs),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      if (positiveSymptoms.isNotEmpty)
                        for (final s in positiveSymptoms)
                          _pill(s, Colors.orange)
                      else
                        _pill('No Cardinal Symptoms', Colors.teal),
                      if (rec.xrayResult != 'NOT_DONE')
                        _pill('X-Ray: ${rec.xrayResult}', Colors.indigo),
                      if (rec.sampleCollected)
                        _pill(
                          'Sputum Sent: ${rec.sampleSentToLabDestination ?? rec.referralDestination ?? "Lab"}',
                          Colors.purple,
                        )
                      else
                        _pill('No Specimen Collected', Colors.grey),
                    ],
                  ),
                  if (rec.notes != null && rec.notes!.isNotEmpty) ...[
                    const SizedBox(height: GSSpacing.xs),
                    Text(
                      'Notes: ${rec.notes}',
                      style: TextStyle(color: brand.muted, fontSize: 13),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
        items.add(const SizedBox(height: GSSpacing.sm));
      }
      content = Column(children: items);
    }

    return SectionCard(
      title: 'TB Screening History & Encounters',
      subtitle:
          'Longitudinal record of previous case finding screenings, symptoms, and specimens.',
      child: content,
    );
  }

  Widget _pill(String text, MaterialColor color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.shade50,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.shade200),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color.shade900,
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Widget _summaryRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 150,
            child: Text(
              label,
              style: const TextStyle(
                color: Colors.grey,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  // ==============================================================
  // VIEW 3: SINGLE-COLUMN MOBILE-FIRST 5-SECTION SCREENING FORM
  // ==============================================================
  Widget _buildScreeningForm(BuildContext context) {
    final brand =
        Theme.of(context).extension<GSBrandExtension>() ??
        GSBrandExtension.godsway;

    return ListView(
      padding: const EdgeInsets.all(GSSpacing.phonePagePadding),
      children: [
        // Top breadcrumb
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => setState(() => _isFormOpen = false),
            icon: const Icon(Icons.arrow_back, size: 18),
            label: const Text('Back to Client Summary'),
          ),
        ),
        const SizedBox(height: GSSpacing.xs),

        // Header Title
        Text(
          'Ghana NTP TB Screening & Case Finding',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: brand.text,
              ),
        ),
        const SizedBox(height: GSSpacing.xs),
        Text(
          'Client: ${_selectedPatient!.fullName} (${_selectedPatient!.folderNumber}) • Age: ${_selectedPatient!.formattedAge}',
          style: TextStyle(color: brand.muted, fontSize: 14),
        ),
        const SizedBox(height: GSSpacing.base),

        // Patient Card & Parameter Selector
        _buildPatientCard(_selectedPatient!, brand),
        const SizedBox(height: GSSpacing.md),

        // Section 1: Facility & Referral Context
        _sectionHeader(context, '1. FACILITY & REFERRAL CONTEXT'),
        const SizedBox(height: GSSpacing.sm),
        _buildContextSection(brand),
        const SizedBox(height: GSSpacing.md),

        // Section 2: Screening Parameters (Adult / Child)
        _sectionHeader(
          context,
          _isChild
              ? '2. CHILD TB SCREENING PARAMETERS (< 15 YEARS)'
              : '2. ADULT TB SCREENING PARAMETERS (≥ 15 YEARS)',
        ),
        const SizedBox(height: GSSpacing.xs),
        Text(
          _isChild
              ? 'GHS Register Criteria: Contact with PTB patient; or ≥1 of cough, failure to thrive, malnutrition, fever, difficulty breathing; or abnormal X-ray.'
              : 'GHS Register Criteria: Cough of any duration or weight loss; >1 other symptoms; contact with PTB patient; or abnormal X-ray.',
          style: TextStyle(fontSize: 12, color: brand.muted),
        ),
        const SizedBox(height: GSSpacing.sm),
        if (_isChild)
          _buildChildParametersSection(brand)
        else
          _buildAdultParametersSection(brand),
        const SizedBox(height: GSSpacing.md),

        // Section 3: Chest X-Ray
        _sectionHeader(context, '3. CHEST X-RAY (IF CONDUCTED)'),
        const SizedBox(height: GSSpacing.sm),
        _buildXraySection(brand),
        const SizedBox(height: GSSpacing.md),

        // Section 4: Screening Evaluation
        _sectionHeader(context, '4. SCREENING EVALUATION'),
        const SizedBox(height: GSSpacing.sm),
        _buildEvaluationBanner(brand),
        const SizedBox(height: GSSpacing.md),

        // Section 5: Specimen / Sample Collection
        _sectionHeader(context, '5. SPECIMEN / SAMPLE COLLECTION'),
        const SizedBox(height: GSSpacing.sm),
        _buildSpecimenCollectionSection(brand),
        const SizedBox(height: GSSpacing.md),

        // Save Button
        ElevatedButton.icon(
          onPressed: _saveTbScreening,
          icon: const Icon(Icons.check_circle_outline),
          label: const Text('Save TB Screening & Specimen Record'),
          style: ElevatedButton.styleFrom(
            minimumSize: const Size.fromHeight(GSSpacing.primaryButtonHeight),
          ),
        ),
        const SizedBox(height: GSSpacing.xl),
      ],
    );
  }

  Widget _buildPatientCard(Patient patient, GSBrandExtension brand) {
    return Container(
      padding: const EdgeInsets.all(GSSpacing.md),
      decoration: BoxDecoration(
        color: brand.cardSolid,
        borderRadius: BorderRadius.circular(brand.cardRadius),
        border: Border.all(color: brand.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      patient.fullName,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                        color: brand.text,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Folder: ${patient.folderNumber} • ${patient.sex} • ${patient.formattedAge} (DOB: ${patient.dateOfBirth})',
                      style: TextStyle(fontSize: 12, color: brand.muted),
                    ),
                    if (patient.community != null &&
                        patient.community!.isNotEmpty)
                      Text(
                        'Community / Landmark: ${patient.community}',
                        style: TextStyle(fontSize: 12, color: brand.muted),
                      ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: brand.background,
                  borderRadius: BorderRadius.circular(brand.buttonRadius),
                  border: Border.all(color: brand.border),
                ),
                child: Text(
                  _isChild ? 'CHILD (<15 yrs)' : 'ADULT (≥15 yrs)',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 11,
                    color: brand.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: GSSpacing.sm),
          const Divider(height: 1),
          const SizedBox(height: GSSpacing.sm),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'Screening Parameter Set:',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                  color: brand.muted,
                ),
              ),
              ChoiceChip(
                label: const Text(
                  'Adult (≥15 yrs)',
                  style: TextStyle(fontSize: 12),
                ),
                selected: !_isChild,
                onSelected: (sel) {
                  if (sel) setState(() => _isChild = false);
                },
              ),
              ChoiceChip(
                label: const Text(
                  'Child (<15 yrs)',
                  style: TextStyle(fontSize: 12),
                ),
                selected: _isChild,
                onSelected: (sel) {
                  if (sel) setState(() => _isChild = true);
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildContextSection(GSBrandExtension brand) {
    return Container(
      padding: const EdgeInsets.all(GSSpacing.md),
      decoration: BoxDecoration(
        color: brand.cardSolid,
        borderRadius: BorderRadius.circular(brand.cardRadius),
        border: Border.all(color: brand.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _screeningSite,
            decoration: InputDecoration(
              labelText: 'Screening Site / Service Point *',
              isDense: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(brand.buttonRadius),
              ),
            ),
            items: const [
              DropdownMenuItem(
                value: 'GENERAL_OPD',
                child: Text('General OPD', overflow: TextOverflow.ellipsis),
              ),
              DropdownMenuItem(
                value: 'ANC_RH',
                child: Text(
                  'ANC / Reproductive Health',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              DropdownMenuItem(
                value: 'PAEDIATRIC_WARD',
                child: Text('Paediatric Ward', overflow: TextOverflow.ellipsis),
              ),
              DropdownMenuItem(
                value: 'FEMALE_WARD',
                child: Text('Female Ward', overflow: TextOverflow.ellipsis),
              ),
              DropdownMenuItem(
                value: 'MALE_WARD',
                child: Text('Male Ward', overflow: TextOverflow.ellipsis),
              ),
              DropdownMenuItem(
                value: 'DIABETIC',
                child: Text('Diabetic Clinic', overflow: TextOverflow.ellipsis),
              ),
              DropdownMenuItem(
                value: 'HIV_ART',
                child: Text(
                  'HIV / ART Clinic',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              DropdownMenuItem(
                value: 'COMMUNITY_CHPS',
                child: Text(
                  'Community Outreach / CHPS',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              DropdownMenuItem(
                value: 'OTHERS',
                child: Text('Others', overflow: TextOverflow.ellipsis),
              ),
            ],
            onChanged: (val) {
              if (val != null) setState(() => _screeningSite = val);
            },
          ),
          const SizedBox(height: GSSpacing.md),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _referralBy,
            decoration: InputDecoration(
              labelText: 'Referral Source (Referred By) *',
              isDense: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(brand.buttonRadius),
              ),
            ),
            items: const [
              DropdownMenuItem(
                value: 'SELF_OTHERS',
                child: Text(
                  'Self / Routine Presentation',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              DropdownMenuItem(
                value: 'CHO',
                child: Text(
                  'Community Health Officer (CHO)',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              DropdownMenuItem(
                value: 'HCW',
                child: Text(
                  'Health Care Worker (HCW)',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              DropdownMenuItem(
                value: 'CSO',
                child: Text(
                  'Civil Society Org (CSO)',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              DropdownMenuItem(
                value: 'NGO',
                child: Text(
                  'Non-Governmental Org (NGO)',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              DropdownMenuItem(
                value: 'TBC',
                child: Text(
                  'TB Champion / TB Club (TBC)',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              DropdownMenuItem(
                value: 'OTHERS',
                child: Text('Others', overflow: TextOverflow.ellipsis),
              ),
            ],
            onChanged: (val) {
              if (val != null) setState(() => _referralBy = val);
            },
          ),
          const SizedBox(height: GSSpacing.md),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _riskPopulation,
            decoration: InputDecoration(
              labelText: 'Risk Population Category *',
              isDense: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(brand.buttonRadius),
              ),
            ),
            items: const [
              DropdownMenuItem(
                value: 'GENERAL_POPULATION',
                child: Text('General Population / None'),
              ),
              DropdownMenuItem(
                value: 'CIC',
                child: Text('Close Contact / Inmate (CIC)'),
              ),
              DropdownMenuItem(
                value: 'HIV',
                child: Text('Person Living with HIV (HIV)'),
              ),
              DropdownMenuItem(
                value: 'HCW',
                child: Text('Health Care Worker (HCW)'),
              ),
              DropdownMenuItem(
                value: 'SL',
                child: Text('Smoker / Chronic Lung (SL)'),
              ),
              DropdownMenuItem(
                value: 'MN',
                child: Text('Miner / Mining Area (MN)'),
              ),
              DropdownMenuItem(
                value: 'PR',
                child: Text('Prison Inmate / Ex-inmate (PR)'),
              ),
              DropdownMenuItem(
                value: 'AUD',
                child: Text('Alcohol Use Disorder (AUD)'),
              ),
              DropdownMenuItem(
                value: 'SUD',
                child: Text('Substance Use Disorder (SUD)'),
              ),
              DropdownMenuItem(
                value: 'OTHERS',
                child: Text('Other Risk Group'),
              ),
            ],
            onChanged: (val) {
              if (val != null) setState(() => _riskPopulation = val);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildAdultParametersSection(GSBrandExtension brand) {
    return Column(
      children: [
        _buildSymptomItem(
          brand: brand,
          label: 'Cough (of any duration)',
          clinicalNote:
              'GHS NTP Criteria: ≥ 2 weeks is cardinal; any duration in HIV, contacts, or with >1 symptom.',
          value: _cough,
          onChanged: (v) => setState(() {
            _cough = v;
            if (!v) _coughDurationCtrl.clear();
          }),
          durationCtrl: _coughDurationCtrl,
          durationHint: 'e.g. 2 weeks, 14 days, 3 weeks',
          durationPresets: const ['< 2 weeks', '≥ 2 weeks', '3+ weeks'],
        ),
        _buildSymptomItem(
          brand: brand,
          label: 'Unexplained Loss of Weight',
          clinicalNote:
              'Noticeable, unintentional weight loss or visible wasting.',
          value: _lossOfWeight,
          onChanged: (v) => setState(() {
            _lossOfWeight = v;
            if (!v) _weightLossDurationCtrl.clear();
          }),
          durationCtrl: _weightLossDurationCtrl,
          durationHint: 'e.g. 1 month, 3 weeks',
          durationPresets: const ['< 1 month', '≥ 1 month'],
        ),
        _buildSymptomItem(
          brand: brand,
          label: 'Profuse / Drenching Night Sweats',
          clinicalNote:
              'Waking up drenched in sweat even without warm environment.',
          value: _nightSweats,
          onChanged: (v) => setState(() {
            _nightSweats = v;
            if (!v) _nightSweatsDurationCtrl.clear();
          }),
          durationCtrl: _nightSweatsDurationCtrl,
          durationHint: 'e.g. 2 weeks, 10 days',
          durationPresets: const ['< 2 weeks', '≥ 2 weeks'],
        ),
        _buildSymptomItem(
          brand: brand,
          label: 'Fever (persistent or recurrent)',
          clinicalNote:
              'Recurrent or daily fever unresponsive to standard antimalarials.',
          value: _fever,
          onChanged: (v) => setState(() {
            _fever = v;
            if (!v) _feverDurationCtrl.clear();
          }),
          durationCtrl: _feverDurationCtrl,
          durationHint: 'e.g. 2 weeks, 10 days',
          durationPresets: const ['< 2 weeks', '≥ 2 weeks'],
        ),
        _buildSymptomItem(
          brand: brand,
          label: 'Chest Pain',
          clinicalNote: 'Persistent dull or pleuritic chest discomfort.',
          value: _chestPain,
          onChanged: (v) => setState(() {
            _chestPain = v;
            if (!v) _chestPainDurationCtrl.clear();
          }),
          durationCtrl: _chestPainDurationCtrl,
          durationHint: 'e.g. 1 week, 5 days',
          durationPresets: const ['< 2 weeks', '≥ 2 weeks'],
        ),
        _buildSymptomItem(
          brand: brand,
          label: 'Close Contact with Active PTB Patient',
          clinicalNote:
              'Living or working closely with an infectious pulmonary TB patient.',
          value: _contactOfPtbPatient,
          onChanged: (v) => setState(() {
            _contactOfPtbPatient = v;
            if (!v) _contactDurationCtrl.clear();
          }),
          durationCtrl: _contactDurationCtrl,
          durationHint: 'e.g. household contact, 3 months',
          durationPresets: const [
            'Household (< 3 months)',
            'Recent (3-12 months)',
            'Past Contact',
          ],
        ),
      ],
    );
  }

  Widget _buildChildParametersSection(GSBrandExtension brand) {
    return Column(
      children: [
        _buildSymptomItem(
          brand: brand,
          label: 'Cough (persistent / recurrent)',
          clinicalNote:
              'Persistent non-remitting cough not responding to antibiotics.',
          value: _childCough,
          onChanged: (v) => setState(() {
            _childCough = v;
            if (!v) _childCoughDurationCtrl.clear();
          }),
          durationCtrl: _childCoughDurationCtrl,
          durationHint: 'e.g. 3 weeks, 14 days',
          durationPresets: const ['< 2 weeks', '≥ 2 weeks', '3+ weeks'],
        ),
        _buildSymptomItem(
          brand: brand,
          label: 'Failure to Thrive (poor weight gain / growth faltering)',
          clinicalNote:
              'Downward crossing on child health growth chart or loss of weight.',
          value: _failureToThrive,
          onChanged: (v) => setState(() {
            _failureToThrive = v;
            if (!v) _failureToThriveDurationCtrl.clear();
          }),
          durationCtrl: _failureToThriveDurationCtrl,
          durationHint: 'e.g. 2 months, 1 month',
          durationPresets: const ['< 1 month', '≥ 1 month', '≥ 2 months'],
        ),
        _buildSymptomItem(
          brand: brand,
          label: 'Malnutrition (visible wasting / low MUAC / oedema)',
          clinicalNote:
              'Severe acute malnutrition or red/yellow MUAC (< 11.5 cm).',
          value: _malnutrition,
          onChanged: (v) => setState(() {
            _malnutrition = v;
            if (!v) _malnutritionDurationCtrl.clear();
          }),
          durationCtrl: _malnutritionDurationCtrl,
          durationHint: 'e.g. 1 month',
          durationPresets: const ['Acute (< 1 month)', 'Chronic (≥ 1 month)'],
        ),
        _buildSymptomItem(
          brand: brand,
          label: 'Fever (persistent > 2 weeks)',
          clinicalNote:
              'Persistent daily or intermittent fever (> 14 days).',
          value: _childFever,
          onChanged: (v) => setState(() {
            _childFever = v;
            if (!v) _childFeverDurationCtrl.clear();
          }),
          durationCtrl: _childFeverDurationCtrl,
          durationHint: 'e.g. 2 weeks, 10 days',
          durationPresets: const ['< 2 weeks', '≥ 2 weeks'],
        ),
        _buildSymptomItem(
          brand: brand,
          label: 'Difficulty Breathing (wheezing / tachypnea)',
          clinicalNote:
              'Persistent respiratory distress or unresolving wheezing.',
          value: _difficultyBreathing,
          onChanged: (v) => setState(() {
            _difficultyBreathing = v;
            if (!v) _difficultyBreathingDurationCtrl.clear();
          }),
          durationCtrl: _difficultyBreathingDurationCtrl,
          durationHint: 'e.g. 1 week, 2 weeks',
          durationPresets: const ['< 1 week', '≥ 1 week'],
        ),
        _buildSymptomItem(
          brand: brand,
          label: 'Close Contact with Active PTB Patient',
          clinicalNote:
              'Household member, parent, or primary caregiver treated for TB.',
          value: _childContactOfPtbPatient,
          onChanged: (v) => setState(() {
            _childContactOfPtbPatient = v;
            if (!v) _childContactDurationCtrl.clear();
          }),
          durationCtrl: _childContactDurationCtrl,
          durationHint: 'e.g. household, parents',
          durationPresets: const [
            'Household / Parent',
            'Other Relative / Caregiver',
          ],
        ),
      ],
    );
  }

  Widget _buildSymptomItem({
    required GSBrandExtension brand,
    required String label,
    required bool value,
    required ValueChanged<bool> onChanged,
    required TextEditingController durationCtrl,
    required String durationHint,
    List<String> durationPresets = const ['< 2 weeks', '≥ 2 weeks'],
    String? clinicalNote,
  }) {
    final text = durationCtrl.text.trim();
    final isTwoWeeksOrMore = TbScreeningRecord.isDurationTwoWeeksOrMore(text);

    return Container(
      margin: const EdgeInsets.only(bottom: GSSpacing.sm),
      decoration: BoxDecoration(
        color: brand.cardSolid,
        borderRadius: BorderRadius.circular(brand.cardRadius),
        border: Border.all(
          color: value ? brand.primary : brand.border,
          width: value ? 1.5 : 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Material(
            color: Colors.transparent,
            child: SwitchListTile(
              title: Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: brand.text,
                  fontSize: 14,
                ),
              ),
              subtitle: clinicalNote != null
                  ? Text(
                      clinicalNote,
                      style: TextStyle(
                        fontSize: 11,
                        color: brand.muted,
                      ),
                    )
                  : null,
              value: value,
              activeThumbColor: brand.primary,
              onChanged: onChanged,
            ),
          ),
          if (value) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Duration of symptom:',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: brand.text,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      for (final preset in durationPresets)
                        ChoiceChip(
                          label: Text(
                            preset,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: text == preset
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                            ),
                          ),
                          selected: text == preset,
                          selectedColor: brand.primary.withValues(alpha: 0.18),
                          onSelected: (selected) {
                            setState(() {
                              durationCtrl.text = selected ? preset : '';
                            });
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: durationCtrl,
                    decoration: InputDecoration(
                      labelText: 'Duration *',
                      hintText: durationHint,
                      isDense: true,
                      prefixIcon: const Icon(Icons.timer_outlined, size: 18),
                      suffixIcon: text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear, size: 16),
                              onPressed: () {
                                setState(() {
                                  durationCtrl.clear();
                                });
                              },
                            )
                          : null,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(brand.buttonRadius),
                      ),
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 4),
                  if (text.isEmpty)
                    Text(
                      '• Specify duration (< 2 weeks vs ≥ 2 weeks) to determine presumptive TB criteria.',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.orange.shade800,
                        fontWeight: FontWeight.w500,
                      ),
                    )
                  else if (isTwoWeeksOrMore)
                    Text(
                      '✓ Duration ≥ 2 weeks meets cardinal Presumptive TB criterion.',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.red.shade800,
                        fontWeight: FontWeight.w600,
                      ),
                    )
                  else
                    Text(
                      'ℹ Duration < 2 weeks: Presumptive only if combined with other symptoms or risk factors.',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.blue.shade800,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildXraySection(GSBrandExtension brand) {
    return Container(
      padding: const EdgeInsets.all(GSSpacing.md),
      decoration: BoxDecoration(
        color: brand.cardSolid,
        borderRadius: BorderRadius.circular(brand.cardRadius),
        border: Border.all(color: brand.border),
      ),
      child: DropdownButtonFormField<String>(
        isExpanded: true,
        initialValue: _xrayResult,
        decoration: InputDecoration(
          labelText: 'Chest X-Ray Result (If Done)',
          isDense: true,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(brand.buttonRadius),
          ),
        ),
        items: const [
          DropdownMenuItem(value: 'NOT_DONE', child: Text('Not Done')),
          DropdownMenuItem(value: 'NORMAL', child: Text('Normal')),
          DropdownMenuItem(
            value: 'ABNORMAL',
            child: Text('Abnormal (Presumptive Criterion Met)'),
          ),
        ],
        onChanged: (val) {
          if (val != null) setState(() => _xrayResult = val);
        },
      ),
    );
  }

  Widget _buildEvaluationBanner(GSBrandExtension brand) {
    if (_isPresumptiveTb) {
      return Container(
        decoration: BoxDecoration(
          color: Colors.red.shade50,
          borderRadius: BorderRadius.circular(brand.cardRadius),
          border: Border.all(color: Colors.red.shade300, width: 1.5),
        ),
        padding: const EdgeInsets.all(GSSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  Icons.warning_amber_rounded,
                  color: Colors.red.shade800,
                  size: 28,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'PRESUMPTIVE TB IDENTIFIED',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                          color: Colors.red.shade900,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Client meets Ghana National TB Programme case definition for Presumptive TB.',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.red.shade800,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.red.shade100,
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: Colors.red.shade400),
                  ),
                  child: Text(
                    'PRESUMPTIVE',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 11,
                      color: Colors.red.shade900,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: Colors.red.shade200),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.science_outlined,
                    color: _sampleCollected
                        ? Colors.green.shade700
                        : Colors.red.shade700,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _sampleCollected
                          ? '✓ Sputum sample collection documented for laboratory dispatch.'
                          : 'Action Required: Collect a spot sputum specimen immediately before client departs.',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: _sampleCollected
                            ? FontWeight.w600
                            : FontWeight.w700,
                        color: _sampleCollected
                            ? Colors.green.shade900
                            : Colors.red.shade900,
                      ),
                    ),
                  ),
                  if (!_sampleCollected) ...[
                    const SizedBox(width: 8),
                    FilledButton.icon(
                      onPressed: () {
                        setState(() {
                          _sampleCollected = true;
                          _sampleCollectionDate = DateTime.now();
                          _sampleSentDate = DateTime.now();
                          if (_sampleSentDestCtrl.text.isEmpty) {
                            _sampleSentDestCtrl.text =
                                'District Hospital (GeneXpert Lab)';
                          }
                        });
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.red.shade800,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        textStyle: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      icon: const Icon(Icons.add, size: 16),
                      label: const Text('Collect Sputum Now'),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      );
    }
    return Container(
      padding: const EdgeInsets.all(GSSpacing.md),
      decoration: BoxDecoration(
        color: brand.cardSolid,
        borderRadius: BorderRadius.circular(brand.cardRadius),
        border: Border.all(color: brand.border),
      ),
      child: Row(
        children: [
          Icon(Icons.check_circle_outline, color: brand.text, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'TB SCREEN NEGATIVE',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: brand.text,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Client does not meet presumptive criteria. Sputum specimen not routinely indicated.',
                  style: TextStyle(fontSize: 12, color: brand.muted),
                ),
              ],
            ),
          ),
          StatBadge.status(context, 'NEGATIVE'),
        ],
      ),
    );
  }

  Widget _buildSpecimenCollectionSection(GSBrandExtension brand) {
    return Container(
      padding: const EdgeInsets.all(GSSpacing.md),
      decoration: BoxDecoration(
        color: brand.cardSolid,
        borderRadius: BorderRadius.circular(brand.cardRadius),
        border: Border.all(color: brand.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_isPresumptiveTb)
            Container(
              margin: const EdgeInsets.only(bottom: GSSpacing.md),
              padding: const EdgeInsets.all(GSSpacing.sm),
              decoration: BoxDecoration(
                color: _sampleCollected
                    ? Colors.green.shade50
                    : Colors.amber.shade50,
                borderRadius: BorderRadius.circular(brand.cardRadius),
                border: Border.all(
                  color: _sampleCollected
                      ? Colors.green.shade300
                      : Colors.amber.shade400,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    _sampleCollected
                        ? Icons.check_circle_outline
                        : Icons.priority_high_rounded,
                    color: _sampleCollected
                        ? Colors.green.shade800
                        : Colors.amber.shade900,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _sampleCollected
                          ? 'GHS Target Achieved: Spot sputum sample collected for GeneXpert / AFB microscopy testing.'
                          : 'GHS NTP Priority: Collect a spot sputum sample immediately in a sterile screw-cap container before the client departs.',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: _sampleCollected
                            ? Colors.green.shade900
                            : Colors.amber.shade900,
                      ),
                    ),
                  ),
                  if (!_sampleCollected)
                    FilledButton.tonal(
                      onPressed: () => setState(() {
                        _sampleCollected = true;
                        _sampleCollectionDate = DateTime.now();
                        _sampleSentDate = DateTime.now();
                        if (_sampleSentDestCtrl.text.isEmpty) {
                          _sampleSentDestCtrl.text =
                              'District Hospital (GeneXpert Lab)';
                        }
                      }),
                      child: const Text('Collect Now'),
                    ),
                ],
              ),
            ),
          Material(
            color: Colors.transparent,
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                'Specimen / Sputum Sample Collected',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                  color: brand.text,
                ),
              ),
              subtitle: Text(
                'Secure sputum sample for laboratory testing (GeneXpert / Smear Microscopy)',
                style: TextStyle(fontSize: 12, color: brand.muted),
              ),
              value: _sampleCollected,
              activeThumbColor: brand.primary,
              onChanged: (v) => setState(() {
                _sampleCollected = v;
                if (v && _sampleSentDestCtrl.text.isEmpty) {
                  _sampleSentDestCtrl.text =
                      'District Hospital (GeneXpert Lab)';
                }
              }),
            ),
          ),
          if (_sampleCollected) ...[
            const SizedBox(height: GSSpacing.md),
            const Divider(height: 1),
            const SizedBox(height: GSSpacing.md),
            _buildDateField(
              context: context,
              brand: brand,
              label: 'Date of Sample Collection (Date sputum received) *',
              date: _sampleCollectionDate,
              onDateSelected: (d) => setState(() => _sampleCollectionDate = d),
            ),
            const SizedBox(height: GSSpacing.md),
            TextFormField(
              controller: _sampleSentDestCtrl,
              decoration: InputDecoration(
                labelText: 'Where Sample Was Sent To (Laboratory Destination) *',
                hintText: 'e.g. Nkwanta District Hospital (GeneXpert Lab)',
                isDense: true,
                prefixIcon: const Icon(Icons.local_hospital_outlined, size: 20),
                suffixIcon: _sampleSentDestCtrl.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 16),
                        onPressed: () => setState(() {
                          _sampleSentDestCtrl.clear();
                        }),
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(brand.buttonRadius),
                ),
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              children: [
                ActionChip(
                  label: const Text('District Hospital (GeneXpert Lab)'),
                  onPressed: () => setState(() => _sampleSentDestCtrl.text =
                      'District Hospital (GeneXpert Lab)'),
                ),
                ActionChip(
                  label: const Text('Sub-District Lab (Microscopy)'),
                  onPressed: () => setState(() => _sampleSentDestCtrl.text =
                      'Sub-District Lab (Microscopy)'),
                ),
                ActionChip(
                  label: const Text('Regional Reference Lab'),
                  onPressed: () => setState(() => _sampleSentDestCtrl.text =
                      'Regional Reference Lab'),
                ),
              ],
            ),
            const SizedBox(height: GSSpacing.md),
            _buildDateField(
              context: context,
              brand: brand,
              label: 'Date Sputum Sent to Lab *',
              date: _sampleSentDate,
              onDateSelected: (d) => setState(() => _sampleSentDate = d),
            ),
            const SizedBox(height: GSSpacing.md),
            TextFormField(
              controller: _notesCtrl,
              decoration: InputDecoration(
                labelText: 'Specimen Details / Remarks',
                hintText:
                    'e.g. Spot sputum specimen secured in screw-cap container.',
                isDense: true,
                prefixIcon: const Icon(Icons.note_alt_outlined, size: 20),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(brand.buttonRadius),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDateField({
    required BuildContext context,
    required GSBrandExtension brand,
    required String label,
    required DateTime date,
    required ValueChanged<DateTime> onDateSelected,
  }) {
    return InkWell(
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: date,
          firstDate: DateTime(2020),
          lastDate: DateTime.now().add(const Duration(days: 365)),
        );
        if (picked != null) {
          onDateSelected(picked);
        }
      },
      borderRadius: BorderRadius.circular(brand.buttonRadius),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          isDense: true,
          prefixIcon: const Icon(Icons.calendar_today_outlined, size: 18),
          suffixIcon: const Icon(Icons.arrow_drop_down, size: 20),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(brand.buttonRadius),
          ),
        ),
        child: Text(
          '${date.day.toString().padLeft(2, '0')}-${date.month.toString().padLeft(2, '0')}-${date.year.toString().padLeft(4, '0')}',
          style: TextStyle(color: brand.text, fontSize: 14),
        ),
      ),
    );
  }

  Widget _sectionHeader(BuildContext context, String text) {
    final brand =
        Theme.of(context).extension<GSBrandExtension>() ??
        GSBrandExtension.godsway;
    return Text(
      text,
      style: Theme.of(context).textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w800,
            color: brand.muted,
            letterSpacing: 0.6,
          ),
    );
  }
}
