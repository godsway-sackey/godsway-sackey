import 'package:flutter/material.dart';
import '../../../../../shared/widgets/responsive_scaffold.dart';
import '../../domain/hts_models.dart';
import '../../data/hts_repository.dart';
import 'htc_register_view.dart';
import 'testing_encounter_form.dart';
import 'logistics_view.dart';
import 'confidential_referral_view.dart';
import '../widgets/hts_form_widgets.dart';

class HtsWorkspaceScreen extends StatefulWidget {
  final String facilityId;
  final String facilityName;
  final bool isHealthCentre;
  final bool canInitiateArt;
  final String currentWorkerName;
  final HtsRepository? repository;
  final VoidCallback? onBack;
  final ValueChanged<HealthCentreWorkspace>? onNavigate;
  final int initialTabIndex;
  final HtsPatientIdentity? initialPatient;

  const HtsWorkspaceScreen({
    super.key,
    this.facilityId = 'fac-chps-01',
    this.facilityName = 'Health Facility',
    this.isHealthCentre = false,
    this.canInitiateArt = false,
    this.currentWorkerName = 'Health Worker',
    this.repository,
    this.onBack,
    this.onNavigate,
    this.initialTabIndex = 0,
    this.initialPatient,
  });

  @override
  State<HtsWorkspaceScreen> createState() => _HtsWorkspaceScreenState();
}

class _HtsWorkspaceScreenState extends State<HtsWorkspaceScreen> {
  late final HtsRepository _repo;
  bool _ready = false;
  late int _activeTabIndex; // 0=Encounter, 1=Logistics, 2=Referrals
  HtsPatientIdentity? _selectedPatient;
  List<HtsEpisode> _episodes = [];

  @override
  void initState() {
    super.initState();
    _activeTabIndex = widget.initialTabIndex;
    _selectedPatient = widget.initialPatient;
    _repo = widget.repository ?? HtsEvaluationRepository();
    _initRepo();
  }

  Future<void> _initRepo() async {
    final r = _repo;
    if (r is HtsEvaluationRepository) {
      await r.init(widget.facilityId);
    }
    final eps = await _repo.getEpisodes(facilityId: widget.facilityId);
    if (mounted) {
      setState(() {
        _episodes = eps;
        _ready = true;
      });
    }
  }

  Widget _buildMetricsGrid(BuildContext context) {
    final totalTests = _episodes.length;
    final reactiveCount = _episodes
        .where((e) =>
            e.finalInterpretation == 'HIV_POSITIVE' ||
            e.registerRow.finalTestResult.toLowerCase().contains('pos'))
        .length;
    final nonReactiveCount = _episodes
        .where((e) =>
            e.finalInterpretation == 'HIV_NEGATIVE' ||
            e.registerRow.finalTestResult.toLowerCase().contains('neg'))
        .length;
    final linkedCount = _episodes
        .where((e) =>
            e.registerRow.linkedToHivCare || e.registerRow.linkedToPrevention)
        .length;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isNarrow = constraints.maxWidth < 600;
          final width = isNarrow
              ? (constraints.maxWidth - 12) / 2
              : (constraints.maxWidth - 36) / 4;
          return Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _metricCard(
                title: 'Tests Conducted',
                value: '$totalTests',
                subtitle: 'Total clients screened',
                icon: Icons.biotech_outlined,
                color: const Color(0xFF2563EB),
                width: width,
              ),
              _metricCard(
                title: 'Reactive (Positive)',
                value: '$reactiveCount',
                subtitle: 'Identified positive cases',
                icon: Icons.warning_amber_rounded,
                color: const Color(0xFFDC2626),
                width: width,
              ),
              _metricCard(
                title: 'Non-Reactive',
                value: '$nonReactiveCount',
                subtitle: 'Negative rapid test',
                icon: Icons.check_circle_outline,
                color: const Color(0xFF16A34A),
                width: width,
              ),
              _metricCard(
                title: 'Linked to Care',
                value: '$linkedCount',
                subtitle: 'Care / prevention enrolment',
                icon: Icons.link_rounded,
                color: const Color(0xFF0D9488),
                width: width,
              ),
            ],
          );
        },
      ),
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
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5E7EB)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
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
                    color: Color(0xFF4B5563),
                  ),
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
          const SizedBox(height: 10),
          Text(
            value,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: Color(0xFF111827),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: const TextStyle(
              fontSize: 11,
              color: Color(0xFF6B7280),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Future<void> _showNewClientSheet(BuildContext context) async {
    final newPt = await Navigator.of(context).push<HtsPatientIdentity>(
      MaterialPageRoute(
        builder: (_) => HtsNewClientScreen(
          repository: _repo,
          facilityName: widget.facilityName,
        ),
      ),
    );
    if (newPt != null && mounted) {
      setState(() {
        _selectedPatient = newPt;
        _activeTabIndex = 0;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) {
      return Scaffold(
        appBar: AppBar(title: const Text('HIV / HTS Services')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    Widget content;
    switch (_activeTabIndex) {
      case 0:
        if (_selectedPatient != null) {
          content = TestingEncounterForm(
            repository: _repo,
            patient: _selectedPatient!,
            facilityId: widget.facilityId,
            facilityName: widget.facilityName,
            currentWorkerName: widget.currentWorkerName,
            onCancel: () => setState(() => _selectedPatient = null),
            onEncounterSaved: (ep) async {
              final eps =
                  await _repo.getEpisodes(facilityId: widget.facilityId);
              if (mounted) {
                setState(() {
                  _episodes = eps;
                  _selectedPatient = null;
                  _activeTabIndex = 0;
                });
              }
            },
            onInitiateReferral: (ref) => setState(() {
              _activeTabIndex = 2; // Switch to referrals
            }),
          );
        } else {
          content = HtcRegisterView(
            repository: _repo,
            facilityId: widget.facilityId,
            facilityName: widget.facilityName,
            onNewEncounter: () => _showNewClientSheet(context),
          );
        }
        break;

      case 1:
        content = LogisticsView(
          repository: _repo,
          facilityId: widget.facilityId,
          facilityName: widget.facilityName,
          currentWorkerName: widget.currentWorkerName,
        );
        break;

      case 2:
        content = ConfidentialReferralView(
          repository: _repo,
          facilityId: widget.facilityId,
          facilityName: widget.facilityName,
          isHealthCentre: widget.isHealthCentre,
          canInitiateArt: widget.canInitiateArt,
          currentWorkerName: widget.currentWorkerName,
        );
        break;

      default:
        content = const SizedBox.shrink();
    }

    return ResponsiveScaffold(
      title: 'HIV',
      activeWorkspace: HealthCentreWorkspace.hts,
      onWorkspaceSelected: widget.onNavigate,
      showBack: true,
      onBack: widget.onBack,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                widget.facilityName,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF6B7280),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          _buildMetricsGrid(context),
          Expanded(child: content),
        ],
      ),
    );
  }
}

/// Dedicated, full-page routed screen for registering a new HTS client.
/// Complies with project rule: NO MODAL FORMS.
class HtsNewClientScreen extends StatefulWidget {
  final HtsRepository repository;
  final String facilityName;

  const HtsNewClientScreen({
    super.key,
    required this.repository,
    required this.facilityName,
  });

  @override
  State<HtsNewClientScreen> createState() => _HtsNewClientScreenState();
}

class _HtsNewClientScreenState extends State<HtsNewClientScreen> {
  final _nameCtrl = TextEditingController();
  final _ageCtrl = TextEditingController();
  final _folderCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _nhisCtrl = TextEditingController();
  final _ghanaCardCtrl = TextEditingController();
  String _sex = 'Female';
  bool _saving = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _ageCtrl.dispose();
    _folderCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    _nhisCtrl.dispose();
    _ghanaCardCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final name = _nameCtrl.text.trim();
    final age = int.tryParse(_ageCtrl.text.trim());

    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter client full name.')),
      );
      return;
    }
    if (age == null || age < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid age in years.')),
      );
      return;
    }

    setState(() => _saving = true);

    try {
      final folder = _folderCtrl.text.trim().isEmpty
          ? 'HTS-${DateTime.now().millisecondsSinceEpoch % 100000}'
          : _folderCtrl.text.trim();

      final newPt = HtsPatientIdentity(
        id: 'pt-hts-${DateTime.now().millisecondsSinceEpoch}',
        fullName: name,
        folderNumber: folder,
        ageYears: age,
        sex: _sex,
        phone: _phoneCtrl.text.trim().isEmpty ? null : _phoneCtrl.text.trim(),
        address: _addressCtrl.text.trim().isEmpty ? null : _addressCtrl.text.trim(),
        nhisNumber: _nhisCtrl.text.trim().isEmpty ? null : _nhisCtrl.text.trim(),
        ghanaCard: _ghanaCardCtrl.text.trim().isEmpty ? null : _ghanaCardCtrl.text.trim(),
      );

      await widget.repository.savePatient(newPt);

      if (mounted) {
        Navigator.of(context).pop(newPt);
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('New HTS Client Entry'),
        leading: const BackButton(),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Client Registration — ${widget.facilityName}',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Enter client details to register for HIV Testing Services and initiate encounter.',
                    style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                  ),
                  const SizedBox(height: 20),
                  TextField(
                    controller: _nameCtrl,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Client Full Name *',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.person_outline),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _ageCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Age (Years) *',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.calendar_today_outlined),
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Sex *', style: theme.textTheme.labelMedium),
                            const SizedBox(height: 4),
                            HtsStringChips(
                              options: const ['Female', 'Male'],
                              selected: _sex,
                              onSelected: (v) => setState(() => _sex = v),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _folderCtrl,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                      labelText: 'Folder / OPD Number',
                      hintText: 'Optional (e.g. HTS-2026-001)',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.folder_outlined),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Phone Number',
                      hintText: 'Optional',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.phone_outlined),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _addressCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Traceable Address / Community',
                      hintText: 'Optional',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.location_on_outlined),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _nhisCtrl,
                          decoration: const InputDecoration(
                            labelText: 'NHIS # (Optional)',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: TextField(
                          controller: _ghanaCardCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Ghana Card (Optional)',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    icon: _saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.arrow_forward),
                    label: const Text('Start Testing Encounter'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                    ),
                    onPressed: _saving ? null : _submit,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
