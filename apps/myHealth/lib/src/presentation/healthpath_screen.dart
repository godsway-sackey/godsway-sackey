import 'package:gs_mpi/gs_mpi.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/diary_entry.dart';
import '../models/tracking_definition.dart';
import '../services/myhealth_service.dart';
import '../theme/gs_brand.dart';
import '../theme/gs_spacing.dart';
import 'dynamic_check_in_screen.dart';
import 'healthpath_journey_survey_screen.dart';
import 'myhealth_diary_entry_screen.dart';

typedef _JourneyTemplate = JourneyTemplate;

const List<_JourneyTemplate> _kJourneyTemplates = [
  _JourneyTemplate(
    title: 'Blood Pressure Walking Trial',
    goal: 'Does 30-min daily morning walking lower resting blood pressure?',
    measure: 'Blood Pressure (Systolic & Diastolic mmHg)',
    designId: 'A–B design (Baseline vs Activity)',
    baselineDays: 7,
    phaseDurationDays: 14,
    icon: Icons.favorite_rounded,
    color: Color(0xFFE11D48),
  ),
  _JourneyTemplate(
    title: 'Evening Screen-Off Sleep Protocol',
    goal:
        'Does turning off screens 1 hr before bed increase sleep duration and restfulness?',
    measure: 'Sleep Duration & Sleep Quality (Hours)',
    designId: 'A–B–A reversal design (Withdrawal)',
    baselineDays: 7,
    phaseDurationDays: 7,
    icon: Icons.bedtime_rounded,
    color: Color(0xFF4F46E5),
  ),
  _JourneyTemplate(
    title: 'Post-Meal Walking for Blood Glucose',
    goal: 'Does a 15-minute light walk after lunch reduce glucose spikes?',
    measure: 'Postprandial Blood Glucose (mmol/L)',
    designId:
        'A–B–A–B repeated design (Baseline / Activity / Baseline / Activity)',
    baselineDays: 3,
    phaseDurationDays: 7,
    icon: Icons.water_drop_rounded,
    color: Color(0xFFD97706),
  ),
  _JourneyTemplate(
    title: 'Stress Reduction: Breathwork vs Walk',
    goal:
        'Compare 10-min breathwork vs 20-min walking on resting heart rate and stress',
    measure: 'Resting Heart Rate (BPM) & Stress Score',
    designId: 'A–B–C comparison (Baseline vs Intervention 1 vs Intervention 2)',
    baselineDays: 5,
    phaseDurationDays: 10,
    icon: Icons.spa_rounded,
    color: Color(0xFF0D9488),
  ),
];

/// The unified workspace for locally recorded observations, personalized medicine profiling,
/// and embedded N-of-1 health journeys.
class HealthPathScreen extends StatefulWidget {
  final MyHealthService service;
  const HealthPathScreen({super.key, required this.service});

  @override
  State<HealthPathScreen> createState() => _HealthPathScreenState();
}

class _HealthPathScreenState extends State<HealthPathScreen> {
  List<DiaryEntry> _entries = const [];
  List<DiaryEntry> _journeys = const [];

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  void _refresh() {
    if (!mounted) return;
    setState(() {
      _entries = widget.service
          .getDiaryEntries()
          .where((e) => e.category != 'healthpath_journey')
          .toList();
      _journeys = widget.service.getHealthPathJourneys();
    });
  }

  Future<void> _diary(String category) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MyHealthDiaryEntryScreen(
          service: widget.service,
          category: category,
        ),
      ),
    );
    _refresh();
  }

  Future<void> _baseline() async {
    double? currentHeight;
    double? currentWeight;
    for (final e in _entries) {
      if (currentHeight == null && e.extraDetails['heightCm'] is num) {
        currentHeight = (e.extraDetails['heightCm'] as num).toDouble();
      }
      if (currentWeight == null && e.extraDetails['weightKg'] is num) {
        currentWeight = (e.extraDetails['weightKg'] as num).toDouble();
      }
    }

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => _PersonalBaselineDialog(
        service: widget.service,
        initialHeight: currentHeight,
        initialWeight: currentWeight,
      ),
    );

    if (saved == true && mounted) {
      _refresh();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Personal baseline updated successfully.'),
        ),
      );
    }
  }

  Future<void> _consent() async {
    var agreed = false;
    await showDialog<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, change) => AlertDialog(
          title: const Text('Informed Research & N-of-1 Consent'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Before initiating or tracking self-directed N-of-1 health journeys, please review and confirm the research terms:',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                ),
                const SizedBox(height: 10),
                const Text(
                  '• Purpose: Exploratory personal observation and longitudinal tracking.\n'
                  '• Safety & Clinical Boundary: Personal discovery observations do not substitute professional medical care, diagnosis, or emergency response.\n'
                  '• Ethical Protection: Proxy N-of-1 experimentation on dependants or family members is strictly prohibited.\n'
                  '• Data Custody: Observations reside in offline phone storage until you explicitly pair or export them.',
                  style: TextStyle(fontSize: 12.5, height: 1.4),
                ),
                const SizedBox(height: 14),
                CheckboxListTile(
                  value: agreed,
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'I understand that personal discovery observations are descriptive and self-directed.',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  onChanged: (v) => change(() => agreed = v ?? false),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: agreed
                  ? () {
                      widget.service.recordHealthPathResearchConsent(
                        version: 'v1.0',
                      );
                      Navigator.pop(context);
                    }
                  : null,
              child: const Text('Agree & Enable'),
            ),
          ],
        ),
      ),
    );
    _refresh();
  }

  Future<void> _startJourneyDialog({_JourneyTemplate? template}) async {
    if (!widget.service.hasActiveHealthPathResearchConsent) {
      await _consent();
      if (!widget.service.hasActiveHealthPathResearchConsent) return;
    }
    if (!mounted) return;

    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => HealthPathJourneySurveyScreen(
          service: widget.service,
          initialTemplate: template,
          onStarted: () {
            _refresh();
          },
        ),
      ),
    );
    _refresh();
  }

  void _showSettingsModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (bottomCtx) {
        return Material(
          color: Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Personal Discovery Settings',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => Navigator.pop(bottomCtx),
                    ),
                  ],
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(
                    Icons.straighten_rounded,
                    color: Colors.teal,
                  ),
                  title: const Text('Personal Baseline (Height & Weight)'),
                  subtitle: const Text(
                    'Required for BMI computation and metabolic profiling',
                  ),
                  trailing: OutlinedButton(
                    onPressed: () {
                      Navigator.pop(bottomCtx);
                      _baseline();
                    },
                    child: const Text('Set baseline'),
                  ),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(
                    Icons.checklist_rtl_rounded,
                    color: Colors.blue,
                  ),
                  title: const Text('Tracking Catalogue'),
                  subtitle: const Text(
                    'Select which metrics you wish to track daily',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () {
                    Navigator.pop(bottomCtx);
                    _showTrackingCatalogueDialog();
                  },
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(
                    Icons.verified_user_outlined,
                    color: Colors.indigo,
                  ),
                  title: const Text('Research Terms & Consent'),
                  subtitle: Text(
                    widget.service.hasActiveHealthPathResearchConsent
                        ? 'Consent active (Version v1.0)'
                        : 'Consent not granted yet',
                  ),
                  trailing: TextButton(
                    onPressed: () {
                      Navigator.pop(bottomCtx);
                      _consent();
                    },
                    child: Text(
                      widget.service.hasActiveHealthPathResearchConsent
                          ? 'Review'
                          : 'Enable',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      },
    );
  }

  void _showTrackingCatalogueDialog() {
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: const Text('My Tracking Preferences'),
          content: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(ctx).size.height * 0.65,
              maxWidth: 400,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: trackingCatalogue.map((definition) {
                  final selected = widget.service
                      .getPreferences()
                      .trackedMeasurementIds
                      .contains(definition.id);
                  return CheckboxListTile(
                    value: selected,
                    title: Text(
                      definition.name,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      definition.description,
                      style: const TextStyle(fontSize: 12),
                    ),
                    onChanged: (value) {
                      final ids = {
                        ...widget.service
                            .getPreferences()
                            .trackedMeasurementIds,
                      };
                      value == true
                          ? ids.add(definition.id)
                          : ids.remove(definition.id);
                      widget.service.updatePreferences(
                        trackedMeasurementIds: ids,
                      );
                      setDialogState(() {});
                      _refresh();
                    },
                  );
                }).toList(),
              ),
            ),
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Done'),
            ),
          ],
        ),
      ),
    );
  }

  void _showHistoryModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(ctx).size.height * 0.82,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Observations & Journey History',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const Divider(),
              Expanded(
                child: ListView(
                  children: [
                    const Text(
                      'Recent Observations',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: Colors.teal,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (_entries.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(12),
                        child: Text('No personal observations recorded yet.'),
                      )
                    else
                      ..._entries.map((e) {
                        final d = e.timestamp.toLocal();
                        final dStr =
                            '${d.day.toString().padLeft(2, '0')}-${d.month.toString().padLeft(2, '0')}-${d.year} ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
                        return ListTile(
                          dense: true,
                          leading: const Icon(
                            Icons.timeline_rounded,
                            color: Colors.teal,
                          ),
                          title: Text(
                            e.categoryLabel,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            '$dStr • ${e.extraDetails['origin'] ?? 'self-reported'}',
                          ),
                          trailing: e.systolicBp != null
                              ? Text(
                                  '${e.systolicBp}/${e.diastolicBp} mmHg',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                )
                              : e.bloodGlucose != null
                              ? Text(
                                  '${e.bloodGlucose} mmol/L',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                )
                              : e.sleepHours != null
                              ? Text(
                                  '${e.sleepHours} hrs',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                )
                              : null,
                        );
                      }),
                    const SizedBox(height: 16),
                    const Text(
                      'All Journeys (Active & Archived)',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: Colors.indigo,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (_journeys.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(12),
                        child: Text('No health journeys initiated yet.'),
                      )
                    else
                      ..._journeys.map((j) {
                        final status =
                            j.extraDetails['status'] as String? ?? 'active';
                        final isCompleted = status == 'completed';
                        return ListTile(
                          dense: true,
                          leading: Icon(
                            isCompleted
                                ? Icons.check_circle_rounded
                                : Icons.pending_rounded,
                            color: isCompleted
                                ? Colors.green
                                : Colors.amber.shade800,
                          ),
                          title: Text(
                            j.extraDetails['goal'] as String? ??
                                'Health Journey',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            '${j.extraDetails['approach']} • Status: $status',
                            style: const TextStyle(fontSize: 12),
                          ),
                        );
                      }),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _shareJourney(DiaryEntry active) {
    final goal = active.extraDetails['goal'] ?? 'Journey';
    final approach = active.extraDetails['approach'] ?? 'N-of-1';
    final measure = active.extraDetails['measure'] ?? 'Outcome';
    final started = active.timestamp.toLocal();
    final startedStr =
        '${started.day.toString().padLeft(2, '0')}-${started.month.toString().padLeft(2, '0')}-${started.year}';

    final text =
        'Personal N-of-1 Discovery Summary:\n'
        '• Goal: $goal\n'
        '• Design: $approach\n'
        '• Observed Outcome: $measure\n'
        '• Initiated: $startedStr\n'
        '• Total Observations Recorded: ${_entries.length}\n'
        'Generated via HealthOS myHealth.';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
        title: const Text('Share Journey Summary'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Share this structured N-of-1 summary with your healthcare provider:',
              style: TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: SelectableText(
                text,
                style: const TextStyle(
                  fontSize: 12.5,
                  height: 1.4,
                  fontFamily: 'monospace',
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
          FilledButton.icon(
            icon: const Icon(Icons.copy_rounded, size: 18),
            label: const Text('Copy to Clipboard'),
            onPressed: () {
              Clipboard.setData(ClipboardData(text: text));
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Journey summary copied to clipboard.'),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final brand = context.gsBrand;
    if (!widget.service.getPreferences().healthPathEnabled) {
      return Scaffold(
        backgroundColor: brand.background,
        appBar: AppBar(title: const Text('Discover')),
        body: Center(
          child: FilledButton(
            onPressed: () {
              widget.service.updatePreferences(healthPathEnabled: true);
              _refresh();
            },
            child: const Text('Enable Discover'),
          ),
        ),
      );
    }

    final active = widget.service.activeHealthPathJourney;

    return Scaffold(
      backgroundColor: brand.background,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Discover',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 20),
            ),
            Text(
              'Personal N-of-1 Research & Health Phenotype',
              style: TextStyle(fontSize: 12, color: brand.muted),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Today’s Check-in',
            icon: const Icon(Icons.bolt_rounded, color: Colors.teal),
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => DynamicCheckInScreen(service: widget.service),
                ),
              );
              _refresh();
            },
          ),
          IconButton(
            tooltip: 'History & Archive',
            icon: const Icon(Icons.history_rounded),
            onPressed: _showHistoryModal,
          ),
          IconButton(
            tooltip: 'Settings & Baseline',
            icon: const Icon(Icons.settings_outlined),
            onPressed: _showSettingsModal,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(
          horizontal: GSSpacing.phonePagePadding,
          vertical: GSSpacing.sm,
        ),
        children: [
          // 1. Personalized Health Profile & Recommendations Card
          _buildPersonalizedHealthProfileCard(brand),
          const SizedBox(height: 14),

          // 2. Active Journey Workspace (or Ready-to-Start Templates Hub)
          if (active != null)
            _buildActiveJourneyWorkspace(brand, active)
          else
            _buildReadyToStartJourneysHub(brand),
          const SizedBox(height: 14),

          // 3. Today's Routine Observations Card
          _buildTodayObservationsCard(brand),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  /// 1. Personalized Medicine Profile & Recommendations Component
  Widget _buildPersonalizedHealthProfileCard(GSBrandExtension brand) {
    // 1. Compute vitals analytics across entries
    final bpEntries = _entries
        .where((e) => e.systolicBp != null && e.diastolicBp != null)
        .toList();
    final glucoseEntries = _entries
        .where((e) => e.bloodGlucose != null)
        .toList();
    final sleepEntries = _entries.where((e) => e.sleepHours != null).toList();
    final weightEntries = _entries
        .where((e) => e.extraDetails['weightKg'] is num)
        .toList();

    double? avgSys;
    double? avgDia;
    double? mapValue;
    if (bpEntries.isNotEmpty) {
      final sumSys = bpEntries.fold<int>(0, (acc, e) => acc + e.systolicBp!);
      final sumDia = bpEntries.fold<int>(0, (acc, e) => acc + e.diastolicBp!);
      avgSys = sumSys / bpEntries.length;
      avgDia = sumDia / bpEntries.length;
      mapValue = avgDia + (avgSys - avgDia) / 3.0;
    }

    double? avgGlucose;
    if (glucoseEntries.isNotEmpty) {
      final sumG = glucoseEntries.fold<double>(
        0.0,
        (acc, e) => acc + e.bloodGlucose!,
      );
      avgGlucose = sumG / glucoseEntries.length;
    }

    double? avgSleep;
    if (sleepEntries.isNotEmpty) {
      final sumS = sleepEntries.fold<double>(
        0.0,
        (acc, e) => acc + e.sleepHours!,
      );
      avgSleep = sumS / sleepEntries.length;
    }

    final h = widget.service.latestHeightCm();
    final latestWeight = weightEntries.isNotEmpty
        ? (weightEntries.first.extraDetails['weightKg'] as num).toDouble()
        : null;
    final bmi = BmiCalculator.calculate(weightKg: latestWeight, height: h);

    // Recommendations generation
    final List<Widget> recommendations = [];

    if (avgSys != null && (avgSys >= 130 || avgDia! >= 85)) {
      recommendations.add(
        _recommendationTile(
          icon: Icons.favorite_rounded,
          color: Colors.red.shade700,
          title: 'Cardiovascular Profile: Stage 1 / Elevated BP',
          text:
              'Average BP is ${avgSys.toStringAsFixed(0)}/${avgDia!.toStringAsFixed(0)} mmHg (MAP: ${mapValue!.toStringAsFixed(0)} mmHg). Dietary sodium moderation (<2g/day) and daily 30-minute moderate aerobic walking can lower systolic BP by 5–8 mmHg.',
          actionLabel: 'Start BP Walking Trial',
          onAction: () => _startJourneyDialog(template: _kJourneyTemplates[0]),
        ),
      );
    }

    if (avgSleep != null && avgSleep < 7.0) {
      recommendations.add(
        _recommendationTile(
          icon: Icons.bedtime_rounded,
          color: Colors.indigo,
          title: 'Rest & Circadian: Sleep Deficit Observed',
          text:
              'Average sleep duration is ${avgSleep.toStringAsFixed(1)} hrs/night. Inadequate sleep elevates nocturnal sympathetic tone. An evening screen-off protocol can restore sleep duration.',
          actionLabel: 'Start Sleep Protocol',
          onAction: () => _startJourneyDialog(template: _kJourneyTemplates[1]),
        ),
      );
    }

    if (avgGlucose != null && avgGlucose > 7.0) {
      recommendations.add(
        _recommendationTile(
          icon: Icons.water_drop_rounded,
          color: Colors.amber.shade900,
          title: 'Metabolic Balance: Postprandial Excursions',
          text:
              'Average glucose is ${avgGlucose.toStringAsFixed(1)} mmol/L. A 15-minute light walk immediately following meals blunts peak glycemic spikes.',
          actionLabel: 'Start Glucose Walk Trial',
          onAction: () => _startJourneyDialog(template: _kJourneyTemplates[2]),
        ),
      );
    }

    if (bmi != null && bmi >= 25.0) {
      recommendations.add(
        _recommendationTile(
          icon: Icons.monitor_weight_outlined,
          color: Colors.teal.shade800,
          title:
              'Metabolic Index: BMI ${bmi.toStringAsFixed(1)} (${bmi >= 30 ? 'Class I' : 'Overweight'})',
          text:
              'Graduated daily physical activity targets and routine weight monitoring support long-term cardiovascular resilience.',
          actionLabel: 'Set Progressive Walking Goal',
          onAction: () => _startJourneyDialog(template: _kJourneyTemplates[0]),
        ),
      );
    }

    if (recommendations.isEmpty) {
      recommendations.add(
        _recommendationTile(
          icon: Icons.auto_awesome_rounded,
          color: Colors.teal.shade700,
          title: 'Personalized Preventive Medicine Profile',
          text:
              'Observations are within healthy reference intervals. Longitudinal tracking establishes your unique physiological baseline for early deviation detection.',
          actionLabel: 'Explore N-of-1 Trials',
          onAction: () => _startJourneyDialog(),
        ),
      );
    }

    return Card(
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      elevation: 0,
      color: brand.cardSolid,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.teal.shade50,
                    borderRadius: BorderRadius.zero,
                  ),
                  child: Icon(
                    Icons.person_search_rounded,
                    color: Colors.teal.shade800,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Personalized Health Profile',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        'Continuous phenotyping & evidence-based recommendations',
                        style: TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // 4-Column Quick Biometric Highlights
            Row(
              children: [
                _biometricPill(
                  label: 'Blood Pressure',
                  value: avgSys != null
                      ? '${avgSys.toStringAsFixed(0)}/${avgDia!.toStringAsFixed(0)}'
                      : '—',
                  unit: 'mmHg',
                  badge: avgSys == null
                      ? 'No data'
                      : avgSys >= 140
                      ? 'Stage 2'
                      : avgSys >= 130
                      ? 'Stage 1'
                      : 'Optimal',
                  badgeColor: avgSys == null
                      ? Colors.grey
                      : avgSys >= 130
                      ? Colors.red
                      : Colors.teal,
                ),
                const SizedBox(width: 8),
                _biometricPill(
                  label: 'BMI (Baseline)',
                  value: bmi != null
                      ? bmi.toStringAsFixed(1)
                      : (latestWeight != null
                            ? '${latestWeight.toStringAsFixed(0)}kg'
                            : '—'),
                  unit: bmi != null ? 'kg/m²' : '',
                  badge: bmi == null
                      ? 'Tap to set'
                      : (bmi < 25 ? 'Normal' : 'Elevated'),
                  badgeColor: bmi == null
                      ? Colors.amber.shade800
                      : (bmi < 25 ? Colors.teal : Colors.amber.shade900),
                  onTap: _baseline,
                ),
                const SizedBox(width: 8),
                _biometricPill(
                  label: 'Sleep Average',
                  value: avgSleep != null ? avgSleep.toStringAsFixed(1) : '—',
                  unit: 'hrs',
                  badge: avgSleep == null
                      ? 'No data'
                      : (avgSleep >= 7 ? 'Optimal' : 'Deficit'),
                  badgeColor: avgSleep == null
                      ? Colors.grey
                      : (avgSleep >= 7 ? Colors.teal : Colors.indigo),
                ),
              ],
            ),
            const SizedBox(height: 14),
            const Divider(height: 1),
            const SizedBox(height: 12),

            // Tailored Recommendations
            Text(
              'Evidence-Based Recommendations for You',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: Colors.grey.shade800,
              ),
            ),
            const SizedBox(height: 8),
            ...recommendations,
          ],
        ),
      ),
    );
  }

  Widget _biometricPill({
    required String label,
    required String value,
    required String unit,
    required String badge,
    required Color badgeColor,
    VoidCallback? onTap,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.zero,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
          decoration: BoxDecoration(
            color: Colors.grey.shade50,
            borderRadius: BorderRadius.zero,
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.grey.shade600,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (unit.isNotEmpty) ...[
                    const SizedBox(width: 2),
                    Text(
                      unit,
                      style: TextStyle(
                        fontSize: 10,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.zero,
                ),
                child: Text(
                  badge,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: badgeColor,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _recommendationTile({
    required IconData icon,
    required Color color,
    required String title,
    required String text,
    required String actionLabel,
    required VoidCallback onAction,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.05),
          borderRadius: BorderRadius.zero,
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: color,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              text,
              style: const TextStyle(
                fontSize: 12,
                height: 1.35,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.tonal(
                style: FilledButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  backgroundColor: color.withValues(alpha: 0.15),
                  foregroundColor: color,
                  shape: const RoundedRectangleBorder(
                    borderRadius: BorderRadius.zero,
                  ),
                ),
                onPressed: onAction,
                child: Text(
                  actionLabel,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 2. Active Health Journey Workspace with Embedded Measurements & Real-Time Results
  Widget _buildActiveJourneyWorkspace(
    GSBrandExtension brand,
    DiaryEntry active,
  ) {
    final goal = active.extraDetails['goal'] as String? ?? 'Health Journey';
    final approach = active.extraDetails['approach'] as String? ?? 'A–B design';
    final measure =
        active.extraDetails['measure'] as String? ?? 'Primary Metric';
    final baselineDays =
        (active.extraDetails['baselineDays'] as num?)?.toInt() ?? 7;
    final phaseDuration =
        (active.extraDetails['phaseDurationDays'] as num?)?.toInt() ?? 14;

    final startedAt = active.timestamp.toLocal();
    final now = DateTime.now();
    final elapsedDays = now.difference(startedAt).inDays + 1;

    final bool inBaseline = elapsedDays <= baselineDays;
    final String phaseLabel = inBaseline
        ? 'Phase A: Baseline Observation (Day $elapsedDays of $baselineDays)'
        : 'Phase B: Active Intervention (Day ${elapsedDays - baselineDays} of $phaseDuration)';

    // Compute embedded phase results
    final baselineEnd = startedAt.add(Duration(days: baselineDays));
    final baselineReadings = _entries.where((e) {
      return e.timestamp.toLocal().isAfter(startedAt) &&
          e.timestamp.toLocal().isBefore(baselineEnd);
    }).toList();

    final interventionReadings = _entries.where((e) {
      return e.timestamp.toLocal().isAfter(baselineEnd);
    }).toList();

    // Outcome extraction (BP or sleep or glucose)
    double? baselineMean;
    double? interventionMean;
    String outcomeUnit = '';

    if (measure.toLowerCase().contains('pressure') ||
        measure.toLowerCase().contains('bp')) {
      outcomeUnit = 'mmHg (SBP)';
      final baseVals = baselineReadings
          .where((e) => e.systolicBp != null)
          .map((e) => e.systolicBp!.toDouble())
          .toList();
      final interVals = interventionReadings
          .where((e) => e.systolicBp != null)
          .map((e) => e.systolicBp!.toDouble())
          .toList();
      if (baseVals.isNotEmpty) {
        baselineMean = baseVals.reduce((a, b) => a + b) / baseVals.length;
      }
      if (interVals.isNotEmpty) {
        interventionMean = interVals.reduce((a, b) => a + b) / interVals.length;
      }
    } else if (measure.toLowerCase().contains('sleep')) {
      outcomeUnit = 'hrs';
      final baseVals = baselineReadings
          .where((e) => e.sleepHours != null)
          .map((e) => e.sleepHours!)
          .toList();
      final interVals = interventionReadings
          .where((e) => e.sleepHours != null)
          .map((e) => e.sleepHours!)
          .toList();
      if (baseVals.isNotEmpty) {
        baselineMean = baseVals.reduce((a, b) => a + b) / baseVals.length;
      }
      if (interVals.isNotEmpty) {
        interventionMean = interVals.reduce((a, b) => a + b) / interVals.length;
      }
    } else if (measure.toLowerCase().contains('glucose')) {
      outcomeUnit = 'mmol/L';
      final baseVals = baselineReadings
          .where((e) => e.bloodGlucose != null)
          .map((e) => e.bloodGlucose!)
          .toList();
      final interVals = interventionReadings
          .where((e) => e.bloodGlucose != null)
          .map((e) => e.bloodGlucose!)
          .toList();
      if (baseVals.isNotEmpty) {
        baselineMean = baseVals.reduce((a, b) => a + b) / baseVals.length;
      }
      if (interVals.isNotEmpty) {
        interventionMean = interVals.reduce((a, b) => a + b) / interVals.length;
      }
    }

    double? delta;
    if (baselineMean != null && interventionMean != null) {
      delta = interventionMean - baselineMean;
    }

    return Card(
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      elevation: 0,
      color: brand.cardSolid,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Journey Title & Top Menu
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.indigo.shade50,
                    borderRadius: BorderRadius.zero,
                  ),
                  child: Icon(
                    Icons.explore_rounded,
                    color: Colors.indigo.shade700,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        goal,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        '$approach • Target: $measure',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  icon: const Icon(Icons.more_vert_rounded),
                  onSelected: (val) {
                    switch (val) {
                      case 'reset':
                        widget.service.resetHealthPathJourney(active.id);
                        _refresh();
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Journey reset to Day 1.'),
                          ),
                        );
                        break;
                      case 'complete':
                        widget.service.updateHealthPathJourneyStatus(
                          active.id,
                          'completed',
                        );
                        _refresh();
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Journey completed & archived.'),
                          ),
                        );
                        break;
                      case 'share':
                        _shareJourney(active);
                        break;
                      case 'delete':
                        widget.service.deleteHealthPathJourney(active.id);
                        _refresh();
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Journey deleted.')),
                        );
                        break;
                    }
                  },
                  itemBuilder: (ctx) => [
                    const PopupMenuItem(
                      value: 'reset',
                      child: Row(
                        children: [
                          Icon(Icons.refresh_rounded, size: 18),
                          SizedBox(width: 8),
                          Text('Reset to Day 1'),
                        ],
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'complete',
                      child: Row(
                        children: [
                          Icon(
                            Icons.check_circle_outline,
                            size: 18,
                            color: Colors.green,
                          ),
                          SizedBox(width: 8),
                          Text('Complete & Archive'),
                        ],
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'share',
                      child: Row(
                        children: [
                          Icon(
                            Icons.share_outlined,
                            size: 18,
                            color: Colors.blue,
                          ),
                          SizedBox(width: 8),
                          Text('Share Journey Data'),
                        ],
                      ),
                    ),
                    const PopupMenuDivider(),
                    const PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: [
                          Icon(
                            Icons.delete_outline,
                            size: 18,
                            color: Colors.red,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'Delete Journey',
                            style: TextStyle(color: Colors.red),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Active Phase Progression Bar
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: inBaseline ? Colors.teal.shade50 : Colors.indigo.shade50,
                borderRadius: BorderRadius.zero,
                border: Border.all(
                  color: inBaseline
                      ? Colors.teal.shade200
                      : Colors.indigo.shade200,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        inBaseline
                            ? Icons.hourglass_top_rounded
                            : Icons.flash_on_rounded,
                        size: 18,
                        color: inBaseline
                            ? Colors.teal.shade800
                            : Colors.indigo.shade800,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        phaseLabel,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: inBaseline
                              ? Colors.teal.shade900
                              : Colors.indigo.shade900,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    inBaseline
                        ? 'Maintain your routine without modifying lifestyle factors to establish an unconfounded baseline.'
                        : 'Actively adhere to the planned intervention daily and log measurements.',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: inBaseline
                          ? Colors.teal.shade900
                          : Colors.indigo.shade900,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Embedded Direct Measurement Recording
            Text(
              'Log Measurement for this Journey',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: Colors.grey.shade800,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.tonalIcon(
                  style: FilledButton.styleFrom(
                    shape: const RoundedRectangleBorder(
                      borderRadius: BorderRadius.zero,
                    ),
                  ),
                  onPressed: () => _diary('vitals'),
                  icon: const Icon(Icons.favorite_border_rounded, size: 18),
                  label: const Text('Log Blood Pressure & Vitals'),
                ),
                FilledButton.tonalIcon(
                  style: FilledButton.styleFrom(
                    shape: const RoundedRectangleBorder(
                      borderRadius: BorderRadius.zero,
                    ),
                  ),
                  onPressed: () => _diary('mental_wellbeing'),
                  icon: const Icon(Icons.bedtime_outlined, size: 18),
                  label: const Text('Log Sleep & Mood'),
                ),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    shape: const RoundedRectangleBorder(
                      borderRadius: BorderRadius.zero,
                    ),
                  ),
                  onPressed: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            DynamicCheckInScreen(service: widget.service),
                      ),
                    );
                    _refresh();
                  },
                  icon: const Icon(Icons.bolt_rounded, size: 18),
                  label: const Text('Daily Check-in'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(height: 1),
            const SizedBox(height: 12),

            // Embedded Results & Phase Comparisons
            Text(
              'Embedded Phase Comparison & Results',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: Colors.grey.shade800,
              ),
            ),
            const SizedBox(height: 8),

            if (baselineMean == null && interventionMean == null)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: BorderRadius.zero,
                ),
                child: Row(
                  children: [
                    Icon(Icons.analytics_outlined, color: Colors.grey.shade600),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'No readings recorded during this journey yet. Use the buttons above to log your first observation.',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade700,
                        ),
                      ),
                    ),
                  ],
                ),
              )
            else
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.teal.shade50,
                            borderRadius: BorderRadius.zero,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Phase A (Baseline)',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.teal.shade800,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                baselineMean != null
                                    ? '${baselineMean.toStringAsFixed(1)} $outcomeUnit'
                                    : 'Pending',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                'N = ${baselineReadings.length} readings',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.indigo.shade50,
                            borderRadius: BorderRadius.zero,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Phase B (Intervention)',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.indigo.shade800,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                interventionMean != null
                                    ? '${interventionMean.toStringAsFixed(1)} $outcomeUnit'
                                    : 'Pending',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                'N = ${interventionReadings.length} readings',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (delta != null) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: delta < 0
                            ? Colors.green.shade50
                            : Colors.amber.shade50,
                        borderRadius: BorderRadius.zero,
                        border: Border.all(
                          color: delta < 0
                              ? Colors.green.shade200
                              : Colors.amber.shade200,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            delta < 0
                                ? Icons.trending_down_rounded
                                : Icons.trending_up_rounded,
                            color: delta < 0
                                ? Colors.green.shade800
                                : Colors.amber.shade900,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Observed Difference: ${delta > 0 ? '+' : ''}${delta.toStringAsFixed(1)} $outcomeUnit (${((delta / baselineMean!) * 100).toStringAsFixed(1)}% change vs baseline)',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: delta < 0
                                    ? Colors.green.shade900
                                    : Colors.amber.shade900,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),

            const SizedBox(height: 14),

            // Embedded Action / Settings Bar
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton.icon(
                  onPressed: () => _shareJourney(active),
                  icon: const Icon(Icons.share_outlined, size: 16),
                  label: const Text('Share Data'),
                ),
                const SizedBox(width: 4),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    shape: const RoundedRectangleBorder(
                      borderRadius: BorderRadius.zero,
                    ),
                  ),
                  onPressed: () {
                    widget.service.resetHealthPathJourney(active.id);
                    _refresh();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Journey reset to Day 1.')),
                    );
                  },
                  icon: const Icon(Icons.refresh_rounded, size: 16),
                  label: const Text('Reset'),
                ),
                const SizedBox(width: 6),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    shape: const RoundedRectangleBorder(
                      borderRadius: BorderRadius.zero,
                    ),
                  ),
                  onPressed: () {
                    widget.service.updateHealthPathJourneyStatus(
                      active.id,
                      'completed',
                    );
                    _refresh();
                  },
                  icon: const Icon(Icons.check, size: 16),
                  label: const Text('Complete'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// 2b. Ready-to-Start Journeys Hub (when no journey is active)
  Widget _buildReadyToStartJourneysHub(GSBrandExtension brand) {
    return Card(
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      elevation: 0,
      color: brand.cardSolid,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.indigo.shade50,
                    borderRadius: BorderRadius.zero,
                  ),
                  child: Icon(
                    Icons.flag_circle_rounded,
                    color: Colors.indigo.shade700,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Start a Health Journey (N-of-1)',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        'Select a 1-tap clinical protocol or design a custom trial',
                        style: TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // 1-Tap Template Cards
            ..._kJourneyTemplates.map((template) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.zero,
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: template.color.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.zero,
                        ),
                        child: Icon(
                          template.icon,
                          color: template.color,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              template.title,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              template.goal,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                color: Colors.grey.shade700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton.tonal(
                        style: FilledButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          shape: const RoundedRectangleBorder(
                            borderRadius: BorderRadius.zero,
                          ),
                        ),
                        onPressed: () =>
                            _startJourneyDialog(template: template),
                        child: const Text(
                          'Start',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),

            const SizedBox(height: 6),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.zero,
                ),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              onPressed: () => _startJourneyDialog(),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Custom N-of-1 Research Protocol'),
            ),
          ],
        ),
      ),
    );
  }

  /// 3. Today's Observations & Routine Measurements
  Widget _buildTodayObservationsCard(GSBrandExtension brand) {
    final today = DateTime.now();
    final todayCheckIns = _entries.where((e) {
      final d = e.timestamp.toLocal();
      return d.year == today.year &&
          d.month == today.month &&
          d.day == today.day &&
          e.category == 'daily_checkin';
    }).toList();

    final isDone = todayCheckIns.isNotEmpty;

    return Card(
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      elevation: 0,
      color: brand.cardSolid,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: isDone ? Colors.green.shade50 : Colors.amber.shade50,
                    borderRadius: BorderRadius.zero,
                  ),
                  child: Icon(
                    isDone
                        ? Icons.check_circle_rounded
                        : Icons.calendar_today_rounded,
                    color: isDone
                        ? Colors.green.shade700
                        : Colors.amber.shade800,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isDone
                            ? 'Today’s Check-in Logged'
                            : 'Daily Observation Check-in',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        isDone
                            ? 'Routine self-observations recorded for today'
                            : 'Log your daily vitals, sleep, mood, and symptoms',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(
                    shape: const RoundedRectangleBorder(
                      borderRadius: BorderRadius.zero,
                    ),
                  ),
                  onPressed: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            DynamicCheckInScreen(service: widget.service),
                      ),
                    );
                    _refresh();
                  },
                  child: Text(isDone ? 'Update' : 'Check in'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: _baseline,
                  icon: const Icon(Icons.straighten_rounded, size: 16),
                  label: const Text('Set baseline'),
                ),
                OutlinedButton.icon(
                  onPressed: () => _diary('vitals'),
                  icon: const Icon(Icons.favorite_outline_rounded, size: 16),
                  label: const Text('Record Vitals'),
                ),
                OutlinedButton.icon(
                  onPressed: () => _diary('mental_wellbeing'),
                  icon: const Icon(Icons.bedtime_outlined, size: 16),
                  label: const Text('Record Sleep & Mood'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PersonalBaselineDialog extends StatefulWidget {
  final MyHealthService service;
  final double? initialHeight;
  final double? initialWeight;

  const _PersonalBaselineDialog({
    required this.service,
    this.initialHeight,
    this.initialWeight,
  });

  @override
  State<_PersonalBaselineDialog> createState() =>
      _PersonalBaselineDialogState();
}

class _PersonalBaselineDialogState extends State<_PersonalBaselineDialog> {
  late final TextEditingController _heightController;
  late final TextEditingController _weightController;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _heightController = TextEditingController(
      text: widget.initialHeight != null
          ? widget.initialHeight!.toString()
          : '',
    );
    _weightController = TextEditingController(
      text: widget.initialWeight != null
          ? widget.initialWeight!.toString()
          : '',
    );
  }

  @override
  void dispose() {
    _heightController.dispose();
    _weightController.dispose();
    super.dispose();
  }

  void _save() {
    final hText = _heightController.text.trim();
    final wText = _weightController.text.trim();

    final h = hText.isNotEmpty ? double.tryParse(hText) : null;
    final w = wText.isNotEmpty ? double.tryParse(wText) : null;

    if (h == null && w == null) {
      setState(
        () => _errorMessage = 'Please enter at least a height or weight.',
      );
      return;
    }

    if (hText.isNotEmpty && (h == null || h <= 0 || h > 300)) {
      setState(() => _errorMessage = 'Height must be between 1 and 300 cm.');
      return;
    }

    if (wText.isNotEmpty && (w == null || w <= 0 || w > 700)) {
      setState(() => _errorMessage = 'Weight must be between 1 and 700 kg.');
      return;
    }

    final result = widget.service.saveHealthPathBaseline(
      heightCm: h,
      weightKg: w,
    );

    if (result.isSuccess) {
      Navigator.of(context).pop(true);
    } else {
      setState(
        () => _errorMessage = result.errorOrNull ?? 'Failed to save baseline.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: const Text('Personal baseline'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _heightController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: 'Height (cm)',
                hintText: 'e.g. 175',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _weightController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: 'Baseline weight (kg)',
                hintText: 'e.g. 70',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'This is saved as a dated observation. Later measurements do not overwrite it.',
              style: TextStyle(fontSize: 12),
            ),
            if (_errorMessage != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(8),
                color: Colors.red.shade50,
                child: Text(
                  _errorMessage!,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: Colors.red.shade900,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          onPressed: _save,
          child: const Text('Save'),
        ),
      ],
    );
  }
}
