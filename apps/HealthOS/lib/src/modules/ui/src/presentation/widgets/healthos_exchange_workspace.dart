import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:health_centre_app/gs_healthos_core.dart';
import 'package:qr_flutter/qr_flutter.dart';

/// Service-module based encrypted data exchange interface for frontline facilities
/// and myHealth inter-facility communication.
///
/// Implements high-level authenticated encryption (AES-256-GCM + HMAC-SHA256)
/// with a 6-digit exchange passcode. Allows frontline clinicians to select specific
/// service modules without exposing raw unencrypted clinical JSON on screen.
class HealthOsExchangeWorkspace extends StatefulWidget {
  final String facilityName;
  final String facilityId;
  final String district;
  final Map<String, int> moduleRecordCounts;
  final Future<String> Function({
    required Set<String> modules,
    required String passcode,
  }) onExportEncrypted;
  final Future<MergeSummary> Function({
    required String encryptedPayload,
    required String passcode,
  }) onImportEncrypted;
  final VoidCallback? onRefresh;

  const HealthOsExchangeWorkspace({
    super.key,
    required this.facilityName,
    required this.facilityId,
    required this.district,
    required this.moduleRecordCounts,
    required this.onExportEncrypted,
    required this.onImportEncrypted,
    this.onRefresh,
  });

  @override
  State<HealthOsExchangeWorkspace> createState() =>
      _HealthOsExchangeWorkspaceState();
}

class _HealthOsExchangeWorkspaceState extends State<HealthOsExchangeWorkspace> {
  int _selectedTabIndex = 0; // 0: Export / Share, 1: Import / Receive

  // Selected modules for export
  final Set<String> _selectedModules = {
    'patients',
    'opd',
    'vitals',
    'referrals',
    'audit',
  };

  late final TextEditingController _exportPasscodeController;
  final TextEditingController _importPayloadController =
      TextEditingController();
  final TextEditingController _importPasscodeController =
      TextEditingController();

  bool _isExporting = false;
  bool _isImporting = false;
  bool _obscureImportPasscode = true;

  String? _encryptedPackagePayload;
  int? _packageSizeBytes;
  String? _activeExportPasscode;
  MergeSummary? _lastMergeSummary;
  String? _importErrorMessage;

  @override
  void initState() {
    super.initState();
    _exportPasscodeController = TextEditingController(text: _generatePin());
  }

  @override
  void dispose() {
    _exportPasscodeController.dispose();
    _importPayloadController.dispose();
    _importPasscodeController.dispose();
    super.dispose();
  }

  String _generatePin() {
    final random = Random();
    return (100000 + random.nextInt(900000)).toString();
  }

  Future<void> _handleExport() async {
    if (_selectedModules.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select at least one service module to export.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final passcode = _exportPasscodeController.text.trim();
    if (passcode.length < 4) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Passcode must be at least 4 characters/digits.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isExporting = true;
      _encryptedPackagePayload = null;
    });

    try {
      final encrypted = await widget.onExportEncrypted(
        modules: Set<String>.from(_selectedModules),
        passcode: passcode,
      );

      if (!mounted) return;
      setState(() {
        _encryptedPackagePayload = encrypted;
        _packageSizeBytes = encrypted.length;
        _activeExportPasscode = passcode;
        _isExporting = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            '✓ Encrypted package created. Share with recipient alongside the 6-digit passcode.',
          ),
          backgroundColor: Color(0xFF1E7E34),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isExporting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to export package: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _handleImport() async {
    final payload = _importPayloadController.text.trim();
    final passcode = _importPasscodeController.text.trim();

    if (payload.isEmpty) {
      setState(() {
        _importErrorMessage = 'Please paste the encrypted package payload.';
      });
      return;
    }

    if (passcode.isEmpty) {
      setState(() {
        _importErrorMessage = 'Please enter the 6-digit exchange passcode.';
      });
      return;
    }

    setState(() {
      _isImporting = true;
      _importErrorMessage = null;
      _lastMergeSummary = null;
    });

    try {
      final summary = await widget.onImportEncrypted(
        encryptedPayload: payload,
        passcode: passcode,
      );

      if (!mounted) return;
      setState(() {
        _lastMergeSummary = summary;
        _isImporting = false;
        _importPayloadController.clear();
      });

      widget.onRefresh?.call();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '✓ Import complete: ${summary.patientsInserted} new patients, ${summary.patientsUpdated} updated, ${summary.encountersInserted} encounters added.',
          ),
          backgroundColor: const Color(0xFF1E7E34),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isImporting = false;
        _importErrorMessage =
            'Decryption failed: Incorrect passcode or invalid exchange payload. Please check the passcode and try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildFacilityHeader(colorScheme),
          const SizedBox(height: 16),
          _buildMyHealthPairingCard(colorScheme),
          const SizedBox(height: 16),
          _buildTabSelector(colorScheme),
          const SizedBox(height: 16),
          if (_selectedTabIndex == 0)
            _buildExportTab(colorScheme)
          else
            _buildImportTab(colorScheme),
        ],
      ),
    );
  }

  Widget _buildMyHealthPairingCard(ColorScheme colorScheme) {
    final pairingCode = 'HOS:${widget.facilityId}:${widget.facilityName}';
    final qrPayload = jsonEncode({
      'format': 'gs-health-exchange:v1',
      'type': 'facility_pairing',
      'facility': {
        'id': widget.facilityId,
        'name': widget.facilityName,
        'contact': 'HealthOS EMR (${widget.district})',
      },
      'provenance': {
        'sourceFacilityId': widget.facilityId,
        'recordedByUserId': 'HEALTHOS-EMR',
        'recordedAt': DateTime.now().toUtc().toIso8601String(),
        'signature': 'SIG-HOS-${widget.facilityId}',
      },
    });

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: colorScheme.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.qr_code_2_rounded,
                  color: colorScheme.primary,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Pair with Patient myHealth App',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Patients scan this QR code or enter the pairing code on their myHealth Services screen to connect with this HealthOS EMR facility.',
                      style: TextStyle(
                        fontSize: 12,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 16,
            runSpacing: 14,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: colorScheme.outlineVariant),
                ),
                child: QrImageView(
                  data: qrPayload,
                  version: QrVersions.auto,
                  size: 136,
                  backgroundColor: Colors.white,
                ),
              ),
               ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 220, maxWidth: 420),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'HEALTHOS EMR PAIRING CODE',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: colorScheme.onSurfaceVariant,
                        letterSpacing: 0.6,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerHighest.withValues(
                          alpha: 0.5,
                        ),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: colorScheme.outlineVariant),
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
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        OutlinedButton.icon(
                          onPressed: () {
                            Clipboard.setData(ClipboardData(text: pairingCode));
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'HealthOS EMR pairing code copied to clipboard!',
                                ),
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
                                  'HealthOS EMR QR payload copied to clipboard!',
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.qr_code_rounded, size: 16),
                          label: const Text('Copy QR Payload'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFacilityHeader(ColorScheme colorScheme) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: colorScheme.primaryContainer,
            foregroundColor: colorScheme.onPrimaryContainer,
            radius: 20,
            child: const Icon(Icons.share_location_rounded, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.facilityName,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Facility ID: ${widget.facilityId} • District: ${widget.district}',
                  style: TextStyle(
                    fontSize: 12,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFE8F5E9),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: const Color(0xFFA5D6A7)),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.lock_rounded, size: 12, color: Color(0xFF1E7E34)),
                SizedBox(width: 4),
                Text(
                  'AES-256',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E7E34),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabSelector(ColorScheme colorScheme) {
    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(10),
      ),
      padding: const EdgeInsets.all(4),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: () => setState(() => _selectedTabIndex = 0),
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: _selectedTabIndex == 0
                      ? colorScheme.surface
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: _selectedTabIndex == 0
                      ? [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.05),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.upload_rounded,
                      size: 18,
                      color: _selectedTabIndex == 0
                          ? colorScheme.primary
                          : colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Export / Share',
                      style: TextStyle(
                        fontWeight: _selectedTabIndex == 0
                            ? FontWeight.bold
                            : FontWeight.normal,
                        color: _selectedTabIndex == 0
                            ? colorScheme.primary
                            : colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: InkWell(
              onTap: () => setState(() => _selectedTabIndex = 1),
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: _selectedTabIndex == 1
                      ? colorScheme.surface
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: _selectedTabIndex == 1
                      ? [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.05),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.download_rounded,
                      size: 18,
                      color: _selectedTabIndex == 1
                          ? colorScheme.primary
                          : colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Import / Receive',
                      style: TextStyle(
                        fontWeight: _selectedTabIndex == 1
                            ? FontWeight.bold
                            : FontWeight.normal,
                        color: _selectedTabIndex == 1
                            ? colorScheme.primary
                            : colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExportTab(ColorScheme colorScheme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Information note
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFE3F2FD),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFBBDEFB)),
          ),
          child: const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.info_outline_rounded,
                  color: Color(0xFF1976D2), size: 20),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Select the clinical service modules you want to share. All records are securely packaged using authenticated encryption. Raw clinical JSON is never displayed or leaked.',
                  style: TextStyle(fontSize: 12.5, color: Color(0xFF0D47A1)),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Service Modules selection
        Text(
          'SERVICE MODULES TO INCLUDE',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: colorScheme.onSurfaceVariant,
            letterSpacing: 0.6,
          ),
        ),
        const SizedBox(height: 8),

        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: colorScheme.outlineVariant),
          ),
          child: Column(
            children: [
              _buildModuleTile(
                keyId: 'patients',
                title: 'Patient Demographics & MPI',
                subtitle:
                    'Universal person keys, Ghana Cards, NHIS, folders, phone & contacts',
                icon: Icons.person_search_rounded,
                count: widget.moduleRecordCounts['patients'] ?? 0,
              ),
              const Divider(height: 1),
              _buildModuleTile(
                keyId: 'opd',
                title: 'Outpatient Consultations (OPD)',
                subtitle:
                    'Clinical encounters, diagnoses (ICD-10/11), complaints, treatments',
                icon: Icons.medical_services_outlined,
                count: widget.moduleRecordCounts['opd'] ?? 0,
              ),
              const Divider(height: 1),
              _buildModuleTile(
                keyId: 'vitals',
                title: 'Vital Signs & Triage',
                subtitle:
                    'Blood pressure, pulse, temperature, SpO2, and blood glucose logs',
                icon: Icons.monitor_heart_outlined,
                count: widget.moduleRecordCounts['vitals'] ?? 0,
              ),
              const Divider(height: 1),
              _buildModuleTile(
                keyId: 'referrals',
                title: 'Clinical Referrals & Transfers',
                subtitle:
                    'Outbound facility referrals, destination, priority, and reason',
                icon: Icons.alt_route_rounded,
                count: widget.moduleRecordCounts['referrals'] ?? 0,
              ),
              const Divider(height: 1),
              _buildModuleTile(
                keyId: 'audit',
                title: 'Audit Log & Provenance',
                subtitle:
                    'Chain-of-custody audit entries verifying timestamps and workers',
                icon: Icons.history_edu_rounded,
                count: widget.moduleRecordCounts['audit'] ?? 0,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // 6-digit Passcode Card
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: colorScheme.outlineVariant),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.key_rounded,
                        size: 18, color: Color(0xFF1E7E34)),
                    const SizedBox(width: 8),
                    Text(
                      '6-DIGIT EXCHANGE PASSCODE',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _exportPasscodeController,
                        keyboardType: TextInputType.number,
                        maxLength: 12,
                        decoration: InputDecoration(
                          hintText: 'e.g. 482910',
                          counterText: '',
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          prefixIcon: const Icon(Icons.pin_rounded, size: 18),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 44),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      onPressed: () {
                        setState(() {
                          _exportPasscodeController.text = _generatePin();
                        });
                      },
                      icon: const Icon(Icons.refresh_rounded, size: 16),
                      label: const Text('Random PIN'),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'The recipient facility must enter this exact passcode to unlock the data.',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Export button
        SizedBox(
          height: 48,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1E7E34),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: _isExporting ? null : _handleExport,
            icon: _isExporting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.enhanced_encryption_rounded),
            label: Text(
              _isExporting
                  ? 'Encrypting Bundle...'
                  : 'Prepare Encrypted Exchange Package',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Result Card (when package is ready)
        if (_encryptedPackagePayload != null)
          _buildExportResultCard(colorScheme),
      ],
    );
  }

  Widget _buildModuleTile({
    required String keyId,
    required String title,
    required String subtitle,
    required IconData icon,
    required int count,
  }) {
    final isSelected = _selectedModules.contains(keyId);
    return CheckboxListTile(
      value: isSelected,
      onChanged: (val) {
        setState(() {
          if (val == true) {
            _selectedModules.add(keyId);
          } else {
            _selectedModules.remove(keyId);
          }
        });
      },
      secondary: Icon(icon, color: isSelected ? const Color(0xFF1E7E34) : null),
      title: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.normal,
                fontSize: 14,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: isSelected ? const Color(0xFFE8F5E9) : Colors.grey.shade200,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '$count records',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: isSelected
                    ? const Color(0xFF1E7E34)
                    : Colors.grey.shade700,
              ),
            ),
          ),
        ],
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(fontSize: 11.5),
      ),
      controlAffinity: ListTileControlAffinity.leading,
    );
  }

  Widget _buildExportResultCard(ColorScheme colorScheme) {
    final sizeKb = ((_packageSizeBytes ?? 0) / 1024).toStringAsFixed(1);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F8E9),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFC8E6C9), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.check_circle_rounded,
                  color: Color(0xFF1E7E34), size: 22),
              SizedBox(width: 8),
              Text(
                'Encrypted Package Ready to Share',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: Color(0xFF1E7E34),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFA5D6A7)),
            ),
            child: Row(
              children: [
                const Icon(Icons.password_rounded,
                    color: Color(0xFF2E7D32), size: 18),
                const SizedBox(width: 8),
                Text(
                  'Unlock Passcode: ${_activeExportPasscode ?? ''}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontFamily: 'monospace',
                    fontSize: 14,
                    color: Color(0xFF1B5E20),
                  ),
                ),
                const Spacer(),
                IconButton(
                  tooltip: 'Copy Passcode',
                  icon: const Icon(Icons.copy_rounded, size: 16),
                  onPressed: () {
                    Clipboard.setData(
                      ClipboardData(text: _activeExportPasscode ?? ''),
                    );
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Passcode copied to clipboard!'),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Package Size: $sizeKb KB • Authenticated AES-256-GCM Envelope',
            style: TextStyle(fontSize: 11.5, color: Colors.grey.shade700),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1E7E34),
                    foregroundColor: Colors.white,
                    minimumSize: const Size(0, 44),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onPressed: () {
                    Clipboard.setData(
                      ClipboardData(text: _encryptedPackagePayload ?? ''),
                    );
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Encrypted package copied! Share with recipient alongside the passcode.',
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.copy_all_rounded, size: 18),
                  label: const Text('Copy Encrypted Package'),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 44),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                onPressed: () {
                  setState(() => _encryptedPackagePayload = null);
                },
                child: const Text('Clear'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildImportTab(ColorScheme colorScheme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Information note
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFF3E5F5),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFE1BEE7)),
          ),
          child: const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.security_update_good_rounded,
                  color: Color(0xFF7B1FA2), size: 20),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Paste an encrypted exchange envelope received from another HealthOS facility. The data will be safely decrypted using the 6-digit passcode and merged without creating duplicates.',
                  style: TextStyle(fontSize: 12.5, color: Color(0xFF4A148C)),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Error Banner
        if (_importErrorMessage != null) ...[
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFFEBEE),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFFFCDD2)),
            ),
            child: Row(
              children: [
                const Icon(Icons.error_outline_rounded,
                    color: Colors.red, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _importErrorMessage!,
                    style: const TextStyle(fontSize: 12, color: Colors.red),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],

        // Success Summary Banner
        if (_lastMergeSummary != null) ...[
          _buildMergeSummaryCard(),
          const SizedBox(height: 16),
        ],

        // Encrypted Payload field
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'ENCRYPTED PACKAGE PAYLOAD',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: colorScheme.onSurfaceVariant,
                letterSpacing: 0.6,
              ),
            ),
            TextButton.icon(
              onPressed: () async {
                final data = await Clipboard.getData(Clipboard.kTextPlain);
                if (data?.text != null && data!.text!.isNotEmpty) {
                  setState(() {
                    _importPayloadController.text = data.text!;
                    _importErrorMessage = null;
                  });
                }
              },
              icon: const Icon(Icons.paste_rounded, size: 14),
              label: const Text('Paste from Clipboard',
                  style: TextStyle(fontSize: 11)),
            ),
          ],
        ),
        const SizedBox(height: 6),
        TextField(
          controller: _importPayloadController,
          maxLines: 4,
          style: const TextStyle(fontFamily: 'monospace', fontSize: 11),
          decoration: InputDecoration(
            hintText: 'Paste encrypted exchange package here...',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
            contentPadding: const EdgeInsets.all(12),
          ),
        ),
        const SizedBox(height: 16),

        // 6-digit Passcode field
        Text(
          '6-DIGIT PASSCODE',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: colorScheme.onSurfaceVariant,
            letterSpacing: 0.6,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: _importPasscodeController,
          keyboardType: TextInputType.number,
          obscureText: _obscureImportPasscode,
          maxLength: 12,
          decoration: InputDecoration(
            hintText: 'Enter agreed 6-digit passcode',
            counterText: '',
            prefixIcon: const Icon(Icons.key_rounded, size: 18),
            suffixIcon: IconButton(
              icon: Icon(
                _obscureImportPasscode
                    ? Icons.visibility_rounded
                    : Icons.visibility_off_rounded,
                size: 18,
              ),
              onPressed: () {
                setState(() {
                  _obscureImportPasscode = !_obscureImportPasscode;
                });
              },
            ),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
          ),
        ),
        const SizedBox(height: 18),

        // Merge button
        SizedBox(
          height: 48,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: colorScheme.primary,
              foregroundColor: colorScheme.onPrimary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: _isImporting ? null : _handleImport,
            icon: _isImporting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.merge_type_rounded),
            label: Text(
              _isImporting
                  ? 'Decrypting & Merging...'
                  : 'Decrypt & Merge Records',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMergeSummaryCard() {
    final summary = _lastMergeSummary!;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFE8F5E9),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFA5D6A7), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.check_circle_rounded,
                  color: Color(0xFF1E7E34), size: 22),
              SizedBox(width: 8),
              Text(
                'Records Successfully Merged & Deduplicated',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: Color(0xFF1E7E34),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _buildStatChip(
                'Patients Added',
                '${summary.patientsInserted}',
                const Color(0xFF1B5E20),
              ),
              const SizedBox(width: 8),
              _buildStatChip(
                'Patients Reconciled',
                '${summary.patientsUpdated}',
                const Color(0xFF2E7D32),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _buildStatChip(
                'Encounters Added',
                '${summary.encountersInserted}',
                const Color(0xFF0D47A1),
              ),
              const SizedBox(width: 8),
              _buildStatChip(
                'Duplicates Skipped',
                '${summary.encountersSkipped}',
                Colors.grey.shade700,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatChip(String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 18,
                color: color,
              ),
            ),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                color: Colors.grey.shade700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
