import 'package:flutter/material.dart';
import 'package:health_centre_app/gs_healthos_core.dart';
import '../../utils/demo_ids.dart';
import '../widgets/page_title.dart';
import '../widgets/section_card.dart';

class PatientsScreen extends StatefulWidget {
  const PatientsScreen(
      {super.key, required this.repository, required this.facility});
  final HealthRepository repository;
  final FacilityProfile facility;
  @override
  State<PatientsScreen> createState() => _PatientsScreenState();
}

class _PatientsScreenState extends State<PatientsScreen> {
  List<PatientRecord> _patients = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    final items = await widget.repository.getPatients(widget.facility.id);
    if (mounted)
      setState(() {
        _patients = items;
        _loading = false;
      });
  }

  Future<void> _register() async {
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => PatientRegisterScreen(
          repository: widget.repository, facility: widget.facility),
    ));
    await _reload();
  }

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const PageTitle('Patients',
              subtitle: 'Facility chart registry — synthetic evaluation only.'),
          const SizedBox(height: 14),
          FilledButton.icon(
              onPressed: _register,
              icon: const Icon(Icons.person_add),
              label: const Text('Register patient')),
          const SizedBox(height: 14),
          if (_loading) const Center(child: CircularProgressIndicator()),
          if (!_loading && _patients.isEmpty)
            const Text('No patient records yet.'),
          ..._patients.map((p) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: SectionCard(
                    onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                            builder: (_) => PatientDetailScreen(
                                patient: p, repository: widget.repository))),
                    child: Row(children: [
                      const Icon(Icons.person_outline, size: 27),
                      const SizedBox(width: 12),
                      Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                            Text(p.displayName,
                                style: Theme.of(context).textTheme.titleMedium),
                            const SizedBox(height: 3),
                            Text('Local chart: ${p.id}',
                                maxLines: 2,
                                style: Theme.of(context).textTheme.bodyMedium),
                          ])),
                      const Icon(Icons.chevron_right),
                    ])),
              )),
        ],
      );
}

class PatientRegisterScreen extends StatefulWidget {
  const PatientRegisterScreen(
      {super.key, required this.repository, required this.facility});
  final HealthRepository repository;
  final FacilityProfile facility;
  @override
  State<PatientRegisterScreen> createState() => _PatientRegisterScreenState();
}

class _PatientRegisterScreenState extends State<PatientRegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _given = TextEditingController();
  final _family = TextEditingController();
  String _sex = 'female';
  DateTime? _birth;
  bool _saving = false;

  @override
  void dispose() {
    _given.dispose();
    _family.dispose();
    super.dispose();
  }

  Future<void> _selectBirth() async {
    final now = DateTime.now();
    final date = await showDatePicker(
        context: context,
        firstDate: DateTime(1900),
        lastDate: now,
        initialDate: _birth ?? DateTime(now.year - 30));
    if (date != null && mounted) setState(() => _birth = date);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _saving) return;
    setState(() => _saving = true);
    try {
      final patient = PatientRecord(
        id: DemoIds.next('patient'),
        facilityId: widget.facility.id,
        givenName: _given.text.trim(),
        familyName: _family.text.trim(),
        dateOfBirth: _birth,
        sexCode: _sex,
        createdAt: DateTime.now().toUtc(),
      );
      await widget.repository.addPatient(patient);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Register patient')),
        body: Form(
            key: _formKey,
            child: ListView(padding: const EdgeInsets.all(16), children: [
              TextFormField(
                  controller: _given,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(labelText: 'Given name'),
                  validator: (s) =>
                      (s == null || s.trim().isEmpty) ? 'Required' : null),
              const SizedBox(height: 14),
              TextFormField(
                  controller: _family,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(labelText: 'Family name'),
                  validator: (s) =>
                      (s == null || s.trim().isEmpty) ? 'Required' : null),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                  onPressed: _selectBirth,
                  icon: const Icon(Icons.event),
                  label: Text(_birth == null
                      ? 'Select date of birth (optional)'
                      : 'Date of birth: ${_birth!.day}/${_birth!.month}/${_birth!.year}')),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                initialValue: _sex,
                decoration: const InputDecoration(labelText: 'Sex (coded)'),
                items: const [
                  DropdownMenuItem(value: 'female', child: Text('Female')),
                  DropdownMenuItem(value: 'male', child: Text('Male')),
                ],
                onChanged: (v) => setState(() => _sex = v ?? 'female'),
              ),
              const SizedBox(height: 20),
              FilledButton(
                  onPressed: _saving ? null : _save,
                  child: Text(_saving ? 'Saving…' : 'Save evaluation patient')),
            ])),
      );
}

class PatientDetailScreen extends StatefulWidget {
  const PatientDetailScreen(
      {super.key, required this.patient, required this.repository});
  final PatientRecord patient;
  final HealthRepository repository;
  @override
  State<PatientDetailScreen> createState() => _PatientDetailScreenState();
}

class _PatientDetailScreenState extends State<PatientDetailScreen> {
  List<EncounterRecord> _encounters = [];
  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    final items = await widget.repository
        .getEncounters(widget.patient.facilityId, widget.patient.id);
    if (mounted) setState(() => _encounters = items);
  }

  Future<void> _newEncounter() async {
    await Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => EvaluationEncounterScreen(
            patient: widget.patient, repository: widget.repository)));
    await _reload();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Patient dossier')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          PageTitle(widget.patient.displayName,
              subtitle: 'Local facility chart'),
          const SizedBox(height: 14),
          SectionCard(
            child: Text(
              "Sex: ${widget.patient.sexCode}\n"
              "DOB: ${widget.patient.dateOfBirth?.toIso8601String().split('T').first ?? 'Not recorded'}\n"
              "Local ID: ${widget.patient.id}",
            ),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
              onPressed: _newEncounter,
              icon: const Icon(Icons.note_add_outlined),
              label: const Text('Record evaluation OPD note')),
          const SizedBox(height: 18),
          Text('Encounter notes',
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 10),
          if (_encounters.isEmpty) const Text('No notes yet.'),
          ..._encounters.map((e) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: SectionCard(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      Text(e.presentingConcern,
                          style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 4),
                      Text(e.observationNote),
                    ])),
              )),
        ]),
      );
}

class EvaluationEncounterScreen extends StatefulWidget {
  const EvaluationEncounterScreen(
      {super.key, required this.patient, required this.repository});
  final PatientRecord patient;
  final HealthRepository repository;
  @override
  State<EvaluationEncounterScreen> createState() =>
      _EvaluationEncounterScreenState();
}

class _EvaluationEncounterScreenState extends State<EvaluationEncounterScreen> {
  final _concern = TextEditingController();
  final _observations = TextEditingController();
  final _vitals = TextEditingController();
  final _diagnosis = TextEditingController();
  final _investigations = TextEditingController();
  final _prescribed = TextEditingController();
  final _dispensed = TextEditingController();
  final _plan = TextEditingController();
  bool _saving = false;
  @override
  void dispose() {
    _concern.dispose();
    _observations.dispose();
    _vitals.dispose(); _diagnosis.dispose(); _investigations.dispose();
    _prescribed.dispose(); _dispensed.dispose(); _plan.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_concern.text.trim().isEmpty || _saving) return;
    setState(() => _saving = true);
    try {
      await widget.repository.addEncounter(EncounterRecord(
        id: DemoIds.next('encounter'),
        facilityId: widget.patient.facilityId,
        patientId: widget.patient.id,
        occurredAt: DateTime.now().toUtc(),
        recordedBy: 'evaluation-worker',
        presentingConcern: _concern.text.trim(),
        observationNote: _observations.text.trim(),
        status: EncounterStatus.completed,
        clinicalData: {
          'vitals': _vitals.text.trim(),
          'diagnosis_codes': _diagnosis.text.trim(),
          'investigation_requests': _investigations.text.trim(),
          'prescriptions': _prescribed.text.trim(),
          'dispensing_events': _dispensed.text.trim(),
          'care_plan_and_disposition': _plan.text.trim(),
          'source': 'synthetic_health_centre_opd_v1',
        },
      ));
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Evaluation OPD note')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          Text(widget.patient.displayName,
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          TextField(
              controller: _concern,
              maxLines: 2,
              decoration: const InputDecoration(
                  labelText: 'Presenting concern')),
          const SizedBox(height: 14),
          TextField(
              controller: _observations,
              maxLines: 4,
              decoration:
                  const InputDecoration(labelText: 'Observations')),
          const SizedBox(height: 14),
          TextField(controller: _vitals, maxLines: 2,
              decoration: const InputDecoration(labelText: 'Vitals (recorded values)')),
          const SizedBox(height: 14),
          TextField(controller: _diagnosis, maxLines: 2,
              decoration: const InputDecoration(labelText: 'Coded diagnosis / assessment')),
          const SizedBox(height: 14),
          TextField(controller: _investigations, maxLines: 2,
              decoration: const InputDecoration(labelText: 'Requested or performed investigations')),
          const SizedBox(height: 14),
          TextField(controller: _prescribed, maxLines: 2,
              decoration: const InputDecoration(labelText: 'Prescription intent')),
          const SizedBox(height: 14),
          TextField(controller: _dispensed, maxLines: 2,
              decoration: const InputDecoration(labelText: 'Actual dispensing event(s)')),
          const SizedBox(height: 14),
          TextField(controller: _plan, maxLines: 3,
              decoration: const InputDecoration(labelText: 'Treatment, follow-up, disposition or referral')),
          const SizedBox(height: 22),
          FilledButton(
              onPressed: _saving ? null : _save,
              child: Text(_saving ? 'Saving…' : 'Complete and save OPD encounter')),
        ]),
      );
}
