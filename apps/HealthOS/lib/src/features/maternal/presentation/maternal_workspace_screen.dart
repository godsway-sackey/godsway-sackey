import 'package:flutter/material.dart';
import 'package:health_centre_app/gs_domain_common.dart';
import 'package:health_centre_app/gs_healthos_ui.dart';

import '../../../theme/gs_brand.dart';
import '../../../theme/gs_spacing.dart';
import '../../../core/data/health_centre_local_store.dart';
import '../../../core/domain/worker.dart';
import '../../patients/domain/patient.dart';
import '../../../shared/widgets/patient_search_field.dart';
import '../domain/maternal.dart';
import '../../../shared/widgets/responsive_scaffold.dart';
import '../../../shared/widgets/tap_chip_group.dart';
import '../../../shared/widgets/guard_banner.dart';
import '../../../shared/widgets/stat_badge.dart';
import '../../../shared/widgets/shared_client_summary.dart';
import '../../patients/presentation/patient_register_screen.dart';
import '../../../shared/widgets/clinical_module_home.dart';

enum MaternalViewMode {
  home,
  dossier,
  bookingForm,
  ancVisitForm,
  deliveryForm,
  pncForm,
}

class MaternalWorkspaceScreen extends StatefulWidget {
  final ValueChanged<HealthCentreWorkspace> onNavigate;
  final Patient? initialPatient;

  const MaternalWorkspaceScreen({
    super.key,
    required this.onNavigate,
    this.initialPatient,
  });

  @override
  State<MaternalWorkspaceScreen> createState() =>
      _MaternalWorkspaceScreenState();
}

class _PastPregnancyFormEntry {
  final deliveryDateCtrl = TextEditingController();
  String? placeBirth;
  final problemsCtrl = TextEditingController();
  final gestationalAgeCtrl = TextEditingController();
  String? modeDelivery;
  String? outcome;
  final complicationsCtrl = TextEditingController();
  String? childSex;
  final birthWeightCtrl = TextEditingController();
  String? childHealth;
  String? miscarriageType;

  void dispose() {
    deliveryDateCtrl.dispose();
    problemsCtrl.dispose();
    gestationalAgeCtrl.dispose();
    complicationsCtrl.dispose();
    birthWeightCtrl.dispose();
  }
}

class _MaternalWorkspaceScreenState extends State<MaternalWorkspaceScreen> {
  MaternalViewMode _currentViewMode = MaternalViewMode.home;

  List<Patient> _femalePatients = [];
  List<Patient> _allPatients = [];
  List<PregnancyRecord> _pregnancies = [];
  List<AncVisit> _ancVisits = [];
  List<PncVisit> _pncVisits = [];
  List<DeliveryRecord> _deliveries = [];
  PregnancyRecord? _selectedSummaryPregnancy;
  Worker? _activeWorker;
  bool _registerNewbornPatient = true;
  final _newbornNameCtrl = TextEditingController();
  String? _linkedChildIdForPnc;

  bool get _canWriteMaternal =>
      _activeWorker?.active == true &&
      _activeWorker!.hasPermission(WorkerPermission.maternalWrite);

  bool _loading = true;

  // Form State: 1. Register Pregnancy & Dating
  Patient? _selectedPregPatient;
  final _lmpCtrl = TextEditingController();
  final _eddCtrl = TextEditingController();
  String _calculatedEdd = '';
  bool _eddOverridden = false;
  String _gestationWeeks = 'Not calculated';
  int? _gravida;
  int? _parity;
  int? _livingChildren;
  int? _abortions;
  int? _spontaneousAbortions;
  int? _inducedAbortions;
  String _datingMethod = 'LMP (Naegele Rule)';
  bool _isHighRisk = false;
  final _highRiskNotesCtrl = TextEditingController();

  // Block B: Past Pregnancies & Major Risk Factors (Booklet p. 4)
  final List<_PastPregnancyFormEntry> _pastPregnanciesList = [];
  final Set<String> _majorRiskFactors = {};
  final _majorRiskOtherCtrl = TextEditingController();
  static const _majorRiskFactorOptions = [
    'Previous CS',
    'Grand multiparity',
    'Previous Post-Partum Haemorrhage',
    'Previous Pregnancy Induced Hypertension',
    'Myomectomy',
    'Sickle cell disease (SS, SC, CC)',
    'Other (specify)',
  ];

  bool _isPrimigravida() {
    if (_gravida == 1) return true;
    final par = _parity ?? 0;
    final spont = _spontaneousAbortions ?? 0;
    final ind = _inducedAbortions ?? 0;
    if (par == 0 &&
        (spont + ind) == 0 &&
        (_gravida == null || _gravida! <= 1)) {
      return true;
    }
    return false;
  }

  // Anthropometry & Contraception at Booking (Booklet p. 6)
  final _bookingHeightCtrl = TextEditingController();
  final _bookingWeightCtrl = TextEditingController();
  final _priorContraceptionCtrl = TextEditingController();
  final _contraceptionStoppedCtrl = TextEditingController();

  // Spouse & Emergency contacts (Booklet p. 3)
  final _spouseNameCtrl = TextEditingController();
  final _spousePhoneCtrl = TextEditingController();
  final _emergencyNameCtrl = TextEditingController();
  final _emergencyPhoneCtrl = TextEditingController();
  final _emergencyRelCtrl = TextEditingController();
  final _emergencyTransportCtrl = TextEditingController();

  // History (Booklet p. 5)
  final _medicalHistoryCtrl = TextEditingController();
  final _surgicalHistoryCtrl = TextEditingController();
  final _familyHistoryCtrl = TextEditingController();
  final _allergiesCtrl = TextEditingController();
  final _exclusiveBfMonthsCtrl = TextEditingController();
  final _totalBfMonthsCtrl = TextEditingController();

  // Block C: Infant Feeding (Booklet p. 5)
  bool? _bfLastChild;
  bool? _exclusiveBfLastChild;
  final _bfHowLongCtrl = TextEditingController();
  final _bfReasonLess6mCtrl = TextEditingController();
  final _bfReasonNoBfCtrl = TextEditingController();
  final _bfDurationCtrl = TextEditingController();

  // Block C: Medical and Surgical History (Booklet p. 5)
  final Map<String, bool> _medicalConditions = {
    'hypertension': false,
    'heart_disease': false,
    'sickle_cell': false,
    'diabetes': false,
    'epilepsy': false,
    'respiratory_disease': false,
    'tb': false,
    'mental_illness': false,
    'asthma': false,
    'allergies': false,
    'medication_history': false,
    'other': false,
  };
  final _allergiesDetailCtrl = TextEditingController();
  final _medicationHistoryDetailCtrl = TextEditingController();
  final _medicalOtherDetailCtrl = TextEditingController();
  final _previousSurgeryCtrl = TextEditingController();

  // Block C: Social Risk Factors (Booklet p. 5)
  bool _alcohol = false;
  final _alcoholDetailCtrl = TextEditingController();
  bool _smoking = false;
  final _smokingDetailCtrl = TextEditingController();

  // Block C: Family History (Booklet p. 5)
  final Map<String, bool> _familyConditions = {
    'hypertension': false,
    'heart_disease': false,
    'sickle_cell': false,
    'diabetes': false,
    'multiple_pregnancies': false,
    'birth_defects': false,
    'mental_health_disorder': false,
    'other': false,
  };
  final _familyOtherDetailCtrl = TextEditingController();

  // Block C: Physical Examination at First Visit (Booklet p. 5)
  final Map<String, String> _physicalExamFindings = {
    'general_condition': 'Normal',
    'face': 'Normal',
    'head_neck': 'Normal',
    'breasts': 'Normal',
    'abdomen': 'Normal',
    'heart': 'Normal',
    'lung': 'Normal',
  };
  final Map<String, TextEditingController> _physicalExamDetails = {
    'general_condition': TextEditingController(),
    'face': TextEditingController(),
    'head_neck': TextEditingController(),
    'breasts': TextEditingController(),
    'abdomen': TextEditingController(),
    'heart': TextEditingController(),
    'lung': TextEditingController(),
    'other': TextEditingController(),
  };

  // Baseline Physical Exam (Booklet p. 5)
  String? _baselineGeneral;
  String? _baselineBreasts;
  String? _baselineCvsResp;
  String? _baselineAbdomen;
  String? _baselineOedema;

  // Referred Pregnancy History
  bool _isReferredPregnancy = false;
  final _referringFacilityCtrl = TextEditingController();
  int? _priorFacilityVisits;
  final _priorVisitDatesCtrl = TextEditingController();
  final _referralDateCtrl = TextEditingController();
  String _referralSourceDoc = 'Referral document';
  final _referralRemarksCtrl = TextEditingController();

  // Booking Baseline Vitals & Labs (GHS ANC Register & MCH Book)
  final _bookingSysCtrl = TextEditingController();
  final _bookingDiaCtrl = TextEditingController();
  final _bookingFundalCtrl = TextEditingController();
  final _bookingFhrCtrl = TextEditingController();
  String? _bookingFetalLie;
  final _bookingHbCtrl = TextEditingController();
  String? _bookingBloodGroup;
  String? _bookingRh;
  String? _bookingSickling;
  String? _bookingGenotype;
  String? _bookingHbsAg;
  String? _bookingVdrl;
  String? _bookingSyphilisTreatment;
  String? _bookingHivResult;
  String? _bookingArvTreatment;
  String? _bookingTbScreening;
  String? _bookingTbDiagnosed;
  String? _bookingTbTreatment;
  String? _bookingUrineProtein;
  String? _bookingUrineSugar;
  String? _bookingMalariaBf;
  final _scanBefore20wCtrl = TextEditingController();
  final _scanAfter32wCtrl = TextEditingController();
  final _dewormingDateCtrl = TextEditingController();
  final _dewormingMedCtrl = TextEditingController();
  final _llinDateCtrl = TextEditingController();
  String? _bookingTd;
  bool _td5PlusHistory = false;
  bool? _bookingIronFolate;
  final _nextVisitDateCtrl = TextEditingController();

  // G6PD Investigation at Booking
  String _bookingG6pdStatus = 'NOT_PERFORMED';
  String? _bookingG6pdMethod;
  String? _bookingG6pdResult;
  final _bookingG6pdRemarksCtrl = TextEditingController();

  // Form State: 2. ANC Consultation Visit
  PregnancyRecord? _selectedPregnancy;
  int? _ancVisitNum;
  int? _ancGestWeeks;
  double? _ancWeight;
  int? _ancSys;
  int? _ancDia;
  double? _fundalHeight;
  String? _fetalHeartRate;
  String? _fetalLie;
  String? _fetalPresentation;
  String? _fetalDescent;
  bool _ancBleeding = false;
  bool _ancContractions = false;
  String? _ancOedema;
  String? _ancUrineProtein;
  String? _ancUrineSugar;
  final _ancVisitHbCtrl = TextEditingController();
  String? _ancRepeatHiv;
  String? _ancArvTreatment;
  String? _ancTbScreening;
  final _ancDewormingDateCtrl = TextEditingController();
  bool _ancIsHighRisk = false;
  final _ancRiskReasonCtrl = TextEditingController();
  String? _tetanusDose;
  final _tetanusRemarksCtrl = TextEditingController();
  int? _iptpDose;
  String _iptpStatus = 'DOT (Directly Observed Therapy)';
  final _iptpRemarksCtrl = TextEditingController();
  bool? _ironFolate;
  String _ironSupplied = 'YES';
  String _folicAcidSupplied = 'YES';
  String _supplementFormulation = 'Combined IFA';
  final _tabletsSuppliedCtrl = TextEditingController(text: '30');
  final _daysSuppliedCtrl = TextEditingController(text: '30');
  final _supplementRemarksCtrl = TextEditingController();
  bool? _llin;
  String? _syphilisResult;
  String? _ancSyphilisTreatment;
  String? _ancIcd;
  final _ancNotesCtrl = TextEditingController();
  final _ancNextVisitCtrl = TextEditingController();

  // G6PD Follow-up in Consultations
  String? _visitG6pdStatus;
  String? _visitG6pdMethod;
  String? _visitG6pdResult;
  final _visitG6pdRemarksCtrl = TextEditingController();

  // Form State: 3. Labor & Delivery (AMTSL / Intrapartum)
  Patient? _selectedDeliveryPatient;
  bool _isExternalDelivery = false;
  String? _placeOfDelivery;
  final _externalFacilityCtrl = TextEditingController();
  String? _birthAttendantType;
  final _externalAttendantCtrl = TextEditingController();
  final _delGaWeeksCtrl = TextEditingController();
  final _deliveryDateCtrl = TextEditingController();
  final _deliveryTimeCtrl = TextEditingController();
  final _firstAncVisitDateCtrl = TextEditingController();
  final _lastAncVisitDateCtrl = TextEditingController();
  final _totalAncVisitsCtrl = TextEditingController();
  final _placentaTimeCtrl = TextEditingController();
  final _labourHoursCtrl = TextEditingController();
  final _labourMinsCtrl = TextEditingController();
  String? _deliveryMode;
  final _indicationCsCtrl = TextEditingController();
  String? _deliveryOutcome;
  String? _babyGender;
  String _numberOfBabies = 'Single';
  final _birthWeightCtrl = TextEditingController();
  final _birthLengthCtrl = TextEditingController();
  final _headCircCtrl = TextEditingController();
  final _apgar1Ctrl = TextEditingController();
  final _apgar5Ctrl = TextEditingController();
  bool _babyResuscitation = false;
  final _babyResuscitationNotesCtrl = TextEditingController();
  bool _congenitalMalformation = false;
  final _malformationNotesCtrl = TextEditingController();
  String? _anaesthesia;
  String? _perinealStatus;
  final _bloodLossCtrl = TextEditingController();
  bool _bloodTransfusion = false;
  final _transfusionUnitsCtrl = TextEditingController();
  bool _manualRemovalPlacenta = false;
  bool? _oxytocinGiven;
  String? _placentaDelivered;
  bool _earlyBfGiven = true;
  bool _skinToSkinGiven = true;
  final _skinToSkinReasonCtrl = TextEditingController();
  final _deliveryIcdCtrl = TextEditingController();
  final _deliveryNotesCtrl = TextEditingController();

  // Maternal Discharge state
  final _maternalDischargeDateCtrl = TextEditingController();
  final _dischargeSysCtrl = TextEditingController();
  final _dischargeDiaCtrl = TextEditingController();
  final _dischargePulseCtrl = TextEditingController();
  final _dischargeTempCtrl = TextEditingController();
  String? _dischargeUterus;
  final _dischargeFundalCtrl = TextEditingController();
  String? _dischargeLochia;
  String? _dischargeLochiaOdour;
  String? _dischargeIncision;
  String? _dischargeBreast;
  final _dischargeIfaDaysCtrl = TextEditingController(text: '30');
  final _plannedPnc1Ctrl = TextEditingController();
  final _plannedPnc2Ctrl = TextEditingController();
  final _plannedPnc3Ctrl = TextEditingController();
  final _dischargeNextVisitCtrl = TextEditingController();

  // Form State: 4. Postnatal Care (PNC)
  String _pncSubTab = 'MOTHER'; // 'MOTHER' | 'CHILD'
  Patient? _selectedPncPatient;
  String? _pncTiming;
  // Mother Checks (Booklet p. 25)
  int? _pncMaternalSys;
  int? _pncMaternalDia;
  double? _pncMaternalTemp;
  final _pncPulseCtrl = TextEditingController();
  final _pncWeightCtrl = TextEditingController();
  String? _pncUrineProtein;
  String? _pncUrineSugar;
  final _pncFundalHeightCtrl = TextEditingController();
  String? _pncFundalInvolution;
  String? _pncLochia;
  String? _pncLochiaVolume;
  String? _pncBreastfeeding;
  String? _pncPerineum;
  bool _pncMoodChanges = false;
  final _pncMoodNotesCtrl = TextEditingController();
  final _pncHbCtrl = TextEditingController();
  String? _pncHivRetestResult;
  String? _pncFpCounseling;
  final _pncFpRemarksCtrl = TextEditingController();
  final _pncIfaDaysCtrl = TextEditingController(text: '30');
  final _pncNextVisitCtrl = TextEditingController();
  final _pncMotherIcdCtrl = TextEditingController();
  final _pncMotherNotesCtrl = TextEditingController();
  // Child Checks
  final _pncInfantWeightCtrl = TextEditingController();
  final _pncInfantTempCtrl = TextEditingController();
  String? _pncFeeding;
  String? _pncCordCare;
  String? _pncJaundice;
  bool? _pncImmunizations;
  final _pncChildIcdCtrl = TextEditingController();
  final _pncChildNotesCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _onLmpChanged(_lmpCtrl.text);
    _loadData();
  }

  @override
  void dispose() {
    _lmpCtrl.dispose();
    _eddCtrl.dispose();
    _highRiskNotesCtrl.dispose();
    for (final e in _pastPregnanciesList) {
      e.dispose();
    }
    _majorRiskOtherCtrl.dispose();
    _bookingHeightCtrl.dispose();
    _bookingWeightCtrl.dispose();
    _priorContraceptionCtrl.dispose();
    _contraceptionStoppedCtrl.dispose();
    _spouseNameCtrl.dispose();
    _spousePhoneCtrl.dispose();
    _emergencyNameCtrl.dispose();
    _emergencyPhoneCtrl.dispose();
    _emergencyRelCtrl.dispose();
    _emergencyTransportCtrl.dispose();
    _medicalHistoryCtrl.dispose();
    _surgicalHistoryCtrl.dispose();
    _familyHistoryCtrl.dispose();
    _allergiesCtrl.dispose();
    _exclusiveBfMonthsCtrl.dispose();
    _totalBfMonthsCtrl.dispose();
    _bfHowLongCtrl.dispose();
    _bfReasonLess6mCtrl.dispose();
    _bfReasonNoBfCtrl.dispose();
    _bfDurationCtrl.dispose();
    _allergiesDetailCtrl.dispose();
    _medicationHistoryDetailCtrl.dispose();
    _medicalOtherDetailCtrl.dispose();
    _previousSurgeryCtrl.dispose();
    _alcoholDetailCtrl.dispose();
    _smokingDetailCtrl.dispose();
    _familyOtherDetailCtrl.dispose();
    for (final c in _physicalExamDetails.values) {
      c.dispose();
    }
    _referringFacilityCtrl.dispose();
    _priorVisitDatesCtrl.dispose();
    _referralDateCtrl.dispose();
    _referralRemarksCtrl.dispose();
    _bookingSysCtrl.dispose();
    _bookingDiaCtrl.dispose();
    _bookingFundalCtrl.dispose();
    _bookingFhrCtrl.dispose();
    _bookingHbCtrl.dispose();
    _scanBefore20wCtrl.dispose();
    _scanAfter32wCtrl.dispose();
    _dewormingDateCtrl.dispose();
    _dewormingMedCtrl.dispose();
    _llinDateCtrl.dispose();
    _bookingG6pdRemarksCtrl.dispose();
    _nextVisitDateCtrl.dispose();
    _ancVisitHbCtrl.dispose();
    _ancDewormingDateCtrl.dispose();
    _ancRiskReasonCtrl.dispose();
    _ancNotesCtrl.dispose();
    _ancNextVisitCtrl.dispose();
    _tetanusRemarksCtrl.dispose();
    _iptpRemarksCtrl.dispose();
    _tabletsSuppliedCtrl.dispose();
    _daysSuppliedCtrl.dispose();
    _supplementRemarksCtrl.dispose();
    _visitG6pdRemarksCtrl.dispose();
    _externalFacilityCtrl.dispose();
    _externalAttendantCtrl.dispose();
    _delGaWeeksCtrl.dispose();
    _deliveryDateCtrl.dispose();
    _deliveryTimeCtrl.dispose();
    _firstAncVisitDateCtrl.dispose();
    _lastAncVisitDateCtrl.dispose();
    _totalAncVisitsCtrl.dispose();
    _placentaTimeCtrl.dispose();
    _labourHoursCtrl.dispose();
    _labourMinsCtrl.dispose();
    _indicationCsCtrl.dispose();
    _birthWeightCtrl.dispose();
    _birthLengthCtrl.dispose();
    _headCircCtrl.dispose();
    _apgar1Ctrl.dispose();
    _apgar5Ctrl.dispose();
    _babyResuscitationNotesCtrl.dispose();
    _malformationNotesCtrl.dispose();
    _bloodLossCtrl.dispose();
    _transfusionUnitsCtrl.dispose();
    _skinToSkinReasonCtrl.dispose();
    _deliveryIcdCtrl.dispose();
    _deliveryNotesCtrl.dispose();
    _maternalDischargeDateCtrl.dispose();
    _dischargeSysCtrl.dispose();
    _dischargeDiaCtrl.dispose();
    _dischargePulseCtrl.dispose();
    _dischargeTempCtrl.dispose();
    _dischargeFundalCtrl.dispose();
    _dischargeIfaDaysCtrl.dispose();
    _plannedPnc1Ctrl.dispose();
    _plannedPnc2Ctrl.dispose();
    _plannedPnc3Ctrl.dispose();
    _dischargeNextVisitCtrl.dispose();
    _pncPulseCtrl.dispose();
    _pncWeightCtrl.dispose();
    _pncFundalHeightCtrl.dispose();
    _pncMoodNotesCtrl.dispose();
    _pncHbCtrl.dispose();
    _pncFpRemarksCtrl.dispose();
    _pncIfaDaysCtrl.dispose();
    _pncNextVisitCtrl.dispose();
    _pncMotherIcdCtrl.dispose();
    _pncMotherNotesCtrl.dispose();
    _pncInfantWeightCtrl.dispose();
    _pncInfantTempCtrl.dispose();
    _pncChildIcdCtrl.dispose();
    _pncChildNotesCtrl.dispose();
    _newbornNameCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    final s = HealthCentreLocalStore.instance;
    final allPatients = await s.patients.getPatients();
    final females = allPatients
        .where((p) => p.sex == 'Female' && p.ageYears >= 10)
        .toList();
    final pregs = await s.maternal.getPregnancies();
    final anc = await s.maternal.getAncVisits();
    final pnc = await s.maternal.getPncVisits();
    final dels = await s.maternal.getDeliveries();
    final worker = await s.workers.getActiveWorker();

    if (mounted) {
      setState(() {
        _allPatients = allPatients;
        _femalePatients = females;
        _selectedPregPatient =
            females.where((p) => p.id == _selectedPregPatient?.id).firstOrNull;
        _pregnancies = pregs;
        _selectedPregnancy = pregs
            .where((pregnancy) => pregnancy.id == _selectedPregnancy?.id)
            .firstOrNull;
        if (_selectedSummaryPregnancy != null) {
          _selectedSummaryPregnancy = pregs
              .where((p) => p.id == _selectedSummaryPregnancy?.id)
              .firstOrNull;
        }
        if (widget.initialPatient != null && _selectedPregPatient == null) {
          final initP = widget.initialPatient!;
          _selectedPregPatient = initP;
          final preg = pregs
                  .where((p) => p.patientId == initP.id && p.status == 'ACTIVE')
                  .firstOrNull ??
              pregs.where((p) => p.patientId == initP.id).firstOrNull;
          if (preg != null) {
            _selectedSummaryPregnancy = preg;
            _selectedPregnancy = preg;
            _selectedDeliveryPatient = initP;
            _selectedPncPatient = initP;
            _prefillDeliveryAncDates(preg);
            _currentViewMode = MaternalViewMode.dossier;
          } else {
            _isReferredPregnancy = initP.isExternalFacilityPatient;
            if (initP.isExternalFacilityPatient &&
                initP.externalFacilityName != null &&
                initP.externalFacilityName!.isNotEmpty) {
              _referringFacilityCtrl.text = initP.externalFacilityName!;
            }
            // Pre-populate spouse & emergency contacts from patient registration
            final rel = initP.nextOfKinRelationship?.toLowerCase().trim() ?? '';
            final isSpouse = rel.contains('spouse') ||
                rel.contains('husband') ||
                rel.contains('partner') ||
                rel.contains('wife');
            if (isSpouse) {
              if (_spouseNameCtrl.text.isEmpty && initP.nextOfKinName != null) {
                _spouseNameCtrl.text = initP.nextOfKinName!;
              }
              if (_spousePhoneCtrl.text.isEmpty &&
                  initP.nextOfKinPhone != null) {
                _spousePhoneCtrl.text = initP.nextOfKinPhone!;
              }
            }
            if (_emergencyNameCtrl.text.isEmpty &&
                initP.nextOfKinName != null) {
              _emergencyNameCtrl.text = initP.nextOfKinName!;
            }
            if (_emergencyPhoneCtrl.text.isEmpty &&
                initP.nextOfKinPhone != null) {
              _emergencyPhoneCtrl.text = initP.nextOfKinPhone!;
            }
            if (_emergencyRelCtrl.text.isEmpty &&
                initP.nextOfKinRelationship != null) {
              _emergencyRelCtrl.text = initP.nextOfKinRelationship!;
            }
            _currentViewMode = MaternalViewMode.bookingForm;
          }
        }
        _ancVisits = anc;
        _pncVisits = pnc;
        _deliveries = dels;
        _activeWorker = worker;
        _loading = false;
      });
    }
  }

  void _prefillDeliveryAncDates(PregnancyRecord? preg) {
    if (preg == null) return;
    final visits = _ancVisits.where((v) => v.pregnancyId == preg.id).toList()
      ..sort((a, b) => a.visitDate.compareTo(b.visitDate));
    if (visits.isNotEmpty) {
      _firstAncVisitDateCtrl.text =
          HealthOSDatePickerField.formatDate(visits.first.visitDate);
      _lastAncVisitDateCtrl.text =
          HealthOSDatePickerField.formatDate(visits.last.visitDate);
      _totalAncVisitsCtrl.text = '${visits.length}';
    } else {
      _firstAncVisitDateCtrl.text =
          HealthOSDatePickerField.formatDate(preg.registeredDate);
      _lastAncVisitDateCtrl.text =
          HealthOSDatePickerField.formatDate(preg.registeredDate);
      _totalAncVisitsCtrl.text = '1';
    }
  }

  Patient? _findPatient(String patientId) {
    try {
      return _allPatients.firstWhere((p) => p.id == patientId);
    } catch (_) {
      try {
        return _femalePatients.firstWhere((p) => p.id == patientId);
      } catch (_) {
        return null;
      }
    }
  }

  void _openPregnancySummary(PregnancyRecord preg, Patient? patient) {
    setState(() {
      _selectedSummaryPregnancy = preg;
      _selectedPregnancy = preg;
      _selectedDeliveryPatient = patient;
      _selectedPncPatient = patient;
      _selectedPregPatient = patient;
      _currentViewMode = MaternalViewMode.dossier;
    });
    _prefillDeliveryAncDates(preg);
    if (patient != null) {
      HealthCentreLocalStore.instance
          .recordClientInteraction(patient.id, module: 'maternal');
    }
  }

  void _openPatientRegister() {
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
          _startBookingForPatient(newPatient);
        },
      ),
    );
  }

  void _startBookingForPatient(Patient pt) {
    setState(() {
      _selectedPregPatient = pt;
      _selectedSummaryPregnancy = null;
      _isReferredPregnancy = pt.isExternalFacilityPatient;
      if (pt.isExternalFacilityPatient &&
          pt.externalFacilityName != null &&
          pt.externalFacilityName!.isNotEmpty) {
        _referringFacilityCtrl.text = pt.externalFacilityName!;
      } else {
        _referringFacilityCtrl.clear();
      }

      // Pre-populate spouse and emergency contacts from patient registration
      final rel = pt.nextOfKinRelationship?.toLowerCase().trim() ?? '';
      final isSpouse = rel.contains('spouse') ||
          rel.contains('husband') ||
          rel.contains('partner') ||
          rel.contains('wife');
      if (isSpouse) {
        if (_spouseNameCtrl.text.isEmpty && pt.nextOfKinName != null) {
          _spouseNameCtrl.text = pt.nextOfKinName!;
        }
        if (_spousePhoneCtrl.text.isEmpty && pt.nextOfKinPhone != null) {
          _spousePhoneCtrl.text = pt.nextOfKinPhone!;
        }
      }
      if (_emergencyNameCtrl.text.isEmpty && pt.nextOfKinName != null) {
        _emergencyNameCtrl.text = pt.nextOfKinName!;
      }
      if (_emergencyPhoneCtrl.text.isEmpty && pt.nextOfKinPhone != null) {
        _emergencyPhoneCtrl.text = pt.nextOfKinPhone!;
      }
      if (_emergencyRelCtrl.text.isEmpty && pt.nextOfKinRelationship != null) {
        _emergencyRelCtrl.text = pt.nextOfKinRelationship!;
      }
      if (_pastPregnanciesList.isEmpty) {
        _pastPregnanciesList.add(_PastPregnancyFormEntry());
      }

      _currentViewMode = MaternalViewMode.bookingForm;
    });
  }

  void _offerNextVisit(PregnancyRecord preg, Patient? patient) {
    final nextOverallVisitNum = _ancContactCount(preg) + 1;
    setState(() {
      _selectedPregnancy = preg;
      _selectedPregPatient = patient ?? _findPatient(preg.patientId);
      _selectedSummaryPregnancy = preg;
      _ancVisitNum = nextOverallVisitNum;
      _ancRepeatHiv = null;
      _ancArvTreatment = null;
      _syphilisResult = null;
      _ancSyphilisTreatment = null;
      _ancIcd ??= 'Z34.90';
      _ironFolate ??= true;
      _llin ??= false;
      final parsedLmp = HealthOSDatePickerField.parseDate(preg.lmpDate);
      if (parsedLmp != null) {
        final gestDays = DateTime.now().difference(parsedLmp).inDays;
        if (gestDays > 0) {
          _ancGestWeeks = gestDays ~/ 7;
        }
      }
      _currentViewMode = MaternalViewMode.ancVisitForm;
    });
  }

  /// ANC registration is Contact 1. Older locally stored pregnancies may
  /// pre-date the explicit booking [AncVisit]; count that registration once
  /// without inventing any clinical observations for it.
  int _ancContactCount(PregnancyRecord pregnancy) {
    final visits = _ancVisitsFor(pregnancy);
    final externalVisits =
        visits.where((visit) => visit.isExternalHistory).length;
    final documentedExternal = pregnancy.previousFacilityVisitCount ?? 0;
    final localVisits =
        visits.where((visit) => !visit.isExternalHistory).toList();
    final hasBookingVisit = _hasDocumentedBookingVisit(pregnancy);
    final facilityContacts =
        hasBookingVisit ? localVisits.length : localVisits.length + 1;
    return facilityContacts +
        (externalVisits > documentedExternal
            ? externalVisits
            : documentedExternal);
  }

  List<AncVisit> _ancVisitsFor(PregnancyRecord pregnancy) =>
      _ancVisits.where((visit) => visit.pregnancyId == pregnancy.id).toList();

  bool _hasDocumentedBookingVisit(PregnancyRecord pregnancy) => _ancVisitsFor(
        pregnancy,
      ).any(
        (visit) =>
            !visit.isExternalHistory &&
            (visit.id.startsWith('anc-booking-') ||
                (visit.notes?.startsWith('ANC Booking Encounter.') ?? false)),
      );

  int _nextLocalAncContactNumber(PregnancyRecord pregnancy) {
    final documentedLocal = _ancVisitsFor(pregnancy)
        .where((visit) => !visit.isExternalHistory)
        .length;
    return documentedLocal + (_hasDocumentedBookingVisit(pregnancy) ? 1 : 2);
  }

  /// Whether an HIV re-test is clinically due at 34 weeks before delivery.
  /// Rule: Client had a confirmed Non-Reactive test result at registration (<34w)
  /// or previous visits (<34w), is currently at or past 34 weeks, is not known reactive,
  /// and has not yet completed a 34w retest.
  /// Note: A first-ever test performed at >= 34 weeks is an initial test, not a re-test.
  bool get _isHivRetestDue {
    if (_selectedPregnancy == null) return false;
    final currentGestWeeks = _ancGestWeeks ?? 0;
    if (currentGestWeeks < 34) return false;

    final bookingHiv = _selectedPregnancy!.hivBooking;
    final regGestWeeks = _selectedPregnancy!.registrationGestationalAgeWeeks;
    final hadNegativeBookingBefore34w = bookingHiv == 'NON_REACTIVE' &&
        (regGestWeeks == null || regGestWeeks < 34);

    final priorVisits = _ancVisits
        .where((v) => v.pregnancyId == _selectedPregnancy!.id)
        .toList();

    final hadNegativeVisitBefore34w = priorVisits.any(
      (v) => v.gestationalAgeWeeks < 34 && v.repeatHivResult == 'NON_REACTIVE',
    );

    final isKnownReactive = bookingHiv == 'REACTIVE' ||
        priorVisits.any((v) => v.repeatHivResult == 'REACTIVE');
    if (isKnownReactive) return false;

    // Check if re-test at >= 34w has already been completed
    final alreadyRetestedAt34 = (_selectedPregnancy!.hivRetest != null &&
            _selectedPregnancy!.hivRetest != 'NOT_DONE') ||
        priorVisits.any(
          (v) =>
              v.gestationalAgeWeeks >= 34 &&
              v.repeatHivResult != null &&
              v.repeatHivResult != 'NOT_DONE' &&
              !v.isFirstTestAt34Plus,
        );

    return (hadNegativeBookingBefore34w || hadNegativeVisitBefore34w) &&
        !alreadyRetestedAt34;
  }

  /// Whether client at >= 34 weeks is presenting with NO prior HIV test in this pregnancy.
  /// Per clinical protocol: this test is an Initial Primary Test, NOT a re-test.
  bool get _isInitialHivTestAt34Plus {
    if (_selectedPregnancy == null) return false;
    final currentGestWeeks = _ancGestWeeks ?? 0;
    if (currentGestWeeks < 34) return false;

    final bookingHiv = _selectedPregnancy!.hivBooking;
    final hasPriorTestAtBooking = bookingHiv != null &&
        bookingHiv != 'NOT_DONE' &&
        bookingHiv != 'DECLINED';

    final priorVisits = _ancVisits
        .where((v) => v.pregnancyId == _selectedPregnancy!.id)
        .toList();
    final hasPriorTestAtVisits = priorVisits.any(
      (v) => v.repeatHivResult != null && v.repeatHivResult != 'NOT_DONE',
    );

    return !hasPriorTestAtBooking && !hasPriorTestAtVisits;
  }

  String _calculateEdd(String lmp) {
    final lmpDate = HealthOSDatePickerField.parseDate(lmp);
    if (lmpDate == null) return '';
    final edd = lmpDate.add(const Duration(days: 280));
    return HealthOSDatePickerField.formatDate(edd);
  }

  String _calculateGestation(String lmp) {
    final lmpDate = HealthOSDatePickerField.parseDate(lmp);
    if (lmpDate == null) return 'Not calculated';
    final diff = DateTime.now().difference(lmpDate);
    if (diff.isNegative) return '0 weeks';
    final days = diff.inDays;
    final weeks = days ~/ 7;
    final remDays = days % 7;
    return '$weeks weeks${remDays > 0 ? " + ${remDays}d" : ""}';
  }

  void _onLmpChanged(String val) {
    final computedEdd = _calculateEdd(val);
    final computedGest = _calculateGestation(val);
    setState(() {
      _calculatedEdd = computedEdd;
      _gestationWeeks = computedGest;
      if (!_eddOverridden) {
        _eddCtrl.text = computedEdd;
      }
    });
  }

  void _onEddChanged(String val) {
    setState(() {
      _eddOverridden = val != _calculatedEdd;
    });
  }

  void _resetToCalculatedEdd() {
    setState(() {
      _eddCtrl.text = _calculatedEdd;
      _eddOverridden = false;
    });
  }

  Future<void> _savePregnancy() async {
    if (!_canWriteMaternal) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Permission denied: maternalWrite required.'),
        ),
      );
      return;
    }
    final parsedLmp = HealthOSDatePickerField.parseDate(_lmpCtrl.text.trim());
    final parsedEdd = HealthOSDatePickerField.parseDate(_eddCtrl.text.trim());

    if (_selectedPregPatient == null ||
        _gravida == null ||
        _parity == null ||
        parsedLmp == null ||
        parsedEdd == null ||
        (_isHighRisk && _highRiskNotesCtrl.text.trim().isEmpty)) {
      _showSaveError(
        'Select the mother and record valid obstetric history, LMP, EDD and any high-risk reason.',
      );
      return;
    }
    final lmp =
        '${parsedLmp.year}-${parsedLmp.month.toString().padLeft(2, '0')}-${parsedLmp.day.toString().padLeft(2, '0')}';
    final edd =
        '${parsedEdd.year}-${parsedEdd.month.toString().padLeft(2, '0')}-${parsedEdd.day.toString().padLeft(2, '0')}';
    final spontaneous = _spontaneousAbortions ?? 0;
    final induced = _inducedAbortions ?? 0;
    final totalAbortions = _abortions ?? (spontaneous + induced);
    final living = _livingChildren ?? 0;
    final gestWeeksInt = int.tryParse(_gestationWeeks.split(' ').first);

    // Compute normalized height (cm) and BMI using canonical BmiCalculator
    final rawHt = double.tryParse(_bookingHeightCtrl.text.trim());
    final wtKg = double.tryParse(_bookingWeightCtrl.text.trim());
    final htCm = BmiCalculator.normalizeHeightCm(rawHt);
    final bmi = BmiCalculator.calculate(weightKg: wtKg, height: rawHt);

    G6pdInvestigation? g6pdRecord;
    if (_bookingG6pdStatus != 'NOT_PERFORMED' || _bookingG6pdResult != null) {
      g6pdRecord = G6pdInvestigation(
        status: _bookingG6pdStatus,
        method: _bookingG6pdMethod,
        result: _bookingG6pdResult,
        remarks: _bookingG6pdRemarksCtrl.text.trim().isNotEmpty
            ? _bookingG6pdRemarksCtrl.text.trim()
            : null,
        testDate: HealthOSDatePickerField.formatDate(DateTime.now()),
      );
    }

    // Initialize standard investigation checkpoints
    final checkpoints = createDefaultInvestigationCheckpoints().map((cp) {
      if (cp.checkpointKey == 'HB_BOOKING' &&
          _bookingHbCtrl.text.trim().isNotEmpty) {
        return InvestigationCheckpoint(
          checkpointKey: cp.checkpointKey,
          label: cp.label,
          targetGestation: cp.targetGestation,
          actualTestDate: HealthOSDatePickerField.formatDate(DateTime.now()),
          gestationalAgeWhenTested: gestWeeksInt,
          testResult: '${_bookingHbCtrl.text.trim()} g/dL',
          completionStatus: 'COMPLETED',
          isOutstanding: false,
        );
      }
      return cp;
    }).toList();

    // Compile Block C variables (Booklet p. 5)
    final posMed = _medicalConditions.entries
        .where((e) => e.value)
        .map((e) => e.key.replaceAll('_', ' ').toUpperCase())
        .toList();
    if (_allergiesDetailCtrl.text.trim().isNotEmpty) {
      posMed.add('Allergies: ${_allergiesDetailCtrl.text.trim()}');
    }
    if (_medicationHistoryDetailCtrl.text.trim().isNotEmpty) {
      posMed.add('Meds: ${_medicationHistoryDetailCtrl.text.trim()}');
    }
    if (_medicalOtherDetailCtrl.text.trim().isNotEmpty) {
      posMed.add('Other: ${_medicalOtherDetailCtrl.text.trim()}');
    }
    final compiledMed = posMed.isNotEmpty
        ? posMed.join(', ')
        : (_medicalHistoryCtrl.text.trim().isNotEmpty
            ? _medicalHistoryCtrl.text.trim()
            : null);

    final compiledSurg = _previousSurgeryCtrl.text.trim().isNotEmpty
        ? _previousSurgeryCtrl.text.trim()
        : (_surgicalHistoryCtrl.text.trim().isNotEmpty
            ? _surgicalHistoryCtrl.text.trim()
            : null);

    final posFam = _familyConditions.entries
        .where((e) => e.value)
        .map((e) => e.key.replaceAll('_', ' ').toUpperCase())
        .toList();
    if (_familyOtherDetailCtrl.text.trim().isNotEmpty) {
      posFam.add('Other: ${_familyOtherDetailCtrl.text.trim()}');
    }
    final compiledFam = posFam.isNotEmpty
        ? posFam.join(', ')
        : (_familyHistoryCtrl.text.trim().isNotEmpty
            ? _familyHistoryCtrl.text.trim()
            : null);

    final compiledAllergies = _allergiesDetailCtrl.text.trim().isNotEmpty
        ? _allergiesDetailCtrl.text.trim()
        : (_allergiesCtrl.text.trim().isNotEmpty
            ? _allergiesCtrl.text.trim()
            : null);

    final bfMonths = int.tryParse(_bfHowLongCtrl.text.trim()) ??
        int.tryParse(_bfDurationCtrl.text.trim()) ??
        int.tryParse(_totalBfMonthsCtrl.text.trim());
    final excMonths = _exclusiveBfLastChild == true
        ? (int.tryParse(_exclusiveBfMonthsCtrl.text.trim()) ?? 6)
        : int.tryParse(_exclusiveBfMonthsCtrl.text.trim());

    final compiledGeneral = _physicalExamFindings['general_condition'] ==
            'Abnormal'
        ? 'Abnormal: ${_physicalExamDetails['general_condition']?.text.trim()}'
        : (_baselineGeneral ?? 'Normal');

    final compiledBreasts = _physicalExamFindings['breasts'] == 'Abnormal'
        ? 'Abnormal: ${_physicalExamDetails['breasts']?.text.trim()}'
        : (_baselineBreasts ?? 'Normal');

    final compiledCvs = (_physicalExamFindings['heart'] == 'Abnormal' ||
            _physicalExamFindings['lung'] == 'Abnormal')
        ? 'Heart: ${_physicalExamFindings['heart']} (${_physicalExamDetails['heart']?.text.trim()}), Lung: ${_physicalExamFindings['lung']} (${_physicalExamDetails['lung']?.text.trim()})'
        : (_baselineCvsResp ?? 'Normal');

    final compiledAbdomen = _physicalExamFindings['abdomen'] == 'Abnormal'
        ? 'Abnormal: ${_physicalExamDetails['abdomen']?.text.trim()}'
        : (_baselineAbdomen ?? 'Normal');

    // Compile Block B: Past Pregnancies & Major Risk Factors (Booklet p. 4)
    final pastPregEntries = <PastPregnancyEntry>[];
    final pastPregSchemaRows = <Map<String, dynamic>>[];
    for (var i = 0; i < _pastPregnanciesList.length; i++) {
      final e = _pastPregnanciesList[i];
      final hasData = e.deliveryDateCtrl.text.trim().isNotEmpty ||
          e.placeBirth != null ||
          e.modeDelivery != null ||
          e.outcome != null ||
          e.childSex != null ||
          e.problemsCtrl.text.trim().isNotEmpty ||
          e.gestationalAgeCtrl.text.trim().isNotEmpty;
      if (!hasData) continue;

      pastPregEntries.add(
        PastPregnancyEntry(
          year: e.deliveryDateCtrl.text.trim().isNotEmpty
              ? e.deliveryDateCtrl.text.trim()
              : null,
          deliveryPlace: e.placeBirth,
          deliveryType: e.modeDelivery,
          outcome: e.outcome,
          gestationalAge: e.gestationalAgeCtrl.text.trim().isNotEmpty
              ? e.gestationalAgeCtrl.text.trim()
              : null,
          babySex: e.childSex,
          birthWeightKg: double.tryParse(e.birthWeightCtrl.text.trim()),
          babyCondition: e.childHealth ?? e.miscarriageType,
          puerperiumComplications: e.complicationsCtrl.text.trim().isNotEmpty
              ? e.complicationsCtrl.text.trim()
              : null,
        ),
      );

      pastPregSchemaRows.add({
        'delivery_or_loss_date': e.deliveryDateCtrl.text.trim(),
        if (e.placeBirth != null) 'place_birth': e.placeBirth,
        if (e.problemsCtrl.text.trim().isNotEmpty)
          'problems_during_pregnancy': e.problemsCtrl.text.trim(),
        if (e.gestationalAgeCtrl.text.trim().isNotEmpty)
          'gestational_age_at_birth': e.gestationalAgeCtrl.text.trim(),
        if (e.modeDelivery != null) 'mode_delivery': e.modeDelivery,
        if (e.outcome != null) 'delivery_outcome': e.outcome,
        if (e.complicationsCtrl.text.trim().isNotEmpty)
          'labour_postpartum_complications': e.complicationsCtrl.text.trim(),
        if (e.childSex != null) 'child_sex': e.childSex,
        if (e.birthWeightCtrl.text.trim().isNotEmpty)
          'child_birth_weight': double.tryParse(e.birthWeightCtrl.text.trim()),
        if (e.childHealth != null) 'child_present_health': e.childHealth,
        if (e.miscarriageType != null) 'miscarriage_type': e.miscarriageType,
      });
    }

    final riskList = _majorRiskFactors.toList();
    if (_majorRiskOtherCtrl.text.trim().isNotEmpty &&
        !riskList.contains(_majorRiskOtherCtrl.text.trim())) {
      riskList.add(_majorRiskOtherCtrl.text.trim());
    }

    final preg = PregnancyRecord(
      id: 'preg-${DateTime.now().millisecondsSinceEpoch}',
      patientId: _selectedPregPatient!.id,
      registeredDate: DateTime.now(),
      lmpDate: lmp,
      eddDate: edd,
      calculatedEdd: _calculatedEdd,
      eddOverridden: _eddOverridden,
      gestationWeeks: _gestationWeeks,
      gravida: _gravida!,
      parity: _parity!,
      livingChildren: living,
      abortions: totalAbortions,
      spontaneousAbortions: spontaneous,
      inducedAbortions: induced,
      datingMethod: _datingMethod,
      registrationGestationalAgeWeeks: gestWeeksInt,
      heightCm: htCm,
      bookingWeightKg: wtKg,
      bookingBmi: bmi,
      priorContraceptionMethod: _priorContraceptionCtrl.text.trim().isNotEmpty
          ? _priorContraceptionCtrl.text.trim()
          : null,
      contraceptionStoppedDate: _contraceptionStoppedCtrl.text.trim().isNotEmpty
          ? _contraceptionStoppedCtrl.text.trim()
          : null,
      spouseName: _spouseNameCtrl.text.trim().isNotEmpty
          ? _spouseNameCtrl.text.trim()
          : null,
      spousePhone: _spousePhoneCtrl.text.trim().isNotEmpty
          ? _spousePhoneCtrl.text.trim()
          : null,
      emergencyContactName: _emergencyNameCtrl.text.trim().isNotEmpty
          ? _emergencyNameCtrl.text.trim()
          : null,
      emergencyContactPhone: _emergencyPhoneCtrl.text.trim().isNotEmpty
          ? _emergencyPhoneCtrl.text.trim()
          : null,
      emergencyContactRelationship: _emergencyRelCtrl.text.trim().isNotEmpty
          ? _emergencyRelCtrl.text.trim()
          : null,
      emergencyTransportPlan: _emergencyTransportCtrl.text.trim().isNotEmpty
          ? _emergencyTransportCtrl.text.trim()
          : null,
      medicalHistory: compiledMed,
      surgicalHistory: compiledSurg,
      familyHistory: compiledFam,
      allergies: compiledAllergies,
      lastChildExclusiveMonths: excMonths,
      lastChildBreastfeedingMonths: bfMonths,
      baselineGeneralCondition: compiledGeneral,
      baselineBreasts: compiledBreasts,
      baselineCvsResp: compiledCvs,
      baselineAbdomen: compiledAbdomen,
      baselinePedalOedema: _baselineOedema,
      bloodGroup: _bookingBloodGroup != 'NOT_DONE' ? _bookingBloodGroup : null,
      rhFactor: _bookingRh != 'NOT_DONE' ? _bookingRh : null,
      sickling: _bookingSickling != 'NOT_DONE' ? _bookingSickling : null,
      genotype: _bookingGenotype != 'NOT_DONE' ? _bookingGenotype : null,
      hbsAg: _bookingHbsAg != 'NOT_DONE' ? _bookingHbsAg : null,
      syphilisBooking: _bookingVdrl != 'NOT_DONE' ? _bookingVdrl : null,
      syphilisTreatment:
          _bookingVdrl == 'REACTIVE' ? _bookingSyphilisTreatment : null,
      hivBooking: _bookingHivResult != 'NOT_DONE' ? _bookingHivResult : null,
      arvTreatment:
          _bookingHivResult == 'REACTIVE' ? _bookingArvTreatment : null,
      hivRetest: null,
      hivRetestDate: null,
      tbScreening: _bookingTbScreening,
      tbDiagnosed: _bookingTbDiagnosed,
      tbTreatmentStarted: _bookingTbTreatment,
      bookingHb: double.tryParse(_bookingHbCtrl.text.trim()),
      bookingUrineProtein:
          _bookingUrineProtein != 'NOT_DONE' ? _bookingUrineProtein : null,
      bookingUrineSugar:
          _bookingUrineSugar != 'NOT_DONE' ? _bookingUrineSugar : null,
      malariaBf: _bookingMalariaBf != 'NOT_DONE' ? _bookingMalariaBf : null,
      scanBefore20w: _scanBefore20wCtrl.text.trim().isNotEmpty
          ? _scanBefore20wCtrl.text.trim()
          : null,
      scanAfter32w: _scanAfter32wCtrl.text.trim().isNotEmpty
          ? _scanAfter32wCtrl.text.trim()
          : null,
      llinIssuedDate: _llinDateCtrl.text.trim().isNotEmpty
          ? _llinDateCtrl.text.trim()
          : null,
      dewormingDate: _dewormingDateCtrl.text.trim().isNotEmpty
          ? _dewormingDateCtrl.text.trim()
          : null,
      dewormingMedication: _dewormingMedCtrl.text.trim().isNotEmpty
          ? _dewormingMedCtrl.text.trim()
          : null,
      tdDoses: _bookingTd != null
          ? {
              if (_bookingTd == 'TT1')
                'TT1': HealthOSDatePickerField.formatDate(DateTime.now()),
              if (_bookingTd == 'TT2') ...{
                'TT1': 'Documented Prior Dose',
                'TT2': HealthOSDatePickerField.formatDate(DateTime.now()),
              },
              if (_bookingTd == 'TT3') ...{
                'TT1': 'Documented Prior Dose',
                'TT2': 'Documented Prior Dose',
                'TT3': HealthOSDatePickerField.formatDate(DateTime.now()),
              },
              if (_bookingTd == 'TT4') ...{
                'TT1': 'Documented Prior Dose',
                'TT2': 'Documented Prior Dose',
                'TT3': 'Documented Prior Dose',
                'TT4': HealthOSDatePickerField.formatDate(DateTime.now()),
              },
              if (_bookingTd == 'TT5' || _bookingTd == 'PROTECTED') ...{
                'TT1': 'Documented Prior Dose',
                'TT2': 'Documented Prior Dose',
                'TT3': 'Documented Prior Dose',
                'TT4': 'Documented Prior Dose',
                'TT5': HealthOSDatePickerField.formatDate(DateTime.now()),
              },
            }
          : null,
      td5PlusHistory: _td5PlusHistory,
      isReferred: _isReferredPregnancy,
      referringFacility:
          _isReferredPregnancy ? _referringFacilityCtrl.text.trim() : null,
      previousFacilityVisitCount:
          _isReferredPregnancy ? _priorFacilityVisits : null,
      previousVisitDates:
          _isReferredPregnancy && _priorVisitDatesCtrl.text.trim().isNotEmpty
              ? _priorVisitDatesCtrl.text.trim()
              : null,
      referralDate:
          _isReferredPregnancy && _referralDateCtrl.text.trim().isNotEmpty
              ? _referralDateCtrl.text.trim()
              : null,
      referralSourceDocument: _isReferredPregnancy ? _referralSourceDoc : null,
      referralRemarks:
          _isReferredPregnancy && _referralRemarksCtrl.text.trim().isNotEmpty
              ? _referralRemarksCtrl.text.trim()
              : null,
      g6pd: g6pdRecord,
      checkpoints: checkpoints,
      pastPregnancies: pastPregEntries,
      riskFactorsList: riskList,
      isHighRisk: _isHighRisk || riskList.isNotEmpty,
      highRiskFactors: _isHighRisk
          ? _highRiskNotesCtrl.text.trim()
          : (riskList.isNotEmpty ? riskList.join(', ') : null),
      recordBookForms: {
        'gh.mch.anc': {
          'page_03': {
            'care_entry': {
              'is_transferred_in': _isReferredPregnancy
                  ? 'Yes — transferred/referred from another facility'
                  : 'No — new registrant at this facility',
              if (_isReferredPregnancy) ...{
                'source_facility_name': _referringFacilityCtrl.text.trim(),
                'prior_anc_visit_count': _priorFacilityVisits,
              },
            },
            'mother_book_registration': {
              'spouse_name': _spouseNameCtrl.text.trim(),
              'spouse_telephone': _spousePhoneCtrl.text.trim(),
              'contact_person_name': _emergencyNameCtrl.text.trim(),
              'emergency_phone': _emergencyPhoneCtrl.text.trim(),
              'emergency_transport_phone': _emergencyTransportCtrl.text.trim(),
            },
          },
          'page_04': {
            'obstetric_history': {
              'gravida': _gravida,
              'parity': _parity,
              'spontaneous_abortions': spontaneous,
              'induced_abortions': induced,
              'total_abortions': totalAbortions,
              'living_children': living,
              if (pastPregSchemaRows.isNotEmpty)
                'previous_pregnancies': pastPregSchemaRows,
              if (riskList.isNotEmpty) 'major_risk_factors': riskList,
              if (_majorRiskOtherCtrl.text.trim().isNotEmpty)
                'major_risk_factors_other': _majorRiskOtherCtrl.text.trim(),
            },
            'dating_and_examination': {
              'dating_method': _datingMethod,
              'lmp_date': lmp,
              'edd_date': edd,
              if (htCm != null) 'height_cm': htCm,
              if (wtKg != null) 'weight_kg': wtKg,
              if (bmi != null) 'bmi': bmi,
              if (_priorContraceptionCtrl.text.trim().isNotEmpty)
                'prior_contraception_method':
                    _priorContraceptionCtrl.text.trim(),
              if (_contraceptionStoppedCtrl.text.trim().isNotEmpty)
                'contraception_stopped_date':
                    _contraceptionStoppedCtrl.text.trim(),
            },
          },
          'page_05': {
            'infant_feeding': {
              'breastfed_last_child': _bfLastChild == true
                  ? 'Yes'
                  : (_bfLastChild == false ? 'No' : null),
              'exclusively_breastfed_last_child': _exclusiveBfLastChild == true
                  ? 'Yes'
                  : (_exclusiveBfLastChild == false ? 'No' : null),
              'breastfed_if_yes_how_long': _bfHowLongCtrl.text.trim(),
              'if_less_six_months_reason': _bfReasonLess6mCtrl.text.trim(),
              'if_no_breastfeeding_reason': _bfReasonNoBfCtrl.text.trim(),
              'duration_breastfeeding': _bfDurationCtrl.text.trim(),
            },
            'medical_surgical_history': {
              for (final entry in _medicalConditions.entries)
                entry.key: entry.value ? 'Yes' : 'No',
              'allergies_drug_food':
                  _medicalConditions['allergies'] == true ? 'Yes' : 'No',
              'allergies_details': _allergiesDetailCtrl.text.trim(),
              'medication_history':
                  _medicalConditions['medication_history'] == true
                      ? 'Yes'
                      : 'No',
              'medication_history_details':
                  _medicationHistoryDetailCtrl.text.trim(),
              'medical_other': _medicalOtherDetailCtrl.text.trim(),
              'previous_surgery': _previousSurgeryCtrl.text.trim(),
            },
            'social_risk_factors': {
              'alcohol': _alcohol ? 'Yes' : 'No',
              'alcohol_details': _alcoholDetailCtrl.text.trim(),
              'smoking': _smoking ? 'Yes' : 'No',
              'smoking_details': _smokingDetailCtrl.text.trim(),
            },
            'family_history': {
              for (final entry in _familyConditions.entries)
                'family_${entry.key}': entry.value ? 'Yes' : 'No',
              'family_other': _familyOtherDetailCtrl.text.trim(),
            },
            'first_visit_physical_exam': {
              for (final entry in _physicalExamFindings.entries) ...{
                entry.key: entry.value,
                '${entry.key}_abnormal_details':
                    _physicalExamDetails[entry.key]?.text.trim() ?? '',
              },
              'exam_other': _physicalExamDetails['other']?.text.trim() ?? '',
            },
          },
        },
      },
    );

    await HealthCentreLocalStore.instance.maternal.savePregnancy(preg);

    if (_isReferredPregnancy && (_priorFacilityVisits ?? 0) > 0) {
      final priorCount = _priorFacilityVisits!;
      final worker =
          await HealthCentreLocalStore.instance.workers.getActiveWorker();
      final refFacility = _referringFacilityCtrl.text.trim().isNotEmpty
          ? _referringFacilityCtrl.text.trim()
          : (preg.referringFacility ?? 'External Facility');
      for (int i = 1; i <= priorCount; i++) {
        final priorV = AncVisit(
          id: 'anc-ext-${preg.id}-$i',
          pregnancyId: preg.id,
          patientId: _selectedPregPatient!.id,
          workerId: worker?.id ?? 'worker-ext',
          visitNumber: i,
          localVisitNumber: null, // external, not local!
          isExternalHistory: true,
          sourceFacility: refFacility,
          visitDate: DateTime.now()
              .subtract(Duration(days: 30 * (priorCount - i + 1))),
          gestationalAgeWeeks: (gestWeeksInt != null
                  ? gestWeeksInt - (4 * (priorCount - i + 1))
                  : 16)
              .clamp(8, 40),
          isHighRisk: false,
          ironFolateGiven: true,
          notes:
              'Prior visit $i recorded in maternal record book from $refFacility.',
        );
        await HealthCentreLocalStore.instance.maternal.recordAncVisit(priorV);
      }
    }

    // The registration itself counts as Contact 1. Create a detailed ANC
    // encounter only when there is actual clinical evidence to record, so a
    // blank booking never fabricates interventions or measurements.
    final hasClinicalEncounter = _bookingSysCtrl.text.trim().isNotEmpty ||
        _bookingWeightCtrl.text.trim().isNotEmpty ||
        _bookingHbCtrl.text.trim().isNotEmpty ||
        _bookingTd != null ||
        _bookingIronFolate != null ||
        _llinDateCtrl.text.trim().isNotEmpty;

    if (hasClinicalEncounter) {
      final worker =
          await HealthCentreLocalStore.instance.workers.getActiveWorker();
      if (worker != null) {
        final priorCount =
            _isReferredPregnancy ? (_priorFacilityVisits ?? 0) : 0;
        final overallVisitNumber = priorCount + 1;
        final autoEncounterId =
            'enc-anc-booking-${DateTime.now().millisecondsSinceEpoch}';

        final bookingVisit = AncVisit(
          id: 'anc-booking-${DateTime.now().millisecondsSinceEpoch}',
          patientId: _selectedPregPatient!.id,
          pregnancyId: preg.id,
          encounterId: autoEncounterId,
          visitNumber: overallVisitNumber,
          localVisitNumber: 1,
          visitDate: DateTime.now(),
          workerId: worker.id,
          gestationalAgeWeeks:
              (gestWeeksInt != null && gestWeeksInt >= 1) ? gestWeeksInt : 1,
          weightKg: wtKg,
          systolic: int.tryParse(_bookingSysCtrl.text.trim()),
          diastolic: int.tryParse(_bookingDiaCtrl.text.trim()),
          fundalHeightCm: double.tryParse(_bookingFundalCtrl.text.trim()),
          fetalHeartRateBpm: _bookingFhrCtrl.text.trim().isNotEmpty
              ? _bookingFhrCtrl.text.trim()
              : null,
          fetalLie: _bookingFetalLie,
          isHighRisk: _isHighRisk,
          riskReason: _isHighRisk ? _highRiskNotesCtrl.text.trim() : null,
          tetanusDose: _bookingTd,
          tetanusDate: _bookingTd != null
              ? HealthOSDatePickerField.formatDate(DateTime.now())
              : null,
          ironFolateGiven: _bookingIronFolate ?? true,
          ironSupplied: _bookingIronFolate == true ? 'YES' : 'NO',
          folicAcidSupplied: _bookingIronFolate == true ? 'YES' : 'NO',
          llinGiven: _llinDateCtrl.text.trim().isNotEmpty,
          syphilisTestResult: _bookingVdrl != 'NOT_DONE' ? _bookingVdrl : null,
          urineProtein:
              _bookingUrineProtein != 'NOT_DONE' ? _bookingUrineProtein : null,
          urineSugar:
              _bookingUrineSugar != 'NOT_DONE' ? _bookingUrineSugar : null,
          g6pd: g6pdRecord,
          checkpoints: checkpoints,
          diagnosis: 'Z34.90',
          providerAttestation: '${worker.displayName} (${worker.role})',
          notes:
              'ANC Booking Encounter. Hb: ${_bookingHbCtrl.text.trim().isNotEmpty ? _bookingHbCtrl.text.trim() : "Deferred"} g/dL, Group: ${_bookingBloodGroup ?? "Deferred"}, Sickling: ${_bookingSickling ?? "Deferred"}, G6PD: ${_bookingG6pdResult ?? "Deferred"}.${_bookingTd == "TT2" ? " Td 2 administered (client had prior Td 1 documented)." : (_bookingTd != null ? " Td dose: $_bookingTd." : "")}',
          nextVisitDate: _nextVisitDateCtrl.text.trim().isNotEmpty
              ? _nextVisitDateCtrl.text.trim()
              : null,
        );
        await HealthCentreLocalStore.instance.maternal
            .recordAncVisit(bookingVisit);
      }
    }
    await _loadData();
    if (!mounted) return;
    setState(() {
      _selectedSummaryPregnancy = preg;
      _selectedPregnancy = preg;
      _selectedPregPatient = null;
      _currentViewMode = MaternalViewMode.home;
    });
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Pregnancy registered (${preg.obstetricScore}) with EDD $edd. Continue with the ANC contact form when the client is due.',
        ),
      ),
    );
  }

  Future<void> _saveAncVisit() async {
    if (!_canWriteMaternal) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Permission denied: maternalWrite required.'),
        ),
      );
      return;
    }
    if (_selectedPregnancy == null ||
        _ancGestWeeks == null ||
        _ancIcd == null ||
        _ironFolate == null ||
        _llin == null) {
      _showSaveError(
        'Select a pregnancy and record gestational age, diagnosis and recorded service events.',
      );
      return;
    }
    final worker =
        await HealthCentreLocalStore.instance.workers.getActiveWorker();
    if (worker == null) {
      _showSaveError(
        'Select an active authorised worker before saving an ANC visit.',
      );
      return;
    }

    final nextLocalVisit = _nextLocalAncContactNumber(_selectedPregnancy!);
    final overallVisitNum = _ancContactCount(_selectedPregnancy!) + 1;
    final autoEncounterId = 'enc-anc-${DateTime.now().millisecondsSinceEpoch}';

    G6pdInvestigation? visitG6pd = _selectedPregnancy!.g6pd;
    if (_visitG6pdStatus != null && _visitG6pdStatus != 'NOT_PERFORMED') {
      visitG6pd = G6pdInvestigation(
        status: _visitG6pdStatus!,
        method: _visitG6pdMethod,
        result: _visitG6pdResult,
        linkedEncounterId: autoEncounterId,
        remarks: _visitG6pdRemarksCtrl.text.trim().isNotEmpty
            ? _visitG6pdRemarksCtrl.text.trim()
            : null,
        testDate: HealthOSDatePickerField.formatDate(DateTime.now()),
      );
    }

    final isLatePrimaryHiv = _isInitialHivTestAt34Plus;
    final hivVal = _ancRepeatHiv != 'NOT_DONE' ? _ancRepeatHiv : null;
    final vdrlVal = _syphilisResult != 'NOT_DONE' ? _syphilisResult : null;

    final updatedCheckpoints = _selectedPregnancy!.checkpoints.map((cp) {
      if (cp.checkpointKey == 'HIV_34W' &&
          hivVal != null &&
          !isLatePrimaryHiv) {
        return InvestigationCheckpoint(
          checkpointKey: cp.checkpointKey,
          label: cp.label,
          targetGestation: cp.targetGestation,
          actualTestDate: HealthOSDatePickerField.formatDate(DateTime.now()),
          gestationalAgeWhenTested: _ancGestWeeks,
          testResult: hivVal,
          completionStatus: 'COMPLETED',
          isOutstanding: false,
        );
      }
      return cp;
    }).toList();

    final visit = AncVisit(
      id: 'anc-${DateTime.now().millisecondsSinceEpoch}',
      patientId: _selectedPregnancy!.patientId,
      pregnancyId: _selectedPregnancy!.id,
      encounterId: autoEncounterId,
      visitNumber: overallVisitNum,
      localVisitNumber: nextLocalVisit,
      visitDate: DateTime.now(),
      workerId: worker.id,
      gestationalAgeWeeks: _ancGestWeeks!,
      weightKg: _ancWeight,
      systolic: _ancSys,
      diastolic: _ancDia,
      fundalHeightCm: _fundalHeight,
      fetalHeartRateBpm: _fetalHeartRate,
      fetalLie: _fetalLie,
      fetalPresentation: _fetalPresentation,
      fetalDescent: _fetalDescent,
      complaintBleeding: _ancBleeding,
      complaintContractions: _ancContractions,
      oedema: _ancOedema,
      urineProtein: _ancUrineProtein != 'NOT_DONE' ? _ancUrineProtein : null,
      urineSugar: _ancUrineSugar != 'NOT_DONE' ? _ancUrineSugar : null,
      visitHb: double.tryParse(_ancVisitHbCtrl.text.trim()),
      repeatHivResult: hivVal,
      arvTreatmentStarted: hivVal == 'REACTIVE' ? _ancArvTreatment : null,
      isFirstTestAt34Plus: isLatePrimaryHiv,
      tbScreeningResult: _ancTbScreening,
      dewormingGivenDate: _ancDewormingDateCtrl.text.trim().isNotEmpty
          ? _ancDewormingDateCtrl.text.trim()
          : null,
      isHighRisk: _ancIsHighRisk,
      riskReason: _ancIsHighRisk ? _ancRiskReasonCtrl.text.trim() : null,
      tetanusDose: _tetanusDose,
      tetanusDate: _tetanusDose != null
          ? HealthOSDatePickerField.formatDate(DateTime.now())
          : null,
      tetanusRemarks: _tetanusRemarksCtrl.text.trim().isNotEmpty
          ? _tetanusRemarksCtrl.text.trim()
          : null,
      iptpDose: _iptpDose,
      iptpDate: _iptpDose != null
          ? HealthOSDatePickerField.formatDate(DateTime.now())
          : null,
      iptpStatus: _iptpDose != null ? _iptpStatus : null,
      iptpRemarks: _iptpRemarksCtrl.text.trim().isNotEmpty
          ? _iptpRemarksCtrl.text.trim()
          : null,
      ironFolateGiven: _ironFolate!,
      ironSupplied: _ironSupplied,
      folicAcidSupplied: _folicAcidSupplied,
      supplementFormulation: _supplementFormulation,
      tabletsSupplied: int.tryParse(_tabletsSuppliedCtrl.text.trim()),
      daysSupplied: int.tryParse(_daysSuppliedCtrl.text.trim()),
      dateSupplied: HealthOSDatePickerField.formatDate(DateTime.now()),
      supplementRemarks: _supplementRemarksCtrl.text.trim().isNotEmpty
          ? _supplementRemarksCtrl.text.trim()
          : null,
      llinGiven: _llin!,
      syphilisTestResult: vdrlVal,
      syphilisTreatmentGiven:
          vdrlVal == 'REACTIVE' ? _ancSyphilisTreatment : null,
      g6pd: visitG6pd,
      checkpoints: updatedCheckpoints,
      diagnosis: _ancIcd!,
      providerAttestation: '${worker.displayName} (${worker.role})',
      notes: _ancNotesCtrl.text.trim().isNotEmpty
          ? _ancNotesCtrl.text.trim()
          : null,
      nextVisitDate: _ancNextVisitCtrl.text.trim().isNotEmpty
          ? _ancNextVisitCtrl.text.trim()
          : null,
    );

    await HealthCentreLocalStore.instance.maternal.recordAncVisit(visit);

    // Update PregnancyRecord if a test was performed
    var updatedPreg = _selectedPregnancy!;
    bool pregNeedsUpdate = false;
    if (hivVal != null) {
      if (isLatePrimaryHiv) {
        // Late first-ever test recorded as primary booking test, not a retest!
        updatedPreg = updatedPreg.copyWith(
          hivBooking: hivVal,
          arvTreatment: hivVal == 'REACTIVE'
              ? _ancArvTreatment
              : updatedPreg.arvTreatment,
          checkpoints: updatedCheckpoints,
        );
        pregNeedsUpdate = true;
      } else {
        // True retest at 34w
        updatedPreg = updatedPreg.copyWith(
          hivRetest: hivVal,
          hivRetestDate: HealthOSDatePickerField.formatDate(DateTime.now()),
          arvTreatment: hivVal == 'REACTIVE'
              ? _ancArvTreatment
              : updatedPreg.arvTreatment,
          checkpoints: updatedCheckpoints,
        );
        pregNeedsUpdate = true;
      }
    }
    if (vdrlVal != null &&
        vdrlVal == 'REACTIVE' &&
        _ancSyphilisTreatment != null) {
      updatedPreg = updatedPreg.copyWith(
        syphilisTreatment: _ancSyphilisTreatment,
      );
      pregNeedsUpdate = true;
    }
    if (_tetanusDose != null) {
      final currentTdMap = Map<String, String>.from(updatedPreg.tdDoses ?? {});
      currentTdMap[_tetanusDose!] =
          HealthOSDatePickerField.formatDate(DateTime.now());
      updatedPreg = updatedPreg.copyWith(
        tdDoses: currentTdMap,
        td5PlusHistory: _tetanusDose == 'PROTECTED' ||
            _tetanusDose == 'TT5' ||
            updatedPreg.td5PlusHistory,
      );
      pregNeedsUpdate = true;
    }
    if (pregNeedsUpdate) {
      await HealthCentreLocalStore.instance.maternal.savePregnancy(updatedPreg);
      _selectedPregnancy = updatedPreg;
    }
    await _loadData();
    if (!mounted) return;
    setState(() {
      _selectedSummaryPregnancy = null;
      _selectedPregnancy = null;
      _currentViewMode = MaternalViewMode.home;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'ANC Visit #$overallVisitNum (Local #$nextLocalVisit) saved successfully!',
        ),
      ),
    );
  }

  Future<void> _saveDelivery() async {
    final parsedDelDate =
        HealthOSDatePickerField.parseDate(_deliveryDateCtrl.text.trim());
    if (_selectedDeliveryPatient == null ||
        _selectedPregnancy == null ||
        _selectedPregnancy!.patientId != _selectedDeliveryPatient!.id ||
        parsedDelDate == null ||
        _deliveryTimeCtrl.text.trim().isEmpty ||
        _deliveryMode == null ||
        _deliveryOutcome == null ||
        _babyGender == null ||
        _perinealStatus == null ||
        _placentaDelivered == null ||
        _oxytocinGiven == null ||
        _deliveryIcdCtrl.text.trim().isEmpty ||
        double.tryParse(_birthWeightCtrl.text.trim()) == null ||
        int.tryParse(_apgar1Ctrl.text.trim()) == null ||
        int.tryParse(_apgar5Ctrl.text.trim()) == null ||
        int.tryParse(_bloodLossCtrl.text.trim()) == null) {
      _showSaveError(
        'Select the linked pregnancy and record every required delivery observation.',
      );
      return;
    }

    final worker =
        await HealthCentreLocalStore.instance.workers.getActiveWorker();
    if (worker == null) {
      _showSaveError(
        'Select an active authorised worker before saving a delivery.',
      );
      return;
    }

    final fac = await HealthCentreLocalStore.instance.facility.getFacility();
    final localFacName = fac?.name ?? 'CHPS Compound';

    String? linkedNewbornId;
    if (_registerNewbornPatient && _deliveryOutcome!.startsWith('Live Birth')) {
      final infantName = _newbornNameCtrl.text.trim().isNotEmpty
          ? _newbornNameCtrl.text.trim()
          : 'Baby of ${_selectedDeliveryPatient!.fullName}';
      final newborn = Patient(
        id: 'pat-nb-${DateTime.now().millisecondsSinceEpoch}',
        folderNumber: '${_selectedDeliveryPatient!.folderNumber}-B1',
        fullName: infantName,
        sex: _babyGender!,
        dateOfBirth: parsedDelDate.toIso8601String().split('T').first,
        education: GhanaEducationCodes.none.label,
        occupation: GhanaOccupationCodes.infantChild.label,
        phone: _selectedDeliveryPatient!.phone,
        community: _selectedDeliveryPatient!.community,
        nhisNumber: _selectedDeliveryPatient!.nhisNumber,
        sponsorType: _selectedDeliveryPatient!.sponsorType,
        createdAt: parsedDelDate,
        createdBy: 'maternal-service',
      );
      await HealthCentreLocalStore.instance.patients.registerPatient(newborn);
      linkedNewbornId = newborn.id;
      _linkedChildIdForPnc = newborn.id;
    }

    final del = DeliveryRecord(
      id: 'del-${DateTime.now().millisecondsSinceEpoch}',
      patientId: _selectedDeliveryPatient!.id,
      pregnancyId: _selectedPregnancy!.id,
      linkedChildId: linkedNewbornId,
      deliveryDate: parsedDelDate,
      deliveryTime: _deliveryTimeCtrl.text.trim(),
      workerId: worker.id,
      isExternalDelivery: _isExternalDelivery,
      placeOfDelivery: _isExternalDelivery
          ? (_placeOfDelivery ?? 'External Facility')
          : 'CHPS Compound',
      facilityName: _isExternalDelivery
          ? _externalFacilityCtrl.text.trim()
          : localFacName,
      birthAttendantType:
          _isExternalDelivery ? _birthAttendantType : worker.role,
      attendantName: _isExternalDelivery
          ? _externalAttendantCtrl.text.trim()
          : worker.displayName,
      gestationalAgeWeeks: int.tryParse(_delGaWeeksCtrl.text.trim()),
      firstAncVisitDate: _firstAncVisitDateCtrl.text.trim().isNotEmpty
          ? _firstAncVisitDateCtrl.text.trim()
          : null,
      lastAncVisitDate: _lastAncVisitDateCtrl.text.trim().isNotEmpty
          ? _lastAncVisitDateCtrl.text.trim()
          : null,
      totalAncVisits: int.tryParse(_totalAncVisitsCtrl.text.trim()),
      placentaDeliveryTime: _placentaTimeCtrl.text.trim().isNotEmpty
          ? _placentaTimeCtrl.text.trim()
          : null,
      durationOfLabourHours: int.tryParse(_labourHoursCtrl.text.trim()),
      durationOfLabourMinutes: int.tryParse(_labourMinsCtrl.text.trim()),
      deliveryMode: _deliveryMode!,
      indicationForVacuumOrCs: _indicationCsCtrl.text.trim().isNotEmpty
          ? _indicationCsCtrl.text.trim()
          : null,
      outcome: _deliveryOutcome!,
      numberOfBabies: _numberOfBabies,
      babySex: _babyGender!,
      birthWeightKg: double.parse(_birthWeightCtrl.text.trim()),
      birthLengthCm: double.tryParse(_birthLengthCtrl.text.trim()),
      headCircumferenceCm: double.tryParse(_headCircCtrl.text.trim()),
      apgarScore1Min: int.parse(_apgar1Ctrl.text.trim()),
      apgarScore5Min: int.parse(_apgar5Ctrl.text.trim()),
      babyResuscitation: _babyResuscitation,
      babyResuscitationDetails:
          _babyResuscitationNotesCtrl.text.trim().isNotEmpty
              ? _babyResuscitationNotesCtrl.text.trim()
              : null,
      congenitalMalformation: _congenitalMalformation,
      congenitalMalformationDetails:
          _malformationNotesCtrl.text.trim().isNotEmpty
              ? _malformationNotesCtrl.text.trim()
              : null,
      anaesthesia: _anaesthesia,
      perinealStatus: _perinealStatus!,
      placentaDelivered: _placentaDelivered!,
      bloodLossMl: int.parse(_bloodLossCtrl.text.trim()),
      bloodTransfusion: _bloodTransfusion,
      bloodTransfusionUnits: int.tryParse(_transfusionUnitsCtrl.text.trim()),
      manualRemovalOfPlacenta: _manualRemovalPlacenta,
      oxytocinGiven: _oxytocinGiven!,
      earlyBreastfeedingInitiated: _earlyBfGiven,
      skinToSkinContact: _skinToSkinGiven,
      skinToSkinNotDoneReason: _skinToSkinReasonCtrl.text.trim().isNotEmpty
          ? _skinToSkinReasonCtrl.text.trim()
          : null,
      maternalDischargeDate: _maternalDischargeDateCtrl.text.trim().isNotEmpty
          ? _maternalDischargeDateCtrl.text.trim()
          : null,
      maternalDischargeSys: int.tryParse(_dischargeSysCtrl.text.trim()),
      maternalDischargeDia: int.tryParse(_dischargeDiaCtrl.text.trim()),
      maternalDischargePulse: int.tryParse(_dischargePulseCtrl.text.trim()),
      maternalDischargeTemp: double.tryParse(_dischargeTempCtrl.text.trim()),
      uterusCondition: _dischargeUterus,
      dischargeFundalHeightCm:
          double.tryParse(_dischargeFundalCtrl.text.trim()),
      lochiaColour: _dischargeLochia,
      lochiaOdour: _dischargeLochiaOdour,
      incisionPerineumStatus: _dischargeIncision,
      breastCondition: _dischargeBreast,
      dischargeIfaDaysSupplied: int.tryParse(_dischargeIfaDaysCtrl.text.trim()),
      plannedPnc1Date: _plannedPnc1Ctrl.text.trim().isNotEmpty
          ? _plannedPnc1Ctrl.text.trim()
          : null,
      plannedPnc2Date: _plannedPnc2Ctrl.text.trim().isNotEmpty
          ? _plannedPnc2Ctrl.text.trim()
          : null,
      plannedPnc3Date: _plannedPnc3Ctrl.text.trim().isNotEmpty
          ? _plannedPnc3Ctrl.text.trim()
          : null,
      dischargeNextVisitDate: _dischargeNextVisitCtrl.text.trim().isNotEmpty
          ? _dischargeNextVisitCtrl.text.trim()
          : null,
      diagnosis: _deliveryIcdCtrl.text.trim(),
      notes: _deliveryNotesCtrl.text.trim().isNotEmpty
          ? _deliveryNotesCtrl.text.trim()
          : null,
    );

    await HealthCentreLocalStore.instance.maternal.recordDelivery(del);
    await HealthCentreLocalStore.instance.recordClientInteraction(
        _selectedDeliveryPatient!.id,
        module: 'maternal');
    if (linkedNewbornId != null) {
      await HealthCentreLocalStore.instance
          .recordClientInteraction(linkedNewbornId, module: 'child_health');
    }
    await _loadData();
    if (!mounted) return;
    setState(() {
      _selectedSummaryPregnancy = null;
      _selectedPregnancy = null;
      _selectedDeliveryPatient = null;
      _currentViewMode = MaternalViewMode.home;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _isExternalDelivery
              ? 'External Delivery documented successfully!'
              : 'Supervised Facility Delivery saved successfully!',
        ),
      ),
    );
  }

  Future<void> _savePncVisit() async {
    if (!_canWriteMaternal) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Permission denied: maternalWrite required.'),
        ),
      );
      return;
    }
    final isMother = _pncSubTab == 'MOTHER';
    String? linkedChildId;
    if (!isMother) {
      final linkedDelivery = _deliveries
          .where((d) =>
              d.pregnancyId == _selectedPregnancy?.id &&
              d.linkedChildId != null &&
              d.linkedChildId!.isNotEmpty)
          .firstOrNull;
      linkedChildId = _linkedChildIdForPnc ?? linkedDelivery?.linkedChildId;
      if (linkedChildId == null ||
          !_allPatients.any((p) => p.id == linkedChildId)) {
        _showSaveError(
          'Newborn PNC capture is unavailable until the delivery workflow creates a linked newborn patient identity.',
        );
        return;
      }
    }
    final diagnosis =
        isMother ? _pncMotherIcdCtrl.text.trim() : _pncChildIcdCtrl.text.trim();
    if (_selectedPncPatient == null ||
        _selectedPregnancy == null ||
        _selectedPregnancy!.patientId != _selectedPncPatient!.id ||
        _pncTiming == null ||
        (isMother && _pncLochia == null) ||
        diagnosis.isEmpty) {
      _showSaveError(
        isMother
            ? 'Select the linked pregnancy and record PNC timing, lochia and diagnosis.'
            : 'Select the linked pregnancy and record PNC timing and newborn diagnosis.',
      );
      return;
    }
    final worker =
        await HealthCentreLocalStore.instance.workers.getActiveWorker();
    if (worker == null) {
      _showSaveError(
        'Select an active authorised worker before saving a PNC visit.',
      );
      return;
    }
    final autoEncounterId = 'enc-pnc-${DateTime.now().millisecondsSinceEpoch}';

    final pnc = PncVisit(
      id: 'pnc-${DateTime.now().millisecondsSinceEpoch}',
      patientId: _selectedPncPatient!.id,
      pregnancyId: _selectedPregnancy!.id,
      encounterId: autoEncounterId,
      target: isMother ? 'MOTHER' : 'CHILD',
      linkedChildPatientId: !isMother ? linkedChildId : null,
      timing: _pncTiming!,
      visitDate: DateTime.now(),
      workerId: worker.id,
      maternalSys: isMother ? _pncMaternalSys : null,
      maternalDia: isMother ? _pncMaternalDia : null,
      maternalTemp: isMother ? _pncMaternalTemp : null,
      maternalPulseBpm: int.tryParse(_pncPulseCtrl.text.trim()),
      maternalWeightKg: double.tryParse(_pncWeightCtrl.text.trim()),
      urineProtein: _pncUrineProtein != 'NOT_DONE' ? _pncUrineProtein : null,
      urineSugar: _pncUrineSugar != 'NOT_DONE' ? _pncUrineSugar : null,
      fundalHeightCm: double.tryParse(_pncFundalHeightCtrl.text.trim()),
      fundalInvolution: isMother ? _pncFundalInvolution : null,
      lochia: _pncLochia!,
      lochiaVolume: _pncLochiaVolume,
      breastLactation: isMother ? _pncBreastfeeding : null,
      perineumStatus: isMother ? _pncPerineum : null,
      moodChangesObserved: _pncMoodChanges,
      moodChangesNotes: _pncMoodNotesCtrl.text.trim().isNotEmpty
          ? _pncMoodNotesCtrl.text.trim()
          : null,
      postpartumHb: double.tryParse(_pncHbCtrl.text.trim()),
      hivRetestOffered: _pncHivRetestResult != null,
      hivRetestResult: _pncHivRetestResult,
      familyPlanningCounseling: isMother ? _pncFpCounseling : null,
      fpMethodOfChoice: isMother ? _pncFpCounseling : null,
      fpRemarks: _pncFpRemarksCtrl.text.trim().isNotEmpty
          ? _pncFpRemarksCtrl.text.trim()
          : null,
      ifaDaysSupplied: int.tryParse(_pncIfaDaysCtrl.text.trim()),
      nextVisitDate: _pncNextVisitCtrl.text.trim().isNotEmpty
          ? _pncNextVisitCtrl.text.trim()
          : null,
      providerAttestation: '${worker.displayName} (${worker.role})',
      newbornWeightKg:
          !isMother ? double.tryParse(_pncInfantWeightCtrl.text.trim()) : null,
      newbornTemp:
          !isMother ? double.tryParse(_pncInfantTempCtrl.text.trim()) : null,
      feedingStatus: !isMother ? _pncFeeding : null,
      cordStatus: !isMother ? _pncCordCare : null,
      jaundiceStatus: !isMother ? _pncJaundice : null,
      birthImmunizationsGiven: !isMother ? _pncImmunizations : null,
      diagnosis: diagnosis,
      notes: isMother
          ? _pncMotherNotesCtrl.text.trim()
          : _pncChildNotesCtrl.text.trim(),
    );

    await HealthCentreLocalStore.instance.maternal.recordPncVisit(pnc);
    await HealthCentreLocalStore.instance
        .recordClientInteraction(_selectedPncPatient!.id, module: 'maternal');
    if (!isMother && linkedChildId != null) {
      await HealthCentreLocalStore.instance
          .recordClientInteraction(linkedChildId, module: 'child_health');
    }
    await _loadData();
    if (!mounted) return;
    setState(() {
      _selectedSummaryPregnancy = null;
      _selectedPregnancy = null;
      _selectedPncPatient = null;
      _currentViewMode = MaternalViewMode.home;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Postnatal check (${isMother ? "Mother" : "Newborn"}) recorded.',
        ),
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
    Widget content;
    String screenTitle = 'Maternal Care';
    bool showBack = false;
    VoidCallback? onBack;

    switch (_currentViewMode) {
      case MaternalViewMode.home:
        content = _buildMaternalHome(context);
        screenTitle = 'Maternal Care';
        showBack = false;
        break;

      case MaternalViewMode.dossier:
        if (_selectedSummaryPregnancy != null) {
          content =
              _buildEpisodeSummaryView(context, _selectedSummaryPregnancy!);
          final pt = _findPatient(_selectedSummaryPregnancy!.patientId);
          screenTitle = pt != null
              ? 'Maternal Dossier: ${pt.fullName}'
              : 'Maternal Care Dossier';
          showBack = true;
          onBack = () {
            setState(() {
              _selectedSummaryPregnancy = null;
              _selectedPregPatient = null;
              _currentViewMode = MaternalViewMode.home;
            });
          };
        } else if (_selectedPregPatient != null) {
          content = _buildBookingFormView(context);
          screenTitle = 'ANC Booking & Dating';
          showBack = true;
          onBack = () {
            setState(() {
              _selectedPregPatient = null;
              _currentViewMode = MaternalViewMode.home;
            });
          };
        } else {
          content = _buildMaternalHome(context);
          screenTitle = 'Maternal Care';
        }
        break;

      case MaternalViewMode.bookingForm:
        content = _buildBookingFormView(context);
        screenTitle = 'ANC Booking & Dating';
        showBack = true;
        onBack = () {
          setState(() {
            _selectedPregPatient = null;
            _currentViewMode = MaternalViewMode.home;
          });
        };
        break;

      case MaternalViewMode.ancVisitForm:
        content = _buildAncVisitsTab(context);
        screenTitle = 'ANC Consultation';
        showBack = true;
        onBack = () {
          setState(() {
            _currentViewMode = MaternalViewMode.dossier;
          });
        };
        break;

      case MaternalViewMode.deliveryForm:
        content = _buildDeliveryTab(context);
        screenTitle = 'Labor & Delivery';
        showBack = true;
        onBack = () {
          setState(() {
            _currentViewMode = MaternalViewMode.dossier;
          });
        };
        break;

      case MaternalViewMode.pncForm:
        content = _buildPncTab(context);
        screenTitle = 'Postnatal Care (PNC)';
        showBack = true;
        onBack = () {
          setState(() {
            _currentViewMode = MaternalViewMode.dossier;
          });
        };
        break;
    }

    return ResponsiveScaffold(
      title: screenTitle,
      activeWorkspace: HealthCentreWorkspace.maternal,
      onWorkspaceSelected: widget.onNavigate,
      showBack: showBack,
      onBack: onBack,
      body:
          _loading ? const Center(child: CircularProgressIndicator()) : content,
    );
  }

  // -------------------------------------------------------------
  // PREGNANCY EPISODE SUMMARY & RETROSPECTIVE BOOKLET WORKFLOW
  // -------------------------------------------------------------
  Widget _buildEpisodeSummaryView(BuildContext context, PregnancyRecord preg) {
    final brand = Theme.of(context).extension<GSBrandExtension>() ??
        GSBrandExtension.godsway;
    final pt = _findPatient(preg.patientId);
    final motherName = pt?.fullName ?? 'Patient ${preg.patientId}';
    final visits = _ancVisits.where((v) => v.pregnancyId == preg.id).toList()
      ..sort((a, b) => a.visitNumber.compareTo(b.visitNumber));
    final delivery =
        _deliveries.where((d) => d.pregnancyId == preg.id).firstOrNull;
    final pncVisits = _pncVisits.where((p) => p.pregnancyId == preg.id).toList()
      ..sort((a, b) => a.visitDate.compareTo(b.visitDate));
    final linkedNewborn = delivery?.linkedChildId != null
        ? _allPatients.where((p) => p.id == delivery!.linkedChildId).firstOrNull
        : null;

    final motherPncCount = pncVisits.where((p) => p.target == 'MOTHER').length;
    final String dynamicPrimaryLabel;
    final IconData dynamicPrimaryIcon;
    final VoidCallback dynamicPrimaryAction;

    if (delivery != null) {
      if (motherPncCount == 0) {
        dynamicPrimaryLabel = 'Record PNC Visit 1 (Within 48h)';
      } else if (motherPncCount == 1) {
        dynamicPrimaryLabel = 'Record PNC Visit 2 (Day 7)';
      } else if (motherPncCount == 2) {
        dynamicPrimaryLabel = 'Record PNC Visit 3 (6 Weeks)';
      } else {
        dynamicPrimaryLabel =
            'Record Postnatal Care (Visit ${motherPncCount + 1})';
      }
      dynamicPrimaryIcon = Icons.baby_changing_station;
      dynamicPrimaryAction = () {
        setState(() {
          _selectedPncPatient = pt;
          _selectedPregnancy = preg;
          _pncSubTab = 'MOTHER';
          if (motherPncCount == 0) {
            _pncTiming = 'Contact 1: First 24 Hours Postpartum';
          } else if (motherPncCount == 1) {
            _pncTiming = 'Contact 2: Day 3 (48-72h Check)';
          } else if (motherPncCount == 2) {
            _pncTiming = 'Contact 3: Day 7-14 (Week 1-2 Check)';
          } else {
            _pncTiming = 'Contact 4: Week 6 (42 Days - Final / FP)';
          }
          _currentViewMode = MaternalViewMode.pncForm;
        });
      };
    } else {
      final completedContacts = _ancContactCount(preg);
      dynamicPrimaryLabel =
          'Offer Next ANC Contact (Visit ${completedContacts + 1})';
      dynamicPrimaryIcon = Icons.event_note;
      dynamicPrimaryAction = () {
        _offerNextVisit(preg, pt);
      };
    }

    return SharedClientSummary(
      patient: pt ??
          Patient(
            id: preg.patientId,
            fullName: motherName,
            sex: 'Female',
            dateOfBirth: '1995-01-01',
            education: GhanaEducationCodes.none.label,
            occupation: GhanaOccupationCodes.other.label,
            phone: '',
            community: '',
            folderNumber: 'P-${preg.patientId}',
            createdAt: DateTime(1995, 1, 1),
            createdBy: 'maternal-service',
          ),
      moduleTitle: 'Maternal Care • Pregnancy Episode',
      onBackToModuleHome: () {
        setState(() {
          _selectedSummaryPregnancy = null;
          _selectedPregPatient = null;
          _currentViewMode = MaternalViewMode.home;
        });
      },
      primaryAddRecordLabel: dynamicPrimaryLabel,
      primaryAddRecordIcon: dynamicPrimaryIcon,
      onAddRecord: dynamicPrimaryAction,
      secondaryActions: [
        if (delivery == null)
          ClientSummaryAction(
            label: 'Record Labor & Delivery',
            icon: Icons.child_friendly,
            onPressed: () {
              setState(() {
                _selectedDeliveryPatient = pt;
                _selectedPregnancy = preg;
                _prefillDeliveryAncDates(preg);
                _currentViewMode = MaternalViewMode.deliveryForm;
              });
            },
          ),
        ClientSummaryAction(
          label: 'Mother PNC',
          icon: Icons.pregnant_woman,
          onPressed: () {
            setState(() {
              _selectedPncPatient = pt;
              _selectedPregnancy = preg;
              _pncSubTab = 'MOTHER';
              _currentViewMode = MaternalViewMode.pncForm;
            });
          },
        ),
        ClientSummaryAction(
          label: 'Newborn PNC',
          icon: Icons.child_care,
          onPressed: () {
            setState(() {
              _selectedPncPatient = pt;
              _selectedPregnancy = preg;
              _pncSubTab = 'CHILD';
              _currentViewMode = MaternalViewMode.pncForm;
            });
          },
        ),
      ],
      statusBadges: [
        ClientSummaryBadge(
          label: delivery != null ? 'DELIVERED' : 'ACTIVE PREGNANCY',
          color: delivery != null ? Colors.blue : Colors.green,
          icon: delivery != null ? Icons.done_all : Icons.pregnant_woman,
        ),
        ClientSummaryBadge(
          label: preg.isHighRisk ? 'HIGH RISK' : 'ROUTINE',
          color: preg.isHighRisk ? Colors.red : Colors.teal,
          icon: preg.isHighRisk
              ? Icons.warning_amber_rounded
              : Icons.check_circle_outline,
        ),
        if (preg.g6pd != null)
          ClientSummaryBadge(
            label: 'G6PD: ${preg.g6pd!.result ?? preg.g6pd!.status}',
            color: Colors.purple,
            icon: Icons.biotech,
          ),
      ],
      episodeSummarySection: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: _summaryInfoTile(
                  title: 'Obstetric Score',
                  value: preg.obstetricScore,
                  subtitle:
                      'Gravida ${preg.gravida}, Parity ${preg.parity}+${preg.abortions}',
                  icon: Icons.numbers,
                  brand: brand,
                ),
              ),
              const SizedBox(width: GSSpacing.sm),
              Expanded(
                child: _summaryInfoTile(
                  title: 'Gestation',
                  value:
                      preg.gestationWeeks ?? _calculateGestation(preg.lmpDate),
                  subtitle: 'LMP: ${preg.lmpDate}',
                  icon: Icons.calendar_month,
                  brand: brand,
                ),
              ),
            ],
          ),
          const SizedBox(height: GSSpacing.sm),
          Row(
            children: [
              Expanded(
                child: _summaryInfoTile(
                  title: 'Expected Delivery Date',
                  value: preg.eddDate,
                  subtitle: preg.datingMethod,
                  icon: Icons.event,
                  brand: brand,
                ),
              ),
              const SizedBox(width: GSSpacing.sm),
              Expanded(
                child: _summaryInfoTile(
                  title: 'Contacts Completed',
                  value:
                      '${_ancContactCount(preg)} Visit${_ancContactCount(preg) == 1 ? "" : "s"}',
                  subtitle: visits.any((v) => v.isExternalHistory)
                      ? 'Includes booklet visits'
                      : 'Facility encounters',
                  icon: Icons.checklist,
                  brand: brand,
                ),
              ),
            ],
          ),
          if (preg.isHighRisk &&
              preg.highRiskFactors != null &&
              preg.highRiskFactors!.isNotEmpty) ...[
            const SizedBox(height: GSSpacing.sm),
            Container(
              padding: const EdgeInsets.all(GSSpacing.sm),
              decoration: BoxDecoration(
                color: Colors.red.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(brand.cardRadius),
                border: Border.all(color: Colors.red.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.warning, color: Colors.red, size: 20),
                  const SizedBox(width: GSSpacing.xs),
                  Expanded(
                    child: Text(
                      'High Risk Factors: ${preg.highRiskFactors}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Colors.red,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
      historySection: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _sectionHeader(context, 'ANC CONTACT TIMELINE (${visits.length})'),
          const SizedBox(height: GSSpacing.xs),
          if (visits.isEmpty)
            Container(
              padding: const EdgeInsets.all(GSSpacing.md),
              decoration: BoxDecoration(
                color: brand.cardSolid,
                borderRadius: BorderRadius.circular(brand.cardRadius),
                border: Border.all(color: brand.border),
              ),
              child: Text(
                'No ANC follow-up contacts recorded yet. Tap "Add ANC Visit" to record the next contact.',
                style: TextStyle(color: brand.muted, fontSize: 13),
              ),
            )
          else
            ...visits.map((v) => _buildAncVisitTimelineCard(context, v, brand)),
          if (delivery != null) ...[
            const SizedBox(height: GSSpacing.md),
            _sectionHeader(context, 'LABOR & DELIVERY RECORD'),
            const SizedBox(height: GSSpacing.xs),
            _buildDeliverySummaryCard(context, delivery, linkedNewborn, brand),
          ],
          if (pncVisits.isNotEmpty) ...[
            const SizedBox(height: GSSpacing.md),
            _sectionHeader(
              context,
              'POSTNATAL CARE REVIEWS (${pncVisits.length})',
            ),
            const SizedBox(height: GSSpacing.xs),
            ...pncVisits
                .map((pnc) => _buildPncTimelineCard(context, pnc, brand)),
          ],
        ],
      ),
    );
  }

  Widget _summaryInfoTile({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required GSBrandExtension brand,
  }) {
    return Container(
      padding: const EdgeInsets.all(GSSpacing.sm),
      decoration: BoxDecoration(
        color: brand.cardSolid,
        borderRadius: BorderRadius.circular(brand.cardRadius),
        border: Border.all(color: brand.border),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: brand.primary.withValues(alpha: 0.12),
            child: Icon(icon, size: 18, color: brand.primary),
          ),
          const SizedBox(width: GSSpacing.xs),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(fontSize: 11, color: brand.muted),
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  subtitle,
                  style: TextStyle(fontSize: 10, color: brand.muted),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAncVisitTimelineCard(
    BuildContext context,
    AncVisit v,
    GSBrandExtension brand,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: GSSpacing.xs),
      padding: const EdgeInsets.all(GSSpacing.sm),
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
              Text(
                'Visit ${v.visitNumber} • ${HealthOSDatePickerField.formatDate(v.visitDate)}',
                style:
                    const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              ),
              if (v.isExternalHistory)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.amber.shade100,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    'Maternal Record Book (${v.sourceFacility ?? "Booklet"})',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: Colors.amber.shade900,
                    ),
                  ),
                )
              else
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade100,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    'Facility Encounter',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: Colors.blue.shade900,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Gestation: ${v.gestationalAgeWeeks} wks • BP: ${v.systolic ?? "-"}/${v.diastolic ?? "-"} mmHg • Wt: ${v.weightKg != null ? "${v.weightKg}kg" : "-"} • Fundal: ${v.fundalHeightCm != null ? "${v.fundalHeightCm}cm" : "-"} • FHR: ${v.fetalHeartRateBpm ?? "-"}',
            style: TextStyle(fontSize: 12, color: brand.textPrimary),
          ),
          if (v.tetanusDose != null || v.iptpDose != null)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                'Interventions: TT: ${v.tetanusDose ?? "None"} • IPTp: ${v.iptpDose != null ? "Dose ${v.iptpDose}" : "None"} • IFA: ${v.ironFolateGiven ? "Yes" : "No"}',
                style: TextStyle(fontSize: 11, color: brand.muted),
              ),
            ),
          if (v.notes != null && v.notes!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                'Notes: ${v.notes}',
                style: TextStyle(
                  fontSize: 11,
                  fontStyle: FontStyle.italic,
                  color: brand.muted,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildDeliverySummaryCard(
    BuildContext context,
    DeliveryRecord delivery,
    Patient? linkedNewborn,
    GSBrandExtension brand,
  ) {
    return Container(
      padding: const EdgeInsets.all(GSSpacing.sm),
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
              Text(
                'Delivery: ${HealthOSDatePickerField.formatDate(delivery.deliveryDate)} at ${delivery.deliveryTime}',
                style:
                    const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              ),
              StatBadge.status(context, delivery.outcome),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Mode: ${delivery.deliveryMode} • Place: ${delivery.placeOfDelivery} (${delivery.facilityName ?? "Local Facility"})',
            style: const TextStyle(fontSize: 12),
          ),
          Text(
            'Baby: ${delivery.babySex} • Weight: ${delivery.birthWeightKg}kg • APGAR: ${delivery.apgarScore1Min}/10 (1m), ${delivery.apgarScore5Min}/10 (5m)',
            style: const TextStyle(fontSize: 12),
          ),
          Text(
            'Attendant: ${delivery.attendantName ?? delivery.birthAttendantType ?? "Midwife"}',
            style: TextStyle(fontSize: 11, color: brand.muted),
          ),
          if (linkedNewborn != null) ...[
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.green.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: Colors.green.withValues(alpha: 0.3)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.child_care, size: 16, color: Colors.green),
                  const SizedBox(width: 4),
                  Text(
                    'Linked Infant Identity: ${linkedNewborn.fullName} (${linkedNewborn.folderNumber})',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: Colors.green,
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

  Widget _buildPncTimelineCard(
    BuildContext context,
    PncVisit pnc,
    GSBrandExtension brand,
  ) {
    final isMother = pnc.target == 'MOTHER';
    return Container(
      margin: const EdgeInsets.only(bottom: GSSpacing.xs),
      padding: const EdgeInsets.all(GSSpacing.sm),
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
              Text(
                '${isMother ? "Mother" : "Newborn"} Check • ${pnc.timing}',
                style:
                    const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              ),
              Text(
                HealthOSDatePickerField.formatDate(pnc.visitDate),
                style: TextStyle(fontSize: 11, color: brand.muted),
              ),
            ],
          ),
          const SizedBox(height: 4),
          if (isMother)
            Text(
              'BP: ${pnc.maternalSys ?? "-"}/${pnc.maternalDia ?? "-"} • Temp: ${pnc.maternalTemp ?? "-"}°C • Lochia: ${pnc.lochia} • Fundal Involution: ${pnc.fundalInvolution ?? "-"}',
              style: const TextStyle(fontSize: 12),
            )
          else
            Text(
              'Newborn Wt: ${pnc.newbornWeightKg ?? "-"}kg • Temp: ${pnc.newbornTemp ?? "-"}°C • Feeding: ${pnc.feedingStatus ?? "-"} • Jaundice: ${pnc.jaundiceStatus ?? "-"}',
              style: const TextStyle(fontSize: 12),
            ),
          if (pnc.notes != null && pnc.notes!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                'Notes: ${pnc.notes}',
                style: TextStyle(
                  fontSize: 11,
                  fontStyle: FontStyle.italic,
                  color: brand.muted,
                ),
              ),
            ),
        ],
      ),
    );
  }

  // Legacy retrospective-entry sheet retained for existing draft recovery.
  // New maternal record-book entry uses the full-screen A–H workspace above.
  // ignore: unused_element
  Future<void> _showAddRetrospectiveVisitDialog(
    BuildContext context,
    PregnancyRecord preg,
  ) async {
    final worker =
        await HealthCentreLocalStore.instance.workers.getActiveWorker();
    if (worker == null) {
      _showSaveError('Select an active authorised worker first.');
      return;
    }

    final dateCtrl = TextEditingController(
      text: HealthOSDatePickerField.formatDate(DateTime.now()),
    );
    final facCtrl = TextEditingController(
      text: preg.referringFacility ?? 'Maternal Health Clinic',
    );
    final gaCtrl = TextEditingController(text: '16');
    final sysCtrl = TextEditingController(text: '110');
    final diaCtrl = TextEditingController(text: '70');
    final fundalCtrl = TextEditingController(text: '16');
    final wtCtrl = TextEditingController(text: '60');
    final fhrCtrl = TextEditingController(text: '140');
    final notesCtrl = TextEditingController();
    String? ttDose = 'TT1';
    int? iptpDose = 1;
    bool ironFolate = true;

    if (!context.mounted) return;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.only(
            top: GSSpacing.md,
            left: GSSpacing.md,
            right: GSSpacing.md,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + GSSpacing.md,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Record Maternal Health Record Book Visit',
                      style:
                          TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                Text(
                  'Retrospective entry from client booklet. Preserves timeline and visit sequence without falsely inflating local monthly facility statistics.',
                  style:
                      TextStyle(fontSize: 12, color: Theme.of(ctx).hintColor),
                ),
                const SizedBox(height: GSSpacing.md),
                HealthOSDatePickerField(
                  controller: dateCtrl,
                  label: 'Visit Date (Recorded in Booklet) *',
                ),
                const SizedBox(height: GSSpacing.sm),
                TextFormField(
                  controller: facCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Facility Where Visit Occurred *',
                    prefixIcon: Icon(Icons.business, size: 20),
                  ),
                ),
                const SizedBox(height: GSSpacing.sm),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: gaCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Gestation (Weeks) *',
                        ),
                      ),
                    ),
                    const SizedBox(width: GSSpacing.sm),
                    Expanded(
                      child: TextFormField(
                        controller: wtCtrl,
                        keyboardType: TextInputType.number,
                        decoration:
                            const InputDecoration(labelText: 'Weight (kg)'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: GSSpacing.sm),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: sysCtrl,
                        keyboardType: TextInputType.number,
                        decoration:
                            const InputDecoration(labelText: 'BP Systolic'),
                      ),
                    ),
                    const SizedBox(width: GSSpacing.sm),
                    Expanded(
                      child: TextFormField(
                        controller: diaCtrl,
                        keyboardType: TextInputType.number,
                        decoration:
                            const InputDecoration(labelText: 'BP Diastolic'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: GSSpacing.sm),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: fundalCtrl,
                        keyboardType: TextInputType.number,
                        decoration:
                            const InputDecoration(labelText: 'Fundal Ht (cm)'),
                      ),
                    ),
                    const SizedBox(width: GSSpacing.sm),
                    Expanded(
                      child: TextFormField(
                        controller: fhrCtrl,
                        decoration:
                            const InputDecoration(labelText: 'FHR (bpm)'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: GSSpacing.sm),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        isExpanded: true,
                        initialValue: ttDose,
                        decoration:
                            const InputDecoration(labelText: 'Tetanus (TT/Td)'),
                        items: const [
                          DropdownMenuItem(value: 'TT1', child: Text('TT1')),
                          DropdownMenuItem(value: 'TT2', child: Text('TT2')),
                          DropdownMenuItem(value: 'TT3', child: Text('TT3')),
                          DropdownMenuItem(value: 'TT4', child: Text('TT4')),
                          DropdownMenuItem(value: 'TT5', child: Text('TT5')),
                          DropdownMenuItem(
                            value: 'PROTECTED',
                            child: Text('Protected'),
                          ),
                          DropdownMenuItem(
                            value: null,
                            child: Text('None / Not given'),
                          ),
                        ],
                        onChanged: (v) => setModalState(() => ttDose = v),
                      ),
                    ),
                    const SizedBox(width: GSSpacing.sm),
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        isExpanded: true,
                        initialValue: iptpDose,
                        decoration:
                            const InputDecoration(labelText: 'IPTp SP Dose'),
                        items: const [
                          DropdownMenuItem(value: 1, child: Text('IPTp 1')),
                          DropdownMenuItem(value: 2, child: Text('IPTp 2')),
                          DropdownMenuItem(value: 3, child: Text('IPTp 3')),
                          DropdownMenuItem(value: 4, child: Text('IPTp 4')),
                          DropdownMenuItem(value: 5, child: Text('IPTp 5')),
                          DropdownMenuItem(value: null, child: Text('None')),
                        ],
                        onChanged: (v) => setModalState(() => iptpDose = v),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: GSSpacing.sm),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Iron / Folate Provided',
                    style: TextStyle(fontSize: 13),
                  ),
                  value: ironFolate,
                  onChanged: (v) => setModalState(() => ironFolate = v),
                ),
                TextFormField(
                  controller: notesCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Key Findings / Booklet Remarks',
                  ),
                ),
                const SizedBox(height: GSSpacing.md),
                ElevatedButton.icon(
                  onPressed: () async {
                    final pDate = HealthOSDatePickerField.parseDate(
                          dateCtrl.text.trim(),
                        ) ??
                        DateTime.now();
                    final ga = int.tryParse(gaCtrl.text.trim()) ?? 12;
                    final existingVisits = _ancVisits
                        .where((v) => v.pregnancyId == preg.id)
                        .toList();
                    final nextNum = existingVisits.length + 1;

                    final visit = AncVisit(
                      id: 'anc-booklet-${DateTime.now().millisecondsSinceEpoch}',
                      patientId: preg.patientId,
                      pregnancyId: preg.id,
                      visitNumber: nextNum,
                      visitDate: pDate,
                      workerId: worker.id,
                      gestationalAgeWeeks: ga,
                      weightKg: double.tryParse(wtCtrl.text.trim()),
                      systolic: int.tryParse(sysCtrl.text.trim()),
                      diastolic: int.tryParse(diaCtrl.text.trim()),
                      fundalHeightCm: double.tryParse(fundalCtrl.text.trim()),
                      fetalHeartRateBpm: fhrCtrl.text.trim().isNotEmpty
                          ? fhrCtrl.text.trim()
                          : null,
                      tetanusDose: ttDose,
                      iptpDose: iptpDose,
                      ironFolateGiven: ironFolate,
                      isExternalHistory: true,
                      sourceFacility: facCtrl.text.trim().isNotEmpty
                          ? facCtrl.text.trim()
                          : 'External Facility',
                      provenanceSource: 'Maternal Health Record Book',
                      diagnosis: 'Z34.90',
                      notes: notesCtrl.text.trim().isNotEmpty
                          ? 'Maternal Record Book: ${notesCtrl.text.trim()}'
                          : 'Retrospective entry from Maternal Health Record Book',
                    );

                    await HealthCentreLocalStore.instance.maternal
                        .recordAncVisit(visit);
                    await _loadData();
                    if (ctx.mounted) Navigator.pop(ctx);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Retrospective booklet visit added to timeline!',
                          ),
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.check),
                  label: const Text('Save to Pregnancy Timeline'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showLinkNewbornDialog(BuildContext context) async {
    final mother = _selectedPncPatient ??
        (_selectedPregnancy != null
            ? _findPatient(_selectedPregnancy!.patientId)
            : null);
    final motherName = mother?.fullName ?? 'Mother';
    final nameCtrl = TextEditingController(text: 'Baby of $motherName');
    final dobCtrl = TextEditingController(
      text: HealthOSDatePickerField.formatDate(DateTime.now()),
    );
    String babySex = 'Female';
    Patient? selectedExistingInfant;

    final potentialInfants =
        _allPatients.where((p) => p.ageYears <= 1).toList();

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.only(
            top: GSSpacing.md,
            left: GSSpacing.md,
            right: GSSpacing.md,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + GSSpacing.md,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Link or Register Newborn Identity',
                      style:
                          TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                const SizedBox(height: GSSpacing.xs),
                Text(
                  'Postnatal newborn checks require an infant patient record to maintain individual clinical continuity.',
                  style:
                      TextStyle(fontSize: 12, color: Theme.of(ctx).hintColor),
                ),
                const SizedBox(height: GSSpacing.md),
                if (potentialInfants.isNotEmpty) ...[
                  DropdownButtonFormField<Patient>(
                    isExpanded: true,
                    initialValue: selectedExistingInfant,
                    decoration: const InputDecoration(
                      labelText: 'Select Registered Infant',
                      prefixIcon: Icon(Icons.person_search, size: 20),
                    ),
                    items: potentialInfants
                        .map((p) => DropdownMenuItem(
                              value: p,
                              child: Text('${p.fullName} (${p.folderNumber})'),
                            ))
                        .toList(),
                    onChanged: (p) =>
                        setModalState(() => selectedExistingInfant = p),
                  ),
                  const SizedBox(height: GSSpacing.md),
                  const Row(
                    children: [
                      Expanded(child: Divider()),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 8),
                        child: Text(
                          'OR REGISTER NEW INFANT',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Expanded(child: Divider()),
                    ],
                  ),
                  const SizedBox(height: GSSpacing.md),
                ],
                TextFormField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Newborn Full Name *',
                    prefixIcon: Icon(Icons.child_care, size: 20),
                  ),
                ),
                const SizedBox(height: GSSpacing.sm),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        isExpanded: true,
                        initialValue: babySex,
                        decoration: const InputDecoration(labelText: 'Sex *'),
                        items: const [
                          DropdownMenuItem(
                            value: 'Female',
                            child: Text('Female'),
                          ),
                          DropdownMenuItem(value: 'Male', child: Text('Male')),
                        ],
                        onChanged: (v) {
                          if (v != null) setModalState(() => babySex = v);
                        },
                      ),
                    ),
                    const SizedBox(width: GSSpacing.sm),
                    Expanded(
                      child: HealthOSDatePickerField(
                        controller: dobCtrl,
                        label: 'Date of Birth *',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: GSSpacing.md),
                ElevatedButton.icon(
                  onPressed: () async {
                    String infantId;
                    if (selectedExistingInfant != null) {
                      infantId = selectedExistingInfant!.id;
                    } else {
                      final pDob = HealthOSDatePickerField.parseDate(
                            dobCtrl.text.trim(),
                          ) ??
                          DateTime.now();
                      final folderPrefix = mother?.folderNumber ?? 'MCH';
                      final newborn = Patient(
                        id: 'pat-nb-${DateTime.now().millisecondsSinceEpoch}',
                        folderNumber: '$folderPrefix-B1',
                        fullName: nameCtrl.text.trim().isNotEmpty
                            ? nameCtrl.text.trim()
                            : 'Baby of $motherName',
                        sex: babySex,
                        dateOfBirth: pDob.toIso8601String().split('T').first,
                        education: GhanaEducationCodes.none.label,
                        occupation: GhanaOccupationCodes.infantChild.label,
                        phone: mother?.phone ?? '',
                        community: mother?.community ?? '',
                        nhisNumber: mother?.nhisNumber,
                        sponsorType: mother?.sponsorType ?? 'NHIS',
                        createdAt: pDob,
                        createdBy: 'maternal-service',
                      );
                      await HealthCentreLocalStore.instance.patients
                          .registerPatient(newborn);
                      infantId = newborn.id;
                    }

                    setState(() {
                      _linkedChildIdForPnc = infantId;
                      _pncSubTab = 'CHILD';
                    });
                    await _loadData();
                    if (ctx.mounted) Navigator.pop(ctx);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Newborn identity linked! Newborn PNC is now available.',
                          ),
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.check),
                  label: const Text('Link to Postnatal Episode'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // -------------------------------------------------------------
  // MATERNAL CARE MODULE HOME (UNIVERSAL CLINICAL PATTERN)
  // -------------------------------------------------------------
  Widget _buildMaternalHome(BuildContext context) {
    final activeCount = _pregnancies.where((p) => p.status == 'ACTIVE').length;
    final highRiskCount = _pregnancies.where((p) => p.isHighRisk).length;
    final ancCount = _pregnancies.fold<int>(
      0,
      (total, pregnancy) => total + _ancContactCount(pregnancy),
    );
    final delCount = _deliveries.length;
    final pncCount = _pncVisits.length;

    final metrics = [
      ClinicalModuleMetric(
        label: 'Active Pregnancies',
        value: '$activeCount',
        subtitle: 'In antenatal care',
        icon: Icons.pregnant_woman,
        color: Colors.green,
      ),
      ClinicalModuleMetric(
        label: 'High Risk',
        value: '$highRiskCount',
        subtitle: 'Specialised follow-up',
        icon: Icons.warning_amber_rounded,
        color: Colors.red,
      ),
      ClinicalModuleMetric(
        label: 'ANC Contacts',
        value: '$ancCount',
        subtitle: 'Visits recorded',
        icon: Icons.event_note,
        color: Colors.blue,
      ),
      ClinicalModuleMetric(
        label: 'Supervised Deliveries',
        value: '$delCount',
        subtitle: 'Facility & external',
        icon: Icons.child_friendly,
        color: Colors.indigo,
      ),
      ClinicalModuleMetric(
        label: 'PNC Reviews',
        value: '$pncCount',
        subtitle: 'Mother & newborn checks',
        icon: Icons.baby_changing_station,
        color: Colors.teal,
      ),
    ];

    return ClinicalModuleHome(
      moduleKey: 'maternal',
      title: 'Maternal Care & Safe Motherhood',
      subtitle: 'Antenatal care, skilled delivery & postnatal follow-up',
      moduleIcon: Icons.pregnant_woman,
      metrics: metrics,
      searchLabel: 'Search Maternal Client',
      searchHint:
          'Search female client by name, folder number, phone, Ghana Card, NHIS...',
      patientFilter: (p) => p.sex == 'Female' && p.ageYears >= 10,
      patientContextSubtitle: (pt) {
        final preg = _pregnancies
                .where((p) => p.patientId == pt.id && p.status == 'ACTIVE')
                .firstOrNull ??
            _pregnancies.where((p) => p.patientId == pt.id).firstOrNull;
        if (preg != null) {
          final gest = preg.gestationWeeks ?? _calculateGestation(preg.lmpDate);
          return '${preg.obstetricScore} • $gest • EDD: ${preg.eddDate}';
        }
        if (pt.isExternalFacilityPatient) {
          return 'Referred from ${pt.externalFacilityName ?? "External Facility"} • Tap to Record ANC History';
        }
        return 'Eligible for ANC Booking (Unbooked)';
      },
      onSelectPatient: (pt) {
        final preg = _pregnancies
                .where((p) => p.patientId == pt.id && p.status == 'ACTIVE')
                .firstOrNull ??
            _pregnancies.where((p) => p.patientId == pt.id).firstOrNull;
        if (preg != null) {
          _openPregnancySummary(preg, pt);
        } else {
          _startBookingForPatient(pt);
        }
      },
      supportingActions: [
        FilledButton.icon(
          onPressed: _openPatientRegister,
          icon: const Icon(Icons.person_add),
          label: const Text('Register New Client'),
        ),
      ],
    );
  }

  Widget _buildBookingFormView(BuildContext context) {
    final brand = Theme.of(context).extension<GSBrandExtension>() ??
        GSBrandExtension.godsway;

    return ListView(
      padding: const EdgeInsets.all(GSSpacing.md),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: _sectionHeader(
                context,
                'A. ANC BOOKING & DATING',
              ),
            ),
            TextButton.icon(
              onPressed: () => setState(() {
                _currentViewMode = _selectedSummaryPregnancy != null
                    ? MaternalViewMode.dossier
                    : MaternalViewMode.home;
                if (_selectedSummaryPregnancy == null) {
                  _selectedPregPatient = null;
                }
              }),
              icon: const Icon(Icons.arrow_back, size: 16),
              label: const Text('Back to Client List'),
            ),
          ],
        ),
        const SizedBox(height: GSSpacing.sm),
        Container(
          padding: const EdgeInsets.all(GSSpacing.sm),
          decoration: BoxDecoration(
            color: brand.accentGlow,
            borderRadius: BorderRadius.circular(brand.cardRadius),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.note_add_outlined, color: brand.primary),
              const SizedBox(width: GSSpacing.sm),
              Expanded(
                child: Text(
                  'Complete one ANC booking form for this pregnancy episode. Enter referral history and clinical book details below.',
                  style: TextStyle(color: brand.text, height: 1.35),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: GSSpacing.md),
        _sectionHeader(
          context,
          '1. SELECT EXPECTANT MOTHER (ELIGIBILITY: FEMALE 10+)',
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
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PatientSearchField(
                patients: _femalePatients,
                selectedPatient: _selectedPregPatient,
                label: 'Search female patient aged 10+ *',
                onSelected: (p) => setState(() {
                  _selectedPregPatient = p;
                  final rel =
                      p.nextOfKinRelationship?.toLowerCase().trim() ?? '';
                  final isSpouse = rel.contains('spouse') ||
                      rel.contains('husband') ||
                      rel.contains('partner') ||
                      rel.contains('wife');
                  if (isSpouse) {
                    if (_spouseNameCtrl.text.isEmpty &&
                        p.nextOfKinName != null) {
                      _spouseNameCtrl.text = p.nextOfKinName!;
                    }
                    if (_spousePhoneCtrl.text.isEmpty &&
                        p.nextOfKinPhone != null) {
                      _spousePhoneCtrl.text = p.nextOfKinPhone!;
                    }
                  }
                  if (_emergencyNameCtrl.text.isEmpty &&
                      p.nextOfKinName != null) {
                    _emergencyNameCtrl.text = p.nextOfKinName!;
                  }
                  if (_emergencyPhoneCtrl.text.isEmpty &&
                      p.nextOfKinPhone != null) {
                    _emergencyPhoneCtrl.text = p.nextOfKinPhone!;
                  }
                  if (_emergencyRelCtrl.text.isEmpty &&
                      p.nextOfKinRelationship != null) {
                    _emergencyRelCtrl.text = p.nextOfKinRelationship!;
                  }
                  if (_pastPregnanciesList.isEmpty) {
                    _pastPregnanciesList.add(_PastPregnancyFormEntry());
                  }
                }),
              ),
              if (_selectedPregPatient != null) ...[
                const SizedBox(height: GSSpacing.md),
                HealthOsMpiBanner(
                  fullName: _selectedPregPatient!.fullName,
                  mpiId: _selectedPregPatient!.mpiId ??
                      _selectedPregPatient!.folderNumber,
                  age: _selectedPregPatient!.formattedAge,
                  sex: _selectedPregPatient!.sex,
                  address: _selectedPregPatient!.community,
                  phone: _selectedPregPatient!.phone,
                  nhisNumber: _selectedPregPatient!.nhisNumber,
                  sponsorType: _selectedPregPatient!.sponsorType,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: GSSpacing.md),
        _sectionHeader(
            context, '2. PARTNER & EMERGENCY CONTACT DETAILS (BOOKLET P. 3)'),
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
              TextFormField(
                controller: _spouseNameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Spouse / Partner Name',
                  prefixIcon: Icon(Icons.person_outline, size: 20),
                ),
              ),
              const SizedBox(height: GSSpacing.md),
              TextFormField(
                controller: _spousePhoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Spouse Phone Number',
                  prefixIcon: Icon(Icons.phone, size: 20),
                ),
              ),
              const SizedBox(height: GSSpacing.md),
              TextFormField(
                controller: _emergencyNameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Emergency Support Person Name',
                  prefixIcon: Icon(Icons.contact_phone_outlined, size: 20),
                ),
              ),
              const SizedBox(height: GSSpacing.md),
              TextFormField(
                controller: _emergencyPhoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Emergency Contact Phone',
                  prefixIcon: Icon(Icons.phone, size: 20),
                ),
              ),
              const SizedBox(height: GSSpacing.md),
              TextFormField(
                controller: _emergencyRelCtrl,
                decoration: const InputDecoration(
                  labelText: 'Relationship to Client',
                  prefixIcon: Icon(Icons.group_outlined, size: 20),
                  hintText: 'e.g. Sister, Mother, Neighbor',
                ),
              ),
              const SizedBox(height: GSSpacing.md),
              TextFormField(
                controller: _emergencyTransportCtrl,
                decoration: const InputDecoration(
                  labelText: 'Emergency Transport Plan',
                  prefixIcon: Icon(Icons.directions_car_outlined, size: 20),
                  hintText: 'e.g. Community driver / ambulance',
                ),
              ),
              const SizedBox(height: GSSpacing.md),
              const Divider(height: 1),
              const SizedBox(height: GSSpacing.md),
              _buildReferralReportingSection(context, brand),
            ],
          ),
        ),
        const SizedBox(height: GSSpacing.md),
        _sectionHeader(context, '3. OBSTETRIC HISTORY & SCORE (BOOKLET P. 4)'),
        const SizedBox(height: GSSpacing.sm),
        _buildBlockBPregnancyRecords(context, brand),
        const SizedBox(height: GSSpacing.md),
        _sectionHeader(context, '4. GESTATIONAL DATING & EDD CALCULATION'),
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
              _bookingTapChoices(
                label: 'Pregnancy dating method / source *',
                selectedValue: _datingMethod,
                items: const [
                  TapChipItem(
                    value: 'LMP (Naegele Rule)',
                    label: 'LMP (Naegele rule)',
                    icon: Icons.calendar_month_outlined,
                  ),
                  TapChipItem(
                    value: 'Ultrasound Scan',
                    label: 'Ultrasound scan',
                    icon: Icons.radar_outlined,
                  ),
                  TapChipItem(
                    value: 'Fundal Height / Clinical Exam',
                    label: 'Clinical examination',
                    icon: Icons.straighten_outlined,
                  ),
                  TapChipItem(
                    value: 'Client Recall',
                    label: 'Client recall',
                    icon: Icons.record_voice_over_outlined,
                  ),
                ],
                onChanged: (value) => setState(() => _datingMethod = value),
              ),
              const SizedBox(height: GSSpacing.md),
              HealthOSDatePickerField(
                controller: _lmpCtrl,
                label: 'Last Menstrual Period (LMP) Date (DD-MM-YYYY)',
                prefixIcon: Icons.calendar_today,
                helperText:
                    'Standard Naegele rule: EDD = LMP + 280 days (40 weeks)',
                lastDate: DateTime.now(),
                onDateSelected: (d) =>
                    _onLmpChanged(HealthOSDatePickerField.formatDate(d)),
              ),
              const SizedBox(height: GSSpacing.md),
              HealthOSDatePickerField(
                controller: _eddCtrl,
                label: 'Expected Delivery Date (EDD) *',
                isRequired: true,
                prefixIcon: Icons.event_available,
                onDateSelected: (d) =>
                    _onEddChanged(HealthOSDatePickerField.formatDate(d)),
              ),
              const SizedBox(height: GSSpacing.xs),
              if (_eddOverridden)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.amber.shade100,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: Colors.amber.shade400),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '⚠️ Manual Override Active (Calculated from LMP: $_calculatedEdd)',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: Colors.amber.shade900,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: _resetToCalculatedEdd,
                        child: const Text(
                          'Reset',
                          style: TextStyle(fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: GSSpacing.md),
              TextFormField(
                readOnly: true,
                decoration: InputDecoration(
                  labelText: 'Calculated Gestational Age',
                  prefixIcon: const Icon(Icons.timer, size: 20),
                  hintText: _gestationWeeks,
                ),
                controller: TextEditingController(text: _gestationWeeks),
              ),
              const SizedBox(height: GSSpacing.md),
              TextFormField(
                controller: _bookingHeightCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Height (cm or m)',
                  prefixIcon: Icon(Icons.height, size: 20),
                  hintText: 'e.g. 162 cm or 1.62 m',
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: GSSpacing.md),
              TextFormField(
                controller: _bookingWeightCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Booking Weight (<12w) (kg)',
                  prefixIcon: Icon(Icons.monitor_weight_outlined, size: 20),
                  hintText: 'e.g. 62.5',
                ),
                onChanged: (_) => setState(() {}),
              ),
              HealthOsBmiCard(
                weightKg: double.tryParse(_bookingWeightCtrl.text),
                height: double.tryParse(_bookingHeightCtrl.text),
                labelPrefix: 'Calculated Booking BMI',
              ),
              const SizedBox(height: GSSpacing.md),
              TextFormField(
                controller: _priorContraceptionCtrl,
                decoration: const InputDecoration(
                  labelText: 'Prior Contraception Method',
                  prefixIcon: Icon(Icons.medication_outlined, size: 20),
                  hintText: 'e.g. Implants, Depo, None',
                ),
              ),
              const SizedBox(height: GSSpacing.md),
              HealthOSDatePickerField(
                controller: _contraceptionStoppedCtrl,
                label: 'Date Method Stopped',
                prefixIcon: Icons.event,
                lastDate: DateTime.now(),
              ),
            ],
          ),
        ),
        const SizedBox(height: GSSpacing.md),
        _sectionHeader(
          context,
          '5. HEALTH HISTORY, SOCIAL RISK FACTORS & INFANT FEEDING (BOOKLET P. 5)',
        ),
        const SizedBox(height: GSSpacing.sm),
        _buildBlockCHealthHistory(context, brand),
        const SizedBox(height: GSSpacing.md),
        _sectionHeader(
          context,
          '6. PHYSICAL EXAMINATION AT FIRST VISIT & BOOKING VITALS (BOOKLET P. 5)',
        ),
        const SizedBox(height: GSSpacing.sm),
        _buildBlockCPhysicalExam(context, brand),
        const SizedBox(height: GSSpacing.md),
        _sectionHeader(
          context,
          '7. BASELINE LABS & SCREENING (ALL OPTIONAL / DEFERRABLE) (BOOKLET P. 6 & REGISTER R1/R2)',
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
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Baseline investigations support completion states (Completed, Pending, Deferred). None are mandatory to register.',
                style: TextStyle(fontSize: 12, color: brand.muted),
              ),
              const SizedBox(height: GSSpacing.sm),
              TextFormField(
                controller: _bookingHbCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Hemoglobin at Registration (Hb g/dL)',
                  prefixIcon: Icon(Icons.bloodtype, size: 20),
                  hintText: 'e.g. 11.5',
                ),
              ),
              const SizedBox(height: GSSpacing.md),
              _bookingTapChoices(
                label: 'ABO blood group',
                selectedValue: _bookingBloodGroup,
                items: const [
                  TapChipItem(value: 'O', label: 'O'),
                  TapChipItem(value: 'A', label: 'A'),
                  TapChipItem(value: 'B', label: 'B'),
                  TapChipItem(value: 'AB', label: 'AB'),
                  TapChipItem(value: 'NOT_DONE', label: 'Deferred'),
                ],
                onChanged: (value) =>
                    setState(() => _bookingBloodGroup = value),
              ),
              const SizedBox(height: GSSpacing.md),
              _bookingTapChoices(
                label: 'Rhesus (Rh)',
                selectedValue: _bookingRh,
                items: const [
                  TapChipItem(value: 'Positive', label: 'Rh positive (+)'),
                  TapChipItem(value: 'Negative', label: 'Rh negative (-)'),
                  TapChipItem(value: 'NOT_DONE', label: 'Deferred'),
                ],
                onChanged: (value) => setState(() => _bookingRh = value),
              ),
              const SizedBox(height: GSSpacing.md),
              _bookingTapChoices(
                label: 'Sickling status',
                selectedValue: _bookingSickling,
                items: const [
                  TapChipItem(value: 'Negative', label: 'Negative (-)'),
                  TapChipItem(value: 'Positive', label: 'Positive (+)'),
                  TapChipItem(value: 'NOT_DONE', label: 'Deferred'),
                ],
                onChanged: (value) => setState(() => _bookingSickling = value),
              ),
              const SizedBox(height: GSSpacing.md),
              _bookingTapChoices(
                label: 'Hb genotype',
                selectedValue: _bookingGenotype,
                items: const [
                  TapChipItem(value: 'AA', label: 'AA'),
                  TapChipItem(value: 'AS', label: 'AS (trait)'),
                  TapChipItem(value: 'SS', label: 'SS (disease)'),
                  TapChipItem(value: 'AC', label: 'AC'),
                  TapChipItem(value: 'SC', label: 'SC'),
                  TapChipItem(value: 'NOT_DONE', label: 'Deferred'),
                ],
                onChanged: (value) => setState(() => _bookingGenotype = value),
              ),
              const SizedBox(height: GSSpacing.md),
              _bookingTapChoices(
                label: 'Hepatitis B surface antigen (HBsAg)',
                selectedValue: _bookingHbsAg,
                items: const [
                  TapChipItem(
                    value: 'NON_REACTIVE',
                    label: 'Non-reactive (negative)',
                  ),
                  TapChipItem(value: 'REACTIVE', label: 'Reactive (positive)'),
                  TapChipItem(value: 'NOT_DONE', label: 'Deferred'),
                ],
                onChanged: (value) => setState(() => _bookingHbsAg = value),
              ),
              const SizedBox(height: GSSpacing.md),
              _bookingTapChoices(
                label: 'Syphilis (VDRL / RDT)',
                selectedValue: _bookingVdrl,
                items: const [
                  TapChipItem(
                    value: 'NON_REACTIVE',
                    label: 'Non-reactive (negative)',
                  ),
                  TapChipItem(value: 'REACTIVE', label: 'Reactive (positive)'),
                  TapChipItem(value: 'NOT_DONE', label: 'Deferred'),
                ],
                onChanged: (value) {
                  setState(() {
                    _bookingVdrl = value;
                    if (value != 'REACTIVE') {
                      _bookingSyphilisTreatment = null;
                    }
                  });
                },
              ),
              if (_bookingVdrl == 'REACTIVE') ...[
                const SizedBox(height: GSSpacing.sm),
                Container(
                  padding: const EdgeInsets.all(GSSpacing.sm),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: Colors.red.shade300),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        size: 16,
                        color: Colors.red.shade700,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Syphilis Reactive: Administer Benzathine Penicillin G 2.4 MU IM stat and counsel sexual partner.',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Colors.red.shade900,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: GSSpacing.sm),
                _bookingTapChoices(
                  label: 'Syphilis treatment given *',
                  selectedValue: _bookingSyphilisTreatment,
                  items: const [
                    TapChipItem(value: 'YES', label: 'Yes — penicillin given'),
                    TapChipItem(value: 'NO', label: 'No'),
                    TapChipItem(value: 'NOT_APPLICABLE', label: 'N/A'),
                  ],
                  onChanged: (value) =>
                      setState(() => _bookingSyphilisTreatment = value),
                  forceVertical: true,
                ),
              ],
              const SizedBox(height: GSSpacing.md),
              _bookingTapChoices(
                label: 'HIV at registration (PMTCT)',
                selectedValue: _bookingHivResult,
                items: const [
                  TapChipItem(
                    value: 'NON_REACTIVE',
                    label: 'Non-reactive (negative)',
                  ),
                  TapChipItem(value: 'REACTIVE', label: 'Reactive (positive)'),
                  TapChipItem(value: 'DECLINED', label: 'Declined'),
                  TapChipItem(value: 'NOT_DONE', label: 'Deferred'),
                ],
                onChanged: (value) {
                  setState(() {
                    _bookingHivResult = value;
                    if (value != 'REACTIVE') {
                      _bookingArvTreatment = null;
                    }
                  });
                },
              ),
              if (_bookingHivResult == 'REACTIVE') ...[
                const SizedBox(height: GSSpacing.sm),
                Container(
                  padding: const EdgeInsets.all(GSSpacing.sm),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: Colors.red.shade300),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        size: 16,
                        color: Colors.red.shade700,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'HIV Reactive: Initiate immediate Lifelong ART (PMTCT Option B+) and infant prophylaxis counseling.',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Colors.red.shade900,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: GSSpacing.sm),
                _bookingTapChoices(
                  label: 'ARV treatment started *',
                  selectedValue: _bookingArvTreatment,
                  items: const [
                    TapChipItem(
                        value: 'YES', label: 'Yes — lifelong ART started'),
                    TapChipItem(value: 'NO', label: 'No'),
                    TapChipItem(value: 'NOT_APPLICABLE', label: 'N/A'),
                  ],
                  onChanged: (value) =>
                      setState(() => _bookingArvTreatment = value),
                  forceVertical: true,
                ),
              ] else if (_bookingHivResult == 'NON_REACTIVE') ...[
                const SizedBox(height: GSSpacing.sm),
                Container(
                  padding: const EdgeInsets.all(GSSpacing.sm),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: Colors.blue.shade200),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.info_outline,
                        size: 16,
                        color: Colors.blue.shade800,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'PMTCT Protocol Reminder: Client tested Non-Reactive at booking. Re-testing is scheduled at 34 weeks (or before delivery) to confirm seronegative status.',
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.blue.shade900,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: GSSpacing.md),
              _bookingTapChoices(
                label: 'TB screening completed?',
                selectedValue: _bookingTbScreening,
                items: const [
                  TapChipItem(value: 'YES', label: 'Yes'),
                  TapChipItem(value: 'NO', label: 'No'),
                ],
                onChanged: (value) =>
                    setState(() => _bookingTbScreening = value),
              ),
              const SizedBox(height: GSSpacing.md),
              _bookingTapChoices(
                label: 'TB diagnosed?',
                selectedValue: _bookingTbDiagnosed,
                items: const [
                  TapChipItem(value: 'YES', label: 'Yes'),
                  TapChipItem(value: 'NO', label: 'No'),
                ],
                onChanged: (value) =>
                    setState(() => _bookingTbDiagnosed = value),
              ),
              const SizedBox(height: GSSpacing.md),
              _bookingTapChoices(
                label: 'TB treatment started?',
                selectedValue: _bookingTbTreatment,
                items: const [
                  TapChipItem(value: 'YES', label: 'Yes'),
                  TapChipItem(value: 'NO', label: 'No'),
                ],
                onChanged: (value) =>
                    setState(() => _bookingTbTreatment = value),
              ),
              const SizedBox(height: GSSpacing.md),
              _bookingTapChoices(
                label: 'Urine protein',
                selectedValue: _bookingUrineProtein,
                items: const [
                  TapChipItem(value: 'NIL', label: 'Nil / -'),
                  TapChipItem(value: 'TRACE', label: 'Trace'),
                  TapChipItem(value: '+', label: '+'),
                  TapChipItem(value: '++', label: '++'),
                  TapChipItem(value: '+++', label: '+++'),
                  TapChipItem(value: 'NOT_DONE', label: 'Deferred'),
                ],
                onChanged: (v) => setState(() => _bookingUrineProtein = v),
              ),
              const SizedBox(height: GSSpacing.md),
              _bookingTapChoices(
                label: 'Urine sugar',
                selectedValue: _bookingUrineSugar,
                items: const [
                  TapChipItem(value: 'NIL', label: 'Nil / -'),
                  TapChipItem(value: 'TRACE', label: 'Trace'),
                  TapChipItem(value: '+', label: '+'),
                  TapChipItem(value: '++', label: '++'),
                  TapChipItem(value: '+++', label: '+++'),
                  TapChipItem(value: 'NOT_DONE', label: 'Deferred'),
                ],
                onChanged: (v) => setState(() => _bookingUrineSugar = v),
              ),
              const SizedBox(height: GSSpacing.md),
              _bookingTapChoices(
                label: 'Malaria blood film (BF)',
                selectedValue: _bookingMalariaBf,
                items: const [
                  TapChipItem(value: 'NEGATIVE', label: 'Negative'),
                  TapChipItem(value: 'POSITIVE_1_PLUS', label: 'Positive (+)'),
                  TapChipItem(value: 'POSITIVE_2_PLUS', label: 'Positive (++)'),
                  TapChipItem(
                      value: 'POSITIVE_3_PLUS', label: 'Positive (+++)'),
                  TapChipItem(value: 'NOT_DONE', label: 'Deferred'),
                ],
                onChanged: (v) => setState(() => _bookingMalariaBf = v),
              ),
              const SizedBox(height: GSSpacing.md),
              TextFormField(
                controller: _scanBefore20wCtrl,
                decoration: const InputDecoration(
                  labelText: 'Ultrasound Scan <20 Weeks',
                  prefixIcon: Icon(Icons.radar, size: 20),
                  hintText: 'e.g. 14wks, single viable fetus',
                ),
              ),
              const SizedBox(height: GSSpacing.md),
              TextFormField(
                controller: _scanAfter32wCtrl,
                decoration: const InputDecoration(
                  labelText: 'Ultrasound Scan >32 Weeks',
                  prefixIcon: Icon(Icons.radar, size: 20),
                  hintText: 'e.g. 34wks, cephalic, adequate liquor',
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: GSSpacing.md),
        _sectionHeader(context, '8. DEDICATED G6PD SCREENING INVESTIGATION'),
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
              _bookingTapChoices(
                label: 'G6PD test status *',
                selectedValue: _bookingG6pdStatus,
                items: const [
                  TapChipItem(
                    value: 'NOT_PERFORMED',
                    label: 'Not performed / deferred at booking',
                  ),
                  TapChipItem(
                    value: 'ORDERED_PENDING',
                    label: 'Ordered / specimen pending',
                  ),
                  TapChipItem(
                    value: 'COMPLETED',
                    label: 'Completed with verified result',
                  ),
                  TapChipItem(
                    value: 'DEFERRED',
                    label: 'Deferred to next visit',
                  ),
                  TapChipItem(
                    value: 'NOT_AVAILABLE',
                    label: 'Reagents not available',
                  ),
                ],
                onChanged: (value) =>
                    setState(() => _bookingG6pdStatus = value),
                forceVertical: true,
              ),
              if (_bookingG6pdStatus != 'NOT_PERFORMED') ...[
                const SizedBox(height: GSSpacing.md),
                _bookingTapChoices(
                  label: 'G6PD test method',
                  selectedValue: _bookingG6pdMethod,
                  items: const [
                    TapChipItem(value: 'RDT', label: 'Rapid diagnostic test'),
                    TapChipItem(
                      value: 'FST (Fluorescent Spot Test)',
                      label: 'Fluorescent spot test',
                    ),
                    TapChipItem(
                      value: 'Quantitative Assay',
                      label: 'Quantitative enzymatic assay',
                    ),
                    TapChipItem(
                        value: 'Other', label: 'Other certified method'),
                  ],
                  onChanged: (value) =>
                      setState(() => _bookingG6pdMethod = value),
                  forceVertical: true,
                ),
                const SizedBox(height: GSSpacing.md),
                _bookingTapChoices(
                  label: 'G6PD test result',
                  selectedValue: _bookingG6pdResult,
                  items: const [
                    TapChipItem(value: 'Normal', label: 'No defect / normal'),
                    TapChipItem(
                        value: 'Deficient', label: 'Full defect (<30%)'),
                    TapChipItem(
                      value: 'Intermediate',
                      label: 'Partial defect (30–80%)',
                    ),
                    TapChipItem(
                        value: 'Pending', label: 'Pending confirmation'),
                  ],
                  onChanged: (value) =>
                      setState(() => _bookingG6pdResult = value),
                  forceVertical: true,
                ),
                const SizedBox(height: GSSpacing.md),
                TextFormField(
                  controller: _bookingG6pdRemarksCtrl,
                  decoration: const InputDecoration(
                    labelText: 'G6PD Remarks / Precautions',
                    prefixIcon: Icon(Icons.note_alt_outlined, size: 20),
                    hintText:
                        'e.g. Caution with oxidative medications (sulfa, primaquine)',
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: GSSpacing.md),
        _sectionHeader(context, '9. PREVENTIVE INTERVENTIONS (BOOKLET P. 8)'),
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
              TapChipGroup<String>(
                label: 'Tetanus-Diphtheria (Td / TT) Dose',
                items: const [
                  TapChipItem(value: 'TT1', label: 'Td 1'),
                  TapChipItem(value: 'TT2', label: 'Td 2'),
                  TapChipItem(value: 'TT3', label: 'Td 3'),
                  TapChipItem(value: 'TT4', label: 'Td 4'),
                  TapChipItem(value: 'TT5', label: 'Td 5'),
                  TapChipItem(value: 'PROTECTED', label: '5+ Fully Protected'),
                ],
                selectedValue: _bookingTd,
                onChanged: (v) => setState(() {
                  _bookingTd = v;
                  _td5PlusHistory = (v == 'PROTECTED');
                }),
              ),
              if (_bookingTd == 'TT2') ...[
                const SizedBox(height: GSSpacing.xs),
                Container(
                  padding: const EdgeInsets.all(GSSpacing.sm),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: Colors.blue.shade200),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline,
                          size: 16, color: Colors.blue.shade800),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Client has prior TT1 documented (received in previous contact/pregnancy). Td 2 administered/recorded at registration.',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.blue.shade900,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ] else if (_bookingTd == 'TT3') ...[
                const SizedBox(height: GSSpacing.xs),
                Container(
                  padding: const EdgeInsets.all(GSSpacing.sm),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: Colors.blue.shade200),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline,
                          size: 16, color: Colors.blue.shade800),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Client has prior TT1 & TT2 documented. Td 3 administered/recorded at registration.',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.blue.shade900,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ] else if (_bookingTd == 'TT4') ...[
                const SizedBox(height: GSSpacing.xs),
                Container(
                  padding: const EdgeInsets.all(GSSpacing.sm),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: Colors.blue.shade200),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline,
                          size: 16, color: Colors.blue.shade800),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Client has prior TT1, TT2 & TT3 documented. Td 4 administered/recorded at registration.',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.blue.shade900,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ] else if (_bookingTd == 'TT5' || _bookingTd == 'PROTECTED') ...[
                const SizedBox(height: GSSpacing.xs),
                Container(
                  padding: const EdgeInsets.all(GSSpacing.sm),
                  decoration: BoxDecoration(
                    color: Colors.green.shade50,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: Colors.green.shade200),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.verified,
                          size: 16, color: Colors.green.shade700),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '5+ Doses Documented: Client is fully protected against tetanus for life.',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.green.shade900,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: GSSpacing.md),
              HealthOSDatePickerField(
                controller: _llinDateCtrl,
                label: 'LLIN Net Issued Date',
                prefixIcon: Icons.bed,
                lastDate: DateTime.now(),
              ),
              const SizedBox(height: GSSpacing.md),
              HealthOSDatePickerField(
                controller: _dewormingDateCtrl,
                label: 'Deworming Date (>16w)',
                prefixIcon: Icons.medication,
                lastDate: DateTime.now(),
              ),
              const SizedBox(height: GSSpacing.md),
              _bookingTapChoices(
                label: 'Iron & folic acid (IFA) dispensed at booking?',
                helperText:
                    'Routine prophylaxis against maternal anaemia (30-day supply).',
                selectedValue: (_bookingIronFolate ?? true) ? 'YES' : 'NO',
                items: const [
                  TapChipItem(value: 'YES', label: 'Yes'),
                  TapChipItem(value: 'NO', label: 'No'),
                ],
                onChanged: (value) =>
                    setState(() => _bookingIronFolate = value == 'YES'),
              ),
            ],
          ),
        ),
        const SizedBox(height: GSSpacing.md),
        _sectionHeader(
          context,
          '10. HIGH-RISK STRATIFICATION & NEXT APPOINTMENT',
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
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _bookingTapChoices(
                label: 'Flag as high-risk pregnancy?',
                helperText:
                    'Highlights maternal vulnerability in the ANC register and alerts the referral hospital.',
                selectedValue: _isHighRisk ? 'YES' : 'NO',
                items: const [
                  TapChipItem(value: 'NO', label: 'No'),
                  TapChipItem(value: 'YES', label: 'Yes'),
                ],
                onChanged: (value) =>
                    setState(() => _isHighRisk = value == 'YES'),
              ),
              if (_isHighRisk) ...[
                const SizedBox(height: GSSpacing.sm),
                TextFormField(
                  controller: _highRiskNotesCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Specify High-Risk Factors *',
                    hintText:
                        'e.g. Previous C-Section, Pre-eclampsia, Severe Anemia, Twin Gestation, Adolescent',
                    prefixIcon: Icon(
                      Icons.warning,
                      size: 20,
                      color: Colors.orange,
                    ),
                  ),
                ),
                const SizedBox(height: GSSpacing.md),
              ],
              HealthOSDatePickerField(
                controller: _nextVisitDateCtrl,
                label: 'Next Antenatal Appointment Date (DD-MM-YYYY)',
                prefixIcon: Icons.calendar_month,
                firstDate: DateTime.now(),
              ),
              const SizedBox(height: GSSpacing.lg),
              SizedBox(
                height: 48,
                child: ElevatedButton.icon(
                  onPressed:
                      _selectedPregPatient == null ? null : _savePregnancy,
                  icon: const Icon(Icons.pregnant_woman),
                  label: const Text(
                    'Register Pregnancy in ANC Register',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _bookingTapChoices({
    required String label,
    required String? selectedValue,
    required List<TapChipItem<String>> items,
    required ValueChanged<String> onChanged,
    String? helperText,
    bool forceVertical = false,
  }) =>
      TapChipGroup<String>(
        label: label,
        helperText: helperText,
        items: items,
        selectedValue: selectedValue,
        onChanged: (value) {
          if (value != null) onChanged(value);
        },
        forceVertical: forceVertical,
      );

  Widget _buildToggleRow({
    required String label,
    required bool isYes,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w500,
                color: Color(0xFF1E293B),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildTapPill(
                label: 'No',
                isSelected: !isYes,
                selectedColor: const Color(0xFF64748B),
                onTap: () => onChanged(false),
              ),
              const SizedBox(width: 4),
              _buildTapPill(
                label: 'Yes',
                isSelected: isYes,
                selectedColor: const Color(0xFFE11D48),
                onTap: () => onChanged(true),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTapPill({
    required String label,
    required bool isSelected,
    required Color selectedColor,
    required VoidCallback onTap,
  }) {
    return Material(
      color: isSelected ? selectedColor : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(6),
        side: BorderSide(
          color: isSelected ? selectedColor : const Color(0xFFCBD5E1),
          width: isSelected ? 1.5 : 1,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
              color: isSelected ? Colors.white : const Color(0xFF334155),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNormalAbnormalRow({
    required String label,
    required String value,
    required ValueChanged<String> onChanged,
    required TextEditingController detailCtrl,
    String? hint,
  }) {
    final isAbnormal = value == 'Abnormal';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1E293B),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildTapPill(
                    label: 'Normal',
                    isSelected: !isAbnormal,
                    selectedColor: const Color(0xFF16A34A),
                    onTap: () {
                      detailCtrl.clear();
                      onChanged('Normal');
                    },
                  ),
                  const SizedBox(width: 4),
                  _buildTapPill(
                    label: 'Abnormal',
                    isSelected: isAbnormal,
                    selectedColor: const Color(0xFFE11D48),
                    onTap: () => onChanged('Abnormal'),
                  ),
                ],
              ),
            ],
          ),
          if (isAbnormal) ...[
            const SizedBox(height: 6),
            TextFormField(
              controller: detailCtrl,
              maxLines: 2,
              decoration: InputDecoration(
                hintText: hint ?? 'Describe abnormal findings in detail...',
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(6),
                  borderSide: const BorderSide(color: Color(0xFFE11D48)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(6),
                  borderSide: const BorderSide(color: Color(0xFFFDA4AF)),
                ),
                fillColor: const Color(0xFFFFF1F2),
                filled: true,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildReferralReportingSection(
      BuildContext context, GSBrandExtension brand) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _bookingTapChoices(
          label:
              'Client referred / transferred from another facility? (Reporting only)',
          helperText:
              'Record prior facility name and visit count if transferred in, for reporting accuracy without creating phantom local visits.',
          selectedValue: _isReferredPregnancy ? 'YES' : 'NO',
          items: const [
            TapChipItem(value: 'NO', label: 'No'),
            TapChipItem(value: 'YES', label: 'Yes'),
          ],
          onChanged: (value) =>
              setState(() => _isReferredPregnancy = value == 'YES'),
        ),
        if (_isReferredPregnancy) ...[
          const SizedBox(height: GSSpacing.sm),
          TextFormField(
            controller: _referringFacilityCtrl,
            decoration: const InputDecoration(
              labelText: 'Referring Facility Name *',
              prefixIcon: Icon(Icons.local_hospital_outlined, size: 20),
              hintText: 'e.g. Kokofu Health Centre',
            ),
          ),
          const SizedBox(height: GSSpacing.md),
          TextFormField(
            initialValue: _priorFacilityVisits?.toString() ?? '',
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Previous ANC Visit Count at Referring Facility *',
              prefixIcon: Icon(Icons.format_list_numbered, size: 20),
              hintText: 'e.g. 4 (First visit here will be Local Visit #1)',
            ),
            onChanged: (v) =>
                setState(() => _priorFacilityVisits = int.tryParse(v)),
          ),
        ],
      ],
    );
  }

  Widget _buildSubformCard({
    required BuildContext context,
    required String title,
    required IconData icon,
    required List<Widget> children,
    bool initiallyExpanded = false,
    Widget? trailingBadge,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: GSSpacing.sm),
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: const BorderSide(color: Color(0xFFCBD5E1)),
        ),
        clipBehavior: Clip.antiAlias,
        child: Container(
          decoration: const BoxDecoration(
            border: Border(
              left: BorderSide(color: Color(0xFFF97316), width: 3.5),
            ),
          ),
          child: Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              initiallyExpanded: initiallyExpanded,
              tilePadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
              leading: Icon(icon, size: 20, color: const Color(0xFF0F172A)),
              title: Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: Color(0xFF0F172A),
                ),
              ),
              trailing: trailingBadge,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: children,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTapChoiceGroup({
    required String label,
    required String? selectedValue,
    required List<String> options,
    required ValueChanged<String?> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Color(0xFF1E293B),
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final opt in options)
              _buildTapPill(
                label: opt,
                isSelected: selectedValue == opt,
                selectedColor: const Color(0xFF0F172A),
                onTap: () {
                  onChanged(selectedValue == opt ? null : opt);
                },
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildPreviousPregnancyItem(int index, GSBrandExtension brand) {
    final entry = _pastPregnanciesList[index];

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: const Color(0xFFF8FAFC),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: const BorderSide(color: Color(0xFFE2E8F0)),
        ),
        clipBehavior: Clip.antiAlias,
        child: ExpansionTile(
          initiallyExpanded: true,
          title: Text(
            'Previous pregnancy ${index + 1}',
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14,
              color: Color(0xFF0F172A),
            ),
          ),
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  HealthOSDatePickerField(
                    controller: entry.deliveryDateCtrl,
                    label: 'Date of Delivery / Pregnancy Loss (DD-MM-YYYY)',
                    prefixIcon: Icons.calendar_today,
                    lastDate: DateTime.now(),
                  ),
                  const SizedBox(height: 12),
                  _buildTapChoiceGroup(
                    label: 'Place of Birth',
                    selectedValue: entry.placeBirth,
                    options: const [
                      'Hospital',
                      'HC',
                      'MH',
                      'CHPS',
                      'Home',
                      'Other'
                    ],
                    onChanged: (val) => setState(() => entry.placeBirth = val),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: entry.problemsCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Problems during Pregnancy',
                      hintText: 'e.g. Pre-eclampsia, None',
                      prefixIcon: Icon(Icons.report_problem_outlined, size: 18),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: entry.gestationalAgeCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Gestational Age at Birth',
                      hintText: 'e.g. 38 weeks, Term',
                      prefixIcon: Icon(Icons.timer_outlined, size: 18),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildTapChoiceGroup(
                    label: 'Mode of Delivery',
                    selectedValue: entry.modeDelivery,
                    options: const ['SVD', 'AVD', 'CS'],
                    onChanged: (val) =>
                        setState(() => entry.modeDelivery = val),
                  ),
                  const SizedBox(height: 12),
                  _buildTapChoiceGroup(
                    label: 'Outcome of Delivery',
                    selectedValue: entry.outcome,
                    options: const ['Live Birth', 'Still Birth', 'Miscarriage'],
                    onChanged: (val) => setState(() => entry.outcome = val),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: entry.complicationsCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Labour / Postpartum Complications',
                      hintText: 'e.g. PPH, Retained placenta, None',
                      prefixIcon: Icon(Icons.healing_outlined, size: 18),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildTapChoiceGroup(
                    label: 'Child: Sex',
                    selectedValue: entry.childSex,
                    options: const ['Male', 'Female'],
                    onChanged: (val) => setState(() => entry.childSex = val),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: entry.birthWeightCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Child: Birth Weight kg',
                      hintText: 'e.g. 3.2',
                      prefixIcon: Icon(Icons.monitor_weight_outlined, size: 18),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildTapChoiceGroup(
                    label: 'Child: Child’s Present Health',
                    selectedValue: entry.childHealth,
                    options: const ['Good', 'Poor', 'Died'],
                    onChanged: (val) => setState(() => entry.childHealth = val),
                  ),
                  const SizedBox(height: 12),
                  _buildTapChoiceGroup(
                    label: 'If miscarriage, type',
                    selectedValue: entry.miscarriageType,
                    options: const ['Spontaneous', 'Induced', 'Unknown'],
                    onChanged: (val) =>
                        setState(() => entry.miscarriageType = val),
                  ),
                  if (_pastPregnanciesList.length > 1) ...[
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        style:
                            TextButton.styleFrom(foregroundColor: Colors.red),
                        onPressed: () {
                          setState(() {
                            final removed =
                                _pastPregnanciesList.removeAt(index);
                            removed.dispose();
                          });
                        },
                        icon: const Icon(Icons.delete_outline, size: 16),
                        label: const Text('Remove this entry'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBlockBPregnancyRecords(
    BuildContext context,
    GSBrandExtension brand,
  ) {
    final primigravida = _isPrimigravida();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Sub-block 1: Pregnancy counts
        _buildSubformCard(
          context: context,
          title: 'Pregnancy counts',
          icon: Icons.format_list_numbered,
          initiallyExpanded: true,
          children: [
            TextFormField(
              initialValue: _gravida?.toString() ?? '',
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'No. of Pregnancies (Gravida, including current) *',
                prefixIcon: Icon(Icons.pregnant_woman, size: 20),
              ),
              onChanged: (v) => setState(() => _gravida = int.tryParse(v)),
            ),
            const SizedBox(height: GSSpacing.md),
            TextFormField(
              initialValue: _parity?.toString() ?? '',
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'No. of Births (Parity, viable deliveries >=28w) *',
                prefixIcon: Icon(Icons.child_friendly, size: 20),
              ),
              onChanged: (v) => setState(() => _parity = int.tryParse(v)),
            ),
            const SizedBox(height: GSSpacing.md),
            TextFormField(
              initialValue: _spontaneousAbortions?.toString() ?? '',
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'No. of Abortions (Spontaneous)',
                prefixIcon: Icon(Icons.remove_circle_outline, size: 18),
              ),
              onChanged: (v) => setState(() {
                _spontaneousAbortions = int.tryParse(v);
                _abortions =
                    (_spontaneousAbortions ?? 0) + (_inducedAbortions ?? 0);
              }),
            ),
            const SizedBox(height: GSSpacing.md),
            TextFormField(
              initialValue: _inducedAbortions?.toString() ?? '',
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'No. of Abortions (Induced)',
                prefixIcon: Icon(Icons.remove_circle, size: 18),
              ),
              onChanged: (v) => setState(() {
                _inducedAbortions = int.tryParse(v);
                _abortions =
                    (_spontaneousAbortions ?? 0) + (_inducedAbortions ?? 0);
              }),
            ),
            const SizedBox(height: GSSpacing.md),
            TextFormField(
              initialValue: _livingChildren?.toString() ?? '',
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Living Children',
                prefixIcon: Icon(Icons.people_alt_outlined, size: 20),
                hintText: 'Number of living children',
              ),
              onChanged: (v) =>
                  setState(() => _livingChildren = int.tryParse(v)),
            ),
            const SizedBox(height: GSSpacing.md),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 8,
              ),
              decoration: BoxDecoration(
                color: brand.accentGlow,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                _gravida == null || _parity == null
                    ? 'Compiled obstetric score: record gravida and parity'
                    : 'Compiled Obstetric Score: G$_gravida P$_parity+${_abortions ?? ((_spontaneousAbortions ?? 0) + (_inducedAbortions ?? 0))} (${_livingChildren ?? 0} living)',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: brand.primary,
                ),
              ),
            ),
          ],
        ),

        // Sub-block 2: Previous pregnancies (including miscarriages)
        _buildSubformCard(
          context: context,
          title: 'Previous pregnancies (including miscarriages)',
          icon: Icons.history_edu,
          initiallyExpanded: !primigravida && _pastPregnanciesList.isNotEmpty,
          trailingBadge: primigravida
              ? Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFDCFCE7),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFF86EFAC)),
                  ),
                  child: const Text(
                    'Primigravida',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF166534),
                    ),
                  ),
                )
              : null,
          children: [
            if (primigravida) ...[
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0FDF4),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFBBF7D0)),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.info_outline,
                        color: Color(0xFF16A34A), size: 18),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Primigravida (First pregnancy) — Previous pregnancies do not include current pregnancy. Only document if client had prior deliveries or losses.',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF166534),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const Text(
              'Enter one previous pregnancy or pregnancy loss at a time. Add another only when needed. Include current pregnancy in total pregnancies above.',
              style: TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
            ),
            const SizedBox(height: 12),
            for (var i = 0; i < _pastPregnanciesList.length; i++) ...[
              _buildPreviousPregnancyItem(i, brand),
              const SizedBox(height: 12),
            ],
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              onPressed: () {
                setState(() {
                  _pastPregnanciesList.add(_PastPregnancyFormEntry());
                });
              },
              child: const Text('Add another entry'),
            ),
          ],
        ),

        // Sub-block 3: Major risk factors
        _buildSubformCard(
          context: context,
          title: 'Major risk factors',
          icon: Icons.warning_amber_rounded,
          initiallyExpanded: _majorRiskFactors.isNotEmpty,
          children: [
            const Text(
              'Tick applicable major risk factors below:',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: Color(0xFF64748B),
              ),
            ),
            const SizedBox(height: 10),
            for (final option in _majorRiskFactorOptions)
              Builder(
                builder: (context) {
                  final isChecked = _majorRiskFactors.contains(option);
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    decoration: BoxDecoration(
                      color: isChecked ? const Color(0xFFFFF1F2) : Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: isChecked
                            ? const Color(0xFFE11D48)
                            : const Color(0xFFCBD5E1),
                        width: isChecked ? 1.5 : 1.0,
                      ),
                    ),
                    child: InkWell(
                      onTap: () {
                        setState(() {
                          if (isChecked) {
                            _majorRiskFactors.remove(option);
                            if (option == 'Other (specify)') {
                              _majorRiskOtherCtrl.clear();
                            }
                          } else {
                            _majorRiskFactors.add(option);
                            _isHighRisk = true;
                            if (!_highRiskNotesCtrl.text.contains(option)) {
                              final current = _highRiskNotesCtrl.text.trim();
                              _highRiskNotesCtrl.text = current.isEmpty
                                  ? option
                                  : '$current, $option';
                            }
                          }
                        });
                      },
                      borderRadius: BorderRadius.circular(8),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 24,
                              height: 24,
                              child: Checkbox(
                                value: isChecked,
                                activeColor: const Color(0xFFE11D48),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                onChanged: (checked) {
                                  setState(() {
                                    if (checked == true) {
                                      _majorRiskFactors.add(option);
                                      _isHighRisk = true;
                                      if (!_highRiskNotesCtrl.text
                                          .contains(option)) {
                                        final current =
                                            _highRiskNotesCtrl.text.trim();
                                        _highRiskNotesCtrl.text =
                                            current.isEmpty
                                                ? option
                                                : '$current, $option';
                                      }
                                    } else {
                                      _majorRiskFactors.remove(option);
                                      if (option == 'Other (specify)') {
                                        _majorRiskOtherCtrl.clear();
                                      }
                                    }
                                  });
                                },
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                option,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: isChecked
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: isChecked
                                      ? const Color(0xFF9F1239)
                                      : const Color(0xFF0F172A),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            if (_majorRiskFactors.contains('Other (specify)')) ...[
              const SizedBox(height: 6),
              TextFormField(
                controller: _majorRiskOtherCtrl,
                decoration: const InputDecoration(
                  labelText: 'Other (specify)',
                  hintText:
                      'Enter other major obstetric or surgical risk factors',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _buildBlockCHealthHistory(
      BuildContext context, GSBrandExtension brand) {
    final isPrimigravida = (_gravida ?? 1) <= 1 && (_parity ?? 0) == 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. Infant Feeding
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
                children: [
                  const Icon(Icons.baby_changing_station,
                      size: 20, color: Color(0xFF1D4ED8)),
                  const SizedBox(width: 8),
                  const Text(
                    'Infant Feeding (Last Child)',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  if (isPrimigravida) ...[
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFFDCFCE7),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFF86EFAC)),
                      ),
                      child: const Text(
                        'Primigravida',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF166534),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              if (isPrimigravida) ...[
                const SizedBox(height: 8),
                const Text(
                  'First pregnancy — Infant feeding history will apply to subsequent pregnancies. You may leave this section blank or record intentions.',
                  style: TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
                ),
              ],
              const SizedBox(height: GSSpacing.md),
              _buildToggleRow(
                label: 'Did you breastfeed your last child?',
                isYes: _bfLastChild == true,
                onChanged: (val) => setState(() => _bfLastChild = val),
              ),
              if (_bfLastChild == true) ...[
                const SizedBox(height: GSSpacing.sm),
                _buildToggleRow(
                  label: 'Did you exclusively Breastfeed your last child?',
                  isYes: _exclusiveBfLastChild == true,
                  onChanged: (val) =>
                      setState(() => _exclusiveBfLastChild = val),
                ),
                const SizedBox(height: GSSpacing.sm),
                TextFormField(
                  controller: _bfHowLongCtrl,
                  decoration: const InputDecoration(
                    labelText: 'If Yes, how long?',
                    hintText: 'e.g. 6 months',
                    prefixIcon: Icon(Icons.timer_outlined, size: 18),
                  ),
                ),
                const SizedBox(height: GSSpacing.sm),
                TextFormField(
                  controller: _bfReasonLess6mCtrl,
                  decoration: const InputDecoration(
                    labelText: 'If less than 6 months, what was the reason?',
                    hintText: 'e.g. Work resumption, inadequate milk',
                    prefixIcon: Icon(Icons.help_outline, size: 18),
                  ),
                ),
                const SizedBox(height: GSSpacing.sm),
                TextFormField(
                  controller: _bfDurationCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Duration of Breastfeeding',
                    hintText: 'e.g. 18 months, 2 years',
                    prefixIcon: Icon(Icons.schedule, size: 18),
                  ),
                ),
              ] else if (_bfLastChild == false) ...[
                const SizedBox(height: GSSpacing.sm),
                TextFormField(
                  controller: _bfReasonNoBfCtrl,
                  decoration: const InputDecoration(
                    labelText: 'If No, what was the reason?',
                    hintText: 'e.g. Maternal illness, infant death',
                    prefixIcon: Icon(Icons.help_outline, size: 18),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: GSSpacing.md),

        // 2. Medical and Surgical History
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
              const Row(
                children: [
                  Icon(Icons.medical_services_outlined,
                      size: 20, color: Color(0xFF1D4ED8)),
                  SizedBox(width: 8),
                  Text(
                    'Medical and Surgical History',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: GSSpacing.md),
              LayoutBuilder(
                builder: (context, constraints) {
                  final isWide = constraints.maxWidth >= 600;
                  final col1 = [
                    _buildToggleRow(
                      label: 'Hypertension',
                      isYes: _medicalConditions['hypertension'] == true,
                      onChanged: (val) => setState(
                          () => _medicalConditions['hypertension'] = val),
                    ),
                    _buildToggleRow(
                      label: 'Heart disease',
                      isYes: _medicalConditions['heart_disease'] == true,
                      onChanged: (val) => setState(
                          () => _medicalConditions['heart_disease'] = val),
                    ),
                    _buildToggleRow(
                      label: 'Sickle cell disease',
                      isYes: _medicalConditions['sickle_cell'] == true,
                      onChanged: (val) => setState(
                          () => _medicalConditions['sickle_cell'] = val),
                    ),
                    _buildToggleRow(
                      label: 'Diabetes',
                      isYes: _medicalConditions['diabetes'] == true,
                      onChanged: (val) =>
                          setState(() => _medicalConditions['diabetes'] = val),
                    ),
                    _buildToggleRow(
                      label: 'Epilepsy',
                      isYes: _medicalConditions['epilepsy'] == true,
                      onChanged: (val) =>
                          setState(() => _medicalConditions['epilepsy'] = val),
                    ),
                    _buildToggleRow(
                      label: 'Asthma',
                      isYes: _medicalConditions['asthma'] == true,
                      onChanged: (val) =>
                          setState(() => _medicalConditions['asthma'] = val),
                    ),
                    _buildToggleRow(
                      label: 'Allergies (Drug/Food)',
                      isYes: _medicalConditions['allergies'] == true,
                      onChanged: (val) =>
                          setState(() => _medicalConditions['allergies'] = val),
                    ),
                    if (_medicalConditions['allergies'] == true)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: TextFormField(
                          controller: _allergiesDetailCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Allergies details',
                            hintText: 'e.g. Penicillin, Sulfa, Peanuts',
                          ),
                        ),
                      ),
                  ];
                  final col2 = [
                    _buildToggleRow(
                      label: 'Respiratory disease',
                      isYes: _medicalConditions['respiratory_disease'] == true,
                      onChanged: (val) => setState(() =>
                          _medicalConditions['respiratory_disease'] = val),
                    ),
                    _buildToggleRow(
                      label: 'TB',
                      isYes: _medicalConditions['tb'] == true,
                      onChanged: (val) =>
                          setState(() => _medicalConditions['tb'] = val),
                    ),
                    _buildToggleRow(
                      label: 'Mental illness',
                      isYes: _medicalConditions['mental_illness'] == true,
                      onChanged: (val) => setState(
                          () => _medicalConditions['mental_illness'] = val),
                    ),
                    _buildToggleRow(
                      label: 'Medication history',
                      isYes: _medicalConditions['medication_history'] == true,
                      onChanged: (val) => setState(
                          () => _medicalConditions['medication_history'] = val),
                    ),
                    if (_medicalConditions['medication_history'] == true)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: TextFormField(
                          controller: _medicationHistoryDetailCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Current / chronic medications',
                            hintText: 'e.g. Methyldopa, Insulin',
                          ),
                        ),
                      ),
                    _buildToggleRow(
                      label: 'Other condition',
                      isYes: _medicalConditions['other'] == true,
                      onChanged: (val) =>
                          setState(() => _medicalConditions['other'] = val),
                    ),
                    if (_medicalConditions['other'] == true)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: TextFormField(
                          controller: _medicalOtherDetailCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Other medical condition',
                            hintText: 'Specify condition...',
                          ),
                        ),
                      ),
                  ];

                  if (isWide) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: Column(children: col1)),
                        const SizedBox(width: 24),
                        Expanded(child: Column(children: col2)),
                      ],
                    );
                  }
                  return Column(children: [...col1, ...col2]);
                },
              ),
              const SizedBox(height: GSSpacing.sm),
              TextFormField(
                controller: _previousSurgeryCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Previous Surgery (C-Section, Pelvic, Abdominal)',
                  hintText: 'e.g. C-Section (2022), Myomectomy, None',
                  prefixIcon: Icon(Icons.healing, size: 20),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: GSSpacing.md),

        // 3. Social Risk Factors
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
              const Row(
                children: [
                  Icon(Icons.wine_bar_outlined,
                      size: 20, color: Color(0xFF1D4ED8)),
                  SizedBox(width: 8),
                  Text(
                    'Social Risk Factors',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: GSSpacing.md),
              _buildToggleRow(
                label: 'Alcohol consumption',
                isYes: _alcohol,
                onChanged: (val) => setState(() => _alcohol = val),
              ),
              if (_alcohol) ...[
                const SizedBox(height: 6),
                TextFormField(
                  controller: _alcoholDetailCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Alcohol details',
                    hintText: 'e.g. Frequency, quantity, type',
                  ),
                ),
              ],
              const SizedBox(height: GSSpacing.sm),
              _buildToggleRow(
                label: 'Smoking / Tobacco',
                isYes: _smoking,
                onChanged: (val) => setState(() => _smoking = val),
              ),
              if (_smoking) ...[
                const SizedBox(height: 6),
                TextFormField(
                  controller: _smokingDetailCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Smoking details',
                    hintText:
                        'e.g. Sticks per day, exposure to secondhand smoke',
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: GSSpacing.md),

        // 4. Family History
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
              const Row(
                children: [
                  Icon(Icons.family_restroom,
                      size: 20, color: Color(0xFF1D4ED8)),
                  SizedBox(width: 8),
                  Text(
                    'Family History',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: GSSpacing.md),
              LayoutBuilder(
                builder: (context, constraints) {
                  final isWide = constraints.maxWidth >= 600;
                  final col1 = [
                    _buildToggleRow(
                      label: 'Hypertension',
                      isYes: _familyConditions['hypertension'] == true,
                      onChanged: (val) => setState(
                          () => _familyConditions['hypertension'] = val),
                    ),
                    _buildToggleRow(
                      label: 'Heart disease',
                      isYes: _familyConditions['heart_disease'] == true,
                      onChanged: (val) => setState(
                          () => _familyConditions['heart_disease'] = val),
                    ),
                    _buildToggleRow(
                      label: 'Sickle cell disease',
                      isYes: _familyConditions['sickle_cell'] == true,
                      onChanged: (val) => setState(
                          () => _familyConditions['sickle_cell'] = val),
                    ),
                    _buildToggleRow(
                      label: 'Diabetes',
                      isYes: _familyConditions['diabetes'] == true,
                      onChanged: (val) =>
                          setState(() => _familyConditions['diabetes'] = val),
                    ),
                  ];
                  final col2 = [
                    _buildToggleRow(
                      label: 'Multiple pregnancies',
                      isYes: _familyConditions['multiple_pregnancies'] == true,
                      onChanged: (val) => setState(() =>
                          _familyConditions['multiple_pregnancies'] = val),
                    ),
                    _buildToggleRow(
                      label: 'Birth defects',
                      isYes: _familyConditions['birth_defects'] == true,
                      onChanged: (val) => setState(
                          () => _familyConditions['birth_defects'] = val),
                    ),
                    _buildToggleRow(
                      label: 'Mental health disorder',
                      isYes:
                          _familyConditions['mental_health_disorder'] == true,
                      onChanged: (val) => setState(() =>
                          _familyConditions['mental_health_disorder'] = val),
                    ),
                    _buildToggleRow(
                      label: 'Other',
                      isYes: _familyConditions['other'] == true,
                      onChanged: (val) =>
                          setState(() => _familyConditions['other'] = val),
                    ),
                    if (_familyConditions['other'] == true)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: TextFormField(
                          controller: _familyOtherDetailCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Other family condition',
                            hintText: 'Specify condition...',
                          ),
                        ),
                      ),
                  ];

                  if (isWide) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: Column(children: col1)),
                        const SizedBox(width: 24),
                        Expanded(child: Column(children: col2)),
                      ],
                    );
                  }
                  return Column(children: [...col1, ...col2]);
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBlockCPhysicalExam(
      BuildContext context, GSBrandExtension brand) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. Physical Examination at First Visit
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
              const Row(
                children: [
                  Icon(Icons.health_and_safety_outlined,
                      size: 20, color: Color(0xFF1D4ED8)),
                  SizedBox(width: 8),
                  Text(
                    'Physical Examination at First Visit',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: GSSpacing.sm),
              _buildNormalAbnormalRow(
                label: 'General condition',
                value: _physicalExamFindings['general_condition'] ?? 'Normal',
                onChanged: (v) => setState(
                    () => _physicalExamFindings['general_condition'] = v),
                detailCtrl: _physicalExamDetails['general_condition']!,
                hint:
                    'Describe general condition abnormality (e.g. pallor, jaundice, distress)...',
              ),
              const Divider(height: 1),
              _buildNormalAbnormalRow(
                label: 'Face',
                value: _physicalExamFindings['face'] ?? 'Normal',
                onChanged: (v) =>
                    setState(() => _physicalExamFindings['face'] = v),
                detailCtrl: _physicalExamDetails['face']!,
                hint:
                    'Describe facial abnormality (e.g. facial puffiness, chloasma)...',
              ),
              const Divider(height: 1),
              _buildNormalAbnormalRow(
                label: 'Head & Neck',
                value: _physicalExamFindings['head_neck'] ?? 'Normal',
                onChanged: (v) =>
                    setState(() => _physicalExamFindings['head_neck'] = v),
                detailCtrl: _physicalExamDetails['head_neck']!,
                hint:
                    'Describe head & neck abnormality (e.g. goitre, lymphadenopathy)...',
              ),
              const Divider(height: 1),
              _buildNormalAbnormalRow(
                label: 'Breasts',
                value: _physicalExamFindings['breasts'] ?? 'Normal',
                onChanged: (v) =>
                    setState(() => _physicalExamFindings['breasts'] = v),
                detailCtrl: _physicalExamDetails['breasts']!,
                hint:
                    'Describe breast abnormality (e.g. inverted nipple, palpable lump)...',
              ),
              const Divider(height: 1),
              _buildNormalAbnormalRow(
                label: 'Abdomen',
                value: _physicalExamFindings['abdomen'] ?? 'Normal',
                onChanged: (v) =>
                    setState(() => _physicalExamFindings['abdomen'] = v),
                detailCtrl: _physicalExamDetails['abdomen']!,
                hint:
                    'Describe abdominal abnormality (e.g. surgical scar, tenderness, organomegaly)...',
              ),
              const Divider(height: 1),
              _buildNormalAbnormalRow(
                label: 'Heart',
                value: _physicalExamFindings['heart'] ?? 'Normal',
                onChanged: (v) =>
                    setState(() => _physicalExamFindings['heart'] = v),
                detailCtrl: _physicalExamDetails['heart']!,
                hint:
                    'Describe cardiovascular abnormality (e.g. murmur, gallop)...',
              ),
              const Divider(height: 1),
              _buildNormalAbnormalRow(
                label: 'Lung',
                value: _physicalExamFindings['lung'] ?? 'Normal',
                onChanged: (v) =>
                    setState(() => _physicalExamFindings['lung'] = v),
                detailCtrl: _physicalExamDetails['lung']!,
                hint:
                    'Describe respiratory abnormality (e.g. wheezing, crepitations, rhonchi)...',
              ),
              const Divider(height: 1),
              const SizedBox(height: GSSpacing.sm),
              TextFormField(
                controller: _physicalExamDetails['other'],
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Other Physical Findings',
                  hintText:
                      'Enter any other physical examination notes or findings...',
                  prefixIcon: Icon(Icons.notes, size: 20),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: GSSpacing.md),

        // 2. Baseline Booking Vitals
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
              const Row(
                children: [
                  Icon(Icons.monitor_heart_outlined,
                      size: 20, color: Color(0xFF1D4ED8)),
                  SizedBox(width: 8),
                  Text(
                    'Baseline Booking Vitals (Optional / Deferrable)',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Clinical vitals are optional at registration. If deferred today, record during ANC consultation visits.',
                style: TextStyle(fontSize: 12, color: brand.muted),
              ),
              const SizedBox(height: GSSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _bookingSysCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Systolic BP (mmHg)',
                        prefixIcon: Icon(Icons.speed, size: 20),
                        hintText: 'e.g. 110',
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _bookingDiaCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Diastolic BP (mmHg)',
                        prefixIcon: Icon(Icons.speed, size: 20),
                        hintText: 'e.g. 70',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: GSSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _bookingFundalCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Symphysis-Fundal Height (cm)',
                        prefixIcon: Icon(Icons.straighten, size: 20),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _bookingFhrCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Fetal Heart Rate (bpm)',
                        prefixIcon: Icon(Icons.favorite, size: 20),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: GSSpacing.md),
              _bookingTapChoices(
                label: 'Fetal lie & presentation',
                selectedValue: _bookingFetalLie,
                items: const [
                  TapChipItem(
                    value: 'Longitudinal (Cephalic)',
                    label: 'Longitudinal — cephalic',
                  ),
                  TapChipItem(
                    value: 'Longitudinal (Breech)',
                    label: 'Longitudinal — breech',
                  ),
                  TapChipItem(value: 'Transverse', label: 'Transverse'),
                  TapChipItem(value: 'Oblique', label: 'Oblique'),
                  TapChipItem(
                    value: 'Unknown / Too early',
                    label: 'Unknown / too early',
                  ),
                ],
                onChanged: (value) => setState(() => _bookingFetalLie = value),
              ),
              const SizedBox(height: GSSpacing.md),
              _bookingTapChoices(
                label: 'Pedal oedema',
                selectedValue: _baselineOedema,
                items: const [
                  TapChipItem(value: 'Nil', label: 'Nil / none'),
                  TapChipItem(value: '+', label: '+ Mild'),
                  TapChipItem(value: '++', label: '++ Moderate'),
                  TapChipItem(value: '+++', label: '+++ Severe'),
                ],
                onChanged: (value) => setState(() => _baselineOedema = value),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // -------------------------------------------------------------
  // TAB 2: ANC CONSULTATION VISITS (NO UPPER VISIT LIMIT)
  // -------------------------------------------------------------
  Widget _buildAncVisitsTab(BuildContext context) {
    final brand = Theme.of(context).extension<GSBrandExtension>() ??
        GSBrandExtension.godsway;

    final selectedPt = _selectedPregnancy != null
        ? _findPatient(_selectedPregnancy!.patientId)
        : null;
    final currentVisitNum = _ancVisitNum ??
        (_selectedPregnancy == null
            ? 1
            : _ancContactCount(_selectedPregnancy!) + 1);
    final nextLocalVisit = _selectedPregnancy == null
        ? 1
        : _nextLocalAncContactNumber(_selectedPregnancy!);

    return ListView(
      padding: const EdgeInsets.all(GSSpacing.md),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: _sectionHeader(
                context,
                'ANC CLINICAL CONSULTATION (VISIT #$currentVisitNum)',
              ),
            ),
            TextButton.icon(
              onPressed: () =>
                  setState(() => _currentViewMode = MaternalViewMode.dossier),
              icon: const Icon(Icons.arrow_back, size: 16),
              label: const Text('Back to Dossier'),
            ),
          ],
        ),
        const SizedBox(height: GSSpacing.sm),
        _sectionHeader(context, '1. SELECT PREGNANCY RECORD'),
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
              DropdownButtonFormField<PregnancyRecord>(
                isExpanded: true,
                initialValue: _selectedPregnancy,
                decoration: const InputDecoration(
                  labelText: 'Select Active Pregnancy *',
                  prefixIcon: Icon(Icons.pregnant_woman, size: 20),
                ),
                items: _pregnancies.map((p) {
                  final pt = _findPatient(p.patientId);
                  final name = pt?.fullName ?? p.patientId;
                  final folder =
                      pt?.folderNumber != null ? ' (${pt!.folderNumber})' : '';
                  return DropdownMenuItem(
                    value: p,
                    child: Text(
                      '$name$folder • ${p.obstetricScore} (EDD: ${p.eddDate})',
                      overflow: TextOverflow.ellipsis,
                    ),
                  );
                }).toList(),
                onChanged: (p) {
                  setState(() {
                    _selectedPregnancy = p;
                    if (p != null) {
                      final lVisits =
                          _ancVisits.where((v) => v.pregnancyId == p.id).length;
                      final nLocal = lVisits + 1;
                      final pVisits = p.previousFacilityVisitCount ?? 0;
                      _ancVisitNum = pVisits + nLocal;
                      final parsedLmp =
                          HealthOSDatePickerField.parseDate(p.lmpDate);
                      if (parsedLmp != null) {
                        final gestDays =
                            DateTime.now().difference(parsedLmp).inDays;
                        if (gestDays > 0) {
                          _ancGestWeeks = gestDays ~/ 7;
                        }
                      }
                    }
                  });
                },
              ),
              if (selectedPt != null) ...[
                const SizedBox(height: GSSpacing.md),
                HealthOsMpiBanner(
                  fullName: selectedPt.fullName,
                  mpiId: selectedPt.mpiId ?? selectedPt.folderNumber,
                  age: selectedPt.formattedAge,
                  sex: selectedPt.sex,
                  address: selectedPt.community,
                  phone: selectedPt.phone,
                  nhisNumber: selectedPt.nhisNumber,
                  sponsorType: selectedPt.sponsorType,
                  visitBadge:
                      'ANC Visit #$currentVisitNum (Local #$nextLocalVisit)',
                ),
                const SizedBox(height: GSSpacing.sm),
                Container(
                  padding: const EdgeInsets.all(GSSpacing.sm),
                  decoration: BoxDecoration(
                    color: brand.cardSolid,
                    borderRadius: BorderRadius.circular(6),
                    border:
                        Border.all(color: brand.border.withValues(alpha: 0.5)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        runSpacing: 4,
                        spacing: 8,
                        children: [
                          Text(
                            'Obstetric Score: ${_selectedPregnancy!.obstetricScore}',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                              color: brand.primary,
                            ),
                          ),
                          Text(
                            'EDD: ${_selectedPregnancy!.eddDate} (${_selectedPregnancy!.datingMethod})',
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                      if (_selectedPregnancy!.isReferred) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Referred from: ${_selectedPregnancy!.referringFacility ?? "External Facility"} '
                          '(${_selectedPregnancy!.previousFacilityVisitCount ?? 0} prior visits recorded, doc: ${_selectedPregnancy!.referralSourceDocument ?? "Document"})',
                          style: TextStyle(fontSize: 11, color: brand.muted),
                        ),
                      ],
                    ],
                  ),
                ),
                if (_selectedPregnancy!.checkpoints.isNotEmpty) ...[
                  const SizedBox(height: GSSpacing.sm),
                  Container(
                    padding: const EdgeInsets.all(GSSpacing.sm),
                    decoration: BoxDecoration(
                      color: brand.primary.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: brand.primary.withValues(alpha: 0.2),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.checklist,
                                size: 16, color: brand.primary),
                            const SizedBox(width: 6),
                            Text(
                              'Scheduled Investigation Checkpoints (GHS Protocol)',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                                color: brand.primary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          children: _selectedPregnancy!.checkpoints.map((cp) {
                            final isDone = cp.completionStatus == 'COMPLETED';
                            return Chip(
                              visualDensity: VisualDensity.compact,
                              avatar: Icon(
                                isDone
                                    ? Icons.check_circle
                                    : Icons.radio_button_unchecked,
                                size: 14,
                                color: isDone ? Colors.green : Colors.orange,
                              ),
                              label: Text(
                                '${cp.targetGestation}: ${cp.label} (${cp.completionStatus}${cp.testResult != null ? " - ${cp.testResult}" : ""})',
                                style: const TextStyle(fontSize: 11),
                              ),
                              backgroundColor: isDone
                                  ? Colors.green.withValues(alpha: 0.1)
                                  : Colors.orange.withValues(alpha: 0.1),
                              side: BorderSide.none,
                              padding: EdgeInsets.zero,
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ],
          ),
        ),
        const SizedBox(height: GSSpacing.md),
        _sectionHeader(context, '2. CONSULTATION VITALS & FETAL ASSESSMENT'),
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
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: GSSpacing.md,
                  vertical: GSSpacing.sm,
                ),
                decoration: BoxDecoration(
                  color: brand.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(brand.cardRadius),
                  border: Border.all(
                    color: brand.primary.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(Icons.event_repeat, color: brand.primary, size: 24),
                    const SizedBox(width: GSSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'AUTOMATIC ANC VISIT #$currentVisitNum',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                              color: brand.primary,
                              letterSpacing: 0.5,
                            ),
                          ),
                          Text(
                            _selectedPregnancy?.isReferred == true
                                ? 'Local Facility Visit #$nextLocalVisit (${_selectedPregnancy?.previousFacilityVisitCount ?? 0} prior visits from ${_selectedPregnancy?.referringFacility ?? "referring facility"})'
                                : 'Local Facility Visit #$nextLocalVisit (Pregnancy Visit #$currentVisitNum)',
                            style: TextStyle(
                              fontSize: 12,
                              color: brand.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: GSSpacing.md),
              TextFormField(
                initialValue: _ancGestWeeks?.toString() ?? '',
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Gestational Age (Weeks) *',
                  suffixText: 'wks',
                ),
                onChanged: (v) => _ancGestWeeks = int.tryParse(v),
              ),
              const SizedBox(height: GSSpacing.md),
              TextFormField(
                initialValue: _ancWeight?.toString() ?? '',
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Weight (kg)',
                  prefixIcon: Icon(Icons.monitor_weight_outlined, size: 20),
                ),
                onChanged: (v) =>
                    setState(() => _ancWeight = double.tryParse(v)),
              ),
              if (_ancWeight != null &&
                  _selectedPregnancy?.heightCm != null) ...[
                HealthOsBmiCard(
                  weightKg: _ancWeight,
                  heightCm: _selectedPregnancy!.heightCm,
                  labelPrefix: 'Current Visit BMI',
                ),
              ],
              const SizedBox(height: GSSpacing.md),
              TextFormField(
                initialValue: _ancSys?.toString() ?? '',
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'BP Systolic (mmHg) *',
                ),
                onChanged: (v) => _ancSys = int.tryParse(v),
              ),
              const SizedBox(height: GSSpacing.md),
              TextFormField(
                initialValue: _ancDia?.toString() ?? '',
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'BP Diastolic (mmHg) *',
                ),
                onChanged: (v) => _ancDia = int.tryParse(v),
              ),
              const SizedBox(height: GSSpacing.md),
              TextFormField(
                initialValue: _fundalHeight?.toString() ?? '',
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Fundal Height (cm)',
                ),
                onChanged: (v) => _fundalHeight = double.tryParse(v),
              ),
              const SizedBox(height: GSSpacing.md),
              TextFormField(
                initialValue: _fetalHeartRate,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Fetal Heart Rate (bpm)',
                  hintText: '110 - 160',
                  prefixIcon: Icon(Icons.favorite, size: 20),
                ),
                onChanged: (v) => _fetalHeartRate = v,
              ),
              const SizedBox(height: GSSpacing.md),
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: _fetalPresentation,
                decoration: const InputDecoration(
                  labelText: 'Fetal Presentation',
                ),
                items: const [
                  DropdownMenuItem(
                      value: 'Cephalic', child: Text('Cephalic (Vertex)')),
                  DropdownMenuItem(value: 'Breech', child: Text('Breech')),
                  DropdownMenuItem(value: 'Shoulder', child: Text('Shoulder')),
                  DropdownMenuItem(
                      value: 'Transverse', child: Text('Transverse')),
                  DropdownMenuItem(
                      value: 'Face/Brow', child: Text('Face / Brow')),
                  DropdownMenuItem(
                      value: 'Undetermined',
                      child: Text('Undetermined / Early')),
                ],
                onChanged: (v) => setState(() => _fetalPresentation = v),
              ),
              const SizedBox(height: GSSpacing.md),
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: _fetalDescent,
                decoration: const InputDecoration(
                  labelText: 'Fetal Descent',
                ),
                items: const [
                  DropdownMenuItem(
                      value: 'Above brim', child: Text('Above brim')),
                  DropdownMenuItem(value: '5/5', child: Text('5/5')),
                  DropdownMenuItem(value: '4/5', child: Text('4/5')),
                  DropdownMenuItem(value: '3/5', child: Text('3/5')),
                  DropdownMenuItem(value: '2/5', child: Text('2/5')),
                  DropdownMenuItem(value: '1/5', child: Text('1/5')),
                  DropdownMenuItem(
                      value: 'Engaged (0/5)', child: Text('Engaged (0/5)')),
                ],
                onChanged: (v) => setState(() => _fetalDescent = v),
              ),
              const SizedBox(height: GSSpacing.md),
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: _ancUrineProtein,
                decoration: const InputDecoration(
                  labelText: 'Urine Protein',
                  prefixIcon: Icon(Icons.opacity, size: 20),
                ),
                items: const [
                  DropdownMenuItem(value: 'NIL', child: Text('Nil / -')),
                  DropdownMenuItem(value: 'TRACE', child: Text('Trace')),
                  DropdownMenuItem(value: '+', child: Text('+')),
                  DropdownMenuItem(value: '++', child: Text('++')),
                  DropdownMenuItem(value: '+++', child: Text('+++')),
                  DropdownMenuItem(value: 'NOT_DONE', child: Text('Not Done')),
                ],
                onChanged: (v) => setState(() => _ancUrineProtein = v),
              ),
              const SizedBox(height: GSSpacing.md),
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: _ancUrineSugar,
                decoration: const InputDecoration(
                  labelText: 'Urine Sugar',
                  prefixIcon: Icon(Icons.water_drop_outlined, size: 20),
                ),
                items: const [
                  DropdownMenuItem(value: 'NIL', child: Text('Nil / -')),
                  DropdownMenuItem(value: 'TRACE', child: Text('Trace')),
                  DropdownMenuItem(value: '+', child: Text('+')),
                  DropdownMenuItem(value: '++', child: Text('++')),
                  DropdownMenuItem(value: '+++', child: Text('+++')),
                  DropdownMenuItem(value: 'NOT_DONE', child: Text('Not Done')),
                ],
                onChanged: (v) => setState(() => _ancUrineSugar = v),
              ),
              const SizedBox(height: GSSpacing.md),
              Text(
                'ROUTINE CLINICAL CHECKS (PRINTED NOTE: ALWAYS CHECK BLEEDING, CONTRACTIONS, EDEMA)',
                style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: brand.muted),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: Material(
                      type: MaterialType.transparency,
                      child: CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Vaginal Bleeding',
                            style: TextStyle(fontSize: 12)),
                        value: _ancBleeding,
                        onChanged: (v) =>
                            setState(() => _ancBleeding = v ?? false),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Material(
                      type: MaterialType.transparency,
                      child: CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Uterine Contractions',
                            style: TextStyle(fontSize: 12)),
                        value: _ancContractions,
                        onChanged: (v) =>
                            setState(() => _ancContractions = v ?? false),
                      ),
                    ),
                  ),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: _ancOedema,
                      decoration: const InputDecoration(labelText: 'Edema'),
                      items: const [
                        DropdownMenuItem(
                            value: 'Nil', child: Text('Nil / None')),
                        DropdownMenuItem(
                            value: 'Mild (+)', child: Text('Mild (+)')),
                        DropdownMenuItem(
                            value: 'Moderate (++)', child: Text('Mod (++)')),
                        DropdownMenuItem(
                            value: 'Severe (+++)', child: Text('Sev (+++)')),
                      ],
                      onChanged: (v) => setState(() => _ancOedema = v),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: GSSpacing.md),
        _sectionHeader(context,
            '3. CLINICAL INTERVENTIONS & PROTOCOLS (BOOKLET P. 8 & REGISTER R3)'),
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
              if (_selectedPregnancy != null) ...[
                Builder(
                  builder: (context) {
                    final tdMap = <String, String>{};
                    if (_selectedPregnancy!.tdDoses != null) {
                      tdMap.addAll(_selectedPregnancy!.tdDoses!);
                    }
                    for (final v in _ancVisits.where(
                        (x) => x.pregnancyId == _selectedPregnancy!.id)) {
                      if (v.tetanusDose != null) {
                        tdMap[v.tetanusDose!] = v.tetanusDate ??
                            HealthOSDatePickerField.formatDate(v.visitDate);
                      }
                    }
                    if (tdMap.isEmpty) return const SizedBox.shrink();
                    return Padding(
                      padding: const EdgeInsets.only(bottom: GSSpacing.sm),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: GSSpacing.sm, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.blue.shade50,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: Colors.blue.shade200),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.history_edu,
                                size: 16, color: Colors.blue.shade800),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Documented Td History: ${tdMap.entries.map((e) => "${e.key} (${e.value})").join(" • ")}',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: Colors.blue.shade900,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ],
              TapChipGroup<String>(
                label: 'Tetanus-Diphtheria (Td / TT) Dose Given',
                items: const [
                  TapChipItem(value: 'TT1', label: 'Td 1'),
                  TapChipItem(value: 'TT2', label: 'Td 2'),
                  TapChipItem(value: 'TT3', label: 'Td 3'),
                  TapChipItem(value: 'TT4', label: 'Td 4'),
                  TapChipItem(value: 'TT5', label: 'Td 5'),
                  TapChipItem(value: 'PROTECTED', label: '5+ Protected'),
                ],
                selectedValue: _tetanusDose,
                onChanged: (val) => setState(() => _tetanusDose = val),
              ),
              const SizedBox(height: GSSpacing.xs),
              TextFormField(
                controller: _tetanusRemarksCtrl,
                decoration: const InputDecoration(
                  labelText: 'TT / Td Vaccination Remarks / Batch Number',
                  prefixIcon: Icon(Icons.vaccines, size: 20),
                ),
              ),
              const SizedBox(height: GSSpacing.md),
              const Divider(),
              const SizedBox(height: GSSpacing.xs),
              Text(
                'MALARIA IPTp-SP INTERVENTION (BOOKLET P. 8)',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                  color: brand.primary,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: GSSpacing.xs),
              TapChipGroup<int>(
                label:
                    'IPTp-SP Dose Given (From 16w or quickening, >=1 month interval)',
                items: const [
                  TapChipItem(value: 1, label: 'SP 1'),
                  TapChipItem(value: 2, label: 'SP 2'),
                  TapChipItem(value: 3, label: 'SP 3'),
                  TapChipItem(value: 4, label: 'SP 4'),
                  TapChipItem(value: 5, label: 'SP 5+'),
                ],
                selectedValue: _iptpDose,
                onChanged: (val) => setState(() => _iptpDose = val),
              ),
              if (_iptpDose != null) ...[
                const SizedBox(height: GSSpacing.sm),
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _iptpStatus,
                  decoration: const InputDecoration(
                    labelText: 'Administration Method',
                    prefixIcon: Icon(Icons.medication, size: 20),
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'DOT (Directly Observed Therapy)',
                      child: Text('DOT (Directly Observed Therapy)'),
                    ),
                    DropdownMenuItem(
                      value: 'Dispensed',
                      child: Text('Dispensed (To be taken with food)'),
                    ),
                    DropdownMenuItem(
                      value: 'Deferred',
                      child: Text('Deferred (<1 month since last dose)'),
                    ),
                    DropdownMenuItem(
                      value: 'Contraindicated',
                      child: Text(
                          'Contraindicated (Sulfa allergy / Cotrimoxazole)'),
                    ),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _iptpStatus = v);
                  },
                ),
              ],
              const SizedBox(height: GSSpacing.xs),
              TextFormField(
                controller: _iptpRemarksCtrl,
                decoration: const InputDecoration(
                  labelText: 'IPTp Remarks / Clinical Note',
                  prefixIcon: Icon(Icons.note_alt_outlined, size: 20),
                ),
              ),
              const SizedBox(height: GSSpacing.md),
              const Divider(),
              const SizedBox(height: GSSpacing.xs),
              Text(
                'IRON & FOLIC ACID (IFA) SUPPLEMENTATION (BOOKLET P. 7 & REGISTER R1/R2)',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                  color: brand.primary,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: GSSpacing.sm),
              Material(
                type: MaterialType.transparency,
                child: CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Iron & Folic Acid Dispensed at this Visit',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  tristate: true,
                  value: _ironFolate,
                  onChanged: (v) => setState(() => _ironFolate = v),
                ),
              ),
              if (_ironFolate == true) ...[
                const SizedBox(height: GSSpacing.xs),
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _supplementFormulation,
                  decoration: const InputDecoration(
                    labelText: 'Supplement Formulation *',
                    prefixIcon: Icon(Icons.science_outlined, size: 20),
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'Combined IFA',
                      child: Text(
                          'Combined Iron & Folic Acid (60mg Fe + 400mcg FA)'),
                    ),
                    DropdownMenuItem(
                      value: 'Separate Iron & Folic Acid',
                      child: Text('Separate Iron & Folic Acid Tablets'),
                    ),
                    DropdownMenuItem(
                      value: 'Multiple Micronutrient Supplements (MMS)',
                      child: Text('Multiple Micronutrient Supplements (MMS)'),
                    ),
                    DropdownMenuItem(
                      value: 'Iron Only',
                      child: Text('Iron Only'),
                    ),
                    DropdownMenuItem(
                      value: 'Folic Acid Only',
                      child: Text('Folic Acid Only'),
                    ),
                  ],
                  onChanged: (v) {
                    if (v != null) {
                      setState(() {
                        _supplementFormulation = v;
                        if (v == 'Iron Only') {
                          _ironSupplied = 'YES';
                          _folicAcidSupplied = 'NO';
                        } else if (v == 'Folic Acid Only') {
                          _ironSupplied = 'NO';
                          _folicAcidSupplied = 'YES';
                        } else {
                          _ironSupplied = 'YES';
                          _folicAcidSupplied = 'YES';
                        }
                      });
                    }
                  },
                ),
                const SizedBox(height: GSSpacing.sm),
                TextFormField(
                  controller: _daysSuppliedCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Number of Days IFA Supplied *',
                    prefixIcon: Icon(Icons.date_range, size: 20),
                  ),
                ),
                const SizedBox(height: GSSpacing.md),
                TextFormField(
                  controller: _tabletsSuppliedCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Tablets Supplied (Optional)',
                    prefixIcon: Icon(Icons.numbers, size: 20),
                  ),
                ),
              ],
              const SizedBox(height: GSSpacing.md),
              const Divider(),
              const SizedBox(height: GSSpacing.xs),
              TextFormField(
                controller: _ancVisitHbCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Repeat Hb at this Visit (g/dL)',
                  prefixIcon: Icon(Icons.bloodtype, size: 20),
                ),
              ),
              const SizedBox(height: GSSpacing.md),
              _buildAncVisitHivSection(context),
              const SizedBox(height: GSSpacing.md),
              _buildAncVisitSyphilisSection(context),
              const SizedBox(height: GSSpacing.sm),
              Material(
                type: MaterialType.transparency,
                child: CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('LLIN Bed Net Issued at this Visit'),
                  value: _llin ?? false,
                  onChanged: (v) => setState(() => _llin = v ?? false),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: GSSpacing.md),
        _sectionHeader(context, '4. DIAGNOSIS (ICD-10) & SOAP NOTES'),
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
              Material(
                type: MaterialType.transparency,
                child: SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'High-Risk Encounter Flag',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                  ),
                  subtitle: const Text(
                    'Identifies obstetric risk requiring specialized management or referral',
                    style: TextStyle(fontSize: 12),
                  ),
                  value: _ancIsHighRisk,
                  onChanged: (v) => setState(() => _ancIsHighRisk = v),
                ),
              ),
              if (_ancIsHighRisk) ...[
                const SizedBox(height: GSSpacing.sm),
                TextFormField(
                  controller: _ancRiskReasonCtrl,
                  decoration: const InputDecoration(
                    labelText: 'High-Risk Diagnosis / Indication',
                    prefixIcon: Icon(Icons.warning, size: 20),
                  ),
                ),
                const SizedBox(height: GSSpacing.md),
              ],
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: _ancIcd,
                decoration: const InputDecoration(
                  labelText: 'Primary ICD-10 Diagnosis',
                  prefixIcon: Icon(Icons.healing, size: 20),
                ),
                items: const [
                  DropdownMenuItem(
                    value: 'Z34.90',
                    child: Text('Z34.90 - Supervision of normal pregnancy'),
                  ),
                  DropdownMenuItem(
                    value: 'O24.4',
                    child: Text('O24.4 - Gestational diabetes mellitus'),
                  ),
                  DropdownMenuItem(
                    value: 'O13',
                    child: Text('O13 - Gestational hypertension'),
                  ),
                  DropdownMenuItem(
                    value: 'O99.0',
                    child: Text('O99.0 - Anemia complicating pregnancy'),
                  ),
                ],
                onChanged: (v) => setState(() => _ancIcd = v),
              ),
              const SizedBox(height: GSSpacing.md),
              HealthOSDatePickerField(
                controller: _ancNextVisitCtrl,
                label: 'Next ANC Visit Date (DD-MM-YYYY)',
                firstDate: DateTime.now(),
                lastDate: DateTime.now().add(const Duration(days: 365)),
              ),
              const SizedBox(height: GSSpacing.md),
              TextFormField(
                controller: _ancNotesCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Clinical Observations / SOAP Notes',
                ),
              ),
              const SizedBox(height: GSSpacing.md),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: _selectedPregnancy == null ? null : _saveAncVisit,
                  icon: const Icon(Icons.check),
                  label: const Text('Save ANC Visit Record'),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: GSSpacing.lg),
        _sectionHeader(context, 'PAST ANC VISITS (${_ancVisits.length})'),
        const SizedBox(height: GSSpacing.sm),
        ..._ancVisits.map((a) {
          return Container(
            margin: const EdgeInsets.only(bottom: GSSpacing.sm),
            padding: const EdgeInsets.all(GSSpacing.md),
            decoration: BoxDecoration(
              color: brand.cardSolid,
              borderRadius: BorderRadius.circular(brand.cardRadius),
              border: Border.all(color: brand.border),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'ANC Visit #${a.visitNumber}${a.localVisitNumber != null ? " (Local #${a.localVisitNumber})" : ""} (${a.gestationalAgeWeeks} wks) • ${a.diagnosis}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        'BP: ${a.systolic ?? "-"}/${a.diastolic ?? "-"} • FHR: ${a.fetalHeartRateBpm ?? "-"} • Pres: ${a.fetalPresentation ?? a.fetalLie ?? "Cephalic"}',
                        style: TextStyle(fontSize: 12, color: brand.muted),
                      ),
                      Text(
                        'IFA: ${a.daysSupplied ?? 30} days • IPTp: ${a.iptpDose != null ? "Dose #${a.iptpDose}" : "None"} • Td: ${a.tetanusDose ?? "None"}',
                        style: TextStyle(fontSize: 11, color: brand.primary),
                      ),
                    ],
                  ),
                ),
                Text(a.visitDate.toIso8601String().substring(0, 10)),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _buildAncVisitHivSection(BuildContext context) {
    if (_selectedPregnancy == null) return const SizedBox.shrink();

    final bookingHiv = _selectedPregnancy!.hivBooking;
    final priorVisits = _ancVisits
        .where((v) => v.pregnancyId == _selectedPregnancy!.id)
        .toList();
    final isKnownReactive = bookingHiv == 'REACTIVE' ||
        priorVisits.any((v) => v.repeatHivResult == 'REACTIVE');

    if (isKnownReactive) {
      return Container(
        padding: const EdgeInsets.all(GSSpacing.sm),
        decoration: BoxDecoration(
          color: Colors.purple.shade50,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: Colors.purple.shade200),
        ),
        child: Row(
          children: [
            Icon(Icons.shield, size: 18, color: Colors.purple.shade700),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Known HIV Reactive — Active PMTCT Option B+ Care (No re-test indicated)',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.purple.shade900,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final currentGestWeeks = _ancGestWeeks ?? 0;

    // Has client already completed a 34w retest in an earlier visit?
    final priorRetest = priorVisits
        .where((v) =>
            v.gestationalAgeWeeks >= 34 &&
            v.repeatHivResult != null &&
            v.repeatHivResult != 'NOT_DONE' &&
            !v.isFirstTestAt34Plus)
        .firstOrNull;

    if (priorRetest != null ||
        (_selectedPregnancy!.hivRetest != null &&
            _selectedPregnancy!.hivRetest != 'NOT_DONE')) {
      final res = priorRetest?.repeatHivResult ?? _selectedPregnancy!.hivRetest;
      return Container(
        padding: const EdgeInsets.all(GSSpacing.sm),
        decoration: BoxDecoration(
          color: Colors.green.shade50,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: Colors.green.shade200),
        ),
        child: Row(
          children: [
            Icon(Icons.check_circle_outline,
                size: 18, color: Colors.green.shade700),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '34-Week HIV Re-testing Completed ($res) — Retest documented prior to delivery.',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.green.shade900,
                ),
              ),
            ),
          ],
        ),
      );
    }

    // Is client presenting for initial test at >= 34w?
    if (_isInitialHivTestAt34Plus) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(GSSpacing.sm),
            decoration: BoxDecoration(
              color: Colors.blue.shade50,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: Colors.blue.shade200),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline, size: 18, color: Colors.blue.shade800),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Initial PMTCT Screening (First test at ≥34 weeks — Primary Test, Not a Retest)',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.blue.shade900,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: GSSpacing.sm),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _ancRepeatHiv,
            decoration: const InputDecoration(
              labelText: 'Initial HIV Test Result (PMTCT)',
              prefixIcon: Icon(Icons.shield_outlined, size: 20),
            ),
            items: const [
              DropdownMenuItem(
                  value: 'NOT_DONE', child: Text('Not Done / Deferred')),
              DropdownMenuItem(
                value: 'NON_REACTIVE',
                child: Text('Non-Reactive (Negative)'),
              ),
              DropdownMenuItem(
                value: 'REACTIVE',
                child: Text('Reactive (Positive)'),
              ),
            ],
            onChanged: (v) {
              setState(() {
                _ancRepeatHiv = v;
                if (v != 'REACTIVE') {
                  _ancArvTreatment = null;
                }
              });
            },
          ),
          if (_ancRepeatHiv == 'REACTIVE') ...[
            const SizedBox(height: GSSpacing.sm),
            Container(
              padding: const EdgeInsets.all(GSSpacing.sm),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: Colors.red.shade300),
              ),
              child: Row(
                children: [
                  Icon(Icons.warning_amber_rounded,
                      size: 16, color: Colors.red.shade700),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'HIV Reactive: Initiate immediate Lifelong ART (PMTCT Option B+) and infant prophylaxis counseling.',
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Colors.red.shade900),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: GSSpacing.sm),
            DropdownButtonFormField<String>(
              isExpanded: true,
              initialValue: _ancArvTreatment,
              decoration: const InputDecoration(
                labelText: 'ARV Treatment Started *',
                prefixIcon: Icon(Icons.medication_liquid, size: 20),
              ),
              items: const [
                DropdownMenuItem(value: 'NO', child: Text('No')),
                DropdownMenuItem(
                    value: 'YES', child: Text('Yes (Lifelong ART initiated)')),
                DropdownMenuItem(value: 'NOT_APPLICABLE', child: Text('N/A')),
              ],
              onChanged: (v) => setState(() => _ancArvTreatment = v),
            ),
          ],
        ],
      );
    }

    // Retest Due at 34w
    if (_isHivRetestDue) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(GSSpacing.sm),
            decoration: BoxDecoration(
              color: Colors.amber.shade50,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.amber.shade600, width: 1.5),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.notification_important,
                    color: Colors.amber.shade900, size: 22),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '34-Week PMTCT Alert: HIV Re-testing Due Before Delivery',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: Colors.amber.shade900,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Client tested Non-Reactive at booking (<34w). Per GHS & WHO protocol, re-testing at 34 weeks before delivery is required to detect late seroconversion and prevent MTCT.',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: Colors.amber.shade900,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: GSSpacing.sm),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _ancRepeatHiv,
            decoration: const InputDecoration(
              labelText: 'Repeat HIV Test Result (at / before 34w) *',
              prefixIcon: Icon(Icons.shield, size: 20),
            ),
            items: const [
              DropdownMenuItem(
                  value: 'NOT_DONE', child: Text('Not Done / Deferred')),
              DropdownMenuItem(
                value: 'NON_REACTIVE',
                child: Text('Non-Reactive (Confirmed Negative)'),
              ),
              DropdownMenuItem(
                value: 'REACTIVE',
                child: Text('Reactive (Seroconversion Detected)'),
              ),
            ],
            onChanged: (v) {
              setState(() {
                _ancRepeatHiv = v;
                if (v != 'REACTIVE') {
                  _ancArvTreatment = null;
                }
              });
            },
          ),
          if (_ancRepeatHiv == 'REACTIVE') ...[
            const SizedBox(height: GSSpacing.sm),
            Container(
              padding: const EdgeInsets.all(GSSpacing.sm),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: Colors.red.shade300),
              ),
              child: Row(
                children: [
                  Icon(Icons.warning_amber_rounded,
                      size: 16, color: Colors.red.shade700),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Seroconversion Detected! Initiate immediate ART protocol and infant prophylaxis counseling.',
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Colors.red.shade900),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: GSSpacing.sm),
            DropdownButtonFormField<String>(
              isExpanded: true,
              initialValue: _ancArvTreatment,
              decoration: const InputDecoration(
                labelText: 'ARV Treatment Started *',
                prefixIcon: Icon(Icons.medication_liquid, size: 20),
              ),
              items: const [
                DropdownMenuItem(value: 'NO', child: Text('No')),
                DropdownMenuItem(
                    value: 'YES', child: Text('Yes (Lifelong ART initiated)')),
                DropdownMenuItem(value: 'NOT_APPLICABLE', child: Text('N/A')),
              ],
              onChanged: (v) => setState(() => _ancArvTreatment = v),
            ),
          ],
        ],
      );
    }

    // Gestation < 34w and had negative booking test
    return Container(
      padding: const EdgeInsets.all(GSSpacing.sm),
      decoration: BoxDecoration(
        color: Colors.blue.shade50,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Colors.blue.shade200),
      ),
      child: Row(
        children: [
          Icon(Icons.schedule, size: 18, color: Colors.blue.shade800),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'PMTCT Protocol: Initial HIV was Non-Reactive. Re-test scheduled at 34 weeks before delivery (${34 - currentGestWeeks} weeks remaining).',
              style: TextStyle(
                fontSize: 12,
                color: Colors.blue.shade900,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAncVisitSyphilisSection(BuildContext context) {
    if (_selectedPregnancy == null) return const SizedBox.shrink();

    final bookingVdrl = _selectedPregnancy!.syphilisBooking;
    final isAtOrPast34w = (_ancGestWeeks ?? 0) >= 34;

    if (bookingVdrl == 'REACTIVE') {
      return Container(
        padding: const EdgeInsets.all(GSSpacing.sm),
        decoration: BoxDecoration(
          color: Colors.purple.shade50,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: Colors.purple.shade200),
        ),
        child: Row(
          children: [
            Icon(Icons.health_and_safety,
                size: 18, color: Colors.purple.shade700),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Syphilis: Reactive at booking — Treatment documented.',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.purple.shade900,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (isAtOrPast34w && bookingVdrl == 'NON_REACTIVE') ...[
          Container(
            padding: const EdgeInsets.all(GSSpacing.sm),
            decoration: BoxDecoration(
              color: Colors.blue.shade50,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: Colors.blue.shade200),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline, size: 18, color: Colors.blue.shade800),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Syphilis: Non-Reactive at booking. Re-test before delivery if clinically indicated or routine third trimester check.',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: Colors.blue.shade900,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: GSSpacing.sm),
        ],
        DropdownButtonFormField<String>(
          isExpanded: true,
          initialValue: _syphilisResult,
          decoration: const InputDecoration(
            labelText: 'Syphilis Test Result (VDRL / RDT)',
            prefixIcon: Icon(Icons.health_and_safety, size: 20),
          ),
          items: const [
            DropdownMenuItem(
                value: 'NOT_DONE', child: Text('Not Done / Deferred')),
            DropdownMenuItem(
                value: 'NON_REACTIVE', child: Text('Non-Reactive (Negative)')),
            DropdownMenuItem(
                value: 'REACTIVE', child: Text('Reactive (Positive)')),
          ],
          onChanged: (v) {
            setState(() {
              _syphilisResult = v;
              if (v != 'REACTIVE') {
                _ancSyphilisTreatment = null;
              }
            });
          },
        ),
        if (_syphilisResult == 'REACTIVE') ...[
          const SizedBox(height: GSSpacing.sm),
          Container(
            padding: const EdgeInsets.all(GSSpacing.sm),
            decoration: BoxDecoration(
              color: Colors.red.shade50,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: Colors.red.shade300),
            ),
            child: Row(
              children: [
                Icon(Icons.warning_amber_rounded,
                    size: 16, color: Colors.red.shade700),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Syphilis Reactive: Administer Benzathine Penicillin G 2.4 MU IM stat and counsel sexual partner.',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.red.shade900,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: GSSpacing.sm),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _ancSyphilisTreatment,
            decoration: const InputDecoration(
              labelText: 'Syphilis Treatment Given *',
              prefixIcon: Icon(Icons.medication, size: 20),
            ),
            items: const [
              DropdownMenuItem(value: 'NO', child: Text('No')),
              DropdownMenuItem(
                value: 'YES',
                child: Text('Yes (Benzathine Penicillin G)'),
              ),
              DropdownMenuItem(value: 'NOT_APPLICABLE', child: Text('N/A')),
            ],
            onChanged: (v) => setState(() => _ancSyphilisTreatment = v),
          ),
        ],
      ],
    );
  }

  // -------------------------------------------------------------
  // TAB 3: LABOR & DELIVERY (AMTSL & EXTERNAL PROVENANCE)
  // -------------------------------------------------------------
  Widget _buildDeliveryTab(BuildContext context) {
    final brand = Theme.of(context).extension<GSBrandExtension>() ??
        GSBrandExtension.godsway;

    return ListView(
      padding: const EdgeInsets.all(GSSpacing.md),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: _sectionHeader(
                context,
                'LABOR & SUPERVISED DELIVERY',
              ),
            ),
            TextButton.icon(
              onPressed: () =>
                  setState(() => _currentViewMode = MaternalViewMode.dossier),
              icon: const Icon(Icons.arrow_back, size: 16),
              label: const Text('Back to Dossier'),
            ),
          ],
        ),
        const SizedBox(height: GSSpacing.sm),
        _sectionHeader(
            context, '1. MOTHER & DELIVERY PROVENANCE (BOOKLET P. 23)'),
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
              PatientSearchField(
                patients: _femalePatients,
                selectedPatient: _selectedDeliveryPatient,
                label: 'Search mother for delivery documentation *',
                onSelected: (p) {
                  setState(() {
                    _selectedDeliveryPatient = p;
                    final preg = _pregnancies
                            .where((pr) =>
                                pr.patientId == p.id && pr.status == 'ACTIVE')
                            .firstOrNull ??
                        _pregnancies
                            .where((pr) => pr.patientId == p.id)
                            .firstOrNull;
                    if (preg != null) {
                      _selectedPregnancy = preg;
                      _prefillDeliveryAncDates(preg);
                    }
                  });
                },
              ),
              if (_selectedDeliveryPatient != null) ...[
                const SizedBox(height: GSSpacing.md),
                HealthOsMpiBanner(
                  fullName: _selectedDeliveryPatient!.fullName,
                  mpiId: _selectedDeliveryPatient!.mpiId ??
                      _selectedDeliveryPatient!.folderNumber,
                  age: _selectedDeliveryPatient!.formattedAge,
                  sex: _selectedDeliveryPatient!.sex,
                  address: _selectedDeliveryPatient!.community,
                  phone: _selectedDeliveryPatient!.phone,
                  nhisNumber: _selectedDeliveryPatient!.nhisNumber,
                  sponsorType: _selectedDeliveryPatient!.sponsorType,
                  visitBadge: 'DELIVERY ADMISSION',
                ),
              ],
              const SizedBox(height: GSSpacing.md),
              Material(
                type: MaterialType.transparency,
                child: SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Externally Reported Delivery (Born Before Arrival / Hospital / Home)',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                  subtitle: const Text(
                    'Check this if mother delivered outside this facility to document outcome without falsely claiming local service',
                    style: TextStyle(fontSize: 11),
                  ),
                  value: _isExternalDelivery,
                  onChanged: (v) => setState(() => _isExternalDelivery = v),
                ),
              ),
              if (_isExternalDelivery) ...[
                const SizedBox(height: GSSpacing.sm),
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _placeOfDelivery,
                  decoration:
                      const InputDecoration(labelText: 'Place of Delivery'),
                  items: const [
                    DropdownMenuItem(
                        value: 'Hospital', child: Text('Hospital')),
                    DropdownMenuItem(
                        value: 'Health Centre', child: Text('Health Centre')),
                    DropdownMenuItem(value: 'Home', child: Text('Home')),
                    DropdownMenuItem(
                        value: 'In Transit', child: Text('In Transit')),
                    DropdownMenuItem(value: 'Other', child: Text('Other')),
                  ],
                  onChanged: (v) => setState(() => _placeOfDelivery = v),
                ),
                const SizedBox(height: GSSpacing.md),
                TextFormField(
                  controller: _externalFacilityCtrl,
                  decoration: const InputDecoration(
                    labelText: 'External Facility / Location',
                    prefixIcon: Icon(Icons.location_on_outlined, size: 20),
                  ),
                ),
                const SizedBox(height: GSSpacing.md),
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _birthAttendantType,
                  decoration:
                      const InputDecoration(labelText: 'Birth Attendant'),
                  items: const [
                    DropdownMenuItem(value: 'Midwife', child: Text('Midwife')),
                    DropdownMenuItem(value: 'Doctor', child: Text('Doctor')),
                    DropdownMenuItem(value: 'Nurse', child: Text('Nurse')),
                    DropdownMenuItem(
                        value: 'TBA',
                        child: Text('Traditional Birth Attendant (TBA)')),
                    DropdownMenuItem(
                        value: 'Relative', child: Text('Relative')),
                    DropdownMenuItem(value: 'Other', child: Text('Other')),
                  ],
                  onChanged: (v) => setState(() => _birthAttendantType = v),
                ),
                const SizedBox(height: GSSpacing.md),
                TextFormField(
                  controller: _externalAttendantCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Attendant Name',
                    prefixIcon: Icon(Icons.person, size: 20),
                  ),
                ),
              ],
              const SizedBox(height: GSSpacing.md),
              HealthOSDatePickerField(
                controller: _deliveryDateCtrl,
                label: 'Delivery Date (DD-MM-YYYY) *',
                firstDate: DateTime(2000),
                lastDate: DateTime.now(),
              ),
              const SizedBox(height: GSSpacing.md),
              TextFormField(
                controller: _deliveryTimeCtrl,
                decoration: const InputDecoration(
                  labelText: 'Delivery Time (HH:mm) *',
                  prefixIcon: Icon(Icons.access_time, size: 20),
                ),
              ),
              const SizedBox(height: GSSpacing.md),
              TextFormField(
                controller: _delGaWeeksCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Gestation at Delivery (Weeks)',
                  prefixIcon: Icon(Icons.timer_outlined, size: 20),
                ),
              ),
              const SizedBox(height: GSSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: HealthOSDatePickerField(
                      controller: _firstAncVisitDateCtrl,
                      label: 'Date of 1st ANC Visit',
                      prefixIcon: Icons.calendar_today,
                    ),
                  ),
                  const SizedBox(width: GSSpacing.sm),
                  Expanded(
                    child: HealthOSDatePickerField(
                      controller: _lastAncVisitDateCtrl,
                      label: 'Date of Last ANC Visit',
                      prefixIcon: Icons.event_available,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: GSSpacing.md),
              TextFormField(
                controller: _totalAncVisitsCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Total ANC Visits Attended',
                  prefixIcon: Icon(Icons.numbers, size: 20),
                  hintText: 'e.g. 4',
                ),
              ),
              const SizedBox(height: GSSpacing.md),
              TextFormField(
                controller: _placentaTimeCtrl,
                decoration: const InputDecoration(
                  labelText: 'Time of Placenta Delivery (HH:mm)',
                  prefixIcon: Icon(Icons.access_time_filled, size: 20),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: GSSpacing.md),
        _sectionHeader(context,
            '2. DELIVERY MODE & MULTIPLE BIRTHS (BOOKLET P. 23 & P. 24)'),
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
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: _numberOfBabies,
                decoration:
                    const InputDecoration(labelText: 'Number of Babies'),
                items: const [
                  DropdownMenuItem(value: 'Single', child: Text('Single')),
                  DropdownMenuItem(value: 'Twins', child: Text('Twins')),
                  DropdownMenuItem(value: 'Triplets', child: Text('Triplets')),
                ],
                onChanged: (v) =>
                    setState(() => _numberOfBabies = v ?? 'Single'),
              ),
              const SizedBox(height: GSSpacing.md),
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: _deliveryMode,
                decoration: const InputDecoration(labelText: 'Delivery Mode *'),
                items: const [
                  DropdownMenuItem(
                    value: 'Spontaneous Vertex Delivery (SVD)',
                    child: Text('Spontaneous Vertex Delivery (SVD)'),
                  ),
                  DropdownMenuItem(
                    value: 'Assisted Breech Delivery',
                    child: Text('Assisted Breech Delivery'),
                  ),
                  DropdownMenuItem(
                    value: 'Vacuum Extraction (Instrumental)',
                    child: Text('Vacuum Extraction (Instrumental)'),
                  ),
                  DropdownMenuItem(
                    value: 'Forceps Delivery',
                    child: Text('Forceps Delivery'),
                  ),
                  DropdownMenuItem(
                    value: 'Emergency Caesarean Section (Referral)',
                    child: Text('Emergency Caesarean Section (Referral)'),
                  ),
                  DropdownMenuItem(
                    value: 'Elective Caesarean Section',
                    child: Text('Elective Caesarean Section'),
                  ),
                ],
                onChanged: (v) =>
                    setState(() => _deliveryMode = v ?? _deliveryMode),
              ),
              const SizedBox(height: GSSpacing.md),
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: _deliveryOutcome,
                decoration:
                    const InputDecoration(labelText: 'Delivery Outcome *'),
                items: const [
                  DropdownMenuItem(
                    value: 'Live Birth (Singleton)',
                    child: Text('Live Birth (Singleton)'),
                  ),
                  DropdownMenuItem(
                    value: 'Live Birth (Multiple - Twin 1)',
                    child: Text('Live Birth (Multiple - Twin 1)'),
                  ),
                  DropdownMenuItem(
                    value: 'Live Birth (Multiple - Twin 2)',
                    child: Text('Live Birth (Multiple - Twin 2)'),
                  ),
                  DropdownMenuItem(
                    value: 'Fresh Stillbirth (FSB)',
                    child: Text('Fresh Stillbirth (FSB)'),
                  ),
                  DropdownMenuItem(
                    value: 'Macerated Stillbirth (MSB)',
                    child: Text('Macerated Stillbirth (MSB)'),
                  ),
                  DropdownMenuItem(
                    value: 'Early Neonatal Death',
                    child: Text('Early Neonatal Death'),
                  ),
                ],
                onChanged: (v) =>
                    setState(() => _deliveryOutcome = v ?? _deliveryOutcome),
              ),
              const SizedBox(height: GSSpacing.md),
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: _babyGender,
                decoration: const InputDecoration(labelText: 'Baby Sex *'),
                items: const [
                  DropdownMenuItem(value: 'Female', child: Text('Female')),
                  DropdownMenuItem(value: 'Male', child: Text('Male')),
                  DropdownMenuItem(
                      value: 'Unidentified', child: Text('Unidentified')),
                ],
                onChanged: (v) => setState(() => _babyGender = v ?? 'Female'),
              ),
              const SizedBox(height: GSSpacing.md),
              TextFormField(
                controller: _birthWeightCtrl,
                keyboardType: TextInputType.number,
                decoration:
                    const InputDecoration(labelText: 'Birth Weight (kg) *'),
              ),
              const SizedBox(height: GSSpacing.md),
              TextFormField(
                controller: _birthLengthCtrl,
                keyboardType: TextInputType.number,
                decoration:
                    const InputDecoration(labelText: 'Birth Length (cm)'),
              ),
              const SizedBox(height: GSSpacing.md),
              TextFormField(
                controller: _headCircCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Head Circ (cm)'),
              ),
              const SizedBox(height: GSSpacing.md),
              TextFormField(
                controller: _apgar1Ctrl,
                keyboardType: TextInputType.number,
                decoration:
                    const InputDecoration(labelText: 'APGAR 1-Min (/10) *'),
              ),
              const SizedBox(height: GSSpacing.md),
              TextFormField(
                controller: _apgar5Ctrl,
                keyboardType: TextInputType.number,
                decoration:
                    const InputDecoration(labelText: 'APGAR 5-Min (/10) *'),
              ),
              const SizedBox(height: GSSpacing.sm),
              Row(
                children: [
                  Expanded(
                    child: CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Resuscitation Required'),
                      value: _babyResuscitation,
                      onChanged: (v) =>
                          setState(() => _babyResuscitation = v ?? false),
                    ),
                  ),
                  Expanded(
                    child: CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Congenital Malformation'),
                      value: _congenitalMalformation,
                      onChanged: (v) =>
                          setState(() => _congenitalMalformation = v ?? false),
                    ),
                  ),
                ],
              ),
              if (_deliveryOutcome != null &&
                  _deliveryOutcome!.startsWith('Live Birth')) ...[
                const SizedBox(height: GSSpacing.sm),
                Container(
                  padding: const EdgeInsets.all(GSSpacing.sm),
                  decoration: BoxDecoration(
                    color: brand.primary.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(brand.cardRadius),
                    border:
                        Border.all(color: brand.primary.withValues(alpha: 0.2)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          'Register & Link Newborn Patient Identity',
                          style: TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 13),
                        ),
                        subtitle: const Text(
                          'Automatically creates an infant patient record linked to mother for continuous PNC & Child Health',
                          style: TextStyle(fontSize: 11),
                        ),
                        value: _registerNewbornPatient,
                        onChanged: (v) =>
                            setState(() => _registerNewbornPatient = v),
                      ),
                      if (_registerNewbornPatient) ...[
                        const SizedBox(height: GSSpacing.xs),
                        TextFormField(
                          controller: _newbornNameCtrl,
                          decoration: InputDecoration(
                            labelText: 'Newborn Full Name',
                            hintText:
                                'e.g. Baby of ${_selectedDeliveryPatient?.fullName ?? "Mother"}',
                            prefixIcon: const Icon(Icons.child_care, size: 20),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: GSSpacing.md),
        _sectionHeader(
            context, '3. MATERNAL CARE & THIRD STAGE (AMTSL) (BOOKLET P. 23)'),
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
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: _perinealStatus,
                decoration: const InputDecoration(
                  labelText: 'Perineal Status & Tears *',
                ),
                items: const [
                  DropdownMenuItem(
                      value: 'Intact (No tear)',
                      child: Text('Intact (No tear)')),
                  DropdownMenuItem(
                      value: '1st Degree Tear', child: Text('1st Degree Tear')),
                  DropdownMenuItem(
                      value: '2nd Degree Tear (Episiotomy / Repaired)',
                      child: Text('2nd Degree Tear (Episiotomy / Repaired)')),
                  DropdownMenuItem(
                      value: '3rd Degree Tear (Referred)',
                      child: Text('3rd Degree Tear (Referred)')),
                  DropdownMenuItem(
                      value: '4th Degree Tear (Referred)',
                      child: Text('4th Degree Tear (Referred)')),
                ],
                onChanged: (v) =>
                    setState(() => _perinealStatus = v ?? _perinealStatus),
              ),
              const SizedBox(height: GSSpacing.md),
              TextFormField(
                controller: _bloodLossCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                    labelText: 'Estimated Blood Loss (mL) *'),
              ),
              const SizedBox(height: GSSpacing.md),
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: _placentaDelivered,
                decoration:
                    const InputDecoration(labelText: 'Placenta & Membranes *'),
                items: const [
                  DropdownMenuItem(value: 'COMPLETE', child: Text('Complete')),
                  DropdownMenuItem(
                      value: 'INCOMPLETE',
                      child: Text('Incomplete (Manual exploration)')),
                ],
                onChanged: (v) =>
                    setState(() => _placentaDelivered = v ?? 'COMPLETE'),
              ),
              const SizedBox(height: GSSpacing.md),
              Material(
                type: MaterialType.transparency,
                child: CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Oxytocin 10IU Administered (AMTSL) *',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: const Text(
                    'Active Management of Third Stage of Labour for PPH prevention',
                  ),
                  tristate: true,
                  value: _oxytocinGiven,
                  onChanged: (v) => setState(() => _oxytocinGiven = v),
                ),
              ),
              const SizedBox(height: GSSpacing.xs),
              Row(
                children: [
                  Expanded(
                    child: Material(
                      type: MaterialType.transparency,
                      child: CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Breastfeeding within 30 min'),
                        value: _earlyBfGiven,
                        onChanged: (v) =>
                            setState(() => _earlyBfGiven = v ?? true),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Material(
                      type: MaterialType.transparency,
                      child: CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Immediate Skin-to-Skin'),
                        value: _skinToSkinGiven,
                        onChanged: (v) =>
                            setState(() => _skinToSkinGiven = v ?? true),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: GSSpacing.xs),
              Row(
                children: [
                  Expanded(
                    child: CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Manual Removal of Placenta (MROP)'),
                      value: _manualRemovalPlacenta,
                      onChanged: (v) =>
                          setState(() => _manualRemovalPlacenta = v ?? false),
                    ),
                  ),
                  Expanded(
                    child: CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Blood Transfusion Given'),
                      value: _bloodTransfusion,
                      onChanged: (v) =>
                          setState(() => _bloodTransfusion = v ?? false),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: GSSpacing.md),
              TextFormField(
                controller: _deliveryIcdCtrl,
                decoration: const InputDecoration(
                  labelText: 'Primary Delivery Diagnosis (ICD-10) *',
                  hintText: 'e.g. O80 - Single spontaneous delivery',
                ),
              ),
              const SizedBox(height: GSSpacing.sm),
              TextFormField(
                controller: _deliveryNotesCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Delivery Summary & Observations',
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: GSSpacing.md),
        _sectionHeader(
            context, "4. MOTHER'S CONDITION AT DISCHARGE (BOOKLET P. 23)"),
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
              HealthOSDatePickerField(
                controller: _maternalDischargeDateCtrl,
                label: 'Discharge Date',
                prefixIcon: Icons.event,
              ),
              const SizedBox(height: GSSpacing.md),
              TextFormField(
                controller: _dischargeIfaDaysCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'IFA Days Supplied',
                  prefixIcon: Icon(Icons.medication, size: 20),
                ),
              ),
              const SizedBox(height: GSSpacing.md),
              TextFormField(
                controller: _dischargeSysCtrl,
                keyboardType: TextInputType.number,
                decoration:
                    const InputDecoration(labelText: 'Discharge Sys (mmHg)'),
              ),
              const SizedBox(height: GSSpacing.md),
              TextFormField(
                controller: _dischargeDiaCtrl,
                keyboardType: TextInputType.number,
                decoration:
                    const InputDecoration(labelText: 'Discharge Dia (mmHg)'),
              ),
              const SizedBox(height: GSSpacing.md),
              TextFormField(
                controller: _dischargeTempCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Temp (°C)'),
              ),
              const SizedBox(height: GSSpacing.md),
              TextFormField(
                controller: _dischargePulseCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Pulse (beats/min)',
                ),
              ),
              const SizedBox(height: GSSpacing.md),
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: _dischargeUterus,
                decoration: const InputDecoration(labelText: 'Uterus Tone'),
                items: const [
                  DropdownMenuItem(
                      value: 'Contracted', child: Text('Contracted')),
                  DropdownMenuItem(
                      value: 'Not Contracted', child: Text('Not Contracted')),
                ],
                onChanged: (v) => setState(() => _dischargeUterus = v),
              ),
              const SizedBox(height: GSSpacing.md),
              TextFormField(
                controller: _dischargeFundalCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Fundal Height (cm)',
                ),
              ),
              const SizedBox(height: GSSpacing.md),
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: _dischargeLochia,
                decoration: const InputDecoration(labelText: 'Lochia Colour'),
                items: const [
                  DropdownMenuItem(value: 'Rubra', child: Text('Rubra')),
                  DropdownMenuItem(value: 'Serosa', child: Text('Serosa')),
                  DropdownMenuItem(value: 'Alba', child: Text('Alba')),
                ],
                onChanged: (v) => setState(() => _dischargeLochia = v),
              ),
              const SizedBox(height: GSSpacing.md),
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: _dischargeLochiaOdour,
                decoration: const InputDecoration(labelText: 'Lochia Odour'),
                items: const [
                  DropdownMenuItem(value: 'Normal', child: Text('Normal')),
                  DropdownMenuItem(value: 'Foul', child: Text('Foul')),
                ],
                onChanged: (v) => setState(() => _dischargeLochiaOdour = v),
              ),
              const SizedBox(height: GSSpacing.md),
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: _dischargeIncision,
                decoration: const InputDecoration(
                  labelText: 'Incision / Perineum Condition',
                ),
                items: const [
                  DropdownMenuItem(value: 'Clean', child: Text('Clean')),
                  DropdownMenuItem(value: 'Healing', child: Text('Healing')),
                  DropdownMenuItem(value: 'Infected', child: Text('Infected')),
                  DropdownMenuItem(value: 'Other', child: Text('Other')),
                ],
                onChanged: (v) => setState(() => _dischargeIncision = v),
              ),
              const SizedBox(height: GSSpacing.md),
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: _dischargeBreast,
                decoration:
                    const InputDecoration(labelText: 'Breast Condition'),
                items: const [
                  DropdownMenuItem(
                      value: 'Lactating', child: Text('Lactating / Colostrum')),
                  DropdownMenuItem(
                      value: 'Not Lactating', child: Text('Not Lactating')),
                  DropdownMenuItem(value: 'Engorged', child: Text('Engorged')),
                ],
                onChanged: (v) => setState(() => _dischargeBreast = v),
              ),
              const SizedBox(height: GSSpacing.md),
              Text(
                'PLANNED POSTNATAL SCHEDULE (SCHEDULING INTENTIONS - BOOKLET P. 23)',
                style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: brand.muted),
              ),
              const SizedBox(height: 6),
              HealthOSDatePickerField(
                controller: _plannedPnc1Ctrl,
                label: 'PNC 1 (24-48 hrs)',
                prefixIcon: Icons.schedule,
              ),
              const SizedBox(height: GSSpacing.md),
              HealthOSDatePickerField(
                controller: _plannedPnc2Ctrl,
                label: 'PNC 2 (6th/7th day)',
                prefixIcon: Icons.schedule,
              ),
              const SizedBox(height: GSSpacing.md),
              HealthOSDatePickerField(
                controller: _plannedPnc3Ctrl,
                label: 'PNC 3 (6 weeks)',
                prefixIcon: Icons.schedule,
              ),
              const SizedBox(height: GSSpacing.md),
              HealthOSDatePickerField(
                controller: _dischargeNextVisitCtrl,
                label: 'Next Visit Date',
                prefixIcon: Icons.event_available,
              ),
              const SizedBox(height: GSSpacing.lg),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: _saveDelivery,
                  icon: const Icon(Icons.check_circle_outline),
                  label: const Text('Save Labor & Delivery Record'),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: GSSpacing.lg),
        _sectionHeader(
          context,
          'SUPERVISED & REPORTED DELIVERIES (${_deliveries.length})',
        ),
        const SizedBox(height: GSSpacing.sm),
        ..._deliveries.map((d) {
          return Container(
            margin: const EdgeInsets.only(bottom: GSSpacing.sm),
            padding: const EdgeInsets.all(GSSpacing.md),
            decoration: BoxDecoration(
              color: brand.cardSolid,
              borderRadius: BorderRadius.circular(brand.cardRadius),
              border: Border.all(color: brand.border),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Mother: ${d.patientId} • ${d.deliveryMode}${d.isExternalDelivery ? " (External)" : ""}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      '${d.babySex} • ${d.birthWeightKg} kg • APGAR: ${d.apgarScore1Min}/${d.apgarScore5Min}',
                      style: TextStyle(fontSize: 12, color: brand.muted),
                    ),
                    Text(
                      'Blood Loss: ${d.bloodLossMl} ml • Perineum: ${d.perinealStatus}',
                      style: TextStyle(fontSize: 11, color: brand.primary),
                    ),
                  ],
                ),
                Text(d.deliveryDate.toIso8601String().substring(0, 10)),
              ],
            ),
          );
        }),
      ],
    );
  }

  // -------------------------------------------------------------
  // TAB 4: POSTNATAL CARE (PNC MOTHER & CHILD)
  // -------------------------------------------------------------
  Widget _buildPncTab(BuildContext context) {
    final brand = Theme.of(context).extension<GSBrandExtension>() ??
        GSBrandExtension.godsway;

    return ListView(
      padding: const EdgeInsets.all(GSSpacing.md),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: _sectionHeader(
                context,
                'POSTNATAL CARE (PNC REVIEW)',
              ),
            ),
            TextButton.icon(
              onPressed: () =>
                  setState(() => _currentViewMode = MaternalViewMode.dossier),
              icon: const Icon(Icons.arrow_back, size: 16),
              label: const Text('Back to Dossier'),
            ),
          ],
        ),
        const SizedBox(height: GSSpacing.sm),
        Builder(
          builder: (context) {
            final linkedDelivery = _deliveries
                .where((d) =>
                    d.pregnancyId == _selectedPregnancy?.id &&
                    d.linkedChildId != null &&
                    d.linkedChildId!.isNotEmpty)
                .firstOrNull;
            final childId =
                _linkedChildIdForPnc ?? linkedDelivery?.linkedChildId;
            final linkedChild = childId != null
                ? _allPatients.where((p) => p.id == childId).firstOrNull
                : null;
            final hasLinkedChild = linkedChild != null;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: ChoiceChip(
                        label: const Text('PNC Mother Checkup'),
                        selected: _pncSubTab == 'MOTHER',
                        onSelected: (val) {
                          if (val) setState(() => _pncSubTab = 'MOTHER');
                        },
                      ),
                    ),
                    const SizedBox(width: GSSpacing.sm),
                    Expanded(
                      child: ChoiceChip(
                        label: Text(
                          hasLinkedChild
                              ? 'PNC Newborn (${linkedChild.fullName})'
                              : 'PNC Newborn (identity link pending)',
                        ),
                        selected: _pncSubTab == 'CHILD',
                        onSelected: hasLinkedChild
                            ? (val) {
                                if (val) setState(() => _pncSubTab = 'CHILD');
                              }
                            : null,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: GSSpacing.md),
                if (!hasLinkedChild) ...[
                  const GuardBanner(
                    title: 'Newborn PNC temporarily unavailable',
                    message:
                        'Newborn observations cannot be saved until delivery creates a linked newborn patient identity. Use the authorised newborn workflow instead.',
                    severity: GuardBannerSeverity.warning,
                  ),
                  const SizedBox(height: GSSpacing.xs),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: OutlinedButton.icon(
                      onPressed: () => _showLinkNewbornDialog(context),
                      icon: const Icon(Icons.person_add_alt_1, size: 16),
                      label: const Text('Register / Link Newborn Record'),
                    ),
                  ),
                  const SizedBox(height: GSSpacing.md),
                ] else ...[
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.green.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(
                          color: Colors.green.withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.child_care,
                            size: 18, color: Colors.green),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Linked Infant: ${linkedChild.fullName} (${linkedChild.folderNumber})',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                              color: Colors.green,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () => _showLinkNewbornDialog(context),
                          child: const Text('Change Link',
                              style: TextStyle(fontSize: 11)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: GSSpacing.md),
                ],
              ],
            );
          },
        ),
        _sectionHeader(context, '1. SELECT CLIENT & VISIT TIMING'),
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
              PatientSearchField(
                patients: _femalePatients,
                selectedPatient: _selectedPncPatient,
                label: _pncSubTab == 'MOTHER'
                    ? 'Search postpartum mother *'
                    : 'Search mother or infant *',
                onSelected: (p) => setState(() => _selectedPncPatient = p),
              ),
              if (_selectedPncPatient != null) ...[
                const SizedBox(height: GSSpacing.md),
                HealthOsMpiBanner(
                  fullName: _selectedPncPatient!.fullName,
                  mpiId: _selectedPncPatient!.mpiId ??
                      _selectedPncPatient!.folderNumber,
                  age: _selectedPncPatient!.formattedAge,
                  sex: _selectedPncPatient!.sex,
                  address: _selectedPncPatient!.community,
                  phone: _selectedPncPatient!.phone,
                  nhisNumber: _selectedPncPatient!.nhisNumber,
                  sponsorType: _selectedPncPatient!.sponsorType,
                  visitBadge:
                      'PNC ENCOUNTER (${_pncSubTab == "MOTHER" ? "MATERNAL" : "INFANT"})',
                ),
              ],
              const SizedBox(height: GSSpacing.md),
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: _pncTiming,
                decoration: const InputDecoration(
                  labelText: 'National PNC Contact Schedule (GHS) *',
                ),
                items: const [
                  DropdownMenuItem(
                    value: 'Contact 1: First 24 Hours Postpartum',
                    child: Text('Contact 1: First 24 Hours Postpartum'),
                  ),
                  DropdownMenuItem(
                    value: 'Contact 2: Day 3 (48-72h Check)',
                    child: Text('Contact 2: Day 3 (48-72h Check)'),
                  ),
                  DropdownMenuItem(
                    value: 'Contact 3: Day 7-14 (Week 1-2 Check)',
                    child: Text('Contact 3: Day 7-14 (Week 1-2 Check)'),
                  ),
                  DropdownMenuItem(
                    value: 'Contact 4: Week 6 (42 Days - Final / FP)',
                    child: Text('Contact 4: Week 6 (42 Days - Final / FP)'),
                  ),
                ],
                onChanged: (v) => setState(() => _pncTiming = v ?? _pncTiming),
              ),
            ],
          ),
        ),
        const SizedBox(height: GSSpacing.md),
        if (_pncSubTab == 'MOTHER') ...[
          _sectionHeader(context, '2. MATERNAL RECOVERY & EXAMINATION'),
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
                TextFormField(
                  initialValue: _pncMaternalSys?.toString() ?? '',
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Systolic BP (mmHg) *',
                  ),
                  onChanged: (v) => _pncMaternalSys = int.tryParse(v),
                ),
                const SizedBox(height: GSSpacing.md),
                TextFormField(
                  initialValue: _pncMaternalDia?.toString() ?? '',
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Diastolic BP (mmHg) *',
                  ),
                  onChanged: (v) => _pncMaternalDia = int.tryParse(v),
                ),
                const SizedBox(height: GSSpacing.md),
                TextFormField(
                  controller: _pncPulseCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Pulse (bpm)'),
                ),
                const SizedBox(height: GSSpacing.md),
                TextFormField(
                  initialValue: _pncMaternalTemp?.toString() ?? '',
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Temp (°C)'),
                  onChanged: (v) => _pncMaternalTemp = double.tryParse(v),
                ),
                const SizedBox(height: GSSpacing.md),
                TextFormField(
                  controller: _pncWeightCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Weight (kg)'),
                ),
                const SizedBox(height: GSSpacing.md),
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _pncUrineProtein,
                  decoration: const InputDecoration(labelText: 'Urine Protein'),
                  items: const [
                    DropdownMenuItem(value: 'NIL', child: Text('Nil / -')),
                    DropdownMenuItem(value: 'TRACE', child: Text('Trace')),
                    DropdownMenuItem(value: '+', child: Text('+')),
                    DropdownMenuItem(value: '++', child: Text('++')),
                    DropdownMenuItem(value: '+++', child: Text('+++')),
                  ],
                  onChanged: (v) => setState(() => _pncUrineProtein = v),
                ),
                const SizedBox(height: GSSpacing.md),
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _pncUrineSugar,
                  decoration: const InputDecoration(labelText: 'Urine Sugar'),
                  items: const [
                    DropdownMenuItem(value: 'NIL', child: Text('Nil / -')),
                    DropdownMenuItem(value: 'TRACE', child: Text('Trace')),
                    DropdownMenuItem(value: '+', child: Text('+')),
                    DropdownMenuItem(value: '++', child: Text('++')),
                    DropdownMenuItem(value: '+++', child: Text('+++')),
                  ],
                  onChanged: (v) => setState(() => _pncUrineSugar = v),
                ),
                const SizedBox(height: GSSpacing.md),
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _pncFundalInvolution,
                  decoration: const InputDecoration(
                    labelText: 'Fundal Involution & Tone',
                  ),
                  items: const [
                    DropdownMenuItem(
                      value:
                          'Well-contracted, 2 finger breadths below umbilicus',
                      child: Text('Well-contracted, 2fb below umbilicus'),
                    ),
                    DropdownMenuItem(
                      value: 'Subinvoluted (boggy / enlarged)',
                      child: Text('Subinvoluted (boggy / enlarged)'),
                    ),
                    DropdownMenuItem(
                      value: 'Tender on palpation',
                      child: Text('Tender on palpation'),
                    ),
                  ],
                  onChanged: (v) => setState(
                    () => _pncFundalInvolution = v ?? _pncFundalInvolution,
                  ),
                ),
                const SizedBox(height: GSSpacing.md),
                TextFormField(
                  controller: _pncFundalHeightCtrl,
                  keyboardType: TextInputType.number,
                  decoration:
                      const InputDecoration(labelText: 'Fundal Height (cm)'),
                ),
                const SizedBox(height: GSSpacing.md),
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _pncLochia,
                  decoration: const InputDecoration(
                    labelText: 'Lochia Characteristics *',
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'Lochia Rubra, normal volume, no foul odor',
                      child: Text('Lochia Rubra, normal volume, no foul odor'),
                    ),
                    DropdownMenuItem(
                      value: 'Lochia Serosa (pinkish/brown, normal)',
                      child: Text('Lochia Serosa (pinkish/brown, normal)'),
                    ),
                    DropdownMenuItem(
                      value: 'Lochia Alba (whitish, normal)',
                      child: Text('Lochia Alba (whitish, normal)'),
                    ),
                    DropdownMenuItem(
                      value: 'Heavy / persistent bleeding (Alert)',
                      child: Text('Heavy / persistent bleeding (Alert)'),
                    ),
                    DropdownMenuItem(
                      value: 'Foul-smelling (lochia purulenta - Sepsis Alert)',
                      child: Text(
                          'Foul-smelling (lochia purulenta - Sepsis Alert)'),
                    ),
                  ],
                  onChanged: (v) =>
                      setState(() => _pncLochia = v ?? _pncLochia),
                ),
                const SizedBox(height: GSSpacing.md),
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _pncBreastfeeding,
                  decoration: const InputDecoration(
                    labelText: 'Breasts & Nipples',
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'Colostrum / mature milk flowing, latching well',
                      child: Text('Soft, milk flowing, latching well'),
                    ),
                    DropdownMenuItem(
                      value: 'Engorgement (tender breasts)',
                      child: Text('Engorgement (tender breasts)'),
                    ),
                    DropdownMenuItem(
                      value: 'Mastitis / cracked nipples',
                      child: Text('Mastitis / cracked nipples'),
                    ),
                    DropdownMenuItem(
                      value: 'Difficulty latching',
                      child: Text('Difficulty latching'),
                    ),
                  ],
                  onChanged: (v) => setState(
                    () => _pncBreastfeeding = v ?? _pncBreastfeeding,
                  ),
                ),
                const SizedBox(height: GSSpacing.md),
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _pncPerineum,
                  decoration: const InputDecoration(
                    labelText: 'Perineum / CS Incision',
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'Healing cleanly, no discharge or dehiscence',
                      child: Text('Clean / Healing cleanly'),
                    ),
                    DropdownMenuItem(
                      value: 'Episiotomy / tear suture healing',
                      child: Text('Sutures intact / healing'),
                    ),
                    DropdownMenuItem(
                      value: 'Infected / gaping wound',
                      child: Text('Infected / gaping (Alert)'),
                    ),
                  ],
                  onChanged: (v) =>
                      setState(() => _pncPerineum = v ?? _pncPerineum),
                ),
                const SizedBox(height: GSSpacing.md),
                const Divider(),
                const SizedBox(height: GSSpacing.xs),
                Text(
                  'MATERNAL MENTAL HEALTH SCREENING (BOOKLET P. 25 PROMPT)',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                    color: brand.primary,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: GSSpacing.xs),
                Material(
                  type: MaterialType.transparency,
                  child: SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Have you observed any unusual change in your mood or feelings?',
                      style:
                          TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                    ),
                    subtitle: const Text(
                      'Screening prompt for postpartum depression / anxiety (directs clinical escalation)',
                      style: TextStyle(fontSize: 11),
                    ),
                    value: _pncMoodChanges,
                    onChanged: (v) => setState(() => _pncMoodChanges = v),
                  ),
                ),
                if (_pncMoodChanges) ...[
                  const SizedBox(height: GSSpacing.xs),
                  TextFormField(
                    controller: _pncMoodNotesCtrl,
                    decoration: const InputDecoration(
                      labelText:
                          'Mood Screening Escalation Notes / Action Taken',
                      prefixIcon: Icon(Icons.psychology, size: 20),
                      hintText: 'e.g. Counseled, referred for midwife review',
                    ),
                  ),
                ],
                const SizedBox(height: GSSpacing.md),
                const Divider(),
                const SizedBox(height: GSSpacing.xs),
                Text(
                  'POSTPARTUM INVESTIGATIONS & FAMILY PLANNING (BOOKLET P. 25)',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                    color: brand.primary,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: GSSpacing.sm),
                TextFormField(
                  controller: _pncHbCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Postpartum Hb (g/dL)',
                    prefixIcon: Icon(Icons.bloodtype, size: 20),
                  ),
                ),
                const SizedBox(height: GSSpacing.md),
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _pncHivRetestResult,
                  decoration: const InputDecoration(
                    labelText: 'HIV Retest (Offer if not done)',
                    prefixIcon: Icon(Icons.shield, size: 20),
                  ),
                  items: const [
                    DropdownMenuItem(
                        value: 'NON_REACTIVE', child: Text('Non-Reactive')),
                    DropdownMenuItem(
                        value: 'REACTIVE', child: Text('Reactive')),
                    DropdownMenuItem(
                        value: 'DECLINED', child: Text('Declined')),
                    DropdownMenuItem(
                        value: 'NOT_DONE', child: Text('Not Done')),
                  ],
                  onChanged: (v) => setState(() => _pncHivRetestResult = v),
                ),
                const SizedBox(height: GSSpacing.md),
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _pncFpCounseling,
                  decoration: const InputDecoration(
                    labelText: 'Family Planning Method & Counseling',
                    prefixIcon: Icon(Icons.favorite_border, size: 20),
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'Progestin-Only Pill (POP)',
                      child: Text('Progestin-Only Pill (POP)'),
                    ),
                    DropdownMenuItem(
                      value: 'Lactational Amenorrhea Method (LAM)',
                      child: Text('Lactational Amenorrhea Method (LAM)'),
                    ),
                    DropdownMenuItem(
                      value: 'Depo-Provera / Sayana Press',
                      child: Text('Depo-Provera / Sayana Press'),
                    ),
                    DropdownMenuItem(
                      value: 'Implants (Jadelle / Implanon)',
                      child: Text('Implants (Jadelle / Implanon)'),
                    ),
                    DropdownMenuItem(
                      value: 'Male / Female Condoms',
                      child: Text('Male / Female Condoms'),
                    ),
                    DropdownMenuItem(
                      value: 'Counselled - Decision Deferred',
                      child: Text('Counselled - Decision Deferred'),
                    ),
                  ],
                  onChanged: (v) =>
                      setState(() => _pncFpCounseling = v ?? _pncFpCounseling),
                ),
                const SizedBox(height: GSSpacing.md),
                TextFormField(
                  controller: _pncIfaDaysCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'IFA Days Supplied',
                    prefixIcon: Icon(Icons.medication, size: 20),
                  ),
                ),
                const SizedBox(height: GSSpacing.md),
                HealthOSDatePickerField(
                  controller: _pncNextVisitCtrl,
                  label: 'Next Appointment Date',
                  prefixIcon: Icons.calendar_today,
                ),
                const SizedBox(height: GSSpacing.md),
                TextFormField(
                  controller: _pncMotherIcdCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Primary PNC diagnosis (ICD-10) *',
                    hintText: 'e.g. Z39.2 - Routine postpartum follow-up',
                  ),
                ),
                const SizedBox(height: GSSpacing.md),
                TextFormField(
                  controller: _pncMotherNotesCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Maternal Postpartum Observations / Notes',
                  ),
                ),
                const SizedBox(height: GSSpacing.md),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton.icon(
                    onPressed: _savePncVisit,
                    icon: const Icon(Icons.check),
                    label: const Text('Save PNC Mother Record'),
                  ),
                ),
              ],
            ),
          ),
        ] else ...[
          _sectionHeader(context, '2. NEWBORN / INFANT EVALUATION'),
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
                TextFormField(
                  controller: _pncInfantWeightCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Current Infant Weight (kg) *',
                  ),
                ),
                const SizedBox(height: GSSpacing.md),
                TextFormField(
                  controller: _pncInfantTempCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Infant Temperature (°C)',
                  ),
                ),
                const SizedBox(height: GSSpacing.md),
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _pncFeeding,
                  decoration: const InputDecoration(
                    labelText: 'Infant Feeding Status',
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'Exclusive breastfeeding',
                      child: Text('Exclusive breastfeeding'),
                    ),
                    DropdownMenuItem(
                      value: 'Replacement feeding',
                      child: Text('Replacement feeding'),
                    ),
                    DropdownMenuItem(
                      value: 'Poor suckling / difficulty feeding',
                      child: Text('Poor suckling / difficulty feeding'),
                    ),
                  ],
                  onChanged: (v) =>
                      setState(() => _pncFeeding = v ?? _pncFeeding),
                ),
                const SizedBox(height: GSSpacing.md),
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _pncCordCare,
                  decoration: const InputDecoration(
                    labelText: 'Umbilical Cord Care',
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'Clean and dry, 7.1% Chlorhexidine gel applied',
                      child: Text(
                        'Clean and dry, 7.1% Chlorhexidine gel applied',
                      ),
                    ),
                    DropdownMenuItem(
                      value: 'Moist / slight redness',
                      child: Text('Moist / slight redness'),
                    ),
                    DropdownMenuItem(
                      value: 'Infected cord (pus / erythema - Referred)',
                      child: Text('Infected cord (pus / erythema - Referred)'),
                    ),
                  ],
                  onChanged: (v) =>
                      setState(() => _pncCordCare = v ?? _pncCordCare),
                ),
                const SizedBox(height: GSSpacing.md),
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _pncJaundice,
                  decoration: const InputDecoration(
                    labelText: 'Neonatal Jaundice Check',
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'No clinical jaundice (Kramer Zone 0)',
                      child: Text('No clinical jaundice (Kramer Zone 0)'),
                    ),
                    DropdownMenuItem(
                      value: 'Mild facial jaundice (Kramer Zone 1)',
                      child: Text('Mild facial jaundice (Kramer Zone 1)'),
                    ),
                    DropdownMenuItem(
                      value: 'Severe jaundice (trunk/limbs - Referred)',
                      child: Text('Severe jaundice (trunk/limbs - Referred)'),
                    ),
                  ],
                  onChanged: (v) =>
                      setState(() => _pncJaundice = v ?? _pncJaundice),
                ),
                const SizedBox(height: GSSpacing.md),
                Material(
                  type: MaterialType.transparency,
                  child: CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Birth Immunizations Administered (BCG & OPV-0)',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    tristate: true,
                    value: _pncImmunizations,
                    onChanged: (v) => setState(() => _pncImmunizations = v),
                  ),
                ),
                const SizedBox(height: GSSpacing.sm),
                TextFormField(
                  controller: _pncChildNotesCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Infant Observations',
                  ),
                ),
                const SizedBox(height: GSSpacing.md),
                TextFormField(
                  controller: _pncChildIcdCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Newborn PNC diagnosis (ICD-10) *',
                    hintText: 'e.g. Z76.2 - Routine child health examination',
                  ),
                ),
                const SizedBox(height: GSSpacing.md),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton.icon(
                    onPressed: _savePncVisit,
                    icon: const Icon(Icons.check),
                    label: const Text('Save PNC Newborn Record'),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: GSSpacing.lg),
        _sectionHeader(context, 'RECORDED PNC VISITS (${_pncVisits.length})'),
        const SizedBox(height: GSSpacing.sm),
        ..._pncVisits.map((p) {
          final isMother = p.target == 'MOTHER';
          return Container(
            margin: const EdgeInsets.only(bottom: GSSpacing.sm),
            padding: const EdgeInsets.all(GSSpacing.md),
            decoration: BoxDecoration(
              color: brand.cardSolid,
              borderRadius: BorderRadius.circular(brand.cardRadius),
              border: Border.all(color: brand.border),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'PNC (${isMother ? "Mother" : "Newborn"}): ${p.patientId} • ${p.timing}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      if (isMother)
                        Text(
                          'BP: ${p.maternalSys ?? "-"}/${p.maternalDia ?? "-"} • Fundus: ${p.fundalInvolution ?? "Normal"} • Mood: ${p.moodChangesObserved ? "Alert" : "Normal"}',
                          style: TextStyle(fontSize: 12, color: brand.muted),
                        )
                      else
                        Text(
                          'Weight: ${p.newbornWeightKg ?? "-"} kg • Cord: ${p.cordStatus}',
                          style: TextStyle(fontSize: 12, color: brand.muted),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(p.visitDate.toIso8601String().substring(0, 10)),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _sectionHeader(BuildContext context, String text) {
    final brand = Theme.of(context).extension<GSBrandExtension>() ??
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
