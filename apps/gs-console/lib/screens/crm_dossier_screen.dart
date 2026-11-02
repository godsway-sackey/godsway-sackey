import 'package:flutter/material.dart';
import '../data/console_store.dart';
import '../data/models.dart';

class CrmDossierScreen extends StatefulWidget {
  final Map<String, dynamic> licence;
  final ConsoleStore store;

  const CrmDossierScreen({
    super.key,
    required this.licence,
    required this.store,
  });

  @override
  State<CrmDossierScreen> createState() => _CrmDossierScreenState();
}

class _CrmDossierScreenState extends State<CrmDossierScreen> {
  late String _facilityId;
  late String _appId;
  late PortfolioAppDef _appDef;
  late String _selectedStage;
  late String _selectedPlan;

  late final TextEditingController _dealCtrl;
  late final TextEditingController _contactPersonCtrl;
  late final TextEditingController _contactPhoneCtrl;
  late final TextEditingController _expiryCtrl;
  late final TextEditingController _notesCtrl;
  late final TextEditingController _newLogCtrl;
  String _newLogChannel = 'WhatsApp Support';

  @override
  void initState() {
    super.initState();
    _facilityId = widget.licence['facility_id']?.toString() ?? '';
    _appId = widget.licence['app_id']?.toString() ?? 'healthos';
    _appDef = PortfolioAppDef.byId(_appId);
    _selectedStage = widget.licence['crm_stage']?.toString() ?? 'trial';
    _selectedPlan = widget.licence['plan_edition']?.toString() ?? _appDef.editions.first;

    final valPesewas = widget.licence['deal_value_pesewas'] as int? ?? 0;
    _dealCtrl = TextEditingController(text: '${valPesewas ~/ 100}');
    _contactPersonCtrl = TextEditingController(
      text: widget.licence['contact_person']?.toString() ?? '',
    );
    _contactPhoneCtrl = TextEditingController(
      text: widget.licence['contact_phone']?.toString() ?? '',
    );
    _expiryCtrl = TextEditingController(
      text: widget.licence['expires_at']?.toString() ?? '2027-12-31',
    );
    _notesCtrl = TextEditingController(
      text: widget.licence['owner_notes']?.toString() ?? '',
    );
    _newLogCtrl = TextEditingController();
  }

  @override
  void dispose() {
    _dealCtrl.dispose();
    _contactPersonCtrl.dispose();
    _contactPhoneCtrl.dispose();
    _expiryCtrl.dispose();
    _notesCtrl.dispose();
    _newLogCtrl.dispose();
    super.dispose();
  }

  void _saveRecord() {
    final ghs = int.tryParse(_dealCtrl.text.trim()) ?? 0;
    widget.store.updateClientCrmDetails(
      facilityId: _facilityId,
      crmStage: _selectedStage,
      planEdition: _selectedPlan,
      dealValuePesewas: ghs * 100,
      contactPerson: _contactPersonCtrl.text.trim(),
      contactPhone: _contactPhoneCtrl.text.trim(),
      ownerNotes: _notesCtrl.text.trim(),
      expiresAt: _expiryCtrl.text.trim(),
    );
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('CRM record saved for ${widget.licence['display_name']}.')),
    );
    Navigator.of(context).pop();
  }

  void _addLog() {
    final text = _newLogCtrl.text.trim();
    if (text.isEmpty) return;
    widget.store.addCrmInteraction(
      facilityId: _facilityId,
      channel: _newLogChannel,
      summary: text,
    );
    _newLogCtrl.clear();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.store.palette;
    final logs = widget.store.clientInteractions[_facilityId] ?? const [];
    final displayName = widget.licence['display_name']?.toString() ?? _facilityId;

    return Scaffold(
      backgroundColor: p.bgCanvas,
      appBar: AppBar(
        title: Text(
          'CRM Dossier — $displayName',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
        ),
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Client Header Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: p.cardSurface,
                  borderRadius: BorderRadius.circular(p.cardRadius),
                  border: Border.all(color: p.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(_appDef.icon, color: p.primary, size: 26),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                displayName,
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: p.textMain,
                                ),
                              ),
                              Text(
                                '${_appDef.name} · ID: $_facilityId',
                                style: TextStyle(fontSize: 13, color: p.textMuted),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 18),

              // Form Section: Stage & Plan (Single column, full length, equal width)
              Text(
                'COMMERCIAL & DEPLOYMENT STAGE',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: p.textMuted,
                  letterSpacing: 0.6,
                ),
              ),
              const SizedBox(height: 8),

              DropdownButtonFormField<String>(
                value: _selectedStage,
                decoration: const InputDecoration(
                  labelText: 'CRM Stage *',
                  prefixIcon: Icon(Icons.flag_outlined),
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(value: 'active_paid', child: Text('Active Paid')),
                  DropdownMenuItem(value: 'trial', child: Text('Trial / Evaluation')),
                  DropdownMenuItem(value: 'lead', child: Text('Sales Lead / Pipeline')),
                  DropdownMenuItem(value: 'community', child: Text('Free Community')),
                  DropdownMenuItem(value: 'suspended', child: Text('Suspended')),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _selectedStage = v);
                },
              ),

              const SizedBox(height: 14),

              DropdownButtonFormField<String>(
                value: _selectedPlan,
                decoration: const InputDecoration(
                  labelText: 'Edition / License Tier *',
                  prefixIcon: Icon(Icons.workspace_premium_outlined),
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (final ed in _appDef.editions)
                    DropdownMenuItem(value: ed, child: Text(ed)),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _selectedPlan = v);
                },
              ),

              const SizedBox(height: 18),

              // Financial & Expiry
              Text(
                'CONTRACT & COMMERCIAL VALUE',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: p.textMuted,
                  letterSpacing: 0.6,
                ),
              ),
              const SizedBox(height: 8),

              TextField(
                controller: _dealCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Deal / Contract Value (GH₵) *',
                  prefixIcon: Icon(Icons.payments_outlined),
                  border: OutlineInputBorder(),
                ),
              ),

              const SizedBox(height: 14),

              TextField(
                controller: _expiryCtrl,
                decoration: const InputDecoration(
                  labelText: 'License Expiry (YYYY-MM-DD) *',
                  prefixIcon: Icon(Icons.event_outlined),
                  border: OutlineInputBorder(),
                ),
              ),

              const SizedBox(height: 18),

              // Contact Person
              Text(
                'FACILITY CONTACT & COMMUNICATIONS',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: p.textMuted,
                  letterSpacing: 0.6,
                ),
              ),
              const SizedBox(height: 8),

              TextField(
                controller: _contactPersonCtrl,
                decoration: const InputDecoration(
                  labelText: 'Lead Contact Person (e.g. In-Charge, PA, Dr.)',
                  prefixIcon: Icon(Icons.person_outline),
                  border: OutlineInputBorder(),
                ),
              ),

              const SizedBox(height: 14),

              TextField(
                controller: _contactPhoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Phone / WhatsApp (+233 ...)',
                  prefixIcon: Icon(Icons.phone_outlined),
                  border: OutlineInputBorder(),
                ),
              ),

              const SizedBox(height: 14),

              TextField(
                controller: _notesCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Owner CRM Notes & Background',
                  alignLabelWithHint: true,
                  border: OutlineInputBorder(),
                ),
              ),

              const SizedBox(height: 24),

              // Log Interaction Section
              Text(
                'LOG ON-THE-GO INTERACTION',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: p.textMuted,
                  letterSpacing: 0.6,
                ),
              ),
              const SizedBox(height: 8),

              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: p.cardSurface,
                  borderRadius: BorderRadius.circular(p.cardRadius),
                  border: Border.all(color: p.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    DropdownButtonFormField<String>(
                      value: _newLogChannel,
                      decoration: const InputDecoration(
                        labelText: 'Interaction Channel',
                        prefixIcon: Icon(Icons.chat_bubble_outline),
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'WhatsApp Support', child: Text('WhatsApp Support')),
                        DropdownMenuItem(value: 'Phone Call', child: Text('Phone Call')),
                        DropdownMenuItem(value: 'On-Site Visit', child: Text('On-Site Visit')),
                        DropdownMenuItem(value: 'Invoice / MoMo', child: Text('Invoice / MoMo')),
                        DropdownMenuItem(value: 'Email / Remote', child: Text('Email / Remote')),
                      ],
                      onChanged: (v) {
                        if (v != null) setState(() => _newLogChannel = v);
                      },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _newLogCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Interaction Summary / Note',
                        hintText: 'e.g. Confirmed GH₵ 2,150 payment; assisted with NHIS setup...',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 48,
                      child: FilledButton.tonalIcon(
                        onPressed: _addLog,
                        icon: const Icon(Icons.add_comment_outlined, size: 18),
                        label: const Text('Add Interaction to Log'),
                      ),
                    ),
                  ],
                ),
              ),

              if (logs.isNotEmpty) ...[
                const SizedBox(height: 18),
                Text(
                  'INTERACTION HISTORY (${logs.length})',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: p.textMuted,
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: 8),
                for (final item in logs)
                  Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: p.cardSurface,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: p.border),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          item.channel.contains('WhatsApp')
                              ? Icons.chat
                              : item.channel.contains('Phone')
                                  ? Icons.phone
                                  : Icons.notes,
                          size: 18,
                          color: p.primary,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    item.channel,
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                      color: p.textMain,
                                    ),
                                  ),
                                  Text(
                                    item.timestamp,
                                    style: TextStyle(fontSize: 11, color: p.textMuted),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                item.summary,
                                style: TextStyle(fontSize: 13, color: p.textMain),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
              ],

              const SizedBox(height: 28),

              // Full length Save Button
              SizedBox(
                height: 52,
                child: FilledButton.icon(
                  onPressed: _saveRecord,
                  icon: const Icon(Icons.check_circle_outline),
                  label: const Text(
                    'Save CRM Record',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ),

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
