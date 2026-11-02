import 'package:flutter/material.dart';

import '../models/diary_entry.dart';
import '../services/myhealth_service.dart';
import '../theme/gs_brand.dart';
import '../theme/gs_spacing.dart';

/// Optional Home Health Tracking Screen.
///
/// Supports exactly the 4 canonical patient-facing trackers:
/// 1. Blood Pressure (Systolic/Diastolic mmHg, Pulse bpm)
/// 2. Blood Sugar (Fasting / Post-meal mg/dL or mmol/L)
/// 3. Body Weight (kg)
/// 4. Symptoms (Symptom name, severity, notes)
///
/// Features:
/// - Quick logging modals with simple numeric inputs.
/// - Configure which of the 4 trackers are enabled.
/// - Clear historical logs with timestamps.
/// - Zero algorithmic research or clinical diagnosis overlays.
class MyHealthTrackingScreen extends StatefulWidget {
  final MyHealthService service;

  const MyHealthTrackingScreen({super.key, required this.service});

  @override
  State<MyHealthTrackingScreen> createState() => _MyHealthTrackingScreenState();
}

class _MyHealthTrackingScreenState extends State<MyHealthTrackingScreen> {
  List<DiaryEntry> _entries = [];

  // 4 Supported Trackers
  bool _trackBp = true;
  bool _trackGlucose = true;
  bool _trackWeight = true;
  bool _trackSymptoms = true;

  @override
  void initState() {
    super.initState();
    _loadPreferences();
    _refresh();
  }

  void _loadPreferences() {
    final prefs = widget.service.getPreferences();
    final tracked = prefs.trackedMeasurementIds;
    if (tracked.isNotEmpty) {
      _trackBp = tracked.contains('bp');
      _trackGlucose = tracked.contains('glucose');
      _trackWeight = tracked.contains('weight');
      _trackSymptoms = tracked.contains('symptoms');
    }
  }

  void _savePreferences() {
    final list = <String>[];
    if (_trackBp) list.add('bp');
    if (_trackGlucose) list.add('glucose');
    if (_trackWeight) list.add('weight');
    if (_trackSymptoms) list.add('symptoms');
    widget.service.updatePreferences(trackedMeasurementIds: list.toSet());
  }

  void _refresh() {
    if (!mounted) return;
    setState(() {
      _entries = widget.service.getDiaryEntries();
    });
  }

  void _showConfigureTrackersDialog() {
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: const Text('Choose Trackers to Display'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SwitchListTile(
                  title: const Text('Blood Pressure'),
                  subtitle: const Text('Systolic & diastolic pressure in mmHg'),
                  value: _trackBp,
                  onChanged: (val) {
                    setDialogState(() => _trackBp = val);
                    setState(() => _trackBp = val);
                    _savePreferences();
                  },
                ),
                SwitchListTile(
                  title: const Text('Blood Sugar (Glucose)'),
                  subtitle: const Text('Fasting or post-meal levels'),
                  value: _trackGlucose,
                  onChanged: (val) {
                    setDialogState(() => _trackGlucose = val);
                    setState(() => _trackGlucose = val);
                    _savePreferences();
                  },
                ),
                SwitchListTile(
                  title: const Text('Body Weight'),
                  subtitle: const Text('Track weight in kilograms'),
                  value: _trackWeight,
                  onChanged: (val) {
                    setDialogState(() => _trackWeight = val);
                    setState(() => _trackWeight = val);
                    _savePreferences();
                  },
                ),
                SwitchListTile(
                  title: const Text('Symptoms'),
                  subtitle: const Text('Note any discomfort or symptoms'),
                  value: _trackSymptoms,
                  onChanged: (val) {
                    setDialogState(() => _trackSymptoms = val);
                    setState(() => _trackSymptoms = val);
                    _savePreferences();
                  },
                ),
              ],
            ),
            actions: [
              FilledButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Done'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showLogBpDialog() {
    final sysCtrl = TextEditingController();
    final diaCtrl = TextEditingController();
    final pulseCtrl = TextEditingController();
    final notesCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final brand = ctx.gsBrand;
        return Container(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          decoration: BoxDecoration(
            color: brand.cardSolid,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(Icons.favorite, color: Colors.red, size: 22),
                  const SizedBox(width: 8),
                  const Text(
                    'Log Blood Pressure',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(ctx).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: sysCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Systolic (mmHg) *',
                        hintText: 'e.g. 120',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: diaCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Diastolic (mmHg) *',
                        hintText: 'e.g. 80',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              TextField(
                controller: pulseCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Heart Rate / Pulse (bpm)',
                  hintText: 'e.g. 72',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: notesCtrl,
                decoration: const InputDecoration(
                  labelText: 'Notes (optional)',
                  hintText: 'e.g. Taken after resting 5 minutes',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () {
                  final sys = int.tryParse(sysCtrl.text.trim());
                  final dia = int.tryParse(diaCtrl.text.trim());
                  final pulse = int.tryParse(pulseCtrl.text.trim());
                  if (sys == null || dia == null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Please enter valid systolic and diastolic numbers.')),
                    );
                    return;
                  }

                  widget.service.addCategorizedDiaryEntry(
                    category: 'vitals',
                    systolicBp: sys,
                    diastolicBp: dia,
                    heartRate: pulse,
                    notes: notesCtrl.text.trim().isNotEmpty
                        ? notesCtrl.text.trim()
                        : 'Blood pressure reading: $sys/$dia mmHg${pulse != null ? ' ($pulse bpm)' : ''}',
                  );

                  Navigator.of(ctx).pop();
                  _refresh();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Blood pressure recorded.')),
                  );
                },
                child: const Text('Save Reading'),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showLogGlucoseDialog() {
    final glucoseCtrl = TextEditingController();
    String timing = 'Fasting';
    final notesCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final brand = ctx.gsBrand;
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              decoration: BoxDecoration(
                color: brand.cardSolid,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.water_drop, color: Colors.orange, size: 22),
                      const SizedBox(width: 8),
                      const Text(
                        'Log Blood Sugar',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                      ),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.of(ctx).pop(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: glucoseCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Blood Glucose (mg/dL or mmol/L) *',
                      hintText: 'e.g. 5.6 or 105',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    initialValue: timing,
                    decoration: const InputDecoration(
                      labelText: 'Meal Timing',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'Fasting', child: Text('Fasting (Before breakfast)')),
                      DropdownMenuItem(value: 'Post-Meal', child: Text('2 Hours After Meal')),
                      DropdownMenuItem(value: 'Bedtime', child: Text('Bedtime')),
                      DropdownMenuItem(value: 'Random', child: Text('Random / Anytime')),
                    ],
                    onChanged: (val) {
                      if (val != null) setModalState(() => timing = val);
                    },
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: notesCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Notes (optional)',
                      hintText: 'e.g. Before breakfast',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: () {
                      final val = double.tryParse(glucoseCtrl.text.trim());
                      if (val == null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Please enter a valid glucose number.')),
                        );
                        return;
                      }

                      widget.service.addCategorizedDiaryEntry(
                        category: 'vitals',
                        bloodGlucose: val,
                        notes: notesCtrl.text.trim().isNotEmpty
                            ? '${notesCtrl.text.trim()} ($timing)'
                            : 'Blood sugar: $val ($timing)',
                      );

                      Navigator.of(ctx).pop();
                      _refresh();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Blood sugar recorded.')),
                      );
                    },
                    child: const Text('Save Reading'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showLogWeightDialog() {
    final weightCtrl = TextEditingController();
    final notesCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final brand = ctx.gsBrand;
        return Container(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          decoration: BoxDecoration(
            color: brand.cardSolid,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(Icons.scale_rounded, color: Colors.blue, size: 22),
                  const SizedBox(width: 8),
                  const Text(
                    'Log Body Weight',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(ctx).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextField(
                controller: weightCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Body Weight (kg) *',
                  hintText: 'e.g. 68.5',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: notesCtrl,
                decoration: const InputDecoration(
                  labelText: 'Notes (optional)',
                  hintText: 'e.g. Morning weighing before breakfast',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () {
                  final val = double.tryParse(weightCtrl.text.trim());
                  if (val == null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Please enter a valid weight in kg.')),
                    );
                    return;
                  }

                  widget.service.addCategorizedDiaryEntry(
                    category: 'lifestyle',
                    notes: notesCtrl.text.trim().isNotEmpty
                        ? '${notesCtrl.text.trim()} (Weight: $val kg)'
                        : 'Body weight: $val kg',
                  );

                  Navigator.of(ctx).pop();
                  _refresh();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Weight recorded.')),
                  );
                },
                child: const Text('Save Reading'),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showLogSymptomDialog() {
    final symptomCtrl = TextEditingController();
    String severity = 'Mild';
    final notesCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final brand = ctx.gsBrand;
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              decoration: BoxDecoration(
                color: brand.cardSolid,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.healing, color: Colors.purple, size: 22),
                      const SizedBox(width: 8),
                      const Text(
                        'Log Symptom',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                      ),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.of(ctx).pop(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: symptomCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Symptom Description *',
                      hintText: 'e.g. Headache, Joint pain, Nausea',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    initialValue: severity,
                    decoration: const InputDecoration(
                      labelText: 'Severity Level',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'Mild', child: Text('Mild (Barely noticeable)')),
                      DropdownMenuItem(value: 'Moderate', child: Text('Moderate (Noticeable, manageable)')),
                      DropdownMenuItem(value: 'Severe', child: Text('Severe (Impacting daily activities)')),
                    ],
                    onChanged: (val) {
                      if (val != null) setModalState(() => severity = val);
                    },
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: notesCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Notes (optional)',
                      hintText: 'e.g. Started after lunch',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: () {
                      final name = symptomCtrl.text.trim();
                      if (name.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Please enter a symptom description.')),
                        );
                        return;
                      }

                      widget.service.addCategorizedDiaryEntry(
                        category: 'symptoms',
                        notes: 'Symptom: $name ($severity)${notesCtrl.text.trim().isNotEmpty ? ' - ${notesCtrl.text.trim()}' : ''}',
                      );

                      Navigator.of(ctx).pop();
                      _refresh();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Symptom recorded.')),
                      );
                    },
                    child: const Text('Save Symptom'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brand = context.gsBrand;

    return Scaffold(
      backgroundColor: brand.background,
      appBar: AppBar(
        title: const Text('Health Tracking'),
        backgroundColor: brand.background,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.tune_outlined),
            tooltip: 'Customize trackers',
            onPressed: _showConfigureTrackersDialog,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(GSSpacing.phonePagePadding),
        children: [
          // Header description
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: brand.cardSolid,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: brand.border),
            ),
            child: Row(
              children: [
                Icon(Icons.monitor_heart_outlined, color: brand.accent, size: 28),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Simple Home Measurements',
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Track simple health readings to share with your doctor. Measurements are saved privately on your device.',
                        style: TextStyle(color: brand.muted, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Tracker Buttons Grid
          Text(
            'Record a Reading',
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              if (_trackBp)
                ActionChip(
                  avatar: const Icon(Icons.favorite, color: Colors.red, size: 18),
                  label: const Text('Blood Pressure'),
                  onPressed: _showLogBpDialog,
                ),
              if (_trackGlucose)
                ActionChip(
                  avatar: const Icon(Icons.water_drop, color: Colors.orange, size: 18),
                  label: const Text('Blood Sugar'),
                  onPressed: _showLogGlucoseDialog,
                ),
              if (_trackWeight)
                ActionChip(
                  avatar: const Icon(Icons.scale_rounded, color: Colors.blue, size: 18),
                  label: const Text('Body Weight'),
                  onPressed: _showLogWeightDialog,
                ),
              if (_trackSymptoms)
                ActionChip(
                  avatar: const Icon(Icons.healing, color: Colors.purple, size: 18),
                  label: const Text('Symptoms'),
                  onPressed: _showLogSymptomDialog,
                ),
            ],
          ),
          const SizedBox(height: 24),

          // Recent Logs Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Recent Readings',
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
              ),
              Text(
                '${_entries.length} entries',
                style: TextStyle(color: brand.muted, fontSize: 12, fontWeight: FontWeight.w600),
              ),
            ],
          ),
          const SizedBox(height: 12),

          if (_entries.isEmpty)
            Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  children: [
                    Icon(Icons.timeline_rounded, size: 40, color: brand.muted),
                    const SizedBox(height: 12),
                    const Text(
                      'No measurements recorded yet',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Tap one of the buttons above to log your blood pressure, blood sugar, weight, or symptoms.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: brand.muted, fontSize: 12, height: 1.4),
                    ),
                  ],
                ),
              ),
            )
          else
            ..._entries.map((entry) {
              final date = entry.timestamp.toLocal();
              final dateStr = '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';

              IconData icon = Icons.monitor_heart_outlined;
              Color iconColor = brand.accent;
              String title = entry.notes;

              if (entry.systolicBp != null && entry.diastolicBp != null) {
                icon = Icons.favorite;
                iconColor = Colors.red;
                title = '${entry.systolicBp}/${entry.diastolicBp} mmHg';
              } else if (entry.bloodGlucose != null) {
                icon = Icons.water_drop;
                iconColor = Colors.orange;
                title = '${entry.bloodGlucose} (Blood Glucose)';
              } else if (entry.category == 'symptoms') {
                icon = Icons.healing;
                iconColor = Colors.purple;
              }

              return Card(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: iconColor.withValues(alpha: 0.14),
                    child: Icon(icon, color: iconColor, size: 20),
                  ),
                  title: Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                  ),
                  subtitle: Text(
                    entry.notes.isNotEmpty && entry.notes != title
                        ? '${entry.notes} • $dateStr'
                        : dateStr,
                    style: TextStyle(color: brand.muted, fontSize: 12),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}
