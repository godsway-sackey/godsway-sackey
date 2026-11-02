import 'package:flutter/material.dart';
import 'package:health_centre_app/gs_healthos_ui.dart';

import '../../../core/data/health_centre_local_store.dart';
import '../../../shared/widgets/responsive_scaffold.dart';
import '../../../shared/widgets/patient_search_field.dart';
import '../../patients/domain/patient.dart';
import '../domain/appointment.dart';

/// Full-page appointments workspace. No booking dialogs or implicit patients.
class AppointmentsScreen extends StatefulWidget {
  final ValueChanged<HealthCentreWorkspace> onNavigate;
  const AppointmentsScreen({super.key, required this.onNavigate});

  @override
  State<AppointmentsScreen> createState() => _AppointmentsScreenState();
}

class _AppointmentsScreenState extends State<AppointmentsScreen> {
  static const List<String> _services = [
    'Follow-up',
    'ANC',
    'CWC / EPI',
    'Family Planning',
    'TB',
    'HIV',
  ];

  final TextEditingController _notes = TextEditingController();
  late Future<List<ClinicalAppointment>> _appointmentsFuture;
  List<Patient> _patients = const [];
  Patient? _selectedPatient;
  String _service = 'Follow-up';
  DateTime _date = DateTime.now().add(const Duration(days: 7));
  bool _booking = false;
  bool _loadingPatients = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _appointmentsFuture = HealthCentreLocalStore.instance.appointments.getAppointments();
  }

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  void _reloadAppointments() {
    if (!mounted) return;
    setState(() {
      _appointmentsFuture = HealthCentreLocalStore.instance.appointments.getAppointments();
    });
  }

  Future<void> _startBooking() async {
    if (_loadingPatients || _saving) return;
    setState(() => _loadingPatients = true);
    try {
      final patients = await HealthCentreLocalStore.instance.patients.getPatients();
      if (!mounted) return;
      setState(() {
        _patients = patients;
        _selectedPatient = null; // Never default to the first patient.
        _service = _services.first;
        _date = DateTime.now().add(const Duration(days: 7));
        _notes.clear();
        _booking = true;
        _loadingPatients = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingPatients = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to load patient list. Try again.')),
      );
    }
  }

  void _cancelBooking() {
    if (_saving) return;
    setState(() {
      _booking = false;
      _selectedPatient = null;
      _notes.clear();
    });
  }

  Future<void> _chooseDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final initial = _date.isBefore(today) ? today : _date;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: today,
      lastDate: today.add(const Duration(days: 365)),
    );
    if (picked != null && mounted) setState(() => _date = picked);
  }

  Future<void> _saveBooking() async {
    if (_saving) return;
    final patient = _selectedPatient;
    if (patient == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select a registered patient before booking.')),
      );
      return;
    }
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    if (_date.isBefore(today)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select today or a future date.')),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      await HealthCentreLocalStore.instance.appointments.saveAppointment(
        ClinicalAppointment(
          id: 'appt-${DateTime.now().microsecondsSinceEpoch}',
          patientId: patient.id,
          patientName: patient.fullName,
          scheduledAt: _date,
          service: _service,
          notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
        ),
      );
      if (!mounted) return;
      setState(() {
        _booking = false;
        _saving = false;
        _selectedPatient = null;
        _notes.clear();
        _appointmentsFuture = HealthCentreLocalStore.instance.appointments.getAppointments();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Appointment saved.')),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to save appointment. Retry.')),
      );
    }
  }

  Widget _bookingForm(BuildContext context) => HealthOSFormBody(
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: _saving ? null : _cancelBooking,
              icon: const Icon(Icons.arrow_back),
              label: const Text('Back to Appointments'),
            ),
          ),
          const SizedBox(height: 12),
          Text('Book appointment', style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 16),
          if (_patients.isEmpty) ...[
            const Text('No registered patients are available. Register a patient first.'),
            const SizedBox(height: 16),
          ] else ...[
            PatientSearchField(
              patients: _patients,
              selectedPatient: _selectedPatient,
              onSelected: (patient) => setState(() => _selectedPatient = patient),
              label: 'Patient *',
            ),
            const SizedBox(height: 16),
          ],
          DropdownButtonFormField<String>(
            initialValue: _service,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Service *'),
            items: _services.map((value) => DropdownMenuItem(
              value: value,
              child: Text(value),
            )).toList(),
            onChanged: _saving ? null : (value) {
              if (value != null) setState(() => _service = value);
            },
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: _saving ? null : _chooseDate,
            icon: const Icon(Icons.calendar_today),
            label: Text('Appointment date: ${_date.day.toString().padLeft(2, '0')}-${_date.month.toString().padLeft(2, '0')}-${_date.year}'),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _notes,
            enabled: !_saving,
            maxLines: 3,
            decoration: const InputDecoration(labelText: 'Notes (optional)'),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: _saving || _selectedPatient == null ? null : _saveBooking,
            icon: const Icon(Icons.save_outlined),
            label: Text(_saving ? 'Saving…' : 'Save appointment'),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: _saving ? null : _cancelBooking,
            child: const Text('Cancel'),
          ),
        ],
      );

  Widget _appointmentsList(BuildContext context) => FutureBuilder<List<ClinicalAppointment>>(
        future: _appointmentsFuture,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Unable to load appointments.'),
                TextButton(onPressed: _reloadAppointments, child: const Text('Retry')),
              ],
            ));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final appointments = snapshot.data!;
          final scheduled = appointments.where((a) => a.status == 'SCHEDULED').length;
          final attended = appointments.where((a) => a.status == 'ATTENDED').length;
          final missed = appointments.where((a) => a.status == 'MISSED').length;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton.icon(
                  onPressed: _loadingPatients ? null : _startBooking,
                  icon: const Icon(Icons.add),
                  label: Text(_loadingPatients ? 'Loading patients…' : 'Book appointment'),
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  Chip(label: Text('Scheduled: $scheduled')),
                  Chip(label: Text('Attended: $attended')),
                  Chip(label: Text('Missed: $missed')),
                ],
              ),
              const SizedBox(height: 12),
              if (appointments.isEmpty)
                const Card(child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('No appointments booked yet.'),
                )),
              ...appointments.map((a) => Card(
                child: ListTile(
                  title: Text(a.patientName),
                  subtitle: Text(
                    '${a.service} • ${a.scheduledAt.day}/${a.scheduledAt.month}/${a.scheduledAt.year}${a.notes == null ? '' : '\n${a.notes}'}',
                  ),
                  isThreeLine: a.notes != null,
                  trailing: a.status == 'SCHEDULED'
                      ? PopupMenuButton<String>(
                          onSelected: (status) async {
                            await HealthCentreLocalStore.instance.appointments.saveAppointment(
                              a.copyWith(status: status),
                            );
                            _reloadAppointments();
                          },
                          itemBuilder: (_) => const [
                            PopupMenuItem(value: 'ATTENDED', child: Text('Mark attended')),
                            PopupMenuItem(value: 'MISSED', child: Text('Mark missed')),
                            PopupMenuItem(value: 'CANCELLED', child: Text('Cancel')),
                          ],
                        )
                      : Text(a.status, style: const TextStyle(fontWeight: FontWeight.bold)),
                ),
              )),
            ],
          );
        },
      );

  @override
  Widget build(BuildContext context) => ResponsiveScaffold(
        title: _booking ? 'Book appointment' : 'Appointments',
        activeWorkspace: HealthCentreWorkspace.appointments,
        onWorkspaceSelected: _booking
            ? (destination) {
                if (!_saving) _cancelBooking();
                if (!_saving) widget.onNavigate(destination);
              }
            : widget.onNavigate,
        body: _booking ? _bookingForm(context) : _appointmentsList(context),
      );
}
