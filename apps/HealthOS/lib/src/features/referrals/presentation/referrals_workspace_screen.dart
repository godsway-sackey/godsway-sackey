import 'package:flutter/material.dart';

import '../../../core/data/health_centre_local_store.dart';
import '../../../shared/widgets/responsive_scaffold.dart';
import '../../../shared/widgets/patient_search_field.dart';
import '../domain/referral.dart';

class ReferralsWorkspaceScreen extends StatefulWidget {
  final ValueChanged<HealthCentreWorkspace> onNavigate;
  const ReferralsWorkspaceScreen({super.key, required this.onNavigate});
  @override
  State<ReferralsWorkspaceScreen> createState() =>
      _ReferralsWorkspaceScreenState();
}

class _ReferralsWorkspaceScreenState extends State<ReferralsWorkspaceScreen> {
  bool _showForm = false;
  String? _patientId;
  String _urgency = 'Routine';
  final _destination = TextEditingController();
  final _reason = TextEditingController();
  final _summary = TextEditingController();

  @override
  void dispose() {
    _destination.dispose();
    _reason.dispose();
    _summary.dispose();
    super.dispose();
  }

  Future<void> _saveReferral() async {
    if (_patientId == null ||
        _destination.text.trim().isEmpty ||
        _reason.text.trim().isEmpty) {
      return;
    }
    final worker = await HealthCentreLocalStore.instance.workers.getActiveWorker();
    await HealthCentreLocalStore.instance.referrals.saveReferral(
      ClinicalReferral(
        id: 'ref-${DateTime.now().microsecondsSinceEpoch}',
        encounterId: 'manual',
        patientId: _patientId!,
        destination: _destination.text.trim(),
        reason: _reason.text.trim(),
        clinicalSummary: _summary.text.trim(),
        urgency: _urgency,
        referringWorkerId: worker?.id ?? 'system',
        createdAt: DateTime.now(),
      ),
    );
    if (mounted) {
      setState(() {
        _showForm = false;
        _patientId = null;
        _destination.clear();
        _reason.clear();
        _summary.clear();
      });
    }
  }

  Future<void> _acknowledge(ClinicalReferral referral) async {
    await HealthCentreLocalStore.instance.referrals.saveReferral(
      referral.copyWith(
        status: 'ACKNOWLEDGED',
        acknowledgedAt: DateTime.now(),
        acknowledgement: 'Acknowledged by connected receiving facility',
      ),
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<ClinicalReferral>>(
    future: HealthCentreLocalStore.instance.referrals.getReferrals(),
    builder: (context, snapshot) => ResponsiveScaffold(
      title: 'Clinical Referrals',
      activeWorkspace: HealthCentreWorkspace.referrals,
      onWorkspaceSelected: widget.onNavigate,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => setState(() => _showForm = true),
        icon: const Icon(Icons.add),
        label: const Text('New referral'),
      ),
      body: !snapshot.hasData
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  'Incoming referrals',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  'CHPS → Health Centre referral coordination',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Colors.grey,
                      ),
                ),
                const SizedBox(height: 16),
                if (_showForm)
                  FutureBuilder(
                    future: HealthCentreLocalStore.instance.patients.getPatients(),
                    builder: (context, patients) => Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Create clinical referral',
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            const SizedBox(height: 12),
                            PatientSearchField(
                              patients: patients.data ?? [],
                              selectedPatient: (patients.data ?? [])
                                  .where((p) => p.id == _patientId)
                                  .firstOrNull,
                              onSelected: (p) =>
                                  setState(() => _patientId = p.id),
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: _destination,
                              decoration: const InputDecoration(
                                labelText: 'Receiving facility *',
                              ),
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: _reason,
                              decoration: const InputDecoration(
                                labelText: 'Reason for referral *',
                              ),
                            ),
                            const SizedBox(height: 12),
                            DropdownButtonFormField<String>(
                              initialValue: _urgency,
                              decoration: const InputDecoration(
                                labelText: 'Urgency',
                              ),
                              items: const ['Routine', 'Urgent', 'Emergency']
                                  .map(
                                    (v) => DropdownMenuItem(
                                      value: v,
                                      child: Text(v),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (value) =>
                                  setState(() => _urgency = value ?? _urgency),
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: _summary,
                              minLines: 3,
                              maxLines: 5,
                              decoration: const InputDecoration(
                                labelText: 'Clinical summary',
                              ),
                            ),
                            const SizedBox(height: 16),
                            FilledButton(
                              onPressed: _saveReferral,
                              child: const Text('Create referral'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                const Text(
                  'OPD referrals retain the clinical summary, urgency, consent state, and audit trail.',
                ),
                const SizedBox(height: 12),
                ...snapshot.data!.map(
                  (r) => Card(
                    child: ListTile(
                      title: Text(r.destination),
                      subtitle: Text(
                        '${r.urgency} • ${r.reason} | ${r.status}',
                      ),
                      trailing: r.status == 'OPEN'
                          ? FilledButton(
                              onPressed: () => _acknowledge(r),
                              child: const Text('Acknowledge'),
                            )
                          : const Icon(Icons.check_circle, color: Colors.green),
                    ),
                  ),
                ),
              ],
            ),
    ),
  );
}
