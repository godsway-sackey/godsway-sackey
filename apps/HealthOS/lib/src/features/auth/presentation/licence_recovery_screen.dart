import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import '../../../core/data/health_centre_local_store.dart';
import '../../../core/domain/facility.dart';
import '../../../core/security/clinical_licence_access.dart';
import '../../../core/security/facility_oidc_service.dart';
import '../../../core/security/signed_licence_service.dart';
import '../../patients/domain/patient.dart';
import '../../patients/presentation/patient_folder_pdf_generator.dart';

/// No clinical editing controls appear here. The patient folder is rendered
/// from existing local records and can be previewed/printed/shared using the
/// platform's PDF provider even after a paid subscription ends.
class LicenceRecoveryScreen extends StatefulWidget {
  const LicenceRecoveryScreen({
    super.key,
    required this.facility,
    required this.onActivated,
    required this.onLogout,
  });

  final Facility? facility;
  final VoidCallback onActivated;
  final VoidCallback onLogout;

  @override
  State<LicenceRecoveryScreen> createState() => _LicenceRecoveryScreenState();
}

class _LicenceRecoveryScreenState extends State<LicenceRecoveryScreen> {
  late Future<List<Patient>> _patients;
  Patient? _selected;
  bool _checking = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _patients = HealthCentreLocalStore.instance.patients.getPatients();
  }

  Future<void> _refreshLicence() async {
    final facilityId = widget.facility?.id;
    if (facilityId == null || facilityId.isEmpty) {
      setState(() => _error = 'A registered facility is required for licence renewal.');
      return;
    }
    setState(() {
      _checking = true;
      _error = null;
    });
    try {
      final session = await FacilityOidcService.shared.ensureAuthenticated();
      final verified = await HealthOsSignedLicenceService().activateForFacility(
        session: session,
        facilityId: facilityId,
      );
      ClinicalLicenceAccess.instance.acceptVerified(verified);
      if (mounted) widget.onActivated();
    } catch (error) {
      if (mounted) {
        setState(() => _error =
            'Unable to validate the renewed licence. Check your connection or '
            'contact the facility administrator. Details: $error');
      }
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  void _previewFolder(Patient patient) {
    final facility = widget.facility;
    if (facility == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => Scaffold(
          appBar: AppBar(title: Text('Preview: ${patient.folderNumber}')),
          body: PdfPreview(
            pdfFileName: 'HealthOS-Patient-${patient.folderNumber}.pdf',
            build: (format) async {
              final encounters = await HealthCentreLocalStore.instance.encounters
                  .getEncounters(patientId: patient.id);
              return PatientFolderPdfGenerator.generatePdfBytes(
                patient: patient,
                facility: facility,
                encounters: encounters,
                generatedBy: 'Authorised HealthOS record viewer',
              );
            },
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final policy = ClinicalLicenceAccess.instance;
    return Scaffold(
      appBar: AppBar(
        title: const Text('HealthOS — Records & Licence'),
        actions: [
          TextButton.icon(
            onPressed: widget.onLogout,
            icon: const Icon(Icons.logout),
            label: const Text('Sign out'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Clinical editing temporarily unavailable',
                      style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 8),
                  Text(policy.restrictionReason),
                  const SizedBox(height: 10),
                  const Text(
                    'Existing records have not been deleted. Authorised users '
                    'can view patient records and preview, print or share '
                    'patient folders. New clinical entries and routine stock '
                    'transactions are disabled until a valid signed licence '
                    'is verified.',
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    key: const Key('verify_renewed_licence'),
                    onPressed: _checking ? null : _refreshLicence,
                    icon: const Icon(Icons.verified_user_outlined),
                    label: Text(_checking
                        ? 'Checking licence…'
                        : 'Sign in and verify renewed licence'),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 8),
                    Text(_error!, style: const TextStyle(color: Colors.red)),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text('Patient folder history (read-only)',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          FutureBuilder<List<Patient>>(
            future: _patients,
            builder: (context, result) {
              if (!result.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final patients = result.data!;
              if (patients.isEmpty) {
                return const Text('There are no patient records on this device.');
              }
              return Column(
                children: [
                  for (final patient in patients)
                    Card(
                      child: ListTile(
                        key: Key('recovery_patient_${patient.id}'),
                        title: Text(patient.fullName),
                        subtitle: Text('Folder ${patient.folderNumber} · ${patient.sex}'),
                        trailing: const Icon(Icons.picture_as_pdf_outlined),
                        onTap: () => setState(() => _selected = patient),
                      ),
                    ),
                  if (_selected != null) Card(
                    child: ListTile(
                      title: Text(_selected!.fullName),
                      subtitle: Text('DOB: ${_selected!.dateOfBirth} · '
                          'Community: ${_selected!.community ?? "Not recorded"}'),
                      trailing: TextButton.icon(
                        key: const Key('preview_patient_folder'),
                        onPressed: widget.facility == null
                            ? null : () => _previewFolder(_selected!),
                        icon: const Icon(Icons.visibility_outlined),
                        label: const Text('Preview / Print / Share'),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
