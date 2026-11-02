import 'package:flutter/material.dart';
import 'package:health_centre_app/gs_healthos_rch.dart' as rch;
import 'package:health_centre_app/gs_healthos_onboarding.dart';
import 'package:health_centre_app/gs_healthos_ui.dart';

import '../../../core/data/health_centre_local_store.dart';
import '../../../features/patients/domain/patient.dart';
import '../../../features/patients/presentation/patient_register_screen.dart';
import '../../../shared/widgets/clinical_module_home.dart';
import '../../../shared/widgets/responsive_scaffold.dart';
import '../../../shared/widgets/section_card.dart';
import '../../../shared/widgets/shared_client_summary.dart';
import '../../../shared/widgets/tap_chip_group.dart';
import '../../../theme/gs_brand.dart';
import '../../../theme/gs_spacing.dart';
import '../../stores/domain/inventory.dart';
import '../domain/family_planning.dart';

/// Available Family Planning methods mapped between domain models and GHS RCH Form B rows.
class _FpMethodOption {
  final String label;
  final String rowId;
  final FpMethod domainMethod;
  final String defaultUnit;
  final int defaultQuantity;
  final int defaultResupplyWeeks;

  const _FpMethodOption({
    required this.label,
    required this.rowId,
    required this.domainMethod,
    required this.defaultUnit,
    this.defaultQuantity = 1,
    required this.defaultResupplyWeeks,
  });
}

const List<_FpMethodOption> _kFpMethods = [
  _FpMethodOption(
    label: 'Depo-Provera / DMPA-IM (150 mg Injection)',
    rowId: rch.FpCommodityRow.dmpa150DepoProvera,
    domainMethod: FpMethod.depoProvera,
    defaultUnit: 'vial',
    defaultResupplyWeeks: 12,
  ),
  _FpMethodOption(
    label: 'Sayana Press / DMPA-SC (Subcutaneous Injection)',
    rowId: rch.FpCommodityRow.dmpaScProviderAdmin,
    domainMethod: FpMethod.sayanaPress,
    defaultUnit: 'unit',
    defaultResupplyWeeks: 13,
  ),
  _FpMethodOption(
    label: 'Norigynon (Monthly Combined Injection)',
    rowId: rch.FpCommodityRow.cicNorigynon,
    domainMethod: FpMethod.norigynon,
    defaultUnit: 'ampoule',
    defaultResupplyWeeks: 4,
  ),
  _FpMethodOption(
    label: 'Jadelle Subdermal Implants (5 Years)',
    rowId: rch.FpCommodityRow.jadelle,
    domainMethod: FpMethod.implantsJadelle,
    defaultUnit: 'set',
    defaultResupplyWeeks: 52,
  ),
  _FpMethodOption(
    label: 'Implanon NXT Subdermal Implant (3 Years)',
    rowId: rch.FpCommodityRow.implanonNxt,
    domainMethod: FpMethod.implantsImplanon,
    defaultUnit: 'unit',
    defaultResupplyWeeks: 52,
  ),
  _FpMethodOption(
    label: 'Combined Oral Contraceptive (Microgynon)',
    rowId: rch.FpCommodityRow.microgynon,
    domainMethod: FpMethod.combinedOralPills,
    defaultUnit: 'cycles',
    defaultQuantity: 3,
    defaultResupplyWeeks: 12,
  ),
  _FpMethodOption(
    label: 'Progestin-Only Pill (Microlut)',
    rowId: rch.FpCommodityRow.microlut,
    domainMethod: FpMethod.progestinOnlyPills,
    defaultUnit: 'cycles',
    defaultQuantity: 3,
    defaultResupplyWeeks: 12,
  ),
  _FpMethodOption(
    label: 'Intrauterine Contraceptive Device (Copper T 380A)',
    rowId: rch.FpCommodityRow.copperTcu380aIud,
    domainMethod: FpMethod.iud,
    defaultUnit: 'piece',
    defaultResupplyWeeks: 6,
  ),
  _FpMethodOption(
    label: 'Male Condoms (Pieces)',
    rowId: rch.FpCommodityRow.maleCondomLatex,
    domainMethod: FpMethod.maleCondoms,
    defaultUnit: 'pieces',
    defaultQuantity: 10,
    defaultResupplyWeeks: 8,
  ),
  _FpMethodOption(
    label: 'Female Condoms (Pieces)',
    rowId: rch.FpCommodityRow.femaleCondom,
    domainMethod: FpMethod.femaleCondoms,
    defaultUnit: 'pieces',
    defaultQuantity: 5,
    defaultResupplyWeeks: 8,
  ),
  _FpMethodOption(
    label: 'Emergency Contraceptive Pill (Levonorgestrel)',
    rowId: rch.FpCommodityRow.emergencyContraceptivePills,
    domainMethod: FpMethod.emergencyContraceptive,
    defaultUnit: 'packet',
    defaultResupplyWeeks: 4,
  ),
  _FpMethodOption(
    label: 'Standard Days Method (CycleBeads)',
    rowId: rch.FpCommodityRow.naturalCycleBeads,
    domainMethod: FpMethod.cycleBeads,
    defaultUnit: 'set',
    defaultResupplyWeeks: 26,
  ),
];

class FpWorkspaceScreen extends StatefulWidget {
  final ValueChanged<HealthCentreWorkspace> onNavigate;

  final rch.FpRepository? repository;
  final Patient? initialPatient;

  const FpWorkspaceScreen({
    super.key,
    required this.onNavigate,
    this.repository,
    this.initialPatient,
  });

  @override
  State<FpWorkspaceScreen> createState() => _FpWorkspaceScreenState();
}

class _FpAvailableBatch {
  final String batchNumber;
  final String expiryDate;
  final int quantityRemaining;
  final String source;

  const _FpAvailableBatch({
    required this.batchNumber,
    required this.expiryDate,
    required this.quantityRemaining,
    required this.source,
  });
}

class _FpWorkspaceScreenState extends State<FpWorkspaceScreen> {
  late final rch.FpRepository _fpRepo;

  bool _loading = true;
  List<rch.FpClientEnrollment> _allEnrollments = [];
  List<rch.FpServiceContact> _allContacts = [];
  List<FpClientRecord> _allLocalRecords = [];
  List<rch.FpStockBatch> _stockBatches = [];
  List<StockBatch> _storeBatches = [];
  List<StockItem> _storeItems = [];

  Patient? _selectedPatient;
  rch.FpClientEnrollment? _patientEnrollment;
  List<rch.FpServiceContact> _patientContacts = [];
  List<FpClientRecord> _patientLocalRecords = [];

  bool _isFormOpen = false;

  // Form State
  final _dateCtrl = TextEditingController();
  final _regNumCtrl = TextEditingController();
  final _parityCtrl = TextEditingController();
  String _priorFpUse = 'no';
  String _firstEverAttestation = 'first_time';
  String _sourceOfInfo = 'Health Worker / Clinic';
  String _selectedMethodRow = rch.FpCommodityRow.dmpa150DepoProvera;
  String _visitReason = 'Re-supply / Routine';
  final _quantityCtrl = TextEditingController(text: '1');
  final _batchNumberCtrl = TextEditingController();
  final _sysBpCtrl = TextEditingController();
  final _diaBpCtrl = TextEditingController();
  final _weightCtrl = TextEditingController();
  final _nextApptCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  bool _maleInvolvement = false;

  @override
  void initState() {
    super.initState();
    _fpRepo = widget.repository ?? _resolveDefaultRepository();
    if (widget.initialPatient != null) {
      _selectedPatient = widget.initialPatient;
    }
    _loadData();
  }

  static rch.FpRepository _resolveDefaultRepository() {
    try {
      return rch.FpEvaluationPrefsRepository();
    } catch (_) {
      return rch.MemoryFpRepository();
    }
  }

  @override
  void dispose() {
    _dateCtrl.dispose();
    _regNumCtrl.dispose();
    _parityCtrl.dispose();
    _quantityCtrl.dispose();
    _batchNumberCtrl.dispose();
    _sysBpCtrl.dispose();
    _diaBpCtrl.dispose();
    _weightCtrl.dispose();
    _nextApptCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  List<_FpAvailableBatch> _getAvailableBatchesForMethod(String rowId) {
    final list = <_FpAvailableBatch>[];
    final seen = <String>{};

    // 1. From _stockBatches (FpStockBatch from repo)
    for (final b in _stockBatches
        .where((b) => b.commodityRowId == rowId && b.quantityRemaining > 0)) {
      if (seen.add(b.batchNumber)) {
        list.add(_FpAvailableBatch(
          batchNumber: b.batchNumber,
          expiryDate: b.expiryDate,
          quantityRemaining: b.quantityRemaining.toInt(),
          source: 'FP Depot',
        ));
      }
    }

    // 2. From _storeBatches (StockBatch from Stores Inventory)
    final matchingStoreItemIds = _storeItems
        .where((item) {
          final id = item.id.toLowerCase();
          final name = item.name.toLowerCase();
          switch (rowId) {
            case rch.FpCommodityRow.dmpa150DepoProvera:
              return id == 'fp-depo-provera' ||
                  name.contains('depo') ||
                  name.contains('dmpa');
            case rch.FpCommodityRow.jadelle:
              return id == 'm-jadelle' || name.contains('jadelle');
            case rch.FpCommodityRow.implanonNxt:
              return id == 'fp-implanon-nxt' || name.contains('implanon');
            case rch.FpCommodityRow.microgynon:
              return id == 'm-micro' || name.contains('microgynon');
            case rch.FpCommodityRow.microlut:
              return id == 'fp-microlut' || name.contains('microlut');
            case rch.FpCommodityRow.copperTcu380aIud:
              return id.contains('iud') ||
                  id.contains('copper') ||
                  name.contains('iud') ||
                  name.contains('copper');
            case rch.FpCommodityRow.maleCondomLatex:
              return id == 'm-condoms' ||
                  (name.contains('condom') && name.contains('male'));
            case rch.FpCommodityRow.femaleCondom:
              return id == 'fp-female-condom' ||
                  (name.contains('condom') && name.contains('female'));
            case rch.FpCommodityRow.emergencyContraceptivePills:
              return id == 'fp-ecp' ||
                  name.contains('emergency') ||
                  name.contains('postinor');
            case rch.FpCommodityRow.naturalCycleBeads:
              return id == 'fp-cycle-beads' || name.contains('cyclebead');
            case rch.FpCommodityRow.dmpaScProviderAdmin:
            case rch.FpCommodityRow.dmpaScSelfInject:
              return id == 'fp-sayana-press' || name.contains('sayana');
            default:
              return false;
          }
        })
        .map((i) => i.id)
        .toSet();

    for (final b in _storeBatches.where((b) =>
        matchingStoreItemIds.contains(b.itemId) && b.quantityRemaining > 0)) {
      if (seen.add(b.batchNumber)) {
        list.add(_FpAvailableBatch(
          batchNumber: b.batchNumber,
          expiryDate: b.expiryDate,
          quantityRemaining: b.quantityRemaining,
          source: 'Stores Inventory',
        ));
      }
    }

    return list;
  }

  Future<void> _loadData() async {
    final s = HealthCentreLocalStore.instance;
    final localRecords = await s.familyPlanning.getFpRecords();

    final fac = OnboardingService.instance.facility;
    final facId = fac?.id ?? 'fac-hc-01';

    final enrollments = await _fpRepo.getEnrollments(facilityId: facId);
    final contacts = await _fpRepo.getContacts(facilityId: facId);
    final batches = await _fpRepo.getStockBatches();
    final storeBatches = await s.inventory.getStockBatches();
    final storeItems = await s.inventory.getStockItems();

    if (mounted) {
      setState(() {
        _allEnrollments = enrollments;
        _allContacts = contacts;
        _allLocalRecords = localRecords;
        _stockBatches = batches;
        _storeBatches = storeBatches;
        _storeItems = storeItems;
        _loading = false;
      });

      if (_selectedPatient != null) {
        await _reloadSelectedPatientData(_selectedPatient!.id);
      }
    }
  }

  Future<void> _reloadSelectedPatientData(String patientId) async {
    final enrollment = await _fpRepo.getEnrollmentByPatientId(patientId);
    final contacts = await _fpRepo.getContacts(patientId: patientId);
    final localRecs = await HealthCentreLocalStore.instance.familyPlanning
        .getFpRecords(patientId: patientId);

    if (mounted) {
      setState(() {
        _patientEnrollment = enrollment;
        _patientContacts = contacts
          ..sort((a, b) => b.occurredAt.compareTo(a.occurredAt));
        _patientLocalRecords = localRecs
          ..sort((a, b) => b.registeredDate.compareTo(a.registeredDate));
      });
    }
  }

  Future<void> _selectPatient(Patient patient) async {
    await HealthCentreLocalStore.instance.recordClientInteraction(
      patient.id,
      module: 'family_planning',
    );

    setState(() {
      _selectedPatient = patient;
      _isFormOpen = false;
    });

    await _reloadSelectedPatientData(patient.id);
  }

  void _openServiceForm() {
    final now = DateTime.now();
    _dateCtrl.text = HealthOSDatePickerField.formatDate(now);

    final opt = _kFpMethods.firstWhere(
      (m) => m.rowId == _selectedMethodRow,
      orElse: () => _kFpMethods.first,
    );

    if (_patientEnrollment != null) {
      // Continuing user
      _regNumCtrl.text = _patientEnrollment!.fpRegistrationNumber;
      _parityCtrl.text =
          _patientEnrollment!.patientSnapshot.parity?.toString() ?? '';
      _priorFpUse = _patientEnrollment!.fpHistory.priorModernMethodUse;
      _firstEverAttestation =
          _patientEnrollment!.fpHistory.firstEverAttestation;
      _visitReason = 'Re-supply / Routine';

      // Pick their latest used method if available
      final latestContact = _patientContacts.firstOrNull;
      if (latestContact != null && latestContact.methodEvents.isNotEmpty) {
        final mId = latestContact.methodEvents.first.methodCode.code;
        if (_kFpMethods.any((m) => m.rowId == mId)) {
          _selectedMethodRow = mId;
        }
      }
    } else {
      // New enrollment
      final year = now.year;
      final seq = _allEnrollments.length + 1;
      _regNumCtrl.text = 'FP-$year/${seq.toString().padLeft(3, '0')}';
      _parityCtrl.text = '0';
      _priorFpUse = 'no';
      _firstEverAttestation = 'first_time';
      _visitReason = 'New Acceptor';
      _selectedMethodRow = rch.FpCommodityRow.dmpa150DepoProvera;
    }

    _quantityCtrl.text = opt.defaultQuantity.toString();
    final matchingBatches = _getAvailableBatchesForMethod(_selectedMethodRow);
    _batchNumberCtrl.text = matchingBatches.firstOrNull?.batchNumber ?? '';
    _sysBpCtrl.clear();
    _diaBpCtrl.clear();
    _weightCtrl.clear();
    _notesCtrl.clear();
    _maleInvolvement = false;

    final recommendedAppt =
        now.add(Duration(days: opt.defaultResupplyWeeks * 7));
    _nextApptCtrl.text = HealthOSDatePickerField.formatDate(recommendedAppt);

    setState(() => _isFormOpen = true);
  }

  void _onMethodChanged(String rowId) {
    setState(() {
      _selectedMethodRow = rowId;
      final opt = _kFpMethods.firstWhere((m) => m.rowId == rowId);
      _quantityCtrl.text = opt.defaultQuantity.toString();

      final parsedVisit =
          HealthOSDatePickerField.parseDate(_dateCtrl.text.trim()) ??
              DateTime.now();
      final recommendedAppt =
          parsedVisit.add(Duration(days: opt.defaultResupplyWeeks * 7));
      _nextApptCtrl.text = HealthOSDatePickerField.formatDate(recommendedAppt);

      final matchingBatches = _getAvailableBatchesForMethod(rowId);
      _batchNumberCtrl.text = matchingBatches.firstOrNull?.batchNumber ?? '';
    });
  }

  Future<void> _saveServiceRecord() async {
    if (_selectedPatient == null) return;

    final visitDate =
        HealthOSDatePickerField.parseDate(_dateCtrl.text.trim()) ??
            DateTime.now();
    final dateIso = HealthOSDatePickerField.formatDate(visitDate);

    final fac = OnboardingService.instance.facility;
    final facId = fac?.id ?? 'fac-hc-01';
    final worker =
        await HealthCentreLocalStore.instance.workers.getActiveWorker();
    final workerId = worker?.id ?? 'w-cho-1';

    final selectedOpt = _kFpMethods.firstWhere(
      (m) => m.rowId == _selectedMethodRow,
      orElse: () => _kFpMethods.first,
    );

    final qty = int.tryParse(_quantityCtrl.text.trim()) ?? 1;
    final batch = _batchNumberCtrl.text.trim().isNotEmpty
        ? _batchNumberCtrl.text.trim()
        : null;
    final sysBp = int.tryParse(_sysBpCtrl.text.trim());
    final diaBp = int.tryParse(_diaBpCtrl.text.trim());
    final weight = double.tryParse(_weightCtrl.text.trim());
    final nextAppt =
        _nextApptCtrl.text.trim().isNotEmpty ? _nextApptCtrl.text.trim() : null;
    final remarks = _notesCtrl.text.trim();

    final isNewAcceptor =
        _patientEnrollment == null || _visitReason == 'New Acceptor';

    // 1. If client is not enrolled yet, record enrollment
    rch.FpClientEnrollment? enrollment = _patientEnrollment;
    if (enrollment == null) {
      final parityVal = int.tryParse(_parityCtrl.text.trim());
      enrollment = rch.FpClientEnrollment(
        enrollmentId: 'fp-enr-${DateTime.now().millisecondsSinceEpoch}',
        patientId: _selectedPatient!.id,
        facilityId: facId,
        fpRegistrationNumber: _regNumCtrl.text.trim().isNotEmpty
            ? _regNumCtrl.text.trim()
            : 'FP-${DateTime.now().year}/${_allEnrollments.length + 1}',
        firstRegistrationDate: dateIso,
        registerBookYear: DateTime.now().year,
        patientSnapshot: rch.FpPatientSnapshot(
          displayName: _selectedPatient!.fullName,
          dateOfBirth: _selectedPatient!.dateOfBirth,
          ageYearsAtRegistration: _selectedPatient!.ageYears,
          sexAtRegistration: _selectedPatient!.sex.toLowerCase(),
          address: _selectedPatient!.community,
          phoneOriginal: _selectedPatient!.phone,
          phoneE164: _selectedPatient!.phone,
          nhisNumber: _selectedPatient!.nhisNumber,
          maritalStatus: _selectedPatient!.maritalStatus,
          parity: parityVal,
          education: _selectedPatient!.educationCode != null
              ? rch.FpCodedConcept(
                  system: 'ghs-education-levels',
                  code: _selectedPatient!.educationCode!,
                  display: _selectedPatient!.education,
                )
              : null,
          sourceOfFpInformation: _sourceOfInfo,
        ),
        fpHistory: rch.FpHistory(
          priorModernMethodUse: _priorFpUse,
          firstEverAttestation: _firstEverAttestation,
          currentMethod: rch.FpCodedConcept(
            system: 'ghs-fp-methods',
            code: selectedOpt.rowId,
            display: selectedOpt.label,
          ),
        ),
        registeredByWorkerId: workerId,
        createdAt: DateTime.now().toIso8601String(),
      );
      await _fpRepo.saveEnrollment(enrollment);
    }

    // 2. Record service contact in rch repository
    final contact = rch.FpServiceContact(
      contactId: 'fp-con-${DateTime.now().millisecondsSinceEpoch}',
      encounterId: 'enc-fp-${DateTime.now().millisecondsSinceEpoch}',
      enrollmentId: enrollment.enrollmentId,
      patientId: _selectedPatient!.id,
      facilityId: facId,
      occurredAt: visitDate.toIso8601String(),
      localServiceDate: dateIso,
      workerId: workerId,
      visitReason: [_visitReason],
      historyAtContact: rch.FpHistoryAtContact(
        modernFpEverBeforeToday: _priorFpUse,
        priorQualifyingAcceptorContactThisYear: isNewAcceptor ? 'no' : 'yes',
      ),
      sourceClassification:
          isNewAcceptor ? 'NEW_ACCEPTOR' : 'CONTINUING_ACCEPTOR',
      classificationBasis:
          isNewAcceptor ? 'Method initiation' : 'Routine resupply/review',
      methodEvents: [
        rch.FpMethodEvent(
          methodCode: rch.FpCodedConcept(
            system: 'ghs-fp-methods',
            code: selectedOpt.rowId,
            display: selectedOpt.label,
          ),
          action: isNewAcceptor ? 'initiated' : 'resupplied',
          performed: true,
          performedAt: visitDate.toIso8601String(),
          performedByWorkerId: workerId,
        ),
      ],
      actualCommodityIssues: qty > 0
          ? [
              rch.FpCommodityIssue(
                catalogItemId: selectedOpt.rowId,
                quantityActuallyIssued: qty.toDouble(),
                unit: selectedOpt.defaultUnit,
                lotId: batch ?? 'GEN-${DateTime.now().year}',
                issueSource: 'ghs',
                wasDispensed: true,
              ),
            ]
          : const [],
      clinicalAssessments: [
        if (sysBp != null && diaBp != null)
          rch.FpClinicalAssessment(
            code: const rch.FpCodedConcept(
              system: 'loinc',
              code: '8480-6',
              display: 'Blood Pressure',
            ),
            value: '$sysBp/$diaBp',
            unit: 'mmHg',
            observedAt: visitDate.toIso8601String(),
          ),
        if (weight != null)
          rch.FpClinicalAssessment(
            code: const rch.FpCodedConcept(
              system: 'loinc',
              code: '29463-7',
              display: 'Body Weight',
            ),
            value: weight,
            unit: 'kg',
            observedAt: visitDate.toIso8601String(),
          ),
      ],
      counsellingProvided: true,
      maleInvolvement: _maleInvolvement,
      maritalStatusAtContact: _selectedPatient!.maritalStatus,
      ageYearsAtContact: _selectedPatient!.ageYears,
      providerInitials: workerId,
      remarks: remarks,
      followUpDate: nextAppt,
      idempotencyKey:
          'fp-${_selectedPatient!.id}-${DateTime.now().millisecondsSinceEpoch}',
    );
    await _fpRepo.saveContact(contact);

    // 3. Dual-persist to local store family planning repository
    final localRecord = FpClientRecord(
      id: contact.contactId,
      patientId: _selectedPatient!.id,
      registeredDate: visitDate,
      workerId: workerId,
      primaryMethod: selectedOpt.domainMethod,
      acceptorType: isNewAcceptor
          ? AcceptorType.newAcceptor
          : AcceptorType.continuingUser,
      quantityDispensed: qty,
      batchNumber: batch,
      bloodPressureSys: sysBp?.toDouble(),
      bloodPressureDia: diaBp?.toDouble(),
      weightKg: weight,
      nextAppointmentDate: nextAppt,
      notes: remarks,
    );
    await HealthCentreLocalStore.instance.familyPlanning
        .recordFpVisit(localRecord);

    // 4. Log interaction
    await HealthCentreLocalStore.instance.recordClientInteraction(
      _selectedPatient!.id,
      module: 'family_planning',
    );

    // 5. Reload data and show success
    await _loadData();
    if (mounted) {
      setState(() => _isFormOpen = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Family planning service record saved successfully.'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return ResponsiveScaffold(
        title: 'Family Planning Service',
        activeWorkspace: HealthCentreWorkspace.familyPlanning,
        onWorkspaceSelected: widget.onNavigate,
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final fac = OnboardingService.instance.facility;
    final facName = fac?.name ?? 'Awisa Health Centre';

    // 1. Clinical Service Form (Single-column, mobile-first)
    if (_selectedPatient != null && _isFormOpen) {
      return ResponsiveScaffold(
        title: _patientEnrollment != null
            ? 'Record Service Visit'
            : 'New FP Enrollment & Service',
        activeWorkspace: HealthCentreWorkspace.familyPlanning,
        onWorkspaceSelected: widget.onNavigate,
        showBack: true,
        onBack: () => setState(() => _isFormOpen = false),
        body: _buildServiceForm(context),
      );
    }

    // 2. Shared Client Summary
    if (_selectedPatient != null) {
      return ResponsiveScaffold(
        title: 'Family Planning • Client Summary',
        activeWorkspace: HealthCentreWorkspace.familyPlanning,
        onWorkspaceSelected: widget.onNavigate,
        showBack: true,
        onBack: () => setState(() => _selectedPatient = null),
        body: _buildClientSummary(context),
      );
    }

    // 3. Module Home Dashboard
    return ResponsiveScaffold(
      title: 'Family Planning Service',
      activeWorkspace: HealthCentreWorkspace.familyPlanning,
      onWorkspaceSelected: widget.onNavigate,
      body: _buildModuleHome(context, facName),
    );
  }

  Widget _buildBatchSelector(BuildContext context, GSBrandExtension brand) {
    final availableBatches = _getAvailableBatchesForMethod(_selectedMethodRow);

    if (availableBatches.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(GSSpacing.md),
        decoration: BoxDecoration(
          color: brand.background,
          borderRadius: BorderRadius.circular(brand.cardRadius),
          border: Border.all(color: brand.border),
        ),
        child: Row(
          children: [
            Icon(Icons.inventory_2_outlined, color: brand.muted, size: 24),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'FEFO Batch: Auto-allocated from Stores',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                      color: brand.text,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'No active batch registered for this commodity in facility stores. Batches are updated exclusively in Stores (manual typing disabled).',
                    style: TextStyle(fontSize: 12, color: brand.muted),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    if (availableBatches.length == 1) {
      final b = availableBatches.first;
      if (_batchNumberCtrl.text != b.batchNumber) {
        _batchNumberCtrl.text = b.batchNumber;
      }
      return Container(
        padding: const EdgeInsets.all(GSSpacing.md),
        decoration: BoxDecoration(
          color: Colors.teal.shade50.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(brand.cardRadius),
          border: Border.all(color: Colors.teal.shade300),
        ),
        child: Row(
          children: [
            const Icon(Icons.verified, color: Colors.teal, size: 24),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'Active Store Batch: ${b.batchNumber}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                          color: Colors.teal,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.teal.shade700,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          'STORES FEFO',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Expiry: ${b.expiryDate} • In Stock: ${b.quantityRemaining} units (Non-editable in service form)',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.teal.shade900,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final currentVal = availableBatches
            .where((b) => b.batchNumber == _batchNumberCtrl.text)
            .firstOrNull
            ?.batchNumber ??
        availableBatches.first.batchNumber;
    if (_batchNumberCtrl.text != currentVal) {
      _batchNumberCtrl.text = currentVal;
    }

    return DropdownButtonFormField<String>(
      initialValue: currentVal,
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'Store Batch / Lot Number (From Stores) *',
        prefixIcon: Icon(Icons.qr_code_2),
        helperText:
            'Select physical batch received in Stores (manual typing disabled).',
      ),
      items: availableBatches.map((b) {
        return DropdownMenuItem<String>(
          value: b.batchNumber,
          child: Text(
            'Batch: ${b.batchNumber} (Exp: ${b.expiryDate} · ${b.quantityRemaining} in store)',
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 14),
          ),
        );
      }).toList(),
      onChanged: (val) {
        if (val != null) {
          setState(() => _batchNumberCtrl.text = val);
        }
      },
    );
  }

  // ==============================================================
  // VIEW 1: MODULE HOME
  // ==============================================================
  Widget _buildModuleHome(BuildContext context, String facilityName) {
    final now = DateTime.now();

    // Metrics calculations
    final activeClientIds = <String>{
      ..._allEnrollments.map((e) => e.patientId),
      ..._allLocalRecords.map((r) => r.patientId),
    };

    final recordedContactIds = <String>{};
    int newAcceptorsThisMonth = 0;
    int continuingThisMonth = 0;

    for (final c in _allContacts) {
      recordedContactIds.add(c.contactId);
      final d = DateTime.tryParse(c.occurredAt);
      if (d != null && d.year == now.year && d.month == now.month) {
        if (c.sourceClassification == 'NEW_ACCEPTOR') {
          newAcceptorsThisMonth++;
        } else {
          continuingThisMonth++;
        }
      }
    }

    for (final r in _allLocalRecords) {
      if (recordedContactIds.contains(r.id)) continue;
      if (r.registeredDate.year == now.year &&
          r.registeredDate.month == now.month) {
        if (r.acceptorType == AcceptorType.newAcceptor) {
          newAcceptorsThisMonth++;
        } else {
          continuingThisMonth++;
        }
      }
    }

    final seenResupplyIds = <String>{};
    int upcomingResupplies = 0;
    for (final c in _allContacts) {
      if (c.followUpDate == null) continue;
      seenResupplyIds.add(c.contactId);
      final parsed = HealthOSDatePickerField.parseDate(c.followUpDate!);
      if (parsed == null) continue;
      final diff = parsed.difference(now).inDays;
      if (diff >= 0 && diff <= 30) {
        upcomingResupplies++;
      }
    }
    for (final r in _allLocalRecords) {
      if (seenResupplyIds.contains(r.id)) continue;
      if (r.nextAppointmentDate == null) continue;
      final parsed = HealthOSDatePickerField.parseDate(r.nextAppointmentDate!);
      if (parsed == null) continue;
      final diff = parsed.difference(now).inDays;
      if (diff >= 0 && diff <= 30) {
        upcomingResupplies++;
      }
    }

    final metrics = [
      ClinicalModuleMetric(
        label: 'Active FP Clients',
        value: '${activeClientIds.length}',
        subtitle: 'Enrolled or with active method',
        icon: Icons.people_outline,
        color: Colors.blue.shade700,
      ),
      ClinicalModuleMetric(
        label: 'New Acceptors',
        value: '$newAcceptorsThisMonth',
        subtitle: 'Enrolled this month',
        icon: Icons.person_add_alt_1,
        color: Colors.teal.shade700,
      ),
      ClinicalModuleMetric(
        label: 'Continuing Visits',
        value: '$continuingThisMonth',
        subtitle: 'Resupplies & reviews this month',
        icon: Icons.repeat,
        color: Colors.orange.shade700,
      ),
      ClinicalModuleMetric(
        label: 'Upcoming Resupplies',
        value: '$upcomingResupplies',
        subtitle: 'Due within next 30 days',
        icon: Icons.event_available,
        color: Colors.purple.shade700,
      ),
    ];

    return ClinicalModuleHome(
      moduleKey: 'family_planning',
      title: 'Family Planning Service',
      subtitle: '$facilityName • Reproductive & Child Health Unit',
      moduleIcon: Icons.family_restroom,
      metrics: metrics,
      searchLabel: 'Search Family Planning Client',
      searchHint: 'Type client name, folder number, phone, or Ghana Card...',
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

  // ==============================================================
  // VIEW 2: SHARED CLIENT SUMMARY
  // ==============================================================
  Widget _buildClientSummary(BuildContext context) {
    final patient = _selectedPatient!;
    final brand = Theme.of(context).extension<GSBrandExtension>() ??
        GSBrandExtension.godsway;

    // Determine current active method
    String activeMethodLabel = 'None / Unenrolled';
    final latestContact = _patientContacts.firstOrNull;
    if (latestContact != null && latestContact.methodEvents.isNotEmpty) {
      final rowId = latestContact.methodEvents.first.methodCode.code;
      final opt = _kFpMethods.where((m) => m.rowId == rowId).firstOrNull;
      activeMethodLabel = opt?.label.split('(').first.trim() ??
          rch.FpCommodityRow.getLabel(rowId);
    } else if (_patientLocalRecords.isNotEmpty) {
      activeMethodLabel = _patientLocalRecords.first.primaryMethod.label
          .split('(')
          .first
          .trim();
    } else if (_patientEnrollment != null &&
        _patientEnrollment!.fpHistory.currentMethod != null) {
      final currentCode = _patientEnrollment!.fpHistory.currentMethod!.code;
      final opt = _kFpMethods.where((m) => m.rowId == currentCode).firstOrNull;
      activeMethodLabel = opt?.label.split('(').first.trim() ??
          rch.FpCommodityRow.getLabel(currentCode);
    }

    final badges = <ClientSummaryBadge>[
      ClientSummaryBadge(
        label: 'Method: $activeMethodLabel',
        icon: Icons.medication,
        color: _patientEnrollment != null ? Colors.teal : Colors.grey,
      ),
      if (_patientEnrollment != null) ...[
        ClientSummaryBadge(
          label: 'Reg #: ${_patientEnrollment!.fpRegistrationNumber}',
          icon: Icons.badge,
        ),
        if (_patientEnrollment!.patientSnapshot.parity != null)
          ClientSummaryBadge(
            label: 'Parity: ${_patientEnrollment!.patientSnapshot.parity}',
            icon: Icons.child_care,
          ),
        ClientSummaryBadge(
          label: _patientEnrollment!.fpHistory.priorModernMethodUse == 'yes'
              ? 'Prior Modern User: Yes'
              : 'New to Modern FP',
          icon: Icons.history,
        ),
      ] else
        const ClientSummaryBadge(
          label: 'Not yet enrolled in FP',
          icon: Icons.info_outline,
          color: Colors.amber,
        ),
    ];

    // Check next appointment
    String? nextAppointmentDate;
    if (latestContact?.followUpDate != null) {
      nextAppointmentDate = latestContact!.followUpDate;
    } else if (_patientLocalRecords.isNotEmpty &&
        _patientLocalRecords.first.nextAppointmentDate != null) {
      nextAppointmentDate = _patientLocalRecords.first.nextAppointmentDate;
    }

    return SharedClientSummary(
      patient: patient,
      moduleTitle: 'FP',
      onBackToModuleHome: () => setState(() => _selectedPatient = null),
      primaryAddRecordLabel: _patientEnrollment != null
          ? 'Record Service Visit'
          : 'New FP Enrollment & Service',
      primaryAddRecordIcon: _patientEnrollment != null
          ? Icons.add_circle_outline
          : Icons.person_add_alt_1,
      onAddRecord: _openServiceForm,
      statusBadges: badges,
      episodeSummarySection: _buildEpisodeSummaryCard(context, brand),
      followUpAndReferralSection: nextAppointmentDate != null
          ? _buildNextAppointmentCard(context, nextAppointmentDate, brand)
          : null,
      historySection: _buildHistoryTimeline(context, brand),
    );
  }

  Widget _buildEpisodeSummaryCard(
    BuildContext context,
    GSBrandExtension brand,
  ) {
    if (_patientEnrollment == null) {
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
                    'No Family Planning Enrollment Found',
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
                'This client is registered in the master patient database but does not have a formal Family Planning enrollment on file at this facility. Tap "New FP Enrollment & Service" above to capture one-time admission details and initiate their chosen method.',
                style: TextStyle(color: brand.muted, height: 1.4),
              ),
            ],
          ),
        ),
      );
    }

    final enr = _patientEnrollment!;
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
                  'GHS FP Client Admission Details',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                    color: brand.text,
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            _summaryRow('Registration No.', enr.fpRegistrationNumber),
            _summaryRow('First Registered', enr.firstRegistrationDate),
            _summaryRow(
              'Parity (Live Births)',
              enr.patientSnapshot.parity != null
                  ? '${enr.patientSnapshot.parity}'
                  : 'Not recorded',
            ),
            _summaryRow(
              'Prior Modern Method Use',
              enr.fpHistory.priorModernMethodUse == 'yes'
                  ? 'Yes (Experienced Modern User)'
                  : 'No (First Modern Method)',
            ),
            _summaryRow(
              'Attestation',
              enr.fpHistory.firstEverAttestation == 'first_time'
                  ? 'First Time in Life'
                  : 'Prior User Returning',
            ),
            if (enr.patientSnapshot.sourceOfFpInformation != null)
              _summaryRow(
                'Source of Information',
                enr.patientSnapshot.sourceOfFpInformation!,
              ),
            _summaryRow('Registered By', enr.registeredByWorkerId),
          ],
        ),
      ),
    );
  }

  Widget _buildNextAppointmentCard(
    BuildContext context,
    String nextDate,
    GSBrandExtension brand,
  ) {
    final parsed = HealthOSDatePickerField.parseDate(nextDate);
    final now = DateTime.now();
    final isOverdue = parsed != null &&
        parsed.isBefore(now.subtract(const Duration(days: 1)));
    final daysDiff = parsed?.difference(now).inDays ?? 0;

    return Card(
      color: isOverdue ? Colors.red.shade50 : brand.cardSolid,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isOverdue ? Colors.red.shade300 : brand.border,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(GSSpacing.base),
        child: Row(
          children: [
            Icon(
              isOverdue ? Icons.warning_amber : Icons.calendar_today,
              color: isOverdue ? Colors.red.shade800 : brand.primary,
              size: 28,
            ),
            const SizedBox(width: GSSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isOverdue
                        ? 'Resupply Overdue (${daysDiff.abs()} days past)'
                        : 'Next Scheduled Resupply / Review',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: isOverdue ? Colors.red.shade900 : brand.text,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Appointment Date: $nextDate',
                    style: TextStyle(
                      color: isOverdue ? Colors.red.shade700 : brand.muted,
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

  Widget _buildHistoryTimeline(
    BuildContext context,
    GSBrandExtension brand,
  ) {
    Widget content;
    if (_patientContacts.isEmpty && _patientLocalRecords.isEmpty) {
      content = Padding(
        padding: const EdgeInsets.symmetric(vertical: GSSpacing.base),
        child: Center(
          child: Text(
            'No previous visits recorded for this client. Tap "Record Service Visit" to log an encounter.',
            textAlign: TextAlign.center,
            style: TextStyle(color: brand.muted),
          ),
        ),
      );
    } else {
      final items = <Widget>[];

      for (final c in _patientContacts) {
        final methodCode = c.methodEvents.isNotEmpty
            ? c.methodEvents.first.methodCode.code
            : null;
        final methodLabel = methodCode != null
            ? (_kFpMethods
                    .where((m) => m.rowId == methodCode)
                    .firstOrNull
                    ?.label ??
                rch.FpCommodityRow.getLabel(methodCode))
            : 'Consultation & Counselling';

        final qty = c.actualCommodityIssues.isNotEmpty
            ? c.actualCommodityIssues.first.quantityActuallyIssued.toInt()
            : 0;
        final batch = c.actualCommodityIssues.isNotEmpty
            ? c.actualCommodityIssues.first.lotId
            : null;

        final bpAss = c.clinicalAssessments
            .where((a) => a.code.code == '8480-6' || a.code.code == 'BP')
            .firstOrNull;
        final wtAss = c.clinicalAssessments
            .where((a) => a.code.code == '29463-7' || a.code.code == 'WT')
            .firstOrNull;

        items.add(
          _historyItemCard(
            context: context,
            brand: brand,
            dateStr: c.localServiceDate,
            title:
                '${c.visitReason.firstOrNull ?? "Service Visit"} • $methodLabel',
            quantity: qty > 0 ? '$qty dispensed' : 'No commodity issued',
            batch: batch,
            bp: bpAss != null ? '${bpAss.value} mmHg' : null,
            weight: wtAss?.value != null ? '${wtAss!.value} kg' : null,
            nextAppt: c.followUpDate,
            provider: c.providerInitials ?? c.workerId,
            remarks: c.remarks,
          ),
        );
        items.add(const SizedBox(height: GSSpacing.sm));
      }

      // Add local records if not represented
      if (_patientContacts.isEmpty) {
        for (final r in _patientLocalRecords) {
          items.add(
            _historyItemCard(
              context: context,
              brand: brand,
              dateStr: HealthOSDatePickerField.formatDate(r.registeredDate),
              title: '${r.acceptorType.label} • ${r.primaryMethod.label}',
              quantity: '${r.quantityDispensed} dispensed',
              batch: r.batchNumber,
              bp: r.bloodPressureSys != null && r.bloodPressureDia != null
                  ? '${r.bloodPressureSys!.toInt()}/${r.bloodPressureDia!.toInt()} mmHg'
                  : null,
              weight: r.weightKg != null ? '${r.weightKg} kg' : null,
              nextAppt: r.nextAppointmentDate,
              provider: r.workerId,
              remarks: r.notes ?? '',
            ),
          );
          items.add(const SizedBox(height: GSSpacing.sm));
        }
      }

      content = Column(children: items);
    }

    return SectionCard(
      title: 'Family Planning History & Encounters',
      subtitle:
          'Longitudinal record of previous visits, resupplies, and clinical vitals.',
      child: content,
    );
  }

  Widget _historyItemCard({
    required BuildContext context,
    required GSBrandExtension brand,
    required String dateStr,
    required String title,
    required String quantity,
    String? batch,
    String? bp,
    String? weight,
    String? nextAppt,
    required String provider,
    required String remarks,
  }) {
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
                Icon(Icons.event_note, color: brand.primary, size: 18),
                const SizedBox(width: GSSpacing.xs),
                Text(
                  dateStr,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const Spacer(),
                Text(
                  'Staff: $provider',
                  style: TextStyle(color: brand.muted, fontSize: 12),
                ),
              ],
            ),
            const SizedBox(height: GSSpacing.xs),
            Text(
              title,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: brand.text,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: GSSpacing.xs),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                _pill(quantity, Colors.blue),
                if (batch != null && batch.isNotEmpty)
                  _pill('Batch: $batch', Colors.grey),
                if (bp != null) _pill('BP: $bp', Colors.teal),
                if (weight != null) _pill('Weight: $weight', Colors.purple),
                if (nextAppt != null) _pill('Next: $nextAppt', Colors.orange),
              ],
            ),
            if (remarks.isNotEmpty) ...[
              const SizedBox(height: GSSpacing.xs),
              Text(
                'Notes: $remarks',
                style: TextStyle(color: brand.muted, fontSize: 13),
              ),
            ],
          ],
        ),
      ),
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
            width: 170,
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
  // VIEW 3: SINGLE-COLUMN MOBILE-FIRST SERVICE FORM
  // ==============================================================
  Widget _buildServiceForm(BuildContext context) {
    final brand = Theme.of(context).extension<GSBrandExtension>() ??
        GSBrandExtension.godsway;

    final isNewClient = _patientEnrollment == null;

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
          isNewClient
              ? 'New FP Client Enrollment & Service'
              : 'Record FP Service & Resupply',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: brand.text,
              ),
        ),
        const SizedBox(height: GSSpacing.xs),
        Text(
          'Client: ${_selectedPatient!.fullName} (${_selectedPatient!.folderNumber}) • Age: ${_selectedPatient!.ageYears}',
          style: TextStyle(color: brand.muted, fontSize: 14),
        ),
        const SizedBox(height: GSSpacing.base),

        // -------------------------------------------------------------
        // SECTION 1: ONE-TIME ADMISSION (ONLY FOR NEW ENROLLMENT)
        // -------------------------------------------------------------
        if (isNewClient) ...[
          Card(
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
                  Text(
                    '1. ONE-TIME GHS FP REGISTRATION ADMISSION',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                      color: brand.primary,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Captured once on initial family planning admission and reused across all subsequent visits.',
                    style: TextStyle(color: brand.muted, fontSize: 13),
                  ),
                  const Divider(height: 24),

                  // FP Registration Number
                  TextFormField(
                    controller: _regNumCtrl,
                    style: const TextStyle(fontSize: 16),
                    decoration: const InputDecoration(
                      labelText: 'GHS FP Registration Number *',
                      hintText: 'e.g. FP-2026/042',
                      prefixIcon: Icon(Icons.badge_outlined),
                    ),
                  ),
                  const SizedBox(height: GSSpacing.base),

                  // Parity (Live Births)
                  TextFormField(
                    controller: _parityCtrl,
                    keyboardType: TextInputType.number,
                    style: const TextStyle(fontSize: 16),
                    decoration: const InputDecoration(
                      labelText: 'Parity (Live Births) *',
                      hintText: 'e.g. 0, 1, 2...',
                      prefixIcon: Icon(Icons.child_care),
                    ),
                  ),
                  const SizedBox(height: GSSpacing.base),

                  // Prior Modern Method Use
                  const Text(
                    'Prior Modern Contraceptive Use',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                  ),
                  const SizedBox(height: GSSpacing.xs),
                  TapChipGroup<String>(
                    forceVertical: true,
                    items: const [
                      TapChipItem(
                          value: 'no', label: 'No (First Modern Method)'),
                      TapChipItem(
                          value: 'yes', label: 'Yes (Experienced User)'),
                      TapChipItem(value: 'unknown', label: 'Unknown'),
                    ],
                    selectedValue: _priorFpUse,
                    onChanged: (val) {
                      if (val != null) setState(() => _priorFpUse = val);
                    },
                  ),
                  const SizedBox(height: GSSpacing.base),

                  // First Ever Attestation
                  const Text(
                    'Acceptor Attestation',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                  ),
                  const SizedBox(height: GSSpacing.xs),
                  TapChipGroup<String>(
                    forceVertical: true,
                    items: const [
                      TapChipItem(
                        value: 'first_time',
                        label: 'First time in life (Never used modern FP)',
                      ),
                      TapChipItem(
                        value: 'prior_user_returning',
                        label: 'Prior user returning / re-initiating',
                      ),
                      TapChipItem(
                        value: 'insufficient_history',
                        label: 'Insufficient history',
                      ),
                    ],
                    selectedValue: _firstEverAttestation,
                    onChanged: (val) {
                      if (val != null) {
                        setState(() => _firstEverAttestation = val);
                      }
                    },
                  ),
                  const SizedBox(height: GSSpacing.base),

                  // Source of Information
                  const Text(
                    'Information Source',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                  ),
                  const SizedBox(height: GSSpacing.xs),
                  TapChipGroup<String>(
                    forceVertical: true,
                    items: const [
                      TapChipItem(
                        value: 'Health Worker / Clinic',
                        label: 'Health Worker / Clinic',
                      ),
                      TapChipItem(
                        value: 'Peer / Friend / Relative',
                        label: 'Peer / Friend / Relative',
                      ),
                      TapChipItem(
                        value: 'Media (Radio / TV / Online)',
                        label: 'Media (Radio / TV / Online)',
                      ),
                      TapChipItem(
                        value: 'Community Outreach / CHV',
                        label: 'Community Outreach / CHV',
                      ),
                      TapChipItem(value: 'Other', label: 'Other'),
                    ],
                    selectedValue: _sourceOfInfo,
                    onChanged: (val) {
                      if (val != null) setState(() => _sourceOfInfo = val);
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: GSSpacing.base),
        ],

        // -------------------------------------------------------------
        // SECTION 2: SERVICE VISIT & COMMODITY DISPENSING
        // -------------------------------------------------------------
        Card(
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
                Text(
                  isNewClient
                      ? '2. CLINICAL SERVICE & COMMODITY DISPENSING'
                      : 'SERVICE VISIT & COMMODITY DISPENSING',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                    color: brand.primary,
                    letterSpacing: 0.5,
                  ),
                ),
                const Divider(height: 24),

                // Visit Date
                HealthOSDatePickerField(
                  controller: _dateCtrl,
                  label: 'Visit Date (DD-MM-YYYY) *',
                  firstDate: DateTime(2020),
                  lastDate: DateTime.now(),
                  onDateSelected: (d) {
                    _dateCtrl.text = HealthOSDatePickerField.formatDate(d);
                    final opt = _kFpMethods.firstWhere(
                      (m) => m.rowId == _selectedMethodRow,
                    );
                    final recommendedAppt =
                        d.add(Duration(days: opt.defaultResupplyWeeks * 7));
                    _nextApptCtrl.text =
                        HealthOSDatePickerField.formatDate(recommendedAppt);
                  },
                ),
                const SizedBox(height: GSSpacing.base),

                // Visit Reason / Client Status
                const Text(
                  'Visit Reason / Service Category *',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                ),
                const SizedBox(height: GSSpacing.xs),
                TapChipGroup<String>(
                  forceVertical: true,
                  items: [
                    if (isNewClient)
                      const TapChipItem(
                        value: 'New Acceptor',
                        label: 'New Acceptor (Method Initiation)',
                      ),
                    const TapChipItem(
                      value: 'Re-supply / Routine',
                      label: 'Re-supply / Routine Visit',
                    ),
                    const TapChipItem(
                      value: 'Method Switch',
                      label: 'Method Switch',
                    ),
                    const TapChipItem(
                      value: 'Review / Side-effects',
                      label: 'Review / Side-effects',
                    ),
                    const TapChipItem(
                      value: 'Removal',
                      label: 'Implant / IUD Removal',
                    ),
                    const TapChipItem(
                      value: 'Counselling Only',
                      label: 'Counselling Only (No Commodity)',
                    ),
                  ],
                  selectedValue: _visitReason,
                  onChanged: (val) {
                    if (val != null) setState(() => _visitReason = val);
                  },
                ),
                const SizedBox(height: GSSpacing.base),

                // Clinical Vitals: Blood Pressure & Weight (WHO Medical Eligibility Criteria)
                Row(
                  children: [
                    const Text(
                      'Clinical Vitals',
                      style:
                          TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '(Eligibility assessment before issuing method)',
                      style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: GSSpacing.xs),
                TextFormField(
                  controller: _sysBpCtrl,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(fontSize: 16),
                  decoration: const InputDecoration(
                    labelText: 'Systolic Blood Pressure (mmHg)',
                    hintText: 'e.g. 120',
                    prefixIcon: Icon(Icons.favorite_outline),
                  ),
                ),
                const SizedBox(height: GSSpacing.sm),
                TextFormField(
                  controller: _diaBpCtrl,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(fontSize: 16),
                  decoration: const InputDecoration(
                    labelText: 'Diastolic Blood Pressure (mmHg)',
                    hintText: 'e.g. 80',
                    prefixIcon: Icon(Icons.favorite_border),
                  ),
                ),
                const SizedBox(height: GSSpacing.sm),
                TextFormField(
                  controller: _weightCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  style: const TextStyle(fontSize: 16),
                  decoration: const InputDecoration(
                    labelText: 'Client Weight (kg)',
                    hintText: 'e.g. 62.5',
                    prefixIcon: Icon(Icons.monitor_weight_outlined),
                  ),
                ),
                const SizedBox(height: GSSpacing.base),

                // Method Selection
                DropdownButtonFormField<String>(
                  initialValue: _selectedMethodRow,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Family Planning Method *',
                    prefixIcon: Icon(Icons.medication_outlined),
                  ),
                  items: _kFpMethods.map((m) {
                    return DropdownMenuItem<String>(
                      value: m.rowId,
                      child: Text(
                        m.label,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 15),
                      ),
                    );
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) _onMethodChanged(val);
                  },
                ),
                const SizedBox(height: GSSpacing.base),

                // Quantity Dispensed
                TextFormField(
                  controller: _quantityCtrl,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(fontSize: 16),
                  decoration: InputDecoration(
                    labelText: 'Quantity Dispensed *',
                    helperText:
                        'Default units: ${_kFpMethods.firstWhere((m) => m.rowId == _selectedMethodRow).defaultUnit}',
                    prefixIcon: const Icon(Icons.production_quantity_limits),
                  ),
                ),
                const SizedBox(height: GSSpacing.base),

                // Batch Allocation (From Facility Stores FEFO - Non-editable in service form)
                _buildBatchSelector(context, brand),
                const SizedBox(height: GSSpacing.base),

                // Next Scheduled Appointment / Resupply Date
                HealthOSDatePickerField(
                  controller: _nextApptCtrl,
                  label: 'Next Resupply / Review Date (DD-MM-YYYY) *',
                  firstDate: DateTime.now(),
                  lastDate: DateTime.now().add(const Duration(days: 365 * 6)),
                  onDateSelected: (d) {
                    _nextApptCtrl.text = HealthOSDatePickerField.formatDate(d);
                  },
                ),
                const SizedBox(height: GSSpacing.base),

                // Male / Partner Involvement
                SwitchListTile(
                  title: const Text(
                    'Male / Partner Involvement',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text(
                    'Partner accompanied client, participated in counselling, or supported decision.',
                  ),
                  value: _maleInvolvement,
                  activeThumbColor: brand.primary,
                  onChanged: (val) => setState(() => _maleInvolvement = val),
                  contentPadding: EdgeInsets.zero,
                ),
                const SizedBox(height: GSSpacing.base),

                // Clinical Notes / Remarks
                TextFormField(
                  controller: _notesCtrl,
                  maxLines: 3,
                  style: const TextStyle(fontSize: 16),
                  decoration: const InputDecoration(
                    labelText: 'Clinical Notes / Side-Effects / Remarks',
                    hintText:
                        'Any complaints, counselling provided, or referral actions...',
                    alignLabelWithHint: true,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: GSSpacing.lg),

        // Save Button
        FilledButton.icon(
          onPressed: _saveServiceRecord,
          icon: const Icon(Icons.check_circle_outline),
          label: const Text(
            'Save Family Planning Record',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(GSSpacing.primaryButtonHeight),
          ),
        ),
        const SizedBox(height: GSSpacing.huge),
      ],
    );
  }
}
