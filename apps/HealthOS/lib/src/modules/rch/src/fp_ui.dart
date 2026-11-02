import 'package:flutter/material.dart';
import 'package:health_centre_app/gs_healthos_ui.dart';
import 'fp_models.dart';
import 'fp_classification_engine.dart';
import 'fp_reporting_engine.dart';
import 'fp_print_layouts.dart';
import 'fp_store.dart';
import 'maternal_models.dart';

/// Simplified patient item adapter for Family Planning.
class FpPatientSummary {
  final String id;
  final String displayName;
  final String? nhisNumber;
  final String? phone;
  final String? dateOfBirth;
  final int ageYears;
  final String? address;
  final String sex;

  const FpPatientSummary({
    required this.id,
    required this.displayName,
    this.nhisNumber,
    this.phone,
    this.dateOfBirth,
    required this.ageYears,
    this.address,
    this.sex = 'female',
  });
}

/// One unified Family Planning Workspace for CHPS and Health Centre.
///
/// Surfaces the two core GHS operational instruments:
/// 1. Attendance (Daily Log Book) — from GHS Daily Log Book for routine visits,
///    re-supply, reviews and commodity dispensing.
/// 2. New Acceptor Services (Client Register) — from GHS FP Register for new
///    client enrollments, method transitions, and 12-month follow-up tracking.
/// 3. Monthly Reports — Form B and Form B2 returns derived from source encounters.
class FpWorkspaceScreen extends StatefulWidget {
  final FacilityMetadataSnapshot facilityMetadata;
  final String currentWorkerId;
  final FpRepository repository;
  final List<FpPatientSummary>? initialPatients;
  final VoidCallback? onBack;
  final bool wrapInScaffold;

  const FpWorkspaceScreen({
    super.key,
    required this.facilityMetadata,
    required this.currentWorkerId,
    required this.repository,
    this.initialPatients,
    this.onBack,
    this.wrapInScaffold = true,
    this.isServiceEncounterOnly = false,
  });

  final bool isServiceEncounterOnly;

  @override
  State<FpWorkspaceScreen> createState() => _FpWorkspaceScreenState();
}

class _FpWorkspaceScreenState extends State<FpWorkspaceScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<FpPatientSummary> _patients = [];
  FpPatientSummary? _selectedPatient;
  FpClientEnrollment? _patientEnrollment;
  List<FpClientEnrollment> _allEnrollments = [];
  List<FpServiceContact> _allContacts = [];
  List<FpStockBatch> _stockBatches = [];
  bool _loading = true;

  // Search & Filter
  final _searchCtrl = TextEditingController();
  int _reportYear = DateTime.now().year;
  int _reportMonth = DateTime.now().month;

  // Sub-navigation & View Modes
  int _reportSubTab = 0; // 0: Form B Pg 1, 1: Form B Pg 2, 2: Form B2
  String _statusCategory = 'NEW_ACCEPTOR'; // 'NEW_ACCEPTOR', 'CONTINUING_ACCEPTOR', 'FP_VISIT', 'COUNSELLING_ONLY'
  String _commodityMode = 'WITH_COMMODITY';
  bool _isReview = false;
  bool _implantRemoval = false;
  bool _iudRemoval = false;
  DateTime _encounterDate = DateTime.now();
  final _providerInitialsCtrl = TextEditingController();

  // Enrollment Form State
  final _regNumCtrl = TextEditingController();
  String _priorFpUse = 'unknown'; // 'yes', 'no', 'unknown'
  String _firstEverAttestation = 'insufficient_history';
  String _maritalStatus = 'not_recorded';
  int? _parity;
  String _education = 'not_recorded';
  String _sourceOfInfo = 'not_recorded';
  bool _postpartumFpAtReg = false;

  // Service Contact Form State
  String _selectedMethodId = '';
  String _methodAction = 'not_recorded';
  String _selectedVisitReason = 'not_recorded';
  bool _showServiceEntry = false;
  String _patientSearch = '';
  int _dispenseQuantity = 0;
  bool _counsellingProvided = false;
  bool _maleInvolvement = false;
  bool _postpartumFpAtContact = false;
  final _sysCtrl = TextEditingController();
  final _diaCtrl = TextEditingController();
  final _weightCtrl = TextEditingController();
  final _nextApptCtrl = TextEditingController();
  final _remarksCtrl = TextEditingController();

  // Reporting Compilation Cache
  List<FormBPage1Row>? _compiledFormBPage1;
  FormBPage2Result? _compiledFormBPage2;
  List<FormB2Row>? _compiledFormB2;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _providerInitialsCtrl.text = widget.currentWorkerId;
    if (widget.isServiceEncounterOnly) {
      _showServiceEntry = true;
    }
    _loadInitialData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _providerInitialsCtrl.dispose();
    _searchCtrl.dispose();
    _regNumCtrl.dispose();
    _sysCtrl.dispose();
    _diaCtrl.dispose();
    _weightCtrl.dispose();
    _nextApptCtrl.dispose();
    _remarksCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    setState(() => _loading = true);

    _patients = List.of(widget.initialPatients ?? const []);

    final enrollments = await widget.repository.getEnrollments(
      facilityId: widget.facilityMetadata.facilityIdentifier,
    );
    final contacts = await widget.repository.getContacts(
      facilityId: widget.facilityMetadata.facilityIdentifier,
    );
    final batches = await widget.repository.getStockBatches();

    _allEnrollments = enrollments;
    _allContacts = contacts;
    _stockBatches = batches;

    _selectedPatient = null;
    _patientEnrollment = null;

    _compileReports();

    if (mounted) {
      setState(() => _loading = false);
    }
  }

  Future<void> _onPatientSelected(FpPatientSummary patient) async {
    _selectedPatient = patient;
    final enrollment =
        await widget.repository.getEnrollmentByPatientId(patient.id);
    setState(() {
      _patientEnrollment = enrollment;
      if (enrollment != null) {
        _regNumCtrl.text = enrollment.fpRegistrationNumber;
        _priorFpUse = enrollment.fpHistory.priorModernMethodUse;
        _firstEverAttestation = enrollment.fpHistory.firstEverAttestation;
        _maritalStatus =
            enrollment.patientSnapshot.maritalStatus ?? 'not_recorded';
        _parity = enrollment.patientSnapshot.parity;
        _education =
            enrollment.patientSnapshot.education?.display ?? 'not_recorded';
        _sourceOfInfo =
            enrollment.patientSnapshot.sourceOfFpInformation ?? 'not_recorded';
        _methodAction = 'not_recorded';
        _selectedVisitReason = 'not_recorded';
      } else {
        _regNumCtrl.text =
            'FP-${DateTime.now().year}/${_allEnrollments.length + 101}';
        _priorFpUse = 'unknown';
        _firstEverAttestation = 'insufficient_history';
        _maritalStatus = 'not_recorded';
        _parity = null;
        _education = 'not_recorded';
        _sourceOfInfo = 'not_recorded';
        _methodAction = 'not_recorded';
        _selectedVisitReason = 'not_recorded';
      }
      _selectedMethodId = '';
      _dispenseQuantity = 0;
      _sysCtrl.clear();
      _diaCtrl.clear();
      _weightCtrl.clear();
      _nextApptCtrl.clear();
      _remarksCtrl.clear();
      _counsellingProvided = false;
    });
  }

  void _onStartVisitForPatientId(String patientId) {
    final patient = _patients.where((p) => p.id == patientId).firstOrNull;
    if (patient != null) {
      _onPatientSelected(patient);
    }
    setState(() {
      _showServiceEntry = true;
      if (!widget.isServiceEncounterOnly) {
        _tabController.animateTo(2);
      }
    });
  }

  void _applyStatusCategory(String cat) {
    setState(() {
      _statusCategory = cat;
      switch (cat) {
        case 'NEW_ACCEPTOR':
          _selectedVisitReason = 'method_initiation';
          _methodAction = 'initiated';
          _priorFpUse = 'no';
          _firstEverAttestation = 'confirmed_first_ever';
          break;
        case 'CONTINUING_ACCEPTOR':
          _selectedVisitReason = 'resupply';
          _methodAction = 'continued';
          _priorFpUse = 'yes';
          _firstEverAttestation = 'not_first_ever';
          break;
        case 'FP_VISIT':
          _selectedVisitReason = 'resupply';
          _methodAction = 'resupplied';
          _priorFpUse = 'yes';
          _firstEverAttestation = 'not_first_ever';
          break;
        case 'COUNSELLING_ONLY':
          _selectedVisitReason = 'counselling_only';
          _methodAction = 'counselled';
          _dispenseQuantity = 0;
          break;
      }
    });
  }

  void _compileReports() {
    final monthContacts = _allContacts.where((c) {
      try {
        final dt = DateTime.parse(c.localServiceDate);
        return dt.year == _reportYear && dt.month == _reportMonth;
      } catch (_) {
        return false;
      }
    }).toList();

    _compiledFormBPage1 = FpReportingEngine.compileFormBPage1(
      monthContacts: monthContacts,
    );
    _compiledFormBPage2 = FpReportingEngine.compileFormBPage2(
      monthContacts: monthContacts,
    );
    _compiledFormB2 = FpReportingEngine.compileFormB2(
      monthContacts: monthContacts,
    );
  }

  Future<void> _saveFpRecord() async {
    if (_selectedPatient == null ||
        _selectedVisitReason == 'not_recorded' ||
        _methodAction == 'not_recorded') {
      _showSaveError('Select a client, visit reason and performed action.');
      return;
    }
    final pat = _selectedPatient!;
    if (_selectedMethodId.isEmpty &&
        _selectedVisitReason != 'counselling_only') {
      _showSaveError('Select the method or commodity actually provided.');
      return;
    }
    if (_selectedMethodId.isNotEmpty &&
        !FpCommodityRow.isAvailableForClientSex(_selectedMethodId, pat.sex) &&
        _selectedVisitReason != 'counselling_only') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Choose a method appropriate for this client.')),
      );
      return;
    }
    final now = DateTime.now();
    final todayStr = now.toIso8601String().substring(0, 10);
    final facId = widget.facilityMetadata.facilityIdentifier ?? 'facility-chps';

    final isCounsellingOnly = _selectedVisitReason == 'counselling_only';
    final requiresCommodityIssue = !isCounsellingOnly &&
        _methodAction != 'removed' &&
        _methodAction != 'reviewed' &&
        _methodAction != 'counselled' &&
        FpCommodityRow.requiresPhysicalCommodity(_selectedMethodId);
    if (requiresCommodityIssue && _dispenseQuantity <= 0) {
      _showSaveError('Record the actual quantity issued before saving.');
      return;
    }

    // 1. Enrollment handling
    FpClientEnrollment? enrollment = _patientEnrollment;
    if (enrollment == null && !isCounsellingOnly) {
      enrollment = FpClientEnrollment(
        enrollmentId: 'fp-enroll-${pat.id}-${now.millisecondsSinceEpoch}',
        patientId: pat.id,
        facilityId: facId,
        fpRegistrationNumber: _regNumCtrl.text.trim().isNotEmpty
            ? _regNumCtrl.text.trim()
            : 'FP-${now.year}/${_allEnrollments.length + 101}',
        firstRegistrationDate: todayStr,
        registerBookYear: now.year,
        patientSnapshot: FpPatientSnapshot(
          displayName: pat.displayName,
          nhisNumber: pat.nhisNumber,
          phoneE164: pat.phone,
          phoneOriginal: pat.phone,
          sexAtRegistration: pat.sex,
          dateOfBirth: pat.dateOfBirth,
          ageYearsAtRegistration: pat.ageYears,
          address: pat.address,
          maritalStatus: _maritalStatus,
          parity: _parity,
          education: FpCodedConcept(
              system: 'ghs-education',
              code: _education.toLowerCase(),
              display: _education),
          sourceOfFpInformation: _sourceOfInfo,
        ),
        fpHistory: FpHistory(
          priorModernMethodUse: _priorFpUse,
          firstEverAttestation: _firstEverAttestation,
          currentMethod: FpCodedConcept(
            system: 'ghs-fp-methods',
            code: _selectedMethodId,
            display: FpCommodityRow.getLabel(_selectedMethodId),
          ),
          postpartumFpAtRegistration: _postpartumFpAtReg,
        ),
        registeredByWorkerId: widget.currentWorkerId,
        createdAt: now.toIso8601String(),
      );

      await widget.repository.saveEnrollment(enrollment);
      _patientEnrollment = enrollment;
    }

    // 2. Automated FEFO inventory allocation
    final actualCommodityIssues = <FpCommodityIssue>[];
    if (requiresCommodityIssue) {
      try {
        final allocations = await widget.repository.allocateFefo(
          commodityRowId: _selectedMethodId,
          quantity: _dispenseQuantity.toDouble(),
          workerId: widget.currentWorkerId,
          patientId: pat.id,
          onDate: now,
        );

        for (final alloc in allocations) {
          actualCommodityIssues.add(FpCommodityIssue(
            catalogItemId: _selectedMethodId,
            quantityActuallyIssued: alloc.quantityAllocated,
            unit: FpCommodityRow.getUnit(_selectedMethodId),
            stockTransactionId: alloc.stockTransactionId,
            lotId: alloc.batchNumber,
            issueSource: alloc.issueSource,
            wasDispensed: true,
          ));
        }
      } catch (e) {
        _showSaveError('No verified stock issue was recorded: $e');
        return;
      }
    }

    // 3. Method events
    final methodEvents = <FpMethodEvent>[];
    if (!isCounsellingOnly) {
      methodEvents.add(FpMethodEvent(
        methodCode: FpCodedConcept(
          system: 'ghs-fp-methods',
          code: _selectedMethodId,
          display: FpCommodityRow.getLabel(_selectedMethodId),
        ),
        action: _methodAction,
        performed: true,
        performedByWorkerId: widget.currentWorkerId,
        performedAt: now.toIso8601String(),
      ));
    }

    // 4. Clinical Assessments
    final assessments = <FpClinicalAssessment>[];
    final sys = double.tryParse(_sysCtrl.text.trim());
    final dia = double.tryParse(_diaCtrl.text.trim());
    if (sys != null && dia != null) {
      assessments.add(FpClinicalAssessment(
        code: const FpCodedConcept(
            system: 'loinc', code: '85354-9', display: 'Blood Pressure'),
        value: {'sys': sys, 'dia': dia},
        unit: 'mmHg',
        observedAt: now.toIso8601String(),
      ));
    }
    final wt = double.tryParse(_weightCtrl.text.trim());
    if (wt != null) {
      assessments.add(FpClinicalAssessment(
        code: const FpCodedConcept(
            system: 'loinc', code: '29463-7', display: 'Body Weight'),
        value: wt,
        unit: 'kg',
        observedAt: now.toIso8601String(),
      ));
    }

    // 5. Prior contacts in year
    final clientPriorYearContacts = _allContacts.where((c) {
      if (c.patientId != pat.id) return false;
      try {
        final dt = DateTime.parse(c.localServiceDate);
        return dt.year == now.year &&
            c.sourceClassification != 'counselling_only';
      } catch (_) {
        return false;
      }
    }).toList();

    final hasPriorQualifyingContactThisYear =
        clientPriorYearContacts.isNotEmpty;

    // 6. GHS Classification evaluation
    final classification = FpClassificationEngine.classifyContact(
      counsellingOnlyVisit: isCounsellingOnly,
      modernFpEverBeforeToday: _priorFpUse,
      hasPriorQualifyingContactThisYear: hasPriorQualifyingContactThisYear,
      hasCommodityIssued: actualCommodityIssues.isNotEmpty,
      hasModernMethodAcceptedOrActive: methodEvents.isNotEmpty,
      isRemovalOrReviewOnly:
          _methodAction == 'removed' || _methodAction == 'reviewed',
    );

    // 7. Service Contact creation
    final contact = FpServiceContact(
      contactId: 'fp-contact-${pat.id}-${now.millisecondsSinceEpoch}',
      encounterId: 'encounter-fp-${now.millisecondsSinceEpoch}',
      enrollmentId: enrollment?.enrollmentId,
      patientId: pat.id,
      facilityId: facId,
      occurredAt: now.toIso8601String(),
      localServiceDate: todayStr,
      workerId: widget.currentWorkerId,
      visitReason: [_selectedVisitReason],
      historyAtContact: FpHistoryAtContact(
        modernFpEverBeforeToday: _priorFpUse,
        priorQualifyingAcceptorContactThisYear:
            hasPriorQualifyingContactThisYear ? 'yes' : 'no',
      ),
      sourceClassification: classification.type.code,
      classificationBasis: classification.basis,
      methodEvents: methodEvents,
      actualCommodityIssues: actualCommodityIssues,
      clinicalAssessments: assessments,
      counsellingProvided: _counsellingProvided,
      maleInvolvement: _maleInvolvement,
      maritalStatusAtContact: _maritalStatus,
      ageYearsAtContact: pat.ageYears,
      postpartumFp: _postpartumFpAtContact,
      providerInitials: widget.currentWorkerId,
      remarks: _remarksCtrl.text.trim(),
      followUpDate: _nextApptCtrl.text.trim().isNotEmpty
          ? _nextApptCtrl.text.trim()
          : null,
      idempotencyKey:
          'fp-${pat.id}-$todayStr-$_selectedMethodId-$_methodAction',
      status: 'completed',
      completedAt: now.toIso8601String(),
    );

    await widget.repository.saveContact(contact);

    // Reload and notify
    await _loadInitialData();

    if (!mounted) return;
    if (widget.isServiceEncounterOnly) {
      setState(() {
        _selectedPatient = null;
        _showServiceEntry = true;
        _selectedMethodId = '';
        _dispenseQuantity = 0;
        _sysCtrl.clear();
        _diaCtrl.clear();
        _weightCtrl.clear();
        _nextApptCtrl.clear();
        _remarksCtrl.clear();
      });
    } else {
      setState(() => _showServiceEntry = false);
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
            'FP service contact saved successfully (${classification.type.label})!'),
      ),
    );
  }

  void _showSaveError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final brand = Theme.of(context).extension<HealthOSBrandExtension>() ??
        HealthOSBrandExtension.godsway;

    final content = _loading
        ? const Center(child: CircularProgressIndicator())
        : (widget.isServiceEncounterOnly || _showServiceEntry)
            ? _buildServiceEntryTab(brand)
            : DefaultTabController(
                length: 3,
                child: Column(
                  children: [
                    Container(
                      color: brand.cardSolid,
                      child: TabBar(
                        labelColor: brand.primary,
                        unselectedLabelColor: brand.muted,
                        indicatorColor: brand.primary,
                        tabs: const [
                          Tab(
                            icon: Icon(Icons.event_note),
                            text: 'Attendance (Daily Log)',
                          ),
                          Tab(
                            icon: Icon(Icons.assignment_ind),
                            text: 'New Acceptors (Register)',
                          ),
                          Tab(
                            icon: Icon(Icons.analytics_outlined),
                            text: 'Reports (Form B & B2)',
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: TabBarView(
                        children: [
                          _buildDailyLogbookTab(brand),
                          _buildClientRegisterTab(brand),
                          _buildReportsTab(brand),
                        ],
                      ),
                    ),
                  ],
                ),
              );

    if (!widget.wrapInScaffold) {
      return content;
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Family Planning & Reproductive Health'),
        leading: widget.onBack != null
            ? IconButton(
                icon: const Icon(Icons.arrow_back), onPressed: widget.onBack)
            : null,
      ),
      body: content,
    );
  }

  /// 1. Attendance Tab — faithfully matches GHS FP Daily Log Book (FP dialy Log.jpg)
  Widget _buildDailyLogbookTab(HealthOSBrandExtension brand) {
    final enrollmentsMap = {for (final e in _allEnrollments) e.enrollmentId: e};

    final filteredContacts = _allContacts.where((c) {
      try {
        final dt = DateTime.parse(c.localServiceDate);
        return dt.year == _reportYear && dt.month == _reportMonth;
      } catch (_) {
        return false;
      }
    }).toList();

    final logbookRows = FpReportingEngine.compileDailyLogbook(
      contacts: filteredContacts,
      enrollmentsById: enrollmentsMap,
    );

    final maleInvolvementCount =
        logbookRows.where((r) => r.maleInvolvement).length;
    final newAcceptorsCount = logbookRows
        .where((r) => r.statusClassification.toLowerCase().contains('new'))
        .length;
    final continuingCount = logbookRows
        .where(
            (r) => r.statusClassification.toLowerCase().contains('continuing'))
        .length;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Title & Period Selector
        Card(
          elevation: 0,
          color: brand.cardSolid,
          shape: RoundedRectangleBorder(
            side: BorderSide(color: brand.border),
            borderRadius: BorderRadius.circular(brand.cardRadius),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.event_note, color: brand.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'GHANA HEALTH SERVICE — FP DAILY LOG BOOK',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: brand.textPrimary,
                            ),
                          ),
                          Text(
                            'Daily attendance, commodity re-supply, reviews & consultations',
                            style: TextStyle(fontSize: 12, color: brand.muted),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 12,
                  runSpacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('Month: ',
                            style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: brand.textPrimary)),
                        DropdownButton<int>(
                          value: _reportMonth,
                          items: List.generate(
                            12,
                            (i) => DropdownMenuItem(
                              value: i + 1,
                              child: Text('Month ${i + 1}'),
                            ),
                          ),
                          onChanged: (m) {
                            if (m != null) {
                              setState(() {
                                _reportMonth = m;
                                _compileReports();
                              });
                            }
                          },
                        ),
                      ],
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('Year: ',
                            style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: brand.textPrimary)),
                        DropdownButton<int>(
                          value: _reportYear,
                          items: [2024, 2025, 2026, 2027]
                              .map((y) =>
                                  DropdownMenuItem(value: y, child: Text('$y')))
                              .toList(),
                          onChanged: (y) {
                            if (y != null) {
                              setState(() {
                                _reportYear = y;
                                _compileReports();
                              });
                            }
                          },
                        ),
                      ],
                    ),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: brand.primary,
                        foregroundColor: Colors.white,
                      ),
                      icon: const Icon(Icons.add),
                      label: const Text('Record family planning visit'),
                      onPressed: () {
                        setState(() {
                          _showServiceEntry = true;
                          if (!widget.isServiceEncounterOnly) {
                            _tabController.animateTo(2);
                          }
                        });
                      },
                    ),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: brand.textPrimary,
                        side: BorderSide(color: brand.border),
                      ),
                      icon: const Icon(Icons.print_outlined),
                      label: const Text('View / Print Daily Logbook'),
                      onPressed: () {
                        Navigator.of(context).push(MaterialPageRoute(
                          builder: (_) => FpDailyLogbookPrintView(
                            facilityName: widget.facilityMetadata.facilityName,
                            district: widget.facilityMetadata.district,
                            region: widget.facilityMetadata.region,
                            periodLabel: '$_reportMonth/$_reportYear',
                            rows: logbookRows,
                          ),
                        ));
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 12),

        // Summary Metric Tiles
        Row(
          children: [
            Expanded(
              child: _statCard(
                brand,
                'Total Visits in Period',
                '${logbookRows.length}',
                Icons.event_available,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _statCard(
                brand,
                'New Acceptors',
                '$newAcceptorsCount',
                Icons.person_add_alt_1,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _statCard(
                brand,
                'Continuing Users',
                '$continuingCount',
                Icons.repeat,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _statCard(
                brand,
                'Partner Involvement',
                '$maleInvolvementCount (${logbookRows.isEmpty ? 0 : ((maleInvolvementCount / logbookRows.length) * 100).round()}%)',
                Icons.people,
              ),
            ),
          ],
        ),

        const SizedBox(height: 16),

        // Table Card
        Card(
          elevation: 0,
          color: brand.cardSolid,
          shape: RoundedRectangleBorder(
            side: BorderSide(color: brand.border),
            borderRadius: BorderRadius.circular(brand.cardRadius),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Attendance Log Entries: ${logbookRows.length}',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: brand.textPrimary,
                        ),
                      ),
                    ),
                    Text(
                      'Period: $_reportMonth/$_reportYear',
                      style: TextStyle(fontSize: 12, color: brand.muted),
                    ),
                  ],
                ),
                const Divider(height: 20),
                if (logbookRows.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 36),
                    child: Center(
                      child: Column(
                        children: [
                          Icon(Icons.event_busy, size: 40, color: brand.muted),
                          const SizedBox(height: 10),
                          Text(
                            'No attendance visits recorded for $_reportMonth/$_reportYear.',
                            style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: brand.textPrimary),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Click "Record family planning visit" to log a client encounter.',
                            style: TextStyle(fontSize: 12, color: brand.muted),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      headingRowColor:
                          WidgetStateProperty.all(brand.background),
                      columns: const [
                        DataColumn(label: Text('Date')),
                        DataColumn(label: Text('Client Reg No')),
                        DataColumn(label: Text('NHIS Number')),
                        DataColumn(label: Text('Client Name')),
                        DataColumn(label: Text('Age')),
                        DataColumn(label: Text('Male Involv.')),
                        DataColumn(label: Text('Status')),
                        DataColumn(label: Text('Commodities Dispensed')),
                        DataColumn(label: Text('Services Provided')),
                        DataColumn(label: Text('Review / Next Appt')),
                        DataColumn(label: Text('Remarks')),
                        DataColumn(label: Text('Provider')),
                      ],
                      rows: logbookRows.map((r) {
                        final comm = r.commodityQuantities.entries
                            .map((e) =>
                                '${FpCommodityRow.getLabel(e.key)}: ${e.value.toStringAsFixed(e.value.truncateToDouble() == e.value ? 0 : 1)}')
                            .join('; ');
                        return DataRow(
                          cells: [
                            DataCell(Text(r.date)),
                            DataCell(Text(r.clientRegNo,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600))),
                            DataCell(Text(
                                r.nhisNumber.isEmpty ? '—' : r.nhisNumber)),
                            DataCell(Text(r.clientName ?? '—',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w500))),
                            DataCell(Text('${r.age}')),
                            DataCell(Text(r.maleInvolvement ? 'Yes' : 'No')),
                            DataCell(Text(r.statusClassification)),
                            DataCell(Text(comm.isEmpty ? 'None' : comm)),
                            DataCell(Text(r.servicesProvided.join(', '))),
                            DataCell(Text(r.review.isEmpty ? '—' : r.review)),
                            DataCell(Text(r.remarks.isEmpty ? '—' : r.remarks)),
                            DataCell(Text(r.providerInitials)),
                          ],
                        );
                      }).toList(),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// 2. New Acceptor Services Tab — faithfully matches GHS FP Client Register (FP register.jpg)
  Widget _buildClientRegisterTab(HealthOSBrandExtension brand) {
    final allRegisterRows = FpReportingEngine.compileClientRegister(
      enrollments: _allEnrollments,
      contacts: _allContacts,
      reportYear: _reportYear,
    );

    final searchQuery = _searchCtrl.text.trim().toLowerCase();
    final registerRows = searchQuery.isEmpty
        ? allRegisterRows
        : allRegisterRows.where((r) {
            return r.clientName.toLowerCase().contains(searchQuery) ||
                r.fpRegistrationNumber.toLowerCase().contains(searchQuery) ||
                r.nhisNumber.toLowerCase().contains(searchQuery);
          }).toList();

    final adolescentCount = registerRows.where((r) => r.ageYears < 20).length;
    final highParityCount =
        registerRows.where((r) => (r.parity ?? 0) >= 4).length;
    final postpartumCount =
        registerRows.where((r) => r.postpartumFp == 'Y').length;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Title & Controls
        Card(
          elevation: 0,
          color: brand.cardSolid,
          shape: RoundedRectangleBorder(
            side: BorderSide(color: brand.border),
            borderRadius: BorderRadius.circular(brand.cardRadius),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.assignment_ind, color: brand.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'GHANA HEALTH SERVICE — FP CLIENT REGISTER',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: brand.textPrimary,
                            ),
                          ),
                          Text(
                            'Client master registry, new acceptor enrollment, method history & 12-month follow-up grid',
                            style: TextStyle(fontSize: 12, color: brand.muted),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 12,
                  runSpacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('Book Year: ',
                            style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: brand.textPrimary)),
                        DropdownButton<int>(
                          value: _reportYear,
                          items: [2024, 2025, 2026, 2027]
                              .map((y) =>
                                  DropdownMenuItem(value: y, child: Text('$y')))
                              .toList(),
                          onChanged: (y) {
                            if (y != null) {
                              setState(() {
                                _reportYear = y;
                                _compileReports();
                              });
                            }
                          },
                        ),
                      ],
                    ),
                    SizedBox(
                      width: 240,
                      child: TextField(
                        controller: _searchCtrl,
                        decoration: InputDecoration(
                          hintText: 'Search client or reg no...',
                          prefixIcon: const Icon(Icons.search, size: 20),
                          isDense: true,
                          border: OutlineInputBorder(
                            borderRadius:
                                BorderRadius.circular(brand.cardRadius),
                            borderSide: BorderSide(color: brand.border),
                          ),
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: brand.primary,
                        foregroundColor: Colors.white,
                      ),
                      icon: const Icon(Icons.person_add),
                      label: const Text('Register New Acceptor'),
                      onPressed: () {
                        setState(() {
                          _selectedPatient = null;
                          _patientEnrollment = null;
                          _showServiceEntry = true;
                          if (!widget.isServiceEncounterOnly) {
                            _tabController.animateTo(2);
                          }
                        });
                      },
                    ),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: brand.textPrimary,
                        side: BorderSide(color: brand.border),
                      ),
                      icon: const Icon(Icons.print_outlined),
                      label: const Text('View / Print GHS Register'),
                      onPressed: () {
                        Navigator.of(context).push(MaterialPageRoute(
                          builder: (_) => FpClientRegisterPrintView(
                            facilityName: widget.facilityMetadata.facilityName,
                            district: widget.facilityMetadata.district,
                            region: widget.facilityMetadata.region,
                            reportYear: _reportYear,
                            rows: registerRows,
                          ),
                        ));
                      },
                    ),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: brand.textPrimary,
                        side: BorderSide(color: brand.border),
                      ),
                      icon: const Icon(Icons.menu_book),
                      label: const Text('View Official GHS Key FP Definitions'),
                      onPressed: () => _showGhsDefinitionsDialog(context, brand),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 12),

        // Summary Statistics Cards
        Row(
          children: [
            Expanded(
              child: _statCard(
                brand,
                'Enrolled in Book',
                '${registerRows.length}',
                Icons.people_outline,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _statCard(
                brand,
                'Adolescents (<20y)',
                '$adolescentCount',
                Icons.warning_amber,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _statCard(
                brand,
                'High Parity (>=4)',
                '$highParityCount',
                Icons.family_restroom,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _statCard(
                brand,
                'Postpartum FP (0-12m)',
                '$postpartumCount',
                Icons.child_care,
              ),
            ),
          ],
        ),

        // Table Card
        Card(
          elevation: 0,
          color: brand.cardSolid,
          shape: RoundedRectangleBorder(
            side: BorderSide(color: brand.border),
            borderRadius: BorderRadius.circular(brand.cardRadius),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'FAMILY PLANNING CLIENT REGISTER ($_reportYear)',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: brand.textPrimary,
                        ),
                      ),
                    ),
                    Text(
                      'Total Clients: ${registerRows.length}',
                      style: TextStyle(fontSize: 12, color: brand.muted),
                    ),
                  ],
                ),
                const Divider(height: 20),
                if (registerRows.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 36),
                    child: Center(
                      child: Column(
                        children: [
                          Icon(Icons.assignment_late,
                              size: 40, color: brand.muted),
                          const SizedBox(height: 10),
                          Text(
                            'No clients found in FP Register for $_reportYear.',
                            style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: brand.textPrimary),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Click "Register New Acceptor" to enroll an initial client.',
                            style: TextStyle(fontSize: 12, color: brand.muted),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      headingRowColor:
                          WidgetStateProperty.all(brand.background),
                      columns: const [
                        DataColumn(label: Text('Action')),
                        DataColumn(label: Text('FP Reg No')),
                        DataColumn(label: Text('Reg. Date')),
                        DataColumn(label: Text('NHIS Card')),
                        DataColumn(label: Text('Client Name')),
                        DataColumn(label: Text('Address')),
                        DataColumn(label: Text('Phone No.')),
                        DataColumn(label: Text('New (Y/N)')),
                        DataColumn(label: Text('Last Method')),
                        DataColumn(label: Text('Current Method')),
                        DataColumn(label: Text('PP FP')),
                        DataColumn(label: Text('Educ.')),
                        DataColumn(label: Text('Marital')),
                        DataColumn(label: Text('Age')),
                        DataColumn(label: Text('Parity')),
                        DataColumn(label: Text('Jan')),
                        DataColumn(label: Text('Feb')),
                        DataColumn(label: Text('Mar')),
                        DataColumn(label: Text('Apr')),
                        DataColumn(label: Text('May')),
                        DataColumn(label: Text('Jun')),
                        DataColumn(label: Text('Jul')),
                        DataColumn(label: Text('Aug')),
                        DataColumn(label: Text('Sep')),
                        DataColumn(label: Text('Oct')),
                        DataColumn(label: Text('Nov')),
                        DataColumn(label: Text('Dec')),
                        DataColumn(label: Text('Date of Removal')),
                        DataColumn(label: Text('Source Info')),
                        DataColumn(label: Text('Remarks')),
                      ],
                      rows: registerRows.map((r) {
                        return DataRow(
                          cells: [
                            DataCell(
                              IconButton(
                                icon: const Icon(Icons.add_circle_outline,
                                    size: 18),
                                tooltip: 'Log attendance visit for client',
                                onPressed: () =>
                                    _onStartVisitForPatientId(r.patientId),
                              ),
                            ),
                            DataCell(Text(r.fpRegistrationNumber,
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold))),
                            DataCell(Text(r.firstRegisteredAt ?? '—')),
                            DataCell(Text(
                                r.nhisNumber.isEmpty ? '—' : r.nhisNumber)),
                            DataCell(Text(r.clientName,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600))),
                            DataCell(Text(r.address.isEmpty ? '—' : r.address)),
                            DataCell(Text(r.phone.isEmpty ? '—' : r.phone)),
                            DataCell(Text(r.newAcceptorYn)),
                            DataCell(Text(r.lastMethodUsed.isEmpty
                                ? 'None'
                                : r.lastMethodUsed)),
                            DataCell(Text(r.currentMethod)),
                            DataCell(Text(r.postpartumFp)),
                            DataCell(Text(r.education)),
                            DataCell(Text(r.maritalStatus)),
                            DataCell(Text(
                              '${r.ageYears}${r.ageYears < 20 ? ' (!)' : r.ageYears > 35 ? ' (*)' : ''}',
                            )),
                            DataCell(Text(
                              '${r.parity ?? '—'}${(r.parity ?? 0) >= 4 ? ' (!)' : ''}',
                            )),
                            ...List.generate(12, (idx) {
                              final marks =
                                  r.monthlyMarks.getByMonthIndex(idx + 1);
                              return DataCell(Text(
                                marks.isEmpty
                                    ? '—'
                                    : marks
                                        .map((m) => m.notation ?? '✓')
                                        .join(', '),
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: marks.isNotEmpty
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                ),
                              ));
                            }),
                            DataCell(Text(r.dateOfRemoval ?? '—')),
                            DataCell(Text(r.sourceOfFpInfo)),
                            DataCell(Text(r.remarks.isEmpty ? '—' : r.remarks)),
                          ],
                        );
                      }).toList(),
                    ),
                  ),
              ],
            ),
          ),
        ),

        if (registerRows.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(
            'REGISTERED FP CLIENTS (${registerRows.length})',
            style: TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 14,
              color: brand.textPrimary,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 8),
          ...registerRows.map((r) => _buildClientCard(r, brand)),
        ],
      ],
    );
  }

  /// 3. Monthly Reports Tab (Form B and Form B2)
  Widget _buildReportsTab(HealthOSBrandExtension brand) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          elevation: 0,
          color: brand.cardSolid,
          shape: RoundedRectangleBorder(
            side: BorderSide(color: brand.border),
            borderRadius: BorderRadius.circular(brand.cardRadius),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Wrap(
              spacing: 12,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('Period: ',
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: brand.textPrimary)),
                    DropdownButton<int>(
                      value: _reportMonth,
                      items: List.generate(
                        12,
                        (i) => DropdownMenuItem(
                          value: i + 1,
                          child: Text('Month ${i + 1}'),
                        ),
                      ),
                      onChanged: (m) {
                        if (m != null) {
                          setState(() {
                            _reportMonth = m;
                            _compileReports();
                          });
                        }
                      },
                    ),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('Year: ',
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: brand.textPrimary)),
                    DropdownButton<int>(
                      value: _reportYear,
                      items: [2024, 2025, 2026, 2027]
                          .map((y) =>
                              DropdownMenuItem(value: y, child: Text('$y')))
                          .toList(),
                      onChanged: (y) {
                        if (y != null) {
                          setState(() {
                            _reportYear = y;
                            _compileReports();
                          });
                        }
                      },
                    ),
                  ],
                ),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: brand.primary,
                    foregroundColor: Colors.white,
                  ),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Recompile Reports'),
                  onPressed: () => setState(() => _compileReports()),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 16),

        // Action Buttons for Printing
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  foregroundColor: brand.textPrimary,
                  backgroundColor: brand.cardSolid,
                  side: BorderSide(color: brand.border),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                icon: const Icon(Icons.print),
                label: const Text('View / Print Form B (2-Page A4)'),
                onPressed: () {
                  if (_compiledFormBPage1 == null ||
                      _compiledFormBPage2 == null) return;
                  Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => FpFormBPrintView(
                      facilityName: widget.facilityMetadata.facilityName,
                      district: widget.facilityMetadata.district,
                      region: widget.facilityMetadata.region,
                      month: _reportMonth,
                      year: _reportYear,
                      page1Rows: _compiledFormBPage1!,
                      page2Data: _compiledFormBPage2!,
                    ),
                  ));
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  foregroundColor: brand.textPrimary,
                  backgroundColor: brand.cardSolid,
                  side: BorderSide(color: brand.border),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                icon: const Icon(Icons.print_outlined),
                label: const Text('View / Print Form B2 (Portrait)'),
                onPressed: () {
                  if (_compiledFormB2 == null) return;
                  Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => FpFormB2PrintView(
                      facilityName: widget.facilityMetadata.facilityName,
                      district: widget.facilityMetadata.district,
                      region: widget.facilityMetadata.region,
                      month: _reportMonth,
                      year: _reportYear,
                      rows: _compiledFormB2!,
                    ),
                  ));
                },
              ),
            ),
          ],
        ),

        const SizedBox(height: 16),

        // 3 Sub-tab buttons
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: brand.background,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: brand.border),
          ),
          child: Row(
            children: [
              Expanded(
                child: _subTabButton(
                  title: '1. Form B Pg 1: Stock',
                  isSelected: _reportSubTab == 0,
                  onTap: () => setState(() => _reportSubTab = 0),
                  brand: brand,
                ),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: _subTabButton(
                  title: '2. Form B Pg 2: Age/Marital',
                  isSelected: _reportSubTab == 1,
                  onTap: () => setState(() => _reportSubTab = 1),
                  brand: brand,
                ),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: _subTabButton(
                  title: '3. Form B2: Statistics',
                  isSelected: _reportSubTab == 2,
                  onTap: () => setState(() => _reportSubTab = 2),
                  brand: brand,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        if (_reportSubTab == 0) ...[
          Card(
            elevation: 0,
            color: brand.cardSolid,
            shape: RoundedRectangleBorder(
              side: BorderSide(color: brand.border),
              borderRadius: BorderRadius.circular(brand.cardRadius),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Form B Page 1: Commodity Stock Ledger (Reconciled with Encounters & FEFO Stores)',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: brand.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (_compiledFormBPage1 != null) ...[
                    Text(
                      'Active Commodities with Issued Stock: ${_compiledFormBPage1!.where((r) => r.totalIssued > 0).length}',
                      style: TextStyle(color: brand.textPrimary),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Total Physical Doses/Units Issued: ${_compiledFormBPage1!.fold<double>(0, (acc, r) => acc + r.totalIssued)}',
                      style: TextStyle(color: brand.textPrimary),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Total Ending Stock Balance: ${_compiledFormBPage1!.fold<double>(0, (acc, r) => acc + r.endingBalance)}',
                      style: TextStyle(color: brand.textPrimary),
                    ),
                    const Divider(height: 20),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: DataTable(
                        columns: const [
                          DataColumn(label: Text('Commodity')),
                          DataColumn(label: Text('Beg. Balance')),
                          DataColumn(label: Text('Received')),
                          DataColumn(label: Text('Issued (Clients)')),
                          DataColumn(label: Text('Ending Balance')),
                        ],
                        rows: _compiledFormBPage1!.map((r) {
                          return DataRow(
                            cells: [
                              DataCell(Text(r.commodityLabel,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold))),
                              DataCell(Text('${r.beginningBalance}')),
                              DataCell(Text('${r.totalReceived}')),
                              DataCell(Text('${r.totalIssued}')),
                              DataCell(Text('${r.endingBalance}',
                                  style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: brand.primary))),
                            ],
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ] else if (_reportSubTab == 1) ...[
          Card(
            elevation: 0,
            color: brand.cardSolid,
            shape: RoundedRectangleBorder(
              side: BorderSide(color: brand.border),
              borderRadius: BorderRadius.circular(brand.cardRadius),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Form B Page 2: Types of Clients by Method and Age',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: brand.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (_compiledFormBPage2 != null) ...[
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: DataTable(
                        columns: const [
                          DataColumn(label: Text('Method')),
                          DataColumn(label: Text('10-14')),
                          DataColumn(label: Text('15-19')),
                          DataColumn(label: Text('20-24')),
                          DataColumn(label: Text('25-29')),
                          DataColumn(label: Text('30-34')),
                          DataColumn(label: Text('35+')),
                          DataColumn(label: Text('Total')),
                        ],
                        rows: _compiledFormBPage2!.methodRows.map((r) {
                          final a10 = r.newAcceptors.age10To14 +
                              r.continuingAcceptors.age10To14 +
                              r.visits.age10To14;
                          final a15 = r.newAcceptors.age15To19 +
                              r.continuingAcceptors.age15To19 +
                              r.visits.age15To19;
                          final a20 = r.newAcceptors.age20To24 +
                              r.continuingAcceptors.age20To24 +
                              r.visits.age20To24;
                          final a25 = r.newAcceptors.age25To29 +
                              r.continuingAcceptors.age25To29 +
                              r.visits.age25To29;
                          final a30 = r.newAcceptors.age30To34 +
                              r.continuingAcceptors.age30To34 +
                              r.visits.age30To34;
                          final a35 = r.newAcceptors.age35Plus +
                              r.continuingAcceptors.age35Plus +
                              r.visits.age35Plus;
                          final total = r.newAcceptors.total +
                              r.continuingAcceptors.total +
                              r.visits.total;
                          return DataRow(
                            cells: [
                              DataCell(Text(r.commodityLabel,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600))),
                              DataCell(Text('$a10')),
                              DataCell(Text('$a15')),
                              DataCell(Text('$a20')),
                              DataCell(Text('$a25')),
                              DataCell(Text('$a30')),
                              DataCell(Text('$a35')),
                              DataCell(Text('$total',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold))),
                            ],
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ] else ...[
          Card(
            elevation: 0,
            color: brand.cardSolid,
            shape: RoundedRectangleBorder(
              side: BorderSide(color: brand.border),
              borderRadius: BorderRadius.circular(brand.cardRadius),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Form B2: Monthly Family Planning Services Statistics',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: brand.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (_compiledFormB2 != null) ...[
                    Text(
                      'Total First Ever Method Acceptors: ${_compiledFormB2!.fold<int>(0, (acc, r) => acc + r.firstEver)}',
                      style: TextStyle(color: brand.textPrimary),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Total Continuing Method Acceptors: ${_compiledFormB2!.fold<int>(0, (acc, r) => acc + r.continuing)}',
                      style: TextStyle(color: brand.textPrimary),
                    ),
                    const Divider(height: 20),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: DataTable(
                        columns: const [
                          DataColumn(label: Text('Row / Method')),
                          DataColumn(label: Text('First Ever')),
                          DataColumn(label: Text('Continuing')),
                          DataColumn(label: Text('Total')),
                        ],
                        rows: _compiledFormB2!.map((r) {
                          return DataRow(
                            cells: [
                              DataCell(Text(r.label,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600))),
                              DataCell(Text('${r.firstEver}')),
                              DataCell(Text('${r.continuing}')),
                              DataCell(Text('${r.firstEver + r.continuing}',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold))),
                            ],
                          );
                        }).toList(),
                      ),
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

  /// 4. Service / Attendance Entry Form (Simplified High-Visibility Mobile Layout)
  Widget _buildServiceEntryTab(HealthOSBrandExtension brand) {
    final availableMethods =
        FpCommodityRow.availableForClientSex(_selectedPatient?.sex ?? '');
    final selectedMethod =
        availableMethods.contains(_selectedMethodId) ? _selectedMethodId : null;
    final activeBatch = _stockBatches
        .where((b) =>
            b.commodityRowId == _selectedMethodId && b.quantityRemaining > 0)
        .firstOrNull;
    final patientMatches = _patients.where((patient) {
      final query = _patientSearch.trim().toLowerCase();
      return query.isEmpty || patient.displayName.toLowerCase().contains(query);
    }).toList();
    if (_selectedPatient != null &&
        !patientMatches.contains(_selectedPatient)) {
      patientMatches.insert(0, _selectedPatient!);
    }

    final isCounselling = _statusCategory == 'COUNSELLING_ONLY';

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Navigation Header
        Row(
          children: [
            if (!widget.isServiceEncounterOnly || widget.onBack != null)
              IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () {
                  if (widget.isServiceEncounterOnly) {
                    widget.onBack?.call();
                  } else {
                    setState(() => _showServiceEntry = false);
                  }
                },
              ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Record Family Planning Visit',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                      color: brand.textPrimary,
                    ),
                  ),
                  Text(
                    'Updates Client Register, Daily Log Book, Form B & B2 automatically.',
                    style: TextStyle(fontSize: 12, color: brand.muted),
                  ),
                ],
              ),
            ),
          ],
        ),

        const SizedBox(height: 14),

        // Main Card
        Card(
          elevation: 0,
          color: brand.cardSolid,
          shape: RoundedRectangleBorder(
            side: BorderSide(color: brand.border),
            borderRadius: BorderRadius.circular(brand.cardRadius),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. Select Client
                Text(
                  '1. Select Registered FP Client',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: brand.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  decoration: InputDecoration(
                    labelText: 'Search client by name or folder number',
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(brand.cardRadius),
                      borderSide: BorderSide(color: brand.border),
                    ),
                  ),
                  onChanged: (value) => setState(() => _patientSearch = value),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<FpPatientSummary>(
                  isExpanded: true,
                  initialValue: _selectedPatient,
                  decoration: InputDecoration(
                    labelText: 'Client Patient Record',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(brand.cardRadius),
                      borderSide: BorderSide(color: brand.border),
                    ),
                  ),
                  items: patientMatches.map((p) {
                    return DropdownMenuItem(
                      value: p,
                      child: Text(
                        '${p.displayName} (${p.ageYears}y, ${p.nhisNumber ?? "No NHIS"})',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  }).toList(),
                  onChanged: (p) {
                    if (p != null) _onPatientSelected(p);
                  },
                ),

                const SizedBox(height: 16),

                // 2. Date of Encounter
                Text(
                  '2. Date of Encounter',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: brand.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                InkWell(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _encounterDate,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2030),
                    );
                    if (picked != null) {
                      setState(() {
                        _encounterDate = picked;
                      });
                    }
                  },
                  borderRadius: BorderRadius.circular(brand.cardRadius),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                    decoration: BoxDecoration(
                      color: brand.background,
                      borderRadius: BorderRadius.circular(brand.cardRadius),
                      border: Border.all(color: brand.border),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${_encounterDate.year}-${_encounterDate.month.toString().padLeft(2, '0')}-${_encounterDate.day.toString().padLeft(2, '0')}',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: brand.textPrimary,
                          ),
                        ),
                        Icon(Icons.calendar_month, color: brand.primary),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 20),
                const Divider(),
                const SizedBox(height: 8),

                // 3. Client Status (Tap One)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '3. Client Status (Tap One)',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: brand.textPrimary,
                      ),
                    ),
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      icon: const Icon(Icons.help_outline, size: 16),
                      label: const Text('GHS Rules',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                      onPressed: () => _showGhsDefinitionsDialog(context, brand),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _buildStatusCard(
                  title: '1. New Acceptor (1st Ever User)',
                  subtitle: 'First time in her lifetime accepting a modern method',
                  category: 'NEW_ACCEPTOR',
                  brand: brand,
                ),
                const SizedBox(height: 8),
                _buildStatusCard(
                  title: '2. Continuing Acceptor (1st Visit of Year)',
                  subtitle: 'Used FP before; visiting for the first time this year',
                  category: 'CONTINUING_ACCEPTOR',
                  brand: brand,
                ),
                const SizedBox(height: 8),
                _buildStatusCard(
                  title: '3. Family Planning Visit (Follow-up / Resupply)',
                  subtitle: 'Registered earlier this year; returning for dose/review',
                  category: 'FP_VISIT',
                  brand: brand,
                ),
                const SizedBox(height: 8),
                _buildStatusCard(
                  title: '4. Counselling Only (No Method Issued)',
                  subtitle: 'Educated on FP without taking any commodity',
                  category: 'COUNSELLING_ONLY',
                  brand: brand,
                ),

                if (!isCounselling) ...[
                  const SizedBox(height: 20),
                  const Divider(),
                  const SizedBox(height: 8),

                  // 4. Commodity Dispensing Mode
                  Text(
                    '4. Commodity Dispensing Mode',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: brand.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    isExpanded: true,
                    initialValue: _commodityMode,
                    decoration: InputDecoration(
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(brand.cardRadius),
                        borderSide: BorderSide(color: brand.border),
                      ),
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'WITH_COMMODITY',
                        child: Text('With Commodities (Issued Dose / Device Today)'),
                      ),
                      DropdownMenuItem(
                        value: 'WITHOUT_COMMODITY',
                        child: Text('Without Commodities (LARC Review / Anniversary)'),
                      ),
                    ],
                    onChanged: (v) {
                      if (v != null) {
                        setState(() {
                          _commodityMode = v;
                          if (v == 'WITHOUT_COMMODITY') _dispenseQuantity = 0;
                        });
                      }
                    },
                  ),

                  const SizedBox(height: 14),

                  // 5. Modern FP Method / Commodity
                  Text(
                    '5. Modern FP Method / Brand Name',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: brand.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    isExpanded: true,
                    initialValue: selectedMethod,
                    decoration: InputDecoration(
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(brand.cardRadius),
                        borderSide: BorderSide(color: brand.border),
                      ),
                    ),
                    items: availableMethods.map((id) {
                      return DropdownMenuItem(
                        value: id,
                        child: Text(FpCommodityRow.getLabel(id)),
                      );
                    }).toList(),
                    onChanged: (v) => setState(() => _selectedMethodId = v ?? ''),
                  ),

                  const SizedBox(height: 14),

                  // 6. Quantity Dispensed with Stepper
                  _buildStepperCard(
                    title: '6. Quantity Dispensed to Client',
                    subtitle: 'Auto-deducts from Form B Page 1 Stock (${FpCommodityRow.getUnit(_selectedMethodId)})',
                    value: _dispenseQuantity,
                    onChanged: (qty) => setState(() => _dispenseQuantity = qty),
                    brand: brand,
                  ),

                  const SizedBox(height: 12),

                  // Automated FEFO Batch Allocation Display Card
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: brand.background,
                      borderRadius: BorderRadius.circular(brand.cardRadius),
                      border: Border.all(color: brand.border),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.inventory_2, color: brand.primary),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Stores FEFO Batch Safeguard (Read-Only)',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                  color: brand.textPrimary,
                                ),
                              ),
                              Text(
                                activeBatch != null
                                    ? 'Earliest In-Date Batch: ${activeBatch.batchNumber} (Expires: ${activeBatch.expiryDate}) | Remaining: ${activeBatch.quantityRemaining}'
                                    : 'No in-date stock batch found in Stores. (Will allocate on next receipt)',
                                style:
                                    TextStyle(fontSize: 12, color: brand.muted),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 20),
                const Divider(),
                const SizedBox(height: 8),

                // 7. Procedures & Additional Log Checks
                Text(
                  '7. Procedures & Additional Log Checks',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: brand.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                _buildTapToggle(
                  title: 'Male Partner Involvement',
                  value: _maleInvolvement,
                  onChanged: (v) => setState(() => _maleInvolvement = v),
                  brand: brand,
                ),
                const SizedBox(height: 8),
                _buildTapToggle(
                  title: 'Client Review Visit',
                  value: _isReview,
                  onChanged: (v) => setState(() => _isReview = v),
                  brand: brand,
                ),
                const SizedBox(height: 8),
                _buildTapToggle(
                  title: 'Implant Removal Performed (Jadelle / Implanon)',
                  value: _implantRemoval,
                  onChanged: (v) => setState(() => _implantRemoval = v),
                  brand: brand,
                ),
                const SizedBox(height: 8),
                _buildTapToggle(
                  title: 'IUD Removal Performed',
                  value: _iudRemoval,
                  onChanged: (v) => setState(() => _iudRemoval = v),
                  brand: brand,
                ),

                const SizedBox(height: 20),
                const Divider(),
                const SizedBox(height: 8),

                // 8. Clinical Assessments & Vitals
                Text(
                  '8. Clinical Assessments & Vitals',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: brand.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _sysCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: 'Systolic BP (mmHg)',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(brand.cardRadius),
                            borderSide: BorderSide(color: brand.border),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _diaCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: 'Diastolic BP (mmHg)',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(brand.cardRadius),
                            borderSide: BorderSide(color: brand.border),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _weightCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: 'Weight (kg)',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(brand.cardRadius),
                            borderSide: BorderSide(color: brand.border),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                // 9. Remarks & Provider Initials
                Text(
                  '9. Remarks & Provider Initials',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: brand.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _remarksCtrl,
                  decoration: InputDecoration(
                    labelText: 'Remarks / Comments',
                    hintText: 'e.g. Good, tolerated well',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(brand.cardRadius),
                      borderSide: BorderSide(color: brand.border),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _providerInitialsCtrl,
                  textCapitalization: TextCapitalization.characters,
                  decoration: InputDecoration(
                    labelText: 'Provider Initials',
                    hintText: 'M.C / E.S / CHO',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(brand.cardRadius),
                      borderSide: BorderSide(color: brand.border),
                    ),
                  ),
                ),

                const SizedBox(height: 22),

                // 10. Save Button
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: brand.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.save, size: 22),
                    label: const Text(
                      'Save FP Service & Update All Registers',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    onPressed: _saveFpRecord,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  void _showGhsDefinitionsDialog(BuildContext context, HealthOSBrandExtension brand) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: brand.cardSolid,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'Official GHS Key FP Definitions',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: brand.textPrimary,
                ),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.close),
              onPressed: () => Navigator.of(ctx).pop(),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildDefCard(
                title: 'New Acceptor / First Ever User',
                desc:
                    'Any female who accepts any modern family planning method including condoms for the first time ever in her life. A woman is a new acceptor only once in her lifetime.',
                color: Colors.green,
                brand: brand,
              ),
              const SizedBox(height: 10),
              _buildDefCard(
                title: 'Continuing Acceptor',
                desc:
                    'Any client who has used family planning before and comes to the facility for the first time in the year for any modern family planning method regardless of whether there is a method switch or use of same method.',
                color: Colors.blue,
                brand: brand,
              ),
              const SizedBox(height: 10),
              _buildDefCard(
                title: 'Family Planning Visit',
                desc:
                    'A client who has received family planning method earlier in the year and within that same year has come to the facility for resupply/subsequent dose, method switch, or removal of IUD/Implant.',
                color: Colors.indigo,
                brand: brand,
              ),
            ],
          ),
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: brand.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Close Guide'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDefCard({
    required String title,
    required String desc,
    required MaterialColor color,
    required HealthOSBrandExtension brand,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 13,
              color: color.shade800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            desc,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: brand.textPrimary,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRiskCircle(String text, bool isRisk, HealthOSBrandExtension brand) {
    if (!isRisk) {
      return Text(
        text,
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          color: brand.textPrimary,
        ),
      );
    }
    return Container(
      width: 32,
      height: 32,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: const Color(0xFFFEF2F2),
        border: Border.all(color: const Color(0xFFDC2626), width: 2),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Color(0xFFDC2626),
          fontWeight: FontWeight.w900,
          fontSize: 13,
        ),
      ),
    );
  }

  Widget _buildClientCard(FpClientRegisterRow r, HealthOSBrandExtension brand) {
    final isNewAcceptor = r.newAcceptorYn == 'Y';
    final isAgeRisk = r.ageYears < 20 || r.ageYears > 35;
    final isParityRisk = (r.parity ?? 0) > 4;

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      color: brand.cardSolid,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: brand.border),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: brand.primary.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'Reg: ${r.fpRegistrationNumber}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: brand.primary,
                              ),
                            ),
                          ),
                          if (r.address.isNotEmpty)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: brand.background,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: brand.border),
                              ),
                              child: Text(
                                r.address,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: brand.textPrimary,
                                ),
                              ),
                            ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: isNewAcceptor
                                  ? Colors.green.withValues(alpha: 0.15)
                                  : Colors.blue.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              isNewAcceptor ? 'New Acceptor (Y)' : 'Continuing (N)',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: isNewAcceptor
                                    ? Colors.green.shade800
                                    : Colors.blue.shade800,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        r.clientName,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: brand.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Reg Date: ${r.firstRegisteredAt ?? '—'} • NHIS: ${r.nhisNumber.isEmpty ? 'None' : r.nhisNumber}',
                        style: TextStyle(fontSize: 12, color: brand.muted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: brand.background,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: brand.border),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Age (Circle <20 or >35):',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: brand.textPrimary,
                    ),
                  ),
                  _buildRiskCircle('${r.ageYears}', isAgeRisk, brand),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: brand.background,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: brand.border),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Parity (Circle >4):',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: brand.textPrimary,
                    ),
                  ),
                  _buildRiskCircle('${r.parity ?? 0}', isParityRisk, brand),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: brand.primary.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: brand.primary.withValues(alpha: 0.2)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Current FP Method:',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: brand.textPrimary,
                    ),
                  ),
                  Text(
                    r.currentMethod,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: brand.primary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: brand.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.vaccines, size: 20),
                label: const Text(
                  'Log FP Visit / Resupply →',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                ),
                onPressed: () => _onStartVisitForPatientId(r.patientId),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusCard({
    required String title,
    required String subtitle,
    required String category,
    required HealthOSBrandExtension brand,
  }) {
    final isSelected = _statusCategory == category;
    return InkWell(
      onTap: () => _applyStatusCategory(category),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? brand.primary.withValues(alpha: 0.12) : brand.background,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? brand.primary : brand.border,
            width: isSelected ? 2 : 1.5,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: isSelected ? brand.primary : brand.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(fontSize: 11, color: brand.muted),
                  ),
                ],
              ),
            ),
            Icon(
              isSelected ? Icons.check_circle : Icons.radio_button_unchecked,
              color: isSelected ? brand.primary : brand.muted,
              size: 22,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTapToggle({
    required String title,
    required bool value,
    required ValueChanged<bool> onChanged,
    required HealthOSBrandExtension brand,
  }) {
    return InkWell(
      onTap: () => onChanged(!value),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: double.infinity,
        constraints: const BoxConstraints(minHeight: 52),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: value ? brand.primary.withValues(alpha: 0.1) : brand.background,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: value ? brand.primary : brand.border,
            width: value ? 2 : 1.5,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: value ? brand.primary : brand.textPrimary,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: value ? brand.primary : brand.border.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                value ? '✅ YES' : '⬜ NO',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                  color: value ? Colors.white : brand.muted,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStepperCard({
    required String title,
    required String subtitle,
    required int value,
    required ValueChanged<int> onChanged,
    required HealthOSBrandExtension brand,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: brand.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: brand.border, width: 1.5),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: brand.textPrimary,
                  ),
                ),
                Text(
                  subtitle,
                  style: TextStyle(fontSize: 11, color: brand.muted),
                ),
              ],
            ),
          ),
          Row(
            children: [
              IconButton(
                style: IconButton.styleFrom(
                  backgroundColor: brand.border.withValues(alpha: 0.4),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: const Icon(Icons.remove, size: 20),
                onPressed: () {
                  if (value > 0) onChanged(value - 1);
                },
              ),
              SizedBox(
                width: 36,
                child: Text(
                  '$value',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 18,
                    color: brand.textPrimary,
                  ),
                ),
              ),
              IconButton(
                style: IconButton.styleFrom(
                  backgroundColor: brand.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: const Icon(Icons.add, size: 20),
                onPressed: () => onChanged(value + 1),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _subTabButton({
    required String title,
    required bool isSelected,
    required VoidCallback onTap,
    required HealthOSBrandExtension brand,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: isSelected ? brand.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          title,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: isSelected ? Colors.white : brand.textPrimary,
          ),
        ),
      ),
    );
  }

  Widget _statCard(
    HealthOSBrandExtension brand,
    String label,
    String value,
    IconData icon,
  ) {
    return Card(
      elevation: 0,
      color: brand.cardSolid,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: brand.border),
        borderRadius: BorderRadius.circular(brand.cardRadius),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 20, color: brand.primary),
            const SizedBox(height: 6),
            Text(
              value,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: brand.textPrimary,
              ),
            ),
            Text(
              label,
              style: TextStyle(fontSize: 11, color: brand.muted),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
