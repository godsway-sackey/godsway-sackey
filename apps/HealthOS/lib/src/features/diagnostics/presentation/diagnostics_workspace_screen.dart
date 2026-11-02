import 'package:flutter/material.dart';

import '../../../core/data/health_centre_local_store.dart';
import '../../../core/domain/facility.dart';
import '../../../core/domain/worker.dart';
import '../../../shared/widgets/clinical_module_home.dart';
import '../../../shared/widgets/responsive_scaffold.dart';
import '../../../shared/widgets/section_card.dart';
import '../../../shared/widgets/shared_client_summary.dart';
import '../../../shared/widgets/tap_chip_group.dart';
import '../../../theme/gs_brand.dart';
import '../../../theme/gs_spacing.dart';
import '../../opd/domain/encounter.dart';
import '../../patients/domain/patient.dart';
import '../../settings/domain/facility_lab.dart';
import '../domain/diagnostics.dart';

enum _DiagnosticsViewMode {
  moduleHome,
  clientSummary,
  addOrderForm,
}

class DiagnosticsWorkspaceScreen extends StatefulWidget {
  final VoidCallback? onBack;
  final ValueChanged<HealthCentreWorkspace>? onNavigate;

  const DiagnosticsWorkspaceScreen({super.key, this.onBack, this.onNavigate});

  @override
  State<DiagnosticsWorkspaceScreen> createState() =>
      _DiagnosticsWorkspaceScreenState();
}

class _DiagnosticsWorkspaceScreenState
    extends State<DiagnosticsWorkspaceScreen> {
  final _store = HealthCentreLocalStore.instance;
  bool _loading = true;

  _DiagnosticsViewMode _viewMode = _DiagnosticsViewMode.moduleHome;
  Patient? _selectedPatient;

  List<DiagnosticOrder> _orders = [];
  List<DiagnosticResult> _results = [];
  List<Patient> _patients = [];
  List<Encounter> _patientEncounters = [];
  List<FacilityLabTest> _facilityLabConfig = [];
  Facility? _facility;
  Worker? _activeWorker;

  String _queueFilter = 'ALL';

  // Add Laboratory Order form state
  Encounter? _selectedEncounter;
  bool _createLabServiceEncounter = false;
  String _requestingService = 'OPD / General Consultation';
  String _orderPriority = 'ROUTINE';
  final _indicationCtrl = TextEditingController();
  final _specimenDetailsCtrl = TextEditingController();
  final _accessionCtrl = TextEditingController();
  bool _collectSpecimenNow = false;
  bool _isReferredOut = false;
  final _referredFacilityCtrl = TextEditingController();
  final _referralReasonCtrl = TextEditingController();
  String _testCategoryFilter = 'ALL';
  String _testSearchQuery = '';
  final Set<String> _selectedTestCodes = {};
  bool _submittingOrder = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _indicationCtrl.dispose();
    _specimenDetailsCtrl.dispose();
    _accessionCtrl.dispose();
    _referredFacilityCtrl.dispose();
    _referralReasonCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    final orders = await _store.diagnostics.getOrders();
    final results = await _store.diagnostics.getResults();
    final patients = await _store.patients.getPatients();
    final facility = await _store.facility.getFacility();
    final worker = await _store.workers.getActiveWorker();
    final configuredLabs = await _store.getFacilityLabs();

    List<Encounter> encs = const [];
    Patient? refreshedSelected;
    if (_selectedPatient != null) {
      refreshedSelected = patients
          .where((p) => p.id == _selectedPatient!.id)
          .firstOrNull ??
          _selectedPatient;
      encs = await _store.encounters.getEncounters(
        patientId: refreshedSelected!.id,
      );
    }

    if (!mounted) return;
    setState(() {
      _orders = orders;
      _results = results;
      _patients = patients;
      _facility = facility;
      _activeWorker = worker;
      _facilityLabConfig = configuredLabs;
      _selectedPatient = refreshedSelected;
      _patientEncounters = encs;
      _loading = false;
    });
  }

  bool _can(WorkerPermission permission) =>
      _facility?.capabilities.diagnostics == true &&
      _activeWorker?.active == true &&
      _activeWorker?.hasPermission(permission) == true;

  void _showFailure(Object error) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          error
              .toString()
              .replaceFirst('FormatException: ', '')
              .replaceFirst('Bad state: ', ''),
        ),
      ),
    );
  }

  Future<void> _openClientSummary(Patient patient) async {
    await _store.recordClientInteraction(patient.id, module: 'diagnostics');
    final encs = await _store.encounters.getEncounters(patientId: patient.id);
    if (!mounted) return;
    setState(() {
      _selectedPatient = patient;
      _patientEncounters = encs;
      _viewMode = _DiagnosticsViewMode.clientSummary;
    });
  }

  Future<void> _openOrderPatientSummary(DiagnosticOrder order) async {
    final p = _patients.where((x) => x.id == order.patientId).firstOrNull;
    if (p != null) {
      await _openClientSummary(p);
    }
  }

  void _startAddLaboratoryOrder() {
    if (_selectedPatient == null) return;
    setState(() {
      _selectedEncounter = _patientEncounters.firstOrNull;
      _createLabServiceEncounter = _patientEncounters.isEmpty;
      _requestingService = 'OPD / General Consultation';
      _orderPriority = 'ROUTINE';
      _indicationCtrl.clear();
      _specimenDetailsCtrl.clear();
      _accessionCtrl.clear();
      _collectSpecimenNow = false;
      _isReferredOut = false;
      _referredFacilityCtrl.clear();
      _referralReasonCtrl.clear();
      _selectedTestCodes.clear();
      _testCategoryFilter = 'ALL';
      _testSearchQuery = '';
      _viewMode = _DiagnosticsViewMode.addOrderForm;
    });
  }

  List<LabTestDef> get _availableLabTests {
    final enabledNames = _facilityLabConfig
        .where((l) => l.isActive)
        .map((l) => l.name.toLowerCase())
        .toSet();
    return hcLabTestCatalog.where((t) {
      if (_testCategoryFilter != 'ALL' && t.category != _testCategoryFilter) {
        return false;
      }
      if (_testSearchQuery.trim().isNotEmpty) {
        final q = _testSearchQuery.trim().toLowerCase();
        final match = t.shortLabel.toLowerCase().contains(q) ||
            t.display.toLowerCase().contains(q) ||
            t.specimen.toLowerCase().contains(q) ||
            t.code.toLowerCase().contains(q);
        if (!match) return false;
      }
      // Keep all standard catalog items selectable, prioritizing configured tests
      return enabledNames.isEmpty || true;
    }).toList();
  }

  Future<void> _submitLaboratoryOrder() async {
    final patient = _selectedPatient;
    if (patient == null || _submittingOrder) return;

    if (_selectedTestCodes.isEmpty) {
      _showFailure(
        const FormatException(
          'Select at least one investigation from the laboratory catalogue.',
        ),
      );
      return;
    }

    if (_indicationCtrl.text.trim().isEmpty) {
      _showFailure(
        const FormatException(
          'Enter the clinical indication or reason for this laboratory order.',
        ),
      );
      return;
    }

    if (_collectSpecimenNow && _accessionCtrl.text.trim().isEmpty) {
      _showFailure(
        const FormatException(
          'Enter the specimen accession number / barcode for collected sample.',
        ),
      );
      return;
    }

    if (_isReferredOut && _referredFacilityCtrl.text.trim().isEmpty) {
      _showFailure(
        const FormatException(
          'Specify the receiving laboratory or hospital for the referred test.',
        ),
      );
      return;
    }

    setState(() => _submittingOrder = true);

    try {
      String encounterId;
      if (_selectedEncounter != null && !_createLabServiceEncounter) {
        encounterId = _selectedEncounter!.id;
      } else {
        // Create a traceable clinical encounter for this laboratory service request
        final now = DateTime.now();
        final labEncounter = Encounter(
          id: 'enc-lab-${now.millisecondsSinceEpoch}',
          patientId: patient.id,
          workerId: _activeWorker?.id ?? 'system',
          startedAt: now,
          completedAt: now,
          chiefComplaint:
              'Laboratory Request ($_requestingService): ${_indicationCtrl.text.trim()}',
          assessment: 'Laboratory Investigation Request',
          diagnosis: 'Diagnostic Workup',
          treatment: 'Laboratory Investigation',
          clinicalNotes:
              'Requesting Service: $_requestingService. Clinical indication: ${_indicationCtrl.text.trim()}',
          outcome: 'COMPLETED',
        );
        await _store.encounters.saveEncounter(labEncounter);
        encounterId = labEncounter.id;
      }

      final selectedTests = hcLabTestCatalog
          .where((t) => _selectedTestCodes.contains(t.code))
          .toList();
      final now = DateTime.now();

      final order = DiagnosticOrder(
        id: 'diag-ord-${now.millisecondsSinceEpoch}',
        encounterId: encounterId,
        patientId: patient.id,
        patientName: patient.fullName,
        patientFolderNumber: patient.folderNumber,
        patientAge: patient.ageYears,
        patientGender: patient.sex,
        tests: selectedTests,
        priority: _orderPriority,
        status: _collectSpecimenNow
            ? LabOrderStatus.sampleCollected
            : LabOrderStatus.ordered,
        orderedBy: _activeWorker?.displayName ?? 'Clinical Staff',
        orderedAt: now,
        sampleCollectedAt: _collectSpecimenNow ? now : null,
        accessionNumber:
            _collectSpecimenNow ? _accessionCtrl.text.trim() : null,
        clinicalIndication: _indicationCtrl.text.trim(),
        requestingService: _requestingService,
        specimenDetails: _specimenDetailsCtrl.text.trim().isEmpty
            ? selectedTests.map((t) => t.specimen).toSet().join(', ')
            : _specimenDetailsCtrl.text.trim(),
        collectedBy:
            _collectSpecimenNow ? _activeWorker?.displayName : null,
        sampleReceivedAt: _collectSpecimenNow ? now : null,
        isReferredOut: _isReferredOut,
        referredToFacility:
            _isReferredOut ? _referredFacilityCtrl.text.trim() : null,
        referralReason: _isReferredOut &&
                _referralReasonCtrl.text.trim().isNotEmpty
            ? _referralReasonCtrl.text.trim()
            : null,
      );

      await _store.diagnostics.saveOrder(order);
      await _loadData();
      if (!mounted) return;
      setState(() {
        _viewMode = _DiagnosticsViewMode.clientSummary;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Laboratory order saved and added to client laboratory summary.',
          ),
          backgroundColor: Colors.teal,
        ),
      );
    } catch (error) {
      _showFailure(error);
    } finally {
      if (mounted) {
        setState(() => _submittingOrder = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final brand = Theme.of(context).extension<GSBrandExtension>() ??
        GSBrandExtension.godsway;

    return ResponsiveScaffold(
      title: switch (_viewMode) {
        _DiagnosticsViewMode.moduleHome => 'Diagnostics & Laboratory',
        _DiagnosticsViewMode.clientSummary =>
          'Laboratory Summary — ${_selectedPatient?.fullName ?? ""}',
        _DiagnosticsViewMode.addOrderForm =>
          'Add Laboratory Order — ${_selectedPatient?.fullName ?? ""}',
      },
      activeWorkspace: HealthCentreWorkspace.diagnostics,
      onWorkspaceSelected: widget.onNavigate,
      showBack: true,
      onBack: () {
        if (_viewMode == _DiagnosticsViewMode.addOrderForm) {
          setState(() => _viewMode = _DiagnosticsViewMode.clientSummary);
        } else if (_viewMode == _DiagnosticsViewMode.clientSummary) {
          setState(() => _viewMode = _DiagnosticsViewMode.moduleHome);
        } else if (widget.onBack != null) {
          widget.onBack!();
        } else {
          Navigator.of(context).maybePop();
        }
      },
      actions: [
        IconButton(
          tooltip: 'Refresh Laboratory Workspace',
          onPressed: _loadData,
          icon: const Icon(Icons.refresh),
        ),
      ],
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : switch (_viewMode) {
              _DiagnosticsViewMode.moduleHome => _buildDiagnosticsHome(brand),
              _DiagnosticsViewMode.clientSummary =>
                _buildClientLabSummary(brand),
              _DiagnosticsViewMode.addOrderForm =>
                _buildAddLabOrderForm(brand),
            },
    );
  }

  // ===========================================================================
  // 1. DIAGNOSTICS MODULE HOME
  // ===========================================================================
  Widget _buildDiagnosticsHome(GSBrandExtension brand) {
    final pendingCollection =
        _orders.where((o) => o.status == LabOrderStatus.ordered).length;
    final inProgress = _orders
        .where(
          (o) =>
              o.status == LabOrderStatus.sampleCollected ||
              o.status == LabOrderStatus.inProgress,
        )
        .length;
    final completedResults = _orders
        .where(
          (o) =>
              o.status == LabOrderStatus.completed ||
              o.status == LabOrderStatus.verified,
        )
        .length;
    final referralsOrFollowUp = _orders
        .where(
          (o) => o.isReferredOut || o.status == LabOrderStatus.completed,
        )
        .length;

    final filteredQueue = _orders.where((o) {
      switch (_queueFilter) {
        case 'PENDING_SAMPLE':
          return o.status == LabOrderStatus.ordered;
        case 'IN_PROGRESS':
          return o.status == LabOrderStatus.sampleCollected ||
              o.status == LabOrderStatus.inProgress;
        case 'COMPLETED':
          return o.status == LabOrderStatus.completed ||
              o.status == LabOrderStatus.verified;
        case 'REFERRED':
          return o.isReferredOut;
        default:
          return true;
      }
    }).toList();

    return ClinicalModuleHome(
      moduleKey: 'diagnostics',
      title: 'Diagnostics & Laboratory Services',
      subtitle:
          'Patient-centred specimen collection, laboratory testing, result verification, and referral tracking.',
      moduleIcon: Icons.biotech_outlined,
      searchLabel: 'Search Diagnostics Client',
      metrics: [
        ClinicalModuleMetric(
          label: 'Orders Received',
          value: '${_orders.length}',
          subtitle: 'Total active & completed orders',
          icon: Icons.assignment_outlined,
          color: brand.primary,
        ),
        ClinicalModuleMetric(
          label: 'Pending Specimen',
          value: '$pendingCollection',
          subtitle: 'Awaiting sample collection',
          icon: Icons.bloodtype_outlined,
          color: Colors.amber.shade800,
        ),
        ClinicalModuleMetric(
          label: 'Tests in Progress',
          value: '$inProgress',
          subtitle: 'Collected & processing in lab',
          icon: Icons.science_outlined,
          color: Colors.blue.shade700,
        ),
        ClinicalModuleMetric(
          label: 'Completed / Referrals',
          value: '$completedResults',
          subtitle: '$referralsOrFollowUp awaiting release or referred',
          icon: Icons.fact_check_outlined,
          color: Colors.teal.shade700,
        ),
      ],
      onSelectPatient: _openClientSummary,
      patientContextSubtitle: (patient) {
        final pOrders =
            _orders.where((o) => o.patientId == patient.id).toList();
        if (pOrders.isEmpty) return 'No prior laboratory orders on file';
        final latest = pOrders.first;
        return '${pOrders.length} order(s) • Latest: ${latest.tests.map((t) => t.shortLabel).join(", ")} (${latest.status.label})';
      },
      queueTitle: 'Laboratory Operational Work Queues (${filteredQueue.length})',
      queueEmptyMessage:
          'No laboratory orders match the selected work queue filter.',
      queueCards: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.only(bottom: GSSpacing.md),
          child: Row(
            children: [
              _buildQueueFilterChip(
                'ALL',
                'All Orders (${_orders.length})',
              ),
              _buildQueueFilterChip(
                'PENDING_SAMPLE',
                'Pending Specimen ($pendingCollection)',
              ),
              _buildQueueFilterChip(
                'IN_PROGRESS',
                'Tests in Progress ($inProgress)',
              ),
              _buildQueueFilterChip(
                'COMPLETED',
                'Completed Results ($completedResults)',
              ),
              _buildQueueFilterChip(
                'REFERRED',
                'Referred Out (${_orders.where((o) => o.isReferredOut).length})',
              ),
            ],
          ),
        ),
        ...filteredQueue.map((order) => _buildOrderCard(order, brand)),
      ],
    );
  }

  Widget _buildQueueFilterChip(String code, String label) {
    final selected = _queueFilter == code;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => setState(() => _queueFilter = code),
      ),
    );
  }

  // ===========================================================================
  // 2. CLIENT LABORATORY SUMMARY
  // ===========================================================================
  Widget _buildClientLabSummary(GSBrandExtension brand) {
    final patient = _selectedPatient!;
    final patientOrders =
        _orders.where((o) => o.patientId == patient.id).toList();
    final patientResults =
        _results.where((r) => r.patientId == patient.id).toList();
    final pendingOrders = patientOrders
        .where((o) => o.status != LabOrderStatus.verified)
        .toList();
    final referredOrders =
        patientOrders.where((o) => o.isReferredOut).toList();

    return SharedClientSummary(
      patient: patient,
      moduleTitle: 'Diagnostics',
      onBackToModuleHome: () =>
          setState(() => _viewMode = _DiagnosticsViewMode.moduleHome),
      primaryAddRecordLabel: 'Add Laboratory Order',
      primaryAddRecordIcon: Icons.add_task_outlined,
      onAddRecord: _can(WorkerPermission.diagnosticsOrder)
          ? _startAddLaboratoryOrder
          : null,
      statusBadges: [
        ClientSummaryBadge(
          label: 'Total Lab Orders: ${patientOrders.length}',
          icon: Icons.biotech_outlined,
          color: brand.primary,
        ),
        if (pendingOrders.isNotEmpty)
          ClientSummaryBadge(
            label: 'Active / In Progress: ${pendingOrders.length}',
            icon: Icons.hourglass_top_outlined,
            color: Colors.amber.shade800,
          ),
        ClientSummaryBadge(
          label: 'Verified Reports: ${patientResults.where((r) => r. isVerified).length}',
          icon: Icons.verified_outlined,
          color: Colors.teal.shade700,
        ),
        if (referredOrders.isNotEmpty)
          ClientSummaryBadge(
            label: 'Referred Out: ${referredOrders.length}',
            icon: Icons.send_to_mobile_outlined,
            color: Colors.deepOrange,
          ),
      ],
      episodeSummarySection: SectionCard(
        title: 'Current Laboratory Episode & Active Investigations',
        subtitle:
            'Track specimen collection, bench processing, result entry, and authorized verification.',
        child: pendingOrders.isEmpty
            ? Padding(
                padding: const EdgeInsets.symmetric(vertical: GSSpacing.xs),
                child: Text(
                  'No active or pending laboratory investigations for ${patient.fullName}. Tap "Add Laboratory Order" above to request new investigations.',
                  style: TextStyle(color: brand.muted, fontSize: 15),
                ),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: pendingOrders
                    .map(
                      (o) => _buildOrderCard(
                        o,
                        brand,
                        isInsideClientSummary: true,
                      ),
                    )
                    .toList(),
              ),
      ),
      followUpAndReferralSection: referredOrders.isEmpty
          ? null
          : SectionCard(
              title: 'Outsourced & Referred Investigations',
              subtitle:
                  'Investigations referred to an external or higher-level laboratory.',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: referredOrders.map((order) {
                  return Container(
                    margin: const EdgeInsets.only(bottom: GSSpacing.sm),
                    padding: const EdgeInsets.all(GSSpacing.md),
                    decoration: BoxDecoration(
                      color: Colors.orange.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Colors.orange.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Referred to: ${order.referredToFacility ?? "External Reference Laboratory"}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Tests: ${order.tests.map((t) => t.shortLabel).join(", ")}',
                          style: const TextStyle(fontSize: 14),
                        ),
                        if (order.referralReason != null &&
                            order.referralReason!.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            'Reason: ${order.referralReason}',
                            style: TextStyle(
                              fontSize: 13,
                              color: brand.muted,
                            ),
                          ),
                        ],
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
      historySection: SectionCard(
        title: 'Laboratory History & Released Results (${patientOrders.length})',
        subtitle:
            'Complete longitudinal record of laboratory orders, specimens, and verified results.',
        child: patientOrders.isEmpty
            ? Padding(
                padding: const EdgeInsets.symmetric(vertical: GSSpacing.sm),
                child: Text(
                  'No previous laboratory orders recorded for this client.',
                  style: TextStyle(color: brand.muted, fontSize: 15),
                ),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: patientOrders
                    .map(
                      (o) => _buildOrderCard(
                        o,
                        brand,
                        isInsideClientSummary: true,
                      ),
                    )
                    .toList(),
              ),
      ),
    );
  }

  // ===========================================================================
  // 3. ADD LABORATORY ORDER FORM (Single-Column Mobile-First)
  // ===========================================================================
  Widget _buildAddLabOrderForm(GSBrandExtension brand) {
    final patient = _selectedPatient!;
    final theme = Theme.of(context);
    final availableTests = _availableLabTests;
    final selectedTests = hcLabTestCatalog
        .where((t) => _selectedTestCodes.contains(t.code))
        .toList();

    const categories = [
      'ALL',
      'Haematology',
      'Parasitology',
      'Chemical Pathology',
      'Clinical Microscopy',
      'Serology',
      'Microbiology',
    ];

    return ListView(
      padding: GSSpacing.pagePadding,
      children: [
        // Patient Context Banner
        Container(
          padding: const EdgeInsets.all(GSSpacing.md),
          decoration: BoxDecoration(
            color: brand.cardSolid,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: brand.border),
          ),
          child: Row(
            children: [
              Icon(Icons.person_outline, color: brand.primary),
              const SizedBox(width: GSSpacing.sm),
              Expanded(
                child: Text(
                  '${patient.fullName} • Folder: ${patient.folderNumber} • ${patient.sex}, ${patient.formattedAge}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: GSSpacing.lg),

        // Step 1: Ordering Context & Requesting Service
        SectionCard(
          title: '1. Ordering Context & Requesting Service',
          subtitle:
              'Link to the clinical encounter and specify the requesting service unit and priority.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TapChipGroup<String>(
                label: 'Requesting Clinical Service *',
                items: const [
                  TapChipItem(
                    value: 'OPD / General Consultation',
                    label: 'OPD / Consultation',
                  ),
                  TapChipItem(
                    value: 'Maternal / ANC / PNC',
                    label: 'Maternal (ANC / PNC)',
                  ),
                  TapChipItem(
                    value: 'Family Planning / RCH',
                    label: 'Family Planning / RCH',
                  ),
                  TapChipItem(
                    value: 'HIV / STI Screening',
                    label: 'HIV / STI Care',
                  ),
                  TapChipItem(
                    value: 'Emergency / Walk-in Lab',
                    label: 'Emergency / Direct Lab',
                  ),
                ],
                selectedValue: _requestingService,
                onChanged: (val) {
                  if (val != null) setState(() => _requestingService = val);
                },
              ),
              const SizedBox(height: GSSpacing.md),
              if (_patientEncounters.isNotEmpty) ...[
                DropdownButtonFormField<Encounter>(
                  initialValue: _createLabServiceEncounter
                      ? null
                      : _selectedEncounter,
                  decoration: const InputDecoration(
                    labelText: 'Linked Clinical Encounter *',
                    helperText:
                        'Orders remain traceable to the patient encounter.',
                  ),
                  items: _patientEncounters
                      .map(
                        (encounter) => DropdownMenuItem(
                          value: encounter,
                          child: Text(
                            '${encounter.startedAt.toLocal().toIso8601String().substring(0, 10)} — ${encounter.chiefComplaint.isEmpty ? "Encounter" : encounter.chiefComplaint}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (enc) => setState(() {
                    _selectedEncounter = enc;
                    _createLabServiceEncounter = false;
                  }),
                ),
                const SizedBox(height: GSSpacing.xs),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _createLabServiceEncounter,
                  onChanged: (val) => setState(
                    () => _createLabServiceEncounter = val ?? false,
                  ),
                  title: const Text(
                    'Create a new dedicated Laboratory Service encounter for this order',
                    style: TextStyle(fontSize: 15),
                  ),
                ),
              ] else
                Container(
                  padding: const EdgeInsets.all(GSSpacing.md),
                  decoration: BoxDecoration(
                    color: brand.background,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: brand.border),
                  ),
                  child: const Text(
                    'A linked Laboratory Service encounter will be recorded automatically for this patient so the order and results remain fully auditable.',
                    style: TextStyle(fontSize: 14),
                  ),
                ),
              const SizedBox(height: GSSpacing.md),
              TapChipGroup<String>(
                label: 'Order Priority *',
                items: const [
                  TapChipItem(
                    value: 'ROUTINE',
                    label: 'Routine',
                    subtitle: 'Standard turnaround',
                  ),
                  TapChipItem(
                    value: 'URGENT',
                    label: 'Urgent',
                    subtitle: 'Expedited processing',
                  ),
                  TapChipItem(
                    value: 'STAT',
                    label: 'STAT (Emergency)',
                    subtitle: 'Immediate bench priority',
                  ),
                ],
                selectedValue: _orderPriority,
                onChanged: (val) {
                  if (val != null) setState(() => _orderPriority = val);
                },
              ),
              const SizedBox(height: GSSpacing.md),
              TextField(
                controller: _indicationCtrl,
                style: const TextStyle(fontSize: 16),
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Clinical Indication / Provisional Diagnosis *',
                  hintText:
                      'e.g. Febrile illness rule out malaria, ANC booking profile, anaemia follow-up…',
                  prefixIcon: Icon(Icons.notes_outlined),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: GSSpacing.lg),

        // Step 2: Select Investigations from Configured Test Catalogue (Mobile-First Cards)
        SectionCard(
          title:
              '2. Select Investigations (${_selectedTestCodes.length} selected)',
          subtitle:
              'Tap investigations to include in this order. LOINC codes are preserved automatically.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                style: const TextStyle(fontSize: 16),
                onChanged: (v) => setState(() => _testSearchQuery = v),
                decoration: const InputDecoration(
                  labelText: 'Filter investigations by name, specimen, or code',
                  prefixIcon: Icon(Icons.search),
                ),
              ),
              const SizedBox(height: GSSpacing.sm),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: categories.map((cat) {
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(cat),
                        selected: _testCategoryFilter == cat,
                        onSelected: (_) =>
                            setState(() => _testCategoryFilter = cat),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: GSSpacing.md),
              ...availableTests.map((test) {
                final isSelected = _selectedTestCodes.contains(test.code);
                return Padding(
                  padding: const EdgeInsets.only(bottom: GSSpacing.sm),
                  child: InkWell(
                    onTap: () {
                      setState(() {
                        if (isSelected) {
                          _selectedTestCodes.remove(test.code);
                        } else {
                          _selectedTestCodes.add(test.code);
                        }
                      });
                    },
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.all(GSSpacing.md),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? brand.primary.withValues(alpha: 0.08)
                            : brand.background,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSelected ? brand.primary : brand.border,
                          width: isSelected ? 2 : 1,
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            isSelected
                                ? Icons.check_box
                                : Icons.check_box_outline_blank,
                            color: isSelected ? brand.primary : brand.muted,
                          ),
                          const SizedBox(width: GSSpacing.sm),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  test.shortLabel,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  test.display,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: brand.muted,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 4,
                                  children: [
                                    Text(
                                      'Category: ${test.category}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: brand.primary,
                                      ),
                                    ),
                                    Text(
                                      '• Specimen: ${test.specimen}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: brand.muted,
                                      ),
                                    ),
                                    if (test.refRange.isNotEmpty)
                                      Text(
                                        '• Ref: ${test.refRange}',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: brand.muted,
                                        ),
                                      ),
                                    Text(
                                      '• LOINC ${test.code}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontFamily: 'monospace',
                                        color: brand.muted,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
        const SizedBox(height: GSSpacing.lg),

        // Step 3: Specimen Collection & Referral Options
        SectionCard(
          title: '3. Specimen Collection & Referral Options',
          subtitle:
              'Record immediate specimen collection or refer outsourced tests to an external laboratory.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _specimenDetailsCtrl,
                style: const TextStyle(fontSize: 16),
                decoration: InputDecoration(
                  labelText: 'Specimen Type / Collection Site Details',
                  hintText: selectedTests.isEmpty
                      ? 'e.g. Venous EDTA whole blood, mid-stream urine…'
                      : selectedTests
                          .map((t) => t.specimen)
                          .toSet()
                          .join(', '),
                  prefixIcon: const Icon(Icons.bloodtype_outlined),
                ),
              ),
              const SizedBox(height: GSSpacing.sm),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Specimen Collected Now at Point of Care',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
                subtitle: const Text(
                  'Assigns accession number and marks specimen ready for bench testing.',
                ),
                value: _collectSpecimenNow,
                onChanged: (val) => setState(() => _collectSpecimenNow = val),
              ),
              if (_collectSpecimenNow) ...[
                const SizedBox(height: GSSpacing.sm),
                TextField(
                  controller: _accessionCtrl,
                  style: const TextStyle(fontSize: 16),
                  decoration: InputDecoration(
                    labelText: 'Specimen Accession Number / Barcode *',
                    hintText: 'e.g. ACC-2026-0042',
                    prefixIcon: const Icon(Icons.qr_code),
                    suffixIcon: TextButton(
                      onPressed: () {
                        setState(() {
                          _accessionCtrl.text =
                              'ACC-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}';
                        });
                      },
                      child: const Text('Auto-ID'),
                    ),
                  ),
                ),
              ],
              const Divider(height: 24),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Refer / Outsource Investigation to External Laboratory',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
                subtitle: const Text(
                  'Use when reagent is out of stock or investigation requires a higher-level lab.',
                ),
                value: _isReferredOut,
                onChanged: (val) => setState(() => _isReferredOut = val),
              ),
              if (_isReferredOut) ...[
                const SizedBox(height: GSSpacing.sm),
                TextField(
                  controller: _referredFacilityCtrl,
                  style: const TextStyle(fontSize: 16),
                  decoration: const InputDecoration(
                    labelText: 'Receiving Reference Laboratory / Hospital *',
                    hintText: 'e.g. Municipal Hospital Laboratory',
                    prefixIcon: Icon(Icons.local_hospital_outlined),
                  ),
                ),
                const SizedBox(height: GSSpacing.md),
                TextField(
                  controller: _referralReasonCtrl,
                  style: const TextStyle(fontSize: 16),
                  decoration: const InputDecoration(
                    labelText: 'Reason for Laboratory Referral',
                    hintText:
                        'e.g. Analyzer maintenance, specialized chemistry panel',
                    prefixIcon: Icon(Icons.info_outline),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: GSSpacing.xl),

        SizedBox(
          height: GSSpacing.primaryButtonHeight,
          child: FilledButton.icon(
            onPressed: _submittingOrder ? null : _submitLaboratoryOrder,
            icon: const Icon(Icons.check_circle_outline),
            label: Text(
              _submittingOrder
                  ? 'Saving Laboratory Order…'
                  : 'Save Laboratory Order (${_selectedTestCodes.length} test${_selectedTestCodes.length == 1 ? "" : "s"})',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
          ),
        ),
        const SizedBox(height: GSSpacing.sm),
        SizedBox(
          height: GSSpacing.minTouch,
          child: OutlinedButton(
            onPressed: () =>
                setState(() => _viewMode = _DiagnosticsViewMode.clientSummary),
            child: const Text(
              'Cancel & Return to Client Summary',
              style: TextStyle(fontSize: 16),
            ),
          ),
        ),
        const SizedBox(height: GSSpacing.xl),
      ],
    );
  }

  // ===========================================================================
  // ORDER CARD & SPECIMEN / RESULT / VERIFICATION DIALOGS
  // ===========================================================================
  String _formatLabResultValue(String resultValue, String? unit) {
    final val = resultValue.trim();
    if (unit == null || unit.trim().isEmpty) return val;
    final u = unit.trim();
    if (val.toLowerCase().endsWith(u.toLowerCase())) {
      return val;
    }
    return '$val $u';
  }

  Widget _buildOrderCard(
    DiagnosticOrder order,
    GSBrandExtension brand, {
    bool isInsideClientSummary = false,
  }) {
    final result = _results.where((r) => r.orderId == order.id).firstOrNull;
    Color statusColor;
    switch (order.status) {
      case LabOrderStatus.ordered:
        statusColor = Colors.amber.shade800;
        break;
      case LabOrderStatus.sampleCollected:
      case LabOrderStatus.inProgress:
        statusColor = Colors.blue.shade700;
        break;
      case LabOrderStatus.completed:
        statusColor = Colors.deepOrange;
        break;
      case LabOrderStatus.verified:
        statusColor = Colors.teal.shade700;
        break;
    }

    final isStat = order.priority == 'STAT';
    final isUrgent = order.priority == 'URGENT';

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isStat
              ? Colors.red
              : isUrgent
                  ? Colors.amber.shade700
                  : brand.border,
          width: isStat || isUrgent ? 1.5 : 1.0,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: isInsideClientSummary
            ? null
            : () => _openOrderPatientSummary(order),
        child: Padding(
          padding: const EdgeInsets.all(GSSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (!isInsideClientSummary) ...[
                    Text(
                      order.patientName,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: brand.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        order.patientFolderNumber,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: brand.primary,
                        ),
                      ),
                    ),
                  ],
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      order.status.label,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: statusColor,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: isStat
                          ? Colors.red.shade100
                          : isUrgent
                              ? Colors.amber.shade100
                              : Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      order.priority,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: isStat
                            ? Colors.red.shade900
                            : isUrgent
                                ? Colors.amber.shade900
                                : Colors.blue.shade900,
                      ),
                    ),
                  ),
                  if (order.isReferredOut)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.deepOrange.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        'Referred: ${order.referredToFacility ?? "External Lab"}',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Colors.deepOrange,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Ordered: ${order.orderedAt.toLocal().toIso8601String().substring(0, 16).replaceAll("T", " ")} by ${order.orderedBy}'
                '${order.requestingService.isNotEmpty ? " • Service: ${order.requestingService}" : ""}',
                style: TextStyle(fontSize: 13, color: brand.muted),
              ),
              if (order.accessionNumber != null) ...[
                const SizedBox(height: 4),
                Text(
                  'Accession: ${order.accessionNumber}'
                  '${order.specimenDetails != null ? " • Specimen: ${order.specimenDetails}" : ""}',
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ],
              if (order.clinicalIndication.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  'Indication: ${order.clinicalIndication}',
                  style: const TextStyle(
                    fontSize: 14,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: order.tests.map((t) {
                  return Chip(
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    visualDensity: VisualDensity.compact,
                    backgroundColor: brand.background,
                    label: Text('${t.shortLabel} (${t.specimen})'),
                    labelStyle: const TextStyle(fontSize: 12),
                  );
                }).toList(),
              ),
              if (result != null && result.items.isNotEmpty) ...[
                const Divider(height: 18),
                Text(
                  result.isVerified
                      ? 'Verified Findings (by ${result.verifiedBy ?? "Lab"}):'
                      : 'Recorded Findings (Awaiting Verification):',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: result.isVerified
                        ? Colors.teal.shade800
                        : Colors.deepOrange,
                  ),
                ),
                const SizedBox(height: 6),
                ...result.items.map(
                  (item) {
                    final displayValue =
                        _formatLabResultValue(item.resultValue, item.unit);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          if (constraints.maxWidth < 420) {
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.testName,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  softWrap: true,
                                ),
                                const SizedBox(height: 2),
                                Wrap(
                                  spacing: 8,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Text(
                                      displayValue,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    if (item.refRange.trim().isNotEmpty)
                                      Text(
                                        '(Ref: ${item.refRange})',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: brand.muted,
                                        ),
                                      ),
                                    if (item.flag != LabFlag.normal &&
                                        item.flag != LabFlag.unreviewed)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: item.flag ==
                                                      LabFlag.criticalLow ||
                                                  item.flag ==
                                                      LabFlag.criticalHigh
                                              ? Colors.red.shade100
                                              : Colors.amber.shade100,
                                          borderRadius:
                                              BorderRadius.circular(4),
                                        ),
                                        child: Text(
                                          item.flag.label,
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                            color: item.flag ==
                                                        LabFlag.criticalLow ||
                                                    item.flag ==
                                                        LabFlag.criticalHigh
                                                ? Colors.red.shade900
                                                : Colors.amber.shade900,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            );
                          }
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                flex: 5,
                                child: Text(
                                  item.testName,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  softWrap: true,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                flex: 5,
                                child: Wrap(
                                  alignment: WrapAlignment.end,
                                  spacing: 6,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Text(
                                      displayValue,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    if (item.refRange.trim().isNotEmpty)
                                      Text(
                                        '(Ref: ${item.refRange})',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: brand.muted,
                                        ),
                                      ),
                                    if (item.flag != LabFlag.normal &&
                                        item.flag != LabFlag.unreviewed)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: item.flag ==
                                                      LabFlag.criticalLow ||
                                                  item.flag ==
                                                      LabFlag.criticalHigh
                                              ? Colors.red.shade100
                                              : Colors.amber.shade100,
                                          borderRadius:
                                              BorderRadius.circular(4),
                                        ),
                                        child: Text(
                                          item.flag.label,
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                            color: item.flag ==
                                                        LabFlag.criticalLow ||
                                                    item.flag ==
                                                        LabFlag.criticalHigh
                                                ? Colors.red.shade900
                                                : Colors.amber.shade900,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    );
                  },
                ),
              ],
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.end,
                children: [
                  if (!isInsideClientSummary)
                    OutlinedButton.icon(
                      icon: const Icon(Icons.person_search_outlined, size: 16),
                      label: const Text('Client Summary'),
                      onPressed: () => _openOrderPatientSummary(order),
                    ),
                  if (order.status == LabOrderStatus.ordered)
                    FilledButton.icon(
                      icon: const Icon(Icons.bloodtype, size: 16),
                      label: const Text('Collect Specimen'),
                      onPressed: _can(WorkerPermission.diagnosticsProcess)
                          ? () => _openSampleCollectionDialog(order)
                          : null,
                    )
                  else if (order.status == LabOrderStatus.sampleCollected ||
                      order.status == LabOrderStatus.inProgress)
                    FilledButton.icon(
                      icon: const Icon(Icons.edit_note, size: 16),
                      label: const Text('Enter Results'),
                      onPressed: _can(WorkerPermission.diagnosticsProcess)
                          ? () => _openResultEntryDialog(order)
                          : null,
                    )
                  else if (order.status == LabOrderStatus.completed) ...[
                    OutlinedButton.icon(
                      icon: const Icon(Icons.edit_outlined, size: 16),
                      label: const Text('Edit Results'),
                      onPressed: _can(WorkerPermission.diagnosticsProcess)
                          ? () => _openResultEntryDialog(order)
                          : null,
                    ),
                    FilledButton.icon(
                      icon: const Icon(Icons.verified, size: 16),
                      label: const Text('Verify & Release'),
                      onPressed: _can(WorkerPermission.diagnosticsVerify)
                          ? () => _verifyResult(order)
                          : null,
                    ),
                  ] else if (order.status == LabOrderStatus.verified)
                    FilledButton.tonalIcon(
                      icon: const Icon(Icons.receipt_long, size: 16),
                      label: const Text('Official Report'),
                      onPressed: () => _openReportDialog(order),
                    ),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.outbound_outlined, size: 16),
                    label: Text(
                      order.isReferredOut ? 'Update Referral' : 'Refer Test',
                    ),
                    onPressed: _can(WorkerPermission.diagnosticsOrder)
                        ? () => _openReferralDialog(order)
                        : null,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openSampleCollectionDialog(DiagnosticOrder order) {
    final accessionCtrl = TextEditingController(
      text: order.accessionNumber ??
          'ACC-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}',
    );
    final specimenCtrl = TextEditingController(
      text: order.specimenDetails ??
          order.tests.map((t) => t.specimen).toSet().join(', '),
    );

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Specimen Collection & Receipt'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Patient: ${order.patientName} (${order.patientFolderNumber})',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                'Required Specimens:\n${order.tests.map((t) => '• ${t.specimen} (${t.shortLabel})').join('\n')}',
                style: const TextStyle(fontSize: 13),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: accessionCtrl,
                style: const TextStyle(fontSize: 16),
                decoration: const InputDecoration(
                  labelText: 'Accession Number / Barcode *',
                  prefixIcon: Icon(Icons.qr_code),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: specimenCtrl,
                style: const TextStyle(fontSize: 16),
                decoration: const InputDecoration(
                  labelText: 'Specimen Collected & Condition',
                  prefixIcon: Icon(Icons.bloodtype_outlined),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              if (accessionCtrl.text.trim().isEmpty) {
                _showFailure(
                  const FormatException(
                    'Enter the accession number recorded for this specimen.',
                  ),
                );
                return;
              }
              Navigator.pop(ctx);
              try {
                final now = DateTime.now();
                final updated = order.copyWith(
                  status: LabOrderStatus.sampleCollected,
                  accessionNumber: accessionCtrl.text.trim(),
                  sampleCollectedAt: now,
                  sampleReceivedAt: now,
                  collectedBy: _activeWorker?.displayName,
                  specimenDetails: specimenCtrl.text.trim(),
                );
                await _store.diagnostics.saveOrder(updated);
                await _loadData();
              } catch (error) {
                _showFailure(error);
              }
            },
            child: const Text('Confirm Specimen Collected'),
          ),
        ],
      ),
    );
  }

  void _openReferralDialog(DiagnosticOrder order) {
    final facilityCtrl = TextEditingController(
      text: order.referredToFacility ?? '',
    );
    final reasonCtrl = TextEditingController(text: order.referralReason ?? '');
    bool referred = order.isReferredOut || true;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Refer / Outsource Investigation'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${order.patientName} (${order.patientFolderNumber})',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Mark order as referred to external lab'),
                  value: referred,
                  onChanged: (v) => setDialogState(() => referred = v),
                ),
                if (referred) ...[
                  const SizedBox(height: 8),
                  TextField(
                    controller: facilityCtrl,
                    style: const TextStyle(fontSize: 16),
                    decoration: const InputDecoration(
                      labelText: 'Receiving Laboratory / Hospital *',
                      hintText: 'e.g. Municipal Hospital Laboratory',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: reasonCtrl,
                    style: const TextStyle(fontSize: 16),
                    decoration: const InputDecoration(
                      labelText: 'Referral Reason / Notes',
                      hintText: 'e.g. Reagent stockout or specialized test',
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                if (referred && facilityCtrl.text.trim().isEmpty) {
                  _showFailure(
                    const FormatException(
                      'Specify the receiving laboratory or hospital.',
                    ),
                  );
                  return;
                }
                Navigator.pop(ctx);
                try {
                  final updated = order.copyWith(
                    isReferredOut: referred,
                    referredToFacility:
                        referred ? facilityCtrl.text.trim() : null,
                    referralReason: referred ? reasonCtrl.text.trim() : null,
                  );
                  await _store.diagnostics.saveOrder(updated);
                  await _loadData();
                } catch (e) {
                  _showFailure(e);
                }
              },
              child: const Text('Save Referral Status'),
            ),
          ],
        ),
      ),
    );
  }

  void _openResultEntryDialog(DiagnosticOrder order) {
    final Map<String, TextEditingController> textControllers = {};
    final Map<String, String?> codedValues = {};
    final summaryCtrl = TextEditingController();
    String? validationError;

    DiagnosticResult? existing =
        _results.where((r) => r.orderId == order.id).firstOrNull;
    if (existing != null) {
      summaryCtrl.text = existing.clinicalSummary;
    }

    for (final test in order.tests) {
      final existingItem = existing?.items
          .cast<LabResultItem?>()
          .firstWhere((i) => i?.testCode == test.code, orElse: () => null);

      if (test.resultType == LabResultType.coded) {
        codedValues[test.code] = existingItem?.resultValue;
      } else {
        textControllers[test.code] = TextEditingController(
          text: existingItem?.resultValue ?? '',
        );
      }
    }

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Enter Laboratory Results'),
          content: SizedBox(
            width: 550,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${order.patientName} • ${order.patientFolderNumber} • Accession: ${order.accessionNumber ?? 'N/A'}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const Divider(height: 24),
                  const Text(
                    'Record only observed laboratory findings with appropriate units and reference ranges.',
                  ),
                  const SizedBox(height: 12),
                  if (validationError != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(
                        validationError!,
                        style: TextStyle(
                          color: Theme.of(ctx).colorScheme.error,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ...order.tests.map((test) {
                    if (test.resultType == LabResultType.coded) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: DropdownButtonFormField<String>(
                          initialValue: codedValues[test.code],
                          decoration: InputDecoration(
                            labelText: '${test.shortLabel} (${test.category})',
                            helperText:
                                'Ref: ${test.refRange.isEmpty ? "Standard" : test.refRange} • Select observed finding *',
                          ),
                          items: test.options
                              .map(
                                (opt) => DropdownMenuItem(
                                  value: opt,
                                  child: Text(opt),
                                ),
                              )
                              .toList(),
                          onChanged: (val) =>
                              setDialogState(() => codedValues[test.code] = val),
                        ),
                      );
                    } else if (test.resultType == LabResultType.numeric) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: TextField(
                          controller: textControllers[test.code],
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          style: const TextStyle(fontSize: 16),
                          decoration: InputDecoration(
                            labelText:
                                '${test.shortLabel} (${test.unit ?? ''})',
                            helperText:
                                'Reference range: ${test.refRange.isEmpty ? "See method" : test.refRange} *',
                          ),
                        ),
                      );
                    } else {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: TextField(
                          controller: textControllers[test.code],
                          style: const TextStyle(fontSize: 16),
                          decoration: InputDecoration(
                            labelText: test.shortLabel,
                            helperText: 'Record observed finding *',
                          ),
                        ),
                      );
                    }
                  }),
                  const SizedBox(height: 8),
                  TextField(
                    controller: summaryCtrl,
                    style: const TextStyle(fontSize: 16),
                    decoration: const InputDecoration(
                      labelText: 'Laboratory / Bench Remarks',
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                final items = <LabResultItem>[];

                for (final test in order.tests) {
                  final valStr = test.resultType == LabResultType.coded
                      ? codedValues[test.code]?.trim() ?? ''
                      : textControllers[test.code]?.text.trim() ?? '';
                  if (valStr.isEmpty) {
                    setDialogState(
                      () => validationError =
                          'Record an explicit result for ${test.shortLabel}.',
                    );
                    return;
                  }
                  double? numVal;
                  if (test.resultType == LabResultType.numeric) {
                    numVal = double.tryParse(valStr);
                    if (numVal == null) {
                      setDialogState(
                        () => validationError =
                            'Enter a valid numeric result for ${test.shortLabel}.',
                      );
                      return;
                    }
                  }

                  items.add(
                    LabResultItem(
                      testCode: test.code,
                      testName: test.shortLabel,
                      loincCode: test.code,
                      resultValue: valStr,
                      numericValue: numVal,
                      unit: test.unit,
                      flag: LabFlag.unreviewed,
                      refRange: test.refRange,
                    ),
                  );
                }

                final result = DiagnosticResult(
                  id: existing?.id ??
                      'diag-res-${DateTime.now().millisecondsSinceEpoch}',
                  orderId: order.id,
                  encounterId: order.encounterId,
                  patientId: order.patientId,
                  patientName: order.patientName,
                  patientFolderNumber: order.patientFolderNumber,
                  items: items,
                  technicianName:
                      _activeWorker?.displayName ?? 'Lab Technician',
                  processedAt: DateTime.now(),
                  clinicalSummary: summaryCtrl.text.trim(),
                );
                try {
                  await _store.diagnostics.saveResult(result);
                  if (ctx.mounted) Navigator.pop(ctx);
                  await _loadData();
                } catch (error) {
                  setDialogState(
                    () => validationError = error
                        .toString()
                        .replaceFirst('FormatException: ', ''),
                  );
                }
              },
              child: const Text('Save Results for Review'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _verifyResult(DiagnosticOrder order) async {
    final result =
        _results.where((value) => value.orderId == order.id).firstOrNull;
    if (result == null) {
      _showFailure(
        StateError('No saved result is available for verification.'),
      );
      return;
    }
    try {
      await _store.diagnostics.verifyResult(
        result.id,
        _activeWorker?.displayName ?? 'Verifying Officer',
      );
      await _loadData();
    } catch (error) {
      _showFailure(error);
    }
  }

  void _openReportDialog(DiagnosticOrder order) {
    final result = _results.where((r) => r.orderId == order.id).firstOrNull;
    final facilityName = _facility?.name ?? 'HealthOS Facility Laboratory';
    final facilityLevel = _facility?.facilityType ?? 'Health Centre';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Official Diagnostic Laboratory Report'),
        content: SizedBox(
          width: 550,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.teal.shade50,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.local_hospital, color: Colors.teal),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              facilityName,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                            Text(
                              facilityLevel,
                              style: const TextStyle(fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Patient: ${order.patientName} (${order.patientFolderNumber})',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  'Accession: ${order.accessionNumber ?? 'N/A'} • Age/Sex: ${order.patientAge}y/${order.patientGender}',
                ),
                if (order.requestingService.isNotEmpty)
                  Text('Requesting Service: ${order.requestingService}'),
                const Divider(height: 20),
                if (result != null) ...[
                  ...result.items.map((item) {
                    final displayValue =
                        _formatLabResultValue(item.resultValue, item.unit);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          if (constraints.maxWidth < 420) {
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${item.testName} (LOINC ${item.loincCode}):',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                  softWrap: true,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '$displayValue (${item.flag.label})',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold),
                                ),
                              ],
                            );
                          }
                          return Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Text(
                                  '${item.testName} (LOINC ${item.loincCode}):',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                  softWrap: true,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '$displayValue (${item.flag.label})',
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold),
                              ),
                            ],
                          );
                        },
                      ),
                    );
                  }),
                  if (result.clinicalSummary.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Summary: ${result.clinicalSummary}',
                      style: const TextStyle(fontStyle: FontStyle.italic),
                    ),
                  ],
                  const Divider(height: 20),
                  Wrap(
                    spacing: 16,
                    runSpacing: 4,
                    children: [
                      Text(
                        'Processed by: ${result.technicianName}',
                        style: const TextStyle(fontSize: 12),
                      ),
                      Text(
                        'Verified by: ${result.verifiedBy ?? 'Pending'}',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                ] else
                  const Text('Results are still in processing.'),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}
