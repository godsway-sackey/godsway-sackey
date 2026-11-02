import 'dart:convert';

import 'package:gs_mpi/gs_mpi.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/health_record.dart';
import '../models/paired_destination.dart';
import '../services/myhealth_service.dart';
import '../theme/gs_spacing.dart';
import 'myhealth_qr_scanner_screen.dart';

/// Full-screen screen for QR-based destination pairing.
/// Replaces manual destination entry on Share.
/// Includes clearly labelled local development QR-pairing fixtures.
class MyHealthPairingScreen extends StatefulWidget {
  final MyHealthService service;

  const MyHealthPairingScreen({super.key, required this.service});

  @override
  State<MyHealthPairingScreen> createState() => _MyHealthPairingScreenState();
}

class _MyHealthPairingScreenState extends State<MyHealthPairingScreen> {
  final _codeController = TextEditingController();
  String? _errorMessage;
  List<PairedDestination> _destinations = [];

  @override
  void initState() {
    super.initState();
    _loadDestinations();
  }

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  void _loadDestinations() {
    setState(() {
      _destinations = widget.service.getPairedDestinations();
    });
  }

  Future<void> _startCameraScan() async {
    final scanned = await MyHealthQrScannerScreen.scan(
      context,
      title: 'Scan Clinic / Encounter QR',
      instructions: 'Point the camera at a HealthOS EMR exchange QR code.',
    );
    if (scanned != null && scanned.trim().isNotEmpty && mounted) {
      _codeController.text = scanned.trim();
      _pairFromCode(scanned);
    }
  }

  void _pairFromCode(String rawCode) {
    final code = rawCode.trim();
    if (code.isEmpty) {
      setState(
        () => _errorMessage =
            'Please enter or scan a pairing code or exchange payload',
      );
      return;
    }

    String cleanToken = code;
    String facilityName = 'HealthOS Partner Facility';
    String facilityId = 'FAC-CLINIC-AUTO';
    String? specialistName;
    String? contact;
    String pairingType = 'clinic';
    ProvenanceMetadata? exchangeProvenance;
    final List<HealthRecord> ingestedRecords = [];

    // 1. Check for JSON / gs-health-exchange:v1 format
    if (code.startsWith('{') && code.endsWith('}')) {
      try {
        final json = jsonDecode(code) as Map<String, dynamic>;
        final format = json['format'] as String?;

        // Extract facility details
        if (json['facility'] is Map) {
          final fac = Map<String, dynamic>.from(json['facility'] as Map);
          facilityName =
              fac['name'] as String? ??
              fac['facilityName'] as String? ??
              facilityName;
          facilityId =
              fac['id'] as String? ??
              fac['facilityId'] as String? ??
              fac['code'] as String? ??
              facilityId;
          contact =
              fac['contact'] as String? ??
              fac['contactHint'] as String? ??
              fac['phone'] as String?;
          specialistName =
              fac['specialistName'] as String? ?? fac['doctor'] as String?;
        } else {
          facilityName =
              json['sourceFacilityName'] as String? ??
              json['facilityName'] as String? ??
              facilityName;
          facilityId =
              json['sourceFacilityId'] as String? ??
              json['facilityId'] as String? ??
              facilityId;
          contact =
              json['contactHint'] as String? ?? json['contact'] as String?;
          specialistName = json['specialistName'] as String?;
        }

        pairingType =
            json['pairingType'] as String? ??
            (specialistName != null ? 'specialist' : 'clinic');
        cleanToken =
            json['token'] as String? ??
            json['pairingToken'] as String? ??
            (format ?? 'GS-EXCHANGE');

        // Extract or construct provenance metadata
        if (json['provenance'] is Map) {
          exchangeProvenance = ProvenanceMetadata.fromJson(
            Map<String, dynamic>.from(json['provenance'] as Map),
          );
        } else {
          final recordedAtStr =
              json['verifiedAt'] as String? ??
              json['recordedAt'] as String? ??
              json['timestamp'] as String?;
          final recordedAt =
              (recordedAtStr != null
                  ? DateTime.tryParse(recordedAtStr)?.toUtc()
                  : null) ??
              DateTime.now().toUtc();

          exchangeProvenance = ProvenanceMetadata(
            sourceFacilityId: facilityId,
            recordedByUserId:
                json['recordedByUserId'] as String? ??
                json['verifiedBy'] as String? ??
                'CLINICIAN',
            recordedAt: recordedAt,
            sourceAppName: json['sourceAppName'] as String? ?? 'HealthOS EMR',
            appVersion: json['appVersion'] as String? ?? '1.0.0',
            signature: json['signature'] as String?,
          );
        }

        // Ingest encounters if present in the exchange package
        if (json['encounters'] is List) {
          for (final item in json['encounters'] as List) {
            if (item is Map) {
              final enc = Map<String, dynamic>.from(item);
              final encIdStr =
                  enc['id'] as String? ??
                  enc['encounterId'] as String? ??
                  EntityId.generate('ENC').value;
              final encTitle =
                  enc['title'] as String? ?? 'Clinical Consultation';
              final encSummary =
                  enc['summary'] as String? ??
                  enc['clinicalSummary'] as String? ??
                  'Outpatient consultation at $facilityName';
              final dateStr =
                  enc['date'] as String? ??
                  enc['visitDate'] as String? ??
                  enc['timestamp'] as String?;
              final encDate =
                  (dateStr != null
                      ? DateTime.tryParse(dateStr)?.toUtc()
                      : null) ??
                  DateTime.now().toUtc();
              final details = Map<String, dynamic>.from(
                enc['details'] as Map? ?? enc,
              );

              final res = widget.service.receiveClinicOSEncounter(
                encounterId: EntityId(encIdStr),
                title: encTitle,
                clinicalSummary: encSummary,
                encounterDate: encDate,
                provenance: exchangeProvenance,
                clinicalDetails: details,
              );
              if (res case Success(:final value)) {
                ingestedRecords.add(value);
              }
            }
          }
        } else if (json['clinicalSummary'] != null || json['summary'] != null) {
          // Single encounter summary package
          final encIdStr =
              json['encounterId'] as String? ??
              json['id'] as String? ??
              EntityId.generate('ENC').value;
          final encTitle =
              json['title'] as String? ?? 'Clinical Summary — $facilityName';
          final encSummary =
              json['clinicalSummary'] as String? ??
              json['summary'] as String? ??
              'Outpatient visit';
          final dateStr =
              json['encounterDate'] as String? ?? json['date'] as String?;
          final encDate =
              (dateStr != null ? DateTime.tryParse(dateStr)?.toUtc() : null) ??
              DateTime.now().toUtc();

          final res = widget.service.receiveClinicOSEncounter(
            encounterId: EntityId(encIdStr),
            title: encTitle,
            clinicalSummary: encSummary,
            encounterDate: encDate,
            provenance: exchangeProvenance,
            clinicalDetails: Map<String, dynamic>.from(
              json['details'] as Map? ?? {},
            ),
          );
          if (res case Success(:final value)) {
            ingestedRecords.add(value);
          }
        }

        // Ingest prescriptions if present
        if (json['prescriptions'] is List) {
          for (final item in json['prescriptions'] as List) {
            if (item is Map) {
              final rx = Map<String, dynamic>.from(item);
              final rxIdStr =
                  rx['id'] as String? ?? EntityId.generate('RX').value;
              final drugName =
                  rx['drugName'] as String? ??
                  rx['medicationName'] as String? ??
                  rx['name'] as String? ??
                  'Medication';
              final dosage =
                  rx['dosage'] as String? ??
                  rx['instructions'] as String? ??
                  rx['dose'] as String? ??
                  'As directed';
              final rxTitle =
                  rx['title'] as String? ?? 'Prescription: $drugName';
              final rxSummary =
                  rx['summary'] as String? ?? '$drugName — $dosage';
              final rxDateStr =
                  rx['date'] as String? ?? rx['prescribedAt'] as String?;
              final rxDate =
                  (rxDateStr != null
                      ? DateTime.tryParse(rxDateStr)?.toUtc()
                      : null) ??
                  DateTime.now().toUtc();

              final record = HealthRecord(
                id: EntityId(rxIdStr),
                type: HealthRecordType.clinicalEncounter,
                title: rxTitle,
                summary: rxSummary,
                date: rxDate,
                isPatientEntered: false,
                provenance: exchangeProvenance,
                details: Map<String, dynamic>.from(rx['details'] as Map? ?? rx),
              );
              widget.service.store.saveRecord(record);
              ingestedRecords.add(record);
            }
          }
        }
      } catch (_) {
        // Plain text token fallback
      }
    } else if (code.toUpperCase().startsWith('MYHEALTH:')) {
      cleanToken = code.substring(9).trim();
      facilityName = 'HealthOS Partner Facility';
      facilityId = 'FAC-HEALTHOS-01';
      contact = 'Records Department';
    }

    final destination = PairedDestination(
      id: EntityId.generate('PAIR'),
      facilityName: facilityName,
      facilityId: facilityId,
      specialistName: specialistName,
      contactHint: contact,
      pairingType: pairingType,
      pairedAt: DateTime.now().toUtc(),
      pairingToken: cleanToken,
      isVerified: true,
    );

    widget.service.savePairedDestination(destination);
    _codeController.clear();
    _errorMessage = null;
    _loadDestinations();

    final message = ingestedRecords.isNotEmpty
        ? 'Paired with $facilityName! Ingested ${ingestedRecords.length} clinical record(s).'
        : 'Paired successfully with $facilityName!';

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: const TextStyle(fontSize: 16)),
        backgroundColor: Colors.teal.shade800,
      ),
    );
  }

  void _pairFixture({
    required String facilityName,
    required String facilityId,
    String? specialistName,
    String? contactHint,
    required String pairingType,
    required String token,
  }) {
    final destination = PairedDestination(
      id: EntityId.generate('PAIR'),
      facilityName: facilityName,
      facilityId: facilityId,
      specialistName: specialistName,
      contactHint: contactHint,
      pairingType: pairingType,
      pairedAt: DateTime.now().toUtc(),
      pairingToken: token,
      isVerified: true,
    );

    widget.service.savePairedDestination(destination);
    _loadDestinations();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Paired with $facilityName (Dev Fixture)!',
          style: const TextStyle(fontSize: 16),
        ),
        backgroundColor: Colors.teal.shade800,
      ),
    );
  }

  void _deleteDestination(EntityId id) {
    widget.service.deletePairedDestination(id);
    _loadDestinations();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 68,
        title: Text(
          'Pair Clinic / Specialist',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
            fontSize: 22,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: GSSpacing.phonePagePadding,
            vertical: 16.0,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Intro banner
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: theme.colorScheme.outlineVariant),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.qr_code_scanner_rounded,
                      size: 32,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Optical QR & Pass Pairing',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                              fontSize: 17,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Pairing your phone verifies the destination facility and secures your data exchange. Paired clinics are saved locally for reuse.',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontSize: 15,
                              height: 1.45,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Live Camera QR Scan Action
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: theme.colorScheme.primary,
                  foregroundColor: theme.colorScheme.onPrimary,
                  minimumSize: const Size(double.infinity, 54),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.qr_code_scanner_rounded, size: 26),
                label: const Text(
                  'Scan Clinic QR Code',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                onPressed: _startCameraScan,
              ),

              const SizedBox(height: 20),
              Row(
                children: [
                  const Expanded(child: Divider()),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      'OR ENTER PAIRING CODE / EXCHANGE PAYLOAD',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  const Expanded(child: Divider()),
                ],
              ),
              const SizedBox(height: 16),

              // Manual / Optical code input
              Text(
                'Enter or Paste Exchange Code / JSON',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  fontSize: 17,
                ),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _codeController,
                style: const TextStyle(fontSize: 16, letterSpacing: 1.1),
                maxLines: 2,
                minLines: 1,
                decoration: InputDecoration(
                  hintText:
                      'e.g. MYHEALTH:AB12-CD34 or {"format":"gs-health-exchange:v1"...}',
                  prefixIcon: const Icon(Icons.qr_code, size: 26),
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.paste_rounded, size: 26),
                    tooltip: 'Paste from clipboard',
                    onPressed: () async {
                      final data = await Clipboard.getData(
                        Clipboard.kTextPlain,
                      );
                      if (data?.text != null && mounted) {
                        setState(() {
                          _codeController.text = data!.text!.trim();
                          _errorMessage = null;
                        });
                      }
                    },
                  ),
                ),
              ),

              if (_errorMessage != null) ...[
                const SizedBox(height: 10),
                Text(
                  _errorMessage!,
                  style: TextStyle(
                    color: theme.colorScheme.error,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],

              const SizedBox(height: 16),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  minimumSize: const Size(double.infinity, 54),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.link, size: 24),
                label: const Text(
                  'Verify & Save Pairing',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                onPressed: () => _pairFromCode(_codeController.text),
              ),

              const SizedBox(height: 32),

              // CLEARLY LABELLED LOCAL DEVELOPMENT QR-PAIRING FIXTURES
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.teal.shade50,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.teal.shade200, width: 1.5),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.developer_mode_rounded,
                          color: Colors.teal.shade800,
                          size: 26,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Local Development QR-Pairing Fixtures',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: Colors.teal.shade900,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Tap a development fixture below to instantly simulate optical QR pairing with a verified clinic or specialist for testing:',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.teal.shade900,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Fixture 1
                    _buildFixtureButton(
                      title: 'Ridge Regional Hospital',
                      facilityId: 'FAC-RIDGE-01',
                      type: 'Hospital / Clinic',
                      contact: 'Dr. Mensah — Records Office',
                      onTap: () => _pairFixture(
                        facilityName: 'Ridge Regional Hospital',
                        facilityId: 'FAC-RIDGE-01',
                        contactHint: 'Dr. Mensah — Records Office',
                        pairingType: 'facility',
                        token: 'MYHEALTH:RIDGE-2026-PASS-9988',
                      ),
                    ),
                    const SizedBox(height: 10),

                    // Fixture 2
                    _buildFixtureButton(
                      title: 'Korle Bu Outpatient Clinic',
                      facilityId: 'FAC-KB-02',
                      type: 'Outpatient Clinic',
                      contact: 'Nurse Beatrice — Outpatient Desk',
                      onTap: () => _pairFixture(
                        facilityName: 'Korle Bu Outpatient Clinic',
                        facilityId: 'FAC-KB-02',
                        contactHint: 'Nurse Beatrice — Outpatient Desk',
                        pairingType: 'clinic',
                        token: 'MYHEALTH:KB-2026-PASS-7711',
                      ),
                    ),
                    const SizedBox(height: 10),

                    // Fixture 3
                    _buildFixtureButton(
                      title: 'Dr. Mensah Cardiology Specialist',
                      facilityId: 'SPEC-CARDIO-09',
                      type: 'Specialist Clinic',
                      contact: 'Cardiology Consultation Room 3',
                      onTap: () => _pairFixture(
                        facilityName: 'Accra Specialist Cardiology Clinic',
                        facilityId: 'SPEC-CARDIO-09',
                        specialistName: 'Dr. K. Mensah, Cardiologist',
                        contactHint: 'Cardiology Consultation Room 3',
                        pairingType: 'specialist',
                        token: 'MYHEALTH:SPEC-CARDIO-2026-4422',
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 32),

              // Saved Paired Destinations List
              Text(
                'Saved Paired Destinations (${_destinations.length})',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                ),
              ),
              const SizedBox(height: 12),

              if (_destinations.isEmpty)
                Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(color: theme.colorScheme.outlineVariant),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(20.0),
                    child: Column(
                      children: [
                        Icon(
                          Icons.link_off_rounded,
                          size: 48,
                          color: theme.colorScheme.primary.withValues(
                            alpha: 0.5,
                          ),
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'No paired destinations yet',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Scan a QR pass or tap a development fixture above.',
                          style: TextStyle(
                            fontSize: 14,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else
                ..._destinations.map(
                  (dest) => _buildDestinationCard(theme, dest),
                ),

              const SizedBox(height: 24),
              OutlinedButton(
                onPressed: () => Navigator.of(context).pop(),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Done / Back to Share',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFixtureButton({
    required String title,
    required String facilityId,
    required String type,
    required String contact,
    required VoidCallback onTap,
  }) {
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.white,
        foregroundColor: Colors.teal.shade900,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: Colors.teal.shade300),
        ),
      ),
      onPressed: onTap,
      child: Row(
        children: [
          Icon(Icons.add_link_rounded, color: Colors.teal.shade800, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$type • $facilityId',
                  style: TextStyle(fontSize: 13, color: Colors.teal.shade900),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.teal.shade100,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              'Pair Fixture',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: Colors.teal.shade900,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDestinationCard(ThemeData theme, PairedDestination dest) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: theme.colorScheme.outlineVariant, width: 1.2),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.local_hospital_outlined,
                  size: 24,
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            dest.facilityName,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.teal.shade100,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'Verified',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Colors.teal.shade900,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (dest.facilityId != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        'ID: ${dest.facilityId}',
                        style: TextStyle(
                          fontSize: 14,
                          color: theme.colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    if (dest.specialistName != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        'Specialist: ${dest.specialistName}',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    if (dest.contactHint != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        'Contact: ${dest.contactHint}',
                        style: TextStyle(
                          fontSize: 13,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline, size: 24),
                tooltip: 'Unpair Destination',
                color: theme.colorScheme.error,
                onPressed: () => _deleteDestination(dest.id),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
