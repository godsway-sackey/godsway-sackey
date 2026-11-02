import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../core/data/health_centre_local_store.dart';
import '../../../core/domain/facility.dart';
import '../../patients/domain/patient.dart';
import '../../opd/domain/encounter.dart';
import '../domain/myhealth_exchange_service.dart';

/// One-click dialog for bidirectional exchange between patient's myHealth app and HealthOS.
class MyHealthSyncDialog extends StatefulWidget {
  final Patient? currentPatient;
  final Encounter? currentEncounter;
  final ValueChanged<Patient>? onPatientImported;

  const MyHealthSyncDialog({
    super.key,
    this.currentPatient,
    this.currentEncounter,
    this.onPatientImported,
  });

  static Future<void> show(
    BuildContext context, {
    Patient? currentPatient,
    Encounter? currentEncounter,
    ValueChanged<Patient>? onPatientImported,
  }) {
    return showDialog<void>(
      context: context,
      builder: (ctx) => MyHealthSyncDialog(
        currentPatient: currentPatient,
        currentEncounter: currentEncounter,
        onPatientImported: onPatientImported,
      ),
    );
  }

  @override
  State<MyHealthSyncDialog> createState() => _MyHealthSyncDialogState();
}

class _MyHealthSyncDialogState extends State<MyHealthSyncDialog> with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final TextEditingController _importController = TextEditingController();
  bool _importing = false;
  String? _importMessage;
  bool _importSuccess = false;

  Facility? _facility;
  List<Patient> _patients = [];
  Patient? _selectedPatient;
  String? _exportJson;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.currentPatient != null ? 1 : 0,
    );
    _selectedPatient = widget.currentPatient;
    _loadContext();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _importController.dispose();
    super.dispose();
  }

  Future<void> _loadContext() async {
    final fac = await HealthCentreLocalStore.instance.facility.getFacility();
    final pList = await HealthCentreLocalStore.instance.patients.getPatients();
    if (mounted) {
      setState(() {
        _facility = fac;
        _patients = pList;
        if (_selectedPatient == null && pList.isNotEmpty) {
          _selectedPatient = pList.first;
        }
      });
      _generateExport();
    }
  }

  void _generateExport() {
    if (_selectedPatient == null || _facility == null) return;
    final bundle = MyHealthExchangeService.instance.createMyHealthExportBundle(
      facility: _facility!,
      patient: _selectedPatient!,
      encounter: widget.currentEncounter,
      clinicianName: 'Attending Clinician',
      nextAppointmentDate: DateTime.now().add(const Duration(days: 14)),
    );
    setState(() {
      _exportJson = jsonEncode(bundle);
    });
  }

  Future<void> _processImport() async {
    final text = _importController.text.trim();
    if (text.isEmpty) {
      setState(() {
        _importMessage = 'Please paste a myHealth QR code or JSON bundle payload.';
        _importSuccess = false;
      });
      return;
    }

    setState(() {
      _importing = true;
      _importMessage = null;
    });

    try {
      final result = await MyHealthExchangeService.instance.importPatientPayload(text);
      if (mounted) {
        setState(() {
          _importing = false;
          _importSuccess = true;
          _importMessage = result.message;
        });
        widget.onPatientImported?.call(result.patient);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _importing = false;
          _importSuccess = false;
          _importMessage = 'Import error: ${e.toString()}';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680, maxHeight: 720),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0D9488).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.sync_rounded, color: Color(0xFF0D9488), size: 28),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'myHealth ↔ HealthOS Exchange',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                        Text(
                          'Seamless patient check-in, 13-char MPI matching & visit summary sharing',
                          style: TextStyle(color: theme.hintColor, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TabBar(
                controller: _tabController,
                labelColor: const Color(0xFF0D9488),
                indicatorColor: const Color(0xFF0D9488),
                tabs: const [
                  Tab(icon: Icon(Icons.qr_code_scanner_rounded), text: 'Check-In / Import'),
                  Tab(icon: Icon(Icons.share_rounded), text: 'Share to myHealth'),
                ],
              ),
              const SizedBox(height: 16),
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildImportTab(theme),
                    _buildExportTab(theme),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildImportTab(ThemeData theme) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF0FDFA),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFF99F6E4)),
            ),
            child: const Row(
              children: [
                Icon(Icons.info_outline, color: Color(0xFF0F766E), size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Scan the patient\'s myHealth QR code or paste their exported .myhealth.json card. '
                    'HealthOS will register their 13-character Master Patient Index (MPI) and queue them for triage.',
                    style: TextStyle(color: Color(0xFF134E4A), fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _importController,
            maxLines: 6,
            decoration: const InputDecoration(
              labelText: 'myHealth QR / JSON Payload',
              hintText: 'Paste {"contract": "myhealth-share-token/v1", "patient": {...}} here...',
              border: OutlineInputBorder(),
              contentPadding: EdgeInsets.all(12),
            ),
          ),
          const SizedBox(height: 12),
          if (_importMessage != null) ...[
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: _importSuccess ? const Color(0xFFECFDF5) : const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: _importSuccess ? const Color(0xFFA7F3D0) : const Color(0xFFFECACA),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    _importSuccess ? Icons.check_circle : Icons.error_outline,
                    color: _importSuccess ? const Color(0xFF059669) : const Color(0xFFDC2626),
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _importMessage!,
                      style: TextStyle(
                        color: _importSuccess ? const Color(0xFF065F46) : const Color(0xFF991B1B),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF0D9488),
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            onPressed: _importing ? null : _processImport,
            icon: _importing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : const Icon(Icons.download_done_rounded),
            label: Text(_importing ? 'Importing Patient...' : 'Import into HealthOS & Queue'),
          ),
        ],
      ),
    );
  }

  Widget _buildExportTab(ThemeData theme) {
    if (_selectedPatient == null) {
      return const Center(child: Text('No patient selected.'));
    }

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Text('Select Patient:', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButton<Patient>(
                  isExpanded: true,
                  value: _selectedPatient,
                  items: _patients.map((p) {
                    return DropdownMenuItem(
                      value: p,
                      child: Text('${p.fullName} (${p.mpiId ?? p.folderNumber})'),
                    );
                  }).toList(),
                  onChanged: (p) {
                    setState(() => _selectedPatient = p);
                    _generateExport();
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (_exportJson != null) ...[
            Center(
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade300),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: QrImageView(
                  data: _exportJson!,
                  version: QrVersions.auto,
                  size: 200.0,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Center(
              child: Text(
                'Scan with myHealth app to import clinical continuity card',
                style: TextStyle(color: theme.hintColor, fontSize: 12),
              ),
            ),
            const SizedBox(height: 12),
            SelectableText(
              'Payload snippet: ${_exportJson!.substring(0, _exportJson!.length > 100 ? 100 : _exportJson!.length)}...',
              style: const TextStyle(fontFamily: 'monospace', fontSize: 10, color: Colors.grey),
            ),
          ],
        ],
      ),
    );
  }
}

