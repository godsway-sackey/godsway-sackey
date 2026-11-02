import 'package:flutter/material.dart';

import '../services/myhealth_service.dart';
import '../theme/gs_spacing.dart';

class _SurveyOption {
  final String value;
  final String title;
  final String subtitle;
  final IconData icon;

  const _SurveyOption({
    required this.value,
    required this.title,
    required this.subtitle,
    required this.icon,
  });
}

class _SurveyQuickPreset {
  final String label;
  final String value;

  const _SurveyQuickPreset(this.label, this.value);
}

class _DiaryQuestionSpec {
  final String id;
  final IconData icon;
  final String labelText;
  final String question;
  final String helper;
  final bool isRequired;
  final List<_SurveyOption>? options;
  final int gridColumns;
  final String? selectedOption;
  final ValueChanged<String>? onSelectOption;
  final TextEditingController? controller;
  final String? hintText;
  final String? suffixText;
  final TextInputType keyboardType;
  final int maxLines;
  final String? Function(String?)? validator;
  final List<_SurveyQuickPreset> presets;
  final bool isMultiSelectCheckboxes;

  const _DiaryQuestionSpec({
    required this.id,
    required this.icon,
    required this.labelText,
    required this.question,
    required this.helper,
    this.isRequired = false,
    this.options,
    this.gridColumns = 2,
    this.selectedOption,
    this.onSelectOption,
    this.controller,
    this.hintText,
    this.suffixText,
    this.keyboardType = TextInputType.text,
    this.maxLines = 1,
    this.validator,
    this.presets = const [],
    this.isMultiSelectCheckboxes = false,
  });
}

/// Full-screen conversational mobile survey check-in screen for My Diary.
/// Presents one question at a time with large icons, large readable text,
/// auto-advance on selection or preset tap, and large Previous / Next buttons
/// designed for effortless use by older adults.
class MyHealthDiaryEntryScreen extends StatefulWidget {
  final MyHealthService service;
  final String
  category; // 'vitals', 'mental_wellbeing', 'symptoms', 'activity_sleep', 'general'

  const MyHealthDiaryEntryScreen({
    super.key,
    required this.service,
    required this.category,
  });

  @override
  State<MyHealthDiaryEntryScreen> createState() =>
      _MyHealthDiaryEntryScreenState();
}

class _MyHealthDiaryEntryScreenState extends State<MyHealthDiaryEntryScreen> {
  // Vitals controllers
  final _systolicCtrl = TextEditingController();
  final _diastolicCtrl = TextEditingController();
  final _heartRateCtrl = TextEditingController();
  final _glucoseCtrl = TextEditingController();
  final _tempCtrl = TextEditingController();

  // Mental Wellbeing state
  String _mood = 'Good';
  String _stressLevel = 'Low';

  // Symptoms controllers
  final _symptomCtrl = TextEditingController();
  final Set<String> _selectedSymptoms = {};
  String _severity = 'Mild';
  final _durationCtrl = TextEditingController();

  // Activity & Sleep controllers
  final _sleepHoursCtrl = TextEditingController();
  String _sleepQuality = 'Restful';
  final _activityMinutesCtrl = TextEditingController();

  // Shared Personal Notes controller
  final _notesCtrl = TextEditingController();

  // Conversational step state
  int _questionIndex = 0;
  String? _stepError;

  // Screen flow: 0 = conversational survey, 1 = conversational DSS response
  int _currentStep = 0;
  String _dssResponse = '';
  bool _isSaving = false;

  @override
  void dispose() {
    _systolicCtrl.dispose();
    _diastolicCtrl.dispose();
    _heartRateCtrl.dispose();
    _glucoseCtrl.dispose();
    _tempCtrl.dispose();
    _symptomCtrl.dispose();
    _durationCtrl.dispose();
    _sleepHoursCtrl.dispose();
    _activityMinutesCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  void _autoAdvance(List<_DiaryQuestionSpec> questions) {
    Future.delayed(const Duration(milliseconds: 280), () {
      if (!mounted) return;
      _goNext(questions);
    });
  }

  void _toggleSymptomCheckbox(String symptom) {
    setState(() {
      if (_selectedSymptoms.contains(symptom)) {
        _selectedSymptoms.remove(symptom);
      } else {
        _selectedSymptoms.add(symptom);
      }
      _symptomCtrl.text = _selectedSymptoms.join(', ');
    });
  }

  String get _categoryTitle => switch (widget.category) {
    'vitals' => 'Vital Signs Check-in',
    'mental_wellbeing' => 'Wellbeing & Mood Check-in',
    'symptoms' => 'Symptoms & Health Notes',
    'activity_sleep' => 'Activity & Sleep Log',
    _ => 'General Health Check-in',
  };

  String get _conversationalPrompt => switch (widget.category) {
    'vitals' =>
      'Let’s record your latest vital readings. Taking your readings at the same time each day provides the clearest baseline.',
    'mental_wellbeing' =>
      'How are you feeling right now? Taking a moment to acknowledge your mood and stress levels supports daily mindfulness.',
    'symptoms' =>
      'What changes or symptoms have you noticed? Check all that apply below or type in the box.',
    'activity_sleep' =>
      'How did you rest last night and move today? Quality sleep and daily activity are key pillars of your wellbeing.',
    _ =>
      'Record your routine health check-in to keep an accurate personal timeline.',
  };

  List<_DiaryQuestionSpec> _buildQuestions() {
    final notesQuestion = _DiaryQuestionSpec(
      id: 'notes',
      icon: Icons.edit_note_rounded,
      labelText: 'Personal Notes (Optional)',
      question: 'Any personal notes or reflections?',
      helper:
          'Optional — tap a quick note below or type anything you would like to remember.',
      controller: _notesCtrl,
      hintText: 'e.g. Feeling rested after morning tea; no headache.',
      maxLines: 2,
      presets: const [
        _SurveyQuickPreset(
          'Feeling well today',
          'Feeling well and rested today.',
        ),
        _SurveyQuickPreset(
          'Took morning medication',
          'Took morning medication as scheduled.',
        ),
        _SurveyQuickPreset(
          'After morning walk',
          'Checked after a gentle morning walk.',
        ),
        _SurveyQuickPreset('Resting at home', 'Resting comfortably at home.'),
      ],
    );

    switch (widget.category) {
      case 'vitals':
        return [
          _DiaryQuestionSpec(
            id: 'systolic',
            icon: Icons.monitor_heart_rounded,
            labelText: 'Systolic Blood Pressure (Top Number) *',
            question: 'What is your Systolic Blood Pressure (top number)?',
            helper: _conversationalPrompt,
            isRequired: true,
            controller: _systolicCtrl,
            hintText: 'e.g. 120',
            suffixText: 'mmHg',
            keyboardType: TextInputType.number,
            presets: const [
              _SurveyQuickPreset('110 mmHg', '110'),
              _SurveyQuickPreset('120 mmHg', '120'),
              _SurveyQuickPreset('130 mmHg', '130'),
              _SurveyQuickPreset('140 mmHg', '140'),
            ],
            validator: (v) {
              if (v == null || v.trim().isEmpty) {
                return 'Please enter the top blood pressure number';
              }
              final num = int.tryParse(v.trim());
              if (num == null || num < 50 || num > 300) {
                return 'Please enter a realistic number (e.g. 120)';
              }
              return null;
            },
          ),
          _DiaryQuestionSpec(
            id: 'diastolic',
            icon: Icons.favorite_rounded,
            labelText: 'Diastolic Blood Pressure (Bottom Number) *',
            question: 'What is your Diastolic Blood Pressure (bottom number)?',
            helper:
                'Enter the lower number from your blood pressure monitor, or tap a common reading below.',
            isRequired: true,
            controller: _diastolicCtrl,
            hintText: 'e.g. 80',
            suffixText: 'mmHg',
            keyboardType: TextInputType.number,
            presets: const [
              _SurveyQuickPreset('70 mmHg', '70'),
              _SurveyQuickPreset('80 mmHg', '80'),
              _SurveyQuickPreset('85 mmHg', '85'),
              _SurveyQuickPreset('90 mmHg', '90'),
            ],
            validator: (v) {
              if (v == null || v.trim().isEmpty) {
                return 'Please enter the bottom blood pressure number';
              }
              final num = int.tryParse(v.trim());
              if (num == null || num < 30 || num > 200) {
                return 'Please enter a realistic number (e.g. 80)';
              }
              return null;
            },
          ),
          _DiaryQuestionSpec(
            id: 'heart_rate',
            icon: Icons.timeline_rounded,
            labelText: 'Heart Rate / Pulse (Optional)',
            question: 'What is your Heart Rate / Pulse? (Optional)',
            helper:
                'Enter your pulse in beats per minute, or tap Next if you did not measure it.',
            controller: _heartRateCtrl,
            hintText: 'e.g. 72',
            suffixText: 'bpm',
            keyboardType: TextInputType.number,
            presets: const [
              _SurveyQuickPreset('65 bpm', '65'),
              _SurveyQuickPreset('72 bpm', '72'),
              _SurveyQuickPreset('80 bpm', '80'),
              _SurveyQuickPreset('88 bpm', '88'),
            ],
          ),
          _DiaryQuestionSpec(
            id: 'glucose',
            icon: Icons.water_drop_rounded,
            labelText: 'Blood Sugar Reading (Optional)',
            question: 'What is your Blood Sugar reading? (Optional)',
            helper:
                'Enter your blood glucose in mmol/L, or tap Next to skip this step.',
            controller: _glucoseCtrl,
            hintText: 'e.g. 5.4',
            suffixText: 'mmol/L',
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            presets: const [
              _SurveyQuickPreset('4.8 mmol/L', '4.8'),
              _SurveyQuickPreset('5.4 mmol/L', '5.4'),
              _SurveyQuickPreset('6.2 mmol/L', '6.2'),
              _SurveyQuickPreset('7.0 mmol/L', '7.0'),
            ],
          ),
          _DiaryQuestionSpec(
            id: 'temperature',
            icon: Icons.thermostat_rounded,
            labelText: 'Body Temperature (Optional)',
            question: 'What is your Body Temperature? (Optional)',
            helper:
                'Enter your temperature in °C, or tap Next if you did not check it.',
            controller: _tempCtrl,
            hintText: 'e.g. 36.8',
            suffixText: '°C',
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            presets: const [
              _SurveyQuickPreset('36.5 °C', '36.5'),
              _SurveyQuickPreset('36.8 °C', '36.8'),
              _SurveyQuickPreset('37.2 °C', '37.2'),
              _SurveyQuickPreset('37.8 °C', '37.8'),
            ],
          ),
          notesQuestion,
        ];

      case 'mental_wellbeing':
        return [
          _DiaryQuestionSpec(
            id: 'mood',
            icon: Icons.sentiment_satisfied_alt_rounded,
            labelText: 'Overall Mood',
            question: 'How is your overall mood today?',
            helper: _conversationalPrompt,
            isRequired: true,
            selectedOption: _mood,
            onSelectOption: (val) => setState(() => _mood = val),
            gridColumns: 2,
            options: const [
              _SurveyOption(
                value: 'Great',
                title: 'Great',
                subtitle: 'Energetic & cheerful',
                icon: Icons.sentiment_very_satisfied_rounded,
              ),
              _SurveyOption(
                value: 'Good',
                title: 'Good',
                subtitle: 'Steady & positive',
                icon: Icons.sentiment_satisfied_alt_rounded,
              ),
              _SurveyOption(
                value: 'Neutral',
                title: 'Neutral',
                subtitle: 'Normal day',
                icon: Icons.sentiment_neutral_rounded,
              ),
              _SurveyOption(
                value: 'Fatigued',
                title: 'Tired',
                subtitle: 'Low energy',
                icon: Icons.bedtime_outlined,
              ),
              _SurveyOption(
                value: 'Low',
                title: 'Low / Down',
                subtitle: 'Feeling discouraged',
                icon: Icons.sentiment_dissatisfied_rounded,
              ),
              _SurveyOption(
                value: 'Anxious',
                title: 'Anxious',
                subtitle: 'Restless or tense',
                icon: Icons.psychology_outlined,
              ),
            ],
          ),
          _DiaryQuestionSpec(
            id: 'stress',
            icon: Icons.spa_outlined,
            labelText: 'Stress Level',
            question: 'How would you describe your stress level today?',
            helper:
                'Tap an option below — it highlights and advances automatically.',
            isRequired: true,
            selectedOption: _stressLevel,
            onSelectOption: (val) => setState(() => _stressLevel = val),
            gridColumns: 2,
            options: const [
              _SurveyOption(
                value: 'Low',
                title: 'Low Stress',
                subtitle: 'Calm & managed',
                icon: Icons.spa_rounded,
              ),
              _SurveyOption(
                value: 'Moderate',
                title: 'Moderate',
                subtitle: 'Noticeable tension',
                icon: Icons.self_improvement_rounded,
              ),
              _SurveyOption(
                value: 'High',
                title: 'High Stress',
                subtitle: 'Overwhelmed',
                icon: Icons.warning_amber_rounded,
              ),
            ],
          ),
          notesQuestion,
        ];

      case 'symptoms':
        return [
          _DiaryQuestionSpec(
            id: 'symptom_name',
            icon: Icons.healing_rounded,
            labelText: 'Symptoms Noticed *',
            question: 'What symptoms or sensations did you notice?',
            helper: _conversationalPrompt,
            isRequired: true,
            controller: _symptomCtrl,
            hintText: 'e.g. Headache, Knee stiffness, Cough',
            isMultiSelectCheckboxes: true,
            presets: const [
              _SurveyQuickPreset('Headache', 'Headache'),
              _SurveyQuickPreset('Fever / Chills', 'Fever / Chills'),
              _SurveyQuickPreset('Body / Joint Ache', 'Body / Joint Ache'),
              _SurveyQuickPreset('Dizziness', 'Dizziness'),
              _SurveyQuickPreset('Cough / Cold', 'Cough / Cold'),
              _SurveyQuickPreset('Stomach Discomfort', 'Stomach Discomfort'),
            ],
            validator: (v) => v == null || v.trim().isEmpty
                ? 'Please check at least one symptom or type what you noticed'
                : null,
          ),
          _DiaryQuestionSpec(
            id: 'severity',
            icon: Icons.speed_rounded,
            labelText: 'Symptom Severity',
            question: 'How strong or uncomfortable is this symptom?',
            helper: 'Tap the card that best matches how you feel.',
            isRequired: true,
            selectedOption: _severity,
            onSelectOption: (val) => setState(() => _severity = val),
            gridColumns: 2,
            options: const [
              _SurveyOption(
                value: 'Mild',
                title: 'Mild',
                subtitle: 'Noticeable but manageable',
                icon: Icons.check_circle_outline_rounded,
              ),
              _SurveyOption(
                value: 'Moderate',
                title: 'Moderate',
                subtitle: 'Slows down routine',
                icon: Icons.error_outline_rounded,
              ),
              _SurveyOption(
                value: 'Severe',
                title: 'Severe',
                subtitle: 'Strong discomfort',
                icon: Icons.report_problem_rounded,
              ),
            ],
          ),
          _DiaryQuestionSpec(
            id: 'duration',
            icon: Icons.schedule_rounded,
            labelText: 'Symptom Duration (Optional)',
            question: 'How long has this symptom lasted? (Optional)',
            helper: 'Tap a quick duration below or type your own.',
            controller: _durationCtrl,
            hintText: 'e.g. Since yesterday afternoon',
            presets: const [
              _SurveyQuickPreset('Just started today', 'Just started today'),
              _SurveyQuickPreset('A few hours', 'A few hours'),
              _SurveyQuickPreset('2 to 3 days', '2 to 3 days'),
              _SurveyQuickPreset('More than a week', 'More than a week'),
            ],
          ),
          notesQuestion,
        ];

      case 'activity_sleep':
        return [
          _DiaryQuestionSpec(
            id: 'sleep_hours',
            icon: Icons.bedtime_rounded,
            labelText: 'Sleep Duration (Hours) *',
            question: 'How many hours did you sleep last night?',
            helper: _conversationalPrompt,
            isRequired: true,
            controller: _sleepHoursCtrl,
            hintText: 'e.g. 7.5',
            suffixText: 'hours',
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            presets: const [
              _SurveyQuickPreset('5 hours', '5'),
              _SurveyQuickPreset('6 hours', '6'),
              _SurveyQuickPreset('7.5 hours', '7.5'),
              _SurveyQuickPreset('8 hours', '8'),
            ],
            validator: (v) {
              if (v == null || v.trim().isEmpty) {
                return 'Please enter hours of sleep';
              }
              final val = double.tryParse(v.trim());
              if (val == null || val < 0 || val > 24) {
                return 'Please enter realistic hours (0 to 24)';
              }
              return null;
            },
          ),
          _DiaryQuestionSpec(
            id: 'sleep_quality',
            icon: Icons.nights_stay_rounded,
            labelText: 'Sleep Quality',
            question: 'How restful was your sleep?',
            helper: 'Tap an option below to continue automatically.',
            isRequired: true,
            selectedOption: _sleepQuality,
            onSelectOption: (val) => setState(() => _sleepQuality = val),
            gridColumns: 2,
            options: const [
              _SurveyOption(
                value: 'Restful',
                title: 'Restful',
                subtitle: 'Woke up refreshed',
                icon: Icons.wb_sunny_outlined,
              ),
              _SurveyOption(
                value: 'Average',
                title: 'Average',
                subtitle: 'Adequate sleep',
                icon: Icons.cloud_outlined,
              ),
              _SurveyOption(
                value: 'Restless',
                title: 'Restless',
                subtitle: 'Frequent awakenings',
                icon: Icons.bedtime_off_outlined,
              ),
            ],
          ),
          _DiaryQuestionSpec(
            id: 'activity_minutes',
            icon: Icons.directions_walk_rounded,
            labelText: 'Physical Activity (Minutes)',
            question: 'How many minutes of physical activity today?',
            helper:
                'Includes walking, house chores, farming, or exercise. Tap a preset or type minutes.',
            controller: _activityMinutesCtrl,
            hintText: 'e.g. 30',
            suffixText: 'minutes',
            keyboardType: TextInputType.number,
            presets: const [
              _SurveyQuickPreset('15 mins', '15'),
              _SurveyQuickPreset('30 mins', '30'),
              _SurveyQuickPreset('45 mins', '45'),
              _SurveyQuickPreset('60 mins', '60'),
            ],
          ),
          notesQuestion,
        ];

      default:
        return [
          _DiaryQuestionSpec(
            id: 'general_feeling',
            icon: Icons.favorite_border_rounded,
            labelText: 'Overall Feeling',
            question: 'How are you feeling overall today?',
            helper: _conversationalPrompt,
            isRequired: true,
            selectedOption: _mood,
            onSelectOption: (val) => setState(() => _mood = val),
            gridColumns: 2,
            options: const [
              _SurveyOption(
                value: 'Good',
                title: 'Good',
                subtitle: 'Normal energy & comfort',
                icon: Icons.sentiment_satisfied_alt_rounded,
              ),
              _SurveyOption(
                value: 'Fair',
                title: 'Fair',
                subtitle: 'Minor fatigue',
                icon: Icons.sentiment_neutral_rounded,
              ),
              _SurveyOption(
                value: 'Poor',
                title: 'Poor',
                subtitle: 'Under the weather',
                icon: Icons.sentiment_dissatisfied_rounded,
              ),
            ],
          ),
          notesQuestion,
        ];
    }
  }

  bool _validateCurrentQuestion(_DiaryQuestionSpec q) {
    if (q.validator != null) {
      final err = q.validator!(q.controller?.text);
      if (err != null) {
        setState(() => _stepError = err);
        return false;
      }
    }
    setState(() => _stepError = null);
    return true;
  }

  void _goNext(List<_DiaryQuestionSpec> questions) {
    final currentQ = questions[_questionIndex];
    if (!_validateCurrentQuestion(currentQ)) return;

    if (_questionIndex < questions.length - 1) {
      setState(() {
        _questionIndex++;
        _stepError = null;
      });
    } else {
      _submitCheckIn(questions);
    }
  }

  void _goPrevious() {
    if (_questionIndex > 0) {
      setState(() {
        _questionIndex--;
        _stepError = null;
      });
    }
  }

  void _submitCheckIn(List<_DiaryQuestionSpec> questions) {
    for (int i = 0; i < questions.length; i++) {
      final q = questions[i];
      if (q.validator != null) {
        final err = q.validator!(q.controller?.text);
        if (err != null) {
          setState(() {
            _questionIndex = i;
            _stepError = err;
          });
          return;
        }
      }
    }

    setState(() => _isSaving = true);

    int? sys;
    int? dia;
    int? hr;
    double? glucose;
    double? temp;
    double? sleep;
    int? activity;
    final Map<String, dynamic> extra = {};

    switch (widget.category) {
      case 'vitals':
        sys = int.tryParse(_systolicCtrl.text.trim());
        dia = int.tryParse(_diastolicCtrl.text.trim());
        hr = int.tryParse(_heartRateCtrl.text.trim());
        glucose = double.tryParse(_glucoseCtrl.text.trim());
        temp = double.tryParse(_tempCtrl.text.trim());
        break;

      case 'mental_wellbeing':
        extra['stressLevel'] = _stressLevel;
        break;

      case 'symptoms':
        extra['symptomName'] = _symptomCtrl.text.trim();
        extra['severity'] = _severity;
        extra['duration'] = _durationCtrl.text.trim();
        break;

      case 'activity_sleep':
        sleep = double.tryParse(_sleepHoursCtrl.text.trim());
        extra['sleepQuality'] = _sleepQuality;
        activity = int.tryParse(_activityMinutesCtrl.text.trim());
        break;
    }

    final result = widget.service.addCategorizedDiaryEntry(
      category: widget.category,
      mood: _mood,
      systolicBp: sys,
      diastolicBp: dia,
      heartRate: hr,
      bloodGlucose: glucose,
      temperature: temp,
      sleepHours: sleep,
      activityMinutes: activity,
      notes: _notesCtrl.text.trim(),
      extraDetails: extra,
    );

    setState(() {
      _isSaving = false;
      if (result.isSuccess) {
        _dssResponse =
            result.valueOrNull?.dssResponse ??
            'Your check-in has been saved on this device.';
        _currentStep = 1;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 60,
        title: Text(
          _currentStep == 0 ? _categoryTitle : 'Check-in Recorded',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: SafeArea(
        child: _currentStep == 0
            ? _buildSurveyStep(theme)
            : _buildDssResponseStep(theme),
      ),
    );
  }

  Widget _buildSurveyStep(ThemeData theme) {
    final questions = _buildQuestions();
    final safeIndex = _questionIndex.clamp(0, questions.length - 1);
    final q = questions[safeIndex];
    final isLast = safeIndex == questions.length - 1;
    final progress = (safeIndex + 1) / questions.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Top Step Indicator & Progress Bar
        Padding(
          padding: const EdgeInsets.fromLTRB(
            GSSpacing.phonePagePadding,
            8,
            GSSpacing.phonePagePadding,
            8,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Question ${safeIndex + 1} of ${questions.length}',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  Text(
                    q.isRequired ? 'Required' : 'Optional',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: q.isRequired
                          ? theme.colorScheme.primary
                          : theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 8,
                  backgroundColor: theme.colorScheme.surfaceContainerHighest,
                ),
              ),
            ],
          ),
        ),

        // Single Active Question Body
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: GSSpacing.phonePagePadding,
              vertical: 10,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Question Hero Card
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest.withValues(
                      alpha: 0.65,
                    ),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: theme.colorScheme.outlineVariant,
                      width: 1.4,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primary.withValues(
                                alpha: 0.14,
                              ),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Icon(
                              q.icon,
                              size: 26,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Text(
                              q.question,
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w800,
                                fontSize: 20,
                                height: 1.25,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        q.helper,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontSize: 14,
                          height: 1.35,
                          color: theme.colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Input Element: Either Compact 2-Col Option Grid OR Account-Creation-style Box + Presets/Checkboxes
                if (q.options != null)
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final cols = q.gridColumns;
                      const spacing = 10.0;
                      final tileWidth =
                          (constraints.maxWidth - spacing * (cols - 1)) / cols;
                      return Wrap(
                        spacing: spacing,
                        runSpacing: spacing,
                        children: q.options!.map((opt) {
                          final isSelected = q.selectedOption == opt.value;
                          return SizedBox(
                            width: tileWidth,
                            child: _buildOptionGridTile(
                              theme: theme,
                              option: opt,
                              isSelected: isSelected,
                              onTap: () {
                                q.onSelectOption?.call(opt.value);
                                _autoAdvance(questions);
                              },
                            ),
                          );
                        }).toList(),
                      );
                    },
                  )
                else ...[
                  if (q.isMultiSelectCheckboxes && q.presets.isNotEmpty) ...[
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final tileWidth = (constraints.maxWidth - 10) / 2;
                        return Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: q.presets.map((preset) {
                            final checked = _selectedSymptoms.contains(
                              preset.value,
                            );
                            return SizedBox(
                              width: tileWidth,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(14),
                                onTap: () =>
                                    _toggleSymptomCheckbox(preset.value),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 160),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: checked
                                        ? theme.colorScheme.primary.withValues(
                                            alpha: 0.14,
                                          )
                                        : theme.colorScheme.surface,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: checked
                                          ? theme.colorScheme.primary
                                          : theme.colorScheme.outlineVariant,
                                      width: checked ? 2.2 : 1.3,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Checkbox(
                                        value: checked,
                                        activeColor: theme.colorScheme.primary,
                                        visualDensity: VisualDensity.compact,
                                        onChanged: (_) =>
                                            _toggleSymptomCheckbox(
                                              preset.value,
                                            ),
                                      ),
                                      Expanded(
                                        child: Text(
                                          preset.label,
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w800,
                                            color: checked
                                                ? theme.colorScheme.primary
                                                : theme.colorScheme.onSurface,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        );
                      },
                    ),
                    const SizedBox(height: 14),
                  ],
                  TextFormField(
                    controller: q.controller,
                    keyboardType: q.keyboardType,
                    maxLines: q.maxLines,
                    textInputAction: isLast
                        ? TextInputAction.done
                        : TextInputAction.next,
                    onFieldSubmitted: (_) => _goNext(questions),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                    decoration: InputDecoration(
                      labelText: q.labelText,
                      hintText: q.hintText,
                      prefixIcon: Icon(q.icon),
                      border: const OutlineInputBorder(),
                      suffixText: q.suffixText,
                      suffixStyle: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ),
                  if (!q.isMultiSelectCheckboxes &&
                      q.presets.isNotEmpty &&
                      !const {
                        'systolic',
                        'diastolic',
                        'heart_rate',
                        'glucose',
                        'temperature',
                        'sleep_hours',
                        'activity_minutes',
                      }.contains(q.id)) ...[
                    const SizedBox(height: 14),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final tileWidth = (constraints.maxWidth - 10) / 2;
                        return Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            for (final preset in q.presets)
                              SizedBox(
                                width: tileWidth,
                                child: _buildPresetButton(
                                  theme: theme,
                                  preset: preset,
                                  isSelected:
                                      q.controller?.text.trim() == preset.value,
                                  onTap: () {
                                    setState(() {
                                      q.controller?.text = preset.value;
                                    });
                                    _autoAdvance(questions);
                                  },
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                  ],
                ],

                if (_stepError != null) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.error.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: theme.colorScheme.error),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.error_outline_rounded,
                          color: theme.colorScheme.error,
                          size: 22,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _stepError!,
                            style: TextStyle(
                              color: theme.colorScheme.error,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),

        // Bottom Navigation Bar with Large Previous & Next / Save Buttons
        Container(
          padding: const EdgeInsets.fromLTRB(
            GSSpacing.phonePagePadding,
            10,
            GSSpacing.phonePagePadding,
            12,
          ),
          decoration: BoxDecoration(
            color: theme.scaffoldBackgroundColor,
            border: Border(
              top: BorderSide(color: theme.colorScheme.outlineVariant),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: safeIndex > 0
                          ? _goPrevious
                          : () => Navigator.of(context).pop(),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 54),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: Icon(
                        safeIndex > 0
                            ? Icons.arrow_back_rounded
                            : Icons.close_rounded,
                        size: 22,
                      ),
                      label: Text(
                        safeIndex > 0 ? 'Previous' : 'Cancel',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: isLast ? 2 : 1,
                    child: FilledButton.icon(
                      onPressed: _isSaving ? null : () => _goNext(questions),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(double.infinity, 54),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: Icon(
                        isLast
                            ? Icons.check_circle_outline_rounded
                            : Icons.arrow_forward_rounded,
                        size: 22,
                      ),
                      label: Text(
                        isLast ? 'Save Check-in' : 'Next',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              if (!isLast && widget.category != 'symptoms') ...[
                const SizedBox(height: 6),
                TextButton.icon(
                  onPressed: _isSaving ? null : () => _submitCheckIn(questions),
                  icon: const Icon(Icons.done_all_rounded, size: 18),
                  label: const Text(
                    'Save Check-in Now',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildOptionGridTile({
    required ThemeData theme,
    required _SurveyOption option,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    final primary = theme.colorScheme.primary;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        decoration: BoxDecoration(
          color: isSelected
              ? primary.withValues(alpha: 0.16)
              : theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? primary : theme.colorScheme.outlineVariant,
            width: isSelected ? 2.5 : 1.4,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: isSelected
                        ? primary
                        : primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    option.icon,
                    size: 22,
                    color: isSelected ? Colors.white : primary,
                  ),
                ),
                Icon(
                  isSelected
                      ? Icons.check_circle_rounded
                      : Icons.circle_outlined,
                  size: 24,
                  color: isSelected
                      ? primary
                      : theme.colorScheme.onSurfaceVariant,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              option.title,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: isSelected ? primary : theme.colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              option.subtitle,
              style: TextStyle(
                fontSize: 12,
                height: 1.25,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPresetButton({
    required ThemeData theme,
    required _SurveyQuickPreset preset,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    final primary = theme.colorScheme.primary;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected
              ? primary.withValues(alpha: 0.16)
              : theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? primary : theme.colorScheme.outlineVariant,
            width: isSelected ? 2.2 : 1.4,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                preset.label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: isSelected ? primary : theme.colorScheme.onSurface,
                ),
              ),
            ),
            Icon(
              isSelected ? Icons.check_circle_rounded : Icons.circle_outlined,
              size: 20,
              color: isSelected ? primary : theme.colorScheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDssResponseStep(ThemeData theme) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(
        horizontal: GSSpacing.phonePagePadding,
        vertical: 20.0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.check_circle_outline_rounded,
                size: 56,
                color: theme.colorScheme.primary,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Check-in Recorded',
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            'Stored locally on this device.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),

          // Conversational DSS Card
          Card(
            elevation: 0,
            color: theme.colorScheme.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(
                color: theme.colorScheme.outlineVariant,
                width: 1.5,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(18.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.lightbulb_outline_rounded,
                        size: 24,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'Self-Care Guidance',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    _dssResponse,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontSize: 15,
                      height: 1.45,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Safe Medical Advisory Box
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.amber.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.amber.shade300),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.info_outline,
                  color: Colors.amber.shade900,
                  size: 22,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Safety Notice: myHealth records your observations for personal tracking. It does not provide medical diagnoses or prescription advice. Always discuss symptoms or trends with your doctor.',
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.35,
                      color: Colors.brown.shade900,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Done Button
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(
              minimumSize: const Size(double.infinity, 54),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: const Text(
              'Return to My Diary',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}
