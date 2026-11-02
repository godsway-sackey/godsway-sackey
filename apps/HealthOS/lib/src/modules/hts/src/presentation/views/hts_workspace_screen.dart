import 'package:flutter/material.dart';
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
  final int initialTabIndex;
  final HtsPatientIdentity? initialPatient;

  const HtsWorkspaceScreen({
    super.key,
    this.facilityId = 'fac-chps-01',
    this.facilityName = 'Kpassa CHPS Compound',
    this.isHealthCentre = false,
    this.canInitiateArt = false,
    this.currentWorkerName = 'Faustina Mensah, CHO',
    this.repository,
    this.onBack,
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

  Widget _metricPill(
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricsBar(BuildContext context) {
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

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: Theme.of(context)
            .colorScheme
            .surfaceContainerHighest
            .withValues(alpha: 0.4),
        border: Border(
          bottom: BorderSide(
            color: Theme.of(context)
                .colorScheme
                .outlineVariant
                .withValues(alpha: 0.5),
          ),
        ),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _metricPill(
              'Tests Done',
              '$totalTests',
              Icons.biotech,
              Colors.blue,
            ),
            const SizedBox(width: 8),
            _metricPill(
              'Reactive (Positive)',
              '$reactiveCount',
              Icons.warning_amber,
              Colors.red,
            ),
            const SizedBox(width: 8),
            _metricPill(
              'Non-Reactive',
              '$nonReactiveCount',
              Icons.check_circle_outline,
              Colors.green,
            ),
            const SizedBox(width: 8),
            _metricPill(
              'Linked to Care',
              '$linkedCount',
              Icons.link,
              Colors.teal,
            ),
          ],
        ),
      ),
    );
  }

  void _showNewClientSheet(BuildContext context) {
    final nameCtrl = TextEditingController();
    final folderCtrl = TextEditingController();
    final ageCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final addressCtrl = TextEditingController();
    final nhisCtrl = TextEditingController();
    final ghanaCardCtrl = TextEditingController();
    String sex = 'Female';

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final theme = Theme.of(ctx);
            return Padding(
              padding: EdgeInsets.only(
                top: 20,
                left: 16,
                right: 16,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'New HTS Client Entry',
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              'Enter client details to start testing encounter',
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.of(ctx).pop(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: nameCtrl,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Client Full Name *',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: ageCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Age (Years) *',
                              border: OutlineInputBorder(),
                              prefixIcon: Icon(Icons.calendar_today_outlined),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Sex *', style: theme.textTheme.labelMedium),
                              const SizedBox(height: 4),
                              HtsStringChips(
                                options: const ['Female', 'Male'],
                                selected: sex,
                                onSelected: (v) => setModalState(() => sex = v),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: folderCtrl,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(
                        labelText: 'Folder / OPD Number',
                        hintText: 'Optional (e.g. HTS-2026-001)',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.folder_outlined),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: phoneCtrl,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'Phone Number',
                        hintText: 'Optional',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.phone_outlined),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: addressCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Traceable Address / Community',
                        hintText: 'Optional',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.location_on_outlined),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: nhisCtrl,
                            decoration: const InputDecoration(
                              labelText: 'NHIS # (Optional)',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: ghanaCardCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Ghana Card (Optional)',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    FilledButton.icon(
                      icon: const Icon(Icons.arrow_forward),
                      label: const Text('Start Testing Encounter'),
                      style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(48)),
                      onPressed: () async {
                        final name = nameCtrl.text.trim();
                        final age = int.tryParse(ageCtrl.text.trim());
                        if (name.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content:
                                    Text('Please enter client full name.')),
                          );
                          return;
                        }
                        if (age == null || age < 0) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content:
                                    Text('Please enter a valid age in years.')),
                          );
                          return;
                        }

                        final folder = folderCtrl.text.trim().isEmpty
                            ? 'HTS-${DateTime.now().millisecondsSinceEpoch % 100000}'
                            : folderCtrl.text.trim();

                        final newPt = HtsPatientIdentity(
                          id: 'pt-hts-${DateTime.now().millisecondsSinceEpoch}',
                          fullName: name,
                          folderNumber: folder,
                          ageYears: age,
                          sex: sex,
                          phone: phoneCtrl.text.trim().isEmpty
                              ? null
                              : phoneCtrl.text.trim(),
                          address: addressCtrl.text.trim().isEmpty
                              ? null
                              : addressCtrl.text.trim(),
                          nhisNumber: nhisCtrl.text.trim().isEmpty
                              ? null
                              : nhisCtrl.text.trim(),
                          ghanaCard: ghanaCardCtrl.text.trim().isEmpty
                              ? null
                              : ghanaCardCtrl.text.trim(),
                        );

                        await _repo.savePatient(newPt);
                        if (context.mounted) {
                          Navigator.of(ctx).pop();
                          setState(() {
                            _selectedPatient = newPt;
                            _activeTabIndex = 0;
                          });
                        }
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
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

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'HIV',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            Text(
              '${widget.facilityName}  •  ${widget.isHealthCentre ? "Health Centre" : "CHPS Frontline"}',
              style: const TextStyle(fontSize: 12),
            ),
          ],
        ),
        leading: widget.onBack != null
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: widget.onBack,
              )
            : null,
      ),
      body: Column(
        children: [
          _buildMetricsBar(context),
          Expanded(child: content),
        ],
      ),
    );
  }
}
