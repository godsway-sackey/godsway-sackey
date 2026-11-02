import 'dart:convert';
import 'package:gs_country_profiles/gs_country_profiles.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gs_healthos_core/gs_healthos_core.dart';

import '../../../core/data/health_centre_local_store.dart';
import '../../../shared/widgets/guard_banner.dart';
import '../../../shared/widgets/occupation_search_field.dart';
import '../../../shared/widgets/patient_search_field.dart';
import '../../../shared/widgets/phone_input_formatter.dart';
import '../../../shared/widgets/responsive_scaffold.dart';
import '../../../shared/widgets/tap_chip_group.dart';
import '../../../theme/gs_brand.dart';
import '../../../theme/gs_spacing.dart';
import '../domain/patient.dart';

class PatientRegisterScreen extends StatefulWidget {
  final ValueChanged<HealthCentreWorkspace> onNavigate;
  final ValueChanged<Patient> onRegistered;
  final VoidCallback onCancel;
  final Patient? existingPatient;
  final String? initialName;
  final String? initialSex;
  final DateTime? initialDob;
  final bool embedded;

  const PatientRegisterScreen({
    super.key,
    required this.onNavigate,
    required this.onRegistered,
    required this.onCancel,
    this.existingPatient,
    this.initialName,
    this.initialSex,
    this.initialDob,
    this.embedded = false,
  });

  @override
  State<PatientRegisterScreen> createState() => _PatientRegisterScreenState();
}

class _PatientRegisterScreenState extends State<PatientRegisterScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _fullNameCtrl;
  final _folderNumberCtrl = TextEditingController();
  late final TextEditingController _dobCtrl;
  final _phoneCtrl = TextEditingController();
  final _communityCtrl = TextEditingController();
  final _nhisCtrl = TextEditingController();
  final _nhisExpiryCtrl = TextEditingController();
  final _eduOtherCtrl = TextEditingController();
  final _occOtherCtrl = TextEditingController();
  final _allergiesCtrl = TextEditingController();
  final _ghanaCardCtrl = TextEditingController();
  final _nokNameCtrl = TextEditingController();
  final _nokPhoneCtrl = TextEditingController();
  final _referringFacilityCtrl = TextEditingController();

  late String _sex;
  String _maritalStatus = 'Single';
  String _bloodGroup = 'Unknown';
  String _sponsorType = 'NHIS';
  String _educationCode = 'GHA-EDU-02';
  String _occupationCode = '';
  String _nokRelationship = 'Spouse';
  bool _isReferredClient = false;

  int? _folderSerial;
  int? _folderYear;

  String? _duplicateWarning;
  Patient? _duplicateCandidate;
  bool _saving = false;
  List<Patient> _registeredPatients = [];
  Patient? _selectedNextOfKin;

  bool get _isEditing => widget.existingPatient != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingPatient;
    if (existing != null) {
      _fullNameCtrl = TextEditingController(text: existing.fullName);
      _folderNumberCtrl.text = existing.folderNumber;
      _folderSerial = existing.folderSerial;
      _folderYear = existing.folderYear;
      final parsedDob = DateTime.tryParse(existing.dateOfBirth);
      _dobCtrl = TextEditingController(
        text: parsedDob != null
            ? formatGhanaDate(parsedDob)
            : existing.dateOfBirth,
      );
      _sex = existing.sex;
      _maritalStatus = existing.maritalStatus;
      _bloodGroup =
          (existing.bloodGroup != null && existing.bloodGroup!.trim().isNotEmpty)
              ? existing.bloodGroup!.trim()
              : 'Unknown';
      _sponsorType = existing.sponsorType;
      _educationCode = existing.educationCode ?? 'GHA-EDU-02';
      _eduOtherCtrl.text = existing.educationSpecified ?? '';
      _occupationCode = existing.occupationCode ?? '';
      _occOtherCtrl.text =
          existing.occupationSpecified ?? existing.occupation;
      _phoneCtrl.text = formatGhanaPhone(existing.phone);
      _communityCtrl.text = existing.community ?? '';
      _nhisCtrl.text = existing.nhisNumber ?? '';
      _nhisExpiryCtrl.text = existing.nhisExpiryDate ?? '';
      _allergiesCtrl.text = existing.allergies ?? '';
      _ghanaCardCtrl.text = existing.ghanaCard ?? '';
      _nokNameCtrl.text = existing.nextOfKinName ?? '';
      _nokPhoneCtrl.text = formatGhanaPhone(existing.nextOfKinPhone);
      _nokRelationship = existing.nextOfKinRelationship ?? 'Spouse';
      _isReferredClient = existing.isExternalFacilityPatient;
      _referringFacilityCtrl.text = existing.externalFacilityName ?? '';
    } else {
      _fullNameCtrl = TextEditingController(text: widget.initialName ?? '');
      _sex = widget.initialSex ?? 'Female';
      _dobCtrl = TextEditingController(
        text: widget.initialDob != null
            ? formatGhanaDate(widget.initialDob!)
            : '',
      );
      if (widget.initialDob != null &&
          DateTime.now().difference(widget.initialDob!).inDays < 1825) {
        _maritalStatus = 'Single';
        _educationCode = 'GHA-EDU-00';
        _occupationCode = GhanaOccupationCodes.infantChild.code;
        _occOtherCtrl.text = GhanaOccupationCodes.infantChild.label;
      }
      _generateFolderNumber();
    }
    _loadRegisteredPatients();
    GhanaIscoReferenceService.ensureInitialized();
  }

  @override
  void dispose() {
    _fullNameCtrl.dispose();
    _folderNumberCtrl.dispose();
    _dobCtrl.dispose();
    _phoneCtrl.dispose();
    _communityCtrl.dispose();
    _nhisCtrl.dispose();
    _nhisExpiryCtrl.dispose();
    _eduOtherCtrl.dispose();
    _occOtherCtrl.dispose();
    _allergiesCtrl.dispose();
    _ghanaCardCtrl.dispose();
    _nokNameCtrl.dispose();
    _nokPhoneCtrl.dispose();
    _referringFacilityCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadRegisteredPatients() async {
    final patients =
        await HealthCentreLocalStore.instance.patients.getPatients();
    if (mounted) {
      setState(() => _registeredPatients = patients);
    }
  }

  Future<void> _generateFolderNumber() async {
    final count =
        (await HealthCentreLocalStore.instance.patients.getPatients()).length;
    final now = DateTime.now();
    final folder = nextFolderNumber(lastSerial: count, registrationDate: now);
    if (!mounted) return;
    setState(() {
      _folderNumberCtrl.text = folder.display;
      _folderSerial = folder.serial;
      _folderYear = folder.year;
    });
  }

  DateTime? _parseDob(String text) {
    final clean = text.trim();
    final ghana = parseGhanaDate(clean);
    if (ghana != null) return ghana;
    return DateTime.tryParse(clean);
  }

  String get _calculatedAge {
    final dob = _parseDob(_dobCtrl.text);
    if (dob == null) return '';
    final now = DateTime.now();
    int age = now.year - dob.year;
    if (now.month < dob.month ||
        (now.month == dob.month && now.day < dob.day)) {
      age--;
    }
    if (age > 0) return '$age years';
    int months = (now.year - dob.year) * 12 + now.month - dob.month;
    if (months > 0) return '$months months';
    int days = now.difference(dob).inDays;
    return '${days < 0 ? 0 : days} days';
  }

  Future<void> _selectDob(BuildContext context) async {
    final current = _parseDob(_dobCtrl.text) ?? DateTime(2000, 1, 1);
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
      helpText: 'Select Patient Date of Birth',
    );
    if (picked != null) {
      setState(() {
        _dobCtrl.text = formatGhanaDate(picked);
      });
    }
  }

  Future<void> _savePatient({bool ignoreDuplicateWarning = false}) async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _saving = true;
      if (!ignoreDuplicateWarning) {
        _duplicateWarning = null;
        _duplicateCandidate = null;
      }
    });

    final fullName = _fullNameCtrl.text.trim();
    final parsedDob = _parseDob(_dobCtrl.text.trim());
    if (parsedDob == null) {
      setState(() {
        _saving = false;
      });
      return;
    }
    final isoDob =
        '${parsedDob.year.toString().padLeft(4, '0')}-${parsedDob.month.toString().padLeft(2, '0')}-${parsedDob.day.toString().padLeft(2, '0')}';

    String? normalisedPhone;
    if (_phoneCtrl.text.trim().isNotEmpty) {
      normalisedPhone = formatGhanaPhone(_phoneCtrl.text.trim());
      if (normalisedPhone.isEmpty) {
        normalisedPhone = _phoneCtrl.text.trim();
      }
    }

    String? normalisedNokPhone;
    if (_nokPhoneCtrl.text.trim().isNotEmpty) {
      normalisedNokPhone = formatGhanaPhone(_nokPhoneCtrl.text.trim());
      if (normalisedNokPhone.isEmpty) {
        normalisedNokPhone = _nokPhoneCtrl.text.trim();
      }
    }

    if (!ignoreDuplicateWarning && !_isEditing) {
      final duplicate =
          await HealthCentreLocalStore.instance.patients.findDuplicate(
        fullName,
        isoDob,
      );
      if (duplicate != null) {
        setState(() {
          _duplicateCandidate = duplicate;
          _duplicateWarning =
              'A patient with this exact name and date of birth already exists: '
              '${duplicate.fullName} (Folder: ${duplicate.folderNumber}).';
          _saving = false;
        });
        return;
      }
    }

    final eduPreset = GhanaEducationCodes.fromCode(_educationCode);
    final iscoEntry = GhanaIscoReferenceService.findByCode(_occupationCode);
    final occPreset = GhanaOccupationCodes.fromCode(_occupationCode);
    final resolvedOccupationLabel = _occOtherCtrl.text.trim().isNotEmpty
        ? _occOtherCtrl.text.trim()
        : (iscoEntry?.display ?? occPreset?.label ?? 'Not specified');

    final existing = widget.existingPatient;
    final generatedId = existing?.id ?? uuidV7();
    final patient = Patient(
      id: generatedId,
      folderNumber: _folderNumberCtrl.text.trim(),
      folderSerial: _folderSerial,
      folderYear: _folderYear,
      fullName: fullName,
      dateOfBirth: isoDob,
      sex: _sex,
      maritalStatus: _maritalStatus,
      education: _educationCode == 'GHA-EDU-OTH'
          ? (_eduOtherCtrl.text.trim().isNotEmpty
              ? _eduOtherCtrl.text.trim()
              : 'Other Education')
          : (eduPreset?.label ?? 'Not specified'),
      educationCode: _educationCode,
      educationSpecified:
          _educationCode == 'GHA-EDU-OTH' ? _eduOtherCtrl.text.trim() : null,
      occupation: resolvedOccupationLabel,
      occupationCode: _occupationCode,
      occupationSpecified: resolvedOccupationLabel,
      phone: normalisedPhone,
      community: _communityCtrl.text.trim().isNotEmpty
          ? _communityCtrl.text.trim()
          : null,
      sponsorType: _sponsorType,
      nhisNumber: _sponsorType == 'NHIS' && _nhisCtrl.text.trim().isNotEmpty
          ? _nhisCtrl.text.trim()
          : null,
      nhisExpiryDate: _sponsorType == 'NHIS' && _nhisExpiryCtrl.text.trim().isNotEmpty
          ? _nhisExpiryCtrl.text.trim()
          : null,
      allergies: _allergiesCtrl.text.trim().isNotEmpty
          ? _allergiesCtrl.text.trim()
          : null,
      bloodGroup: (_bloodGroup.isEmpty || _bloodGroup == 'Unknown')
          ? null
          : _bloodGroup,
      ghanaCard: _ghanaCardCtrl.text.trim().isNotEmpty
          ? _ghanaCardCtrl.text.trim()
          : null,
      mpiId: existing?.mpiId ?? generatedId,
      isExternalFacilityPatient: _isReferredClient,
      externalFacilityName: _isReferredClient &&
              _referringFacilityCtrl.text.trim().isNotEmpty
          ? _referringFacilityCtrl.text.trim()
          : null,
      nextOfKinName: _selectedNextOfKin?.fullName ??
          (_nokNameCtrl.text.trim().isNotEmpty
              ? _nokNameCtrl.text.trim()
              : null),
      nextOfKinPatientId: _selectedNextOfKin?.id ?? existing?.nextOfKinPatientId,
      nextOfKinPhone: _selectedNextOfKin?.phone ?? normalisedNokPhone,
      nextOfKinRelationship:
          (_selectedNextOfKin != null || _nokNameCtrl.text.trim().isNotEmpty)
              ? _nokRelationship
              : null,
      createdAt: existing?.createdAt ?? DateTime.now(),
      createdBy: existing?.createdBy ??
          ((await HealthCentreLocalStore.instance.workers.getActiveWorker())
                  ?.id ??
              'system'),
    );

    await HealthCentreLocalStore.instance.patients.registerPatient(patient);
    await HealthCentreLocalStore.instance.recordClientInteraction(
      patient.id,
      module: 'patients',
    );
    if (!mounted) return;
    widget.onRegistered(patient);
  }

  Future<void> _showReceiveClientDataDialog() async {
    final raw = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => const ReceiveClientDataPage(),
      ),
    );
    if (raw != null && raw.trim().isNotEmpty && mounted) {
      final success = _populateFromClientData(raw.trim());
      if (!success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
                'Unrecognised client data format. Ensure valid myHealth QR or JSON.'),
            backgroundColor: Color(0xFFB42318),
          ),
        );
      }
    }
  }

  bool _populateFromClientData(String raw) {
    try {
      final trimmed = raw.trim();
      Map<String, dynamic>? data;

      dynamic decoded;
      try {
        decoded = jsonDecode(trimmed);
      } catch (_) {}

      if (decoded is Map<String, dynamic>) {
        if (decoded.containsKey('contract') &&
            decoded['contract'] == 'myhealth-share-token/v1' &&
            decoded.containsKey('bundle')) {
          final b = decoded['bundle'];
          if (b is Map && b.containsKey('patientData')) {
            final pd = b['patientData'];
            if (pd is Map && pd['profile'] is Map) {
              data = Map<String, dynamic>.from(pd['profile'] as Map);
            }
          }
        } else if (decoded.containsKey('patientData') &&
            decoded['patientData'] is Map) {
          final pd = decoded['patientData'] as Map;
          if (pd['profile'] is Map) {
            data = Map<String, dynamic>.from(pd['profile'] as Map);
          }
        } else if (decoded.containsKey('patient') && decoded['patient'] is Map) {
          data = Map<String, dynamic>.from(decoded['patient'] as Map);
        } else if (decoded.containsKey('profile') && decoded['profile'] is Map) {
          data = Map<String, dynamic>.from(decoded['profile'] as Map);
        } else if (decoded.containsKey('givenName') ||
            decoded.containsKey('fullName') ||
            decoded.containsKey('familyName')) {
          data = decoded;
        }
      }

      if (data == null || data.isEmpty) return false;

      final given = (data['givenName'] as String? ?? '').trim();
      final family = (data['familyName'] as String? ?? '').trim();
      final other = (data['otherNames'] as String? ?? '').trim();
      var full = (data['fullName'] as String? ?? '').trim();
      if (full.isEmpty) {
        full = [given, if (other.isNotEmpty) other, family]
            .where((s) => s.isNotEmpty)
            .join(' ');
      }
      if (full.isNotEmpty) {
        _fullNameCtrl.text = full;
      }

      final rawDob = data['dateOfBirth'] as String? ?? data['dob'] as String?;
      if (rawDob != null && rawDob.isNotEmpty) {
        final parsed = _parseDob(rawDob);
        if (parsed != null) {
          _dobCtrl.text = formatGhanaDate(parsed);
        } else {
          _dobCtrl.text = rawDob;
        }
      }

      final rawSex = (data['gender'] as String? ??
              data['sex'] as String? ??
              data['sexCode'] as String? ??
              '')
          .toLowerCase();
      _sex = rawSex.startsWith('f') ? 'Female' : 'Male';

      final ms = data['maritalStatus'] as String?;
      if (ms != null && ms.isNotEmpty) {
        _maritalStatus = ms;
      }

      final bg = data['bloodGroup'] as String?;
      if (bg != null && bg.isNotEmpty) {
        _bloodGroup = bg;
      }

      final ghCard = data['nationalId'] as String? ??
          data['ghanaCard'] as String? ??
          data['ghana_card_or_ecowas'] as String?;
      if (ghCard != null && ghCard.isNotEmpty) {
        _ghanaCardCtrl.text = ghCard;
      }

      final comm = data['community'] as String? ??
          data['residentialArea'] as String? ??
          data['residentialAddress'] as String?;
      if (comm != null && comm.isNotEmpty) {
        _communityCtrl.text = comm;
      }

      final phone = data['phoneNumber'] as String? ?? data['phone'] as String?;
      if (phone != null && phone.isNotEmpty) {
        _phoneCtrl.text = formatGhanaPhone(phone);
      }

      final nhis = data['nhisNumber'] as String? ?? data['insuranceNo'] as String?;
      if (nhis != null && nhis.isNotEmpty) {
        _sponsorType = 'NHIS';
        _nhisCtrl.text = nhis;
      }
      final nhisExp = data['nhisExpiryDate'] as String? ??
          data['insuranceExpiryDate'] as String?;
      if (nhisExp != null && nhisExp.isNotEmpty) {
        final parsedExp = _parseDob(nhisExp);
        _nhisExpiryCtrl.text =
            parsedExp != null ? formatGhanaDate(parsedExp) : nhisExp;
      }

      final alg = data['allergies'] as String?;
      if (alg != null && alg.isNotEmpty) {
        _allergiesCtrl.text = alg;
      }

      final nok = data['emergencyContact'] as String? ??
          data['nextOfKinName'] as String?;
      if (nok != null && nok.isNotEmpty) {
        _nokNameCtrl.text = nok;
      }
      final nokPhone = data['emergencyContactPhone'] as String? ??
          data['nextOfKinPhone'] as String?;
      if (nokPhone != null && nokPhone.isNotEmpty) {
        _nokPhoneCtrl.text = formatGhanaPhone(nokPhone);
      }
      final nokRel = data['emergencyRelationship'] as String? ??
          data['nextOfKinRelationship'] as String?;
      if (nokRel != null && nokRel.isNotEmpty) {
        _nokRelationship = nokRel;
      }

      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Received data for ${_fullNameCtrl.text}. Verify details and register.',
          ),
          backgroundColor: Colors.green.shade800,
        ),
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  Widget _buildFormContent(BuildContext context) {
    final brand = Theme.of(context).extension<GSBrandExtension>() ??
        GSBrandExtension.godsway;
    final theme = Theme.of(context);

    return Form(
      key: _formKey,
      child: ListView(
        padding: GSSpacing.pagePadding,
        children: [
          // Page Header
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 16,
            runSpacing: 12,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _isEditing
                        ? 'Edit Patient Registration'
                        : 'Patient Registration',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: brand.primary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _isEditing
                        ? 'Update demographic, clinical blood group, insurance, and next-of-kin details on the patient folder.'
                        : 'Offline-first shared patient registry. Records save immediately to local storage and synchronize when connected.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: brand.muted,
                      fontSize: 15,
                    ),
                  ),
                ],
              ),
              if (!_isEditing)
                FilledButton.tonalIcon(
                  style: FilledButton.styleFrom(
                    backgroundColor: brand.primary.withValues(alpha: 0.12),
                    foregroundColor: brand.primary,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                  ),
                  icon: const Icon(Icons.qr_code_scanner, size: 20),
                  label: const Text('Receive Client Data (QR / File)'),
                  onPressed: _showReceiveClientDataDialog,
                ),
            ],
          ),
          const SizedBox(height: GSSpacing.lg),

          if (_duplicateWarning != null) ...[
            GuardBanner(
              title: 'Potential Duplicate Patient',
              message: _duplicateWarning!,
              severity: GuardBannerSeverity.critical,
            ),
            if (_duplicateCandidate != null) ...[
              const SizedBox(height: GSSpacing.sm),
              Wrap(
                spacing: GSSpacing.sm,
                runSpacing: GSSpacing.sm,
                children: [
                  FilledButton.icon(
                    onPressed: () async {
                      final existing = _duplicateCandidate!;
                      await HealthCentreLocalStore.instance
                          .recordClientInteraction(
                        existing.id,
                        module: 'patients',
                      );
                      if (!mounted) return;
                      widget.onRegistered(existing);
                    },
                    icon: const Icon(Icons.folder_open_outlined),
                    label: Text(
                      'Open Existing Record (${_duplicateCandidate!.folderNumber})',
                    ),
                  ),
                  OutlinedButton(
                    onPressed: () => _savePatient(ignoreDuplicateWarning: true),
                    child: const Text('Register as Distinct Person Anyway'),
                  ),
                ],
              ),
            ],
            const SizedBox(height: GSSpacing.lg),
          ],

          // Section 1: Basic Identification (Single-column mobile-first layout)
          _sectionHeader(context, '1. Demographic & Identity Details'),
          const SizedBox(height: GSSpacing.sm),
          Container(
            padding: const EdgeInsets.all(GSSpacing.lg),
            decoration: BoxDecoration(
              color: brand.cardSolid,
              borderRadius: BorderRadius.circular(brand.cardRadius),
              border: Border.all(color: brand.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _folderNumberCtrl,
                  style: const TextStyle(fontSize: 16),
                  decoration: const InputDecoration(
                    labelText:
                        'Folder Number (Ghana Health Service Standard) *',
                    hintText: 'e.g. 1/26',
                    prefixIcon: Icon(Icons.folder_shared_outlined, size: 20),
                    helperText:
                        'Auto-assigned facility serial/year (editable if transferring existing folder)',
                  ),
                  validator: (v) => v == null || v.trim().isEmpty
                      ? 'Folder number required'
                      : null,
                ),
                const SizedBox(height: GSSpacing.md),
                TextFormField(
                  controller: _fullNameCtrl,
                  style: const TextStyle(fontSize: 16),
                  decoration: const InputDecoration(
                    labelText: 'Full Name (Given names + Surname) *',
                    hintText: 'Enter patient given names and surname',
                    prefixIcon: Icon(Icons.person_outline, size: 20),
                  ),
                  validator: (v) => v == null || v.trim().isEmpty
                      ? 'Full name is required'
                      : null,
                ),
                const SizedBox(height: GSSpacing.md),
                TextFormField(
                  controller: _dobCtrl,
                  style: const TextStyle(fontSize: 16),
                  decoration: InputDecoration(
                    labelText: 'Date of Birth (DD-MM-YYYY) *',
                    hintText: 'e.g. 15-06-1995',
                    helperText: _calculatedAge.isEmpty
                        ? 'Select from calendar or enter DD-MM-YYYY'
                        : 'Calculated Age: $_calculatedAge',
                    prefixIcon: const Icon(
                      Icons.calendar_today_outlined,
                      size: 20,
                    ),
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.date_range, size: 20),
                      tooltip: 'Open Calendar',
                      onPressed: () => _selectDob(context),
                    ),
                  ),
                  onChanged: (_) => setState(() {}),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) {
                      return 'DOB is required';
                    }
                    if (_parseDob(v) == null) {
                      return 'Format: DD-MM-YYYY (or YYYY-MM-DD)';
                    }
                    return null;
                  },
                ),
                if (_calculatedAge.isNotEmpty) ...[
                  const SizedBox(height: GSSpacing.xs),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: brand.primary.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: brand.primary.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Text(
                        'Patient Age: $_calculatedAge',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: brand.primary,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: GSSpacing.md),
                TextFormField(
                  controller: _ghanaCardCtrl,
                  style: const TextStyle(fontSize: 16),
                  decoration: const InputDecoration(
                    labelText: 'Ghana Card PIN (National ID)',
                    hintText: 'e.g. GHA-712345678-9',
                    helperText:
                        'Optional 15-character National Identification Authority PIN',
                    prefixIcon: Icon(Icons.badge_outlined, size: 20),
                  ),
                  validator: (val) {
                    if (val != null && val.trim().isNotEmpty) {
                      if (!GhanaCountryProfile.instance.isValidGhanaCard(val)) {
                        return 'Invalid Ghana Card format (expected GHA-XXXXXXXXX-X)';
                      }
                    }
                    return null;
                  },
                ),
                const SizedBox(height: GSSpacing.md),
                TapChipGroup<String>(
                  label: 'Biological Sex *',
                  items: const [
                    TapChipItem(
                      value: 'Female',
                      label: 'Female',
                      icon: Icons.woman,
                    ),
                    TapChipItem(
                      value: 'Male',
                      label: 'Male',
                      icon: Icons.man,
                    ),
                  ],
                  selectedValue: _sex,
                  onChanged: (val) {
                    if (val != null) {
                      setState(() => _sex = val);
                    }
                  },
                ),
                const SizedBox(height: GSSpacing.md),
                TapChipGroup<String>(
                  label: 'Marital Status',
                  items: const [
                    TapChipItem(value: 'Single', label: 'Single'),
                    TapChipItem(value: 'Married', label: 'Married'),
                    TapChipItem(value: 'Divorced', label: 'Divorced'),
                    TapChipItem(value: 'Widowed', label: 'Widowed'),
                  ],
                  selectedValue: _maritalStatus,
                  onChanged: (val) {
                    if (val != null) setState(() => _maritalStatus = val);
                  },
                ),
                const SizedBox(height: GSSpacing.md),
                TapChipGroup<String>(
                  label: 'Blood Group (ABO / RhD)',
                  items: const [
                    TapChipItem(value: 'Unknown', label: 'Unknown / Not Tested'),
                    TapChipItem(value: 'O+', label: 'O+'),
                    TapChipItem(value: 'O-', label: 'O-'),
                    TapChipItem(value: 'A+', label: 'A+'),
                    TapChipItem(value: 'A-', label: 'A-'),
                    TapChipItem(value: 'B+', label: 'B+'),
                    TapChipItem(value: 'B-', label: 'B-'),
                    TapChipItem(value: 'AB+', label: 'AB+'),
                    TapChipItem(value: 'AB-', label: 'AB-'),
                  ],
                  selectedValue: _bloodGroup,
                  onChanged: (val) {
                    if (val != null) setState(() => _bloodGroup = val);
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: GSSpacing.lg),

          // Section 2: Ghana Education & Occupation (ISCO 2010 Offline)
          _sectionHeader(
              context, '2. Education & Occupation (Ghana ISCO 2010)'),
          const SizedBox(height: GSSpacing.sm),
          Container(
            padding: const EdgeInsets.all(GSSpacing.lg),
            decoration: BoxDecoration(
              color: brand.cardSolid,
              borderRadius: BorderRadius.circular(brand.cardRadius),
              border: Border.all(color: brand.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TapChipGroup<String>(
                  label: 'Educational Level Attained',
                  items: GhanaEducationCodes.presets
                      .map(
                        (e) => TapChipItem(
                          value: e.code,
                          label: e.label,
                          subtitle: e.code,
                        ),
                      )
                      .toList(),
                  selectedValue: _educationCode,
                  showOtherField: true,
                  isOtherSelected: _educationCode == 'GHA-EDU-OTH',
                  otherFieldValue: _eduOtherCtrl.text,
                  otherFieldLabel:
                      'Specify non-formal or other education details',
                  onOtherFieldChanged: (text) => _eduOtherCtrl.text = text,
                  onChanged: (val) {
                    if (val != null) setState(() => _educationCode = val);
                  },
                ),
                const SizedBox(height: GSSpacing.lg),
                TapChipGroup<String>(
                  label: 'Patient classification (when not in an occupation)',
                  items: const [
                    TapChipItem(
                      value: 'ISCO-9999-STU',
                      label: 'Student',
                      subtitle: 'Pupil or apprentice',
                    ),
                    TapChipItem(
                      value: 'ISCO-0000-INFANT',
                      label: 'Child',
                      subtitle: 'Not applicable under 5',
                    ),
                  ],
                  selectedValue:
                      _occupationCode == GhanaOccupationCodes.student.code ||
                              _occupationCode ==
                                  GhanaOccupationCodes.infantChild.code
                          ? _occupationCode
                          : null,
                  onChanged: (code) {
                    if (code == null) return;
                    final preset = GhanaOccupationCodes.fromCode(code)!;
                    setState(() {
                      _occupationCode = preset.code;
                      _occOtherCtrl.text = preset.label;
                    });
                  },
                ),
                const SizedBox(height: GSSpacing.md),
                OccupationSearchField(
                  selectedCode: _occupationCode,
                  selectedDisplay: _occOtherCtrl.text,
                  onSelected: (occupation) => setState(() {
                    _occupationCode = occupation.code;
                    _occOtherCtrl.text = occupation.effectiveLabel;
                  }),
                ),
              ],
            ),
          ),
          const SizedBox(height: GSSpacing.lg),

          // Section 3: Contact, Locality & NHIS Insurance
          _sectionHeader(context, '3. Locality, Contact & Insurance Coverage'),
          const SizedBox(height: GSSpacing.sm),
          Container(
            padding: const EdgeInsets.all(GSSpacing.lg),
            decoration: BoxDecoration(
              color: brand.cardSolid,
              borderRadius: BorderRadius.circular(brand.cardRadius),
              border: Border.all(color: brand.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _communityCtrl,
                  style: const TextStyle(fontSize: 16),
                  decoration: const InputDecoration(
                    labelText: 'Community / Zongo / Locality',
                    hintText: 'Enter residential town, village, or suburb',
                    prefixIcon: Icon(Icons.location_on_outlined, size: 20),
                  ),
                ),
                const SizedBox(height: GSSpacing.md),
                TextFormField(
                  controller: _phoneCtrl,
                  style: const TextStyle(fontSize: 16),
                  keyboardType: TextInputType.phone,
                  inputFormatters: const [
                    GhanaPhoneInputFormatter(),
                  ],
                  decoration: const InputDecoration(
                    labelText: 'Phone Number (Primary contact or relative)',
                    hintText: '024 456 7890',
                    helperText: '10-digit Ghana mobile number starting with 0',
                    prefixIcon: Icon(Icons.phone_outlined, size: 20),
                  ),
                  validator: (v) {
                    if (v != null && v.trim().isNotEmpty) {
                      final digits = v.replaceAll(RegExp(r'\D'), '');
                      if (digits.length != 10) {
                        return 'Phone number must be exactly 10 digits (0XX XXX XXXX)';
                      }
                      if (!digits.startsWith('0')) {
                        return 'Phone number must start with 0';
                      }
                    }
                    return null;
                  },
                ),
                const SizedBox(height: GSSpacing.md),
                TapChipGroup<String>(
                  label: 'Insurance Sponsor Type *',
                  items: const [
                    TapChipItem(
                      value: 'NHIS',
                      label: 'NHIS Ghana (Insured)',
                      icon: Icons.verified_user_outlined,
                    ),
                    TapChipItem(
                      value: 'NONE',
                      label: 'Self-Pay / Non-Insured',
                      icon: Icons.payments_outlined,
                    ),
                  ],
                  selectedValue: _sponsorType,
                  onChanged: (val) {
                    if (val != null) setState(() => _sponsorType = val);
                  },
                ),
                // Conditional NHIS field directly below Insurance Sponsor Type
                if (_sponsorType == 'NHIS') ...[
                  const SizedBox(height: GSSpacing.md),
                  TextFormField(
                    controller: _nhisCtrl,
                    style: const TextStyle(fontSize: 16),
                    decoration: const InputDecoration(
                      labelText: 'NHIS Membership Number (HIN) *',
                      hintText: 'e.g. 8829102410 or NHIS-8829102410',
                      helperText:
                          'Enter the 10-digit NHIS number (HIN) for the insured patient',
                      prefixIcon: Icon(Icons.credit_card, size: 20),
                    ),
                    validator: (v) {
                      if (_sponsorType == 'NHIS') {
                        if (v == null || v.trim().isEmpty) {
                          return 'NHIS number (HIN) is required for insured patients';
                        }
                        if (!GhanaCountryProfile.instance.isValidNhis(v)) {
                          return 'Invalid NHIS format (expected 8–10 digits or NHIS-prefixed number)';
                        }
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: GSSpacing.md),
                  TextFormField(
                    controller: _nhisExpiryCtrl,
                    style: const TextStyle(fontSize: 16),
                    decoration: const InputDecoration(
                      labelText: 'Date of Expiry (DD-MM-YYYY) *',
                      hintText: 'e.g. 31-12-2027',
                      helperText:
                          'Enter the validity expiry date on the insurance card',
                      prefixIcon: Icon(Icons.event_available, size: 20),
                    ),
                    validator: (v) {
                      if (_sponsorType == 'NHIS') {
                        if (v == null || v.trim().isEmpty) {
                          return 'Insurance expiry date is required for insured patients';
                        }
                        if (_parseDob(v) == null) {
                          return 'Invalid date format (expected DD-MM-YYYY)';
                        }
                      }
                      return null;
                    },
                  ),
                ],
                const SizedBox(height: GSSpacing.md),
                TextFormField(
                  controller: _allergiesCtrl,
                  style: const TextStyle(fontSize: 16),
                  decoration: const InputDecoration(
                    labelText: 'Known Drug or Clinical Allergies',
                    hintText: 'e.g. Penicillin, Sulpha, or leave blank if none',
                    prefixIcon: Icon(Icons.warning_amber_outlined, size: 20),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: GSSpacing.lg),

          // Section 4: Next of Kin & Emergency Contact
          _sectionHeader(context, '4. Next of Kin & Emergency Contact'),
          const SizedBox(height: GSSpacing.sm),
          Container(
            padding: const EdgeInsets.all(GSSpacing.lg),
            decoration: BoxDecoration(
              color: brand.cardSolid,
              borderRadius: BorderRadius.circular(brand.cardRadius),
              border: Border.all(color: brand.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PatientSearchField(
                  patients: _registeredPatients,
                  selectedPatient: _selectedNextOfKin,
                  label:
                      'Link existing registered patient as Next of Kin (optional)',
                  onSelected: (patient) => setState(() {
                    _selectedNextOfKin = patient;
                    _nokNameCtrl.text = patient.fullName;
                    _nokPhoneCtrl.text = formatGhanaPhone(patient.phone);
                  }),
                ),
                if (_selectedNextOfKin != null)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: () =>
                          setState(() => _selectedNextOfKin = null),
                      icon: const Icon(Icons.clear),
                      label: const Text('Use manual entry instead'),
                    ),
                  ),
                const SizedBox(height: GSSpacing.sm),
                TextFormField(
                  controller: _nokNameCtrl,
                  readOnly: _selectedNextOfKin != null,
                  style: const TextStyle(fontSize: 16),
                  decoration: const InputDecoration(
                    labelText: 'Next of Kin Full Name',
                    hintText: 'e.g. Kwabena Mensah',
                    prefixIcon: Icon(Icons.people_outline, size: 20),
                  ),
                ),
                const SizedBox(height: GSSpacing.md),
                TextFormField(
                  controller: _nokPhoneCtrl,
                  readOnly: _selectedNextOfKin != null,
                  style: const TextStyle(fontSize: 16),
                  keyboardType: TextInputType.phone,
                  inputFormatters: const [
                    GhanaPhoneInputFormatter(),
                  ],
                  decoration: const InputDecoration(
                    labelText: 'Next of Kin Phone Number',
                    hintText: '024 456 7890',
                    prefixIcon: Icon(Icons.phone_in_talk_outlined, size: 20),
                  ),
                  validator: (v) {
                    if (v != null && v.trim().isNotEmpty) {
                      final digits = v.replaceAll(RegExp(r'\D'), '');
                      if (digits.length != 10) {
                        return 'Phone number must be exactly 10 digits (0XX XXX XXXX)';
                      }
                      if (!digits.startsWith('0')) {
                        return 'Phone number must start with 0';
                      }
                    }
                    return null;
                  },
                ),
                const SizedBox(height: GSSpacing.md),
                TapChipGroup<String>(
                  label: 'Relationship to Patient',
                  items: const [
                    TapChipItem(value: 'Spouse', label: 'Spouse'),
                    TapChipItem(
                      value: 'Parent',
                      label: 'Parent / Mother / Father',
                    ),
                    TapChipItem(
                      value: 'Child',
                      label: 'Child / Son / Daughter',
                    ),
                    TapChipItem(
                      value: 'Sibling',
                      label: 'Sibling / Brother / Sister',
                    ),
                    TapChipItem(
                      value: 'Guardian',
                      label: 'Guardian / Caretaker',
                    ),
                    TapChipItem(
                      value: 'Extended Family',
                      label: 'Extended Family',
                    ),
                  ],
                  selectedValue: _nokRelationship,
                  onChanged: (val) {
                    if (val != null) setState(() => _nokRelationship = val);
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: GSSpacing.lg),

          // Section 5: Referral / Transferred-in Information
          _sectionHeader(context, '5. Referral / Transferred-in Status'),
          const SizedBox(height: GSSpacing.sm),
          Container(
            padding: const EdgeInsets.all(GSSpacing.lg),
            decoration: BoxDecoration(
              color: brand.cardSolid,
              borderRadius: BorderRadius.circular(brand.cardRadius),
              border: Border.all(color: brand.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _isReferredClient,
                  title: const Text(
                    'Client referred / transferred-in from another facility',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),
                  subtitle: const Text(
                    'Tick if client was referred from another facility with an existing medical record or maternal record book.',
                    style: TextStyle(fontSize: 12.5),
                  ),
                  onChanged: (val) =>
                      setState(() => _isReferredClient = val ?? false),
                  controlAffinity: ListTileControlAffinity.leading,
                ),
                if (_isReferredClient) ...[
                  const SizedBox(height: GSSpacing.md),
                  TextFormField(
                    controller: _referringFacilityCtrl,
                    style: const TextStyle(fontSize: 16),
                    decoration: const InputDecoration(
                      labelText: 'Referring Facility Name *',
                      hintText:
                          'e.g. Kokofu Health Centre, Ho Municipal Hospital',
                      prefixIcon: Icon(Icons.local_hospital_outlined, size: 20),
                    ),
                    validator: (v) {
                      if (_isReferredClient &&
                          (v == null || v.trim().isEmpty)) {
                        return 'Referring facility name is required when referred is ticked';
                      }
                      return null;
                    },
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: GSSpacing.xl),

          // Save & Cancel Actions
          SizedBox(
            height: GSSpacing.primaryButtonHeight,
            child: ElevatedButton.icon(
              onPressed: _saving ? null : _savePatient,
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : const Icon(Icons.check_circle_outline),
              label: Text(
                _saving
                    ? (_isEditing
                        ? 'Saving Patient Changes…'
                        : 'Registering Patient…')
                    : (_isEditing ? 'Save Changes' : 'Complete Registration'),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(height: GSSpacing.sm),
          SizedBox(
            height: GSSpacing.minTouch,
            child: OutlinedButton(
              onPressed: widget.onCancel,
              child: const Text(
                'Cancel',
                style: TextStyle(fontSize: 16),
              ),
            ),
          ),
          const SizedBox(height: GSSpacing.xl),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenTitle =
        _isEditing ? 'Edit Patient Registration' : 'New Patient Registration';
    if (widget.embedded) {
      return Scaffold(
        appBar: AppBar(
          title: Text(screenTitle),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: widget.onCancel,
          ),
        ),
        body: _buildFormContent(context),
      );
    }

    return ResponsiveScaffold(
      title: screenTitle,
      activeWorkspace: HealthCentreWorkspace.patients,
      onWorkspaceSelected: widget.onNavigate,
      showBack: true,
      onBack: widget.onCancel,
      body: _buildFormContent(context),
    );
  }

  Widget _sectionHeader(BuildContext context, String title) {
    final brand = Theme.of(context).extension<GSBrandExtension>() ??
        GSBrandExtension.godsway;
    return Text(
      title,
      style: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w800,
        color: brand.primary,
      ),
    );
  }
}

/// Dedicated routed page for importing client data from QR or JSON (AGENTS.md rule 1).
class ReceiveClientDataPage extends StatefulWidget {
  const ReceiveClientDataPage({super.key});

  @override
  State<ReceiveClientDataPage> createState() => _ReceiveClientDataPageState();
}

class _ReceiveClientDataPageState extends State<ReceiveClientDataPage> {
  final _bundleCtrl = TextEditingController();
  String? _errorText;

  @override
  void dispose() {
    _bundleCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final brand = Theme.of(context).extension<GSBrandExtension>() ??
        GSBrandExtension.godsway;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Receive Client Data'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(GSSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(Icons.qr_code_scanner, color: brand.primary, size: 28),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Scan or Paste Client Data',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: brand.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: GSSpacing.sm),
                  Text(
                    'Paste the QR code text, myHealth share payload, or exchange bundle JSON from the client\'s device to automatically populate registration details.',
                    style: TextStyle(fontSize: 14, color: Colors.grey.shade700),
                  ),
                  const SizedBox(height: GSSpacing.lg),
                  Row(
                    children: [
                      OutlinedButton.icon(
                        icon: const Icon(Icons.content_paste, size: 18),
                        label: const Text('Paste from Clipboard'),
                        onPressed: () async {
                          final data =
                              await Clipboard.getData(Clipboard.kTextPlain);
                          if (data != null &&
                              data.text != null &&
                              data.text!.isNotEmpty) {
                            setState(() {
                              _bundleCtrl.text = data.text!.trim();
                              _errorText = null;
                            });
                          }
                        },
                      ),
                      const Spacer(),
                      if (_bundleCtrl.text.isNotEmpty)
                        TextButton(
                          onPressed: () {
                            setState(() {
                              _bundleCtrl.clear();
                              _errorText = null;
                            });
                          },
                          child: const Text('Clear'),
                        ),
                    ],
                  ),
                  const SizedBox(height: GSSpacing.md),
                  TextFormField(
                    controller: _bundleCtrl,
                    maxLines: 10,
                    style: const TextStyle(
                      fontSize: 13,
                      fontFamily: 'monospace',
                    ),
                    decoration: InputDecoration(
                      hintText: 'Paste QR code content or JSON bundle here...',
                      errorText: _errorText,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(brand.buttonRadius),
                      ),
                    ),
                    onChanged: (_) {
                      if (_errorText != null) {
                        setState(() => _errorText = null);
                      }
                    },
                  ),
                  const SizedBox(height: GSSpacing.xl),
                  SizedBox(
                    height: GSSpacing.primaryButtonHeight,
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.download_done),
                      label: const Text(
                        'Populate Registration Form',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                      ),
                      onPressed: () {
                        final raw = _bundleCtrl.text.trim();
                        if (raw.isEmpty) {
                          setState(() =>
                              _errorText = 'Please enter or paste client data.');
                          return;
                        }
                        Navigator.of(context).pop(raw);
                      },
                    ),
                  ),
                  const SizedBox(height: GSSpacing.sm),
                  SizedBox(
                    height: GSSpacing.minTouch,
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Cancel', style: TextStyle(fontSize: 16)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
