import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../services/onboarding_service.dart';
import '../../training/training_store.dart';
import '../../training/training_cohort.dart';

class TrainingWorkspace extends StatefulWidget {
  const TrainingWorkspace({
    super.key,
    required this.onExit,
    this.store,
    this.onSeedTrainingData,
    this.onClearTrainingData,
    this.getTrainingDataCounts,
    this.embedded = false,
  });

  final VoidCallback onExit;
  final TrainingStore? store;
  final Future<void> Function()? onSeedTrainingData;
  final Future<void> Function()? onClearTrainingData;
  final Map<String, int> Function()? getTrainingDataCounts;
  final bool embedded;

  @override
  State<TrainingWorkspace> createState() => _TrainingWorkspaceState();
}

class _TrainingWorkspaceState extends State<TrainingWorkspace> {
  TrainingStore? _store;
  TrainingDataset? _shown;
  bool _busy = true;
  bool _preview = false;
  String? _error;
  String _message = 'Ready to configure training dataset.';
  Map<String, int> _counts = {};

  @override
  void initState() {
    super.initState();
    _store = widget.store;
    _initialize();
  }

  Future<void> _initialize() async {
    try {
      final session = OnboardingService.instance;
      _store ??= TrainingStore(
        session: session,
        preferences: await SharedPreferences.getInstance(),
        facilityId: session.facility?.id ?? '',
      );
      _shown = _store!.read();
      if (_shown != null) _message = 'Persisted training coverage';
      _refreshCounts();
    } catch (e) {
      _error = '$e';
    }
    if (mounted) setState(() => _busy = false);
  }

  void _refreshCounts() {
    if (widget.getTrainingDataCounts != null) {
      _counts = widget.getTrainingDataCounts!();
    }
  }

  Future<bool> _confirmAction({
    required String title,
    required String message,
    required String confirmText,
  }) async {
    return await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(title),
            content: Text(message),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(confirmText),
              ),
            ],
          ),
        ) ??
        false;
  }

  Future<bool> _confirm(bool reset) async =>
      await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(reset ? 'Reset Training Dataset?' : 'Load Training Dataset?'),
          content: Text(reset
              ? 'Delete only this facility’s isolated training dataset? Actual patients, staff, settings and transactions are preserved.'
              : 'Load fictional records into this facility’s isolated training dataset? These records cannot be submitted to production integrations.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(reset ? 'Confirm Reset' : 'Confirm Load'),
            ),
          ],
        ),
      ) ??
      false;

  Future<void> _seedComprehensiveScenarios() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      if (widget.onSeedTrainingData != null) {
        await widget.onSeedTrainingData!();
        _message = 'Comprehensive training scenarios populated across all modules.';
      } else if (_store != null) {
        _store!.requireAdmin();
        _shown = await _store!.load(
          buildTrainingCohort(_store!.facilityId),
          confirmed: true,
        );
        _message = 'Persisted training coverage';
      }
      _refreshCounts();
    } catch (e) {
      _error = '$e';
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _clearAllTrainingData() async {
    if (_busy) return;
    final confirmed = await _confirmAction(
      title: 'Clear All Training Records?',
      message:
          'Delete all synthetic training patients, visits, and registers? Genuine facility configuration, worker accounts, and settings are preserved so you can start entering live field data immediately.',
      confirmText: 'Clear Training Data',
    );
    if (!confirmed || !mounted) return;

    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      if (widget.onClearTrainingData != null) {
        await widget.onClearTrainingData!();
        _message = 'All training data cleared. Facility is clean for live field entry.';
      } else if (_store != null) {
        _store!.requireAdmin();
        await _store!.reset(confirmed: true);
        _shown = null;
        _message = 'Training dataset reset. Production records preserved.';
      }
      _refreshCounts();
    } catch (e) {
      _error = '$e';
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _act(String action) async {
    if (_busy || _store == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      _store!.requireAdmin();
      if (action == 'load' || action == 'reset') {
        if (!await _confirm(action == 'reset')) return;
        if (!mounted) return;
      }
      switch (action) {
        case 'preview':
          _shown = _store!.preview(buildTrainingCohort(_store!.facilityId));
          _preview = true;
          _message = 'Preview only — no records written.';
        case 'load':
          if (widget.onSeedTrainingData != null) {
            await widget.onSeedTrainingData!();
          }
          _shown = await _store!.load(
            buildTrainingCohort(_store!.facilityId),
            confirmed: true,
          );
          _preview = false;
          _message = 'Persisted training coverage across system modules';
        case 'coverage':
          _shown = _store!.read();
          _preview = false;
          _message = _shown == null
              ? 'No training dataset loaded.'
              : 'Persisted training coverage';
        case 'reset':
          if (widget.onClearTrainingData != null) {
            await widget.onClearTrainingData!();
          }
          await _store!.reset(confirmed: true);
          _shown = null;
          _preview = false;
          _message = 'Training dataset reset. Production records preserved.';
      }
      _refreshCounts();
    } catch (e) {
      _error = '$e';
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    bool authorized = false;
    try {
      _store?.requireAdmin();
      authorized = _store != null;
    } catch (_) {}
    final data = authorized ? _shown : null;

    final children = <Widget>[
        Text(
          'TRAINING · Training & Evaluation',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 8),
        const Text(
          'Fictional records in a separate datastore. Live claims, exchange and production integrations are unavailable.',
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: widget.onExit,
          icon: const Icon(Icons.exit_to_app),
          label: const Text('Exit Training to Facility Application'),
        ),
        if (_busy) const SizedBox(height: 4),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(_error!),
          ),
        if (!authorized && !_busy)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Text(
              'Access restricted to an authenticated facility administrator.',
            ),
          ),
        if (authorized) ...[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final entry in const {
                'preview': 'Preview Training Dataset',
                'load': 'Load Training Dataset',
                'coverage': 'View Training Coverage',
                'reset': 'Reset Training Dataset'
              }.entries)
                OutlinedButton(
                  onPressed: _busy ? null : () => _act(entry.key),
                  child: Text(entry.value),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Text(_message),
          const SizedBox(height: 16),

          // Primary Card 1: 1-Click Seed Comprehensive Scenarios
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: Theme.of(context).dividerColor),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.teal.shade50,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(Icons.science,
                            color: Colors.teal.shade700, size: 24),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              '1. Seed Training Scenarios (All Modules)',
                              style: TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.w700),
                            ),
                            Text(
                              'Populates realistic clients with initial bookings and return visits across OPD, ANC, PNC, Child Health/EPI, FP, and screening.',
                              style: TextStyle(
                                  fontSize: 12, color: Colors.grey.shade600),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _busy ? null : _seedComprehensiveScenarios,
                      icon: const Icon(Icons.playlist_add_check),
                      label: const Text('Seed Training Scenarios (All Modules)'),
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Primary Card 2: 1-Click Wipe For Clean Field Entry
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: Colors.red.shade200),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.red.shade50,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(Icons.cleaning_services,
                            color: Colors.red.shade700, size: 24),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              '2. Clear Training Records (Start Clean Field Entry)',
                              style: TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.w700),
                            ),
                            Text(
                              'Wipes synthetic training data with 1-click when ready to begin live patient intake. Facility profile and staff logins remain intact.',
                              style: TextStyle(
                                  fontSize: 12, color: Colors.grey.shade600),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _busy ? null : _clearAllTrainingData,
                      icon: const Icon(Icons.delete_sweep,
                          color: Color(0xFFDC2626)),
                      label: const Text(
                        'Clear Training Records (Ready for Field Entry)',
                        style: TextStyle(
                            color: Color(0xFFDC2626),
                            fontWeight: FontWeight.w700),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Color(0xFFDC2626)),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          if (_counts.isNotEmpty) ...[
            const SizedBox(height: 16),
            Wrap(
              spacing: 12,
              runSpacing: 6,
              children: _counts.entries.map((e) {
                return Chip(
                  label: Text('${e.key}: ${e.value}',
                      style: const TextStyle(fontSize: 11)),
                  padding: EdgeInsets.zero,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                );
              }).toList(),
            ),
          ],

          if (data != null) ...[
            const SizedBox(height: 16),
            Text('Dataset version: ${data.version}'),
            Text(
              '${_preview ? "Proposed" : "Persisted"} patients: ${data.patients.length}',
            ),
            const SizedBox(height: 8),
            for (final entry in data.coverage.entries)
              Text('${entry.key}: ${entry.value}'),
            const SizedBox(height: 12),
            if (data.unsupported.isNotEmpty)
              Text(
                'Incomplete / unsupported scenarios',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            for (final entry in data.unsupported.entries)
              Text('${entry.key}: ${entry.value}'),
            const SizedBox(height: 12),
            Text(
              'Fictional patient profiles',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            for (final patient in data.patients)
              ExpansionTile(
                title: Text(patient.displayName),
                subtitle: Text(
                  'TRAINING · ${patient.sexCode} · ${patient.dateOfBirth?.toIso8601String().split("T").first ?? "DOB not recorded"}',
                ),
                children: [
                  for (final encounter in data.encounters
                      .where((e) => e.patientId == patient.id))
                    ListTile(
                      title: Text(encounter.presentingConcern),
                      subtitle: Text(
                        '${encounter.occurredAt.toIso8601String()} · ${encounter.observationNote}',
                      ),
                    )
                ],
              ),
          ],
        ],
      ];

    if (widget.embedded) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: children,
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(20),
      children: children,
    );
  }
}
