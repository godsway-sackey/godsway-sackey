import 'dart:convert';

import 'package:gs_mpi/gs_mpi.dart';
import 'package:flutter/material.dart';

import '../models/health_record.dart';
import '../services/myhealth_service.dart';
import '../theme/gs_brand.dart';
import 'myhealth_facilities_screen.dart';
import 'myhealth_qr_scanner_screen.dart';
import 'myhealth_share_screen.dart';

/// Personal Health Records Workspace (Bottom Navigation Tab 1).
///
/// Features:
/// - Categorized records: Clinical Visits, Diagnoses, Prescriptions, Labs, Immunisations, Maternal & Child, Referrals & Documents.
/// - Fast text search across title, summary, diagnosis, and facility provenance.
/// - Active profile filter (self or selected family member).
/// - Quick actions: "Connect Facility", "Receive Records", "Share Records".
/// - Detail modal for clinical records with observations and tamper metadata.
class MyHealthWorkspaceScreen extends StatefulWidget {
  final MyHealthService service;

  const MyHealthWorkspaceScreen({super.key, required this.service});

  @override
  State<MyHealthWorkspaceScreen> createState() => _MyHealthWorkspaceScreenState();
}

class _MyHealthWorkspaceScreenState extends State<MyHealthWorkspaceScreen> {
  String _selectedCategory = 'All';
  String _searchQuery = '';
  final _searchController = TextEditingController();
  final _receivePayloadController = TextEditingController();
  String? _receiveError;
  String? _receiveSuccess;

  List<HealthRecord> _records = [];

  static const List<String> _categories = [
    'All',
    'Clinical Visits',
    'Diagnoses & History',
    'Prescriptions',
    'Lab Results',
    'Immunisations',
    'Maternal & Child',
    'Referrals & Documents',
  ];

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _receivePayloadController.dispose();
    super.dispose();
  }

  void _refresh() {
    if (!mounted) return;
    setState(() {
      _records = widget.service.getRecords();
    });
  }

  void _openShareScreen() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MyHealthShareScreen(service: widget.service),
      ),
    ).then((_) => _refresh());
  }

  void _openFacilitiesScreen() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MyHealthFacilitiesScreen(service: widget.service),
      ),
    ).then((_) => _refresh());
  }

  void _showReceiveRecordsDialog() {
    _receivePayloadController.clear();
    setState(() {
      _receiveError = null;
      _receiveSuccess = null;
    });

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final brand = ctx.gsBrand;
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              decoration: BoxDecoration(
                color: brand.cardSolid,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.qr_code_scanner, color: brand.accent, size: 24),
                        const SizedBox(width: 10),
                        const Text(
                          'Receive Clinical Records',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                        ),
                        const Spacer(),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.of(ctx).pop(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Scan a clinical exchange QR code or paste a secure HealthOS exchange payload to import encounters, medications, or screening results.',
                      style: TextStyle(color: brand.muted, fontSize: 13, height: 1.4),
                    ),
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.camera_alt_outlined),
                      label: const Text('Scan Exchange QR Code'),
                      onPressed: () async {
                        final scanned = await MyHealthQrScannerScreen.scan(
                          context,
                          title: 'Scan Exchange QR',
                          instructions: 'Point camera at the HealthOS EMR transfer QR code.',
                        );
                        if (scanned != null && scanned.trim().isNotEmpty) {
                          _receivePayloadController.text = scanned.trim();
                          _processPayload(scanned.trim(), setModalState);
                        }
                      },
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _receivePayloadController,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        labelText: 'Or Paste Exchange JSON Payload',
                        hintText: '{"type": "healthos_clinical_exchange", ...}',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    if (_receiveError != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        _receiveError!,
                        style: TextStyle(color: Colors.red.shade700, fontSize: 13, fontWeight: FontWeight.w600),
                      ),
                    ],
                    if (_receiveSuccess != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        _receiveSuccess!,
                        style: TextStyle(color: Colors.green.shade700, fontSize: 13, fontWeight: FontWeight.w700),
                      ),
                    ],
                    const SizedBox(height: 18),
                    FilledButton(
                      onPressed: () {
                        final text = _receivePayloadController.text.trim();
                        if (text.isEmpty) {
                          setModalState(() => _receiveError = 'Please paste or scan a payload.');
                          return;
                        }
                        _processPayload(text, setModalState);
                      },
                      child: const Text('Import Records into Vault'),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _processPayload(String rawPayload, void Function(void Function()) setModalState) {
    try {
      final decoded = jsonDecode(rawPayload);
      if (decoded is! Map<String, dynamic>) {
        setModalState(() => _receiveError = 'Payload is not a valid JSON object.');
        return;
      }

      int imported = 0;
      final provenanceMap = decoded['provenance'] is Map<String, dynamic>
          ? decoded['provenance'] as Map<String, dynamic>
          : <String, dynamic>{
              'sourceFacilityId': decoded['facilityId'] ?? 'CLINIC-OFFLINE',
              'recordedByUserId': 'STAFF-AUTH',
              'recordedAt': DateTime.now().toUtc().toIso8601String(),
              'sourceAppName': 'HealthOS EMR',
            };

      final provenance = ProvenanceMetadata.fromJson(provenanceMap);

      // Check for clinical bundles or encounters
      if (decoded['encounters'] is List) {
        for (final enc in decoded['encounters']) {
          if (enc is Map<String, dynamic>) {
            final rec = HealthRecord(
              id: EntityId.generate('REC'),
              type: HealthRecordType.clinicalEncounter,
              title: enc['title'] ?? 'Clinical Encounter',
              summary: enc['summary'] ?? enc['notes'] ?? 'Encounter documented at facility.',
              date: enc['date'] != null ? DateTime.parse(enc['date']).toUtc() : DateTime.now().toUtc(),
              provenance: provenance,
              details: enc,
            );
            widget.service.store.saveRecord(rec);
            imported++;
          }
        }
      } else if (decoded['records'] is List) {
        for (final r in decoded['records']) {
          if (r is Map<String, dynamic>) {
            widget.service.store.saveRecord(HealthRecord.fromJson(r));
            imported++;
          }
        }
      } else {
        // Single encounter or record
        final rec = HealthRecord(
          id: EntityId.generate('REC'),
          type: HealthRecordType.clinicalEncounter,
          title: decoded['title'] ?? 'Clinical Encounter',
          summary: decoded['summary'] ?? 'Received clinical transfer bundle.',
          date: decoded['date'] != null ? DateTime.parse(decoded['date']).toUtc() : DateTime.now().toUtc(),
          provenance: provenance,
          details: decoded,
        );
        widget.service.store.saveRecord(rec);
        imported++;
      }

      setModalState(() {
        _receiveError = null;
        _receiveSuccess = 'Successfully imported $imported record(s) into your vault!';
      });
      _refresh();
    } catch (e) {
      setModalState(() => _receiveError = 'Invalid payload format: $e');
    }
  }

  void _showRecordDetailsDialog(HealthRecord record) {
    final date = record.date.toLocal();
    final dateStr = '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final brand = ctx.gsBrand;
        final theme = Theme.of(ctx);

        return Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: brand.cardSolid,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: brand.accent.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        record.type.label,
                        style: TextStyle(
                          color: brand.accent,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text(dateStr, style: TextStyle(color: brand.muted, fontSize: 13)),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  record.title,
                  style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 10),
                Text(
                  record.summary,
                  style: TextStyle(color: brand.text, fontSize: 14, height: 1.4),
                ),
                const SizedBox(height: 20),
                Divider(color: brand.border),
                const SizedBox(height: 10),
                Text(
                  'PROVENANCE & INTEGRITY',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: brand.muted,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Source: ${record.provenance.sourceFacilityId} • Recorded by ${record.provenance.recordedByUserId} (${record.provenance.sourceAppName})',
                  style: TextStyle(fontSize: 12, color: brand.muted),
                ),
                if (record.details.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text(
                    'CLINICAL DETAILS',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: brand.muted,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: brand.background,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: brand.border),
                    ),
                    child: Text(
                      const JsonEncoder.withIndent('  ').convert(record.details),
                      style: const TextStyle(fontFamily: 'monospace', fontSize: 11),
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Center(child: Text('Close')),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  bool _matchesCategory(HealthRecord r, String cat) {
    switch (cat) {
      case 'All':
        return true;
      case 'Clinical Visits':
        return r.type == HealthRecordType.clinicalEncounter;
      case 'Diagnoses & History':
        return r.type == HealthRecordType.diagnosis;
      case 'Prescriptions':
        return r.type == HealthRecordType.prescription;
      case 'Lab Results':
        return r.type == HealthRecordType.labResult;
      case 'Immunisations':
        return r.type == HealthRecordType.immunisation;
      case 'Maternal & Child':
        return r.type == HealthRecordType.maternalCare;
      case 'Referrals & Documents':
        return r.type == HealthRecordType.referral || r.type == HealthRecordType.document;
      default:
        return true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final brand = context.gsBrand;
    final isManagingDependant = widget.service.isManagingDependant;
    final activeDependant = widget.service.getActiveDependant();

    final filtered = _records.where((r) {
      if (!_matchesCategory(r, _selectedCategory)) return false;
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final matchesTitle = r.title.toLowerCase().contains(q);
        final matchesSummary = r.summary.toLowerCase().contains(q);
        final matchesFacility = r.provenance.sourceFacilityId.toLowerCase().contains(q);
        return matchesTitle || matchesSummary || matchesFacility;
      }
      return true;
    }).toList();

    return Scaffold(
      backgroundColor: brand.background,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Health Records'),
            if (isManagingDependant && activeDependant != null)
              Text(
                'Managing for: ${activeDependant.fullName}',
                style: TextStyle(fontSize: 11, color: brand.accent, fontWeight: FontWeight.w600),
              ),
          ],
        ),
        backgroundColor: brand.background,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.qr_code_scanner),
            tooltip: 'Receive records',
            onPressed: _showReceiveRecordsDialog,
          ),
          IconButton(
            icon: const Icon(Icons.share_outlined),
            tooltip: 'Share records',
            onPressed: _openShareScreen,
          ),
          IconButton(
            icon: const Icon(Icons.apartment_outlined),
            tooltip: 'Connected facilities',
            onPressed: _openFacilitiesScreen,
          ),
        ],
      ),
      body: Column(
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search diagnoses, medications, visits...',
                prefixIcon: const Icon(Icons.search, size: 20),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () {
                          setState(() {
                            _searchController.clear();
                            _searchQuery = '';
                          });
                        },
                      )
                    : null,
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onChanged: (v) => setState(() => _searchQuery = v.trim()),
            ),
          ),

          // Category Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Row(
              children: _categories.map((cat) {
                final isSel = _selectedCategory == cat;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    selected: isSel,
                    label: Text(cat),
                    onSelected: (val) => setState(() => _selectedCategory = cat),
                  ),
                );
              }).toList(),
            ),
          ),

          // Records List / Empty State
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.folder_outlined, size: 54, color: brand.muted),
                          const SizedBox(height: 16),
                          Text(
                            _searchQuery.isNotEmpty
                                ? 'No records match "$_searchQuery"'
                                : 'No records in $_selectedCategory',
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _records.isEmpty
                                ? 'When you receive records from a clinic or hospital, they will be organized here securely.'
                                : 'Try selecting "All" or a different category to view other records.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: brand.muted, fontSize: 13, height: 1.4),
                          ),
                          if (_records.isEmpty) ...[
                            const SizedBox(height: 20),
                            FilledButton.icon(
                              icon: const Icon(Icons.qr_code_scanner),
                              label: const Text('Receive Records'),
                              onPressed: _showReceiveRecordsDialog,
                            ),
                          ],
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: filtered.length,
                    itemBuilder: (context, i) {
                      final r = filtered[i];
                      final date = r.date.toLocal();
                      final dateStr = '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

                      IconData icon = Icons.assignment_outlined;
                      Color iconColor = brand.accent;
                      if (r.type == HealthRecordType.prescription) {
                        icon = Icons.medication_outlined;
                        iconColor = Colors.teal;
                      } else if (r.type == HealthRecordType.labResult) {
                        icon = Icons.science_outlined;
                        iconColor = Colors.indigo;
                      } else if (r.type == HealthRecordType.immunisation) {
                        icon = Icons.vaccines_outlined;
                        iconColor = Colors.purple;
                      } else if (r.type == HealthRecordType.maternalCare) {
                        icon = Icons.child_care_outlined;
                        iconColor = Colors.pink;
                      }

                      return Card(
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        margin: const EdgeInsets.only(bottom: 10),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () => _showRecordDetailsDialog(r),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                CircleAvatar(
                                  radius: 22,
                                  backgroundColor: iconColor.withValues(alpha: 0.12),
                                  child: Icon(icon, color: iconColor, size: 22),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: brand.background,
                                              borderRadius: BorderRadius.circular(6),
                                            ),
                                            child: Text(
                                              r.type.label,
                                              style: TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.w700,
                                                color: brand.muted,
                                              ),
                                            ),
                                          ),
                                          Text(
                                            dateStr,
                                            style: TextStyle(color: brand.muted, fontSize: 12),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        r.title,
                                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        r.summary,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(color: brand.muted, fontSize: 13, height: 1.3),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        'From: ${r.provenance.sourceFacilityId}',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: brand.accent,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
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
}
