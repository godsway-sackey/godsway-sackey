import 'package:flutter/material.dart';

import '../../core/data/health_centre_local_store.dart';
import '../../shared/widgets/responsive_scaffold.dart';
import '../../theme/gs_spacing.dart';
import '../opd/domain/encounter.dart';
import '../patients/domain/patient.dart';

/// Fully operational Community Health & CHPS Home Visits screen.
/// Enables Community Health Officers (CHOs) and field staff to record household
/// follow-up visits, immunisation defaulter tracing, PNC checks and referrals.
class HomeVisitsHomeScreen extends StatefulWidget {
  final ValueChanged<HealthCentreWorkspace> onNavigate;

  const HomeVisitsHomeScreen({super.key, required this.onNavigate});

  @override
  State<HomeVisitsHomeScreen> createState() => _HomeVisitsHomeScreenState();
}

class _HomeVisitsHomeScreenState extends State<HomeVisitsHomeScreen> {
  final HealthCentreLocalStore _store = HealthCentreLocalStore.instance;

  bool _loading = true;
  List<Patient> _patients = [];
  List<Encounter> _communityEncounters = [];

  int _selectedTab =
      0; // 0 = Visits Log, 1 = Households & Clients, 2 = Record Visit

  // Form State for Recording Home Visit
  Patient? _formPatient;
  String _visitPurpose = 'Postnatal Check (PNC Follow-up)';
  final _addressCtrl = TextEditingController();
  final _tempCtrl = TextEditingController();
  final _weightCtrl = TextEditingController();
  final _findingsCtrl = TextEditingController();
  final _actionsCtrl = TextEditingController();
  DateTime _visitDate = DateTime.now();
  DateTime? _nextFollowUpDate;
  String _outcome = 'COMPLETED';
  bool _saving = false;
  String _searchQuery = '';

  static const List<String> _visitPurposes = [
    'Postnatal Check (PNC Follow-up)',
    'Immunisation Defaulter Tracing (EPI)',
    'Antenatal Home Visit (ANC)',
    'Child Growth Monitoring & Nutrition',
    'TB DOTS Contact Tracing & Adherence',
    'Chronic Non-Communicable Disease Follow-up',
    'Community Health Education & WASH',
  ];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _addressCtrl.dispose();
    _tempCtrl.dispose();
    _weightCtrl.dispose();
    _findingsCtrl.dispose();
    _actionsCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    final pts = await _store.patients.getPatients();
    final allEncs = await _store.encounters.getEncounters();

    // Filter community/home-visit encounters
    final commEncs = allEncs
        .where((e) =>
            e.chiefComplaint.toLowerCase().contains('home visit') ||
            e.chiefComplaint.toLowerCase().contains('community') ||
            e.chiefComplaint.toLowerCase().contains('defaulter') ||
            e.assessment.toLowerCase().contains('community'))
        .toList();

    if (!mounted) return;
    setState(() {
      _patients = pts;
      _communityEncounters = commEncs;
      _loading = false;
    });
  }

  void _startNewVisitForPatient(Patient p) {
    setState(() {
      _formPatient = p;
      _addressCtrl.text = p.community ?? '';
      _selectedTab = 2;
    });
  }

  Future<void> _saveHomeVisit() async {
    final patient = _formPatient;
    if (patient == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Please select a household client first.')),
      );
      return;
    }

    if (_findingsCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content:
                Text('Please record the visit findings and observations.')),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final double? temp = double.tryParse(_tempCtrl.text.trim());
      final double? weight = double.tryParse(_weightCtrl.text.trim());
      final worker = await _store.workers.getActiveWorker();

      final encounter = Encounter(
        id: 'enc-comm-${DateTime.now().millisecondsSinceEpoch}',
        patientId: patient.id,
        startedAt: _visitDate,
        completedAt: _visitDate.add(const Duration(minutes: 30)),
        workerId: worker?.id ?? 'w-cho-1',
        chiefComplaint: 'Home Visit: $_visitPurpose',
        observations: Observations(
          temperatureC: temp,
          weightKg: weight,
        ),
        assessment: 'CHPS Community Follow-up: ${_findingsCtrl.text.trim()}',
        diagnosis: _visitPurpose,
        clinicalNotes:
            'Address: ${_addressCtrl.text.trim()}. Actions: ${_actionsCtrl.text.trim()}',
        treatment: _actionsCtrl.text.trim().isEmpty
            ? 'Counselling and health guidance provided'
            : _actionsCtrl.text.trim(),
        outcome: _outcome,
        followUpDate: _nextFollowUpDate?.toIso8601String().split('T').first,
      );

      await _store.encounters.saveEncounter(encounter);
      await _store.recordClientInteraction(patient.id, module: 'community');

      // Clear form
      _findingsCtrl.clear();
      _actionsCtrl.clear();
      _tempCtrl.clear();
      _weightCtrl.clear();
      _formPatient = null;
      _nextFollowUpDate = null;

      await _loadData();

      if (!mounted) return;
      setState(() => _selectedTab = 0);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Home visit encounter recorded successfully!'),
          backgroundColor: Color(0xFF16A34A),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to save encounter: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ResponsiveScaffold(
      title: 'Community Health — Home Visits',
      activeWorkspace: HealthCentreWorkspace.homeVisits,
      onWorkspaceSelected: widget.onNavigate,
      showBack: true,
      onBack: () => widget.onNavigate(HealthCentreWorkspace.services),
      actions: [
        IconButton(
          tooltip: 'Refresh',
          icon: const Icon(Icons.refresh),
          onPressed: _loadData,
        ),
      ],
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(GSSpacing.phonePagePadding),
              children: [
                // Top Metrics Header
                _buildMetricsBanner(context),
                const SizedBox(height: 16),

                // Tab Switcher
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFE5E7EB)),
                  ),
                  child: Row(
                    children: [
                      _tabButton(
                          0,
                          'Visits Log (${_communityEncounters.length})',
                          Icons.assignment_outlined),
                      _tabButton(1, 'Households (${_patients.length})',
                          Icons.people_outline),
                      _tabButton(2, 'Record Visit', Icons.add_circle_outline),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Active View Content
                switch (_selectedTab) {
                  0 => _buildVisitsLogTab(theme),
                  1 => _buildHouseholdsTab(theme),
                  _ => _buildRecordVisitTab(theme),
                },
              ],
            ),
    );
  }

  Widget _tabButton(int index, String label, IconData icon) {
    final selected = _selectedTab == index;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _selectedTab = index),
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: selected
                ? const Color(0xFF16A34A).withValues(alpha: 0.1)
                : Colors.transparent,
            border: Border(
              bottom: BorderSide(
                color: selected ? const Color(0xFF16A34A) : Colors.transparent,
                width: 2.5,
              ),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon,
                  size: 18,
                  color: selected
                      ? const Color(0xFF16A34A)
                      : const Color(0xFF4B5563)),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected
                        ? const Color(0xFF16A34A)
                        : const Color(0xFF4B5563),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMetricsBanner(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isNarrow = constraints.maxWidth < 640;
        final width = isNarrow
            ? (constraints.maxWidth - 12) / 2
            : (constraints.maxWidth - 36) / 4;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _metricCard(
              title: 'Registered Clients',
              value: '${_patients.length}',
              subtitle: 'Household database',
              icon: Icons.family_restroom,
              color: const Color(0xFF2563EB),
              width: width,
            ),
            _metricCard(
              title: 'Home Visits Logged',
              value: '${_communityEncounters.length}',
              subtitle: 'Outreach encounters',
              icon: Icons.home_work_outlined,
              color: const Color(0xFF16A34A),
              width: width,
            ),
            _metricCard(
              title: 'Defaulters Traced',
              value:
                  '${_communityEncounters.where((e) => e.chiefComplaint.toLowerCase().contains("defaulter")).length}',
              subtitle: 'Immunisation & ANC',
              icon: Icons.child_care_outlined,
              color: const Color(0xFFD97706),
              width: width,
            ),
            _metricCard(
              title: 'Facility Referrals',
              value:
                  '${_communityEncounters.where((e) => e.outcome == "REFERRED").length}',
              subtitle: 'Escalated to HC/Hospital',
              icon: Icons.local_hospital_outlined,
              color: const Color(0xFF7C3AED),
              width: width,
            ),
          ],
        );
      },
    );
  }

  Widget _metricCard({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color color,
    required double width,
  }) {
    return Container(
      width: width,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5E7EB)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  title,
                  style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF4B5563)),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 18, color: color),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: Color(0xFF111827)),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: const TextStyle(fontSize: 11, color: Color(0xFF6B7280)),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildVisitsLogTab(ThemeData theme) {
    if (_communityEncounters.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE5E7EB)),
        ),
        child: Column(
          children: [
            const Icon(Icons.home_outlined, size: 48, color: Color(0xFF9CA3AF)),
            const SizedBox(height: 12),
            const Text(
              'No community home visits recorded yet',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            const Text(
              'Click "Record Visit" to capture an outreach or household encounter.',
              style: TextStyle(color: Color(0xFF6B7280), fontSize: 13),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () => setState(() => _selectedTab = 2),
              icon: const Icon(Icons.add),
              label: const Text('Record First Home Visit'),
              style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF16A34A)),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: _communityEncounters.map((enc) {
        final pt = _patients.where((p) => p.id == enc.patientId).firstOrNull;
        final dateStr = enc.startedAt.toIso8601String().split('T').first;
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE5E7EB)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      pt?.fullName ?? 'Client #${enc.patientId}',
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFFECFDF5),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: const Color(0xFFA7F3D0)),
                    ),
                    child: Text(
                      dateStr,
                      style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF065F46)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                enc.chiefComplaint,
                style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF16A34A)),
              ),
              const SizedBox(height: 6),
              Text(
                enc.assessment,
                style: const TextStyle(fontSize: 13, color: Color(0xFF374151)),
              ),
              if (enc.clinicalNotes != null &&
                  enc.clinicalNotes!.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  enc.clinicalNotes!,
                  style:
                      const TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
                ),
              ],
              const SizedBox(height: 8),
              Row(
                children: [
                  if (enc.observations.temperatureC != null)
                    Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: Text('Temp: ${enc.observations.temperatureC}°C',
                          style: const TextStyle(
                              fontSize: 12, color: Color(0xFF4B5563))),
                    ),
                  if (enc.observations.weightKg != null)
                    Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: Text('Weight: ${enc.observations.weightKg} kg',
                          style: const TextStyle(
                              fontSize: 12, color: Color(0xFF4B5563))),
                    ),
                  if (enc.followUpDate != null)
                    Text('Next Follow-up: ${enc.followUpDate}',
                        style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF2563EB))),
                ],
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildHouseholdsTab(ThemeData theme) {
    final filtered = _patients.where((p) {
      if (_searchQuery.trim().isEmpty) return true;
      final q = _searchQuery.toLowerCase();
      return p.fullName.toLowerCase().contains(q) ||
          p.folderNumber.toLowerCase().contains(q) ||
          (p.community ?? '').toLowerCase().contains(q);
    }).toList();

    return Column(
      children: [
        TextField(
          onChanged: (v) => setState(() => _searchQuery = v),
          decoration: InputDecoration(
            hintText: 'Search household client by name, folder #, community...',
            prefixIcon: const Icon(Icons.search),
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: Color(0xFFE5E7EB))),
          ),
        ),
        const SizedBox(height: 12),
        ...filtered.map((p) {
          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE5E7EB)),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: const Color(0xFFDCFCE7),
                  child: Text(
                    p.fullName.isNotEmpty ? p.fullName[0].toUpperCase() : 'H',
                    style: const TextStyle(
                        color: Color(0xFF16A34A), fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(p.fullName,
                          style: const TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 2),
                      Text(
                        'Folder: ${p.folderNumber} · Age: ${p.ageYears}y · Sex: ${p.sex}',
                        style: const TextStyle(
                            fontSize: 12, color: Color(0xFF4B5563)),
                      ),
                      Text(
                        'Community: ${p.community?.isNotEmpty == true ? p.community : "Unspecified"} · Phone: ${p.phone ?? "None"}',
                        style: const TextStyle(
                            fontSize: 12, color: Color(0xFF6B7280)),
                      ),
                    ],
                  ),
                ),
                FilledButton.tonalIcon(
                  onPressed: () => _startNewVisitForPatient(p),
                  icon: const Icon(Icons.add_home_outlined, size: 16),
                  label: const Text('Record Visit'),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _buildRecordVisitTab(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Record Home Visit Encounter',
            style: theme.textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          const Text(
            'Fill out the community outreach encounter details to update the client dossier and GHS CHPS register.',
            style: TextStyle(color: Color(0xFF6B7280), fontSize: 13),
          ),
          const SizedBox(height: 18),

          // Client Selector
          Text('Household Client *', style: theme.textTheme.labelMedium),
          const SizedBox(height: 6),
          if (_formPatient != null)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF0FDF4),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFF86EFAC)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.person, color: Color(0xFF16A34A)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${_formPatient!.fullName} (${_formPatient!.folderNumber}) · ${_formPatient!.community}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  TextButton(
                    onPressed: () => setState(() => _formPatient = null),
                    child: const Text('Change'),
                  ),
                ],
              ),
            )
          else
            DropdownButtonFormField<Patient>(
              items: _patients
                  .map((p) => DropdownMenuItem(
                        value: p,
                        child: Text(
                            '${p.fullName} (${p.folderNumber}) — ${p.community}'),
                      ))
                  .toList(),
              onChanged: (p) {
                if (p != null) {
                  setState(() {
                    _formPatient = p;
                    _addressCtrl.text = p.community ?? '';
                  });
                }
              },
              decoration: const InputDecoration(
                hintText: 'Select patient from household list...',
                border: OutlineInputBorder(),
              ),
            ),
          const SizedBox(height: 14),

          // Visit Purpose Dropdown
          Text('Visit Purpose / Outreach Protocol *',
              style: theme.textTheme.labelMedium),
          const SizedBox(height: 6),
          DropdownButtonFormField<String>(
            initialValue: _visitPurpose,
            items: _visitPurposes
                .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                .toList(),
            onChanged: (v) {
              if (v != null) setState(() => _visitPurpose = v);
            },
            decoration: const InputDecoration(border: OutlineInputBorder()),
          ),
          const SizedBox(height: 14),

          // Traceable Address
          TextField(
            controller: _addressCtrl,
            decoration: const InputDecoration(
              labelText: 'Household Traceable Address / Landmark',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.location_on_outlined),
            ),
          ),
          const SizedBox(height: 14),

          // Observations (Temp & Weight)
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _tempCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Temperature (°C)',
                    hintText: 'e.g. 36.8',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.thermostat_outlined),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _weightCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Weight (kg)',
                    hintText: 'e.g. 12.5',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.scale_outlined),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Clinical Observations & Findings
          TextField(
            controller: _findingsCtrl,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Observations, Findings & Maternal/Child Status *',
              hintText:
                  'e.g. Child active, afebrile, received Penta 3 dose; mother breastfeeding exclusively with no breast engorgement.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),

          // Action Taken / Guidance
          TextField(
            controller: _actionsCtrl,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Actions Taken & Health Education Provided',
              hintText:
                  'e.g. Advised on complementary feeding, scheduled next growth monitoring session at CHPS zone durbar.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),

          // Next Follow-up Date
          Row(
            children: [
              Expanded(
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(_nextFollowUpDate == null
                      ? 'No next follow-up scheduled'
                      : 'Next Follow-up: ${_nextFollowUpDate!.toIso8601String().split('T').first}'),
                  subtitle: const Text('Tap to set scheduled return date'),
                  leading: const Icon(Icons.calendar_today_outlined),
                  onTap: () async {
                    final d = await showDatePicker(
                      context: context,
                      initialDate: DateTime.now().add(const Duration(days: 14)),
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );
                    if (d != null) setState(() => _nextFollowUpDate = d);
                  },
                ),
              ),
              if (_nextFollowUpDate != null)
                IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () => setState(() => _nextFollowUpDate = null),
                ),
            ],
          ),
          const SizedBox(height: 18),

          // Submit Action
          FilledButton.icon(
            onPressed: _saving ? null : _saveHomeVisit,
            icon: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white))
                : const Icon(Icons.check_circle_outline),
            label: Text(_saving
                ? 'Recording Encounter...'
                : 'Record Home Visit Encounter'),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF16A34A),
              minimumSize: const Size.fromHeight(50),
            ),
          ),
        ],
      ),
    );
  }
}
