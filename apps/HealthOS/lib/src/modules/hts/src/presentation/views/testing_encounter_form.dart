import 'package:flutter/material.dart';
import '../../domain/hts_models.dart';
import '../../domain/hts_engine.dart';
import '../../domain/hts_logistics.dart';
import '../../domain/hts_referral.dart';
import '../../domain/operation_codes.dart';
import '../../data/hts_repository.dart';
import '../widgets/hts_form_widgets.dart';

class TestingEncounterForm extends StatefulWidget {
  final HtsRepository repository;
  final HtsPatientIdentity patient;
  final String facilityId;
  final String facilityName;
  final String currentWorkerName;
  final VoidCallback onCancel;
  final void Function(HtsEpisode episode) onEncounterSaved;
  final void Function(HtsConfidentialReferral referral)? onInitiateReferral;

  const TestingEncounterForm({
    super.key,
    required this.repository,
    required this.patient,
    required this.facilityId,
    required this.facilityName,
    required this.currentWorkerName,
    required this.onCancel,
    required this.onEncounterSaved,
    this.onInitiateReferral,
  });

  @override
  State<TestingEncounterForm> createState() => _TestingEncounterFormState();
}

class _TestingEncounterFormState extends State<TestingEncounterForm> {
  // Protocol gate (default true in clinical evaluation mode, toggleable)
  bool _protocolActive = true;

  // Pre-test counselling & demographics
  bool _informedConsent = true;
  bool _preTestInfoProvided = true;
  DateTime _visitDate = DateTime.now();
  String _entryPoint = '4 Provider Initiated';
  String _serviceLocation = '1 Health Facility';
  String _testingPoint = '1  OPD';
  String _testingModality = '1  OPD';
  String _clientType = '1  General POP';
  bool _previouslyTestedPositive = false;

  bool _loadingLots = true;

  // Selected lots
  HtsKitLot? _a1Lot;
  HtsKitLot? _a2Lot;
  HtsKitLot? _a3Lot;

  // Assay results
  String? _a1Result; // 'REACTIVE', 'NON_REACTIVE', 'INVALID'
  String? _a2Result;
  String? _a3Result;

  // Post-test
  bool _postTestCounselling = true;
  bool _linkedToCare = false;
  bool _linkedToPrevention = false;
  String? _preventionServiceType;
  String? _hivType;
  final TextEditingController _commentsCtrl = TextEditingController();
  final TextEditingController _providerCtrl = TextEditingController();
  String _organisation = '1  Health Facility';

  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _providerCtrl.text = widget.currentWorkerName;
    _loadLots();
  }

  Future<void> _loadLots() async {
    setState(() => _loadingLots = true);
    final allLots = await widget.repository.getKitLots(facilityId: widget.facilityId);
    if (mounted) {
      setState(() {
        _a1Lot = HtsFefoSelector.selectBestLot(allLots, 'STANDARD_Q_HIV');
        _a2Lot = HtsFefoSelector.selectBestLot(allLots, 'ORAQUICK_HIV');
        _a3Lot = HtsFefoSelector.selectBestLot(allLots, 'ABBOTT_BIOLINE_HIV');
        _loadingLots = false;
      });
    }
  }

  List<HtsAssayAttempt> _buildCurrentAttempts(String episodeId) {
    final attempts = <HtsAssayAttempt>[];
    if (_a1Result != null && _a1Lot != null) {
      attempts.add(HtsAssayAttempt(
        id: 'att-1-$episodeId',
        episodeId: episodeId,
        position: 'A1',
        result: _a1Result!,
        kitName: _a1Lot!.displayName,
        kitManufacturer: 'SD Biosensor',
        lotId: _a1Lot!.id,
        specimenType: 'Capillary whole blood',
        performedBy: _providerCtrl.text.trim(),
        performedAt: DateTime.now(),
      ));
    }
    if (_a2Result != null && _a2Lot != null) {
      attempts.add(HtsAssayAttempt(
        id: 'att-2-$episodeId',
        episodeId: episodeId,
        position: 'A2',
        result: _a2Result!,
        kitName: _a2Lot!.displayName,
        kitManufacturer: 'OraSure',
        lotId: _a2Lot!.id,
        specimenType: 'Capillary whole blood',
        performedBy: _providerCtrl.text.trim(),
        performedAt: DateTime.now(),
      ));
    }
    if (_a3Result != null && _a3Lot != null) {
      attempts.add(HtsAssayAttempt(
        id: 'att-3-$episodeId',
        episodeId: episodeId,
        position: 'A3',
        result: _a3Result!,
        kitName: _a3Lot!.displayName,
        kitManufacturer: 'Abbott',
        lotId: _a3Lot!.id,
        specimenType: 'Capillary whole blood',
        performedBy: _providerCtrl.text.trim(),
        performedAt: DateTime.now(),
      ));
    }
    return attempts;
  }

  HtsEngineResult _evaluateCurrentAlgorithm() {
    final attempts = _buildCurrentAttempts('temp');
    return HtsTestingEngine.nextAssay(
      attempts: attempts,
      protocolActive: _protocolActive,
      ageMonths: widget.patient.computedAgeYears * 12,
      previouslyPositive: _previouslyTestedPositive,
    );
  }

  bool get _isInfant => (widget.patient.computedAgeYears * 12) < 18;

  Future<void> _handleSave() async {
    if (!_informedConsent) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Informed consent is required before recording testing encounter.')),
      );
      return;
    }

    if (_a1Result == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please record at least Assay 1 result before saving.')),
      );
      return;
    }

    final eval = _evaluateCurrentAlgorithm();
    if (eval.nextAssayPosition != null && eval.interpretation == HtsInterpretation.pending) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Clinical algorithm requires assay ${eval.nextAssayPosition}. Please complete all indicated tests.')),
      );
      return;
    }

    setState(() => _isSaving = true);

    final episodeId = 'ep-${DateTime.now().millisecondsSinceEpoch}';
    final attempts = _buildCurrentAttempts(episodeId);

    // Format register row
    final visitDateStr =
        '${_visitDate.day.toString().padLeft(2, '0')}/${_visitDate.month.toString().padLeft(2, '0')}/${_visitDate.year}';

    String finalRegisterResult;
    if (eval.interpretation == HtsInterpretation.hivPositive) {
      finalRegisterResult = 'Positive';
    } else if (eval.interpretation == HtsInterpretation.hivNegative) {
      finalRegisterResult = 'Negative';
    } else if (eval.interpretation == HtsInterpretation.inconclusive) {
      finalRegisterResult = 'Indeterminate';
    } else {
      finalRegisterResult = eval.interpretation.code;
    }

    final registerRow = HtcRegisterRow2025(
      dateOfVisit: visitDateStr,
      clientName: widget.patient.fullName,
      phoneNumber: widget.patient.phone,
      traceableAddress: widget.patient.address,
      registrationNumber: widget.patient.folderNumber,
      nhisNumber: widget.patient.nhisNumber,
      ecowasGhanaCardNumber: widget.patient.ghanaCard,
      sex: widget.patient.sex,
      dateOfBirthOrAge: '${widget.patient.computedAgeYears}',
      maritalStatus: 'N/A',
      entryPoint: _entryPoint,
      serviceLocation: _serviceLocation,
      testingPoint: _testingPoint,
      testingModality: _testingModality,
      clientType: _clientType,
      assay1StandardQ: _a1Result == 'REACTIVE'
          ? 'Reactive'
          : (_a1Result == 'NON_REACTIVE' ? 'Non Reactive' : 'Invalid'),
      assay2OraQuick: _a2Result == null
          ? null
          : (_a2Result == 'REACTIVE'
              ? 'Reactive'
              : (_a2Result == 'NON_REACTIVE' ? 'Non Reactive' : 'Invalid')),
      assay3AbbottBioline: _a3Result == null
          ? null
          : (_a3Result == 'REACTIVE'
              ? 'Reactive'
              : (_a3Result == 'NON_REACTIVE' ? 'Non Reactive' : 'Invalid')),
      finalTestResult: finalRegisterResult,
      hivType: _hivType,
      previouslyTestedPositive: _previouslyTestedPositive,
      linkedToHivCare: _linkedToCare,
      linkedToPrevention: _linkedToPrevention,
      preventionServiceType: _preventionServiceType,
      comments: _commentsCtrl.text.trim().isEmpty ? null : _commentsCtrl.text.trim(),
      serviceProviderName: _providerCtrl.text.trim().isEmpty
          ? widget.currentWorkerName
          : _providerCtrl.text.trim(),
      organisation: _organisation,
    );

    final episode = HtsEpisode(
      id: episodeId,
      facilityId: widget.facilityId,
      patientId: widget.patient.id,
      protocolId: 'ghana-hts-algorithm-2022',
      visitDate: _visitDate,
      workflowState: eval.interpretation == HtsInterpretation.hivPositive ? 'requires_referral' : 'closed',
      protocolStatus: _protocolActive ? 'approved_active' : 'not_approved',
      counselling: CounsellingRecord(
        informedConsent: _informedConsent,
        preTestInformationProvided: _preTestInfoProvided,
        postTestCounsellingProvided: _postTestCounselling,
        dateCounselled: _visitDate,
        providerId: _providerCtrl.text.trim(),
      ),
      attempts: attempts,
      registerRow: registerRow,
      finalInterpretation: eval.interpretation.code,
      createdBy: _providerCtrl.text.trim(),
      createdAt: DateTime.now(),
    );

    await widget.repository.saveEpisode(episode);

    if (mounted) {
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('HTS Encounter saved and recorded in HTC Register.')),
      );
      widget.onEncounterSaved(episode);
    }
  }

  void _triggerReferral(HtsEngineResult eval) {
    final reasonCode = eval.interpretation == HtsInterpretation.referForVirologicalTesting
        ? HtsReferralReason.infantVirologicalTesting.code
        : (eval.interpretation == HtsInterpretation.inconclusive
            ? HtsReferralReason.discrepantInconclusive.code
            : HtsReferralReason.positiveAlgorithmRequiresIndependentVerification.code);

    final ref = HtsConfidentialReferral(
      id: 'ref-${DateTime.now().millisecondsSinceEpoch}',
      sourceFacilityId: widget.facilityId,
      sourceFacilityName: widget.facilityName,
      destinationFacilityId: 'fac-health-centre-01',
      destinationFacilityName: 'Nearest Health Centre',
      patientId: widget.patient.id,
      clientName: widget.patient.fullName,
      folderNumber: widget.patient.folderNumber,
      sourceEpisodeId: 'pending',
      reason: reasonCode,
      status: 'sent',
      clinicalNotes: 'Encounter interpretation: ${eval.interpretation}. Reactive testing results recorded on serial algorithm.',
      referringWorkerName: _providerCtrl.text.trim(),
      createdAt: DateTime.now(),
    );

    if (widget.onInitiateReferral != null) {
      widget.onInitiateReferral!(ref);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loadingLots) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: CircularProgressIndicator(),
        ),
      );
    }

    final theme = Theme.of(context);
    final eval = _evaluateCurrentAlgorithm();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Patient Header Card
        Card(
          color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: theme.colorScheme.primary,
                  foregroundColor: theme.colorScheme.onPrimary,
                  child: const Icon(Icons.person),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.patient.fullName,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        'Folder: ${widget.patient.folderNumber}  •  ${widget.patient.sex}, ${widget.patient.computedAgeYears} yrs',
                        style: theme.textTheme.bodySmall,
                      ),
                      if (widget.patient.nhisNumber != null)
                        Text(
                          'NHIS: ${widget.patient.nhisNumber}',
                          style: theme.textTheme.bodySmall?.copyWith(fontSize: 11),
                        ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: widget.onCancel,
                  child: const Text('Change Client'),
                ),
              ],
            ),
          ),
        ),

        // Safeguards Banners
        if (_previouslyTestedPositive)
          HtsGuardBanner(
            title: 'Safeguard Alert: Known Positive Client',
            message:
                'Client has previously tested HIV positive. Rapid screening algorithm is contraindicated. Do not re-test. Link immediately to ART retention, viral load monitoring, and clinical care.',
            action: FilledButton.tonal(
              onPressed: () => _triggerReferral(eval),
              child: const Text('Refer for ART Linkage & Care'),
            ),
          ),

        if (_isInfant)
          HtsGuardBanner(
            title: 'Safeguard Alert: Infant Under 18 Months',
            message:
                'Client is under 18 months of age. Rapid antibody assays cannot determine HIV status due to maternal antibody transfer. National guidelines mandate immediate virological DNA-PCR testing (DBS).',
            action: FilledButton.tonal(
              onPressed: () => _triggerReferral(eval),
              child: const Text('Refer for Infant DNA-PCR Testing'),
            ),
          ),

        // Protocol Activation Gate Card
        Card(
          margin: const EdgeInsets.symmetric(vertical: 8),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Icon(
                  _protocolActive ? Icons.verified_user : Icons.gpp_maybe,
                  color: _protocolActive ? Colors.green : Colors.orange,
                  size: 28,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _protocolActive
                            ? 'Approved Ghana HTS Algorithm Active'
                            : 'Protocol Gate: Activation Required',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        _protocolActive
                            ? 'Three-assay serial testing active (Standard Q → OraQuick → Abbott Bioline)'
                            : 'Automatic interpretation blocked per Terra protocol safeguard',
                        style: theme.textTheme.bodySmall?.copyWith(fontSize: 11),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: _protocolActive,
                  onChanged: (v) => setState(() => _protocolActive = v),
                ),
              ],
            ),
          ),
        ),

        const HtsSectionTitle('1. Pre-Test Counselling & Context', icon: Icons.psychology_outlined),

        HtsCardField(
          label: 'Informed Consent Obtained *',
          child: HtsOptionChips<bool>(
            options: const [(true, 'Yes, Consent Given'), (false, 'No Consent')],
            selected: _informedConsent,
            onSelected: (v) => setState(() => _informedConsent = v),
          ),
        ),

        HtsCardField(
          label: 'Pre-Test Information Provided *',
          child: HtsOptionChips<bool>(
            options: const [(true, 'Yes, Provided'), (false, 'No')],
            selected: _preTestInfoProvided,
            onSelected: (v) => setState(() => _preTestInfoProvided = v),
          ),
        ),

        HtsCardField(
          label: 'Previous HIV Positive Diagnosis?',
          child: HtsOptionChips<bool>(
            options: const [(false, 'No / Unknown'), (true, 'Yes, Previously Positive')],
            selected: _previouslyTestedPositive,
            onSelected: (v) => setState(() => _previouslyTestedPositive = v),
          ),
        ),

        HtsCardField(
          label: 'Entry Point',
          child: HtsStringChips(
            options: HtsOperationCodes.entryPointOptions,
            selected: _entryPoint,
            onSelected: (v) => setState(() => _entryPoint = v),
          ),
        ),

        HtsCardField(
          label: 'Testing Point',
          child: HtsStringChips(
            options: HtsOperationCodes.testingPointOptions,
            selected: _testingPoint,
            onSelected: (v) => setState(() => _testingPoint = v),
          ),
        ),

        HtsCardField(
          label: 'Testing Modality',
          child: HtsStringChips(
            options: HtsOperationCodes.testingModalityOptions,
            selected: _testingModality,
            onSelected: (v) => setState(() => _testingModality = v),
          ),
        ),

        HtsCardField(
          label: 'Client Category / Population',
          child: HtsStringChips(
            options: HtsOperationCodes.clientCategoryOptions,
            selected: _clientType,
            onSelected: (v) => setState(() => _clientType = v),
          ),
        ),

        const HtsSectionTitle('2. Rapid Serial Testing Algorithm', icon: Icons.science_outlined),

        // Assay 1 Section
        Card(
          margin: const EdgeInsets.only(bottom: 14),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Assay 1: Standard Q (Screening)',
                      style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const Chip(label: Text('A1', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold))),
                  ],
                ),
                const SizedBox(height: 10),
                if (_a1Lot != null) ...[
                  Text(
                    'Selected Lot: ${_a1Lot!.lotNumber} (Expires: ${_a1Lot!.expiryDate.toIso8601String().split('T').first})',
                    style: theme.textTheme.bodySmall,
                  ),
                  Text(
                    'Stock Available: ${_a1Lot!.quantityOnHand} units  •  FEFO Recommended',
                    style: theme.textTheme.bodySmall?.copyWith(color: Colors.green.shade800),
                  ),
                ],
                const SizedBox(height: 12),
                HtsCardField(
                  label: 'Assay 1 Result *',
                  child: HtsOptionChips<String?>(
                    options: const [
                      ('NON_REACTIVE', 'Non-Reactive'),
                      ('REACTIVE', 'Reactive'),
                      ('INVALID', 'Invalid'),
                    ],
                    selected: _a1Result,
                    onSelected: (v) => setState(() {
                      _a1Result = v;
                      if (v != 'REACTIVE') {
                        _a2Result = null;
                        _a3Result = null;
                      }
                    }),
                  ),
                ),
              ],
            ),
          ),
        ),

        // Assay 2 Section (Conditional)
        if (_a1Result == 'REACTIVE' || _a1Result == 'INVALID')
          Card(
            margin: const EdgeInsets.only(bottom: 14),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Assay 2: OraQuick (Confirmatory)',
                        style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const Chip(label: Text('A2', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold))),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (_a2Lot != null) ...[
                    Text(
                      'Selected Lot: ${_a2Lot!.lotNumber} (Expires: ${_a2Lot!.expiryDate.toIso8601String().split('T').first})',
                      style: theme.textTheme.bodySmall,
                    ),
                    Text(
                      'Stock Available: ${_a2Lot!.quantityOnHand} units',
                      style: theme.textTheme.bodySmall?.copyWith(color: Colors.green.shade800),
                    ),
                  ],
                  const SizedBox(height: 12),
                  HtsCardField(
                    label: 'Assay 2 Result *',
                    child: HtsOptionChips<String?>(
                      options: const [
                        ('REACTIVE', 'Reactive'),
                        ('NON_REACTIVE', 'Non-Reactive'),
                        ('INVALID', 'Invalid'),
                      ],
                      selected: _a2Result,
                      onSelected: (v) => setState(() {
                        _a2Result = v;
                        if (v == null) _a3Result = null;
                      }),
                    ),
                  ),
                ],
              ),
            ),
          ),

        // Assay 3 Section (Conditional)
        if (eval.nextAssayPosition == 'A3' || _a3Result != null)
          Card(
            margin: const EdgeInsets.only(bottom: 14),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Assay 3: Abbott / SD Bioline (Tie-breaker)',
                        style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const Chip(label: Text('A3', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold))),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (_a3Lot != null) ...[
                    Text(
                      'Selected Lot: ${_a3Lot!.lotNumber} (Expires: ${_a3Lot!.expiryDate.toIso8601String().split('T').first})',
                      style: theme.textTheme.bodySmall,
                    ),
                    Text(
                      'Stock Available: ${_a3Lot!.quantityOnHand} units',
                      style: theme.textTheme.bodySmall?.copyWith(color: Colors.green.shade800),
                    ),
                  ],
                  const SizedBox(height: 12),
                  HtsCardField(
                    label: 'Assay 3 Result *',
                    child: HtsOptionChips<String?>(
                      options: const [
                        ('REACTIVE', 'Reactive'),
                        ('NON_REACTIVE', 'Non-Reactive'),
                        ('INVALID', 'Invalid'),
                      ],
                      selected: _a3Result,
                      onSelected: (v) => setState(() => _a3Result = v),
                    ),
                  ),
                ],
              ),
            ),
          ),

        // Algorithm Evaluation Summary Card
        Card(
          color: theme.colorScheme.primaryContainer.withValues(alpha: 0.4),
          margin: const EdgeInsets.only(bottom: 16),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Algorithm Interpretation:',
                      style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: eval.interpretation == HtsInterpretation.hivPositive
                            ? Colors.red.shade100
                            : (eval.interpretation == HtsInterpretation.hivNegative ? Colors.green.shade100 : Colors.amber.shade100),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        eval.interpretation.code,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: eval.interpretation == HtsInterpretation.hivPositive
                              ? Colors.red.shade900
                              : (eval.interpretation == HtsInterpretation.hivNegative
                                  ? Colors.green.shade900
                                  : Colors.amber.shade900),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  eval.clinicalGuidance,
                  style: theme.textTheme.bodySmall,
                ),
                if (eval.interpretation == HtsInterpretation.hivPositive || eval.interpretation == HtsInterpretation.inconclusive) ...[
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: theme.colorScheme.error,
                      foregroundColor: theme.colorScheme.onError,
                    ),
                    onPressed: () => _triggerReferral(eval),
                    icon: const Icon(Icons.send_outlined),
                    label: const Text('Initiate Confidential Referral to Health Centre'),
                  ),
                ],
              ],
            ),
          ),
        ),

        const HtsSectionTitle('3. Post-Test Counselling & Linkages', icon: Icons.share_location_outlined),

        HtsCardField(
          label: 'Post-Test Counselling Provided *',
          child: HtsOptionChips<bool>(
            options: const [(true, 'Yes, Provided'), (false, 'No')],
            selected: _postTestCounselling,
            onSelected: (v) => setState(() => _postTestCounselling = v),
          ),
        ),

        if (eval.interpretation == HtsInterpretation.hivPositive) ...[
          HtsCardField(
            label: 'HIV Type',
            child: HtsStringChips(
              options: HtsOperationCodes.hivTypeOptions,
              selected: _hivType ?? HtsOperationCodes.hivTypeOptions.first,
              onSelected: (v) => setState(() => _hivType = v),
            ),
          ),
          HtsCardField(
            label: 'Linked to HIV Care (Clinical Linkage) *',
            child: HtsOptionChips<bool>(
              options: const [(true, 'Yes, Linked to Care'), (false, 'Not Yet Linked')],
              selected: _linkedToCare,
              onSelected: (v) => setState(() => _linkedToCare = v),
            ),
          ),
        ],

        if (eval.interpretation == HtsInterpretation.hivNegative) ...[
          HtsCardField(
            label: 'Linked to Prevention Services *',
            child: HtsOptionChips<bool>(
              options: const [(true, 'Yes, Linked to Prevention'), (false, 'No')],
              selected: _linkedToPrevention,
              onSelected: (v) => setState(() => _linkedToPrevention = v),
            ),
          ),
          if (_linkedToPrevention)
            HtsCardField(
              label: 'Prevention Service Type',
              child: HtsStringChips(
                options: HtsOperationCodes.preventionServiceOptions,
                selected: _preventionServiceType ?? HtsOperationCodes.preventionServiceOptions.first,
                onSelected: (v) => setState(() => _preventionServiceType = v),
              ),
            ),
        ],

        HtsCardField(
          label: 'Service Provider Name',
          child: TextField(
            controller: _providerCtrl,
            decoration: const InputDecoration(border: OutlineInputBorder(), isDense: true),
          ),
        ),

        HtsCardField(
          label: 'Comments / Remarks',
          child: TextField(
            controller: _commentsCtrl,
            maxLines: 2,
            decoration: const InputDecoration(
              hintText: 'Clinical notes, condom distribution, partner notification...',
              border: OutlineInputBorder(),
            ),
          ),
        ),

        const SizedBox(height: 16),

        FilledButton.icon(
          onPressed: _isSaving ? null : _handleSave,
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(50),
          ),
          icon: _isSaving
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.check_circle_outline),
          label: Text(_isSaving ? 'Saving Encounter...' : 'Complete & Record in HTC Register'),
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}
