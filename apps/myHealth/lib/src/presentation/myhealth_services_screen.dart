import 'dart:convert';

import 'package:gs_mpi/gs_mpi.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/diary_entry.dart';
import '../models/health_record.dart';
import '../models/paired_destination.dart';
import '../services/myhealth_service.dart';
import '../theme/gs_brand.dart';
import '../theme/gs_spacing.dart';
import 'myhealth_diary_entry_screen.dart';
import 'myhealth_qr_scanner_screen.dart';
import 'myhealth_share_screen.dart';
import 'widgets/myhealth_ui.dart';

/// Representation of a HealthOS EMR healthcare facility actively connected.
class _ConnectedFacility {
  final String id;
  final String name;
  final String? facilityId;
  final String? contactHint;
  final String pairingType;
  final PairedDestination? destination;
  final List<HealthRecord> records;

  const _ConnectedFacility({
    required this.id,
    required this.name,
    this.facilityId,
    this.contactHint,
    this.pairingType = 'facility',
    this.destination,
    this.records = const [],
  });
}

class _ServiceCardSpec {
  final String id;
  final String title;
  final String subtitle;
  final IconData icon;

  const _ServiceCardSpec({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
  });
}

/// Services tab: Scalable Health & Wellness Services Grid + Inline HealthOS EMR
/// Facility Pairing (Scan QR or Enter Code right on the same screen).
class MyHealthServicesScreen extends StatefulWidget {
  final MyHealthService service;

  const MyHealthServicesScreen({super.key, required this.service});

  @override
  State<MyHealthServicesScreen> createState() => _MyHealthServicesScreenState();
}

class _MyHealthServicesScreenState extends State<MyHealthServicesScreen> {
  final _pairingCodeCtrl = TextEditingController();
  String? _pairingError;

  List<PairedDestination> _destinations = [];
  List<DiaryEntry> _diaryEntries = [];
  List<HealthRecord> _records = [];

  static const List<_ServiceCardSpec> _serviceCards = [
    _ServiceCardSpec(
      id: 'vitals',
      title: 'Vital Signs',
      subtitle: 'Blood pressure, pulse, blood sugar & temperature',
      icon: Icons.monitor_heart_outlined,
    ),
    _ServiceCardSpec(
      id: 'mental_wellbeing',
      title: 'Wellbeing & Mood',
      subtitle: 'Daily mood, energy & stress check-in',
      icon: Icons.sentiment_satisfied_alt_outlined,
    ),
    _ServiceCardSpec(
      id: 'symptoms',
      title: 'Symptoms & Notes',
      subtitle: 'Track symptoms, severity & duration',
      icon: Icons.healing_outlined,
    ),
    _ServiceCardSpec(
      id: 'activity_sleep',
      title: 'Activity & Sleep',
      subtitle: 'Sleep hours, rest quality & daily movement',
      icon: Icons.nightlight_round_outlined,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  @override
  void didUpdateWidget(covariant MyHealthServicesScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    _refresh();
  }

  @override
  void dispose() {
    _pairingCodeCtrl.dispose();
    super.dispose();
  }

  void _refresh() {
    if (!mounted) return;
    setState(() {
      _destinations = widget.service.getPairedDestinations();
      _diaryEntries = widget.service.getDiaryEntries();
      _records = widget.service.getRecords();
    });
  }

  List<_ConnectedFacility> _getConnectedFacilities() {
    final Map<String, _ConnectedFacility> facilityMap = {};

    // 1. Paired destinations from QR / code pairing
    for (final dest in _destinations) {
      final key = dest.facilityId ?? dest.facilityName;
      final matchedRecords = _records.where((r) {
        if (dest.facilityId != null && dest.facilityId!.isNotEmpty) {
          return r.provenance.sourceFacilityId == dest.facilityId;
        }
        return r.provenance.sourceFacilityId.contains(dest.facilityName) ||
            r.summary.contains(dest.facilityName);
      }).toList();

      facilityMap[key] = _ConnectedFacility(
        id: dest.id.value,
        name: dest.facilityName,
        facilityId: dest.facilityId,
        contactHint: dest.contactHint ?? dest.specialistName,
        pairingType: dest.pairingType,
        destination: dest,
        records: matchedRecords,
      );
    }

    // 2. Facilities from received HealthOS EMR clinical records
    for (final r in _records) {
      final facId = r.provenance.sourceFacilityId;
      if (facId.isNotEmpty && !facilityMap.containsKey(facId)) {
        final alreadyMatched = facilityMap.values.any(
          (f) => f.facilityId == facId,
        );
        if (!alreadyMatched) {
          final facName =
              (r.details['facilityName'] as String?)?.trim().isNotEmpty == true
              ? (r.details['facilityName'] as String).trim()
              : 'HealthOS EMR ($facId)';
          final recordsForFac = _records
              .where((rec) => rec.provenance.sourceFacilityId == facId)
              .toList();

          facilityMap[facId] = _ConnectedFacility(
            id: 'REC-$facId',
            name: facName,
            facilityId: facId,
            contactHint: 'Connected via HealthOS EMR',
            pairingType: 'facility',
            destination: null,
            records: recordsForFac,
          );
        }
      }
    }

    return facilityMap.values.toList();
  }

  Future<void> _openQrScanner() async {
    final scanned = await MyHealthQrScannerScreen.scan(
      context,
      title: 'Scan HealthOS EMR QR',
      instructions:
          'Point your camera at the pairing or encounter QR code shown in HealthOS EMR.',
    );
    if (scanned != null && scanned.trim().isNotEmpty && mounted) {
      _pairFromCode(scanned.trim());
    }
  }

  void _pairFromCode(String rawInput) {
    final code = rawInput.trim();
    if (code.isEmpty) {
      setState(() {
        _pairingError = 'Enter a HealthOS EMR pairing code or scan a QR code.';
      });
      return;
    }

    String cleanToken = code;
    String facilityName = 'HealthOS EMR Facility';
    String facilityId =
        'HOS-${code.hashCode.abs().toString().padLeft(4, '0').substring(0, 4)}';
    String? specialistName;
    String? contact = 'Paired via HealthOS EMR';
    String pairingType = 'facility';
    ProvenanceMetadata? exchangeProvenance;
    final List<HealthRecord> ingestedRecords = [];

    if (code.startsWith('{') && code.endsWith('}')) {
      try {
        final json = jsonDecode(code) as Map<String, dynamic>;
        final format = json['format'] as String?;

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
              fac['district'] as String? ??
              contact;
          specialistName =
              fac['specialistName'] as String? ?? fac['clinician'] as String?;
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
              json['contactHint'] as String? ??
              json['district'] as String? ??
              contact;
          specialistName = json['specialistName'] as String?;
        }

        pairingType = json['pairingType'] as String? ?? 'facility';
        cleanToken =
            json['token'] as String? ??
            json['pairingToken'] as String? ??
            (format ?? 'HOS-EXCHANGE');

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
            sourceAppName: 'HealthOS EMR',
            appVersion: json['appVersion'] as String? ?? '1.0.0',
            signature: json['signature'] as String?,
          );
        }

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
                  'Consultation at $facilityName';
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
              details['facilityName'] = facilityName;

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
          final encIdStr =
              json['encounterId'] as String? ??
              json['id'] as String? ??
              EntityId.generate('ENC').value;
          final encTitle =
              json['title'] as String? ?? 'Clinical Summary — $facilityName';
          final encSummary =
              json['clinicalSummary'] as String? ??
              json['summary'] as String? ??
              'Clinical visit';
          final dateStr =
              json['encounterDate'] as String? ?? json['date'] as String?;
          final encDate =
              (dateStr != null ? DateTime.tryParse(dateStr)?.toUtc() : null) ??
              DateTime.now().toUtc();

          final details = Map<String, dynamic>.from(
            json['details'] as Map? ?? {},
          );
          details['facilityName'] = facilityName;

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
      } catch (_) {
        // Fallback to code parsing
      }
    } else {
      // Parse structured short codes like HOS:FAC-ID:Facility Name or MYHEALTH:FAC-ID:Facility Name
      final normalized = code
          .replaceFirst(RegExp(r'^(MYHEALTH:|HOS:)', caseSensitive: false), '')
          .trim();
      final parts = normalized.split(':');
      if (parts.length >= 2) {
        facilityId = parts[0].trim();
        facilityName = parts.sublist(1).join(':').trim();
      } else if (normalized.isNotEmpty) {
        facilityId = normalized.toUpperCase();
        facilityName = 'HealthOS EMR ($facilityId)';
      }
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
    _pairingCodeCtrl.clear();
    setState(() => _pairingError = null);
    _refresh();

    final msg = ingestedRecords.isNotEmpty
        ? 'Paired with $facilityName and received ${ingestedRecords.length} record(s)!'
        : 'Paired with $facilityName!';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg)),
    );
  }

  Future<void> _openServiceCategory(String category) async {
    final added = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => MyHealthDiaryEntryScreen(
          service: widget.service,
          category: category,
        ),
      ),
    );
    if (added == true) {
      _refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brand = context.gsBrand;
    final connectedFacilities = _getConnectedFacilities();

    return RefreshIndicator(
      onRefresh: () async => _refresh(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          GSSpacing.phonePagePadding,
          GSSpacing.base,
          GSSpacing.phonePagePadding,
          GSSpacing.huge,
        ),
        children: [
          Text(
            'Services & Facility Pairing',
            style: theme.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w800,
              fontSize: 25,
              letterSpacing: -0.5,
              color: brand.text,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Access personal wellness services and pair directly with HealthOS EMR facilities.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: brand.muted,
              fontSize: 14.5,
            ),
          ),
          const SizedBox(height: GSSpacing.lg),

          // 1. Scalable 2-Column Health & Wellness Services Grid
          const MyHealthSectionHeader(
            title: 'Health & Wellness Services',
            subtitle: 'Tap a service below to log or check in',
          ),
          LayoutBuilder(
            builder: (context, constraints) {
              final twoCols = constraints.maxWidth >= 320;
              if (!twoCols) {
                return Column(
                  children: [
                    for (final spec in _serviceCards) ...[
                      _buildServiceGridCard(brand, spec),
                      const SizedBox(height: GSSpacing.sm),
                    ],
                  ],
                );
              }
              final rows = <Widget>[];
              for (var i = 0; i < _serviceCards.length; i += 2) {
                rows.add(
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _buildServiceGridCard(brand, _serviceCards[i]),
                      ),
                      const SizedBox(width: GSSpacing.sm),
                      Expanded(
                        child: i + 1 < _serviceCards.length
                            ? _buildServiceGridCard(brand, _serviceCards[i + 1])
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ),
                );
                if (i + 2 < _serviceCards.length) {
                  rows.add(const SizedBox(height: GSSpacing.sm));
                }
              }
              return Column(children: rows);
            },
          ),

          if (_diaryEntries.isNotEmpty) ...[
            const SizedBox(height: GSSpacing.md),
            Text(
              'Recent Check-ins (${_diaryEntries.length})',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13.5,
                color: brand.muted,
              ),
            ),
            const SizedBox(height: GSSpacing.xs),
            for (final entry in _diaryEntries.take(3))
              Padding(
                padding: const EdgeInsets.only(bottom: GSSpacing.xs),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: brand.cardSolid,
                    borderRadius: BorderRadius.circular(brand.cardRadius),
                    border: Border.all(color: brand.border),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        entry.category == 'vitals'
                            ? Icons.monitor_heart_outlined
                            : Icons.note_alt_outlined,
                        size: 20,
                        color: brand.accent,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              entry.systolicBp != null
                                  ? 'BP: ${entry.systolicBp}/${entry.diastolicBp} mmHg'
                                  : (entry.notes.isNotEmpty
                                        ? entry.notes
                                        : 'Mood: ${entry.mood}'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                                color: brand.text,
                              ),
                            ),
                            Text(
                              entry.timestamp.toLocal().toString().substring(
                                0,
                                16,
                              ),
                              style: TextStyle(
                                fontSize: 11,
                                color: brand.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],

          const SizedBox(height: GSSpacing.lg),

          // 2. Inline HealthOS EMR Facility Pairing & Connected Facilities
          MyHealthSectionHeader(
            title: 'Connected HealthOS EMR Facilities',
            subtitle: connectedFacilities.isEmpty
                ? 'Scan QR or enter a facility pairing code below'
                : '${connectedFacilities.length} HealthOS EMR facility connection(s) active',
          ),

          // Inline Pairing Box (always on the same screen — no separate Pairing Options page)
          Container(
            padding: const EdgeInsets.all(GSSpacing.base),
            decoration: BoxDecoration(
              color: brand.cardSolid,
              borderRadius: BorderRadius.circular(brand.cardRadius),
              border: Border.all(color: brand.border, width: 1.3),
              boxShadow: brand.shadow,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: brand.accentGlow,
                        borderRadius: BorderRadius.circular(brand.buttonRadius),
                      ),
                      child: Icon(
                        Icons.qr_code_scanner_rounded,
                        size: 22,
                        color: brand.accent,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Pair with HealthOS EMR',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15.5,
                              color: brand.text,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Scan the facility QR code or enter the pairing code from a CHPS Compound, Maternity Home, Health Centre, or Clinic.',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: brand.muted,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: GSSpacing.md),
                FilledButton.icon(
                  onPressed: _openQrScanner,
                  style: FilledButton.styleFrom(
                    backgroundColor: brand.accent,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 48),
                  ),
                  icon: const Icon(Icons.qr_code_scanner_rounded, size: 20),
                  label: const Text(
                    'Scan HealthOS EMR QR Code',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                  ),
                ),
                const SizedBox(height: GSSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _pairingCodeCtrl,
                        textInputAction: TextInputAction.done,
                        onSubmitted: _pairFromCode,
                        decoration: InputDecoration(
                          labelText: 'Enter Facility Pairing Code',
                          hintText: 'e.g. HOS:HC-001:Kpassa Health Centre',
                          prefixIcon: const Icon(Icons.link_rounded),
                          border: const OutlineInputBorder(),
                          suffixIcon: IconButton(
                            icon: const Icon(Icons.paste_rounded, size: 20),
                            tooltip: 'Paste code',
                            onPressed: () async {
                              final data = await Clipboard.getData(
                                Clipboard.kTextPlain,
                              );
                              if (data?.text != null && mounted) {
                                setState(() {
                                  _pairingCodeCtrl.text = data!.text!.trim();
                                  _pairingError = null;
                                });
                              }
                            },
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    FilledButton(
                      onPressed: () => _pairFromCode(_pairingCodeCtrl.text),
                      style: FilledButton.styleFrom(
                        backgroundColor: brand.primary,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(88, 54),
                      ),
                      child: const Text(
                        'Pair',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                if (_pairingError != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _pairingError!,
                    style: const TextStyle(
                      color: Colors.red,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: GSSpacing.md),

          // Connected Facilities List right on the same screen
          if (connectedFacilities.isEmpty)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: brand.cardSolid,
                borderRadius: BorderRadius.circular(brand.cardRadius),
                border: Border.all(color: brand.border),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.local_hospital_outlined,
                    size: 26,
                    color: brand.muted,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'No HealthOS EMR facilities paired yet. Scan a QR code or enter a pairing code above to see your connected facility here.',
                      style: TextStyle(
                        fontSize: 13,
                        color: brand.muted,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            ...connectedFacilities.map(
              (fac) => _buildConnectedFacilityCard(theme, brand, fac),
            ),
        ],
      ),
    );
  }

  Widget _buildServiceGridCard(GSBrandExtension brand, _ServiceCardSpec spec) {
    final count = _diaryEntries.where((e) => e.category == spec.id).length;
    return InkWell(
      onTap: () => _openServiceCategory(spec.id),
      borderRadius: BorderRadius.circular(brand.cardRadius),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: brand.cardSolid,
          borderRadius: BorderRadius.circular(brand.cardRadius),
          border: Border.all(color: brand.border, width: 1.2),
          boxShadow: brand.shadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: brand.accentGlow,
                    borderRadius: BorderRadius.circular(brand.buttonRadius + 4),
                  ),
                  child: Icon(spec.icon, size: 24, color: brand.accent),
                ),
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 14,
                  color: brand.muted,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              spec.title,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 15.5,
                color: brand.text,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              spec.subtitle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                color: brand.muted,
                height: 1.3,
              ),
            ),
            if (count > 0) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: brand.accentGlow,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$count logged',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: brand.accent,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildConnectedFacilityCard(
    ThemeData theme,
    GSBrandExtension brand,
    _ConnectedFacility fac,
  ) {
    final recordCount = fac.records.length;
    return Container(
      margin: const EdgeInsets.only(bottom: GSSpacing.base),
      padding: const EdgeInsets.all(GSSpacing.base),
      decoration: BoxDecoration(
        color: brand.cardSolid,
        borderRadius: BorderRadius.circular(brand.cardRadius),
        border: Border.all(color: brand.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: brand.accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(brand.buttonRadius),
                ),
                child: Icon(
                  Icons.local_hospital_outlined,
                  size: 24,
                  color: brand.accent,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            fac.name,
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                              color: brand.text,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.green.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: Colors.green.withValues(alpha: 0.3),
                            ),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.check_circle_rounded,
                                size: 12,
                                color: Colors.green,
                              ),
                              SizedBox(width: 4),
                              Text(
                                'HealthOS EMR',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.green,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      [
                        if (fac.facilityId != null &&
                            fac.facilityId!.isNotEmpty)
                          'ID: ${fac.facilityId}',
                        if (fac.contactHint != null &&
                            fac.contactHint!.isNotEmpty)
                          fac.contactHint!,
                      ].join(' • '),
                      style: TextStyle(fontSize: 13, color: brand.muted),
                    ),
                  ],
                ),
              ),
              if (fac.destination != null) ...[
                const SizedBox(width: 4),
                IconButton(
                  icon: const Icon(Icons.delete_outline, size: 20),
                  tooltip: 'Disconnect Facility',
                  onPressed: () {
                    widget.service.deletePairedDestination(fac.destination!.id);
                    _refresh();
                  },
                ),
              ],
            ],
          ),
          const SizedBox(height: GSSpacing.md),
          const Divider(height: 1),
          const SizedBox(height: GSSpacing.sm),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: brand.cardSolid,
              borderRadius: BorderRadius.circular(brand.buttonRadius),
              border: Border.all(color: brand.border.withValues(alpha: 0.6)),
            ),
            child: Row(
              children: [
                Icon(
                  recordCount > 0
                      ? Icons.folder_shared_outlined
                      : Icons.sync_rounded,
                  size: 18,
                  color: recordCount > 0 ? brand.accent : brand.muted,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    recordCount > 0
                        ? '$recordCount clinical record${recordCount == 1 ? '' : 's'} received from this HealthOS EMR facility'
                        : 'Paired with HealthOS EMR • Ready to exchange clinical summaries & records',
                    style: TextStyle(
                      fontSize: 12,
                      color: recordCount > 0 ? brand.text : brand.muted,
                      fontWeight: recordCount > 0
                          ? FontWeight.w700
                          : FontWeight.normal,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: GSSpacing.sm),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton.icon(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          MyHealthShareScreen(service: widget.service),
                    ),
                  );
                },
                icon: const Icon(Icons.share_outlined, size: 16),
                label: const Text('Share Records'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
