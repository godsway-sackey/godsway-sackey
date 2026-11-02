import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gs_healthos_onboarding/gs_healthos_onboarding.dart';

import '../../../core/data/health_centre_local_store.dart';
import '../../../theme/gs_spacing.dart';
import '../../patients/domain/patient.dart';
import '../domain/anc_schema_domain_mapper.dart';
import '../domain/maternal.dart';

/// Clinical workflow modes for the Ghana MCH ANC Record Book.
enum AncWorkflowMode {
  /// Initial booking: guides midwife sequentially across Stage 1 to Stage 8.
  booking,

  /// Subsequent contact: opens directly on Stage 5 (Antenatal Records) with prior contacts visible.
  contact,

  /// Full dossier: comprehensive access to all pages and packs.
  full,
}

/// Full-screen renderer for the supplied Ghana MCH Record Book form packs.
///
/// Follows the authoritative MCH Care schema definition (ANC, Delivery, PNC Mother, Child Health)
/// arranged with structured expandable cards, page chips, pink left accent borders, and
/// clear clinical flows matching Ghana Health Service record book standards.
class MaternalRecordBookScreen extends StatefulWidget {
  const MaternalRecordBookScreen({
    super.key,
    required this.patient,
    this.pregnancy,
    this.linkedChild,
    required this.onSaved,
    this.mode = AncWorkflowMode.full,
    this.initialPageId,
    this.isEmbedded = false,
    this.onBack,
  });

  final Patient patient;
  final PregnancyRecord? pregnancy;
  final Patient? linkedChild;
  final ValueChanged<PregnancyRecord> onSaved;
  final AncWorkflowMode mode;
  final String? initialPageId;
  final bool isEmbedded;
  final VoidCallback? onBack;

  @override
  State<MaternalRecordBookScreen> createState() =>
      _MaternalRecordBookScreenState();
}

class _MaternalRecordBookScreenState extends State<MaternalRecordBookScreen> {
  static const _packs = <_RecordBookPackChoice>[
    _RecordBookPackChoice(
      forms: 'Forms A–D',
      title: 'Antenatal care record',
      shortName: 'ANC',
      stepNum: '01',
      asset: 'assets/maternal_record_book/gh.mch.anc.v1.form.json',
      icon: Icons.pregnant_woman_outlined,
    ),
    _RecordBookPackChoice(
      forms: 'Form E',
      title: 'Labour and delivery record',
      shortName: 'Delivery',
      stepNum: '02',
      asset: 'assets/maternal_record_book/gh.mch.delivery.v1.form.json',
      icon: Icons.child_friendly_outlined,
    ),
    _RecordBookPackChoice(
      forms: 'Form F',
      title: 'Postnatal care — mother',
      shortName: 'PNC Mother',
      stepNum: '03',
      asset: 'assets/maternal_record_book/gh.mch.pnc_mother.v1.form.json',
      icon: Icons.favorite_border,
    ),
    _RecordBookPackChoice(
      forms: 'Forms G–H',
      title: 'Baby and child health record',
      shortName: 'Child',
      stepNum: '04',
      asset: 'assets/maternal_record_book/gh.mch.child_health.v1.form.json',
      icon: Icons.child_care_outlined,
    ),
  ];

  /// These fields already have one authoritative value in the MPI record.
  static const _mpiKeys = <String>{
    'serial_no_mother',
    'registration_no_mother',
    'health_facility',
    'nhis_no',
    'mother_name',
    'mother_date_birth',
    'mother_age',
    'mother_address',
    'mother_landmark',
    'mother_sub_district',
    'mother_district',
    'mother_region',
    'mother_telephone',
    'mother_marital_status',
    'mother_educational_status',
    'mother_occupation',
    'delivery_facility_name',
    'facility_name',
    // Geographic/demographic duplicate fields already captured in patient registration
    'spouse_address',
    'spouse_landmark',
    'spouse_sub_district',
    'spouse_district',
    'spouse_region',
    'spouse_date_birth',
  };

  /// The printed staff name and phone are references to the facility staff
  /// directory, not a second copy of a staff member's identity.
  static const _staffReferenceKeys = <String>{
    'midwife_doctor_name',
    'midwife_doctor_phone',
  };

  static const _blockAPageId = 'page_03';
  static const _blockASectionId = 'mother_book_registration';

  static const _childMpiKeys = <String>{
    'serial_no_child',
    'registration_no_child',
    'child_name',
    'birth_date',
    'nhis_number',
  };

  /// Authoritative Eight Stages of the Ghana MCH ANC Record Book.
  static const ancStageMetadata = <String, (String, String)>{
    'page_03': ('Stage 1', 'Family Identification and Transfer'),
    'page_04': ('Stage 2', 'Pregnancy History'),
    'page_05': ('Stage 3', 'Health History and Initial Examination'),
    'page_06': ('Stage 4', 'Current Pregnancy Investigations'),
    'page_07': ('Stage 5', 'Antenatal Records'),
    'page_08': ('Stage 6', 'Td, Malaria Prevention, IPTp and Deworming'),
    'page_09': ('Stage 7', 'Counselling and Nutrition'),
    'page_10': ('Stage 8', 'ANC Progress Notes'),
  };

  final Map<String, dynamic> _values = {};
  final Map<String, int> _rows = {};
  final Map<String, String> _errors = {};
  late PregnancyRecord _pregnancy;
  _RecordBookPackChoice _choice = _packs.first;
  Map<String, dynamic>? _pack;
  String? _selectedPageId;
  bool _loading = true;
  bool _saving = false;
  String? _status;
  Timer? _autoSaveDebounceTimer;
  DateTime? _lastAutoSaveTime;

  @override
  void dispose() {
    _autoSaveDebounceTimer?.cancel();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _pregnancy = widget.pregnancy ?? _initDraftPregnancy();
    _selectedPageId = widget.initialPageId ??
        (widget.mode == AncWorkflowMode.contact
            ? 'page_07'
            : (widget.mode == AncWorkflowMode.booking ? 'page_03' : null));
    _loadPack(_choice);
  }

  PregnancyRecord _initDraftPregnancy() {
    final now = DateTime.now();
    final defaultLmp = now.subtract(const Duration(days: 56));
    final defaultEdd = AncSchemaDomainMapper.calculateEdd(defaultLmp);
    return PregnancyRecord(
      id: 'preg-${widget.patient.id}-${now.millisecondsSinceEpoch}',
      patientId: widget.patient.id,
      registeredDate: now,
      lmpDate: AncSchemaDomainMapper.formatDate(defaultLmp),
      eddDate: AncSchemaDomainMapper.formatDate(defaultEdd),
      gravida: 1,
      parity: 0,
      abortions: 0,
      isReferred: widget.patient.isExternalFacilityPatient,
      referringFacility: widget.patient.externalFacilityName,
    );
  }

  Future<void> _loadPack(_RecordBookPackChoice choice) async {
    setState(() {
      _loading = true;
      _choice = choice;
      if (widget.initialPageId == null && widget.mode == AncWorkflowMode.full) {
        _selectedPageId = null;
      }
      _status = null;
      _values.clear();
      _rows.clear();
      _errors.clear();
    });
    try {
      final content = await rootBundle.loadString(choice.asset);
      final pack = Map<String, dynamic>.from(jsonDecode(content) as Map);
      final manifest = Map<String, dynamic>.from(pack['manifest'] as Map);
      final stored = _pregnancy.recordBookForms[manifest['id']];
      if (stored is Map) _restore(Map<String, dynamic>.from(stored));

      if (manifest['id'] == AncSchemaDomainMapper.ancFormId) {
        final visits = await HealthCentreLocalStore.instance.maternal
            .getAncVisits(pregnancyId: _pregnancy.id);
        final hydrated = AncSchemaDomainMapper.populateSchemaValues(
          pregnancy: _pregnancy,
          visits: visits,
          patient: widget.patient,
        );
        for (final entry in hydrated.entries) {
          _values.putIfAbsent(entry.key, () => entry.value);
        }

        final pastCount =
            _countRowsFor('page_04.obstetric_history.previous_pregnancies');
        if (pastCount > 0) {
          _rows['page_04.obstetric_history.previous_pregnancies'] = pastCount;
        }
        final invCount =
            _countRowsFor('page_06.investigations.investigation_results');
        if (invCount > 0) {
          _rows['page_06.investigations.investigation_results'] = invCount;
        }
        var visitCount =
            _countRowsFor('page_07.antenatal_records.antenatal_visits');
        if (widget.mode == AncWorkflowMode.contact) {
          visitCount = (visitCount == 0 ? 1 : visitCount + 1);
        }
        if (visitCount > 0) {
          _rows['page_07.antenatal_records.antenatal_visits'] = visitCount;
        }
      }

      if (!mounted) return;
      setState(() {
        _pack = pack;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _status = 'The supplied record-book pack could not be opened.';
      });
    }
  }

  int _countRowsFor(String tableKey) {
    var maxIdx = -1;
    for (final k in _values.keys) {
      if (k.startsWith('$tableKey.')) {
        final rest = k.substring(tableKey.length + 1);
        final slash = rest.indexOf('.');
        final idxStr = slash != -1 ? rest.substring(0, slash) : rest;
        final idx = int.tryParse(idxStr);
        if (idx != null && idx > maxIdx) maxIdx = idx;
      }
    }
    return maxIdx >= 0 ? maxIdx + 1 : 0;
  }

  void _restore(Map<String, dynamic> stored) {
    final data = stored['data'];
    if (data is! Map) return;
    for (final pageEntry in data.entries) {
      if (pageEntry.value is! Map) continue;
      for (final sectionEntry in (pageEntry.value as Map).entries) {
        if (sectionEntry.value is! Map) continue;
        for (final fieldEntry in (sectionEntry.value as Map).entries) {
          final key = '${pageEntry.key}.${sectionEntry.key}.${fieldEntry.key}';
          if (fieldEntry.value is List) {
            final rows = fieldEntry.value as List;
            if (rows.isNotEmpty && rows.first is! Map) {
              _values[key] = List<String>.from(rows.map((e) => e.toString()));
              continue;
            }
            _rows[key] = rows.length;
            for (var i = 0; i < rows.length; i++) {
              if (rows[i] is! Map) continue;
              for (final cell in (rows[i] as Map).entries) {
                _values['$key.$i.${cell.key}'] = cell.value;
              }
            }
          } else {
            _values[key] = fieldEntry.value;
          }
        }
      }
    }
  }

  Map<String, dynamic> get _manifest =>
      Map<String, dynamic>.from(_pack!['manifest'] as Map);

  List<Map<String, dynamic>> get _pages =>
      ((_pack!['form'] as Map)['pages'] as List)
          .map((page) => Map<String, dynamic>.from(page as Map))
          .toList();

  Map<String, dynamic> _payload() {
    final data = <String, dynamic>{};
    for (final entry in _values.entries) {
      if (entry.value == null || entry.value == '') continue;
      final keys = entry.key.split('.');
      if (keys.length < 3) continue;
      final page = data.putIfAbsent(keys[0], () => <String, dynamic>{})
          as Map<String, dynamic>;
      final section = page.putIfAbsent(keys[1], () => <String, dynamic>{})
          as Map<String, dynamic>;
      if (keys.length == 3) {
        section[keys[2]] = entry.value;
        continue;
      }
      if (keys.length != 5) continue;
      final rowIndex = int.tryParse(keys[3]);
      if (rowIndex == null || rowIndex < 0 || rowIndex > 500) continue;
      final rows = section.putIfAbsent(keys[2], () => <Map<String, dynamic>>[])
          as List<Map<String, dynamic>>;
      while (rows.length <= rowIndex) {
        rows.add(<String, dynamic>{});
      }
      rows[rowIndex][keys[4]] = entry.value;
    }
    return data;
  }

  void _set(String path, dynamic value) {
    setState(() {
      _values[path] = value;
      _errors.remove(path);
      _status = null;
    });

    _autoSaveDebounceTimer?.cancel();
    _autoSaveDebounceTimer = Timer(const Duration(milliseconds: 700), () {
      if (mounted) {
        _save(validate: false, isSilentAutoSave: true);
      }
    });
  }

  bool _visible(Map<String, dynamic> item) =>
      _ruleMatches(item['visible_when']);

  bool _isPrimigravida() {
    final gravRaw = _values['page_04.obstetric_history.number_pregnancies'] ??
        _pregnancy.gravida;
    final grav = int.tryParse(gravRaw.toString());
    final parRaw =
        _values['page_04.obstetric_history.number_births'] ?? _pregnancy.parity;
    final par = int.tryParse(parRaw.toString()) ?? 0;
    final spontRaw =
        _values['page_04.obstetric_history.number_abortions_spontaneous'] ??
            _pregnancy.spontaneousAbortions;
    final spont = int.tryParse(spontRaw.toString()) ?? 0;
    final indRaw =
        _values['page_04.obstetric_history.number_abortions_induced'] ??
            _pregnancy.inducedAbortions;
    final ind = int.tryParse(indRaw.toString()) ?? 0;

    if (grav == 1) return true;
    if (par == 0 && (spont + ind) == 0 && (grav == null || grav <= 1))
      return true;
    return false;
  }

  bool _isItemVisible(
    String pageId,
    String sectionId,
    Map<String, dynamic> item,
  ) {
    if (!_ruleMatches(item['visible_when'])) return false;

    // 1. Stage 1 (page_03: care_entry)
    // If client is not referred/transferred from another facility, hide all transfer fields
    if (pageId == 'page_03' && sectionId == 'care_entry') {
      final key = item['key']?.toString() ?? '';
      if (key == 'is_transferred_in') return true;
      final transferVal = _values['page_03.care_entry.is_transferred_in']
              ?.toString()
              .toLowerCase() ??
          '';
      if (!transferVal.contains('yes')) {
        return false;
      }
      // When transferred in, show only facility name and prior visit count for reporting
      if (key == 'source_facility_name' ||
          key == 'source_facility_visit_count') {
        return true;
      }
      return false;
    }

    // 2. Stage 3 (page_05: first_visit_physical_exam)
    // Abnormal details only show when Abnormal is chosen!
    if (pageId == 'page_05' && sectionId == 'first_visit_physical_exam') {
      final key = item['key']?.toString() ?? '';
      if (key.endsWith('_abnormal_details')) {
        final baseKey = key.replaceAll('_abnormal_details', '');
        final baseVal =
            _values['page_05.first_visit_physical_exam.$baseKey']?.toString();
        if (baseVal != 'Abnormal') {
          return false;
        }
      }
    }

    // 3. Stage 3 (page_05: social_risk_factors)
    // Details only show when Yes is chosen!
    if (pageId == 'page_05' && sectionId == 'social_risk_factors') {
      final key = item['key']?.toString() ?? '';
      if (key == 'alcohol_details') {
        final val = _values['page_05.social_risk_factors.alcohol']?.toString();
        if (val != 'Yes') return false;
      } else if (key == 'smoking_details') {
        final val = _values['page_05.social_risk_factors.smoking']?.toString();
        if (val != 'Yes') return false;
      }
    }

    // 4. Stage 3 (page_05: medical_surgical_history)
    if (pageId == 'page_05' && sectionId == 'medical_surgical_history') {
      final key = item['key']?.toString() ?? '';
      if (key == 'allergies_details') {
        final val =
            _values['page_05.medical_surgical_history.allergies_drug_food']
                ?.toString();
        if (val != 'Yes') return false;
      } else if (key == 'medication_history_details') {
        final val =
            _values['page_05.medical_surgical_history.medication_history']
                ?.toString();
        if (val != 'Yes') return false;
      }
    }

    // 5. Stage 3 (page_05: infant_feeding)
    if (pageId == 'page_05' && sectionId == 'infant_feeding') {
      if (_isPrimigravida()) return false;
      final key = item['key']?.toString() ?? '';
      if (key == 'breastfed_if_yes_how_long' ||
          key == 'duration_breastfeeding') {
        final val =
            _values['page_05.infant_feeding.breastfed_last_child']?.toString();
        if (val != 'Yes') return false;
      } else if (key == 'if_no_breastfeeding_reason') {
        final val =
            _values['page_05.infant_feeding.breastfed_last_child']?.toString();
        if (val != 'No') return false;
      } else if (key == 'if_less_six_months_reason') {
        final val =
            _values['page_05.infant_feeding.exclusively_breastfed_last_child']
                ?.toString();
        if (val != 'No') return false;
      }
    }

    return true;
  }

  bool _isMpiField(Map<String, dynamic> item) =>
      _mpiKeys.contains(item['key']) ||
      (widget.linkedChild != null && _childMpiKeys.contains(item['key']));

  bool _isStaffReferenceField(Map<String, dynamic> item) =>
      _staffReferenceKeys.contains(item['key']);

  bool _ruleMatches(dynamic expression) {
    if (expression == null) return true;
    if (expression is! Map) return false;
    final expressionMap = Map<String, dynamic>.from(expression);
    switch (expressionMap['op']) {
      case 'and':
        return (expressionMap['args'] as List)
            .every((value) => _ruleMatches(value));
      case 'or':
        return (expressionMap['args'] as List)
            .any((value) => _ruleMatches(value));
      case 'not':
        return !_ruleMatches(expressionMap['arg']);
      case 'eq':
        return _values[expressionMap['path']] == expressionMap['value'];
      case 'ne':
        return _values[expressionMap['path']] != expressionMap['value'];
      case 'exists':
        final current = _values[expressionMap['path']];
        return current != null && current != '';
      case 'in':
        return expressionMap['values'] is List &&
            (expressionMap['values'] as List)
                .contains(_values[expressionMap['path']]);
      case 'gt':
      case 'gte':
      case 'lt':
      case 'lte':
        final current = _values[expressionMap['path']];
        final expected = expressionMap['value'];
        if (current is! num || expected is! num) return false;
        return switch (expressionMap['op']) {
          'gt' => current > expected,
          'gte' => current >= expected,
          'lt' => current < expected,
          _ => current <= expected,
        };
      default:
        return false;
    }
  }

  String? _fieldError(Map<String, dynamic> item, String path) {
    final value = _values[path];
    final validation = item['validation'] is Map
        ? Map<String, dynamic>.from(item['validation'] as Map)
        : const <String, dynamic>{};
    final required = validation['required'] == true ||
        (validation['required_when'] != null &&
            _ruleMatches(validation['required_when']));
    if (required && (value == null || value == '')) return 'Required';
    if (value == null || value == '') return null;
    if (item['widget'] == 'number' && value is! num) return 'Enter a number';
    if (validation['minimum'] is num &&
        value is num &&
        value < validation['minimum']) return 'Below minimum';
    if (validation['maximum'] is num &&
        value is num &&
        value > validation['maximum']) return 'Above maximum';
    final options = item['printed_options'];
    final isSex = item['key'] == 'child_sex' || item['key'] == 'sex';
    final effectiveOptions =
        isSex ? const ['Male', 'Female', 'M', 'F'] : options;
    if ((item['widget'] == 'select' || options != null) &&
        effectiveOptions is List &&
        !effectiveOptions.contains(value)) return 'Choose a listed option';
    return null;
  }

  bool _validate() {
    final nextErrors = <String, String>{};
    for (final page in _pages) {
      final pageId = page['id'].toString();
      for (final sectionRaw in page['sections'] as List) {
        final section = Map<String, dynamic>.from(sectionRaw as Map);
        final sectionId = section['id'].toString();
        for (final itemRaw in section['items'] as List) {
          final item = Map<String, dynamic>.from(itemRaw as Map);
          if (item['kind'] != 'field' ||
              _isMpiField(item) ||
              _isStaffReferenceField(item) ||
              !_isItemVisible(pageId, sectionId, item)) continue;
          final path = '${page['id']}.${section['id']}.${item['key']}';
          final error = _fieldError(item, path);
          if (error != null) nextErrors[path] = error;
        }
      }
    }
    setState(() {
      _errors
        ..clear()
        ..addAll(nextErrors);
      _status = nextErrors.isEmpty
          ? 'All supported required fields are complete.'
          : '${nextErrors.length} field${nextErrors.length == 1 ? '' : 's'} need attention.';
    });
    return nextErrors.isEmpty;
  }

  Future<void> _save({
    required bool validate,
    String? successMessage,
    bool isSilentAutoSave = false,
  }) async {
    if (_saving) return;
    if (validate && !_validate()) return;
    if (!isSilentAutoSave) {
      setState(() => _saving = true);
    }
    try {
      final payloadData = _payload();
      final manifestId = _manifest['id'] as String;

      if (manifestId == AncSchemaDomainMapper.ancFormId) {
        final projectedPregnancy = AncSchemaDomainMapper.projectPregnancyRecord(
          base: _pregnancy,
          schemaData: payloadData,
          patient: widget.patient,
        );
        final savedPreg = await HealthCentreLocalStore.instance.maternal
            .savePregnancy(projectedPregnancy);
        _pregnancy = savedPreg;

        final worker =
            await HealthCentreLocalStore.instance.workers.getActiveWorker();
        if (worker != null) {
          final existingVisits = await HealthCentreLocalStore.instance.maternal
              .getAncVisits(pregnancyId: savedPreg.id);
          final projectedVisits = AncSchemaDomainMapper.projectAncVisits(
            pregnancy: savedPreg,
            schemaData: payloadData,
            workerId: worker.id,
            existingVisits: existingVisits,
          );
          for (final v in projectedVisits) {
            try {
              await HealthCentreLocalStore.instance.maternal.recordAncVisit(v);
            } catch (_) {
              // Ignore duplicate
            }
          }
        }
        widget.onSaved(savedPreg);
      } else {
        final forms = Map<String, dynamic>.from(_pregnancy.recordBookForms);
        forms[manifestId] = {
          'version': _manifest['version'],
          'savedAt': DateTime.now().toIso8601String(),
          'data': payloadData,
        };
        final saved = await HealthCentreLocalStore.instance.maternal
            .savePregnancy(_pregnancy.copyWith(recordBookForms: forms));
        _pregnancy = saved;
        widget.onSaved(saved);
      }

      if (!mounted) return;
      setState(() {
        _lastAutoSaveTime = DateTime.now();
        if (!isSilentAutoSave) {
          _status = successMessage ??
              (validate
                  ? 'Record-book section saved locally.'
                  : 'Draft saved locally. You can return to complete it.');
        }
      });
    } catch (e) {
      if (!mounted) return;
      if (!isSilentAutoSave) {
        setState(() => _status = 'Could not save this record-book draft: $e');
      }
    } finally {
      if (mounted && !isSilentAutoSave) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bodyContent = _loading
        ? const Center(child: CircularProgressIndicator())
        : _pack == null
            ? Center(child: Text(_status ?? 'Record-book form unavailable.'))
            : ListView(
                padding: const EdgeInsets.all(GSSpacing.md),
                children: [
                  _identityCard(context),
                  if (widget.linkedChild != null) ...[
                    const SizedBox(height: GSSpacing.sm),
                    _childIdentityCard(context, widget.linkedChild!),
                  ],
                  const SizedBox(height: GSSpacing.md),
                  _formPicker(context),
                  if (_status != null) ...[
                    const SizedBox(height: GSSpacing.sm),
                    _statusBanner(context),
                  ],
                  const SizedBox(height: GSSpacing.md),
                  _pageSelector(context),
                  const SizedBox(height: GSSpacing.md),
                  _renderPackPages(context),
                  const SizedBox(height: GSSpacing.lg),
                  _bottomActions(context),
                  const SizedBox(height: GSSpacing.xl),
                ],
              );

    if (widget.isEmbedded) {
      return bodyContent;
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Maternal Health Record Book'),
        leading: widget.onBack != null
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: widget.onBack,
              )
            : null,
        actions: [
          TextButton.icon(
            onPressed:
                _loading || _saving ? null : () => _save(validate: false),
            icon: const Icon(Icons.save_outlined),
            label: const Text('Save draft'),
          ),
        ],
      ),
      body: bodyContent,
    );
  }

  Widget _identityCard(BuildContext context) {
    final facility = HealthCentreLocalStore.instance.currentFacility;
    final age = widget.patient.ageYears;
    final nok = widget.patient.nextOfKinName;
    final nokRel = widget.patient.nextOfKinRelationship;
    final nokPhone = widget.patient.nextOfKinPhone;
    final nokDisplay = (nok != null && nok.isNotEmpty)
        ? '$nok${nokRel != null ? ' ($nokRel)' : ''}${nokPhone != null ? ' · $nokPhone' : ''}'
        : null;

    final details = <(String, String)>[
      ('Client', widget.patient.fullName),
      ('Folder number', widget.patient.folderNumber),
      ('Date of birth / age', '${widget.patient.dateOfBirth} · $age years'),
      ('NHIS / HIN', widget.patient.nhisNumber ?? 'Not recorded'),
      ('Telephone', widget.patient.phone ?? 'Not recorded'),
      ('Community / Landmark', widget.patient.community ?? 'Not recorded'),
      if (nokDisplay != null) ('Nearest relative / Next of kin', nokDisplay),
      ('Marital status', widget.patient.maritalStatus),
      ('Education', widget.patient.education),
      ('Occupation', widget.patient.occupation),
      ('Facility', facility?.name ?? 'Not recorded'),
    ];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(GSSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.badge_outlined, size: 20),
                const SizedBox(width: GSSpacing.xs),
                Expanded(
                  child: Text(
                    'MPI client identity — read only',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: GSSpacing.xs),
            const Text(
              'The printed mother and facility identity fields are supplied by the master patient index. Enter only the remaining record-book information below.',
            ),
            const SizedBox(height: GSSpacing.sm),
            Wrap(
              spacing: GSSpacing.sm,
              runSpacing: GSSpacing.sm,
              children: [
                for (final detail in details)
                  SizedBox(
                    width: 240,
                    child: _identityValue(detail.$1, detail.$2),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _identityValue(String label, String value) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 12)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      );

  Widget _childIdentityCard(BuildContext context, Patient child) => Card(
        child: Padding(
          padding: const EdgeInsets.all(GSSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Linked child MPI identity — read only',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: GSSpacing.xs),
              const Text(
                'Forms G–H use the linked child record. Identity is not entered a second time.',
              ),
              const SizedBox(height: GSSpacing.sm),
              Wrap(
                spacing: GSSpacing.sm,
                runSpacing: GSSpacing.sm,
                children: [
                  SizedBox(
                      width: 240,
                      child: _identityValue('Child', child.fullName)),
                  SizedBox(
                      width: 240,
                      child:
                          _identityValue('Folder number', child.folderNumber)),
                  SizedBox(
                    width: 240,
                    child: _identityValue('Date of birth', child.dateOfBirth),
                  ),
                  SizedBox(
                    width: 240,
                    child: _identityValue(
                        'NHIS / HIN', child.nhisNumber ?? 'Not recorded'),
                  ),
                ],
              ),
            ],
          ),
        ),
      );

  Widget _formPicker(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Record-book section',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: GSSpacing.xs),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final pack in _packs)
                  Padding(
                    padding: const EdgeInsets.only(right: GSSpacing.sm),
                    child: ChoiceChip(
                      selected: pack == _choice,
                      avatar: Icon(pack.icon, size: 18),
                      label: Text('${pack.forms}: ${pack.title}'),
                      onSelected: (_) => _loadPack(pack),
                    ),
                  ),
              ],
            ),
          ),
        ],
      );

  Widget _statusBanner(BuildContext context) => Container(
        padding: const EdgeInsets.all(GSSpacing.sm),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.secondaryContainer,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(_status!),
      );

  Widget _pageSelector(BuildContext context) {
    final pages = _pages;
    if (pages.isEmpty) return const SizedBox.shrink();

    // The ANC pack is a care-delivery pathway, not a set of unrelated paper
    // pages. Retain printed page numbers in the record, while navigation uses
    // the clinical sequence that a midwife follows during care.
    final isAncPathway = _manifest['id'] == AncSchemaDomainMapper.ancFormId;
    final isGuidedAncFlow = isAncPathway && widget.mode != AncWorkflowMode.full;
    final selectedStage =
        _selectedPageId == null ? null : ancStageMetadata[_selectedPageId];

    final firstPrinted = pages.first['printed_page'];
    final lastPrinted = pages.last['printed_page'];
    final allPagesLabel = (firstPrinted != null && lastPrinted != null)
        ? 'All Pages ($firstPrinted–$lastPrinted)'
        : 'All Pages';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isGuidedAncFlow
              ? 'Eight-stage ANC care pathway'
              : 'Ghana Health Service MCH Record Book Pages',
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        if (isGuidedAncFlow) ...[
          const SizedBox(height: 2),
          Text(
            selectedStage == null
                ? 'Complete the stages in clinical order. Your work is saved as you continue.'
                : '${selectedStage.$1} of 8 · ${selectedStage.$2}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
        const SizedBox(height: GSSpacing.xs),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              if (!isGuidedAncFlow)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: FilterChip(
                    selected: _selectedPageId == null,
                    label: Text(allPagesLabel),
                    onSelected: (_) => setState(() => _selectedPageId = null),
                  ),
                ),
              for (var i = 0; i < pages.length; i++) ...[
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: FilterChip(
                    selected: _selectedPageId == pages[i]['id'],
                    label: Text(
                      isGuidedAncFlow &&
                              ancStageMetadata[pages[i]['id']] != null
                          ? ancStageMetadata[pages[i]['id']]!.$1
                          : (pages[i]['printed_page'] != null
                              ? 'Page ${pages[i]['printed_page']}'
                              : 'Page ${i + 1}'),
                    ),
                    tooltip: ancStageMetadata[pages[i]['id']] != null
                        ? '${ancStageMetadata[pages[i]['id']]!.$1}: ${ancStageMetadata[pages[i]['id']]!.$2}'
                        : pages[i]['title']?.toString(),
                    onSelected: (_) => setState(
                      () => _selectedPageId = pages[i]['id'] as String?,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _renderPackPages(BuildContext context) {
    final pages = _selectedPageId == null
        ? _pages
        : _pages.where((p) => p['id'] == _selectedPageId).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < pages.length; i++)
          _renderPage(context, pages[i], open: true),
      ],
    );
  }

  Widget _pageBanner(Map<String, dynamic> page) {
    return Container(
      margin: const EdgeInsets.only(bottom: GSSpacing.sm),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            page['title']?.toString() ?? '',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'MCH Record Book${page['printed_page'] != null ? ' · Printed page ${page['printed_page']}' : ''}',
            style: const TextStyle(
              fontSize: 12.5,
              color: Color(0xFF64748B),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _renderPage(
    BuildContext context,
    Map<String, dynamic> page, {
    required bool open,
  }) {
    final pageId = page['id'].toString();
    final sections = (page['sections'] as List)
        .map((s) => Map<String, dynamic>.from(s as Map))
        .toList();

    return Container(
      margin: const EdgeInsets.only(bottom: GSSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _pageBanner(page),
          for (final section in sections)
            _renderSection(context, pageId, section, page),
        ],
      ),
    );
  }

  Widget _renderSection(
    BuildContext context,
    String pageId,
    Map<String, dynamic> section,
    Map<String, dynamic> page,
  ) {
    final sectionId = section['id'].toString();
    final groups = (section['groups'] is List)
        ? (section['groups'] as List)
            .map((g) => Map<String, dynamic>.from(g as Map))
            .toList()
        : <Map<String, dynamic>>[];
    final items = (section['items'] as List)
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();

    // 1. If this is Block A on page_03, render dedicated Block A for full workflow parity
    if (pageId == _blockAPageId && sectionId == _blockASectionId) {
      return Card(
        margin: const EdgeInsets.only(bottom: GSSpacing.md),
        child: ExpansionTile(
          initiallyExpanded: true,
          title: Text(page['title']?.toString() ?? 'A. Family Identification'),
          subtitle: const Text(
              'Complete this record-book block, then continue when ready.'),
          children: [
            _blockA(context, page),
          ],
        ),
      );
    }

    // 2. If the section defines UI groups, render each group in an accent card
    if (groups.isNotEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final group in groups)
            _renderGroupCard(context, pageId, sectionId, group, items),
        ],
      );
    }

    // 3. Otherwise, render the section itself in a structured accent card
    return _groupCard(
      context: context,
      title: section['title']?.toString() ?? sectionId,
      initiallyExpanded: false,
      children: [
        for (final item in items)
          if (_isItemVisible(pageId, sectionId, item) &&
              !_isMpiField(item) &&
              !_isStaffReferenceField(item))
            Padding(
              padding: const EdgeInsets.only(bottom: GSSpacing.sm),
              child: _item(pageId, sectionId, item),
            ),
      ],
    );
  }

  Widget _renderGroupCard(
    BuildContext context,
    String pageId,
    String sectionId,
    Map<String, dynamic> group,
    List<Map<String, dynamic>> items,
  ) {
    final groupTitle = group['title']?.toString() ?? '';
    final groupKeys = (group['keys'] is List)
        ? (group['keys'] as List).map((k) => k.toString()).toSet()
        : <String>{};
    final groupOpen = false;

    final matchedItems = items.where((it) {
      final key = it['key']?.toString();
      return key != null && groupKeys.contains(key);
    }).toList();

    return _groupCard(
      context: context,
      title: groupTitle,
      initiallyExpanded: groupOpen,
      children: [
        if (groupKeys.contains('previous_pregnancies')) ...[
          _buildPreviousPregnanciesTable(
            pageId,
            sectionId,
            items.firstWhere(
              (it) => it['key'] == 'previous_pregnancies',
              orElse: () =>
                  const {'key': 'previous_pregnancies', 'columns': []},
            ),
          ),
        ] else if (groupKeys.contains('major_risk_factors')) ...[
          _buildMajorRiskFactors(
            pageId,
            sectionId,
            items.firstWhere(
              (it) => it['key'] == 'major_risk_factors',
              orElse: () => const {'key': 'major_risk_factors'},
            ),
          ),
        ] else ...[
          for (final item in matchedItems)
            if (_isItemVisible(pageId, sectionId, item) &&
                !_isMpiField(item) &&
                !_isStaffReferenceField(item))
              Padding(
                padding: const EdgeInsets.only(bottom: GSSpacing.sm),
                child: _item(pageId, sectionId, item),
              ),
        ],
      ],
    );
  }

  Widget _groupCard({
    required BuildContext context,
    required String title,
    required List<Widget> children,
    bool initiallyExpanded = false,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: GSSpacing.md),
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: const BorderSide(color: Color(0x59F43F5E)),
        ),
        elevation: 0.5,
        // ignore: deprecated_member_use
        shadowColor: Colors.black.withOpacity(0.04),
        clipBehavior: Clip.antiAlias,
        child: Container(
          decoration: const BoxDecoration(
            border: Border(
              left: BorderSide(color: Color(0xFFE11D48), width: 3.5),
            ),
          ),
          child: Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              initiallyExpanded: initiallyExpanded,
              tilePadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              title: Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: Color(0xFF0F172A),
                ),
              ),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: children,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMajorRiskFactors(
    String pageId,
    String sectionId,
    Map<String, dynamic> item,
  ) {
    final path = '$pageId.$sectionId.${item['key']}';
    final otherPath = '$pageId.$sectionId.major_risk_factors_other';
    final current = (_values[path] is List)
        ? List<String>.from(_values[path] as List)
        : <String>[];
    final options = (item['printed_options'] is List &&
            (item['printed_options'] as List).isNotEmpty)
        ? (item['printed_options'] as List).map((o) => o.toString()).toList()
        : const [
            'Previous CS',
            'Grand multiparity',
            'Previous Post-Partum Haemorrhage',
            'Previous Pregnancy Induced Hypertension',
            'Myomectomy',
            'Sickle cell disease (SS, SC, CC)',
            'Other (specify)',
          ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Major Risk Factors',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: Color(0xFF0F172A),
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Tick applicable major risk factors below:',
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w500,
            color: Color(0xFF64748B),
          ),
        ),
        const SizedBox(height: 10),
        for (final option in options)
          Builder(
            builder: (context) {
              final isChecked = current.contains(option);
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(
                  color: isChecked ? const Color(0xFFFFF1F2) : Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isChecked
                        ? const Color(0xFFE11D48)
                        : const Color(0xFFCBD5E1),
                    width: isChecked ? 1.5 : 1.0,
                  ),
                ),
                child: InkWell(
                  onTap: () {
                    setState(() {
                      final list = List<String>.from(current);
                      if (isChecked) {
                        list.remove(option);
                        if (option == 'Other (specify)') {
                          _values.remove(otherPath);
                        }
                      } else {
                        list.add(option);
                      }
                      _values[path] = list;
                    });
                  },
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 24,
                          height: 24,
                          child: Checkbox(
                            value: isChecked,
                            activeColor: const Color(0xFFE11D48),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(4),
                            ),
                            onChanged: (checked) {
                              setState(() {
                                final list = List<String>.from(current);
                                if (checked == true) {
                                  if (!list.contains(option)) list.add(option);
                                } else {
                                  list.remove(option);
                                  if (option == 'Other (specify)') {
                                    _values.remove(otherPath);
                                  }
                                }
                                _values[path] = list;
                              });
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            option,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight:
                                  isChecked ? FontWeight.w700 : FontWeight.w500,
                              color: isChecked
                                  ? const Color(0xFF9F1239)
                                  : const Color(0xFF0F172A),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        if (current.contains('Other (specify)')) ...[
          const SizedBox(height: 6),
          TextFormField(
            key: ValueKey(otherPath),
            initialValue: _values[otherPath]?.toString() ?? '',
            decoration: const InputDecoration(
              labelText: 'Other (specify)',
              hintText: 'Enter other major obstetric or surgical risk factors',
              border: OutlineInputBorder(),
            ),
            onChanged: (val) => _set(otherPath, val),
          ),
        ],
      ],
    );
  }

  Widget _buildPreviousPregnanciesTable(
    String pageId,
    String sectionId,
    Map<String, dynamic> table,
  ) {
    final key = '$pageId.$sectionId.${table['key']}';
    final count = _rows[key] ?? 1;
    final columns = (table['columns'] is List)
        ? (table['columns'] as List)
            .map((c) => Map<String, dynamic>.from(c as Map))
            .toList()
        : <Map<String, dynamic>>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_isPrimigravida())
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFF0FDF4),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFBBF7D0)),
            ),
            child: const Row(
              children: [
                Icon(Icons.info_outline, color: Color(0xFF16A34A), size: 18),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Primigravida (First pregnancy) — Previous pregnancies do not include current pregnancy. Only document if client had prior deliveries or losses.',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF166534),
                    ),
                  ),
                ),
              ],
            ),
          ),
        const Text(
          'Enter one previous pregnancy or pregnancy loss at a time. Add another only when needed. Include current pregnancy in total pregnancies above.',
          style: TextStyle(
            fontSize: 13,
            color: Color(0xFF64748B),
          ),
        ),
        const SizedBox(height: 12),
        for (var row = 0; row < count; row++)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            child: Material(
              color: const Color(0xFFF8FAFC),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
                side: const BorderSide(color: Color(0xFFE2E8F0)),
              ),
              clipBehavior: Clip.antiAlias,
              child: ExpansionTile(
                initiallyExpanded: true,
                title: Text(
                  'Previous pregnancy ${row + 1}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: Color(0xFF0F172A),
                  ),
                ),
                children: [
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      children: [
                        for (final col
                            in columns.where((c) => c['key'] != 'no'))
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _input(col, '$key.$row.${col['key']}'),
                          ),
                        if (count > 1)
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton.icon(
                              onPressed: () {
                                setState(() {
                                  for (var i = row; i < count - 1; i++) {
                                    for (final col in columns) {
                                      final k = col['key']?.toString();
                                      if (k == null) continue;
                                      _values['$key.$i.$k'] =
                                          _values['$key.${i + 1}.$k'];
                                    }
                                  }
                                  for (final col in columns) {
                                    final k = col['key']?.toString();
                                    if (k == null) continue;
                                    _values.remove('$key.${count - 1}.$k');
                                  }
                                  _rows[key] = count - 1;
                                });
                              },
                              icon: const Icon(Icons.delete_outline,
                                  size: 16, color: Colors.red),
                              label: const Text('Remove this entry',
                                  style: TextStyle(color: Colors.red)),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        OutlinedButton(
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 12),
          ),
          onPressed: () => setState(() {
            _rows[key] = count + 1;
          }),
          child: const Text('Add another entry'),
        ),
      ],
    );
  }

  Widget _bottomActions(BuildContext context) {
    final pages = _pages;
    final currentIndex = _selectedPageId == null
        ? -1
        : pages.indexWhere((p) => p['id'] == _selectedPageId);
    final isAncPathway = _manifest['id'] == AncSchemaDomainMapper.ancFormId;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_selectedPageId != null && currentIndex >= 0) ...[
          Row(
            children: [
              if (currentIndex > 0)
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    onPressed: () => setState(() {
                      _selectedPageId = pages[currentIndex - 1]['id'] as String;
                    }),
                    icon: const Icon(Icons.arrow_back, size: 16),
                    label:
                        Text(isAncPathway ? 'Previous stage' : 'Previous page'),
                  ),
                ),
              if (currentIndex > 0 && currentIndex < pages.length - 1)
                const SizedBox(width: 12),
              if (currentIndex < pages.length - 1 &&
                  _selectedPageId != _blockAPageId)
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF0F172A),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    onPressed: () {
                      _save(validate: false);
                      setState(() {
                        _selectedPageId =
                            pages[currentIndex + 1]['id'] as String;
                      });
                    },
                    icon: const Icon(Icons.arrow_forward, size: 16),
                    label: Text(
                      currentIndex + 1 < pages.length &&
                              ancStageMetadata[pages[currentIndex + 1]['id']] !=
                                  null
                          ? 'Continue to ${ancStageMetadata[pages[currentIndex + 1]['id']]!.$1} →'
                          : 'Next page →',
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: GSSpacing.md),
        ],
        Container(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                _saving ? Icons.sync : Icons.check_circle_outline,
                size: 15,
                color: _saving ? Colors.orange : const Color(0xFF16A34A),
              ),
              const SizedBox(width: 6),
              Text(
                _saving
                    ? 'Saving offline…'
                    : (_lastAutoSaveTime != null
                        ? 'All entries saved offline (${_lastAutoSaveTime!.hour.toString().padLeft(2, '0')}:${_lastAutoSaveTime!.minute.toString().padLeft(2, '0')})'
                        : 'All entries save automatically to device memory'),
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF64748B),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: GSSpacing.sm),
        FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFFE11D48),
            padding: const EdgeInsets.symmetric(vertical: 14),
          ),
          onPressed: _saving ? null : () => _save(validate: true),
          icon: _saving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.white),
                )
              : const Icon(Icons.check_circle_outline),
          label: Text(
            _saving ? 'Saving…' : 'Validate and save ${_choice.forms}',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }

  Widget _blockA(BuildContext context, Map<String, dynamic> page) {
    final sections = (page['sections'] as List)
        .map((value) => Map<String, dynamic>.from(value as Map))
        .where((section) => section['id'] == _blockASectionId)
        .toList();
    if (sections.isEmpty) return const SizedBox.shrink();
    final section = sections.single;
    final editableItems = (section['items'] as List)
        .map((value) => Map<String, dynamic>.from(value as Map))
        .where((item) =>
            item['kind'] == 'field' &&
            !_isMpiField(item) &&
            !_isStaffReferenceField(item) &&
            _visible(item))
        .toList();
    final issueItems =
        editableItems.where((item) => item['key'] == 'date_issued').toList();
    final spouseItems = editableItems
        .where((item) =>
            item['key'].toString().startsWith('spouse_') &&
            !_mpiKeys.contains(item['key']))
        .toList();
    final emergencyItems = editableItems
        .where((item) =>
            item['key'] == 'contact_person_name' ||
            item['key'] == 'emergency_phone' ||
            item['key'] == 'emergency_transport_phone')
        .toList();

    return Padding(
      padding: const EdgeInsets.all(GSSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'A. Mother and book registration',
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: GSSpacing.xs),
          const Text(
            'Record book issue date, spouse details, emergency contact, and responsible clinician link.',
          ),
          const SizedBox(height: GSSpacing.md),
          _blockAInputSection(
            context,
            icon: Icons.assignment_turned_in_outlined,
            title: 'MCH record book issue',
            description:
                'Record the formal book issue date to anchor this pregnancy record.',
            items: issueItems,
            page: page,
            section: section,
          ),
          const SizedBox(height: GSSpacing.md),
          _blockAInputSection(
            context,
            icon: Icons.people_outline,
            title: 'Spouse details',
            description: 'Document partner details for continuity and contact.',
            items: spouseItems,
            page: page,
            section: section,
          ),
          const SizedBox(height: GSSpacing.md),
          _blockAInputSection(
            context,
            icon: Icons.contact_phone_outlined,
            title: 'Emergency contact',
            description:
                'Emergency contact and transport contacts for emergency delivery preparedness.',
            items: emergencyItems,
            page: page,
            section: section,
          ),
          const SizedBox(height: GSSpacing.md),
          _blockAStaffReference(
              context, page['id'].toString(), section['id'].toString()),
          const SizedBox(height: GSSpacing.md),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF0F172A),
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            onPressed: () {
              _save(validate: false);
              setState(() {
                _selectedPageId = 'page_04';
              });
            },
            icon: const Icon(Icons.arrow_forward, size: 18),
            label: const Text('Continue to Stage 2 — Pregnancy History →'),
          ),
        ],
      ),
    );
  }

  Widget _blockAInputSection(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String description,
    required List<Map<String, dynamic>> items,
    required Map<String, dynamic> page,
    required Map<String, dynamic> section,
  }) =>
      Container(
        padding: const EdgeInsets.all(GSSpacing.sm),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(icon, size: 20),
                const SizedBox(width: GSSpacing.xs),
                Expanded(
                  child: Text(title,
                      style: Theme.of(context).textTheme.titleSmall),
                ),
              ],
            ),
            const SizedBox(height: GSSpacing.xs),
            Text(description, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: GSSpacing.sm),
            for (final item in items)
              Padding(
                padding: const EdgeInsets.only(bottom: GSSpacing.sm),
                child: _input(
                    item, '${page['id']}.${section['id']}.${item['key']}'),
              ),
          ],
        ),
      );

  Widget _blockAStaffReference(
    BuildContext context,
    String pageId,
    String sectionId,
  ) {
    final staffPath = '$pageId.$sectionId.midwife_doctor_staff_id';
    final legacyNamePath = '$pageId.$sectionId.midwife_doctor_name';
    final legacyPhonePath = '$pageId.$sectionId.midwife_doctor_phone';
    final staff = OnboardingService.instance.staff
        .where((member) => member.isActive)
        .toList();
    final selectedId = _values[staffPath] as String?;
    final selected =
        staff.where((member) => member.id == selectedId).firstOrNull;
    final legacyName = _values[legacyNamePath]?.toString();
    final legacyPhone = _values[legacyPhonePath]?.toString();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Responsible midwife / doctor (optional)',
            style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: GSSpacing.xs),
        const Text(
          'Choose an active staff member. The record stores the staff reference, so staff identity and telephone details remain maintained in the staff directory.',
        ),
        const SizedBox(height: GSSpacing.sm),
        if (staff.isEmpty)
          const Text(
            'No active staff member is available in this device’s staff directory.',
          )
        else
          DropdownButtonFormField<String>(
            key: ValueKey(staffPath),
            initialValue: selected == null ? null : selected.id,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Staff member (optional)',
            ),
            items: [
              const DropdownMenuItem<String>(
                value: null,
                child: Text('No staff link'),
              ),
              for (final member in staff)
                DropdownMenuItem(
                  value: member.id,
                  child: Text('${member.name} — ${member.professionalRole}'),
                ),
            ],
            onChanged: (value) => setState(() {
              _values[staffPath] = value;
              _values.remove(legacyNamePath);
              _values.remove(legacyPhonePath);
              _status = null;
            }),
          ),
        if (selected != null) ...[
          const SizedBox(height: GSSpacing.sm),
          Text(
            selected.telephone == null || selected.telephone!.trim().isEmpty
                ? '${selected.name} is linked from Staff. No work telephone is recorded for this staff account.'
                : '${selected.name} · ${selected.telephone}',
          ),
        ] else if (legacyName?.isNotEmpty == true ||
            legacyPhone?.isNotEmpty == true) ...[
          const SizedBox(height: GSSpacing.sm),
          Text(
            'Legacy staff text: ${legacyName ?? 'Not recorded'}${legacyPhone?.isNotEmpty == true ? ' · $legacyPhone' : ''}. Select a staff member to migrate this record to the staff directory reference.',
          ),
        ],
      ],
    );
  }

  Widget _item(String pageId, String sectionId, Map<String, dynamic> item) {
    switch (item['kind']) {
      case 'field':
        if (_isMpiField(item) ||
            _isStaffReferenceField(item) ||
            !_isItemVisible(pageId, sectionId, item)) {
          return const SizedBox.shrink();
        }
        return _input(item, '$pageId.$sectionId.${item['key']}');
      case 'table':
        return _table(pageId, sectionId, item);
      case 'printed_note':
        return Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            item['text']?.toString() ?? '',
            style: const TextStyle(
              fontSize: 12.5,
              fontStyle: FontStyle.italic,
              color: Color(0xFF475569),
            ),
          ),
        );
      case 'reference':
        return Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: const Color(0xFFEFF6FF),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: const Color(0xFFBFDBFE)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item['title']?.toString() ?? 'Clinical Guideline Reference',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: Color(0xFF1E40AF),
                ),
              ),
              if (item['description'] != null) ...[
                const SizedBox(height: 4),
                Text(
                  item['description'].toString(),
                  style:
                      const TextStyle(fontSize: 12, color: Color(0xFF1E3A8A)),
                ),
              ],
            ],
          ),
        );
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _table(String pageId, String sectionId, Map<String, dynamic> table) {
    if (pageId == 'page_03' && sectionId == 'care_entry') {
      return const SizedBox.shrink();
    }

    final key = '$pageId.$sectionId.${table['key']}';
    final printedRows = table['printed_rows'];
    final fixed = table['repeatable'] == false;
    final initialCount = fixed && printedRows is List && printedRows.isNotEmpty
        ? printedRows.length
        : 1;
    final count = _rows[key] ?? initialCount;
    final columns = (table['columns'] is List)
        ? (table['columns'] as List)
            .map((value) => Map<String, dynamic>.from(value as Map))
            .toList()
        : <Map<String, dynamic>>[];

    return Card(
      color: const Color(0xFFF8FAFC),
      child: Padding(
        padding: const EdgeInsets.all(GSSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              table['title']?.toString() ?? table['key'].toString(),
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
                color: Color(0xFF0F172A),
              ),
            ),
            if (table['layout_note'] != null) ...[
              const SizedBox(height: 4),
              Text(
                table['layout_note'].toString(),
                style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
              ),
            ],
            const SizedBox(height: 8),
            for (var row = 0; row < count; row++)
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                child: Material(
                  color: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(6),
                    side: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: ExpansionTile(
                    key: ValueKey('$key.row.$row'),
                    initiallyExpanded: row == 0,
                    title: Text(
                      'Entry ${row + 1}${_rowCaption(printedRows, row)}',
                      style: const TextStyle(
                          fontWeight: FontWeight.w600, fontSize: 13.5),
                    ),
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(GSSpacing.sm),
                        child: Column(
                          children: [
                            for (final column in columns)
                              Padding(
                                padding:
                                    const EdgeInsets.only(bottom: GSSpacing.sm),
                                child: _input(
                                    column, '$key.$row.${column['key']}'),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            if (!fixed)
              OutlinedButton.icon(
                onPressed: () => setState(() {
                  _rows[key] = count + 1;
                  _status = null;
                }),
                icon: const Icon(Icons.add, size: 16),
                label: const Text('Add entry'),
              ),
          ],
        ),
      ),
    );
  }

  String _rowCaption(dynamic printedRows, int row) {
    if (printedRows is! List || row >= printedRows.length) return '';
    final entry = printedRows[row];
    if (entry is String) return ': $entry';
    if (entry is Map) {
      final caption = entry['vaccine'] ??
          entry['test'] ??
          entry['age'] ??
          entry['visit'] ??
          entry['trimester'] ??
          entry['dose'] ??
          entry['label'];
      if (caption != null) return ': $caption';
    }
    return '';
  }

  Widget _input(Map<String, dynamic> item, String path) {
    final title =
        item['label']?.toString() ?? item['title']?.toString() ?? path;
    final unit = item['printed_unit']?.toString() ?? '';
    final current = _values[path];
    final error = _errors[path];
    final options = item['printed_options'] ?? item['enum'];
    final isNumber = item['value_type'] == 'number' ||
        item['value_type'] == 'integer' ||
        item['widget'] == 'number';
    final isDate = item['value_type'] == 'date' ||
        item['widget'] == 'date' ||
        (item['x-input-format'] != null &&
            item['x-input-format'].toString().toLowerCase().contains('date'));

    final isAbnormalDetails =
        item['key']?.toString().endsWith('_abnormal_details') == true;
    final isDetails = isAbnormalDetails ||
        item['key']?.toString().endsWith('_details') == true;
    final isMultiline = item['value_type'] == 'multiline' ||
        item['value_type'] == 'textarea' ||
        item['widget'] == 'textarea' ||
        isDetails;
    final detailHint = isAbnormalDetails
        ? 'Describe abnormal findings in detail…'
        : (isDetails ? 'Enter details…' : null);

    // 1. Dropdown select vs Tap options (All ANC options <= 8 use tap chips)
    if (options is List && options.isNotEmpty) {
      final isSexField = item['key'] == 'child_sex' ||
          item['key'] == 'sex' ||
          title.toLowerCase().contains('sex');
      final rawStrings = options.map((o) => o.toString()).toList();
      final optStrings = isSexField ? const ['Male', 'Female'] : rawStrings;
      final selectedVal = (current == 'M' && isSexField)
          ? 'Male'
          : (current == 'F' && isSexField)
              ? 'Female'
              : current?.toString();
      final isTapSection = optStrings.length <= 8;

      if (isTapSection) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                ),
                if (unit.isNotEmpty) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 5, vertical: 1.5),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE0F2FE),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      unit,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF0369A1),
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final opt in optStrings)
                  Builder(
                    builder: (context) {
                      final isSelected = selectedVal == opt;
                      final isAbnormalOpt = opt == 'Abnormal';

                      Color bgColor = Colors.white;
                      Color borderColor = const Color(0xFFCBD5E1);
                      Color textColor = const Color(0xFF1E293B);

                      if (isSelected) {
                        if (isAbnormalOpt) {
                          bgColor = const Color(0xFFFFF1F2);
                          borderColor = const Color(0xFFE11D48);
                          textColor = const Color(0xFF9F1239);
                        } else {
                          bgColor = const Color(0xFF0F172A);
                          borderColor = const Color(0xFF0F172A);
                          textColor = Colors.white;
                        }
                      }

                      return InkWell(
                        onTap: () {
                          final newVal = isSelected ? null : opt;
                          _set(path, newVal);

                          // Clean up detail fields when switched away
                          if (opt == 'Normal' && newVal == 'Normal') {
                            _values.remove('${path}_abnormal_details');
                          } else if (opt == 'No' && newVal == 'No') {
                            _values.remove('${path}_details');
                          }
                        },
                        borderRadius: BorderRadius.circular(8),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          constraints: const BoxConstraints(minHeight: 40),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 9,
                          ),
                          decoration: BoxDecoration(
                            color: bgColor,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: isSelected
                                  ? borderColor
                                  : (error != null
                                      ? Colors.red.shade400
                                      : const Color(0xFFCBD5E1)),
                              width: isSelected ? 1.5 : 1,
                            ),
                            boxShadow: isSelected
                                ? [
                                    BoxShadow(
                                      color:
                                          Colors.black.withValues(alpha: 0.08),
                                      blurRadius: 4,
                                      offset: const Offset(0, 2),
                                    )
                                  ]
                                : null,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (isSelected) ...[
                                Icon(
                                  isAbnormalOpt
                                      ? Icons.warning_amber_rounded
                                      : Icons.check,
                                  size: 16,
                                  color: isAbnormalOpt
                                      ? const Color(0xFFE11D48)
                                      : Colors.white,
                                ),
                                const SizedBox(width: 6),
                              ],
                              Flexible(
                                child: Text(
                                  opt,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: isSelected
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: textColor,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
              ],
            ),
            if (error != null) ...[
              const SizedBox(height: 4),
              Text(
                error,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.red.shade700,
                ),
              ),
            ],
          ],
        );
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1E293B),
                  ),
                ),
              ),
              if (unit.isNotEmpty) ...[
                const SizedBox(width: 6),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE0F2FE),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    unit,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0369A1),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 6),
          DropdownButtonFormField<String>(
            key: ValueKey(path),
            initialValue: (current is String && optStrings.contains(current))
                ? current
                : null,
            isExpanded: true,
            hint: const Text('Select…',
                style: TextStyle(color: Color(0xFF94A3B8))),
            decoration: InputDecoration(
              errorText: error,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(6),
                borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
              ),
            ),
            items: [
              const DropdownMenuItem<String>(
                value: null,
                child:
                    Text('Select…', style: TextStyle(color: Color(0xFF94A3B8))),
              ),
              for (final opt in optStrings)
                DropdownMenuItem<String>(
                  value: opt,
                  child: Text(opt, style: const TextStyle(fontSize: 13)),
                ),
            ],
            onChanged: (value) => _set(path, value),
          ),
        ],
      );
    }

    // 2. Date with picker and DD/MM/YYYY
    if (isDate) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Color(0xFF1E293B),
            ),
          ),
          const SizedBox(height: 6),
          TextFormField(
            key: ValueKey(path),
            initialValue: current?.toString() ?? '',
            decoration: InputDecoration(
              hintText: 'DD/MM/YYYY',
              errorText: error,
              suffixIcon: IconButton(
                icon: const Icon(Icons.calendar_month_outlined, size: 20),
                onPressed: () async {
                  final now = DateTime.now();
                  final date = await showDatePicker(
                    context: context,
                    initialDate: now,
                    firstDate: DateTime(1900),
                    lastDate: DateTime(2150),
                  );
                  if (date == null) return;
                  final formatted =
                      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
                  _set(path, formatted);
                },
              ),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(6),
                borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
              ),
            ),
            onChanged: (value) => _set(path, value),
          ),
        ],
      );
    }

    // 3. Number or Standard Text / Multiline
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF1E293B),
                ),
              ),
            ),
            if (unit.isNotEmpty) ...[
              const SizedBox(width: 6),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                decoration: BoxDecoration(
                  color: const Color(0xFFE0F2FE),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  unit,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0369A1),
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 6),
        TextFormField(
          key: ValueKey(path),
          initialValue: current?.toString() ?? '',
          keyboardType: isNumber
              ? const TextInputType.numberWithOptions(decimal: true)
              : TextInputType.text,
          maxLines: isMultiline ? 3 : 1,
          decoration: InputDecoration(
            hintText: detailHint,
            errorText: error,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(6),
              borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
            ),
          ),
          onChanged: (value) => _set(
            path,
            isNumber
                ? (value.trim().isEmpty ? null : num.tryParse(value))
                : value,
          ),
        ),
      ],
    );
  }
}

class _RecordBookPackChoice {
  const _RecordBookPackChoice({
    required this.forms,
    required this.title,
    required this.shortName,
    required this.stepNum,
    required this.asset,
    required this.icon,
  });

  final String forms;
  final String title;
  final String shortName;
  final String stepNum;
  final String asset;
  final IconData icon;
}
