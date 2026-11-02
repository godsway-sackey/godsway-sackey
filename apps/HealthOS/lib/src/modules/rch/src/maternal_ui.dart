import 'package:flutter/material.dart';
import 'maternal_models.dart';
import 'maternal_permissions.dart';
import 'maternal_print_layouts.dart';
import 'form_a_engine.dart';
import 'rch_records.dart';

/// One shared maternal health workspace for CHPS and Health Centre.
/// Provides mobile-friendly, vertically-arranged clinical data-entry screens
/// with delivery authorization safeguards and automatic Form A compilation.
class MaternalWorkspace extends StatefulWidget {
  const MaternalWorkspace({
    super.key,
    required this.facilityMetadata,
    required this.capability,
    required this.currentWorkerId,
    required this.repository,
  });

  final FacilityMetadataSnapshot facilityMetadata;
  final FacilityCapabilitySnapshot capability;
  final String currentWorkerId;
  final RchRecordRepository repository;

  @override
  State<MaternalWorkspace> createState() => _MaternalWorkspaceState();
}

class _MaternalWorkspaceState extends State<MaternalWorkspace>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  int _selectedMonth = DateTime.now().month;
  int _selectedYear = DateTime.now().year;
  FormASnapshot? _compiledFormA;
  bool _isCompiling = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _compileFormA() async {
    setState(() => _isCompiling = true);
    final records = await widget.repository.list(
      facilityId: widget.facilityMetadata.facilityIdentifier ?? '',
    );
    final snapshot = const FormAEngine().compile(
      records: records,
      facilityMetadata: widget.facilityMetadata,
      capability: widget.capability,
      month: _selectedMonth,
      year: _selectedYear,
    );
    if (mounted) {
      setState(() {
        _compiledFormA = snapshot;
        _isCompiling = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Form A compiled for $_selectedMonth/$_selectedYear: '
            '${snapshot.indicatorValues.length} indicators evaluated.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Maternal Health & Midwifery'),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabs: const [
            Tab(icon: Icon(Icons.pregnant_woman), text: 'Antenatal'),
            Tab(icon: Icon(Icons.child_friendly), text: 'Delivery'),
            Tab(icon: Icon(Icons.favorite), text: 'Postnatal (PNC)'),
            Tab(icon: Icon(Icons.more_horiz), text: 'Support & Referrals'),
            Tab(icon: Icon(Icons.assessment), text: 'Form A Returns'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildAncTab(),
          _buildDeliveryTab(),
          _buildPncTab(),
          _buildSupportTab(),
          _buildFormATab(),
        ],
      ),
    );
  }

  Widget _buildAncTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _buildInfoCard(
          title: 'Antenatal Care (ANC)',
          description:
              'Record pregnant women booking (Visit 1) and follow-up visits. '
              'Preserves original GHS ANC Register v1.1 data definitions.',
        ),
        const SizedBox(height: 12),
        ElevatedButton.icon(
          icon: const Icon(Icons.person_add_alt_1),
          label: const Text('Register Pregnancy & ANC Visit 1'),
          onPressed: () => _openAncBooking(context),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          icon: const Icon(Icons.event_repeat),
          label: const Text('Record ANC Subsequent Visit (Visit 2+)'),
          onPressed: () => _openAncFollowup(context),
        ),
        const SizedBox(height: 8),
        TextButton.icon(
          icon: const Icon(Icons.print_outlined),
          label: const Text('View / Print GHS ANC Register'),
          onPressed: () => _viewAncRegister(context),
        ),
      ],
    );
  }

  Widget _buildDeliveryTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          color: Colors.green.shade50,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Icon(
                  Icons.verified,
                  color: Colors.green.shade800,
                  size: 32,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Delivery Service Available',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.green.shade900,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'In-facility, outside and BBA deliveries can be recorded for ${widget.facilityMetadata.facilityName}.',
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.green.shade800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        ElevatedButton.icon(
          icon: const Icon(Icons.add_task),
          label: const Text('Record Maternal Delivery Episode'),
          onPressed: () => _openDeliveryEntry(context),
        ),
      ],
    );
  }

  Widget _buildPncTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _buildInfoCard(
          title: 'Postnatal Care (PNC)',
          description:
              'Record postpartum maternal encounters (6h, 24h, 48h, 7d, 2w, 6w). '
              'The first completed visit registers PNC and attendance; return visits record attendance only.',
        ),
        const SizedBox(height: 16),
        ElevatedButton.icon(
          icon: const Icon(Icons.favorite_border),
          label: const Text('Record PNC Visit'),
          onPressed: () => _openPncEntry(context),
        ),
      ],
    );
  }

  Widget _buildSupportTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _buildInfoCard(
          title: 'Supporting Maternal & Newborn Events',
          description:
              'Newborn follow-ups (6–10 day weight, neonatal complications), maternal referrals, '
              'pregnancy loss / post-abortion care, and morbidity outcomes.',
        ),
        const SizedBox(height: 12),
        ElevatedButton.icon(
          icon: const Icon(Icons.monitor_weight_outlined),
          label: const Text('Record Newborn 6–10 Day Weight Check'),
          onPressed: () => _openNewbornWeightCheck(context),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          icon: const Icon(Icons.send),
          label: const Text('Record Maternal Referral (In / Out)'),
          onPressed: () => _openReferralEntry(context),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          icon: const Icon(Icons.healing_outlined),
          label: const Text('Record Pregnancy Loss / Post-Abortion Care'),
          onPressed: () => _openPregnancyLossEntry(context),
        ),
      ],
    );
  }

  Widget _buildFormATab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Monthly Midwives Returns (Form A)',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Automated extraction across all 12 sections and 183 indicators from source clinical events.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const Divider(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        initialValue: _selectedMonth,
                        decoration: const InputDecoration(
                          labelText: 'Month',
                          border: OutlineInputBorder(),
                        ),
                        items: List.generate(12, (i) => i + 1).map((m) {
                          return DropdownMenuItem(
                              value: m, child: Text('Month $m'));
                        }).toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _selectedMonth = v);
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        initialValue: _selectedYear,
                        decoration: const InputDecoration(
                          labelText: 'Year',
                          border: OutlineInputBorder(),
                        ),
                        items: [2025, 2026, 2027].map((y) {
                          return DropdownMenuItem(value: y, child: Text('$y'));
                        }).toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _selectedYear = v);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: _isCompiling ? null : _compileFormA,
                  icon: _isCompiling
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.calculate_outlined),
                  label: Text(_isCompiling
                      ? 'Compiling...'
                      : 'Compile Form A from Clinical Records'),
                ),
              ],
            ),
          ),
        ),
        if (_compiledFormA != null) ...[
          const SizedBox(height: 16),
          Card(
            color: Colors.blue.shade50,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Form A Compiled ($_selectedMonth/$_selectedYear)',
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      OutlinedButton.icon(
                        icon: const Icon(Icons.print_outlined),
                        label: const Text('View / Print Official Layout'),
                        onPressed: () {
                          Navigator.of(context).push(MaterialPageRoute(
                            builder: (_) =>
                                FormAPrintView(snapshot: _compiledFormA!),
                          ));
                        },
                      ),
                    ],
                  ),
                  const Divider(),
                  Wrap(
                    spacing: 16,
                    runSpacing: 12,
                    children: [
                      _buildMetric(
                        'ANC Registrants',
                        '${_compiledFormA!.indicatorValues['antenatal.indicators.registrants']?.value ?? 0}',
                      ),
                      _buildMetric(
                        'ANC Attendances',
                        '${_compiledFormA!.indicatorValues['antenatal.indicators.attendances']?.value ?? 0}',
                      ),
                      _buildMetric(
                        'Deliveries Conducted',
                        '${_compiledFormA!.indicatorValues['delivery_outcomes_morbidity_births.outcomeOfDelivery.total_mothers']?.value ?? 0}',
                      ),
                      _buildMetric(
                        'Total Births',
                        '${_compiledFormA!.indicatorValues['delivery_outcomes_morbidity_births.outcomeOfDelivery.total_children']?.value ?? 0}',
                      ),
                      _buildMetric(
                        'PNC 1st Day 1-2',
                        '${_compiledFormA!.indicatorValues['type_delivery_postnatal.postnatalRegistrants.first_pnc_day1_2']?.value ?? 0}',
                      ),
                      _buildMetric(
                        'Referrals Out',
                        '${_compiledFormA!.indicatorValues['referrals.stages.labour_out']?.value ?? 0}',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildMetric(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Colors.blue.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(fontSize: 12, color: Colors.black54)),
          const SizedBox(height: 2),
          Text(value,
              style:
                  const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildInfoCard({required String title, required String description}) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(description, style: Theme.of(context).textTheme.bodyMedium),
          ],
        ),
      ),
    );
  }

  void _openAncBooking(BuildContext context) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => AncBookingFormScreen(
        facilityMetadata: widget.facilityMetadata,
        currentWorkerId: widget.currentWorkerId,
        onSave: (record) async {
          await widget.repository.append(record.toRchRecord());
        },
      ),
    ));
  }

  void _openAncFollowup(BuildContext context) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => AncFollowupFormScreen(
        facilityMetadata: widget.facilityMetadata,
        currentWorkerId: widget.currentWorkerId,
        onSave: (record) async {
          await widget.repository.append(record.toRchRecord());
        },
      ),
    ));
  }

  Future<void> _viewAncRegister(BuildContext context) async {
    final records = await widget.repository.list(
      facilityId: widget.facilityMetadata.facilityIdentifier ?? '',
    );
    final bookings = records
        .where((r) => r.kind == 'anc_registration')
        .map((r) => AncBookingRecord.fromRchRecord(r))
        .toList();
    final followups = records
        .where((r) => r.kind == 'anc_visit')
        .map((r) => AncSubsequentVisitRecord.fromRchRecord(r))
        .toList();

    if (context.mounted) {
      Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => AncRegisterPrintView(
          facilityMetadata: widget.facilityMetadata,
          bookings: bookings,
          followups: followups,
        ),
      ));
    }
  }

  void _openDeliveryEntry(BuildContext context) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => DeliveryFormScreen(
        facilityMetadata: widget.facilityMetadata,
        capability: widget.capability,
        currentWorkerId: widget.currentWorkerId,
        onSave: (record) async {
          MaternalAuthorizationGuard.validateDelivery(
              record, widget.capability);
          await widget.repository.append(record.toRchRecord());
        },
      ),
    ));
  }

  void _openPncEntry(BuildContext context) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => PncFormScreen(
        facilityMetadata: widget.facilityMetadata,
        currentWorkerId: widget.currentWorkerId,
        onSave: (record) async {
          await widget.repository.append(record.toRchRecord());
        },
      ),
    ));
  }

  void _openNewbornWeightCheck(BuildContext context) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => NewbornCheckFormScreen(
        facilityMetadata: widget.facilityMetadata,
        currentWorkerId: widget.currentWorkerId,
        onSave: (record) async {
          await widget.repository.append(record.toRchRecord());
        },
      ),
    ));
  }

  void _openReferralEntry(BuildContext context) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => ReferralFormScreen(
        facilityMetadata: widget.facilityMetadata,
        onSave: (record) async {
          await widget.repository.append(record.toRchRecord());
        },
      ),
    ));
  }

  void _openPregnancyLossEntry(BuildContext context) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => PregnancyLossFormScreen(
        facilityMetadata: widget.facilityMetadata,
        currentWorkerId: widget.currentWorkerId,
        onSave: (record) async {
          await widget.repository.append(record.toRchRecord());
        },
      ),
    ));
  }
}

// =============================================================================
// MOBILE-FRIENDLY VERTICALLY-ARRANGED CLINICAL FORMS
// =============================================================================

/// Mobile vertical ANC Booking form
class AncBookingFormScreen extends StatefulWidget {
  const AncBookingFormScreen({
    super.key,
    required this.facilityMetadata,
    required this.currentWorkerId,
    required this.onSave,
  });

  final FacilityMetadataSnapshot facilityMetadata;
  final String currentWorkerId;
  final Future<void> Function(AncBookingRecord record) onSave;

  @override
  State<AncBookingFormScreen> createState() => _AncBookingFormScreenState();
}

class _AncBookingFormScreenState extends State<AncBookingFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _patientIdCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _ageCtrl = TextEditingController();
  final _parityCtrl = TextEditingController();
  final _gravidaCtrl = TextEditingController();
  final _gaCtrl = TextEditingController();
  final _heightCtrl = TextEditingController();
  final _weightCtrl = TextEditingController();
  final _bpSysCtrl = TextEditingController();
  final _bpDiaCtrl = TextEditingController();
  final _hbCtrl = TextEditingController();

  String _date = DateTime.now().toIso8601String().substring(0, 10);
  int _trimester = 1;
  String? _hivResult;
  bool? _itnGiven;
  int? _ttDose;
  bool? _maleInvolved;
  bool _isSaving = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('ANC Registration & Visit 1')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _patientIdCtrl,
              decoration: const InputDecoration(
                  labelText: 'Patient ID *', border: OutlineInputBorder()),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _nameCtrl,
              decoration: const InputDecoration(
                  labelText: 'Client Name', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _ageCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                        labelText: 'Age (Years) *',
                        border: OutlineInputBorder()),
                    validator: (v) =>
                        (v == null || v.isEmpty) ? 'Required' : null,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _parityCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                        labelText: 'Parity *', border: OutlineInputBorder()),
                    validator: (v) =>
                        (v == null || v.isEmpty) ? 'Required' : null,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _gravidaCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                        labelText: 'Gravida *', border: OutlineInputBorder()),
                    validator: (v) =>
                        (v == null || v.isEmpty) ? 'Required' : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _gaCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                        labelText: 'Gestation (Weeks)',
                        border: OutlineInputBorder()),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<int>(
                    initialValue: _trimester,
                    decoration: const InputDecoration(
                        labelText: 'Trimester', border: OutlineInputBorder()),
                    items: const [
                      DropdownMenuItem(value: 1, child: Text('1st Trimester')),
                      DropdownMenuItem(value: 2, child: Text('2nd Trimester')),
                      DropdownMenuItem(value: 3, child: Text('3rd Trimester')),
                    ],
                    onChanged: (v) => setState(() => _trimester = v ?? 1),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _heightCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                        labelText: 'Height (cm)', border: OutlineInputBorder()),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _weightCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                        labelText: 'Weight (kg)', border: OutlineInputBorder()),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _bpSysCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                        labelText: 'BP Systolic', border: OutlineInputBorder()),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _bpDiaCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                        labelText: 'BP Diastolic',
                        border: OutlineInputBorder()),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _hbCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                        labelText: 'Hb (g/dL)', border: OutlineInputBorder()),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _hivResult,
              decoration: const InputDecoration(
                  labelText: 'HIV Test Result', border: OutlineInputBorder()),
              items: const [
                DropdownMenuItem(value: 'negative', child: Text('Negative')),
                DropdownMenuItem(value: 'positive', child: Text('Positive')),
                DropdownMenuItem(
                    value: 'unknown', child: Text('Not Tested / Unknown')),
              ],
              onChanged: (v) => setState(() => _hivResult = v),
            ),
            const SizedBox(height: 12),
            CheckboxListTile(
              title: const Text('ITN Distributed'),
              value: _itnGiven,
              tristate: true,
              onChanged: (v) => setState(() => _itnGiven = v),
            ),
            CheckboxListTile(
              title: const Text('Male Partner Involved'),
              value: _maleInvolved,
              tristate: true,
              onChanged: (v) => setState(() => _maleInvolved = v),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _isSaving ? null : _save,
              icon: const Icon(Icons.save),
              label:
                  Text(_isSaving ? 'Saving...' : 'Save ANC Booking & Visit 1'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    final now = DateTime.now();
    final pregId =
        'preg-${_patientIdCtrl.text.trim()}-${now.millisecondsSinceEpoch}';
    final record = AncBookingRecord(
      id: 'anc-bk-${now.millisecondsSinceEpoch}',
      facilityId: widget.facilityMetadata.facilityIdentifier ?? 'fac',
      patientId: _patientIdCtrl.text.trim(),
      pregnancyId: pregId,
      workerId: widget.currentWorkerId,
      registrationDate: _date,
      recordedAt: now.toUtc().toIso8601String(),
      clientName: _nameCtrl.text.trim(),
      ageYears: int.tryParse(_ageCtrl.text),
      parity: int.tryParse(_parityCtrl.text),
      gravida: int.tryParse(_gravidaCtrl.text),
      gestationalAgeWeeks: int.tryParse(_gaCtrl.text),
      trimesterAtRegistration: _trimester,
      heightCm: double.tryParse(_heightCtrl.text),
      weightKg: double.tryParse(_weightCtrl.text),
      bpSystolic: int.tryParse(_bpSysCtrl.text),
      bpDiastolic: int.tryParse(_bpDiaCtrl.text),
      hbGdl: double.tryParse(_hbCtrl.text),
      hivTestResult: _hivResult,
      itnGiven: _itnGiven,
      ttDose: _ttDose,
      maleInvolvement: _maleInvolved,
    );

    await widget.onSave(record);
    if (mounted) {
      setState(() => _isSaving = false);
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ANC Booking and Visit 1 saved.')),
      );
    }
  }
}

/// Mobile vertical ANC Subsequent Visit form
class AncFollowupFormScreen extends StatefulWidget {
  const AncFollowupFormScreen({
    super.key,
    required this.facilityMetadata,
    required this.currentWorkerId,
    required this.onSave,
  });

  final FacilityMetadataSnapshot facilityMetadata;
  final String currentWorkerId;
  final Future<void> Function(AncSubsequentVisitRecord record) onSave;

  @override
  State<AncFollowupFormScreen> createState() => _AncFollowupFormScreenState();
}

class _AncFollowupFormScreenState extends State<AncFollowupFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _patientIdCtrl = TextEditingController();
  final _pregnancyIdCtrl = TextEditingController();
  final _visitNoCtrl = TextEditingController();
  final _gaCtrl = TextEditingController();
  final _weightCtrl = TextEditingController();
  final _bpSysCtrl = TextEditingController();
  final _bpDiaCtrl = TextEditingController();
  final _hbCtrl = TextEditingController();

  int? _iptDose;
  bool? _iptReaction;
  int? _ttDose;
  bool? _ifaGiven;
  bool? _maleInvolved;
  bool _isSaving = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('ANC Subsequent Visit (Visit 2+)')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _patientIdCtrl,
              decoration: const InputDecoration(
                  labelText: 'Patient ID *', border: OutlineInputBorder()),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _pregnancyIdCtrl,
              decoration: const InputDecoration(
                  labelText: 'Pregnancy ID *', border: OutlineInputBorder()),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _visitNoCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                        labelText: 'Visit Number (2+) *',
                        border: OutlineInputBorder()),
                    validator: (v) {
                      final n = int.tryParse(v ?? '');
                      if (n == null || n < 2) return 'Must be >= 2';
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _gaCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                        labelText: 'Gestation (Weeks)',
                        border: OutlineInputBorder()),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _bpSysCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                        labelText: 'BP Systolic', border: OutlineInputBorder()),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _bpDiaCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                        labelText: 'BP Diastolic',
                        border: OutlineInputBorder()),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _hbCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                        labelText: 'Hb (g/dL)', border: OutlineInputBorder()),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              initialValue: _iptDose,
              decoration: const InputDecoration(
                  labelText: 'IPT Dose Given', border: OutlineInputBorder()),
              items: [0, 1, 2, 3, 4, 5].map((d) {
                return DropdownMenuItem(
                    value: d, child: Text(d == 0 ? 'None' : 'IPT $d'));
              }).toList(),
              onChanged: (v) => setState(() => _iptDose = v),
            ),
            CheckboxListTile(
              title: const Text('IPT Reaction Observed'),
              value: _iptReaction,
              tristate: true,
              onChanged: (v) => setState(() => _iptReaction = v),
            ),
            CheckboxListTile(
              title: const Text('IFA Supplementation Given'),
              value: _ifaGiven,
              tristate: true,
              onChanged: (v) => setState(() => _ifaGiven = v),
            ),
            CheckboxListTile(
              title: const Text('Male Partner Involved'),
              value: _maleInvolved,
              tristate: true,
              onChanged: (v) => setState(() => _maleInvolved = v),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _isSaving ? null : _save,
              icon: const Icon(Icons.save),
              label: Text(_isSaving ? 'Saving...' : 'Save ANC Follow-up Visit'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    final now = DateTime.now();
    final record = AncSubsequentVisitRecord(
      id: 'anc-sub-${now.millisecondsSinceEpoch}',
      facilityId: widget.facilityMetadata.facilityIdentifier ?? 'fac',
      patientId: _patientIdCtrl.text.trim(),
      pregnancyId: _pregnancyIdCtrl.text.trim(),
      workerId: widget.currentWorkerId,
      visitNumber: int.parse(_visitNoCtrl.text.trim()),
      visitDate: now.toIso8601String().substring(0, 10),
      recordedAt: now.toUtc().toIso8601String(),
      gestationalAgeWeeks: int.tryParse(_gaCtrl.text),
      weightKg: double.tryParse(_weightCtrl.text),
      bpSystolic: int.tryParse(_bpSysCtrl.text),
      bpDiastolic: int.tryParse(_bpDiaCtrl.text),
      hbGdl: double.tryParse(_hbCtrl.text),
      iptDose: _iptDose == null || _iptDose == 0 ? null : _iptDose,
      iptReaction: _iptReaction,
      ttDose: _ttDose,
      ifaGiven: _ifaGiven,
      maleInvolvement: _maleInvolved,
    );

    await widget.onSave(record);
    if (mounted) {
      setState(() => _isSaving = false);
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ANC Follow-up visit saved.')),
      );
    }
  }
}

/// Mobile vertical Delivery Entry form supporting multiples (twins/triplets)
class DeliveryFormScreen extends StatefulWidget {
  const DeliveryFormScreen({
    super.key,
    required this.facilityMetadata,
    required this.capability,
    required this.currentWorkerId,
    required this.onSave,
  });

  final FacilityMetadataSnapshot facilityMetadata;
  final FacilityCapabilitySnapshot capability;
  final String currentWorkerId;
  final Future<void> Function(DeliveryRecord record) onSave;

  @override
  State<DeliveryFormScreen> createState() => _DeliveryFormScreenState();
}

class _DeliveryFormScreenState extends State<DeliveryFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _patientIdCtrl = TextEditingController();
  final _pregnancyIdCtrl = TextEditingController();
  final _ageCtrl = TextEditingController();
  final _parityCtrl = TextEditingController();

  String? _source;
  String _site = 'unknown';
  String? _method;
  bool? _maleInvolved;
  bool _isSaving = false;

  final List<NewbornOutcome> _newborns = [];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Record Delivery Episode')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _patientIdCtrl,
              decoration: const InputDecoration(
                  labelText: 'Maternal Patient ID *',
                  border: OutlineInputBorder()),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _pregnancyIdCtrl,
              decoration: const InputDecoration(
                  labelText: 'Pregnancy ID *', border: OutlineInputBorder()),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _ageCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                        labelText: 'Mother Age (Yrs)',
                        border: OutlineInputBorder()),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _parityCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                        labelText: 'Parity Before Del',
                        border: OutlineInputBorder()),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _source,
              decoration: const InputDecoration(
                  labelText: 'Delivery Setting *',
                  border: OutlineInputBorder()),
              items: const [
                DropdownMenuItem(
                    value: 'at_reporting_facility',
                    child: Text('Conducted at Reporting Facility')),
                DropdownMenuItem(
                    value: 'outside_or_bba',
                    child: Text('Outside / Born Before Arrival (BBA)')),
                DropdownMenuItem(
                    value: 'en_route', child: Text('En Route / In Transit')),
              ],
              validator: (v) =>
                  v == null ? 'Record where this delivery occurred' : null,
              onChanged: (v) => setState(() => _source = v),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _method,
              decoration: const InputDecoration(
                  labelText: 'Delivery Method *', border: OutlineInputBorder()),
              items: const [
                DropdownMenuItem(
                    value: 'normal_vaginal',
                    child: Text('Normal Spontaneous Vaginal (SVD)')),
                DropdownMenuItem(
                    value: 'assisted_breech', child: Text('Assisted Breech')),
                DropdownMenuItem(
                    value: 'vacuum_extraction',
                    child: Text('Vacuum Extraction')),
                DropdownMenuItem(value: 'forceps', child: Text('Forceps')),
                DropdownMenuItem(
                    value: 'caesarean_section',
                    child: Text('Caesarean Section')),
              ],
              validator: (v) => v == null ? 'Record the delivery method' : null,
              onChanged: (v) => setState(() => _method = v),
            ),
            CheckboxListTile(
              title: const Text('Male Partner Present / Involved'),
              value: _maleInvolved,
              tristate: true,
              onChanged: (v) => setState(() => _maleInvolved = v),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Newborn Outcomes (${_newborns.length} Baby/Babies)',
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 16),
                ),
                TextButton.icon(
                  icon: const Icon(Icons.add),
                  label: const Text('Add Twin / Multiples'),
                  onPressed: _addNewbornOutcome,
                ),
              ],
            ),
            if (_newborns.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text(
                    'Add each observed newborn outcome. Nothing is pre-filled.'),
              ),
            for (int i = 0; i < _newborns.length; i++) ...[
              Card(
                color: Colors.grey.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                          'Baby ${i + 1}: ${_newborns[i].sex.toUpperCase()} · ${_newborns[i].outcome.replaceAll("_", " ").toUpperCase()}'),
                      const SizedBox(height: 4),
                      Text(
                          'Birth Weight: ${_newborns[i].birthWeightGrams}g · Cord care: ${_newborns[i].cordCareAgent}'),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 6),
            ],
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _isSaving ? null : _save,
              icon: const Icon(Icons.save),
              label: Text(_isSaving ? 'Saving...' : 'Save Delivery Episode'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    final now = DateTime.now();
    final delId = 'del-${now.millisecondsSinceEpoch}';
    final record = DeliveryRecord(
      deliveryEventId: delId,
      facilityId: widget.facilityMetadata.facilityIdentifier ?? 'fac',
      patientId: _patientIdCtrl.text.trim(),
      pregnancyId: _pregnancyIdCtrl.text.trim(),
      recordedByWorkerId: widget.currentWorkerId,
      status: 'completed',
      recordedAt: now.toUtc().toIso8601String(),
      birthDate: now.toIso8601String().substring(0, 10),
      deliveryServiceSource: _source!,
      siteOfDelivery: _site,
      deliveryMethod: _method!,
      maternalAgeYears: int.tryParse(_ageCtrl.text),
      parityBeforeDelivery: int.tryParse(_parityCtrl.text) ?? 0,
      maleInvolvement: _maleInvolved,
      newborns: List.unmodifiable(_newborns),
    );

    try {
      await widget.onSave(record);
      if (mounted) {
        setState(() => _isSaving = false);
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Delivery episode recorded.')),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _addNewbornOutcome() async {
    final newborn = await Navigator.push<NewbornOutcome>(
      context,
      MaterialPageRoute(
        builder: (context) => NewbornOutcomePage(
          birthOrder: _newborns.length + 1,
        ),
      ),
    );
    if (newborn != null && mounted) setState(() => _newborns.add(newborn));
  }
}

/// Full-page routed form for recording newborn delivery outcome (AGENTS.md rule 1).
class NewbornOutcomePage extends StatefulWidget {
  final int birthOrder;

  const NewbornOutcomePage({super.key, required this.birthOrder});

  @override
  State<NewbornOutcomePage> createState() => _NewbornOutcomePageState();
}

class _NewbornOutcomePageState extends State<NewbornOutcomePage> {
  final _formKey = GlobalKey<FormState>();
  final _weightCtrl = TextEditingController();
  String? _sex = 'female';
  String? _outcome = 'live_birth';
  String _breastfeeding = 'yes';
  String _cordCare = 'chlorhexidine';

  @override
  void dispose() {
    _weightCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final outcome = NewbornOutcome(
      birthEventId: 'birth-${DateTime.now().microsecondsSinceEpoch}',
      birthOrder: widget.birthOrder,
      sex: _sex!,
      outcome: _outcome!,
      birthWeightGrams: int.parse(_weightCtrl.text.trim()),
      breastfeedingWithin30Minutes: _breastfeeding,
      cordCareAgent: _cordCare,
    );
    Navigator.pop(context, outcome);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Newborn Outcome ${widget.birthOrder}'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: _sex,
                    decoration: InputDecoration(
                      labelText: 'Sex *',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'female', child: Text('Female')),
                      DropdownMenuItem(value: 'male', child: Text('Male')),
                      DropdownMenuItem(
                          value: 'ambiguous',
                          child: Text('Ambiguous / indeterminate')),
                    ],
                    validator: (value) => value == null ? 'Required' : null,
                    onChanged: (value) => setState(() => _sex = value),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    initialValue: _outcome,
                    decoration: InputDecoration(
                      labelText: 'Outcome *',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    items: const [
                      DropdownMenuItem(
                          value: 'live_birth', child: Text('Live birth')),
                      DropdownMenuItem(
                          value: 'fresh_stillbirth',
                          child: Text('Fresh stillbirth')),
                      DropdownMenuItem(
                          value: 'macerated_stillbirth',
                          child: Text('Macerated stillbirth')),
                    ],
                    validator: (value) => value == null ? 'Required' : null,
                    onChanged: (value) => setState(() => _outcome = value),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _weightCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Measured birth weight (grams) *',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    validator: (value) => int.tryParse(value ?? '') == null
                        ? 'Enter a whole number'
                        : null,
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    initialValue: _breastfeeding,
                    decoration: InputDecoration(
                      labelText: 'Breastfeeding within 30 minutes',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    items: const [
                      DropdownMenuItem(
                          value: 'unknown',
                          child: Text('Unknown / not documented')),
                      DropdownMenuItem(value: 'yes', child: Text('Yes')),
                      DropdownMenuItem(value: 'no', child: Text('No')),
                    ],
                    onChanged: (value) =>
                        setState(() => _breastfeeding = value ?? 'unknown'),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    initialValue: _cordCare,
                    decoration: InputDecoration(
                      labelText: 'Cord care agent',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    items: const [
                      DropdownMenuItem(
                          value: 'unknown',
                          child: Text('Unknown / not documented')),
                      DropdownMenuItem(
                          value: 'chlorhexidine', child: Text('Chlorhexidine')),
                      DropdownMenuItem(value: 'other', child: Text('Other')),
                    ],
                    onChanged: (value) =>
                        setState(() => _cordCare = value ?? 'unknown'),
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8)),
                    ),
                    onPressed: _submit,
                    child: const Text('Save Newborn Outcome',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold)),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8)),
                    ),
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel',
                        style: TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w600)),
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

/// Mobile vertical PNC Visit form
class PncFormScreen extends StatefulWidget {
  const PncFormScreen({
    super.key,
    required this.facilityMetadata,
    required this.currentWorkerId,
    required this.onSave,
  });

  final FacilityMetadataSnapshot facilityMetadata;
  final String currentWorkerId;
  final Future<void> Function(PncVisitRecord record) onSave;

  @override
  State<PncFormScreen> createState() => _PncFormScreenState();
}

class _PncFormScreenState extends State<PncFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _patientIdCtrl = TextEditingController();
  final _pregnancyIdCtrl = TextEditingController();
  final _visitNoCtrl = TextEditingController();
  final _daysPostpartumCtrl = TextEditingController();
  final _bpSysCtrl = TextEditingController();
  final _bpDiaCtrl = TextEditingController();
  final _ifaEventIdCtrl = TextEditingController();

  bool? _fpAccepted;
  String _maleInvolved = 'unknown';
  String _exclusiveBreastfeedingAtDischarge = 'unknown';
  bool _isSaving = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Record Postnatal Care (PNC) Visit')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _patientIdCtrl,
              decoration: const InputDecoration(
                  labelText: 'Maternal Patient ID *',
                  border: OutlineInputBorder()),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _pregnancyIdCtrl,
              decoration: const InputDecoration(
                  labelText: 'Pregnancy ID *', border: OutlineInputBorder()),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _visitNoCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                        labelText: 'Visit Number (1 = Reg) *',
                        border: OutlineInputBorder()),
                    validator: (v) => (int.tryParse(v ?? '') ?? 0) < 1
                        ? 'Must be 1 or greater'
                        : null,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _daysPostpartumCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                        labelText: 'Days Postpartum *',
                        border: OutlineInputBorder()),
                    validator: (v) => (int.tryParse(v ?? '') ?? -1) < 0
                        ? 'Record 0 or more days'
                        : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _bpSysCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                        labelText: 'BP Systolic', border: OutlineInputBorder()),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _bpDiaCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                        labelText: 'BP Diastolic',
                        border: OutlineInputBorder()),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            CheckboxListTile(
              title: const Text('Postpartum Family Planning Accepted'),
              value: _fpAccepted,
              tristate: true,
              onChanged: (v) => setState(() => _fpAccepted = v),
            ),
            TextFormField(
              controller: _ifaEventIdCtrl,
              decoration: const InputDecoration(
                labelText: 'IFA dispensing event ID (if issued)',
                helperText:
                    'Enter only the ID of an already-recorded dispensing event.',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _maleInvolved,
              decoration: const InputDecoration(
                  labelText: 'Male partner involvement',
                  border: OutlineInputBorder()),
              items: const [
                DropdownMenuItem(
                    value: 'unknown', child: Text('Unknown / not documented')),
                DropdownMenuItem(value: 'yes', child: Text('Yes')),
                DropdownMenuItem(value: 'no', child: Text('No')),
              ],
              onChanged: (value) =>
                  setState(() => _maleInvolved = value ?? 'unknown'),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _exclusiveBreastfeedingAtDischarge,
              decoration: const InputDecoration(
                  labelText: 'Exclusive breastfeeding at discharge',
                  border: OutlineInputBorder()),
              items: const [
                DropdownMenuItem(
                    value: 'unknown', child: Text('Unknown / not documented')),
                DropdownMenuItem(value: 'yes', child: Text('Yes')),
                DropdownMenuItem(value: 'no', child: Text('No')),
              ],
              onChanged: (value) => setState(() =>
                  _exclusiveBreastfeedingAtDischarge = value ?? 'unknown'),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _isSaving ? null : _save,
              icon: const Icon(Icons.save),
              label: Text(_isSaving ? 'Saving...' : 'Save PNC Visit'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    final now = DateTime.now();
    final pncId = 'pnc-${now.millisecondsSinceEpoch}';
    final vNo = int.parse(_visitNoCtrl.text);
    final record = PncVisitRecord(
      pncVisitId: pncId,
      facilityId: widget.facilityMetadata.facilityIdentifier ?? 'fac',
      patientId: _patientIdCtrl.text.trim(),
      pregnancyId: _pregnancyIdCtrl.text.trim(),
      recordedByWorkerId: widget.currentWorkerId,
      status: 'completed',
      recordedAt: now.toUtc().toIso8601String(),
      visitDate: now.toIso8601String().substring(0, 10),
      visitNumber: vNo,
      postpartumDaysAtVisit: int.tryParse(_daysPostpartumCtrl.text),
      bpSystolic: int.tryParse(_bpSysCtrl.text),
      bpDiastolic: int.tryParse(_bpDiaCtrl.text),
      postpartumFpAccepted: _fpAccepted,
      ifaGivenEventId: _ifaEventIdCtrl.text.trim().isEmpty
          ? null
          : _ifaEventIdCtrl.text.trim(),
      maleInvolvementDocumented: _maleInvolved,
      motherInfantExclusiveBreastfeedingAtDischarge:
          _exclusiveBreastfeedingAtDischarge,
    );

    await widget.onSave(record);
    if (mounted) {
      setState(() => _isSaving = false);
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('PNC Visit saved.')),
      );
    }
  }
}

/// Simple helper screens for Newborn Weight check, Referral, Pregnancy loss
class NewbornCheckFormScreen extends StatelessWidget {
  const NewbornCheckFormScreen({
    super.key,
    required this.facilityMetadata,
    required this.currentWorkerId,
    required this.onSave,
  });

  final FacilityMetadataSnapshot facilityMetadata;
  final String currentWorkerId;
  final Future<void> Function(NewbornFollowupRecord record) onSave;

  @override
  Widget build(BuildContext context) {
    final babyIdCtrl = TextEditingController();
    final motherIdCtrl = TextEditingController();
    final pregIdCtrl = TextEditingController();
    final birthIdCtrl = TextEditingController();
    final ageDaysCtrl = TextEditingController();
    final weightCtrl = TextEditingController();

    return Scaffold(
      appBar: AppBar(title: const Text('Newborn 6–10 Day Weight Check')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
              controller: babyIdCtrl,
              decoration: const InputDecoration(
                  labelText: 'Newborn ID', border: OutlineInputBorder())),
          const SizedBox(height: 12),
          TextField(
              controller: motherIdCtrl,
              decoration: const InputDecoration(
                  labelText: 'Mother Patient ID',
                  border: OutlineInputBorder())),
          const SizedBox(height: 12),
          TextField(
              controller: pregIdCtrl,
              decoration: const InputDecoration(
                  labelText: 'Pregnancy ID', border: OutlineInputBorder())),
          const SizedBox(height: 12),
          TextField(
              controller: birthIdCtrl,
              decoration: const InputDecoration(
                  labelText: 'Linked birth event ID',
                  border: OutlineInputBorder())),
          const SizedBox(height: 12),
          TextField(
              controller: ageDaysCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                  labelText: 'Verified age in days',
                  border: OutlineInputBorder())),
          const SizedBox(height: 12),
          TextField(
              controller: weightCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                  labelText: 'Weight (Grams)', border: OutlineInputBorder())),
          const SizedBox(height: 16),
          FilledButton.icon(
            icon: const Icon(Icons.save),
            label: const Text('Save Newborn Check'),
            onPressed: () async {
              if ([babyIdCtrl, motherIdCtrl, pregIdCtrl, birthIdCtrl]
                      .any((c) => c.text.trim().isEmpty) ||
                  int.tryParse(ageDaysCtrl.text) == null ||
                  int.tryParse(weightCtrl.text) == null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content: Text(
                          'Record each identity, linked birth event, age, and measured weight.')),
                );
                return;
              }
              final now = DateTime.now();
              final rec = NewbornFollowupRecord(
                newbornEventId: 'nb-chk-${now.millisecondsSinceEpoch}',
                facilityId: facilityMetadata.facilityIdentifier ?? 'fac',
                newbornPatientId: babyIdCtrl.text.trim(),
                motherPatientId: motherIdCtrl.text.trim(),
                pregnancyId: pregIdCtrl.text.trim(),
                birthEventId: birthIdCtrl.text.trim(),
                eventDate: now.toIso8601String().substring(0, 10),
                recordedByWorkerId: currentWorkerId,
                eventKind: 'six_to_ten_day_weight_check',
                ageInDaysAtEvent: int.parse(ageDaysCtrl.text),
                weightGrams: int.parse(weightCtrl.text),
              );
              await onSave(rec);
              if (context.mounted) {
                Navigator.of(context).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Newborn weight check saved.')),
                );
              }
            },
          ),
        ],
      ),
    );
  }
}

class ReferralFormScreen extends StatelessWidget {
  const ReferralFormScreen({
    super.key,
    required this.facilityMetadata,
    required this.onSave,
  });

  final FacilityMetadataSnapshot facilityMetadata;
  final Future<void> Function(MaternalReferralRecord record) onSave;

  @override
  Widget build(BuildContext context) {
    final patCtrl = TextEditingController();
    final pregCtrl = TextEditingController();
    String? phase;
    String? direction;

    return Scaffold(
      appBar: AppBar(title: const Text('Maternal Referral')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
              controller: patCtrl,
              decoration: const InputDecoration(
                  labelText: 'Patient ID', border: OutlineInputBorder())),
          const SizedBox(height: 12),
          TextField(
              controller: pregCtrl,
              decoration: const InputDecoration(
                  labelText: 'Pregnancy ID', border: OutlineInputBorder())),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: phase,
            decoration: const InputDecoration(
                labelText: 'Referral Stage', border: OutlineInputBorder()),
            items: const [
              DropdownMenuItem(value: 'antenatal', child: Text('Antenatal')),
              DropdownMenuItem(value: 'labour', child: Text('Labour')),
              DropdownMenuItem(value: 'postnatal', child: Text('Postnatal')),
            ],
            onChanged: (v) => phase = v,
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: direction,
            decoration: const InputDecoration(
                labelText: 'Direction', border: OutlineInputBorder()),
            items: const [
              DropdownMenuItem(value: 'in', child: Text('Referred In')),
              DropdownMenuItem(value: 'out', child: Text('Referred Out')),
            ],
            onChanged: (v) => direction = v,
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            icon: const Icon(Icons.save),
            label: const Text('Save Referral Record'),
            onPressed: () async {
              if (patCtrl.text.trim().isEmpty ||
                  pregCtrl.text.trim().isEmpty ||
                  phase == null ||
                  direction == null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content: Text(
                          'Record patient, pregnancy, referral stage, and direction.')),
                );
                return;
              }
              final now = DateTime.now();
              final rec = MaternalReferralRecord(
                referralId: 'ref-${now.millisecondsSinceEpoch}',
                facilityId: facilityMetadata.facilityIdentifier ?? 'fac',
                patientId: patCtrl.text.trim(),
                pregnancyId: pregCtrl.text.trim(),
                phase: phase!,
                direction: direction!,
                referralDate: now.toIso8601String().substring(0, 10),
              );
              await onSave(rec);
              if (context.mounted) {
                Navigator.of(context).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Referral record saved.')),
                );
              }
            },
          ),
        ],
      ),
    );
  }
}

class PregnancyLossFormScreen extends StatelessWidget {
  const PregnancyLossFormScreen({
    super.key,
    required this.facilityMetadata,
    required this.currentWorkerId,
    required this.onSave,
  });

  final FacilityMetadataSnapshot facilityMetadata;
  final String currentWorkerId;
  final Future<void> Function(PregnancyLossRecord record) onSave;

  @override
  Widget build(BuildContext context) {
    final patCtrl = TextEditingController();
    final pregCtrl = TextEditingController();
    String? lossType;

    return Scaffold(
      appBar: AppBar(title: const Text('Pregnancy Loss / Post-Abortion Care')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
              controller: patCtrl,
              decoration: const InputDecoration(
                  labelText: 'Patient ID', border: OutlineInputBorder())),
          const SizedBox(height: 12),
          TextField(
              controller: pregCtrl,
              decoration: const InputDecoration(
                  labelText: 'Pregnancy ID', border: OutlineInputBorder())),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: lossType,
            decoration: const InputDecoration(
                labelText: 'Type of Loss', border: OutlineInputBorder()),
            items: const [
              DropdownMenuItem(
                  value: 'spontaneous', child: Text('Spontaneous Miscarriage')),
              DropdownMenuItem(
                  value: 'elective', child: Text('Elective Abortion')),
              DropdownMenuItem(value: 'induced', child: Text('Induced')),
            ],
            onChanged: (v) => lossType = v,
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            icon: const Icon(Icons.save),
            label: const Text('Save Post-Abortion Care Event'),
            onPressed: () async {
              if (patCtrl.text.trim().isEmpty ||
                  pregCtrl.text.trim().isEmpty ||
                  lossType == null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content:
                          Text('Record patient, pregnancy, and loss type.')),
                );
                return;
              }
              final now = DateTime.now();
              final rec = PregnancyLossRecord(
                episodeId: 'loss-${now.millisecondsSinceEpoch}',
                facilityId: facilityMetadata.facilityIdentifier ?? 'fac',
                patientId: patCtrl.text.trim(),
                pregnancyId: pregCtrl.text.trim(),
                careDate: now.toIso8601String().substring(0, 10),
                recordedByWorkerId: currentWorkerId,
                lossType: lossType!,
              );
              await onSave(rec);
              if (context.mounted) {
                Navigator.of(context).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Pregnancy loss event saved.')),
                );
              }
            },
          ),
        ],
      ),
    );
  }
}
