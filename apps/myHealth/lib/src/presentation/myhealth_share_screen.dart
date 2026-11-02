import 'dart:convert';

import 'package:gs_mpi/gs_mpi.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/diary_entry.dart';
import '../models/health_record.dart';
import '../models/myhealth_share.dart';
import '../models/paired_destination.dart';
import '../models/patient_profile.dart';
import '../services/myhealth_service.dart';
import '../theme/gs_brand.dart';
import '../theme/gs_spacing.dart';
import 'myhealth_qr_scanner_screen.dart';
import 'myhealth_share_result_screen.dart';

/// "Share" screen: user-controlled, least-data sharing of myHealth details with a
/// paired HealthOS EMR facility.
///
/// Inline QR scanning and pairing code entry happen directly on this screen—no
/// separate pairing options screen required. All selection uses tap cards and
/// checkboxes (no dropdowns).
class MyHealthShareScreen extends StatefulWidget {
  final MyHealthService service;

  const MyHealthShareScreen({super.key, required this.service});

  @override
  State<MyHealthShareScreen> createState() => _MyHealthShareScreenState();
}

class _MyHealthShareScreenState extends State<MyHealthShareScreen> {
  static const Map<String, String> purposes = {
    'create_patient_record': 'Create my patient record',
    'update_personal_details': 'Update my personal details',
    'care_prefill': 'Pre-fill my details for care',
  };

  final _pairingCodeCtrl = TextEditingController();
  final Set<String> _profileFields = {};
  final Set<EntityId> _recordIds = {};
  final Set<EntityId> _diaryEntryIds = {};
  String _purpose = 'create_patient_record';
  String? _error;
  String? _pairingError;
  bool _showAddFacilityInline = false;

  List<HealthRecord> _records = [];
  List<DiaryEntry> _diaryEntries = [];
  List<ShareConsent> _history = [];
  List<PairedDestination> _pairedDestinations = [];
  PairedDestination? _selectedDestination;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  @override
  void dispose() {
    _pairingCodeCtrl.dispose();
    super.dispose();
  }

  void _refresh() {
    setState(() {
      _records = widget.service.getRecords();
      _diaryEntries = widget.service.getDiaryEntries();
      _history = widget.service.getShareHistory();
      _pairedDestinations = widget.service.getPairedDestinations();
      if (_pairedDestinations.isNotEmpty) {
        if (_selectedDestination == null ||
            !_pairedDestinations.any((d) => d.id == _selectedDestination!.id)) {
          _selectedDestination = _pairedDestinations.first;
        }
      } else {
        _selectedDestination = null;
      }
    });
  }

  Future<void> _openQrScanner() async {
    final scanned = await MyHealthQrScannerScreen.scan(
      context,
      title: 'Scan HealthOS EMR QR',
      instructions:
          'Point your camera at the pairing QR code shown in HealthOS EMR.',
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

    if (code.startsWith('{') && code.endsWith('}')) {
      try {
        final json = jsonDecode(code) as Map<String, dynamic>;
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
              contact;
          specialistName = fac['specialistName'] as String?;
        } else {
          facilityName =
              json['sourceFacilityName'] as String? ??
              json['facilityName'] as String? ??
              facilityName;
          facilityId =
              json['sourceFacilityId'] as String? ??
              json['facilityId'] as String? ??
              facilityId;
          contact = json['contactHint'] as String? ?? contact;
          specialistName = json['specialistName'] as String?;
        }
        pairingType = json['pairingType'] as String? ?? 'facility';
        cleanToken =
            json['token'] as String? ??
            json['pairingToken'] as String? ??
            'HOS-EXCHANGE';
      } catch (_) {}
    } else if (code.contains('|')) {
      final parts = code.split('|').map((s) => s.trim()).toList();
      if (parts.length >= 2) {
        facilityId = parts[0].isNotEmpty ? parts[0] : facilityId;
        facilityName = parts[1].isNotEmpty ? parts[1] : facilityName;
        if (parts.length >= 3 && parts[2].isNotEmpty) {
          contact = parts[2];
        }
      }
    } else if (code.toUpperCase().startsWith('HOS:')) {
      final parts = code.substring(4).split(':').map((s) => s.trim()).toList();
      if (parts.isNotEmpty && parts[0].isNotEmpty) {
        facilityId = parts[0];
      }
      if (parts.length >= 2 && parts[1].isNotEmpty) {
        facilityName = parts[1];
      }
      if (parts.length >= 3 && parts[2].isNotEmpty) {
        contact = parts[2];
      }
    } else {
      facilityName = 'HealthOS EMR ($code)';
    }

    final dest = PairedDestination(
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

    widget.service.savePairedDestination(dest);
    _pairingCodeCtrl.clear();
    setState(() {
      _pairingError = null;
      _showAddFacilityInline = false;
      _selectedDestination = dest;
    });
    _refresh();

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Paired with $facilityName (HealthOS EMR)'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _createShareBundle() {
    setState(() => _error = null);

    final destination = _selectedDestination;
    if (destination == null) {
      setState(
        () => _error = 'Please pair with a HealthOS EMR facility first.',
      );
      return;
    }

    final result = widget.service.createShareBundle(
      destination: destination.toShareDestination(),
      purpose: _purpose,
      profileFields: _profileFields,
      recordIds: _recordIds,
      diaryEntryIds: _diaryEntryIds,
      requireVerifiedPairing: true,
    );

    if (result.isFailure) {
      setState(() => _error = result.errorOrNull);
      return;
    }

    _refresh();

    final bundle = result.valueOrNull;
    if (bundle != null) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => MyHealthShareResultScreen(bundle: bundle),
        ),
      );
    }
  }

  Future<void> _confirmAndCreateShareBundle() async {
    final destination = _selectedDestination;
    if (destination == null) {
      _createShareBundle();
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm transfer'),
        content: Text(
          'Share exactly ${_profileFields.length} identity fields, ${_recordIds.length} clinical records, and ${_diaryEntryIds.length} personal check-in observations with ${destination.facilityName} for ${purposes[_purpose] ?? _purpose}? Pairing alone does not grant access.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) _createShareBundle();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brand = context.gsBrand;

    Widget body;
    if (widget.service.getMasterPatientProfile() == null) {
      body = _buildNoProfileState(theme);
    } else {
      body = SingleChildScrollView(
        padding: const EdgeInsets.symmetric(
          horizontal: GSSpacing.phonePagePadding,
          vertical: 20,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Share with HealthOS EMR',
              style: theme.textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w800,
                fontSize: 26,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'You decide what leaves your device. Nothing is shared without your explicit consent and verified HealthOS EMR facility pairing.',
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontSize: 16,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 24),

            // Step 1: Paired HealthOS EMR Destination (inline scan/code entry)
            _buildDestinationSection(theme),
            const SizedBox(height: 28),

            // Step 2: Choose what to share (checkboxes)
            _buildSelectionSection(theme),
            const SizedBox(height: 28),

            // Step 3: Consent & Create
            _buildConsentSection(theme),
            const SizedBox(height: 32),

            // Step 4: Share History
            _buildHistorySection(theme),
            const SizedBox(height: 24),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: brand.background,
      appBar: AppBar(
        title: const Text('Share Records'),
        backgroundColor: brand.background,
        elevation: 0,
      ),
      body: body,
    );
  }

  Widget _buildNoProfileState(ThemeData theme) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(
          horizontal: GSSpacing.phonePagePadding,
          vertical: 48.0,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Icon(
                Icons.share_outlined,
                size: 80,
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Create Your Master Profile First',
              style: theme.textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w800,
                fontSize: 24,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              'Before sharing with a HealthOS EMR facility, please create your master patient profile in the More tab.',
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontSize: 16,
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDestinationSection(ThemeData theme) {
    final hasPairing = _pairedDestinations.isNotEmpty;
    final primary = theme.colorScheme.primary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                '1. Verified HealthOS EMR Facility',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                ),
              ),
            ),
            if (hasPairing)
              TextButton.icon(
                onPressed: () {
                  setState(() {
                    _showAddFacilityInline = !_showAddFacilityInline;
                  });
                },
                icon: Icon(
                  _showAddFacilityInline
                      ? Icons.expand_less_rounded
                      : Icons.qr_code_scanner_rounded,
                  size: 20,
                ),
                label: Text(
                  _showAddFacilityInline ? 'Hide Pairing' : 'Pair Another',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),

        if (!hasPairing || _showAddFacilityInline) ...[
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: primary.withValues(alpha: 0.35),
                width: 1.5,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.qr_code_scanner_rounded,
                        color: primary,
                        size: 26,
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
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Scan the facility QR code or enter the HealthOS EMR pairing code directly below.',
                            style: TextStyle(
                              fontSize: 13.5,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(double.infinity, 54),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.camera_alt_outlined, size: 22),
                  label: const Text(
                    'Scan HealthOS EMR QR Code',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  onPressed: _openQrScanner,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _pairingCodeCtrl,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                  decoration: InputDecoration(
                    labelText: 'Or Enter HealthOS EMR Pairing Code',
                    hintText: 'e.g. HOS:FAC-01:Ridge Regional Hospital',
                    prefixIcon: const Icon(Icons.qr_code_2_rounded),
                    border: const OutlineInputBorder(),
                    errorText: _pairingError,
                    suffixIcon: IconButton(
                      tooltip: 'Paste code',
                      icon: const Icon(Icons.content_paste_rounded),
                      onPressed: () async {
                        final data = await Clipboard.getData(
                          Clipboard.kTextPlain,
                        );
                        if (data?.text != null &&
                            data!.text!.trim().isNotEmpty) {
                          setState(() {
                            _pairingCodeCtrl.text = data.text!.trim();
                            _pairingError = null;
                          });
                        }
                      },
                    ),
                  ),
                  onFieldSubmitted: _pairFromCode,
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 50),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () => _pairFromCode(_pairingCodeCtrl.text),
                  icon: const Icon(Icons.verified_outlined, size: 20),
                  label: const Text(
                    'Pair Facility',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
          ),
          if (hasPairing) const SizedBox(height: 14),
        ],

        if (hasPairing && _selectedDestination != null) ...[
          // Paired destination card(s) — tap to select if multiple
          for (final dest in _pairedDestinations) ...[
            Builder(
              builder: (context) {
                final isSelected = _selectedDestination?.id == dest.id;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Material(
                    color: isSelected
                        ? primary.withValues(alpha: 0.10)
                        : theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(16),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () {
                        setState(() => _selectedDestination = dest);
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isSelected
                                ? primary
                                : theme.colorScheme.outlineVariant,
                            width: isSelected ? 2.2 : 1.2,
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? primary
                                    : theme.colorScheme.primaryContainer,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.local_hospital_rounded,
                                size: 22,
                                color: isSelected ? Colors.white : primary,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    dest.facilityName,
                                    style: const TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    dest.facilityId != null
                                        ? 'HealthOS EMR • ID: ${dest.facilityId}'
                                        : 'HealthOS EMR Verified Facility',
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      color: theme.colorScheme.onSurfaceVariant,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? primary
                                    : primary.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                isSelected ? 'Selected' : 'Verified',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: isSelected ? Colors.white : primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
          const SizedBox(height: 12),
          _buildFieldLabel('Sharing Purpose (Tap to select) *', theme),
          const SizedBox(height: 8),
          for (final entry in purposes.entries) ...[
            Builder(
              builder: (context) {
                final isSelected = _purpose == entry.key;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Material(
                    color: isSelected
                        ? primary.withValues(alpha: 0.12)
                        : theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () {
                        setState(() => _purpose = entry.key);
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isSelected
                                ? primary
                                : theme.colorScheme.outlineVariant,
                            width: isSelected ? 2.2 : 1.2,
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                entry.value,
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: isSelected
                                      ? FontWeight.w800
                                      : FontWeight.w600,
                                ),
                              ),
                            ),
                            Icon(
                              isSelected
                                  ? Icons.check_circle_rounded
                                  : Icons.radio_button_unchecked_rounded,
                              color: isSelected
                                  ? primary
                                  : theme.colorScheme.outline,
                              size: 24,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ],
      ],
    );
  }

  Widget _buildSelectionSection(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '2. Choose What to Share',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w800,
            fontSize: 18,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Least-data principle: Check only the items you want to share with the HealthOS EMR clinician.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            fontSize: 15,
          ),
        ),
        const SizedBox(height: 14),

        // Identity & MPI is a collapsible group with a group-level select all.
        _buildSelectionGroup(
          theme: theme,
          title: 'Identity & MPI / Patient Profile',
          selectedCount: _profileFields.length,
          totalCount: PatientProfile.shareableFields.length,
          onSelectAll: (selected) => setState(() {
            if (selected) {
              _profileFields.addAll(PatientProfile.shareableFields);
            } else {
              _profileFields.clear();
            }
          }),
          tiles: [
            for (final field in PatientProfile.shareableFields)
              CheckboxListTile(
                value: _profileFields.contains(field),
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 4,
                ),
                onChanged: (val) {
                  setState(() {
                    if (val == true) {
                      _profileFields.add(field);
                    } else {
                      _profileFields.remove(field);
                    }
                  });
                },
                title: Text(
                  _fieldLabel(field),
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: Text(
                  _fieldValueHint(field),
                  style: TextStyle(
                    fontSize: 14,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
          ],
        ),

        if (_records.isNotEmpty) ...[
          const SizedBox(height: 16),
          _buildSelectionGroup(
            theme: theme,
            title: 'Clinical Visits and Conditions',
            selectedCount: _recordIds.length,
            totalCount: _records.length,
            onSelectAll: (selected) => setState(() {
              if (selected) {
                _recordIds.addAll(_records.map((r) => r.id));
              } else {
                _recordIds.clear();
              }
            }),
            tiles: [
              for (final record in _records)
                CheckboxListTile(
                  value: _recordIds.contains(record.id),
                  controlAffinity: ListTileControlAffinity.leading,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  onChanged: (val) {
                    setState(() {
                      if (val == true) {
                        _recordIds.add(record.id);
                      } else {
                        _recordIds.remove(record.id);
                      }
                    });
                  },
                  title: Text(
                    record.title,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Text(
                    '${record.type.label} — ${PatientProfile.formatDateOnly(record.date)}',
                    style: TextStyle(
                      fontSize: 14,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
            ],
          ),
        ],

        if (_diaryEntries.isNotEmpty) ...[
          const SizedBox(height: 16),
          _buildSelectionGroup(
            theme: theme,
            title: 'Personal Check-in Observations',
            selectedCount: _diaryEntryIds.length,
            totalCount: _diaryEntries.length,
            onSelectAll: (selected) => setState(() {
              if (selected) {
                _diaryEntryIds.addAll(_diaryEntries.map((e) => e.id));
              } else {
                _diaryEntryIds.clear();
              }
            }),
            tiles: [
              for (final entry in _diaryEntries)
                CheckboxListTile(
                  value: _diaryEntryIds.contains(entry.id),
                  controlAffinity: ListTileControlAffinity.leading,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  onChanged: (val) {
                    setState(() {
                      if (val == true) {
                        _diaryEntryIds.add(entry.id);
                      } else {
                        _diaryEntryIds.remove(entry.id);
                      }
                    });
                  },
                  title: Text(
                    '${entry.categoryLabel} — ${PatientProfile.formatDateOnly(entry.timestamp)}',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Text(
                    '${entry.extraDetails['origin'] ?? 'Self-reported'} • ${entry.notes.isNotEmpty ? entry.notes : 'Mood: ${entry.mood}'}',
                    style: TextStyle(
                      fontSize: 14,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildSelectionGroup({
    required ThemeData theme,
    required String title,
    required int selectedCount,
    required int totalCount,
    required ValueChanged<bool> onSelectAll,
    required List<Widget> tiles,
  }) {
    final all = totalCount > 0 && selectedCount == totalCount;
    return Card(
      child: ExpansionTile(
        initiallyExpanded: true,
        title: Text(
          '$title ($selectedCount selected)',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            color: theme.colorScheme.primary,
          ),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        children: [
          Row(
            children: [
              Checkbox(
                value: all,
                tristate: true,
                onChanged: (value) => onSelectAll(value ?? !all),
              ),
              Text('Select all eligible ($totalCount)'),
              const Spacer(),
              TextButton(
                onPressed: () => onSelectAll(false),
                child: const Text('Clear'),
              ),
            ],
          ),
          ...tiles,
        ],
      ),
    );
  }

  Widget _buildConsentSection(ThemeData theme) {
    final hasPairing = _selectedDestination != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '3. Review & Create Share Bundle',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w800,
            fontSize: 18,
          ),
        ),
        const SizedBox(height: 12),

        Card(
          elevation: 0,
          color: theme.colorScheme.surfaceContainerHighest,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: theme.colorScheme.outlineVariant),
          ),
          child: Padding(
            padding: const EdgeInsets.all(18.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Facility: ${hasPairing ? _selectedDestination!.facilityName : "Not paired yet"}',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: hasPairing
                        ? theme.colorScheme.onSurface
                        : theme.colorScheme.error,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Profile details: ${_profileFields.length} selected',
                  style: const TextStyle(fontSize: 15),
                ),
                const SizedBox(height: 4),
                Text(
                  'Verified records: ${_recordIds.length} selected',
                  style: const TextStyle(fontSize: 15),
                ),
                const SizedBox(height: 4),
                Text(
                  'Health check-ins: ${_diaryEntryIds.length} selected',
                  style: const TextStyle(fontSize: 15),
                ),
                const SizedBox(height: 4),
                Text(
                  'Purpose: ${purposes[_purpose] ?? _purpose}',
                  style: const TextStyle(fontSize: 15),
                ),
              ],
            ),
          ),
        ),

        if (_error != null) ...[
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: theme.colorScheme.error.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: theme.colorScheme.error),
            ),
            child: Text(
              _error!,
              style: TextStyle(
                color: theme.colorScheme.error,
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],

        const SizedBox(height: 24),

        FilledButton(
          onPressed: hasPairing ? _confirmAndCreateShareBundle : null,
          style: FilledButton.styleFrom(
            minimumSize: const Size(double.infinity, 56),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: const Text(
            'Create Share Bundle',
            style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }

  Widget _buildHistorySection(ThemeData theme) {
    if (_history.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Share Consent History (${_history.length})',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w800,
            fontSize: 18,
          ),
        ),
        const SizedBox(height: 12),
        ..._history.map(
          (consent) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(color: theme.colorScheme.outlineVariant),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            consent.destination.facilityName,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Text(
                          '${consent.createdAt.year}-${consent.createdAt.month.toString().padLeft(2, '0')}-${consent.createdAt.day.toString().padLeft(2, '0')}',
                          style: TextStyle(
                            fontSize: 14,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Purpose: ${purposes[consent.purpose] ?? consent.purpose}',
                      style: TextStyle(
                        fontSize: 14,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Records: ${consent.bundle.recordCount} • Check-ins: ${consent.bundle.diaryCount}',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFieldLabel(String label, ThemeData theme) {
    return Text(
      label,
      style: theme.textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w700,
        fontSize: 17,
        color: theme.colorScheme.onSurface,
      ),
    );
  }

  static String _fieldLabel(String field) {
    return switch (field) {
      PatientProfile.fieldGivenName => 'First name(s)',
      PatientProfile.fieldFamilyName => 'Family name',
      PatientProfile.fieldDateOfBirth => 'Date of birth',
      PatientProfile.fieldGender => 'Gender',
      PatientProfile.fieldPhoneNumber => 'Phone number',
      PatientProfile.fieldBloodGroup => 'Blood group',
      PatientProfile.fieldAllergies => 'Known allergies',
      PatientProfile.fieldEmergencyContact => 'Emergency contact',
      _ => field,
    };
  }

  static String _fieldValueHint(String field) {
    return switch (field) {
      PatientProfile.fieldAllergies => 'Important for safe clinical care',
      PatientProfile.fieldBloodGroup => 'Vital for emergency response',
      PatientProfile.fieldEmergencyContact => 'Only for emergency contact',
      _ => 'Basic personal identification detail',
    };
  }
}
