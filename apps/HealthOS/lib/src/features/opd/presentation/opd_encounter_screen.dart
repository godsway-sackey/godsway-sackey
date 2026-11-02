import 'package:flutter/material.dart';
import 'package:health_centre_app/gs_healthos_ui.dart';

import '../../../theme/gs_brand.dart';
import '../../../theme/gs_spacing.dart';
import '../../../core/data/health_centre_local_store.dart';
import '../../../core/domain/facility.dart';
import '../../patients/domain/patient.dart';
import '../domain/encounter.dart';
import '../domain/ghs_malaria_guidelines.dart';
import '../../finance/domain/finance.dart';
import '../../diagnostics/domain/diagnostics.dart';
import '../../../shared/widgets/responsive_scaffold.dart';
import '../../../shared/widgets/tap_chip_group.dart';
import '../../../shared/widgets/segmented_choice.dart';
import '../../../shared/widgets/guard_banner.dart';
import '../../../shared/widgets/patient_search_field.dart';
import '../../../shared/widgets/clinical_module_home.dart';
import '../../patients/presentation/patient_register_screen.dart';

class OpdEncounterScreen extends StatefulWidget {
  final ValueChanged<HealthCentreWorkspace> onNavigate;
  final Patient? initialPatient;
  final Encounter? initialEncounter;
  final VoidCallback onSaved;
  final VoidCallback onCancel;

  const OpdEncounterScreen({
    super.key,
    required this.onNavigate,
    this.initialPatient,
    this.initialEncounter,
    required this.onSaved,
    required this.onCancel,
  });

  @override
  State<OpdEncounterScreen> createState() => _OpdEncounterScreenState();
}

class _OpdEncounterScreenState extends State<OpdEncounterScreen> {
  final _formKey = GlobalKey<FormState>();

  List<Patient> _allPatients = [];
  Patient? _selectedPatient;

  // 1. Complaints & Symptoms
  List<String> _selectedComplaints = [];
  late final TextEditingController _complaintCtrl;

  // 2. Assessment & Diagnosis Controllers
  late final TextEditingController _assessmentCtrl;
  late final TextEditingController _provisionalDiagnosisCtrl;
  IcdCodeEntry? _provisionalIcd;
  late final TextEditingController _diagnosisCtrl;
  late final TextEditingController _icd10Ctrl;
  IcdCodeEntry? _principalIcd;
  DiagnosisEpisodeStatus _principalStatus = DiagnosisEpisodeStatus.newCase;
  List<AdditionalDiagnosisItem> _additionalDiagnoses = [];

  // Treatment & Claim
  late final TextEditingController _treatmentCtrl;
  late final TextEditingController _nhisCccCtrl;

  // Observations / Vitals
  double? _tempC;
  double? _pulseBpm;
  double? _bpSys;
  double? _bpDia;
  double? _weightKg;
  double? _heightCm;
  double? _respRate;
  double? _spo2;
  double? _bloodGlucose;

  // 3-Way Symptoms Screening
  ScreeningAnswer? _fever;
  ScreeningAnswer? _cough2Wks;
  ScreeningAnswer? _weightLoss;
  ScreeningAnswer? _dangerSigns;

  // Point of Care Tests
  String _malariaRdt = 'NOT_DONE';
  String _urineProtein = 'NOT_DONE';
  final String _urineGlucose = 'NIL';
  final String _uptResult = 'NOT_DONE';

  // Case & Outcome
  String? _caseClassification;
  String? _outcome;
  String? _referralDestination;
  String? _referralReason;
  String? _referralPriority;
  String? _transportRequired;

  // Prescribed Medicines (Level A & B1 Formulary)
  List<PrescribedMedicine> _prescribedMedicines = [];

  // Laboratory Investigations (Level B1 Diagnostic Lab)
  final List<LabTestDef> _orderedLabTests = [];

  // Co-Payment collection status
  bool _copayCollected = false;

  List<String> _validationErrors = [];
  bool _saving = false;

  // Validation auto-jump keys & red highlighting
  final GlobalKey _patientSectionKey = GlobalKey();
  final GlobalKey _complaintSectionKey = GlobalKey();
  final GlobalKey _assessmentSectionKey = GlobalKey();
  final GlobalKey _diagnosisSectionKey = GlobalKey();
  final GlobalKey _treatmentSectionKey = GlobalKey();
  String? _highlightedRequiredField;

  void _jumpToSection(GlobalKey key) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = key.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(
          ctx,
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeInOut,
          alignment: 0.1,
        );
      }
    });
  }

  Widget _requiredAlertBanner(String message) {
    return Container(
      margin: const EdgeInsets.only(bottom: GSSpacing.sm),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFFEE2E2),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: const Color(0xFFFCA5A5)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, size: 16, color: Color(0xFFB91C1C)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: Color(0xFF991B1B),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    final enc = widget.initialEncounter;
    if (enc != null) {
      _complaintCtrl = TextEditingController(text: enc.chiefComplaint);
      _selectedComplaints = HealthOsComplaintSearchPicker.standardComplaints
          .where(
              (c) => enc.chiefComplaint.toLowerCase().contains(c.toLowerCase()))
          .toList();

      _assessmentCtrl = TextEditingController(text: enc.assessment);
      _provisionalDiagnosisCtrl = TextEditingController(
        text: enc.provisionalDiagnosis ?? '',
      );
      _provisionalIcd =
          HealthOsIcdDictionary.findByCode(enc.provisionalDiagnosis);

      _diagnosisCtrl = TextEditingController(text: enc.diagnosis);
      _icd10Ctrl = TextEditingController(text: enc.icd10Code ?? '');
      _principalIcd = HealthOsIcdDictionary.findByCode(enc.icd10Code);
      _principalStatus =
          DiagnosisEpisodeStatus.fromCode(enc.principalDiagnosisStatus);

      _additionalDiagnoses = enc.additionalDiagnoses.map((a) {
        final icd = HealthOsIcdDictionary.findByCode(a.icd10Code);
        return AdditionalDiagnosisItem(
          diagnosis: a.diagnosis,
          icd10Code: a.icd10Code,
          icd11Code: icd?.icd11,
          status: DiagnosisEpisodeStatus.fromCode(a.status),
        );
      }).toList();

      _treatmentCtrl = TextEditingController(text: enc.treatment);
      _nhisCccCtrl = TextEditingController(text: enc.nhisCcc ?? '');

      _tempC = enc.observations.temperatureC;
      _pulseBpm = enc.observations.pulseBpm?.toDouble();
      _bpSys = enc.observations.systolic?.toDouble();
      _bpDia = enc.observations.diastolic?.toDouble();
      _weightKg = enc.observations.weightKg;
      _heightCm = enc.observations.heightCm;
      _respRate = enc.observations.respiratoryRate?.toDouble();
      _spo2 = enc.observations.spo2?.toDouble();
      _bloodGlucose = enc.observations.bloodGlucose;

      _fever = enc.symptomsScreening?.fever;
      _cough2Wks = enc.symptomsScreening?.coughTwoWeeks;
      _weightLoss = enc.symptomsScreening?.weightLoss;
      _dangerSigns = enc.symptomsScreening?.dangerSigns;

      _malariaRdt = enc.pointOfCare.malariaRdt;
      _urineProtein = enc.pointOfCare.urineProtein;

      _caseClassification = enc.caseClassification;
      _outcome = enc.outcome;
      _referralDestination = enc.referralDestination;
      _referralReason = enc.referralReason;
      _referralPriority = enc.referralPriority;

      _prescribedMedicines = List<PrescribedMedicine>.from(
        enc.prescribedMedicines,
      );
    } else {
      _complaintCtrl = TextEditingController();
      _selectedComplaints = [];

      _assessmentCtrl = TextEditingController();
      _provisionalDiagnosisCtrl = TextEditingController();
      _provisionalIcd = null;

      _diagnosisCtrl = TextEditingController();
      _icd10Ctrl = TextEditingController();
      _principalIcd = null;
      _principalStatus = DiagnosisEpisodeStatus.newCase;
      _additionalDiagnoses = [];

      _treatmentCtrl = TextEditingController();
      _nhisCccCtrl = TextEditingController();

      _tempC = null;
      _pulseBpm = null;
      _bpSys = null;
      _bpDia = null;
      _weightKg = null;
      _heightCm = null;
      _respRate = null;
      _spo2 = null;
      _bloodGlucose = null;

      _fever = null;
      _cough2Wks = null;
      _weightLoss = null;
      _dangerSigns = null;
      _prescribedMedicines = [];
    }

    _loadPatients();
  }

  Facility? _facility;
  List<Encounter> _allEncounters = [];

  Future<void> _loadPatients() async {
    final list = await HealthCentreLocalStore.instance.patients.getPatients();
    final fac = await HealthCentreLocalStore.instance.facility.getFacility();
    final encounters =
        await HealthCentreLocalStore.instance.encounters.getEncounters();
    if (mounted) {
      setState(() {
        _facility = fac;
        _allPatients = list;
        _allEncounters = encounters;
        if (widget.initialEncounter != null) {
          _selectedPatient = list
              .where((p) => p.id == widget.initialEncounter!.patientId)
              .firstOrNull;
        } else {
          _selectedPatient = widget.initialPatient;
        }
      });
    }
  }

  void _resetFormForNewPatient() {
    _complaintCtrl.clear();
    _selectedComplaints.clear();
    _assessmentCtrl.clear();
    _provisionalDiagnosisCtrl.clear();
    _provisionalIcd = null;
    _diagnosisCtrl.clear();
    _icd10Ctrl.clear();
    _principalIcd = null;
    _principalStatus = DiagnosisEpisodeStatus.newCase;
    _additionalDiagnoses.clear();
    _treatmentCtrl.clear();
    _nhisCccCtrl.clear();
    _tempC = null;
    _pulseBpm = null;
    _bpSys = null;
    _bpDia = null;
    _weightKg = null;
    _heightCm = null;
    _respRate = null;
    _spo2 = null;
    _bloodGlucose = null;
    _fever = null;
    _cough2Wks = null;
    _weightLoss = null;
    _dangerSigns = null;
    _malariaRdt = 'NOT_DONE';
    _urineProtein = 'NOT_DONE';
    _caseClassification = null;
    _outcome = null;
    _referralDestination = null;
    _referralReason = null;
    _referralPriority = null;
    _transportRequired = null;
    _prescribedMedicines.clear();
    _orderedLabTests.clear();
    _copayCollected = false;
    _validationErrors.clear();
  }

  Future<void> _openPatientRegister(BuildContext context) async {
    final newPatient = await showModalBottomSheet<Patient>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => PatientRegisterScreen(
        onNavigate: widget.onNavigate,
        onCancel: () => Navigator.of(ctx).pop(),
        onRegistered: (p) => Navigator.of(ctx).pop(p),
      ),
    );
    if (newPatient != null && mounted) {
      await _loadPatients();
      setState(() {
        _selectedPatient = newPatient;
        _resetFormForNewPatient();
      });
    }
  }

  void _openLabOrderingSheet() {
    final selectedCodes = _orderedLabTests.map((t) => t.code).toSet();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Container(
          padding: const EdgeInsets.all(GSSpacing.md),
          height: MediaQuery.of(context).size.height * 0.75,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Text(
                      'Order Laboratory Investigations',
                      style:
                          TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const Text(
                'Facility Laboratory (Level B1) • LOINC Coded • NHIS Covered',
                style: TextStyle(color: Colors.grey, fontSize: 12),
              ),
              const Divider(),
              Expanded(
                child: ListView(
                  children: hcLabTestCatalog.map((test) {
                    final isChecked = selectedCodes.contains(test.code);
                    return CheckboxListTile(
                      value: isChecked,
                      title: Text('${test.shortLabel} (${test.category})'),
                      subtitle: Text(
                        'Specimen: ${test.specimen} • NHIS Tariff: GHS ${test.nhisTariffGhs.toStringAsFixed(2)}',
                      ),
                      secondary: const Icon(Icons.biotech, color: Colors.teal),
                      onChanged: (val) {
                        setSheetState(() {
                          if (val == true) {
                            selectedCodes.add(test.code);
                          } else {
                            selectedCodes.remove(test.code);
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
              ),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    setState(() {
                      _orderedLabTests.clear();
                      _orderedLabTests.addAll(
                        hcLabTestCatalog
                            .where((t) => selectedCodes.contains(t.code)),
                      );
                    });
                    Navigator.pop(ctx);
                  },
                  child: Text('Confirm Order (${selectedCodes.length} tests)'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _saveEncounter({bool isDraft = false}) async {
    if (_selectedPatient == null) {
      setState(() {
        _validationErrors = [
          'Please select a patient before saving encounter.',
        ];
        _highlightedRequiredField = 'patient';
      });
      _jumpToSection(_patientSectionKey);
      return;
    }

    final diagLabel = _principalIcd?.label ?? _diagnosisCtrl.text.trim();
    final diagCode = _principalIcd?.icd10 ?? _icd10Ctrl.text.trim();
    final provDiag =
        _provisionalIcd?.label ?? _provisionalDiagnosisCtrl.text.trim();

    String complaintText = _complaintCtrl.text.trim();
    if (complaintText.isEmpty && _selectedComplaints.isNotEmpty) {
      complaintText = _selectedComplaints.join(', ');
    }

    if (!isDraft) {
      final errors = Encounter.validate(
        chiefComplaint: complaintText,
        assessment: _assessmentCtrl.text,
        diagnosis: diagLabel,
        treatment: _treatmentCtrl.text,
        outcome: _outcome ?? 'COMPLETED',
        referralDestination: _referralDestination,
        referralReason: _referralReason,
      );

      if (errors.isNotEmpty) {
        String? targetHighlight;
        GlobalKey? targetKey;
        if (complaintText.isEmpty) {
          targetHighlight = 'complaint';
          targetKey = _complaintSectionKey;
        } else if (_assessmentCtrl.text.trim().isEmpty) {
          targetHighlight = 'assessment';
          targetKey = _assessmentSectionKey;
        } else if (diagLabel.isEmpty) {
          targetHighlight = 'diagnosis';
          targetKey = _diagnosisSectionKey;
        } else if (_treatmentCtrl.text.trim().isEmpty) {
          targetHighlight = 'treatment';
          targetKey = _treatmentSectionKey;
        }

        setState(() {
          _validationErrors = errors;
          _highlightedRequiredField = targetHighlight;
        });

        if (targetKey != null) {
          _jumpToSection(targetKey);
        }
        return;
      }
    }

    setState(() {
      _saving = true;
      _validationErrors = [];
      _highlightedRequiredField = null;
    });

    final now = DateTime.now();
    final worker =
        await HealthCentreLocalStore.instance.workers.getActiveWorker();

    final encounterId =
        widget.initialEncounter?.id ?? 'enc-${now.millisecondsSinceEpoch}';
    final startedAt = widget.initialEncounter?.startedAt ??
        now.subtract(const Duration(minutes: 15));

    final encounter = Encounter(
      id: encounterId,
      patientId: _selectedPatient!.id,
      startedAt: startedAt,
      completedAt: now,
      workerId: worker?.id ?? 'w-hc-1',
      chiefComplaint: complaintText,
      observations: Observations(
        temperatureC: _tempC,
        pulseBpm: _pulseBpm?.toInt(),
        systolic: _bpSys?.toInt(),
        diastolic: _bpDia?.toInt(),
        weightKg: _weightKg,
        heightCm: _heightCm,
        respiratoryRate: _respRate?.toInt(),
        spo2: _spo2?.toInt(),
        bloodGlucose: _bloodGlucose,
      ),
      symptomsScreening: SymptomsScreening(
        fever: _fever,
        coughTwoWeeks: _cough2Wks,
        weightLoss: _weightLoss,
        dangerSigns: _dangerSigns,
      ),
      assessment: _assessmentCtrl.text.trim(),
      provisionalDiagnosis: provDiag.isEmpty ? null : provDiag,
      diagnosis: diagLabel,
      icd10Code: diagCode.isNotEmpty ? diagCode : null,
      principalDiagnosisStatus: _principalStatus.code,
      additionalDiagnoses: _additionalDiagnoses
          .map((item) => AdditionalDiagnosis(
                diagnosis: item.diagnosis,
                icd10Code: item.icd10Code,
                status: item.status.code,
              ))
          .toList(),
      caseClassification: _caseClassification ?? 'NEW',
      nhisCcc:
          _nhisCccCtrl.text.trim().isNotEmpty ? _nhisCccCtrl.text.trim() : null,
      pointOfCare: PointOfCareTests(
        malariaRdt: _malariaRdt,
        urineProtein: _urineProtein,
        urineGlucose: _urineGlucose,
        uptResult: _uptResult,
      ),
      treatment: _treatmentCtrl.text.trim(),
      prescribedMedicines: _prescribedMedicines,
      isDraft: isDraft,
      outcome: _outcome ?? 'COMPLETED',
      referralDestination: _outcome == 'REFERRED' ? _referralDestination : null,
      referralReason: _outcome == 'REFERRED' ? _referralReason : null,
      referralPriority: _outcome == 'REFERRED' ? _referralPriority : null,
      transportRequired: _outcome == 'REFERRED' ? _transportRequired : null,
    );

    await HealthCentreLocalStore.instance.encounters.saveEncounter(encounter);

    // Register co-payment cash collection in Finance Ledger if confirmed
    final totalCopay = _prescribedMedicines.fold(
      0.0,
      (sum, m) => sum + m.totalLineCopayment,
    );
    if (!isDraft && _copayCollected && totalCopay > 0) {
      final isChps = _facility?.isChps == true;
      final workerName = worker?.displayName ?? 'Community Health Officer';
      final workerRole = worker?.role ?? (isChps ? 'CHO' : 'Clinical Staff');
      final workerId = worker?.id ?? 'w-hc-1';
      final financeTx = FinanceTransaction(
        id: 'copay-$encounterId',
        date: now,
        type: FinanceType.income,
        category: FinanceCategory.igfUserFees,
        amountGhs: totalCopay,
        paymentMethod: PaymentMethod.cash,
        referenceNumber: encounter.nhisCcc ??
            'ENC-${encounter.id.substring(encounter.id.length > 8 ? encounter.id.length - 8 : 0)}',
        payerOrPayee:
            '${_selectedPatient!.fullName} (${_selectedPatient!.folderNumber})',
        description:
            'Prescription Co-Payment - ${_selectedPatient!.fullName} (${isChps ? "CHPS Table Collection" : "OPD Consultation"})',
        recordedBy: '$workerName ($workerRole)',
        recordedAt: now,
        workerId: workerId,
        collectedBy: '$workerName ($workerId)',
        patientId: _selectedPatient!.id,
        encounterId: encounterId,
      );
      await HealthCentreLocalStore.instance.finance
          .recordTransaction(financeTx);
    }

    // Auto generate or update NHIS Claim draft if insured and finalized
    final sponsor = _selectedPatient!.sponsorType.trim().toUpperCase();
    final isPatientInsured = sponsor == 'NHIS' ||
        sponsor == 'INSURED' ||
        (_selectedPatient!.nhisNumber != null &&
            _selectedPatient!.nhisNumber!.trim().isNotEmpty &&
            _selectedPatient!.nhisNumber != 'NONE');

    if (isPatientInsured && !isDraft) {
      await HealthCentreLocalStore.instance.nhisClaims.generateClaimDraft(
        encounter,
        _selectedPatient!,
      );
    }
    if (mounted) {
      setState(() {
        _saving = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isDraft
                ? 'OPD Consultation saved as draft.'
                : 'OPD Consultation saved & finalized successfully.',
          ),
          backgroundColor: const Color(0xFF16A34A),
        ),
      );
    }

    if (widget.initialPatient != null || widget.initialEncounter != null) {
      widget.onSaved();
    } else {
      await _loadPatients();
      if (mounted) {
        setState(() {
          _selectedPatient = null;
          _resetFormForNewPatient();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final brand = Theme.of(context).extension<GSBrandExtension>() ??
        GSBrandExtension.godsway;
    final isChps = _facility?.isChps == true;

    if (_selectedPatient == null &&
        widget.initialPatient == null &&
        widget.initialEncounter == null) {
      final now = DateTime.now();
      final todayEncounters = _allEncounters.where((e) {
        final d = e.startedAt;
        return d.year == now.year && d.month == now.month && d.day == now.day;
      }).toList();

      final nhisCount = _allEncounters
          .where((e) => e.nhisCcc != null && e.nhisCcc!.trim().isNotEmpty)
          .length;
      final referralsCount =
          _allEncounters.where((e) => e.outcome == 'REFERRED').length;

      final metrics = [
        ClinicalModuleMetric(
          label: 'Total Consultations',
          value: '${_allEncounters.length}',
          subtitle: '${todayEncounters.length} registered today',
          icon: Icons.assignment_outlined,
          color: Colors.blue.shade700,
        ),
        ClinicalModuleMetric(
          label: 'NHIS Insured',
          value: '$nhisCount',
          subtitle: 'Claims generated & linked',
          icon: Icons.verified_user_outlined,
          color: Colors.teal.shade700,
        ),
        ClinicalModuleMetric(
          label: 'Non-Insured / IGF',
          value: '${_allEncounters.length - nhisCount}',
          subtitle: 'Direct IGF user fees',
          icon: Icons.payments_outlined,
          color: Colors.orange.shade700,
        ),
        ClinicalModuleMetric(
          label: 'Referrals Out',
          value: '$referralsCount',
          subtitle: 'Higher-level clinical care',
          icon: Icons.share_location,
          color: Colors.purple.shade700,
        ),
      ];

      return ResponsiveScaffold(
        title: isChps ? 'CHPS Consultation' : 'General Outpatient (OPD)',
        activeWorkspace: HealthCentreWorkspace.opd,
        onWorkspaceSelected: widget.onNavigate,
        body: ClinicalModuleHome(
          moduleKey: 'opd',
          title: isChps ? 'CHPS Consultation' : 'General Outpatient & Triage',
          subtitle:
              '${_facility?.name ?? "Health Centre"} • Clinical Outpatient Department',
          moduleIcon: Icons.local_hospital,
          metrics: metrics,
          searchLabel: 'Search Patient for OPD Consultation',
          searchHint:
              'Search by patient name, folder number, phone, NHIS or Ghana Card...',
          onSelectPatient: (patient) {
            setState(() {
              _selectedPatient = patient;
              _resetFormForNewPatient();
            });
          },
          supportingActions: [
            FilledButton.icon(
              onPressed: () => _openPatientRegister(context),
              icon: const Icon(Icons.person_add),
              label: const Text('New Patient Registration'),
            ),
          ],
        ),
      );
    }

    return ResponsiveScaffold(
      title: isChps ? 'CHPS Consultation' : 'Health Centre Consultation',
      activeWorkspace: HealthCentreWorkspace.opd,
      onWorkspaceSelected: widget.onNavigate,
      showBack: true,
      onBack: () {
        if (widget.initialPatient != null || widget.initialEncounter != null) {
          widget.onCancel();
        } else {
          setState(() {
            _selectedPatient = null;
            _resetFormForNewPatient();
          });
        }
      },
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(GSSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.initialEncounter != null) ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: widget.initialEncounter!.isDraft
                        ? const Color(0xFFFEF3C7)
                        : const Color(0xFFECFDF5),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: widget.initialEncounter!.isDraft
                          ? const Color(0xFFF59E0B)
                          : const Color(0xFF10B981),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        widget.initialEncounter!.isDraft
                            ? Icons.edit_note
                            : Icons.check_circle_outline,
                        size: 20,
                        color: widget.initialEncounter!.isDraft
                            ? const Color(0xFFB45309)
                            : const Color(0xFF047857),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Reopened Consultation: ${widget.initialEncounter!.id} (${widget.initialEncounter!.isDraft ? "Draft" : "Completed"})',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                            color: widget.initialEncounter!.isDraft
                                ? const Color(0xFFB45309)
                                : const Color(0xFF047857),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: GSSpacing.md),
              ],
              if (_validationErrors.isNotEmpty) ...[
                GuardBanner(
                  title: 'Consultation Validation Required',
                  message: _validationErrors.join('\n'),
                  severity: GuardBannerSeverity.critical,
                ),
                const SizedBox(height: GSSpacing.md),
              ],

              // Section 1: Patient Selection & Classification
              _sectionHeader(context, '1. PATIENT SELECTION & CLASSIFICATION'),
              const SizedBox(height: GSSpacing.sm),
              Container(
                key: _patientSectionKey,
                padding: const EdgeInsets.all(GSSpacing.md),
                decoration: BoxDecoration(
                  color: brand.cardSolid,
                  borderRadius: BorderRadius.circular(brand.cardRadius),
                  border: Border.all(
                    color: _highlightedRequiredField == 'patient'
                        ? const Color(0xFFDC2626)
                        : brand.border,
                    width: _highlightedRequiredField == 'patient' ? 2 : 1,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_highlightedRequiredField == 'patient')
                      _requiredAlertBanner(
                        'Patient selection is required. Please select a registered patient before saving.',
                      ),
                    PatientSearchField(
                      patients: _allPatients,
                      selectedPatient: _selectedPatient,
                      onSelected: (patient) => setState(() {
                        _selectedPatient = patient;
                        if (_highlightedRequiredField == 'patient') {
                          _highlightedRequiredField = null;
                        }
                      }),
                    ),
                    if (_selectedPatient != null) ...[
                      const SizedBox(height: GSSpacing.sm),
                      Container(
                        padding: const EdgeInsets.all(GSSpacing.sm),
                        decoration: BoxDecoration(
                          color: brand.background,
                          borderRadius:
                              BorderRadius.circular(brand.buttonRadius),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.info_outline,
                              size: 16,
                              color: brand.primary,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Age: ${_selectedPatient!.formattedAge} | Sex: ${_selectedPatient!.sex} | '
                                'Sponsor: ${_selectedPatient!.sponsorType}'
                                '${_selectedPatient!.nhisNumber != null ? " • NHIS (HIN): ${_selectedPatient!.nhisNumber}" : ""}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: GSSpacing.md),
                    TapChipGroup<String>(
                      label: 'Case Classification',
                      items: const [
                        TapChipItem(
                          value: 'NEW',
                          label: 'New Attendance (First visit for episode)',
                        ),
                        TapChipItem(
                          value: 'RE_ATTENDANCE',
                          label: 'Re-Attendance / Follow-up',
                        ),
                      ],
                      selectedValue: _caseClassification,
                      onChanged: (val) {
                        if (val != null) {
                          setState(() => _caseClassification = val);
                        }
                      },
                    ),
                    if (_selectedPatient?.sponsorType == 'NHIS') ...[
                      const SizedBox(height: GSSpacing.md),
                      TextFormField(
                        controller: _nhisCccCtrl,
                        decoration: const InputDecoration(
                          labelText: 'NHIS Claim Check Code (CCC)',
                          hintText: 'e.g. CCC-2026-001',
                          prefixIcon: Icon(Icons.verified, size: 20),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: GSSpacing.md),

              // Section 2: Presenting Complaints & History (Screen 1)
              _sectionHeader(
                  context, '2. CHIEF COMPLAINT & PRESENTING HISTORY'),
              const SizedBox(height: GSSpacing.sm),
              Container(
                key: _complaintSectionKey,
                padding: const EdgeInsets.all(GSSpacing.md),
                decoration: BoxDecoration(
                  color: brand.cardSolid,
                  borderRadius: BorderRadius.circular(brand.cardRadius),
                  border: Border.all(
                    color: _highlightedRequiredField == 'complaint'
                        ? const Color(0xFFDC2626)
                        : brand.border,
                    width: _highlightedRequiredField == 'complaint' ? 2 : 1,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_highlightedRequiredField == 'complaint')
                      _requiredAlertBanner(
                        'Chief complaint is required. Please select primary complaint or enter details below.',
                      ),
                    HealthOsComplaintSearchPicker(
                      singleSelect: true,
                      selectedComplaints: _selectedComplaints,
                      onChanged: (list) {
                        setState(() {
                          _selectedComplaints = list;
                          if (_complaintCtrl.text.trim().isEmpty &&
                              list.isNotEmpty) {
                            _complaintCtrl.text = list.first;
                          }
                          if (_highlightedRequiredField == 'complaint') {
                            _highlightedRequiredField = null;
                          }
                        });
                      },
                    ),
                    const SizedBox(height: GSSpacing.md),
                    TextFormField(
                      controller: _complaintCtrl,
                      maxLines: 2,
                      onChanged: (val) {
                        if (_highlightedRequiredField == 'complaint' &&
                            val.trim().isNotEmpty) {
                          setState(() => _highlightedRequiredField = null);
                        }
                      },
                      decoration: const InputDecoration(
                        labelText: 'Chief Complaint Details & Duration *',
                        hintText:
                            'e.g. Fever x 3 days, headaches, generalized body aches',
                        prefixIcon: Icon(Icons.edit_note, size: 22),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: GSSpacing.md),

              // Section 3: Clinical Observations & Vital Signs (Screen 2)
              _sectionHeader(context, '3. CLINICAL OBSERVATIONS & VITAL SIGNS'),
              const SizedBox(height: GSSpacing.sm),
              Container(
                padding: const EdgeInsets.all(GSSpacing.md),
                decoration: BoxDecoration(
                  color: brand.cardSolid,
                  borderRadius: BorderRadius.circular(brand.cardRadius),
                  border: Border.all(color: brand.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    HealthOsVitalField(
                      label: 'Body Temperature',
                      unit: '°C',
                      value: _tempC,
                      normalMin: 36.0,
                      normalMax: 37.5,
                      icon: Icons.thermostat_outlined,
                      onChanged: (v) => setState(() => _tempC = v),
                    ),
                    HealthOsVitalField(
                      label: 'Pulse Rate',
                      unit: 'bpm',
                      value: _pulseBpm,
                      normalMin: 60,
                      normalMax: 100,
                      isIntegerOnly: true,
                      icon: Icons.favorite_border,
                      onChanged: (v) => setState(() => _pulseBpm = v),
                    ),
                    HealthOsVitalField(
                      label: 'Blood Pressure Systolic',
                      unit: 'mmHg',
                      value: _bpSys,
                      normalMin: 90,
                      normalMax: 139,
                      isIntegerOnly: true,
                      icon: Icons.speed,
                      onChanged: (v) => setState(() => _bpSys = v),
                    ),
                    HealthOsVitalField(
                      label: 'Blood Pressure Diastolic',
                      unit: 'mmHg',
                      value: _bpDia,
                      normalMin: 60,
                      normalMax: 89,
                      isIntegerOnly: true,
                      icon: Icons.speed,
                      onChanged: (v) => setState(() => _bpDia = v),
                    ),
                    HealthOsVitalField(
                      label: 'Respiratory Rate',
                      unit: '/min',
                      value: _respRate,
                      normalMin: 12,
                      normalMax: 20,
                      isIntegerOnly: true,
                      icon: Icons.air,
                      onChanged: (v) => setState(() => _respRate = v),
                    ),
                    HealthOsVitalField(
                      label: 'Oxygen Saturation (SpO2)',
                      unit: '%',
                      value: _spo2,
                      normalMin: 94,
                      normalMax: 100,
                      isIntegerOnly: true,
                      icon: Icons.bloodtype_outlined,
                      onChanged: (v) => setState(() => _spo2 = v),
                    ),
                    HealthOsVitalField(
                      label: 'Patient Weight',
                      unit: 'kg',
                      value: _weightKg,
                      icon: Icons.scale_outlined,
                      onChanged: (v) => setState(() => _weightKg = v),
                    ),
                    HealthOsVitalField(
                      label: 'Height',
                      unit: 'cm',
                      value: _heightCm,
                      isIntegerOnly: true,
                      icon: Icons.height,
                      onChanged: (v) => setState(() => _heightCm = v),
                    ),
                    HealthOsBmiCard(
                      weightKg: _weightKg,
                      heightCm: _heightCm,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: GSSpacing.md),

              // Section 4: Symptoms Screening (3-Way: Yes / No / Unknown)
              _sectionHeader(context, '4. DANGER SIGNS & SYMPTOMS SCREENING'),
              const SizedBox(height: GSSpacing.sm),
              Container(
                padding: const EdgeInsets.all(GSSpacing.md),
                decoration: BoxDecoration(
                  color: brand.cardSolid,
                  borderRadius: BorderRadius.circular(brand.cardRadius),
                  border: Border.all(color: brand.border),
                ),
                child: Column(
                  children: [
                    ThreeWayChoiceControl(
                      label: 'Fever reported or observed?',
                      value: _fever,
                      onChanged: (v) => setState(() => _fever = v),
                    ),
                    const SizedBox(height: GSSpacing.sm),
                    ThreeWayChoiceControl(
                      label: 'Cough lasting 2 weeks or more?',
                      value: _cough2Wks,
                      onChanged: (v) => setState(() => _cough2Wks = v),
                    ),
                    const SizedBox(height: GSSpacing.sm),
                    ThreeWayChoiceControl(
                      label: 'Unexplained weight loss / night sweats?',
                      value: _weightLoss,
                      onChanged: (v) => setState(() => _weightLoss = v),
                    ),
                    const SizedBox(height: GSSpacing.sm),
                    ThreeWayChoiceControl(
                      label:
                          'Any Danger Signs (convulsions, lethargy, stridor, shock)?',
                      value: _dangerSigns,
                      onChanged: (v) => setState(() => _dangerSigns = v),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: GSSpacing.md),

              // Section 5: Clinical Assessment & Provisional Diagnosis (Screen 3 - Step 1)
              _sectionHeader(
                  context, '5. CLINICAL ASSESSMENT & PROVISIONAL DIAGNOSIS'),
              const SizedBox(height: GSSpacing.sm),
              Container(
                key: _assessmentSectionKey,
                padding: const EdgeInsets.all(GSSpacing.md),
                decoration: BoxDecoration(
                  color: brand.cardSolid,
                  borderRadius: BorderRadius.circular(brand.cardRadius),
                  border: Border.all(
                    color: _highlightedRequiredField == 'assessment'
                        ? const Color(0xFFDC2626)
                        : brand.border,
                    width: _highlightedRequiredField == 'assessment' ? 2 : 1,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_highlightedRequiredField == 'assessment')
                      _requiredAlertBanner(
                        'Clinical assessment is required. Please document exam and physical findings.',
                      ),
                    TextFormField(
                      controller: _assessmentCtrl,
                      maxLines: 2,
                      onChanged: (val) {
                        if (_highlightedRequiredField == 'assessment' &&
                            val.trim().isNotEmpty) {
                          setState(() => _highlightedRequiredField = null);
                        }
                      },
                      decoration: const InputDecoration(
                        labelText: 'Clinical Assessment & Physical Exam *',
                        prefixIcon: Icon(Icons.analytics_outlined, size: 20),
                      ),
                    ),
                    const SizedBox(height: GSSpacing.md),
                    HealthOsIcdSearchPicker(
                      selected: _provisionalIcd,
                      onSelected: (entry) {
                        setState(() {
                          _provisionalIcd = entry;
                          _provisionalDiagnosisCtrl.text = entry.label;
                        });
                      },
                      customValue: _provisionalDiagnosisCtrl.text,
                      onCustomSelected: (val) {
                        setState(() {
                          _provisionalIcd = null;
                          _provisionalDiagnosisCtrl.text = val;
                        });
                      },
                      label: 'Provisional Diagnosis (Working Impression)',
                      helperText:
                          'Working diagnosis before tests/clinical conclusion; appears in Consulting Room Register.',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: GSSpacing.md),

              // Section 6: Point of Care Diagnostic Tests (Screen 3 - Step 2)
              _sectionHeader(context, '6. POINT-OF-CARE DIAGNOSTIC TESTS'),
              const SizedBox(height: GSSpacing.sm),
              Container(
                padding: const EdgeInsets.all(GSSpacing.md),
                decoration: BoxDecoration(
                  color: brand.cardSolid,
                  borderRadius: BorderRadius.circular(brand.cardRadius),
                  border: Border.all(color: brand.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TapChipGroup<String>(
                      label: 'Malaria RDT Result',
                      items: const [
                        TapChipItem(
                          value: 'POSITIVE',
                          label: 'Positive',
                          icon: Icons.coronavirus,
                        ),
                        TapChipItem(value: 'NEGATIVE', label: 'Negative'),
                        TapChipItem(value: 'NOT_DONE', label: 'Not Done'),
                        TapChipItem(
                            value: 'INVALID', label: 'Invalid / Repeat'),
                      ],
                      selectedValue: _malariaRdt,
                      onChanged: (val) {
                        if (val != null) setState(() => _malariaRdt = val);
                      },
                    ),
                    const SizedBox(height: GSSpacing.md),
                    TapChipGroup<String>(
                      label: 'Urine Dipstick Protein',
                      items: const [
                        TapChipItem(value: 'NIL', label: 'Nil / Normal'),
                        TapChipItem(value: 'TRACE', label: 'Trace'),
                        TapChipItem(value: '1+', label: '1+'),
                        TapChipItem(value: '2+', label: '2+'),
                        TapChipItem(value: '3+', label: '3+'),
                        TapChipItem(value: 'NOT_DONE', label: 'Not Done'),
                      ],
                      selectedValue: _urineProtein,
                      onChanged: (val) {
                        if (val != null) setState(() => _urineProtein = val);
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: GSSpacing.md),

              // Section 6B: Laboratory Investigations (Level B1 Health Centre Lab vs CHPS Referral)
              _sectionHeader(
                context,
                isChps
                    ? '6B. LABORATORY INVESTIGATIONS (REFERRAL TO HEALTH CENTRE)'
                    : '6B. LABORATORY INVESTIGATIONS (LEVEL B1 LAB)',
              ),
              const SizedBox(height: GSSpacing.sm),
              Container(
                padding: const EdgeInsets.all(GSSpacing.md),
                decoration: BoxDecoration(
                  color: brand.cardSolid,
                  borderRadius: BorderRadius.circular(brand.cardRadius),
                  border: Border.all(color: brand.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (isChps)
                      Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF3C7),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: const Color(0xFFFCD34D)),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.info_outline,
                                size: 16, color: Color(0xFF92400E)),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'CHPS frontline: Routine Point-of-Care tests (RDTs) are recorded in Section 6. Facility lab tests ordered here are referred to the supervising Health Centre and billed by the testing facility.',
                                style: TextStyle(
                                    fontSize: 11,
                                    color: Color(0xFF92400E),
                                    height: 1.3),
                              ),
                            ),
                          ],
                        ),
                      ),
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        const Text(
                          'Ordered Lab Tests',
                          style: TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                        FilledButton.tonalIcon(
                          icon: const Icon(Icons.add, size: 16),
                          label: const Text('Add Lab Investigation',
                              style: TextStyle(fontSize: 12)),
                          onPressed: _openLabOrderingSheet,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (_orderedLabTests.isEmpty)
                      Text(
                        'No laboratory tests ordered yet. Tap above to order FBC, Blood Film, FBS, Urinalysis, Widal, etc.',
                        style: TextStyle(color: brand.muted, fontSize: 12),
                      )
                    else
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: _orderedLabTests.map((t) {
                          return Chip(
                            avatar: const Icon(Icons.science,
                                size: 16, color: Colors.teal),
                            label: Text(
                                '${t.shortLabel} (GHS ${t.nhisTariffGhs.toStringAsFixed(0)})'),
                            onDeleted: () {
                              setState(() => _orderedLabTests.remove(t));
                            },
                          );
                        }).toList(),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: GSSpacing.md),

              // Section 7: Definitive Diagnosis & ICD-10/11 Coding (Screen 3 - Step 3)
              _sectionHeader(
                  context, '7. DEFINITIVE ICD-10/11 DIAGNOSES & MORBIDITY'),
              const SizedBox(height: GSSpacing.sm),
              Container(
                key: _diagnosisSectionKey,
                padding: const EdgeInsets.all(GSSpacing.md),
                decoration: BoxDecoration(
                  color: brand.cardSolid,
                  borderRadius: BorderRadius.circular(brand.cardRadius),
                  border: Border.all(
                    color: _highlightedRequiredField == 'diagnosis'
                        ? const Color(0xFFDC2626)
                        : brand.border,
                    width: _highlightedRequiredField == 'diagnosis' ? 2 : 1,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_highlightedRequiredField == 'diagnosis')
                      _requiredAlertBanner(
                        'Principal diagnosis is required. Please select an ICD condition or custom diagnosis.',
                      ),
                    HealthOsDefinitiveDiagnosisSection(
                      principalDiagnosis: _principalIcd,
                      onPrincipalDiagnosisSelected: (entry) {
                        setState(() {
                          _principalIcd = entry;
                          _diagnosisCtrl.text = entry.label;
                          _icd10Ctrl.text = entry.icd10;
                          if (_highlightedRequiredField == 'diagnosis') {
                            _highlightedRequiredField = null;
                          }
                        });
                      },
                      principalCustom: _diagnosisCtrl.text,
                      onPrincipalCustomSelected: (val) {
                        setState(() {
                          _principalIcd = null;
                          _diagnosisCtrl.text = val;
                          if (_highlightedRequiredField == 'diagnosis') {
                            _highlightedRequiredField = null;
                          }
                        });
                      },
                      principalStatus: _principalStatus,
                      onPrincipalStatusChanged: (status) =>
                          setState(() => _principalStatus = status),
                      additionalDiagnoses: _additionalDiagnoses,
                      onAdditionalDiagnosesChanged: (list) =>
                          setState(() => _additionalDiagnoses = list),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: GSSpacing.md),

              // Section 8: Treatment & Prescriptions (Screen 4)
              _sectionHeader(
                  context, '8. TREATMENT PLAN & PRESCRIBED MEDICINES'),
              const SizedBox(height: GSSpacing.sm),
              Container(
                key: _treatmentSectionKey,
                padding: const EdgeInsets.all(GSSpacing.md),
                decoration: BoxDecoration(
                  color: brand.cardSolid,
                  borderRadius: BorderRadius.circular(brand.cardRadius),
                  border: Border.all(
                    color: _highlightedRequiredField == 'treatment'
                        ? const Color(0xFFDC2626)
                        : brand.border,
                    width: _highlightedRequiredField == 'treatment' ? 2 : 1,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_highlightedRequiredField == 'treatment')
                      _requiredAlertBanner(
                        'Treatment or care plan is required. Please document treatment instructions.',
                      ),
                    TextFormField(
                      controller: _treatmentCtrl,
                      maxLines: 2,
                      onChanged: (val) {
                        if (_highlightedRequiredField == 'treatment' &&
                            val.trim().isNotEmpty) {
                          setState(() => _highlightedRequiredField = null);
                        }
                      },
                      decoration: const InputDecoration(
                        labelText:
                            'Treatment Plan & Nursing Care Instructions *',
                        prefixIcon: Icon(Icons.notes, size: 20),
                      ),
                    ),
                    const SizedBox(height: GSSpacing.md),
                    const Divider(),
                    const SizedBox(height: GSSpacing.sm),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'Prescribed Medicines & Dispensing Log',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Dispensed items are automatically included in the NHIS Claim Draft with co-payments tracked.',
                          style: TextStyle(fontSize: 11, color: brand.muted),
                        ),
                      ],
                    ),
                    const SizedBox(height: GSSpacing.sm),

                    // Dynamic GHS National Malaria Standard Regimen Card
                    Builder(builder: (context) {
                      final patient = _selectedPatient ?? widget.initialPatient;
                      final patientAge = patient?.age ?? 25;
                      final diagText =
                          '${_provisionalDiagnosisCtrl.text} ${_diagnosisCtrl.text}';
                      final isMalaria =
                          diagText.toLowerCase().contains('malaria');
                      final isFemale = patient?.isFemale ?? false;
                      final isPregnant = isFemale &&
                          patientAge >= 14 &&
                          diagText.toLowerCase().contains('preg');
                      final isSevere =
                          diagText.toLowerCase().contains('severe') ||
                              diagText.toLowerCase().contains('complicated');

                      final malariaGuideline =
                          GhsMalariaGuideline.getRecommendedGuideline(
                        ageYears: patientAge,
                        isPregnant: isPregnant,
                        isSevere: isSevere,
                      );

                      return Container(
                        margin: const EdgeInsets.only(bottom: GSSpacing.md),
                        padding: const EdgeInsets.all(GSSpacing.md),
                        decoration: BoxDecoration(
                          color: isMalaria
                              ? const Color(0xFFFEF3C7)
                              : brand.background,
                          borderRadius: BorderRadius.circular(brand.cardRadius),
                          border: Border.all(
                            color: isMalaria
                                ? const Color(0xFFF59E0B)
                                : brand.border,
                            width: isMalaria ? 1.5 : 1.0,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.health_and_safety,
                                  color: isMalaria
                                      ? const Color(0xFFB45309)
                                      : brand.primary,
                                  size: 22,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'GHS Standard Malaria Protocol (Patient Age: $patientAge yrs)',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                      color: isMalaria
                                          ? const Color(0xFF92400E)
                                          : brand.text,
                                    ),
                                  ),
                                ),
                                if (isMalaria)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF59E0B),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: const Text(
                                      'DIAGNOSIS MATCH',
                                      style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Recommended: ${malariaGuideline.formulationName}',
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 13),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '• Target Band: ${malariaGuideline.ageBand} (${malariaGuideline.weightBand})\n'
                              '• Dosage: ${malariaGuideline.dosageInstructions}\n'
                              '• NHIS Approved Tariff: GH₵ ${malariaGuideline.nhisTariff.toStringAsFixed(2)} | Facility Price: GH₵ ${malariaGuideline.unitPrice.toStringAsFixed(2)} | Co-Payment: GH₵ ${malariaGuideline.copayment.toStringAsFixed(2)}',
                              style: const TextStyle(fontSize: 11, height: 1.4),
                            ),
                            const SizedBox(height: 10),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: FilledButton.icon(
                                key: const Key('btn_add_ghs_malaria_regimen'),
                                style: FilledButton.styleFrom(
                                  backgroundColor: isMalaria
                                      ? const Color(0xFFD97706)
                                      : brand.primary,
                                ),
                                onPressed: () {
                                  final alreadyAdded = _prescribedMedicines.any(
                                    (p) =>
                                        p.medicineName ==
                                            malariaGuideline.formulationName ||
                                        p.itemCode == malariaGuideline.itemCode,
                                  );
                                  if (alreadyAdded) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                            'Standard malaria regimen is already in the prescription list.'),
                                      ),
                                    );
                                  } else {
                                    setState(() {
                                      _prescribedMedicines.add(malariaGuideline
                                          .toPrescribedMedicine());
                                    });
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                            'Added ${malariaGuideline.title} to prescriptions.'),
                                        backgroundColor: Colors.green,
                                      ),
                                    );
                                  }
                                },
                                icon: const Icon(Icons.add_task, size: 18),
                                label: Text(
                                    'Apply Recommended Regimen (${malariaGuideline.title})'),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),

                    HealthOsMedicineSearchPicker(
                      label: isChps
                          ? 'Add Prescribed Medicines (CHPS Level A Formulary)'
                          : 'Add Prescribed Medicines (Formulary Search)',
                      level: isChps ? 'A' : 'all',
                      onMedicinesSelected: (selectedList) {
                        setState(() {
                          for (final med in selectedList) {
                            if (!_prescribedMedicines
                                .any((p) => p.medicineName == med.name)) {
                              _prescribedMedicines.add(
                                PrescribedMedicine(
                                  medicineName: med.name,
                                  itemCode: med.code,
                                  dosage: med.defaultDosage,
                                  durationDays: med.defaultDurationDays,
                                  quantity: med.defaultQuantity,
                                  isDispensed: false,
                                  unitPrice: 20.0,
                                  nhisTariff: 20.0,
                                  copaymentAmount: 0.0,
                                ),
                              );
                            }
                          }
                        });
                      },
                    ),
                    const SizedBox(height: GSSpacing.sm),
                    if (_prescribedMedicines.isEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(GSSpacing.md),
                        decoration: BoxDecoration(
                          color: brand.background,
                          borderRadius: BorderRadius.circular(brand.cardRadius),
                        ),
                        child: Center(
                          child: Text(
                            'No medicines prescribed. Tap above to search or apply the GHS standard protocol.',
                            style: TextStyle(fontSize: 12, color: brand.muted),
                          ),
                        ),
                      )
                    else
                      Column(
                        children: _prescribedMedicines.asMap().entries.map((
                          entry,
                        ) {
                          final idx = entry.key;
                          final med = entry.value;
                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: brand.background,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: med.isDispensed
                                    ? const Color(0xFF10B981)
                                    : brand.border,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  children: [
                                    CircleAvatar(
                                      radius: 14,
                                      backgroundColor: med.isDispensed
                                          ? const Color(0xFFD1FAE5)
                                          : const Color(0xFFF3F4F6),
                                      child: Text(
                                        '${idx + 1}',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                          color: med.isDispensed
                                              ? const Color(0xFF065F46)
                                              : Colors.grey,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        med.medicineName,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14,
                                        ),
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(
                                        Icons.delete_outline,
                                        size: 20,
                                        color: Colors.redAccent,
                                      ),
                                      onPressed: () {
                                        setState(() {
                                          _prescribedMedicines.removeAt(idx);
                                        });
                                      },
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                TextFormField(
                                  initialValue: med.dosage,
                                  decoration: const InputDecoration(
                                    labelText: 'Dosage Instructions *',
                                    isDense: true,
                                  ),
                                  onChanged: (val) {
                                    _prescribedMedicines[idx] =
                                        med.copyWith(dosage: val.trim());
                                  },
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    Expanded(
                                      child: TextFormField(
                                        initialValue:
                                            med.durationDays.toString(),
                                        keyboardType: TextInputType.number,
                                        decoration: const InputDecoration(
                                          labelText: 'Duration (days)',
                                          isDense: true,
                                        ),
                                        onChanged: (val) {
                                          final d = int.tryParse(val.trim());
                                          if (d != null && d > 0) {
                                            _prescribedMedicines[idx] =
                                                med.copyWith(durationDays: d);
                                          }
                                        },
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: TextFormField(
                                        initialValue: med.quantity.toString(),
                                        keyboardType: TextInputType.number,
                                        decoration: const InputDecoration(
                                          labelText: 'Quantity (units)',
                                          isDense: true,
                                        ),
                                        onChanged: (val) {
                                          final q = int.tryParse(val.trim());
                                          if (q != null && q > 0) {
                                            _prescribedMedicines[idx] =
                                                med.copyWith(quantity: q);
                                          }
                                        },
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),

                                // Pricing and Co-payment inputs
                                Row(
                                  children: [
                                    Expanded(
                                      child: TextFormField(
                                        initialValue: (med.unitPrice ??
                                                (med.nhisTariff ?? 20.0))
                                            .toStringAsFixed(2),
                                        keyboardType: const TextInputType
                                            .numberWithOptions(decimal: true),
                                        decoration: const InputDecoration(
                                          labelText: 'Item Price (GH₵)',
                                          isDense: true,
                                        ),
                                        onChanged: (val) {
                                          final p = double.tryParse(val.trim());
                                          if (p != null) {
                                            final t = med.nhisTariff ?? p;
                                            final c = p > t ? p - t : 0.0;
                                            setState(() {
                                              _prescribedMedicines[idx] =
                                                  med.copyWith(
                                                      unitPrice: p,
                                                      copaymentAmount: c);
                                            });
                                          }
                                        },
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: TextFormField(
                                        initialValue: (med.nhisTariff ?? 20.0)
                                            .toStringAsFixed(2),
                                        keyboardType: const TextInputType
                                            .numberWithOptions(decimal: true),
                                        decoration: const InputDecoration(
                                          labelText: 'NHIS Tariff (GH₵)',
                                          isDense: true,
                                        ),
                                        onChanged: (val) {
                                          final t = double.tryParse(val.trim());
                                          if (t != null) {
                                            final p = med.unitPrice ?? t;
                                            final c = p > t ? p - t : 0.0;
                                            setState(() {
                                              _prescribedMedicines[idx] =
                                                  med.copyWith(
                                                      nhisTariff: t,
                                                      copaymentAmount: c);
                                            });
                                          }
                                        },
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: TextFormField(
                                        initialValue: med.calculatedCopayment
                                            .toStringAsFixed(2),
                                        keyboardType: const TextInputType
                                            .numberWithOptions(decimal: true),
                                        decoration: const InputDecoration(
                                          labelText: 'Co-Pay (GH₵)',
                                          isDense: true,
                                        ),
                                        onChanged: (val) {
                                          final c = double.tryParse(val.trim());
                                          if (c != null) {
                                            setState(() {
                                              _prescribedMedicines[idx] = med
                                                  .copyWith(copaymentAmount: c);
                                            });
                                          }
                                        },
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: med.totalLineCopayment > 0
                                        ? Colors.orange.shade50
                                        : Colors.green.shade50,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        'Cost: GH₵ ${med.totalLinePrice > 0 ? med.totalLinePrice.toStringAsFixed(2) : med.totalLineNhis.toStringAsFixed(2)}',
                                        style: const TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600),
                                      ),
                                      Text(
                                        'NHIS: GH₵ ${med.totalLineNhis.toStringAsFixed(2)}',
                                        style: TextStyle(
                                            fontSize: 11,
                                            color: Colors.green.shade800,
                                            fontWeight: FontWeight.w600),
                                      ),
                                      Text(
                                        'Patient Co-Pay: GH₵ ${med.totalLineCopayment.toStringAsFixed(2)}',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: med.totalLineCopayment > 0
                                              ? Colors.deepOrange.shade900
                                              : Colors.grey.shade700,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 8),

                                Material(
                                  type: MaterialType.transparency,
                                  child: CheckboxListTile(
                                    contentPadding: EdgeInsets.zero,
                                    dense: true,
                                    value: med.isDispensed,
                                    title: Text(
                                      isChps
                                          ? 'Dispensed at CHPS Compound'
                                          : 'Dispensed at Health Centre',
                                      style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.bold),
                                    ),
                                    subtitle: const Text(
                                      'Included in NHIS Claim Draft. If unchecked, patient obtains externally.',
                                      style: TextStyle(fontSize: 11),
                                    ),
                                    onChanged: (val) {
                                      setState(() {
                                        _prescribedMedicines[idx] =
                                            med.copyWith(
                                          isDispensed: val ?? false,
                                          dispensedAt: (val ?? false)
                                              ? DateTime.now()
                                              : null,
                                        );
                                      });
                                    },
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                    if (_prescribedMedicines.isNotEmpty) ...[
                      const SizedBox(height: GSSpacing.sm),
                      // Prescription & Co-payment Summary and Finance Confirmation Checkbox
                      Container(
                        padding: const EdgeInsets.all(GSSpacing.md),
                        decoration: BoxDecoration(
                          color: brand.cardSolid,
                          borderRadius: BorderRadius.circular(brand.cardRadius),
                          border: Border.all(color: brand.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Prescription Billing & Co-Payment',
                                  style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13),
                                ),
                                FutureBuilder(
                                  future: HealthCentreLocalStore
                                      .instance.facility
                                      .getFacility(),
                                  builder: (_, snap) => Text(
                                    snap.data?.name ??
                                        (isChps
                                            ? 'CHPS Compound'
                                            : 'Health Centre Level B1'),
                                    style: TextStyle(
                                        fontSize: 11, color: brand.muted),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Builder(builder: (_) {
                              final totalBill = _prescribedMedicines.fold(
                                0.0,
                                (sum, m) =>
                                    sum +
                                    (m.totalLinePrice > 0
                                        ? m.totalLinePrice
                                        : m.totalLineNhis),
                              );
                              final totalNhis = _prescribedMedicines.fold(
                                  0.0, (sum, m) => sum + m.totalLineNhis);
                              final totalCopay = _prescribedMedicines.fold(
                                  0.0, (sum, m) => sum + m.totalLineCopayment);

                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                          'Total Bill: GH₵ ${totalBill.toStringAsFixed(2)}',
                                          style: const TextStyle(fontSize: 12)),
                                      Text(
                                          'NHIS: GH₵ ${totalNhis.toStringAsFixed(2)}',
                                          style: TextStyle(
                                              fontSize: 12,
                                              color: Colors.green.shade800,
                                              fontWeight: FontWeight.w600)),
                                      Text(
                                          'Patient Co-Pay: GH₵ ${totalCopay.toStringAsFixed(2)}',
                                          style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.bold,
                                              color: totalCopay > 0
                                                  ? brand.primary
                                                  : Colors.green.shade800)),
                                    ],
                                  ),
                                  if (totalCopay > 0) ...[
                                    const SizedBox(height: 10),
                                    Material(
                                      color: _copayCollected
                                          ? const Color(0xFFECFDF5)
                                          : brand.background,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(
                                            brand.buttonRadius),
                                        side: BorderSide(
                                          color: _copayCollected
                                              ? const Color(0xFF10B981)
                                              : brand.border,
                                        ),
                                      ),
                                      clipBehavior: Clip.antiAlias,
                                      child: CheckboxListTile(
                                        key: const Key(
                                            'chk_confirm_copay_collected'),
                                        value: _copayCollected,
                                        dense: true,
                                        contentPadding:
                                            const EdgeInsets.symmetric(
                                                horizontal: 10, vertical: 2),
                                        activeColor: const Color(0xFF059669),
                                        title: Text(
                                          isChps
                                              ? 'Confirm co-payment collected at table (GH₵ ${totalCopay.toStringAsFixed(2)})'
                                              : 'Confirm co-payment collected (GH₵ ${totalCopay.toStringAsFixed(2)})',
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w700,
                                              fontSize: 13),
                                        ),
                                        subtitle: Text(
                                          _copayCollected
                                              ? 'Directly registered in Finance Ledger under logged-in staff.'
                                              : (isChps
                                                  ? 'Check once cash is received from the patient at table to record in Finance Ledger.'
                                                  : 'Unchecked: Co-payment will be billed and collected at the Accounts Unit.'),
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: _copayCollected
                                                ? const Color(0xFF047857)
                                                : brand.muted,
                                          ),
                                        ),
                                        onChanged: (val) {
                                          setState(() =>
                                              _copayCollected = val ?? false);
                                        },
                                      ),
                                    ),
                                  ],
                                ],
                              );
                            }),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: GSSpacing.md),

              // Section 9: Clinical Outcome & Completion (Screen 5)
              HealthOsEncounterOutcomeCard(
                outcome: _outcome ?? 'COMPLETED',
                onOutcomeChanged: (val) => setState(() => _outcome = val),
                facilityName: _facility?.tierDisplayName ??
                    (isChps ? 'CHPS Compound' : 'Health Centre'),
                referralDestination: _referralDestination,
                onReferralDestinationChanged: (val) =>
                    setState(() => _referralDestination = val),
                referralReason: _referralReason,
                onReferralReasonChanged: (val) =>
                    setState(() => _referralReason = val),
                referralPriority: _referralPriority,
                onReferralPriorityChanged: (val) =>
                    setState(() => _referralPriority = val),
                isSaving: _saving,
                onComplete: () => _saveEncounter(isDraft: false),
                onSaveDraft: () => _saveEncounter(isDraft: true),
                onCancel: widget.onCancel,
              ),
              const SizedBox(height: GSSpacing.xl),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionHeader(BuildContext context, String title) {
    final brand = Theme.of(context).extension<GSBrandExtension>() ??
        GSBrandExtension.godsway;
    return Text(
      title,
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w800,
        color: brand.muted,
        letterSpacing: 0.6,
      ),
    );
  }
}
