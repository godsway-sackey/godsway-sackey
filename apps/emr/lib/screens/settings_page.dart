import 'package:flutter/material.dart';
import 'package:gs_brand/gs_brand.dart';
import '../data/emr_store.dart';
import '../data/models.dart';
import 'add_custom_field_page.dart';

class SettingsPage extends StatefulWidget {
  final EmrStore store;
  const SettingsPage({super.key, required this.store});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late TextEditingController _facNameCtrl;
  late TextEditingController _facCodeCtrl;
  late TextEditingController _regCodeCtrl;
  late TextEditingController _regionCtrl;
  late TextEditingController _districtCtrl;
  late TextEditingController _subDistrictCtrl;
  late TextEditingController _inChargeCtrl;
  late String _facType;
  late String _ownership;

  @override
  void initState() {
    super.initState();
    final f = widget.store.facility;
    _facNameCtrl = TextEditingController(text: f.name);
    _facCodeCtrl = TextEditingController(text: f.facilityCode);
    _regCodeCtrl = TextEditingController(text: f.regionCode);
    _regionCtrl = TextEditingController(text: f.region);
    _districtCtrl = TextEditingController(text: f.district);
    _subDistrictCtrl = TextEditingController(text: f.subDistrict ?? '');
    _inChargeCtrl = TextEditingController(text: f.inCharge ?? '');
    _facType = f.type;
    _ownership = f.ownership ?? 'Government';
  }

  @override
  void dispose() {
    _facNameCtrl.dispose();
    _facCodeCtrl.dispose();
    _regCodeCtrl.dispose();
    _regionCtrl.dispose();
    _districtCtrl.dispose();
    _subDistrictCtrl.dispose();
    _inChargeCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        final activeRole = widget.store.activeRole;

        return Scaffold(
          backgroundColor: GsColors.canvas,
          appBar: AppBar(
            title: const Text('Facility Settings & Roles', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Active Staff Role Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: GsColors.crimson.withValues(alpha: 0.16), width: 1.2),
                boxShadow: [
                  BoxShadow(
                    color: GsColors.crimson.withValues(alpha: 0.06),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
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
                      const Text(
                        'Active Staff Role',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: GsColors.ink),
                      ),
                      const SizedBox(height: 6),
                      const Text('Preview role selector only; roles are not yet linked to verified staff identities.', style: TextStyle(fontSize: 12)),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<UserRole>(
                        value: activeRole,
                        decoration: const InputDecoration(
                          border: OutlineInputBorder(),
                          contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        ),
                        items: UserRole.values.map((r) {
                          return DropdownMenuItem(
                            value: r,
                            child: Text(r.label, style: const TextStyle(fontWeight: FontWeight.w600)),
                          );
                        }).toList(),
                        onChanged: (val) {
                          if (val != null) {
                            widget.store.switchRole(val);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Switched role to ${val.label}')),
                            );
                          }
                        },
                      ),
                      if (activeRole.isReadOnly) ...[
                        const SizedBox(height: 8),
                        Text(
                          'Note: Supervisor role is read-only. Data modifications are disabled.',
                          style: TextStyle(fontSize: 12, color: Colors.orange.shade800),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Facility Profile Form
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: GsColors.crimson.withValues(alpha: 0.16), width: 1.2),
                boxShadow: [
                  BoxShadow(
                    color: GsColors.crimson.withValues(alpha: 0.06),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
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
                      const Text(
                        'Facility Master Profile',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: GsColors.ink),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _facNameCtrl,
                        decoration: const InputDecoration(labelText: 'Facility Name *', border: OutlineInputBorder()),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _facCodeCtrl,
                              maxLength: 2,
                              decoration: const InputDecoration(
                                labelText: 'Facility Code (2 Chars) *',
                                hintText: 'AB',
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextFormField(
                              controller: _regCodeCtrl,
                              maxLength: 2,
                              decoration: const InputDecoration(
                                labelText: 'Region Code (2 Chars) *',
                                hintText: 'GA',
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              value: _facType,
                              decoration: const InputDecoration(labelText: 'Facility Type', border: OutlineInputBorder()),
                              items: ['Health Centre', 'Clinic', 'Polyclinic', 'Hospital', 'Other']
                                  .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                                  .toList(),
                              onChanged: (v) => setState(() => _facType = v!),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              value: _ownership,
                              decoration: const InputDecoration(labelText: 'Ownership', border: OutlineInputBorder()),
                              items: ['Government', 'CHAG', 'Private', 'NGO']
                                  .map((o) => DropdownMenuItem(value: o, child: Text(o)))
                                  .toList(),
                              onChanged: (v) => setState(() => _ownership = v!),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _districtCtrl,
                        decoration: const InputDecoration(labelText: 'District / County', border: OutlineInputBorder()),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _subDistrictCtrl,
                        decoration: const InputDecoration(labelText: 'Sub-District / Zone', border: OutlineInputBorder()),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _inChargeCtrl,
                        decoration: const InputDecoration(labelText: 'Facility In-Charge Name', border: OutlineInputBorder()),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(backgroundColor: GsColors.crimson, foregroundColor: Colors.white),
                          onPressed: () {
                            final updated = widget.store.facility.copyWith(
                              name: _facNameCtrl.text.trim(),
                              facilityCode: _facCodeCtrl.text.trim().toUpperCase(),
                              regionCode: _regCodeCtrl.text.trim().toUpperCase(),
                              type: _facType,
                              ownership: _ownership,
                              district: _districtCtrl.text.trim(),
                              subDistrict: _subDistrictCtrl.text.trim(),
                              inCharge: _inChargeCtrl.text.trim(),
                            );
                            widget.store.updateFacility(updated);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Facility profile updated successfully.')),
                            );
                          },
                          child: const Text('Save Facility Configuration'),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Custom Patient Demographic Fields Section
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: GsColors.crimson.withValues(alpha: 0.16), width: 1.2),
                boxShadow: [
                  BoxShadow(
                    color: GsColors.crimson.withValues(alpha: 0.06),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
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
                          const Text(
                            'Custom Patient Fields',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: GsColors.ink),
                          ),
                          TextButton.icon(
                            icon: const Icon(Icons.add, size: 16),
                            label: const Text('Add Field'),
                            onPressed: () => _showAddCustomFieldDialog(context),
                          ),
                        ],
                      ),
                      if (widget.store.customPatientFields.isEmpty)
                        Text(
                          'No custom fields configured. Add custom demographic fields to the Master Patient Index.',
                          style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                        )
                      else
                        for (final cf in widget.store.customPatientFields) ...[
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(cf.label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                Text('Key: ${cf.key} • Type: ${cf.type}', style: const TextStyle(fontSize: 11, color: Colors.grey)),
                              ],
                            ),
                          ),
                        ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // One audited workflow for all data-management operations.
                const Card(child: ListTile(
                  leading: Icon(Icons.shield_outlined),
                  title: Text('Data management'),
                  subtitle: Text(
                    'Use the Sync tab for encrypted JSON backup, restore, '
                    'selected-record sharing and de-identified external CSV. '
                    'Unencrypted patient line lists are not offered here.'),
                )),
                const SizedBox(height: 24),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _showAddCustomFieldDialog(BuildContext context) async {
    final field = await Navigator.of(context).push<CustomFieldDef>(
      MaterialPageRoute<CustomFieldDef>(
        builder: (_) => AddCustomFieldPage(
          existingKeys: widget.store.customPatientFields.map((field) => field.key).toList(),
        ),
      ),
    );
    if (field != null) {
      widget.store.addCustomPatientField(field);
    }
  }

}
