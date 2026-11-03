import 'package:flutter/material.dart';
import 'package:gs_brand/gs_brand.dart';
import '../data/emr_store.dart';
import '../services/patient_id.dart';
import 'patient_dossier_page.dart';

class PatientsPage extends StatefulWidget {
  final EmrStore store;
  const PatientsPage({super.key, required this.store});

  @override
  State<PatientsPage> createState() => _PatientsPageState();
}

class _PatientsPageState extends State<PatientsPage> {
  final _searchCtrl = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final allPatients = widget.store.patients;
    final q = _searchQuery.trim().toLowerCase();

    final filtered = q.isEmpty
        ? allPatients
        : allPatients.where((p) {
            return p.fullName.toLowerCase().contains(q) ||
                p.patientCode.toLowerCase().contains(q) ||
                (p.phone?.toLowerCase().contains(q) ?? false) ||
                (p.community?.toLowerCase().contains(q) ?? false) ||
                (p.nhisNumber?.toLowerCase().contains(q) ?? false);
          }).toList();

    // Keep the action accessible without forcing a long AppBar button
    // into a 320px screen or shrinking labels at 200% text scale.
    final compactNewPatientAction =
        MediaQuery.sizeOf(context).width < 380 ||
        MediaQuery.textScalerOf(context).scale(14) > 20;

    return Scaffold(
      backgroundColor: GsColors.canvas,
      appBar: AppBar(
        title: const Text('Patients', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: compactNewPatientAction
                ? IconButton(
                    key: const Key('emr_new_patient_action'),
                    tooltip: 'New Patient',
                    icon: const Icon(Icons.person_add_rounded),
                    style: IconButton.styleFrom(
                      backgroundColor: GsColors.crimson,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(48, 48),
                    ),
                    onPressed: () => _openNewPatientSheet(context),
                  )
                : ElevatedButton.icon(
                    key: const Key('emr_new_patient_action'),
                    icon: const Icon(Icons.person_add_rounded, size: 18),
                    label: const Text('New Patient',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: GsColors.crimson,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(48, 48),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20)),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 8),
                    ),
                    onPressed: () => _openNewPatientSheet(context),
                  ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Search input bar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  label: 'Search patients by name, patient ID, phone, coverage number or area',
                  child: TextField(
                    key: const Key('emr_patients_search'),
                    controller: _searchCtrl,
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                        hintText: 'Search patients',
                        prefixIcon: const Icon(Icons.search_rounded, color: GsColors.crimson),
                        suffixIcon: _searchQuery.isNotEmpty
                            ? IconButton(
                                tooltip: 'Clear search',
                                icon: const Icon(Icons.clear_rounded),
                                onPressed: () {
                                  _searchCtrl.clear();
                                  setState(() => _searchQuery = '');
                                },
                              )
                            : null,
                        filled: true,
                        fillColor: Colors.white.withValues(alpha: 0.95),
                        contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 18),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(18),
                          borderSide: BorderSide(color: GsColors.crimson.withValues(alpha: 0.20)),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(18),
                          borderSide: const BorderSide(color: GsColors.line),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(18),
                          borderSide: const BorderSide(color: GsColors.crimson, width: 2),
                        ),
                      ),
                    onChanged: (val) => setState(() => _searchQuery = val),
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Search by name, patient ID, phone, coverage number or area.',
                  style: TextStyle(fontSize: 12, color: Colors.black54),
                  softWrap: true,
                ),
              ],
            ),
          ),

          // Patients List
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.person_search_rounded, size: 48, color: Colors.grey.shade400),
                          const SizedBox(height: 12),
                          Text(
                            _searchQuery.isEmpty ? 'No patients registered yet' : 'No matching patient found',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.grey.shade700),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _searchQuery.isEmpty
                                ? 'Tap the "New Patient" button above to register your first patient.'
                                : 'Try searching by a different name, phone or patient ID.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 13, color: Colors.grey.shade500),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final patient = filtered[index];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.92),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: GsColors.crimson.withValues(alpha: 0.14), width: 1.2),
                          boxShadow: [
                            BoxShadow(
                              color: GsColors.crimson.withValues(alpha: 0.05),
                              blurRadius: 14,
                              offset: const Offset(0, 4),
                            ),
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.02),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Material(
                          color: Colors.transparent,
                          borderRadius: BorderRadius.circular(20),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(20),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => PatientDossierPage(
                                    store: widget.store,
                                    patientId: patient.id,
                                  ),
                                ),
                              );
                            },
                            child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Wrap(
                                  alignment: WrapAlignment.spaceBetween,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    Text(
                                      patient.fullName,
                                      softWrap: true,
                                      style: const TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.bold,
                                        color: GsColors.ink,
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: Colors.blue.shade50,
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(color: Colors.blue.shade200),
                                      ),
                                      child: Text(
                                        patient.patientCode,
                                        softWrap: true,
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                          fontFamily: 'monospace',
                                          color: Colors.blue.shade900,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Sex: ${patient.sex} • Age: ${patient.estimatedAge ?? (patient.dob != null ? (DateTime.now().year - patient.dob!.year) : "Unknown")} yrs • Zone: ${patient.community ?? "N/A"}',
                                  style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                                ),
                                if (patient.phone != null && patient.phone!.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    'Phone: ${patient.phone} • Coverage: ${patient.nhisNumber ?? "None"}',
                                    style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                                  ),
                                ],
                                if (patient.sex == 'Female' && patient.pregnancyStatus != 'Not Applicable') ...[
                                  const SizedBox(height: 4),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: Colors.purple.shade50,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      patient.pregnancyStatus,
                                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.purple.shade800),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  void _openNewPatientSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _NewPatientModal(store: widget.store),
    );
  }
}

class _NewPatientModal extends StatefulWidget {
  final EmrStore store;
  const _NewPatientModal({required this.store});

  @override
  State<_NewPatientModal> createState() => _NewPatientModalState();
}

class _NewPatientModalState extends State<_NewPatientModal> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _communityCtrl = TextEditingController();
  final _ageCtrl = TextEditingController();
  final _dobCtrl = TextEditingController();
  final _nokNameCtrl = TextEditingController();
  final _nokPhoneCtrl = TextEditingController();
  final _nhisCtrl = TextEditingController();

  String _sex = 'Female';
  String _pregnancyStatus = 'Not Pregnant';
  final Map<String, TextEditingController> _customFieldCtrls = {};

  String _idPreview = '';

  @override
  void initState() {
    super.initState();
    _updateIdPreview();
    for (final f in widget.store.customPatientFields) {
      _customFieldCtrls[f.key] = TextEditingController();
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _communityCtrl.dispose();
    _ageCtrl.dispose();
    _dobCtrl.dispose();
    _nokNameCtrl.dispose();
    _nokPhoneCtrl.dispose();
    _nhisCtrl.dispose();
    for (final c in _customFieldCtrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _updateIdPreview() {
    setState(() {
      _idPreview = PatientIdGenerator.generate(
        widget.store.facility,
        _nameCtrl.text.isEmpty ? 'XX' : _nameCtrl.text,
        sequenceNumber: widget.store.patients.length + 1000,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.88,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        top: 20,
        left: 20,
        right: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Register New Patient',
                      softWrap: true,
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: GsColors.ink),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close registration',
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Auto-Generated Patient Code Badge
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    const Icon(Icons.badge_rounded, color: GsColors.crimson, size: 20),
                    const Text('Auto-Generated ID:',
                        style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                    Text(
                      _idPreview,
                      softWrap: true,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: GsColors.crimson,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Full Name
              TextFormField(
                controller: _nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Full Name *',
                  hintText: 'e.g. Demo Patient',
                  border: OutlineInputBorder(),
                ),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Full Name is required' : null,
                onChanged: (_) => _updateIdPreview(),
              ),
              const SizedBox(height: 14),

              // Sex Dropdown
              DropdownButtonFormField<String>(
                value: _sex,
                decoration: const InputDecoration(
                  labelText: 'Sex *',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(value: 'Female', child: Text('Female')),
                  DropdownMenuItem(value: 'Male', child: Text('Male')),
                ],
                onChanged: (val) {
                  if (val != null) {
                    setState(() {
                      _sex = val;
                      if (_sex == 'Male') {
                        _pregnancyStatus = 'Not Applicable';
                      } else {
                        _pregnancyStatus = 'Not Pregnant';
                      }
                    });
                  }
                },
              ),
              const SizedBox(height: 14),

              // Age & DOB (Dynamic Linkage)
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _ageCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Estimated Age (Years)',
                        hintText: 'e.g. 28',
                        border: OutlineInputBorder(),
                      ),
                      onChanged: (val) {
                        final age = int.tryParse(val.trim());
                        if (age != null && age >= 0 && age <= 120) {
                          final yr = DateTime.now().year - age;
                          _dobCtrl.text = '$yr-01-01';
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _dobCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Date of Birth',
                        hintText: 'YYYY-MM-DD',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Community & Phone
              TextFormField(
                controller: _communityCtrl,
                decoration: const InputDecoration(
                  labelText: 'Community / Service Area *',
                  hintText: 'e.g. Service Area A',
                  border: OutlineInputBorder(),
                ),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Community is required' : null,
              ),
              const SizedBox(height: 14),

              TextFormField(
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Phone Number',
                  hintText: 'e.g. 000 000 0000',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 14),

              // Next of Kin
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _nokNameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Next of Kin Name *',
                        hintText: 'e.g. Kwame Mensah',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'Next of Kin Name is required' : null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _nokPhoneCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Next of Kin Contact',
                        hintText: 'e.g. Contact - 0000000000',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Optional coverage
              TextFormField(
                controller: _nhisCtrl,
                decoration: const InputDecoration(
                  labelText: 'Coverage Number (Optional)',
                  hintText: 'e.g. 12345678',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 14),

              // Pregnancy Status (if Female)
              if (_sex == 'Female') ...[
                DropdownButtonFormField<String>(
                  value: _pregnancyStatus,
                  decoration: const InputDecoration(
                    labelText: 'Pregnancy Status',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'Not Pregnant', child: Text('Not Pregnant')),
                    DropdownMenuItem(value: 'Pregnant (ANC)', child: Text('Pregnant (ANC)')),
                    DropdownMenuItem(value: 'Postpartum (PNC)', child: Text('Postpartum (PNC)')),
                  ],
                  onChanged: (val) {
                    if (val != null) setState(() => _pregnancyStatus = val);
                  },
                ),
                const SizedBox(height: 14),
              ],

              // Custom Demographic Fields
              if (widget.store.customPatientFields.isNotEmpty) ...[
                const Text(
                  'Custom Facility Fields',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: GsColors.crimson),
                ),
                const SizedBox(height: 8),
                for (final cf in widget.store.customPatientFields) ...[
                  TextFormField(
                    controller: _customFieldCtrls[cf.key],
                    decoration: InputDecoration(
                      labelText: cf.label,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
              ],

              // Submit Button
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: GsColors.crimson,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () {
                    if (_formKey.currentState?.validate() ?? false) {
                      final customValues = <String, String>{};
                      for (final e in _customFieldCtrls.entries) {
                        customValues[e.key] = e.value.text.trim();
                      }

                      DateTime? dob;
                      if (_dobCtrl.text.isNotEmpty) {
                        dob = DateTime.tryParse(_dobCtrl.text.trim());
                      }

                      final p = widget.store.registerPatient(
                        fullName: _nameCtrl.text,
                        sex: _sex,
                        dob: dob,
                        estimatedAge: int.tryParse(_ageCtrl.text.trim()),
                        phone: _phoneCtrl.text,
                        community: _communityCtrl.text,
                        nextOfKinName: _nokNameCtrl.text,
                        nextOfKinPhone: _nokPhoneCtrl.text,
                        nhisNumber: _nhisCtrl.text,
                        pregnancyStatus: _pregnancyStatus,
                        customFields: customValues,
                      );

                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Registered patient: ${p.fullName} (${p.patientCode})')),
                      );
                    }
                  },
                  child: const Text('Save Patient (Preview)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
