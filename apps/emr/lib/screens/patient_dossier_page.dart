import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:gs_brand/gs_brand.dart';
import 'package:gs_ui/gs_ui.dart';
import '../data/emr_store.dart';
import '../data/models.dart';
import '../services/patient_age.dart';
import 'register_entry_form_page.dart';

class PatientDossierPage extends StatelessWidget {
  final EmrStore store;
  final String patientId;

  const PatientDossierPage({
    super.key,
    required this.store,
    required this.patientId,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final patient = store.getPatientById(patientId);
        if (patient == null || patient.isDeleted) {
          return Scaffold(
            appBar: AppBar(title: const Text('Patient Dossier')),
            body: const Center(child: Text('Patient not found or deleted.')),
          );
        }

        final encounters = store.getEntriesForPatient(patient.id);

        return Scaffold(
          backgroundColor: GsColors.canvas,
          appBar: AppBar(
            title: Text(patient.fullName,
                style: const TextStyle(fontWeight: FontWeight.bold)),
            actions: [
              IconButton(
                icon: const Icon(Icons.qr_code_2_rounded),
                tooltip: 'Show QR Code ID',
                onPressed: () => _showQrDialog(context, patient),
              ),
              PopupMenuButton<String>(
                onSelected: (val) {
                  if (val == 'delete') {
                    _confirmDelete(context, patient);
                  }
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(Icons.delete_outline_rounded,
                            color: Colors.red, size: 20),
                        SizedBox(width: 8),
                        Text('Delete Patient Record',
                            style: TextStyle(color: Colors.red)),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Patient Demographic Card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.grey.shade200),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.03),
                        blurRadius: 6,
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
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  patient.fullName,
                                  style: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800,
                                    color: GsColors.ink,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'ID: ${patient.patientCode}',
                                  style: TextStyle(
                                    fontFamily: 'monospace',
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.blue.shade900,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          InkWell(
                            onTap: () => _showQrDialog(context, patient),
                            borderRadius: BorderRadius.circular(8),
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: Colors.grey.shade100,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: Colors.grey.shade300),
                              ),
                              child: QrImageView(
                                data: patient.patientCode,
                                version: QrVersions.auto,
                                size: 54.0,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 24),
                      Wrap(
                        spacing: 16,
                        runSpacing: 10,
                        children: [
                          _buildDetailItem('Sex', patient.sex),
                          if (patient.dob != null)
                            _buildDetailItem('Date of birth',
                                GsDate.format(patient.dob!)),
                          _buildDetailItem('Age', PatientAge.display(patient)),
                          _buildDetailItem(
                              'Zone / Community', patient.community ?? 'N/A'),
                          _buildDetailItem('Phone', patient.phone ?? 'None'),
                          _buildDetailItem(
                              'Coverage', patient.nhisNumber ?? 'None'),
                          _buildDetailItem('Next of Kin',
                              '${patient.nextOfKinName ?? "N/A"} (${patient.nextOfKinPhone ?? ""})'),
                          if (patient.sex == 'Female')
                            _buildDetailItem(
                                'Pregnancy Status', patient.pregnancyStatus),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Action Row
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    icon:
                        const Icon(Icons.add_circle_outline_rounded, size: 20),
                    label: const Text('Record Clinical Encounter',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: GsColors.crimson,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () =>
                        _chooseRegisterForEncounter(context, patient),
                  ),
                ),
                const SizedBox(height: 24),

                // Clinical Encounter Timeline
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Clinical Encounter History (${encounters.length})',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: GsColors.ink,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                if (encounters.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: Column(
                      children: [
                        Icon(Icons.history_toggle_off_rounded,
                            size: 40, color: Colors.grey.shade400),
                        const SizedBox(height: 8),
                        Text(
                          'No encounters recorded yet',
                          style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: Colors.grey.shade700),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Tap "Record Clinical Encounter" above to log an OPD visit, ANC check, vaccination, or lab order.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: 12, color: Colors.grey.shade500),
                        ),
                      ],
                    ),
                  )
                else
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: encounters.length,
                    itemBuilder: (context, idx) {
                      final en = encounters[idx];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: ExpansionTile(
                          shape: const RoundedRectangleBorder(
                              side: BorderSide.none),
                          tilePadding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 4),
                          leading: CircleAvatar(
                            backgroundColor: GsColors.crimson.withOpacity(0.12),
                            child: const Icon(Icons.medical_services_rounded,
                                color: GsColors.crimson, size: 20),
                          ),
                          title: Text(
                            en.registerName.isNotEmpty
                                ? en.registerName
                                : en.registerId,
                            style: const TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 15),
                          ),
                          subtitle: Text(
                            '${en.programTag} • ${en.timestamp.toLocal().toString().substring(0, 16)}',
                            style: TextStyle(
                                fontSize: 12, color: Colors.grey.shade600),
                          ),
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Divider(),
                                  for (final entry in en.values.entries) ...[
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 3),
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          SizedBox(
                                            width: 140,
                                            child: Text(
                                              entry.key
                                                  .replaceAll('_', ' ')
                                                  .toUpperCase(),
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w700,
                                                color: Colors.grey.shade700,
                                              ),
                                            ),
                                          ),
                                          Expanded(
                                            child: Text(
                                              entry.value?.toString() ?? '',
                                              style: const TextStyle(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w500),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 8),
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: TextButton.icon(
                                      icon: const Icon(Icons.delete_outline,
                                          size: 16, color: Colors.red),
                                      label: const Text('Delete Entry',
                                          style: TextStyle(
                                              fontSize: 12, color: Colors.red)),
                                      onPressed: () {
                                        store.deleteEntry(en.id);
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          const SnackBar(
                                              content: Text(
                                                  'Encounter entry deleted.')),
                                        );
                                      },
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildDetailItem(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: TextStyle(
                fontSize: 11,
                color: Colors.grey.shade500,
                fontWeight: FontWeight.w600)),
        const SizedBox(height: 2),
        Text(value,
            style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: GsColors.ink)),
      ],
    );
  }

  void _showQrDialog(BuildContext context, Patient patient) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Patient ID Code', textAlign: TextAlign.center),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 180,
              height: 180,
              child: QrImageView(
                data: patient.patientCode,
                version: QrVersions.auto,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              patient.patientCode,
              style: TextStyle(
                fontFamily: 'monospace',
                fontSize: 18,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
                color: Colors.blue.shade900,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              patient.fullName,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _chooseRegisterForEncounter(BuildContext context, Patient patient) {
    final patientRegisters =
        store.registers.where((r) => r.patientLinked).toList();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Container(
        height: MediaQuery.of(context).size.height * 0.7,
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Select Service Register',
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: GsColors.ink),
            ),
            const SizedBox(height: 4),
            Text(
              'Launch encounter for ${patient.fullName} (${patient.patientCode})',
              style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: ListView.separated(
                itemCount: patientRegisters.length,
                separatorBuilder: (_, __) =>
                    Divider(height: 1, color: Colors.grey.shade200),
                itemBuilder: (context, i) {
                  final reg = patientRegisters[i];
                  return ListTile(
                    contentPadding: const EdgeInsets.symmetric(vertical: 4),
                    title: Text(reg.name,
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 15)),
                    subtitle: Text(
                        '${reg.programTag} • ${reg.fields.length} fields',
                        style: TextStyle(
                            fontSize: 12, color: Colors.grey.shade600)),
                    trailing: const Icon(Icons.arrow_forward_ios_rounded,
                        size: 16, color: GsColors.crimson),
                    onTap: () {
                      Navigator.pop(ctx);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => RegisterEntryFormPage(
                            store: store,
                            register: reg,
                            preselectedPatientId: patient.id,
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDelete(BuildContext context, Patient patient) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Patient Record?'),
        content: Text(
            'Are you sure you want to delete ${patient.fullName}? The record will be safely soft-deleted from active lists.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red, foregroundColor: Colors.white),
            onPressed: () {
              store.deletePatient(patient.id);
              Navigator.pop(ctx);
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Deleted ${patient.fullName}')),
              );
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}
