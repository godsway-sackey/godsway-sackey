import 'package:flutter/material.dart';
import '../data/console_store.dart';
import '../data/models.dart';

class NewClientScreen extends StatefulWidget {
  final ConsoleStore store;
  final String? initialAppId;

  const NewClientScreen({
    super.key,
    required this.store,
    this.initialAppId,
  });

  @override
  State<NewClientScreen> createState() => _NewClientScreenState();
}

class _NewClientScreenState extends State<NewClientScreen> {
  late String _selectedAppId;
  late PortfolioAppDef _appDef;
  late String _selectedEdition;
  String _selectedStage = 'trial';

  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _facilityIdCtrl = TextEditingController();
  final _regionCtrl = TextEditingController(text: 'Ashanti');
  final _districtCtrl = TextEditingController(text: 'Kumasi Metro');
  final _dealCtrl = TextEditingController(text: '2500');
  final _contactPersonCtrl = TextEditingController();
  final _contactPhoneCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _selectedAppId = widget.initialAppId ??
        (widget.store.selectedAppFilter == 'all'
            ? 'healthos'
            : widget.store.selectedAppFilter);
    _appDef = PortfolioAppDef.byId(_selectedAppId);
    _selectedEdition = _appDef.editions.first;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _facilityIdCtrl.dispose();
    _regionCtrl.dispose();
    _districtCtrl.dispose();
    _dealCtrl.dispose();
    _contactPersonCtrl.dispose();
    _contactPhoneCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  void _onAppChanged(String newId) {
    setState(() {
      _selectedAppId = newId;
      _appDef = PortfolioAppDef.byId(newId);
      _selectedEdition = _appDef.editions.first;
    });
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final name = _nameCtrl.text.trim();
    var fid = _facilityIdCtrl.text.trim();
    if (fid.isEmpty) {
      fid = 'FAC-${name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '-').replaceAll(RegExp(r'-+'), '-')}-${DateTime.now().millisecondsSinceEpoch % 10000}';
    }
    final ghs = int.tryParse(_dealCtrl.text.trim()) ?? 0;

    widget.store.addCrmClient(
      customFacilityId: fid,
      displayName: name,
      organisationName: name,
      appId: _selectedAppId,
      editionPlan: _selectedEdition,
      region: _regionCtrl.text.trim(),
      district: _districtCtrl.text.trim(),
      crmStage: _selectedStage,
      dealValuePesewas: ghs * 100,
      contactPerson: _contactPersonCtrl.text.trim(),
      contactPhone: _contactPhoneCtrl.text.trim(),
      contactEmail: '',
      notes: _notesCtrl.text.trim(),
    );

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Onboarded client: $name ($fid).')),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.store.palette;

    return Scaffold(
      backgroundColor: p.bgCanvas,
      appBar: AppBar(
        title: const Text(
          'Onboard New Client / Lead',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
        ),
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Application & Edition Selector
                Text(
                  'PORTFOLIO APPLICATION & TIER',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: p.textMuted,
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: 8),

                DropdownButtonFormField<String>(
                  value: _selectedAppId,
                  decoration: const InputDecoration(
                    labelText: 'Target Application *',
                    prefixIcon: Icon(Icons.apps_rounded),
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    for (final a in PortfolioAppDef.catalog)
                      DropdownMenuItem(
                        value: a.id,
                        child: Row(
                          children: [
                            Icon(a.icon, size: 20),
                            const SizedBox(width: 8),
                            Text('${a.name}${a.isCommercialSale ? " (Commercial Sale)" : ""}'),
                          ],
                        ),
                      ),
                  ],
                  onChanged: (v) {
                    if (v != null) _onAppChanged(v);
                  },
                ),

                const SizedBox(height: 14),

                DropdownButtonFormField<String>(
                  value: _selectedEdition,
                  decoration: const InputDecoration(
                    labelText: 'Edition / Tier *',
                    prefixIcon: Icon(Icons.workspace_premium_outlined),
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    for (final ed in _appDef.editions)
                      DropdownMenuItem(value: ed, child: Text(ed)),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _selectedEdition = v);
                  },
                ),

                const SizedBox(height: 14),

                DropdownButtonFormField<String>(
                  value: _selectedStage,
                  decoration: const InputDecoration(
                    labelText: 'Initial CRM Stage *',
                    prefixIcon: Icon(Icons.flag_outlined),
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'trial', child: Text('Trial / Evaluation (30 Days)')),
                    DropdownMenuItem(value: 'lead', child: Text('Sales Lead / Inquiry')),
                    DropdownMenuItem(value: 'active_paid', child: Text('Active Paid Contract')),
                    DropdownMenuItem(value: 'community', child: Text('Free Community')),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _selectedStage = v);
                  },
                ),

                const SizedBox(height: 20),

                // Organization & Facility Details
                Text(
                  'ORGANISATION & FACILITY DETAILS',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: p.textMuted,
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: 8),

                TextFormField(
                  controller: _nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Client / Facility Name *',
                    hintText: 'e.g. Ridge Hospital, Grace Memorial Clinic',
                    prefixIcon: Icon(Icons.business_outlined),
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'Client name is required.' : null,
                ),

                const SizedBox(height: 14),

                TextFormField(
                  controller: _facilityIdCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Facility / Client Code (optional)',
                    hintText: 'Leave blank to auto-generate (e.g. FAC-RIDGE-4912)',
                    prefixIcon: Icon(Icons.badge_outlined),
                    border: OutlineInputBorder(),
                  ),
                ),

                const SizedBox(height: 14),

                TextFormField(
                  controller: _regionCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Region *',
                    prefixIcon: Icon(Icons.location_on_outlined),
                    border: OutlineInputBorder(),
                  ),
                ),

                const SizedBox(height: 14),

                TextFormField(
                  controller: _districtCtrl,
                  decoration: const InputDecoration(
                    labelText: 'District / Municipality *',
                    prefixIcon: Icon(Icons.map_outlined),
                    border: OutlineInputBorder(),
                  ),
                ),

                const SizedBox(height: 20),

                // Contact & Commercials
                Text(
                  'CONTACT & COMMERCIAL VALUE',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: p.textMuted,
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: 8),

                TextFormField(
                  controller: _dealCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Contract Deal Value (GH₵) *',
                    prefixIcon: Icon(Icons.payments_outlined),
                    border: OutlineInputBorder(),
                  ),
                ),

                const SizedBox(height: 14),

                TextFormField(
                  controller: _contactPersonCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Lead Contact Person (In-Charge / Admin / Pastor / Owner)',
                    prefixIcon: Icon(Icons.person_outline),
                    border: OutlineInputBorder(),
                  ),
                ),

                const SizedBox(height: 14),

                TextFormField(
                  controller: _contactPhoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Phone / WhatsApp (+233 ...)',
                    prefixIcon: Icon(Icons.phone_outlined),
                    border: OutlineInputBorder(),
                  ),
                ),

                const SizedBox(height: 14),

                TextFormField(
                  controller: _notesCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Onboarding Notes & Action Items',
                    hintText: 'Special requirements, workstation count, or pilot feedback...',
                    alignLabelWithHint: true,
                    border: OutlineInputBorder(),
                  ),
                ),

                const SizedBox(height: 28),

                // Full length button
                SizedBox(
                  height: 52,
                  child: FilledButton.icon(
                    onPressed: _submit,
                    icon: const Icon(Icons.person_add_alt_1),
                    label: const Text(
                      'Onboard & Save Client',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),

                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
