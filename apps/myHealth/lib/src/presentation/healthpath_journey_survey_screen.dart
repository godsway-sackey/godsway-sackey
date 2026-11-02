import 'package:flutter/material.dart';
import '../services/myhealth_service.dart';
import '../theme/gs_brand.dart';
import '../theme/gs_spacing.dart';

/// Exhaustive N-of-1 Research Design definition with icons, tags, and protocol parameters.
class Nof1DesignOption {
  final String id;
  final String title;
  final String tag;
  final String description;
  final IconData icon;
  final Color color;
  final bool isInterventional;
  final int defaultBaselineDays;
  final int defaultPhaseDays;

  const Nof1DesignOption({
    required this.id,
    required this.title,
    required this.tag,
    required this.description,
    required this.icon,
    required this.color,
    required this.isInterventional,
    this.defaultBaselineDays = 7,
    this.defaultPhaseDays = 14,
  });
}

const List<Nof1DesignOption> kAllNof1Designs = [
  Nof1DesignOption(
    id: 'A–B design (Baseline vs Activity)',
    title: 'A–B Design (Baseline vs Activity)',
    tag: 'Simple Comparative',
    description:
        'Establish natural baseline first, then introduce an active lifestyle or therapeutic intervention to compare outcomes.',
    icon: Icons.compare_arrows_rounded,
    color: Color(0xFF0D9488),
    isInterventional: true,
    defaultBaselineDays: 7,
    defaultPhaseDays: 14,
  ),
  Nof1DesignOption(
    id: 'A–B–A reversal design (Withdrawal)',
    title: 'A–B–A Reversal Design (Withdrawal)',
    tag: 'Withdrawal Verification',
    description:
        'Baseline → Active Intervention → Withdrawal back to Baseline to verify if improvements persist or wash out.',
    icon: Icons.replay_rounded,
    color: Color(0xFF2563EB),
    isInterventional: true,
    defaultBaselineDays: 7,
    defaultPhaseDays: 7,
  ),
  Nof1DesignOption(
    id: 'A–B–A–B repeated design (Baseline / Activity / Baseline / Activity)',
    title: 'A–B–A–B Repeated Reversal Design',
    tag: 'Gold Standard',
    description:
        'Two full cycles of baseline and intervention to verify strong, reproducible personal causality without confounding.',
    icon: Icons.all_inclusive_rounded,
    color: Color(0xFF7C3AED),
    isInterventional: true,
    defaultBaselineDays: 3,
    defaultPhaseDays: 7,
  ),
  Nof1DesignOption(
    id: 'A–B–C comparison (Baseline vs Intervention 1 vs Intervention 2)',
    title: 'A–B–C Multi-Treatment Comparison',
    tag: 'Multi-Treatment',
    description:
        'Compare baseline against two distinct interventions (e.g. Intervention 1 vs Intervention 2) to identify what works best.',
    icon: Icons.call_split_rounded,
    color: Color(0xFFD97706),
    isInterventional: true,
    defaultBaselineDays: 5,
    defaultPhaseDays: 10,
  ),
  Nof1DesignOption(
    id: 'Titration / Changing-Criterion Design',
    title: 'Changing-Criterion / Titration Design',
    tag: 'Stepwise Progression',
    description:
        'Evaluate progressive stepwise targets (e.g. daily steps 5k → 8k → 10k, progressive hydration, or sleep extension).',
    icon: Icons.trending_up_rounded,
    color: Color(0xFF059669),
    isInterventional: true,
    defaultBaselineDays: 7,
    defaultPhaseDays: 14,
  ),
  Nof1DesignOption(
    id: 'Multiple Baseline Design Across Behaviors',
    title: 'Multiple Baseline Design',
    tag: 'Staggered Rollout',
    description:
        'Staggered sequential rollout across multiple health habits or contexts without requiring withdrawal.',
    icon: Icons.layers_rounded,
    color: Color(0xFF4F46E5),
    isInterventional: true,
    defaultBaselineDays: 7,
    defaultPhaseDays: 14,
  ),
  Nof1DesignOption(
    id: 'Observational diary',
    title: 'Observational Diary (Non-Interventional)',
    tag: 'Longitudinal Natural History',
    description:
        'Continuous open-ended tracking of symptoms, vitals, and habits over time without planned experimental phases.',
    icon: Icons.auto_stories_outlined,
    color: Color(0xFF6B7280),
    isInterventional: false,
    defaultBaselineDays: 0,
    defaultPhaseDays: 30,
  ),
];

/// Pre-packaged, ready-to-start clinical N-of-1 journey template.
class JourneyTemplate {
  final String title;
  final String goal;
  final String measure;
  final String designId;
  final int baselineDays;
  final int phaseDurationDays;
  final IconData icon;
  final Color color;

  const JourneyTemplate({
    required this.title,
    required this.goal,
    required this.measure,
    required this.designId,
    required this.baselineDays,
    required this.phaseDurationDays,
    required this.icon,
    required this.color,
  });
}

/// Full-length mobile survey screen for N-of-1 Health Journey setup.
/// Presents one element at a time with comprehensive scientific guides & tips per step.
class HealthPathJourneySurveyScreen extends StatefulWidget {
  final MyHealthService service;
  final JourneyTemplate? initialTemplate;
  final VoidCallback? onStarted;

  const HealthPathJourneySurveyScreen({
    super.key,
    required this.service,
    this.initialTemplate,
    this.onStarted,
  });

  @override
  State<HealthPathJourneySurveyScreen> createState() =>
      _HealthPathJourneySurveyScreenState();
}

class _HealthPathJourneySurveyScreenState
    extends State<HealthPathJourneySurveyScreen> {
  final PageController _pageController = PageController();
  int _currentStep = 0;

  late final TextEditingController _goalCtrl;
  late final TextEditingController _measureCtrl;
  late String _selectedDesignId;
  late int _baselineDays;
  late int _phaseDurationDays;

  @override
  void initState() {
    super.initState();
    final t = widget.initialTemplate;
    _goalCtrl = TextEditingController(text: t?.goal ?? '');
    _measureCtrl = TextEditingController(text: t?.measure ?? '');
    _selectedDesignId = t?.designId ?? kAllNof1Designs.first.id;
    _baselineDays = t?.baselineDays ?? 7;
    _phaseDurationDays = t?.phaseDurationDays ?? 14;

    _goalCtrl.addListener(() {
      if (mounted) setState(() {});
    });
    _measureCtrl.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    _goalCtrl.dispose();
    _measureCtrl.dispose();
    super.dispose();
  }

  Nof1DesignOption get _selectedDesign => kAllNof1Designs.firstWhere(
    (d) => d.id == _selectedDesignId,
    orElse: () => kAllNof1Designs.first,
  );

  bool get _canProceed {
    switch (_currentStep) {
      case 0:
        return _goalCtrl.text.trim().isNotEmpty;
      case 1:
        return _measureCtrl.text.trim().isNotEmpty;
      case 2:
        return _selectedDesignId.isNotEmpty;
      case 3:
        return true;
      default:
        return false;
    }
  }

  void _nextStep() {
    if (!_canProceed) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _currentStep == 0
                ? 'Please enter your personal goal or question to continue.'
                : 'Please specify the primary outcome to observe.',
          ),
          duration: const Duration(seconds: 2),
        ),
      );
      return;
    }
    if (_currentStep < 3) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOutCubic,
      );
      setState(() => _currentStep++);
    } else {
      _submit();
    }
  }

  void _prevStep() {
    if (_currentStep > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOutCubic,
      );
      setState(() => _currentStep--);
    } else {
      Navigator.pop(context);
    }
  }

  void _submit() {
    final goal = _goalCtrl.text.trim();
    final measure = _measureCtrl.text.trim();
    if (goal.isEmpty || measure.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a goal and outcome measure.'),
        ),
      );
      return;
    }

    final r = widget.service.createHealthPathJourney(
      goal: goal,
      measure: measure,
      approach: _selectedDesignId,
      baselineDays: _baselineDays,
      reminderDays: 1,
      targetSubjectId: widget.service.getMasterPatientProfile()?.profileUuid,
    );

    if (r.isSuccess) {
      widget.onStarted?.call();
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(
                Icons.check_circle_outline,
                color: Colors.white,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(child: Text('Started Health Journey: $goal')),
            ],
          ),
          backgroundColor: const Color(0xFF059669),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(r.errorOrNull ?? 'Failed to start journey.'),
          backgroundColor: Colors.red.shade800,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final brand =
        Theme.of(context).extension<GSBrandExtension>() ??
        GSBrandExtension.godsway;

    return Scaffold(
      backgroundColor: brand.background,
      appBar: AppBar(
        backgroundColor: brand.cardSolid,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            _currentStep == 0
                ? Icons.close_rounded
                : Icons.arrow_back_ios_new_rounded,
            size: 20,
            color: brand.text,
          ),
          tooltip: _currentStep == 0 ? 'Close' : 'Previous Step',
          onPressed: _prevStep,
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'New Discovery Plan',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: Color(0xFF0F172A),
              ),
            ),
            Text(
              '${_currentStep + 1} of 4 · ${_stepShortLabel(_currentStep)}',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: brand.muted,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Cancel',
              style: TextStyle(color: brand.muted, fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(width: 8),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: LinearProgressIndicator(
            value: (_currentStep + 1) / 4.0,
            backgroundColor: Colors.grey.shade200,
            valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF059669)),
            minHeight: 4,
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _buildStep1Goal(context, brand),
                  _buildStep2Outcome(context, brand),
                  _buildStep3Design(context, brand),
                  _buildStep4Schedule(context, brand),
                ],
              ),
            ),
            _buildBottomBar(context, brand),
          ],
        ),
      ),
    );
  }

  String _stepShortLabel(int step) => switch (step) {
    0 => 'Goal & Hypothesis',
    1 => 'Outcome Metric',
    2 => 'Research Design',
    3 => 'Schedule & Durations',
    _ => '',
  };

  // ==============================================================
  // STEP 1: PERSONAL GOAL OR QUESTION
  // ==============================================================
  Widget _buildStep1Goal(BuildContext context, GSBrandExtension brand) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(GSSpacing.phonePagePadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _stepBadge(
            icon: Icons.flag_rounded,
            label: 'STEP 1 OF 4 • HYPOTHESIS & GOAL',
            color: Colors.teal.shade700,
            bgColor: Colors.teal.shade50,
          ),
          const SizedBox(height: 12),
          const Text(
            'What health question or habit do you want to explore?',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              height: 1.25,
              color: Color(0xFF0F172A),
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'In N-of-1 self-research, you test a specific daily routine, habit, or therapeutic action against your baseline to discover what works for your unique biology.',
            style: TextStyle(fontSize: 14, color: brand.muted, height: 1.45),
          ),
          const SizedBox(height: 20),

          // Core Input Element
          TextField(
            controller: _goalCtrl,
            minLines: 2,
            maxLines: 4,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: 'Personal Goal or Question',
              hintText:
                  'e.g. Does 20 mins of morning walking improve my resting blood pressure?',
              alignLabelWithHint: true,
              prefixIcon: const Padding(
                padding: EdgeInsets.only(bottom: 24),
                child: Icon(Icons.flag_outlined),
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.zero,
                borderSide: BorderSide(color: brand.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.zero,
                borderSide: BorderSide(color: brand.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.zero,
                borderSide: const BorderSide(
                  color: Color(0xFF059669),
                  width: 2,
                ),
              ),
              filled: true,
              fillColor: Colors.white,
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 18),

          // Quick Inspiration Chips
          Text(
            'QUICK INSPIRATION (TAP TO APPLY)',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: brand.muted,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _inspirationChip(
                label: 'Walking & Blood Pressure',
                goal:
                    'Does 20 minutes of daily morning walking lower my resting blood pressure?',
                outcome: 'Resting Blood Pressure (Systolic & Diastolic mmHg)',
              ),
              _inspirationChip(
                label: 'Sleep Routine & Energy',
                goal:
                    'Does a consistent 10 PM sleep schedule improve morning alertness and daily energy?',
                outcome: 'Daily Energy Level (1-10 Scale)',
              ),
              _inspirationChip(
                label: 'Caffeine Cutoff & Sleep',
                goal:
                    'Does cutting off caffeine after 12 PM improve deep sleep quality?',
                outcome: 'Sleep Quality Score (1-10 Scale)',
              ),
              _inspirationChip(
                label: 'Hydration & Afternoon Fatigue',
                goal:
                    'Does drinking 2.5 litres of water daily reduce 3 PM fatigue dips?',
                outcome: 'Afternoon Energy & Alertness (1-10)',
              ),
              _inspirationChip(
                label: 'Evening Stretching & Back',
                goal:
                    'Does 15 minutes of evening stretching relieve morning lower back stiffness?',
                outcome: 'Morning Back Stiffness (0-10 Scale)',
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Personal Research Notice
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.blue.shade50,
              borderRadius: BorderRadius.zero,
              border: Border.all(color: Colors.blue.shade200),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.shield_outlined,
                  color: Colors.blue.shade800,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Personal Research Only: N-of-1 journeys apply strictly to your own individual health and cannot be assigned to family dependants.',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.blue.shade900,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==============================================================
  // STEP 2: PRIMARY OUTCOME TO OBSERVE
  // ==============================================================
  Widget _buildStep2Outcome(BuildContext context, GSBrandExtension brand) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(GSSpacing.phonePagePadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _stepBadge(
            icon: Icons.track_changes_rounded,
            label: 'STEP 2 OF 4 • BIOMARKER & METRIC',
            color: Colors.blue.shade700,
            bgColor: Colors.blue.shade50,
          ),
          const SizedBox(height: 12),
          const Text(
            'What primary outcome will you observe and measure?',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              height: 1.25,
              color: Color(0xFF0F172A),
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Select the key vital sign, biomarker, or symptom score you will record daily to evaluate the impact of your intervention.',
            style: TextStyle(fontSize: 14, color: brand.muted, height: 1.45),
          ),
          const SizedBox(height: 20),

          // Core Input Element
          TextField(
            controller: _measureCtrl,
            decoration: InputDecoration(
              labelText: 'Primary Outcome to Observe',
              hintText:
                  'e.g. Resting Heart Rate (BPM), Blood Pressure (mmHg), Sleep Score',
              prefixIcon: const Icon(Icons.track_changes_outlined),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.zero,
                borderSide: BorderSide(color: brand.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.zero,
                borderSide: BorderSide(color: brand.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.zero,
                borderSide: const BorderSide(
                  color: Color(0xFF059669),
                  width: 2,
                ),
              ),
              filled: true,
              fillColor: Colors.white,
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 18),

          // Quick Metric Chips
          Text(
            'COMMON BIOMARKERS & METRICS (TAP TO SELECT)',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: brand.muted,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _metricChip('Resting Heart Rate (BPM)'),
              _metricChip('Blood Pressure (Systolic & Diastolic mmHg)'),
              _metricChip('Sleep Duration (Hours)'),
              _metricChip('Deep Sleep Quality (1-10 Scale)'),
              _metricChip('Daily Energy Level (1-10 Scale)'),
              _metricChip('Stress Score (1-10 Scale)'),
              _metricChip('Post-Meal Blood Glucose (mmol/L)'),
              _metricChip('Morning Joint/Muscle Stiffness (0-10)'),
              _metricChip('Daily Steps Count'),
            ],
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  // ==============================================================
  // STEP 3: RESEARCH DESIGN SELECTION (VERTICAL FULL LENGTH)
  // ==============================================================
  Widget _buildStep3Design(BuildContext context, GSBrandExtension brand) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(GSSpacing.phonePagePadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _stepBadge(
            icon: Icons.science_rounded,
            label: 'STEP 3 OF 4 • EXPERIMENTAL METHODOLOGY',
            color: Colors.purple.shade700,
            bgColor: Colors.purple.shade50,
          ),
          const SizedBox(height: 12),
          const Text(
            'Select your N-of-1 Research Design',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              height: 1.25,
              color: Color(0xFF0F172A),
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Choose an evidence-based single-case design protocol. Each design structures how baseline and active habit phases are alternated.',
            style: TextStyle(fontSize: 14, color: brand.muted, height: 1.45),
          ),
          const SizedBox(height: 16),

          // Vertical full-length design cards
          ...kAllNof1Designs.map((design) {
            final isSelected = design.id == _selectedDesignId;
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: InkWell(
                borderRadius: BorderRadius.zero,
                onTap: () {
                  setState(() {
                    _selectedDesignId = design.id;
                    _baselineDays = design.defaultBaselineDays;
                    _phaseDurationDays = design.defaultPhaseDays;
                  });
                  Future<void>.delayed(const Duration(milliseconds: 160), () {
                    if (mounted && _currentStep == 2) _nextStep();
                  });
                },
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? design.color.withValues(alpha: 0.07)
                        : Colors.white,
                    borderRadius: BorderRadius.zero,
                    border: Border.all(
                      color: isSelected ? design.color : brand.border,
                      width: isSelected ? 2 : 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.03),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: design.color.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.zero,
                        ),
                        child: Icon(design.icon, color: design.color, size: 22),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    design.title,
                                    style: TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w800,
                                      color: isSelected
                                          ? design.color
                                          : const Color(0xFF0F172A),
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: design.color.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.zero,
                                  ),
                                  child: Text(
                                    design.tag,
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      color: design.color,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              design.description,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: Colors.grey.shade700,
                                height: 1.35,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Icon(
                        isSelected
                            ? Icons.check_circle_rounded
                            : Icons.radio_button_unchecked_rounded,
                        color: isSelected ? design.color : Colors.grey.shade400,
                        size: 24,
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  // ==============================================================
  // STEP 4: PHASE DURATIONS & SCHEDULE
  // ==============================================================
  Widget _buildStep4Schedule(BuildContext context, GSBrandExtension brand) {
    final design = _selectedDesign;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(GSSpacing.phonePagePadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _stepBadge(
            icon: Icons.schedule_rounded,
            label: 'STEP 4 OF 4 • SCHEDULE & CONFIRMATION',
            color: const Color(0xFF059669),
            bgColor: const Color(0xFFECFDF5),
          ),
          const SizedBox(height: 12),
          const Text(
            'Configure Phase Durations & Review',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              height: 1.25,
              color: Color(0xFF0F172A),
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Set how long each phase will run so your self-research captures true physiological signals rather than random noise.',
            style: TextStyle(fontSize: 14, color: brand.muted, height: 1.45),
          ),
          const SizedBox(height: 20),

          // Timeline Visualization Preview Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.zero,
              border: Border.all(color: brand.border),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(design.icon, color: design.color, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      'ESTIMATED RESEARCH TIMELINE',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: brand.muted,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                if (design.isInterventional) ...[
                  _timelinePhaseRow(
                    phase: 'Phase A: Baseline',
                    duration: '$_baselineDays Days (Days 1–$_baselineDays)',
                    desc: 'Observe normal routines without changing habits.',
                    color: Colors.indigo,
                  ),
                  const Padding(
                    padding: EdgeInsets.only(left: 15),
                    child: SizedBox(
                      height: 16,
                      child: VerticalDivider(thickness: 2, color: Colors.grey),
                    ),
                  ),
                  _timelinePhaseRow(
                    phase: 'Phase B: Active Habit',
                    duration:
                        '$_phaseDurationDays Days (Days ${_baselineDays + 1}–${_baselineDays + _phaseDurationDays})',
                    desc: 'Apply your planned daily intervention consistently.',
                    color: Colors.teal.shade700,
                  ),
                  if (design.id.contains('reversal') ||
                      design.id.contains('Withdrawal')) ...[
                    const Padding(
                      padding: EdgeInsets.only(left: 15),
                      child: SizedBox(
                        height: 16,
                        child: VerticalDivider(
                          thickness: 2,
                          color: Colors.grey,
                        ),
                      ),
                    ),
                    _timelinePhaseRow(
                      phase: 'Phase A: Withdrawal',
                      duration:
                          '$_baselineDays Days (Days ${_baselineDays + _phaseDurationDays + 1}–${_baselineDays + _phaseDurationDays + _baselineDays})',
                      desc: 'Return to baseline to confirm causal persistence.',
                      color: Colors.blue.shade700,
                    ),
                  ],
                ] else ...[
                  _timelinePhaseRow(
                    phase: 'Continuous Diary',
                    duration: 'Open-ended ongoing observation',
                    desc: 'Track habits, vitals, and symptoms as they occur.',
                    color: Colors.grey.shade700,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Duration Controls (if interventional)
          if (design.isInterventional) ...[
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.zero,
                border: Border.all(color: brand.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Baseline Observation Phase',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Days to record normal lifestyle patterns before starting the intervention.',
                    style: TextStyle(fontSize: 12, color: brand.muted),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    children: [3, 7, 14].map((days) {
                      final sel = _baselineDays == days;
                      return ChoiceChip(
                        label: Text(
                          days == 7 ? '$days days (Recommended)' : '$days days',
                          style: TextStyle(
                            fontWeight: sel ? FontWeight.w700 : FontWeight.w500,
                            color: sel ? Colors.white : Colors.black87,
                          ),
                        ),
                        selected: sel,
                        selectedColor: const Color(0xFF059669),
                        onSelected: (val) {
                          if (val) setState(() => _baselineDays = days);
                        },
                      );
                    }).toList(),
                  ),
                  const Divider(height: 28),
                  const Text(
                    'Active Intervention Phase Duration',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Number of consecutive days to sustain the test habit.',
                    style: TextStyle(fontSize: 12, color: brand.muted),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    children: [7, 14, 21, 28].map((days) {
                      final sel = _phaseDurationDays == days;
                      return ChoiceChip(
                        label: Text(
                          days == 14
                              ? '$days days (Recommended)'
                              : '$days days',
                          style: TextStyle(
                            fontWeight: sel ? FontWeight.w700 : FontWeight.w500,
                            color: sel ? Colors.white : Colors.black87,
                          ),
                        ),
                        selected: sel,
                        selectedColor: const Color(0xFF059669),
                        onSelected: (val) {
                          if (val) setState(() => _phaseDurationDays = days);
                        },
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
          ],

          const SizedBox(height: 16),

          // Regulatory / Medical Disclaimer
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.zero,
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline, size: 18, color: Colors.grey.shade700),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Personal discovery observations are descriptive personal health explorations and do not constitute clinical trials, medical diagnosis, or treatment guidance.',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: Colors.grey.shade800,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==============================================================
  // HELPER WIDGETS
  // ==============================================================
  Widget _stepBadge({
    required IconData icon,
    required String label,
    required Color color,
    required Color bgColor,
  }) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.zero,
            border: Border.all(color: color.withValues(alpha: 0.3)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: color),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: color,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _inspirationChip({
    required String label,
    required String goal,
    required String outcome,
  }) {
    return ActionChip(
      avatar: const Icon(
        Icons.auto_awesome,
        size: 14,
        color: Color(0xFF059669),
      ),
      label: Text(
        label,
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
      ),
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.zero,
        side: BorderSide(color: Colors.grey.shade300),
      ),
      onPressed: () {
        setState(() {
          _goalCtrl.text = goal;
          _measureCtrl.text = outcome;
        });
      },
    );
  }

  Widget _metricChip(String metric) {
    final isSelected = _measureCtrl.text.trim() == metric;
    return ActionChip(
      avatar: Icon(
        isSelected ? Icons.check : Icons.add,
        size: 14,
        color: isSelected ? Colors.white : const Color(0xFF0D9488),
      ),
      label: Text(
        metric,
        style: TextStyle(
          fontSize: 12,
          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
          color: isSelected ? Colors.white : Colors.black87,
        ),
      ),
      backgroundColor: isSelected ? const Color(0xFF0D9488) : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.zero,
        side: BorderSide(
          color: isSelected ? const Color(0xFF0D9488) : Colors.grey.shade300,
        ),
      ),
      onPressed: () {
        setState(() {
          _measureCtrl.text = metric;
        });
      },
    );
  }

  Widget _timelinePhaseRow({
    required String phase,
    required String duration,
    required String desc,
    required Color color,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.15),
            shape: BoxShape.circle,
          ),
          child: Icon(Icons.circle, color: color, size: 12),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                phase,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                duration,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                desc,
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBottomBar(BuildContext context, GSBrandExtension brand) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: brand.border)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        children: [
          if (_currentStep > 0) ...[
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(80, 48),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.zero),
                side: BorderSide(color: brand.border),
              ),
              onPressed: _prevStep,
              child: const Text('Back'),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF059669),
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.zero),
              ),
              icon: Icon(
                _currentStep < 3
                    ? Icons.arrow_forward_rounded
                    : Icons.rocket_launch_rounded,
                size: 18,
              ),
              label: Text(
                _currentStep < 3 ? 'Continue' : 'Start Health Journey',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              onPressed: _nextStep,
            ),
          ),
        ],
      ),
    );
  }
}
