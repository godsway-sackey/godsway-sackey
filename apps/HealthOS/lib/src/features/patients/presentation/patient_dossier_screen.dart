import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:health_centre_app/gs_healthos_core.dart';
import 'package:printing/printing.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../theme/gs_brand.dart';
import '../../../theme/gs_spacing.dart';
import '../../../core/data/health_centre_local_store.dart';
import '../domain/patient.dart';
import '../../opd/domain/encounter.dart';
import '../../opd/presentation/opd_receipt_dialog.dart';
import '../../maternal/domain/maternal.dart';
import '../../child_health/domain/child_health.dart';
import '../../child_health/domain/who_growth_reference.dart';
import '../../child_health/presentation/who_growth_chart.dart';
import '../../../shared/widgets/responsive_scaffold.dart';
import '../../../shared/widgets/stat_badge.dart';
import '../../../core/domain/facility.dart';
import '../../../shared/utils/file_download_helper.dart';
import 'patient_folder_pdf_generator.dart';
import 'patient_register_screen.dart';

class PatientDossierScreen extends StatefulWidget {
  final Patient patient;
  final ValueChanged<HealthCentreWorkspace> onNavigate;
  final VoidCallback onBack;
  final VoidCallback onStartOpd;
  final ValueChanged<Encounter>? onOpenEncounter;
  final VoidCallback? onStartAnc;
  final VoidCallback? onStartCwc;
  final VoidCallback? onStartFp;
  final VoidCallback? onStartTb;
  final VoidCallback? onStartHiv;
  final VoidCallback? onStartLab;

  const PatientDossierScreen({
    super.key,
    required this.patient,
    required this.onNavigate,
    required this.onBack,
    required this.onStartOpd,
    this.onOpenEncounter,
    this.onStartAnc,
    this.onStartCwc,
    this.onStartFp,
    this.onStartTb,
    this.onStartHiv,
    this.onStartLab,
  });

  @override
  State<PatientDossierScreen> createState() => _PatientDossierScreenState();
}

class _PatientDossierScreenState extends State<PatientDossierScreen> {
  late Patient _patient;
  List<Encounter> _encounters = [];
  List<AncVisit> _ancVisits = [];
  List<VaccineDose> _vaccines = [];
  List<ChildHealthRecord> _cwcRecords = [];
  bool _loading = true;
  bool _editingPatient = false;

  @override
  void initState() {
    super.initState();
    _patient = widget.patient;
    _loadDossier();
  }

  Future<void> _loadDossier() async {
    final s = HealthCentreLocalStore.instance;
    final encs = await s.encounters.getEncounters(patientId: widget.patient.id);
    final anc = await s.maternal.getAncVisits();
    final patientAnc =
        anc.where((a) => a.patientId == widget.patient.id).toList();
    final vac =
        await s.childHealth.getVaccineDoses(patientId: widget.patient.id);
    final cwc =
        await s.childHealth.getChildRecords(patientId: widget.patient.id);

    if (mounted) {
      setState(() {
        _encounters = encs;
        _ancVisits = patientAnc;
        _vaccines = vac;
        _cwcRecords = cwc;
        _loading = false;
      });
    }
  }

  void _editPatientDetails() {
    setState(() {
      _editingPatient = true;
    });
  }

  Future<void> _showMyHealthPairingDialog() async {
    final facility = HealthCentreLocalStore.instance.currentFacility;
    final facilityId = facility?.id ?? 'FAC-HOS-01';
    final facilityName = facility?.name ?? 'HealthOS EMR Facility';
    final pairingCode = 'HOS:$facilityId:$facilityName';

    final recentEncounters = _encounters.take(5).map((e) {
      return {
        'id': e.id,
        'title': e.diagnosis.isNotEmpty ? e.diagnosis : 'Clinical Consultation',
        'summary': 'Complaint: ${e.chiefComplaint}. Treatment: ${e.treatment}.',
        'date': e.startedAt.toUtc().toIso8601String(),
      };
    }).toList();

    final prescriptions = <Map<String, dynamic>>[];
    for (final e in _encounters.take(3)) {
      for (final med in e.prescribedMedicines) {
        prescriptions.add({
          'id': 'RX-${e.id}-${med.medicineName.hashCode.abs()}',
          'drugName': med.medicineName,
          'dosage': med.dosage,
          'instructions': '${med.durationDays} days (Qty: ${med.quantity})',
          'date': e.startedAt.toUtc().toIso8601String(),
        });
      }
    }

    final qrPayload = jsonEncode({
      'format': 'gs-health-exchange:v1',
      'type': 'encounter_share',
      'facility': {
        'id': facilityId,
        'name': facilityName,
        'contact': 'HealthOS EMR • Folder ${_patient.folderNumber}',
      },
      'provenance': {
        'sourceFacilityId': facilityId,
        'recordedByUserId': 'HEALTHOS-EMR',
        'recordedAt': DateTime.now().toUtc().toIso8601String(),
        'signature': 'SIG-HOS-$facilityId-${_patient.id}',
      },
      'encounters': recentEncounters,
      'prescriptions': prescriptions,
    });

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.qr_code_2_rounded, size: 26),
            const SizedBox(width: 10),
            Expanded(
              child: Text('Pair with myHealth: ${_patient.fullName}'),
            ),
          ],
        ),
        content: SizedBox(
          width: 440,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Ask the patient to open the myHealth app → Services screen and scan this QR code (or enter the pairing code below) to connect with this HealthOS EMR facility.',
                  style: TextStyle(fontSize: 13.5, height: 1.4),
                ),
                const SizedBox(height: 16),
                Center(
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: QrImageView(
                      data: qrPayload,
                      version: QrVersions.auto,
                      size: 210,
                      backgroundColor: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'HEALTHOS EMR PAIRING CODE',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: SelectableText(
                    pairingCode,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: pairingCode));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Pairing code copied to clipboard'),
                          ),
                        );
                      },
                      icon: const Icon(Icons.copy_rounded, size: 16),
                      label: const Text('Copy Pairing Code'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: qrPayload));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Full gs-health-exchange:v1 payload copied',
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.data_object_rounded, size: 16),
                      label: const Text('Copy Encounter QR Payload'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  Future<Uint8List> _patientFolderPdfBytes() async {
    final facility = HealthCentreLocalStore.instance.currentFacility ??
        Facility(
          id: 'fac-ghs',
          name: 'Ghana Health Service Facility',
          district: 'District Health Directorate',
          community: 'Catchment Community',
          facilityType: 'HEALTH_CENTRE',
          hefraLicenceNumber: 'HEFRA-GHS-001',
          nhiaProviderCode: 'NHIA-001',
          evaluationMode: false,
          licenceEvidence: 'Accredited GHS Facility',
          stationCount: 4,
          observationBedCount: 2,
          createdAt: DateTime.now(),
        );

    final activeWorker =
        await HealthCentreLocalStore.instance.workers.getActiveWorker();

    return PatientFolderPdfGenerator.generatePdfBytes(
      patient: _patient,
      facility: facility,
      encounters: _encounters,
      ancVisits: _ancVisits,
      vaccines: _vaccines,
      cwcRecords: _cwcRecords,
      generatedBy:
          activeWorker?.displayName ?? 'HealthOS Clinical Record Custodian',
    );
  }

  String get _patientFolderFilename {
    final cleanFolder =
        _patient.folderNumber.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    return 'Patient_Folder_$cleanFolder.pdf';
  }

  Future<void> _savePatientFolderPdf() async {
    try {
      final pdfBytes = await _patientFolderPdfBytes();
      final result = await FileDownloadHelper.downloadBytes(
        filename: _patientFolderFilename,
        bytes: pdfBytes,
        mimeType: 'application/pdf',
      );
      if (!mounted) return;
      final message = switch (result.status) {
        FileExportStatus.saved =>
          'Patient folder saved: ${result.path} (${(pdfBytes.lengthInBytes / 1024).toStringAsFixed(1)} KB)',
        FileExportStatus.shared => result.message,
        FileExportStatus.cancelled => result.message,
        FileExportStatus.downloadStarted => result.message,
      };
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: result.wasCancelled
              ? Colors.orange.shade800
              : Colors.teal.shade800,
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not save patient folder: $e'),
            backgroundColor: Colors.red.shade800,
          ),
        );
      }
    }
  }

  Future<void> _previewPatientFolderPdf() async {
    try {
      final bytes = await _patientFolderPdfBytes();
      await Printing.layoutPdf(onLayout: (_) async => bytes);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Could not preview patient folder: $e'),
          backgroundColor: Colors.red.shade800,
        ));
      }
    }
  }

  Future<void> _printPatientFolderPdf() async {
    try {
      final bytes = await _patientFolderPdfBytes();
      await Printing.layoutPdf(onLayout: (_) async => bytes);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not print patient folder: $e'),
            backgroundColor: Colors.red.shade800,
          ),
        );
      }
    }
  }

  Future<void> _sharePatientFolderPdf() async {
    try {
      await Printing.sharePdf(
        bytes: await _patientFolderPdfBytes(),
        filename: _patientFolderFilename,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Could not share patient folder: $e'),
          backgroundColor: Colors.red.shade800,
        ));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_editingPatient) {
      return PatientRegisterScreen(
        existingPatient: _patient,
        onNavigate: widget.onNavigate,
        onRegistered: (updated) {
          setState(() {
            _patient = updated;
            _editingPatient = false;
          });
        },
        onCancel: () {
          setState(() {
            _editingPatient = false;
          });
        },
      );
    }

    final p = _patient;
    final brand = Theme.of(context).extension<GSBrandExtension>() ??
        GSBrandExtension.godsway;
    final theme = Theme.of(context);

    final dobParsed = DateTime.tryParse(p.dateOfBirth);
    final formattedDob =
        dobParsed != null ? formatGhanaDate(dobParsed) : p.dateOfBirth;

    return ResponsiveScaffold(
      title: 'Patient Dossier',
      activeWorkspace: HealthCentreWorkspace.patients,
      onWorkspaceSelected: widget.onNavigate,
      showBack: true,
      onBack: widget.onBack,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(GSSpacing.md),
              children: [
                // Patient Summary Card
                Container(
                  padding: const EdgeInsets.all(GSSpacing.md),
                  decoration: BoxDecoration(
                    color: brand.cardSolid,
                    borderRadius: BorderRadius.circular(brand.cardRadius),
                    border: Border.all(color: brand.border),
                    boxShadow: brand.shadow,
                  ),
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
                            p.fullName,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: brand.text,
                            ),
                          ),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              OutlinedButton.icon(
                                onPressed: _showMyHealthPairingDialog,
                                icon: const Icon(Icons.qr_code_2_rounded,
                                    size: 16),
                                label: const Text(
                                  'Pair myHealth',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                style: OutlinedButton.styleFrom(
                                  visualDensity: VisualDensity.compact,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                ),
                              ),
                              OutlinedButton.icon(
                                onPressed: _previewPatientFolderPdf,
                                icon: const Icon(Icons.preview_outlined,
                                    size: 16),
                                label: const Text(
                                  'Preview PDF',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                style: FilledButton.styleFrom(
                                  visualDensity: VisualDensity.compact,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                ),
                              ),
                              FilledButton.icon(
                                onPressed: _savePatientFolderPdf,
                                icon: const Icon(Icons.save_alt_outlined,
                                    size: 16),
                                label: const Text('Save PDF',
                                    style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700)),
                                style: FilledButton.styleFrom(
                                  visualDensity: VisualDensity.compact,
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 6),
                                ),
                              ),
                              OutlinedButton.icon(
                                onPressed: _printPatientFolderPdf,
                                icon:
                                    const Icon(Icons.print_outlined, size: 16),
                                label: const Text('Print',
                                    style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700)),
                                style: OutlinedButton.styleFrom(
                                    visualDensity: VisualDensity.compact,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 6)),
                              ),
                              OutlinedButton.icon(
                                onPressed: _sharePatientFolderPdf,
                                icon:
                                    const Icon(Icons.share_outlined, size: 16),
                                label: const Text('Share',
                                    style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700)),
                                style: OutlinedButton.styleFrom(
                                    visualDensity: VisualDensity.compact,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 6)),
                              ),
                              IconButton(
                                icon: const Icon(Icons.edit_outlined, size: 18),
                                tooltip: 'Edit Patient Information',
                                onPressed: _editPatientDetails,
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: brand.background,
                                  borderRadius: BorderRadius.circular(4),
                                  border: Border.all(color: brand.border),
                                ),
                                child: Text(
                                  p.folderNumber,
                                  style: const TextStyle(
                                    fontFamily: 'monospace',
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: GSSpacing.sm),
                      Row(
                        children: [
                          Text(
                            '${p.formattedAge} • ${p.sex} • ${p.maritalStatus}',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: brand.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'DOB: $formattedDob • Locality: ${p.community ?? "Kpassa"}',
                        style: theme.textTheme.bodySmall
                            ?.copyWith(color: brand.muted),
                      ),
                      if (p.phone != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          'Phone: ${formatGhanaPhone(p.phone).isNotEmpty ? formatGhanaPhone(p.phone) : (p.phone ?? '—')}',
                          style: theme.textTheme.bodySmall
                              ?.copyWith(color: brand.muted),
                        ),
                      ],
                      if (p.nextOfKinName != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          'Next of Kin: ${p.nextOfKinName} (${p.nextOfKinRelationship ?? "NOK"})${p.nextOfKinPhone != null ? " • ${formatGhanaPhone(p.nextOfKinPhone).isNotEmpty ? formatGhanaPhone(p.nextOfKinPhone) : p.nextOfKinPhone}" : ""}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: brand.muted,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          if (p.sponsorType == 'NHIS')
                            StatBadge.insured(context)
                          else
                            StatBadge.nonInsured(context),
                          if (p.nhisNumber != null)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: brand.background,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                'NHIS (HIN): ${p.nhisNumber}',
                                style: const TextStyle(
                                    fontSize: 11, fontWeight: FontWeight.w600),
                              ),
                            ),
                          if (p.ghanaCard != null)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEFF6FF),
                                borderRadius: BorderRadius.circular(4),
                                border:
                                    Border.all(color: const Color(0xFFBFDBFE)),
                              ),
                              child: Text(
                                'Ghana Card: ${p.ghanaCard}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF1D4ED8),
                                ),
                              ),
                            ),
                          if (p.bloodGroup != null &&
                              p.bloodGroup!.trim().isNotEmpty)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFEF2F2),
                                borderRadius: BorderRadius.circular(4),
                                border:
                                    Border.all(color: const Color(0xFFFECACA)),
                              ),
                              child: Text(
                                'Blood Group: ${p.bloodGroup}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFFB91C1C),
                                ),
                              ),
                            ),
                          if (p.allergies != null)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFEE2E2),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                'Allergies: ${p.allergies}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF991B1B),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: GSSpacing.md),

                // Quick Action Launcher
                Text(
                  'LAUNCH CLINICAL & COMMUNITY SERVICE',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: brand.muted,
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: GSSpacing.sm),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton.icon(
                        onPressed: widget.onStartOpd,
                        icon: const Icon(Icons.medical_services_outlined,
                            size: 20),
                        label: const Text(
                          'Start OPD Encounter',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                    const SizedBox(height: GSSpacing.sm),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final useTwoColumns = constraints.maxWidth >= 420;
                        final actions = <Widget>[
                          if (p.sex == 'Female' &&
                              p.ageYears >= 10 &&
                              p.ageYears <= 49) ...[
                            _buildQuickActionButton(
                              context: context,
                              onPressed: widget.onStartAnc,
                              icon: Icons.pregnant_woman,
                              label: 'ANC Visit',
                              brand: brand,
                            ),
                            _buildQuickActionButton(
                              context: context,
                              onPressed: widget.onStartFp,
                              icon: Icons.favorite_border,
                              label: 'Family Planning',
                              brand: brand,
                            ),
                          ],
                          if (p.ageYears <= 5)
                            _buildQuickActionButton(
                              context: context,
                              onPressed: widget.onStartCwc,
                              icon: Icons.child_care,
                              label: 'CWC & Immunisation',
                              brand: brand,
                            ),
                          _buildQuickActionButton(
                            context: context,
                            onPressed: widget.onStartTb,
                            icon: Icons.health_and_safety_outlined,
                            label: 'TB Screening',
                            brand: brand,
                          ),
                          _buildQuickActionButton(
                            context: context,
                            onPressed: widget.onStartHiv ??
                                () => widget
                                    .onNavigate(HealthCentreWorkspace.hts),
                            icon: Icons.bloodtype_outlined,
                            label: 'HIV',
                            brand: brand,
                          ),
                          if (widget.onStartLab != null)
                            _buildQuickActionButton(
                              context: context,
                              onPressed: widget.onStartLab,
                              icon: Icons.biotech,
                              label: 'Laboratory Order',
                              brand: brand,
                            ),
                        ];

                        if (useTwoColumns) {
                          final rows = <Widget>[];
                          for (int i = 0; i < actions.length; i += 2) {
                            if (i + 1 < actions.length) {
                              rows.add(Row(
                                children: [
                                  Expanded(child: actions[i]),
                                  const SizedBox(width: GSSpacing.sm),
                                  Expanded(child: actions[i + 1]),
                                ],
                              ));
                            } else {
                              rows.add(Row(
                                children: [
                                  Expanded(child: actions[i]),
                                  const SizedBox(width: GSSpacing.sm),
                                  const Expanded(child: SizedBox.shrink()),
                                ],
                              ));
                            }
                            if (i + 2 < actions.length) {
                              rows.add(const SizedBox(height: GSSpacing.sm));
                            }
                          }
                          return Column(children: rows);
                        } else {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (int i = 0; i < actions.length; i++) ...[
                                actions[i],
                                if (i + 1 < actions.length)
                                  const SizedBox(height: GSSpacing.sm),
                              ],
                            ],
                          );
                        }
                      },
                    ),
                  ],
                ),
                const SizedBox(height: GSSpacing.lg),

                // Longitudinal History Section
                Text(
                  'CLINICAL ENCOUNTER HISTORY (${_encounters.length})',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: brand.muted,
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: GSSpacing.sm),

                if (_encounters.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(GSSpacing.lg),
                    decoration: BoxDecoration(
                      color: brand.cardSolid,
                      borderRadius: BorderRadius.circular(brand.cardRadius),
                      border: Border.all(color: brand.border),
                    ),
                    child: Center(
                      child: Text(
                        'No previous OPD encounters recorded for this patient.',
                        style: TextStyle(color: brand.muted),
                      ),
                    ),
                  )
                else
                  ..._encounters.map((e) => _encounterItem(context, e)),

                if (_ancVisits.isNotEmpty) ...[
                  const SizedBox(height: GSSpacing.md),
                  Text(
                    'MATERNAL ANC HISTORY (${_ancVisits.length})',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: brand.muted,
                      letterSpacing: 0.6,
                    ),
                  ),
                  const SizedBox(height: GSSpacing.sm),
                  ..._ancVisits.map((a) => _ancItem(context, a)),
                ],

                if (_patient.ageYears <= 5) ...[
                  const SizedBox(height: GSSpacing.lg),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'CHILD EPI IMMUNISATION RECORD (${_vaccines.length})',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: brand.muted,
                          letterSpacing: 0.6,
                        ),
                      ),
                      if (widget.onStartCwc != null)
                        TextButton.icon(
                          onPressed: widget.onStartCwc,
                          icon: const Icon(Icons.vaccines, size: 16),
                          label: const Text('Administer Vaccine',
                              style: TextStyle(fontSize: 12)),
                        ),
                    ],
                  ),
                  const SizedBox(height: GSSpacing.sm),
                  if (_vaccines.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(GSSpacing.lg),
                      decoration: BoxDecoration(
                        color: brand.cardSolid,
                        borderRadius: BorderRadius.circular(brand.cardRadius),
                        border: Border.all(color: brand.border),
                      ),
                      child: Center(
                        child: Text(
                          'No vaccines recorded yet for this child.',
                          style: TextStyle(color: brand.muted),
                        ),
                      ),
                    )
                  else
                    ..._vaccines.map((v) => _vaccineItem(context, v)),
                  const SizedBox(height: GSSpacing.md),
                  Text(
                    'ROUTINE GHANA EPI SCHEDULE COMPLIANCE',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: brand.muted,
                      letterSpacing: 0.6,
                    ),
                  ),
                  const SizedBox(height: GSSpacing.sm),
                  ..._buildChildScheduleCompliance(context),
                  const SizedBox(height: GSSpacing.md),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'CHILD WELFARE & GROWTH MONITORING (${_cwcRecords.length})',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: brand.muted,
                          letterSpacing: 0.6,
                        ),
                      ),
                      if (widget.onStartCwc != null)
                        TextButton.icon(
                          onPressed: widget.onStartCwc,
                          icon: const Icon(Icons.child_care, size: 16),
                          label: const Text('New CWC Check',
                              style: TextStyle(fontSize: 12)),
                        ),
                    ],
                  ),
                  const SizedBox(height: GSSpacing.sm),
                  if (_cwcRecords.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(GSSpacing.lg),
                      decoration: BoxDecoration(
                        color: brand.cardSolid,
                        borderRadius: BorderRadius.circular(brand.cardRadius),
                        border: Border.all(color: brand.border),
                      ),
                      child: Center(
                        child: Text(
                          'No CWC growth records saved yet for this child.',
                          style: TextStyle(color: brand.muted),
                        ),
                      ),
                    )
                  else ...[
                    ..._cwcRecords.map((c) => _cwcItem(context, c)),
                    if (_buildChildWhoGrowthChart(context) != null) ...[
                      const SizedBox(height: GSSpacing.md),
                      Text(
                        'WHO WEIGHT-FOR-LENGTH / HEIGHT GROWTH CHART',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: brand.muted,
                          letterSpacing: 0.6,
                        ),
                      ),
                      const SizedBox(height: GSSpacing.sm),
                      _buildChildWhoGrowthChart(context)!,
                    ],
                  ],
                ] else if (_patient.ageYears > 5 && _vaccines.isNotEmpty) ...[
                  ...(() {
                    final adultDoses = _vaccines.where((v) {
                      final c = v.vaccineCode.toUpperCase();
                      return c.contains('TD') ||
                          c.contains('TT') ||
                          c.contains('TETANUS') ||
                          c.contains('COVID') ||
                          c.contains('HEPB') ||
                          c.contains('YELLOW');
                    }).toList();
                    if (adultDoses.isEmpty) return const <Widget>[];
                    return [
                      const SizedBox(height: GSSpacing.md),
                      Text(
                        'ADULT / MATERNAL IMMUNISATION RECORD (${adultDoses.length})',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: brand.muted,
                          letterSpacing: 0.6,
                        ),
                      ),
                      const SizedBox(height: GSSpacing.sm),
                      ...adultDoses.map((v) => _vaccineItem(context, v)),
                    ];
                  })(),
                ],
                const SizedBox(height: GSSpacing.xl),
              ],
            ),
    );
  }

  Widget _encounterItem(BuildContext context, Encounter e) {
    final brand = Theme.of(context).extension<GSBrandExtension>() ??
        GSBrandExtension.godsway;

    return Container(
      margin: const EdgeInsets.only(bottom: GSSpacing.sm),
      padding: const EdgeInsets.all(GSSpacing.md),
      decoration: BoxDecoration(
        color: brand.cardSolid,
        borderRadius: BorderRadius.circular(brand.cardRadius),
        border: Border.all(
          color: e.isDraft ? const Color(0xFFF59E0B) : brand.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                e.startedAt.toIso8601String().substring(0, 10),
                style:
                    const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (e.isDraft) ...[
                    Container(
                      margin: const EdgeInsets.only(right: 6),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF3C7),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: const Color(0xFFF59E0B)),
                      ),
                      child: const Text(
                        'DRAFT',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF92400E),
                        ),
                      ),
                    ),
                  ],
                  StatBadge.status(context, e.outcome),
                ],
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Diagnosis: ${e.diagnosis} (${e.icd10Code ?? "Clinical"})',
            style: TextStyle(fontWeight: FontWeight.w700, color: brand.primary),
          ),
          const SizedBox(height: 2),
          Text(
            'Complaint: ${e.chiefComplaint}',
            style: TextStyle(fontSize: 12, color: brand.muted),
          ),
          const SizedBox(height: 4),
          Text(
            'Treatment: ${e.treatment}',
            style: TextStyle(fontSize: 12, color: brand.text),
          ),
          if (e.prescribedMedicines.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              'Medicines: ${e.prescribedMedicines.map((m) => "${m.medicineName} (${m.isDispensed ? "Dispensed" : "External"})").join(", ")}',
              style: TextStyle(fontSize: 11, color: brand.muted),
            ),
          ],
          if (e.outcome == 'REFERRED') ...[
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF3C7),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                'Referred to: ${e.referralDestination} • Reason: ${e.referralReason}',
                style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF92400E),
                    fontWeight: FontWeight.w600),
              ),
            ),
          ],
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (e.prescribedMedicines.isNotEmpty) ...[
                OutlinedButton.icon(
                  onPressed: () {
                    final fac = HealthCentreLocalStore.instance.currentFacility;
                    final facName = fac?.name ??
                        (fac?.isChps == true
                            ? 'CHPS Compound'
                            : 'Health Centre Level B1');
                    OpdReceiptDialog.show(
                      context,
                      patient: _patient,
                      medicines: e.prescribedMedicines,
                      facilityName: facName,
                      dispenserName: 'Community Health Officer',
                    );
                  },
                  icon: const Icon(Icons.receipt_long, size: 16),
                  label: const Text(
                    'Receipt',
                    style: TextStyle(fontSize: 12),
                  ),
                  style: OutlinedButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                ),
                const SizedBox(width: 8),
              ],
              OutlinedButton.icon(
                onPressed: () {
                  if (widget.onOpenEncounter != null) {
                    widget.onOpenEncounter!(e);
                  }
                },
                icon: const Icon(Icons.edit_note, size: 16),
                label: Text(
                  e.isDraft ? 'Resume Draft' : 'Reopen Encounter',
                  style: const TextStyle(fontSize: 12),
                ),
                style: OutlinedButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _ancItem(BuildContext context, AncVisit a) {
    final brand = Theme.of(context).extension<GSBrandExtension>() ??
        GSBrandExtension.godsway;

    return Container(
      margin: const EdgeInsets.only(bottom: GSSpacing.sm),
      padding: const EdgeInsets.all(GSSpacing.md),
      decoration: BoxDecoration(
        color: brand.cardSolid,
        borderRadius: BorderRadius.circular(brand.cardRadius),
        border: Border.all(color: brand.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'ANC Visit #${a.visitNumber} (${a.gestationalAgeWeeks} wks)',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              Text(a.visitDate.toIso8601String().substring(0, 10)),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'BP: ${a.systolic ?? "-"}/${a.diastolic ?? "-"} • Weight: ${a.weightKg ?? "-"}kg • Fundal: ${a.fundalHeightCm ?? "-"}cm',
            style: TextStyle(fontSize: 12, color: brand.primary),
          ),
          if (a.notes != null) ...[
            const SizedBox(height: 2),
            Text(a.notes!, style: TextStyle(fontSize: 12, color: brand.muted)),
          ],
        ],
      ),
    );
  }

  Widget _vaccineItem(BuildContext context, VaccineDose v) {
    final brand = Theme.of(context).extension<GSBrandExtension>() ??
        GSBrandExtension.godsway;

    return Container(
      margin: const EdgeInsets.only(bottom: GSSpacing.sm),
      padding: const EdgeInsets.all(GSSpacing.md),
      decoration: BoxDecoration(
        color: brand.cardSolid,
        borderRadius: BorderRadius.circular(brand.cardRadius),
        border: Border.all(color: brand.border),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                v.vaccineCode,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              Text(
                'Batch: ${v.batchNumber} • Dose #${v.doseNumber}',
                style: TextStyle(fontSize: 11, color: brand.muted),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(v.givenDate, style: const TextStyle(fontSize: 12)),
              StatBadge.status(context, 'VERIFIED PASS'),
            ],
          ),
        ],
      ),
    );
  }

  List<Widget> _buildChildScheduleCompliance(BuildContext context) {
    final dob = DateTime.tryParse(_patient.dateOfBirth);
    if (dob == null) {
      return const [Text('A valid date of birth is required.')];
    }
    final today = DateTime.now();
    final given = _vaccines.map((v) => v.vaccineCode).toSet();

    return VaccineType.values.map((vaccine) {
      final due = dob.add(Duration(days: vaccine.minAgeDays));
      final isGiven = given.contains(vaccine.code);
      final isMissed = !isGiven && due.isBefore(today);
      final color = isGiven
          ? const Color(0xFF166534)
          : isMissed
              ? const Color(0xFFB91C1C)
              : const Color(0xFF1D4ED8);
      final label = isGiven
          ? 'Given'
          : isMissed
              ? 'Missed — follow up required'
              : 'Upcoming';
      final dueFormatted = formatGhanaDate(due);
      return Card(
        margin: const EdgeInsets.only(bottom: 6),
        color: isGiven ? const Color(0xFFF0FDF4) : null,
        child: ListTile(
          dense: true,
          leading: Icon(
            isGiven
                ? Icons.check_circle
                : isMissed
                    ? Icons.warning_amber
                    : Icons.schedule,
            color: color,
          ),
          title: Text(
            vaccine.label,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
          ),
          subtitle:
              Text('Due: $dueFormatted', style: const TextStyle(fontSize: 12)),
          trailing: Text(
            label,
            style: TextStyle(
                color: color, fontWeight: FontWeight.w700, fontSize: 12),
          ),
        ),
      );
    }).toList();
  }

  Widget _cwcItem(BuildContext context, ChildHealthRecord c) {
    final brand = Theme.of(context).extension<GSBrandExtension>() ??
        GSBrandExtension.godsway;
    final visitDateStr = c.visitDate.toIso8601String().substring(0, 10);
    return Container(
      margin: const EdgeInsets.only(bottom: GSSpacing.sm),
      padding: const EdgeInsets.all(GSSpacing.md),
      decoration: BoxDecoration(
        color: brand.cardSolid,
        borderRadius: BorderRadius.circular(brand.cardRadius),
        border: Border.all(color: brand.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$visitDateStr • Weight: ${c.weightKg} kg • ${c.heightCm == null ? "Length/height unrecorded" : "${c.heightCm} cm"}',
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 13),
                ),
                if (c.growthZScore != null)
                  Text(
                    '${c.growthReference ?? "WHO Reference"} • z-score ${c.growthZScore!.toStringAsFixed(2)}',
                    style: TextStyle(fontSize: 12, color: brand.muted),
                  ),
                const SizedBox(height: 2),
                Text(
                  'Vit A: ${c.vitaminAGiven ? "Yes" : "No"} • Deworming: ${c.dewormingGiven ? "Yes" : "No"} • LLIN: ${c.llinVerified ? "Yes" : "No"}${c.muacCm != null ? " • MUAC: ${c.muacCm} cm" : ""}',
                  style: TextStyle(fontSize: 12, color: brand.muted),
                ),
                if (c.nextVisitDate != null)
                  Text(
                    'Next Visit: ${c.nextVisitDate}',
                    style: TextStyle(
                      fontSize: 12,
                      color: brand.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                if (c.developmentalNotes != null &&
                    c.developmentalNotes!.trim().isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    c.developmentalNotes!,
                    style: TextStyle(
                      fontSize: 11,
                      fontStyle: FontStyle.italic,
                      color: c.developmentalNotes!
                              .contains('Due vaccination not administered')
                          ? Colors.amber.shade900
                          : brand.text,
                    ),
                  ),
                ],
              ],
            ),
          ),
          _growthBadge(c.growthStatus),
        ],
      ),
    );
  }

  Widget _growthBadge(String status) {
    final (label, background, foreground) = switch (status) {
      'NORMAL' => (
          'WITHIN RANGE',
          const Color(0xFFDCFCE7),
          const Color(0xFF166534),
        ),
      'MAM' => ('MODERATE', const Color(0xFFFEF3C7), const Color(0xFF92400E)),
      'SAM' => ('SEVERE', const Color(0xFFFEE2E2), const Color(0xFFB91C1C)),
      _ => ('REVIEW', const Color(0xFFF1F5F9), const Color(0xFF475569)),
    };
    return StatBadge(label: label, color: background, textColor: foreground);
  }

  Widget? _buildChildWhoGrowthChart(BuildContext context) {
    if (_cwcRecords.isEmpty) return null;
    final latestWithHeight = _cwcRecords
        .where((c) => c.heightCm != null && c.heightCm! > 0)
        .firstOrNull;
    if (latestWithHeight == null) return null;

    final dob = DateTime.tryParse(_patient.dateOfBirth);
    if (dob == null) return null;

    final assessment = WhoGrowthCalculator.assess(
      sex: _patient.sex,
      dateOfBirth: dob,
      visitDate: latestWithHeight.visitDate,
      weightKg: latestWithHeight.weightKg,
      lengthOrHeightCm: latestWithHeight.heightCm!,
    );

    if (!assessment.isCalculated || assessment.reference == null) return null;

    return WhoGrowthChart(
      sex: _patient.sex,
      reference: assessment.reference!,
      measurementCm: latestWithHeight.heightCm!,
      weightKg: latestWithHeight.weightKg,
    );
  }

  Widget _buildQuickActionButton({
    required BuildContext context,
    required VoidCallback? onPressed,
    required IconData icon,
    required String label,
    required GSBrandExtension brand,
  }) {
    return SizedBox(
      height: 46,
      child: OutlinedButton.icon(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: brand.primary,
          side: BorderSide(color: brand.border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(brand.buttonRadius),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          alignment: Alignment.center,
        ),
        icon: Icon(icon, size: 18, color: brand.primary),
        label: Text(
          label,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }
}
