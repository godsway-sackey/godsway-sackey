import 'package:gs_mpi/gs_mpi.dart';
import 'package:flutter/material.dart';

import '../models/diary_entry.dart';
import '../models/resource_expense.dart';
import '../models/tracking_definition.dart';
import '../services/myhealth_service.dart';
import '../theme/gs_brand.dart';
import '../theme/gs_spacing.dart';

/// Dynamic, user-selected question-by-question check-in questionnaire (P2, P4, P5).
///
/// Features:
/// - Only displays items the user chose in My Tracking.
/// - One question at a time with Previous / Next navigation.
/// - Rich context & unit selectors for canonical metrics (Weight, BP, Glucose).
/// - Immediate, unsuppressed urgent safety guidance for critical values.
/// - Contextual notes supported per question.
/// - In-progress draft autosave and restore.
/// - Integrated resource and cost reporting (Doc 05).
/// - Review & Edit screen with Edit link per question and explicit Confirm & Save.
class DynamicCheckInScreen extends StatefulWidget {
  final MyHealthService service;
  final EntityId? targetSubjectId;
  final String? subjectName;

  const DynamicCheckInScreen({
    super.key,
    required this.service,
    this.targetSubjectId,
    this.subjectName,
  });

  @override
  State<DynamicCheckInScreen> createState() => _DynamicCheckInScreenState();
}

class _DynamicCheckInScreenState extends State<DynamicCheckInScreen> {
  late List<TrackingDefinition> _scheduledItems;
  int _currentIndex = 0;
  final Map<String, dynamic> _responses = {};
  final Map<String, String> _notes = {};
  final Map<String, String> _contexts = {};
  final Map<String, String> _units = {};
  final Map<String, TextEditingController> _controllers = {};
  final Map<String, TextEditingController> _noteControllers = {};
  final Map<String, bool> _activeNoteFields = {};

  final DateTime _creationTime = DateTime.now().toUtc();
  late DateTime _observedTime;
  bool _reviewing = false;
  bool _editingFromReview = false;
  bool _hasDraftBanner = false;

  // Resource / cost tracking (Doc 05)
  String _costChoice = 'none'; // 'none', 'record', 'declined'
  String _costCategory = 'glucose_test_strip';
  final double _costQuantity = 1.0;
  final String _costUnit = 'each';
  final TextEditingController _costAmountCtrl = TextEditingController(text: '0.00');
  bool _costIsEstimate = false;
  String _costPayer = 'account_owner';

  @override
  void initState() {
    super.initState();
    _observedTime = DateTime.now();

    final trackedIds = widget.service.getPreferences().trackedMeasurementIds;
    _scheduledItems = trackingCatalogue
        .where((def) => trackedIds.contains(def.id))
        .toList();

    for (final item in _scheduledItems) {
      _controllers[item.id] = TextEditingController();
      _noteControllers[item.id] = TextEditingController();
      if (item.unit != null) {
        _units[item.id] = item.unit!;
      }
    }

    _checkDraft();
  }

  void _checkDraft() {
    final draft = widget.service.getCheckInDraft(
      subjectId: widget.targetSubjectId?.value,
    );
    if (draft != null && draft.isNotEmpty && mounted) {
      setState(() => _hasDraftBanner = true);
    }
  }

  void _resumeDraft() {
    final draft = widget.service.getCheckInDraft(
      subjectId: widget.targetSubjectId?.value,
    );
    if (draft == null) return;

    setState(() {
      _hasDraftBanner = false;
      final savedResponses = draft['responses'] as Map<String, dynamic>?;
      if (savedResponses != null) {
        _responses.addAll(savedResponses);
        for (final entry in savedResponses.entries) {
          if (_controllers.containsKey(entry.key)) {
            _controllers[entry.key]!.text = entry.value.toString();
          }
        }
      }
      final savedNotes = draft['notes'] as Map<String, dynamic>?;
      if (savedNotes != null) {
        for (final entry in savedNotes.entries) {
          _notes[entry.key] = entry.value.toString();
          if (_noteControllers.containsKey(entry.key)) {
            _noteControllers[entry.key]!.text = entry.value.toString();
          }
        }
      }
      final savedCost = draft['resourceCost'] as Map<String, dynamic>?;
      if (savedCost != null) {
        _costChoice = savedCost['choice'] as String? ?? 'none';
        _costCategory = savedCost['category'] as String? ?? 'glucose_test_strip';
        _costAmountCtrl.text = savedCost['amount'] as String? ?? '0.00';
        _costIsEstimate = savedCost['isEstimate'] as bool? ?? false;
        _costPayer = savedCost['payer'] as String? ?? 'account_owner';
      }
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Unfinished check-in draft restored.')),
    );
  }

  void _discardDraft() {
    widget.service.clearCheckInDraft(subjectId: widget.targetSubjectId?.value);
    setState(() => _hasDraftBanner = false);
  }

  void _autosaveDraft() {
    widget.service.saveCheckInDraft(
      subjectId: widget.targetSubjectId?.value,
      draft: {
        'responses': _responses,
        'notes': _notes,
        'currentIndex': _currentIndex,
        'observedTime': _observedTime.toIso8601String(),
        'resourceCost': {
          'choice': _costChoice,
          'category': _costCategory,
          'amount': _costAmountCtrl.text.trim(),
          'isEstimate': _costIsEstimate,
          'payer': _costPayer,
        },
      },
    );
  }

  @override
  void dispose() {
    for (final ctrl in _controllers.values) {
      ctrl.dispose();
    }
    for (final ctrl in _noteControllers.values) {
      ctrl.dispose();
    }
    _costAmountCtrl.dispose();
    super.dispose();
  }

  void _next() {
    final item = _scheduledItems[_currentIndex];
    final hasAnswer =
        _responses.containsKey(item.id) &&
        _responses[item.id].toString().trim().isNotEmpty;
    if (!hasAnswer) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter an answer or choose Skip.')),
      );
      return;
    }

    _autosaveDraft();

    if (_editingFromReview) {
      setState(() {
        _editingFromReview = false;
        _reviewing = true;
      });
      return;
    }

    if (_currentIndex < _scheduledItems.length - 1) {
      setState(() => _currentIndex++);
    } else {
      setState(() => _reviewing = true);
    }
  }

  void _previous() {
    if (_editingFromReview) {
      setState(() {
        _editingFromReview = false;
        _reviewing = true;
      });
      return;
    }
    if (_currentIndex > 0) {
      setState(() => _currentIndex--);
    }
  }

  void _skip() {
    _responses.remove(_scheduledItems[_currentIndex].id);
    _autosaveDraft();

    if (_editingFromReview) {
      setState(() {
        _editingFromReview = false;
        _reviewing = true;
      });
      return;
    }

    if (_currentIndex < _scheduledItems.length - 1) {
      setState(() => _currentIndex++);
    } else {
      setState(() => _reviewing = true);
    }
  }

  void _editAnswer(String id) {
    final index = _scheduledItems.indexWhere((item) => item.id == id);
    if (index >= 0) {
      setState(() {
        _currentIndex = index;
        _editingFromReview = true;
        _reviewing = false;
      });
    }
  }

  void _finishCheckIn() {
    if (_responses.isEmpty) {
      Navigator.pop(context);
      return;
    }

    final subjectId =
        widget.targetSubjectId?.value ??
        widget.service.getMasterPatientProfile()?.profileUuid.value ??
        'SELF';
    final recorderId =
        widget.service.getMasterPatientProfile()?.profileUuid.value ?? 'SELF';

    final notes = <String>[];
    String? moodVal;
    int? systolicBp;
    int? diastolicBp;
    int? heartRate;
    double? bloodGlucose;
    double? temperature;
    double? sleepHours;
    int? activityMinutes;

    for (final entry in _responses.entries) {
      final id = entry.key;
      final val = entry.value;

      if (id == 'mood') moodVal = val.toString();
      if (id == 'sleep') sleepHours = double.tryParse(val.toString());
      if (id == 'activity') activityMinutes = int.tryParse(val.toString());
      if (id == 'pulse') heartRate = int.tryParse(val.toString());
      if (id == 'temperature') temperature = double.tryParse(val.toString());
      if (id == 'glucose') bloodGlucose = double.tryParse(val.toString());
      if (id == 'blood_pressure') {
        final parts = val.toString().split(RegExp(r'[/,\s]+'));
        if (parts.isNotEmpty) systolicBp = int.tryParse(parts[0]);
        if (parts.length > 1) diastolicBp = int.tryParse(parts[1]);
      }
      final ctx = _contexts[id];
      final unit = _units[id];
      final n = _notes[id];
      final formattedLine = StringBuffer('$id: $val');
      if (unit != null) formattedLine.write(' $unit');
      if (ctx != null && ctx.isNotEmpty) formattedLine.write(' ($ctx)');
      if (n != null && n.isNotEmpty) formattedLine.write(' [Note: $n]');
      notes.add(formattedLine.toString());
    }

    // Record Resource Expense if indicated (Doc 05)
    final checkinSessionId = EntityId.generate('CHECKIN');
    if (_costChoice == 'record') {
      final amt = double.tryParse(_costAmountCtrl.text.trim()) ?? 0.0;
      final minor = (amt * 100).round();
      final expense = ResourceExpense(
        id: EntityId.generate('EXP'),
        subjectId: subjectId,
        activityId: checkinSessionId.value,
        category: _costCategory,
        quantity: _costQuantity,
        unit: _costUnit,
        costStatus: 'actual_paid',
        currency: 'GHS',
        cashOutlayMinor: minor,
        payer: _costPayer,
        purchaser: 'account_owner',
        isEstimate: _costIsEstimate,
        isExplicitZero: minor == 0,
        recordedAt: _observedTime.toUtc(),
        notes: 'Check-in resource expense logged by patient.',
      );
      widget.service.addResourceExpense(expense);
    } else if (_costChoice == 'none') {
      final expense = ResourceExpense(
        id: EntityId.generate('EXP'),
        subjectId: subjectId,
        activityId: checkinSessionId.value,
        category: 'general_care',
        quantity: 0.0,
        unit: 'session',
        costStatus: 'no_cost_declared',
        currency: 'GHS',
        cashOutlayMinor: 0,
        isExplicitZero: true,
        recordedAt: _observedTime.toUtc(),
        notes: 'User explicitly confirmed no additional costs or supplies consumed.',
      );
      widget.service.addResourceExpense(expense);
    }

    final diaryEntry = DiaryEntry(
      id: checkinSessionId,
      timestamp: _observedTime.toUtc(),
      category: 'daily_checkin',
      mood: moodVal ?? 'Recorded',
      systolicBp: systolicBp,
      diastolicBp: diastolicBp,
      heartRate: heartRate,
      bloodGlucose: bloodGlucose,
      temperature: temperature,
      sleepHours: sleepHours,
      activityMinutes: activityMinutes,
      notes: notes.join('; '),
      isPatientEntered: true,
      extraDetails: {
        'scheduledItemsCount': _scheduledItems.length,
        'completedItemsCount': _responses.length,
        'subjectId': subjectId,
        'recordedBy': recorderId,
        'createdAt': _creationTime.toIso8601String(),
        'observedAt': _observedTime.toIso8601String(),
        'timezoneOffsetHours': _observedTime.timeZoneOffset.inHours,
        'responses': _responses,
        'contexts': _contexts,
        'units': _units,
        'notes': _notes,
        'costStatus': _costChoice,
        'origin': 'self-checkin',
      },
      dssResponse: MyHealthService.generateSafeDssResponse(
        category: 'vitals',
        mood: moodVal ?? 'Good',
        systolicBp: systolicBp,
        diastolicBp: diastolicBp,
        heartRate: heartRate,
        bloodGlucose: bloodGlucose,
        temperature: temperature,
        sleepHours: sleepHours,
        activityMinutes: activityMinutes,
        notes: notes.join('; '),
      ),
    );

    widget.service.store.saveDiaryEntry(diaryEntry);
    widget.service.clearCheckInDraft(subjectId: widget.targetSubjectId?.value);

    Navigator.pop(context, true);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Check-in saved locally: ${_responses.length} of ${_scheduledItems.length} items logged.',
        ),
        backgroundColor: Colors.teal.shade800,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brand = context.gsBrand;

    if (_scheduledItems.isEmpty) {
      return Scaffold(
        backgroundColor: brand.background,
        appBar: AppBar(title: const Text('Daily Check-in')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Card(
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.zero,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Icon(
                        Icons.playlist_add_outlined,
                        size: 36,
                        color: brand.primary,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Choose what to track first',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Nothing has been added to your daily check-in. myHealth will never add readings or tracking items for you.',
                        style: TextStyle(color: brand.muted, height: 1.4),
                      ),
                      const SizedBox(height: 20),
                      FilledButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text('Back to setup'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    if (_reviewing) {
      return _buildReview(context, brand);
    }

    final item = _scheduledItems[_currentIndex];
    final progress = (_currentIndex + 1) / _scheduledItems.length;

    return Scaffold(
      backgroundColor: brand.background,
      appBar: AppBar(
        title: Text(
          widget.subjectName != null
              ? 'Check-in: ${widget.subjectName}'
              : 'Daily Check-in',
        ),
        actions: [
          TextButton(
            onPressed: () => setState(() => _reviewing = true),
            child: const Text('Review answers'),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Linear Progress Indicator
            LinearProgressIndicator(
              value: progress,
              backgroundColor: brand.border,
              valueColor: AlwaysStoppedAnimation<Color>(brand.primary),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Item ${_currentIndex + 1} of ${_scheduledItems.length}',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: brand.muted,
                    ),
                  ),
                  Text(
                    '${_responses.length} answered',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: brand.accent,
                    ),
                  ),
                ],
              ),
            ),
            if (_hasDraftBanner) ...[
              Container(
                color: Colors.teal.shade50,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  children: [
                    Icon(Icons.history_edu, size: 20, color: Colors.teal.shade800),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Unsaved draft from an earlier session found.',
                        style: TextStyle(fontSize: 12.5, color: Colors.teal.shade900),
                      ),
                    ),
                    TextButton(onPressed: _resumeDraft, child: const Text('Resume')),
                    TextButton(onPressed: _discardDraft, child: const Text('Discard')),
                  ],
                ),
              ),
            ],
            if (_editingFromReview) ...[
              Container(
                color: Colors.amber.shade100,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  children: [
                    const Icon(Icons.edit_note, size: 20, color: Colors.black87),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Editing answer — click Done to return to review.',
                        style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold),
                      ),
                    ),
                    TextButton(
                      onPressed: () => setState(() {
                        _editingFromReview = false;
                        _reviewing = true;
                      }),
                      child: const Text('Back to Review'),
                    ),
                  ],
                ),
              ),
            ],
            const Divider(height: 1),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(GSSpacing.phonePagePadding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Category & Tag badge
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: brand.accentGlow,
                            border: Border.all(color: brand.accent),
                            borderRadius: BorderRadius.zero,
                          ),
                          child: Text(
                            item.category.toUpperCase(),
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: brand.accent,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Item Name & Question
                    Text(
                      item.name,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      item.question,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: brand.text,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      item.description,
                      style: TextStyle(fontSize: 13, color: brand.muted),
                    ),
                    const SizedBox(height: 20),

                    // Primary input control
                    _buildInputControl(item, brand),

                    // Urgent clinical safety warning if triggered
                    _buildUrgentSafetyAlert(item, brand),

                    // Contextual note field
                    const SizedBox(height: 16),
                    _buildNoteField(item, brand),

                    if (item.safetyNotice.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.amber.shade50,
                          border: Border.all(color: Colors.amber.shade400),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.info_outline,
                              size: 18,
                              color: Colors.amber.shade900,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                item.safetyNotice,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: Colors.amber.shade900,
                                  height: 1.35,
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

            // Navigation controls
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: brand.cardSolid,
                border: Border(top: BorderSide(color: brand.border)),
              ),
              child: Row(
                children: [
                  if (_currentIndex > 0 && !_editingFromReview)
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        shape: const RoundedRectangleBorder(
                          borderRadius: BorderRadius.zero,
                        ),
                      ),
                      onPressed: _previous,
                      child: const Text('Previous'),
                    )
                  else
                    const SizedBox.shrink(),
                  const Spacer(),
                  TextButton(onPressed: _skip, child: const Text('Skip')),
                  const SizedBox(width: 8),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      shape: const RoundedRectangleBorder(
                        borderRadius: BorderRadius.zero,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 12,
                      ),
                    ),
                    onPressed: () {
                      final ctrl = _controllers[item.id];
                      if (ctrl != null && ctrl.text.trim().isNotEmpty) {
                        _responses[item.id] = ctrl.text.trim();
                      }
                      _next();
                    },
                    child: Text(
                      _editingFromReview
                          ? 'Done Editing'
                          : (_currentIndex == _scheduledItems.length - 1
                              ? 'Review answers'
                              : 'Next'),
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

  Widget _buildInputControl(TrackingDefinition item, GSBrandExtension brand) {
    if (item.type == 'choice' && item.options.isNotEmpty) {
      final selectedVal = _responses[item.id] as String?;
      return Column(
        children: item.options.map((opt) {
          final isSelected = selectedVal == opt;
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: InkWell(
              onTap: () {
                setState(() => _responses[item.id] = opt);
              },
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isSelected ? brand.accentGlow : brand.cardSolid,
                  border: Border.all(
                    color: isSelected ? brand.accent : brand.border,
                    width: isSelected ? 2 : 1,
                  ),
                  borderRadius: BorderRadius.zero,
                ),
                child: Row(
                  children: [
                    Icon(
                      isSelected
                          ? Icons.check_box
                          : Icons.check_box_outline_blank,
                      color: isSelected ? brand.accent : brand.muted,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        opt,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: isSelected
                              ? FontWeight.bold
                              : FontWeight.normal,
                          color: brand.text,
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
    }

    // Specialized canonical metric inputs
    if (item.id == 'glucose') {
      return _buildGlucoseInput(item, brand);
    }

    if (item.id == 'blood_pressure') {
      return _buildBloodPressureInput(item, brand);
    }

    if (item.id == 'weight') {
      return _buildWeightInput(item, brand);
    }

    final ctrl = _controllers[item.id]!;
    return TextField(
      controller: ctrl,
      keyboardType: item.type == 'number' || item.type == 'compound'
          ? const TextInputType.numberWithOptions(decimal: true)
          : TextInputType.text,
      maxLines: item.type == 'text' ? 4 : 1,
      decoration: InputDecoration(
        labelText: item.unit != null
            ? '${item.name} (${item.unit})'
            : item.name,
        hintText: item.type == 'compound' ? 'e.g. 120/80' : 'Enter value...',
        border: const OutlineInputBorder(borderRadius: BorderRadius.zero),
        suffixText: item.unit,
      ),
      onChanged: (val) {
        if (val.trim().isNotEmpty) {
          _responses[item.id] = val.trim();
        } else {
          _responses.remove(item.id);
        }
      },
    );
  }

  Widget _buildGlucoseInput(TrackingDefinition item, GSBrandExtension brand) {
    final ctrl = _controllers[item.id]!;
    final currentUnit = _units[item.id] ?? 'mmol/L';
    final currentContext = _contexts[item.id] ?? 'Fasting';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: ctrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: 'Blood Glucose Reading',
                  hintText: currentUnit == 'mmol/L' ? 'e.g. 5.5' : 'e.g. 100',
                  border: const OutlineInputBorder(borderRadius: BorderRadius.zero),
                  suffixText: currentUnit,
                ),
                onChanged: (val) {
                  setState(() {
                    if (val.trim().isNotEmpty) {
                      _responses[item.id] = val.trim();
                    } else {
                      _responses.remove(item.id);
                    }
                  });
                },
              ),
            ),
            const SizedBox(width: 8),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'mmol/L', label: Text('mmol/L')),
                ButtonSegment(value: 'mg/dL', label: Text('mg/dL')),
              ],
              selected: {currentUnit},
              onSelectionChanged: (set) {
                setState(() => _units[item.id] = set.first);
              },
            ),
          ],
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          initialValue: currentContext,
          decoration: const InputDecoration(
            labelText: 'Measurement Context',
            border: OutlineInputBorder(borderRadius: BorderRadius.zero),
          ),
          items: const [
            DropdownMenuItem(value: 'Fasting', child: Text('Fasting (morning before food)')),
            DropdownMenuItem(value: 'Before meal', child: Text('Pre-meal (before lunch/dinner)')),
            DropdownMenuItem(value: '2h Post-meal', child: Text('Post-meal (2 hours after food)')),
            DropdownMenuItem(value: 'Bedtime', child: Text('Bedtime')),
            DropdownMenuItem(value: 'Random', child: Text('Random check')),
          ],
          onChanged: (val) {
            if (val != null) setState(() => _contexts[item.id] = val);
          },
        ),
      ],
    );
  }

  Widget _buildBloodPressureInput(TrackingDefinition item, GSBrandExtension brand) {
    final ctrl = _controllers[item.id]!;
    final currentContext = _contexts[item.id] ?? 'Left arm (sitting)';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: ctrl,
          keyboardType: TextInputType.text,
          decoration: const InputDecoration(
            labelText: 'Blood Pressure (mmHg)',
            hintText: 'e.g. 120/80',
            border: OutlineInputBorder(borderRadius: BorderRadius.zero),
            suffixText: 'mmHg',
          ),
          onChanged: (val) {
            setState(() {
              if (val.trim().isNotEmpty) {
                _responses[item.id] = val.trim();
              } else {
                _responses.remove(item.id);
              }
            });
          },
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          initialValue: currentContext,
          decoration: const InputDecoration(
            labelText: 'Arm & Posture Context',
            border: OutlineInputBorder(borderRadius: BorderRadius.zero),
          ),
          items: const [
            DropdownMenuItem(value: 'Left arm (sitting)', child: Text('Left arm (sitting rested)')),
            DropdownMenuItem(value: 'Right arm (sitting)', child: Text('Right arm (sitting rested)')),
            DropdownMenuItem(value: 'Standing', child: Text('Standing')),
            DropdownMenuItem(value: 'Lying down', child: Text('Lying down')),
          ],
          onChanged: (val) {
            if (val != null) setState(() => _contexts[item.id] = val);
          },
        ),
      ],
    );
  }

  Widget _buildWeightInput(TrackingDefinition item, GSBrandExtension brand) {
    final ctrl = _controllers[item.id]!;
    final currentUnit = _units[item.id] ?? 'kg';
    final currentContext = _contexts[item.id] ?? 'Morning (fasting)';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: ctrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: 'Body Weight',
                  hintText: currentUnit == 'kg' ? 'e.g. 70.5' : 'e.g. 155',
                  border: const OutlineInputBorder(borderRadius: BorderRadius.zero),
                  suffixText: currentUnit,
                ),
                onChanged: (val) {
                  setState(() {
                    if (val.trim().isNotEmpty) {
                      _responses[item.id] = val.trim();
                    } else {
                      _responses.remove(item.id);
                    }
                  });
                },
              ),
            ),
            const SizedBox(width: 8),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'kg', label: Text('kg')),
                ButtonSegment(value: 'lb', label: Text('lb')),
              ],
              selected: {currentUnit},
              onSelectionChanged: (set) {
                setState(() => _units[item.id] = set.first);
              },
            ),
          ],
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          initialValue: currentContext,
          decoration: const InputDecoration(
            labelText: 'Timing Context',
            border: OutlineInputBorder(borderRadius: BorderRadius.zero),
          ),
          items: const [
            DropdownMenuItem(value: 'Morning (fasting)', child: Text('Morning (fasting before breakfast)')),
            DropdownMenuItem(value: 'Post-meal', child: Text('After meals')),
            DropdownMenuItem(value: 'Evening', child: Text('Evening before bed')),
            DropdownMenuItem(value: 'General', child: Text('General')),
          ],
          onChanged: (val) {
            if (val != null) setState(() => _contexts[item.id] = val);
          },
        ),
      ],
    );
  }

  Widget _buildUrgentSafetyAlert(TrackingDefinition item, GSBrandExtension brand) {
    if (item.id == 'blood_pressure') {
      final val = _responses[item.id]?.toString();
      if (val != null) {
        final parts = val.split(RegExp(r'[/,\s]+'));
        final sys = parts.isNotEmpty ? int.tryParse(parts[0]) : null;
        final dia = parts.length > 1 ? int.tryParse(parts[1]) : null;
        if ((sys != null && sys >= 180) || (dia != null && dia >= 120)) {
          return Container(
            margin: const EdgeInsets.only(top: 14),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.red.shade50,
              border: Border.all(color: Colors.red.shade600, width: 1.5),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.warning_rounded, color: Colors.red.shade800, size: 24),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Urgent Safety Alert: Severely Elevated Blood Pressure',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: Colors.red.shade900,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Systolic ≥ 180 or Diastolic ≥ 120 mmHg indicates severe hypertension. If you experience chest pain, shortness of breath, severe headache, dizziness, or vision changes, seek emergency medical care immediately.',
                        style: TextStyle(fontSize: 12, color: Colors.red.shade900, height: 1.3),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }
      }
    }

    if (item.id == 'glucose') {
      final val = _responses[item.id]?.toString();
      final unit = _units[item.id] ?? 'mmol/L';
      if (val != null) {
        final g = double.tryParse(val);
        final isHypo = (unit == 'mmol/L' && g != null && g < 3.0) ||
            (unit == 'mg/dL' && g != null && g < 54);
        if (isHypo) {
          return Container(
            margin: const EdgeInsets.only(top: 14),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.red.shade50,
              border: Border.all(color: Colors.red.shade600, width: 1.5),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.warning_rounded, color: Colors.red.shade800, size: 24),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Urgent Safety Alert: Low Blood Sugar (Hypoglycemia)',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: Colors.red.shade900,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Reading is below $val $unit. Take 15g fast-acting carbohydrates (e.g., fruit juice, 3 sugar cubes, or glucose tablets) immediately. Rest and re-test in 15 minutes. Seek medical care if symptoms worsen.',
                        style: TextStyle(fontSize: 12, color: Colors.red.shade900, height: 1.3),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }
      }
    }

    return const SizedBox.shrink();
  }

  Widget _buildNoteField(TrackingDefinition item, GSBrandExtension brand) {
    final noteCtrl = _noteControllers[item.id]!;
    final isExpanded = (_activeNoteFields[item.id] == true) ||
        noteCtrl.text.trim().isNotEmpty;

    if (!isExpanded) {
      return Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          onPressed: () {
            setState(() {
              _activeNoteFields[item.id] = true;
            });
          },
          icon: const Icon(Icons.note_add_outlined, size: 18),
          label: const Text('Add personal note or context'),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Personal note / context:',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
            TextButton(
              onPressed: () {
                setState(() {
                  noteCtrl.clear();
                  _notes.remove(item.id);
                  _activeNoteFields[item.id] = false;
                });
              },
              child: const Text('Remove note', style: TextStyle(fontSize: 12)),
            ),
          ],
        ),
        const SizedBox(height: 4),
        TextField(
          controller: noteCtrl,
          maxLines: 2,
          decoration: const InputDecoration(
            labelText: 'Optional note or personal context',
            hintText:
                'e.g. Felt dizzy, walked 15 mins prior, took medicine 30m ago',
            border: OutlineInputBorder(borderRadius: BorderRadius.zero),
          ),
          onChanged: (val) {
            _notes[item.id] = val.trim();
          },
        ),
      ],
    );
  }

  Widget _buildReview(BuildContext context, GSBrandExtension brand) {
    final answered = _scheduledItems
        .where((item) => _responses.containsKey(item.id))
        .toList();

    return Scaffold(
      backgroundColor: brand.background,
      appBar: AppBar(
        title: const Text('Review check-in'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: 'Back to answers',
          onPressed: () => setState(() => _reviewing = false),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        children: [
          Text(
            'Review your answers',
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            'Nothing is sent over the internet from this screen. Confirming saves these answers strictly on this device.',
            style: TextStyle(color: brand.muted, height: 1.4),
          ),
          const SizedBox(height: 16),

          // Clinical answers list
          if (answered.isEmpty)
            const Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.zero),
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'No answers yet. Go back and answer at least one item before saving.',
                ),
              ),
            )
          else
            ...answered.map(
              (item) {
                final val = _responses[item.id];
                final unit = _units[item.id];
                final ctx = _contexts[item.id];
                final note = _notes[item.id];

                return Card(
                  shape: const RoundedRectangleBorder(
                    borderRadius: BorderRadius.zero,
                  ),
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    title: Text(
                      item.name,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 3),
                        Text(
                          '$val${unit == null ? '' : ' $unit'}${ctx != null ? ' ($ctx)' : ''}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        if (note != null && note.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text('Note: $note', style: TextStyle(color: brand.muted, fontSize: 12)),
                        ],
                      ],
                    ),
                    trailing: TextButton(
                      onPressed: () => _editAnswer(item.id),
                      child: const Text('Edit'),
                    ),
                  ),
                );
              },
            ),

          const SizedBox(height: 20),
          // Integrated Resource and Cost Card (Doc 05)
          _buildResourceCostReviewCard(brand),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.zero,
              ),
            ),
            onPressed: answered.isEmpty ? null : _finishCheckIn,
            child: const Text('Confirm & save'),
          ),
        ),
      ),
    );
  }

  Widget _buildResourceCostReviewCard(GSBrandExtension brand) {
    return Card(
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.monetization_on_outlined, color: brand.primary, size: 22),
                const SizedBox(width: 8),
                const Text(
                  'Supplies, time and expenses',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Did this check-in use consumable supplies, money, or transport? (Doc 05)',
              style: TextStyle(color: brand.muted, fontSize: 12.5),
            ),
            const SizedBox(height: 12),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'none', label: Text('No extra cost')),
                ButtonSegment(value: 'record', label: Text('Add expense')),
                ButtonSegment(value: 'declined', label: Text('Skip/private')),
              ],
              selected: {_costChoice},
              onSelectionChanged: (set) => setState(() => _costChoice = set.first),
            ),
            if (_costChoice == 'record') ...[
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                initialValue: _costCategory,
                decoration: const InputDecoration(
                  labelText: 'Resource Category',
                  border: OutlineInputBorder(borderRadius: BorderRadius.zero),
                ),
                items: const [
                  DropdownMenuItem(value: 'glucose_test_strip', child: Text('Glucose test strip & lancet')),
                  DropdownMenuItem(value: 'medication', child: Text('Medication or supplement')),
                  DropdownMenuItem(value: 'travel', child: Text('Travel or transport')),
                  DropdownMenuItem(value: 'clinic_fee', child: Text('Clinic consultation or test fee')),
                  DropdownMenuItem(value: 'device_battery', child: Text('Device, cuff, or battery')),
                ],
                onChanged: (val) {
                  if (val != null) setState(() => _costCategory = val);
                },
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _costAmountCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Amount Paid (GHS)',
                        prefixText: 'GHS ',
                        border: OutlineInputBorder(borderRadius: BorderRadius.zero),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _costPayer,
                      decoration: const InputDecoration(
                        labelText: 'Payer',
                        border: OutlineInputBorder(borderRadius: BorderRadius.zero),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'account_owner', child: Text('Self (Out of pocket)')),
                        DropdownMenuItem(value: 'family_carer', child: Text('Family member')),
                        DropdownMenuItem(value: 'nhis_insurance', child: Text('NHIS Coverage')),
                      ],
                      onChanged: (val) {
                        if (val != null) setState(() => _costPayer = val);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: _costIsEstimate,
                title: const Text('This is an estimated amount', style: TextStyle(fontSize: 13)),
                onChanged: (v) => setState(() => _costIsEstimate = v ?? false),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
