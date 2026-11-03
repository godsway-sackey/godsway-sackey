import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:gs_storage/gs_storage.dart';
import 'models.dart';
import 'seed_registers.dart';
import 'standard_reports.dart';
import '../services/patient_id.dart';
import '../services/sync_service.dart';

class EmrStore extends ChangeNotifier {
  EmrStore({
    Facility? initialFacility,
    UserRole initialRole = UserRole.cho,
    String? initialPin,
    bool initiallyUnlocked = false,
    bool? hasAdminPin,
    String adminName = 'Administrator',
    GsStorageBackend? storageBackend,
  })  : _facility = initialFacility ??
            Facility(
              id: 'fac_demo',
              name: 'Demo Health Centre',
              type: 'Health Centre',
              ownership: 'Government',
              region: 'Demo Region',
              district: 'Demo District',
              subDistrict: 'Demo Area',
              facilityCode: 'DM',
              regionCode: 'ZZ',
              inCharge: 'Demo Administrator',
            ),
        _activeRole = initialRole,
        _adminPin = initialPin ?? '',
        _isUnlocked = initiallyUnlocked,
        _hasAdminPin = hasAdminPin ?? (initialPin != null && initialPin.isNotEmpty),
        _adminName = adminName,
        _storage = storageBackend ?? createDefaultStorageBackend('gs_emr') {
    _loadAuthFromStorage();
    if (hasAdminPin != null) {
      _hasAdminPin = hasAdminPin;
    }
    _isUnlocked = initiallyUnlocked;
    _initializeStore();
  }

  final GsStorageBackend _storage;
  Facility _facility;
  UserRole _activeRole;
  String _adminPin;
  bool _isUnlocked;
  bool _hasAdminPin;
  String _adminName;

  bool get hasAdminPin => _hasAdminPin;
  String get adminName => _adminName;

  void _loadAuthFromStorage() {
    final raw = _storage.readLocalStorage('emr_admin_auth');
    if (raw != null && raw.isNotEmpty) {
      try {
        final data = jsonDecode(raw) as Map<String, dynamic>;
        _adminName = (data['name'] as String?)?.trim() ?? 'Administrator';
        final savedPin = (data['pin'] as String?) ?? '';
        if (savedPin.isNotEmpty) {
          _adminPin = savedPin;
          _hasAdminPin = true;
        }
      } catch (_) {}
    }
  }

  void setupAdminPin(String pin, {String name = 'Administrator'}) {
    _adminPin = pin.trim();
    _adminName = name.trim().isEmpty ? 'Administrator' : name.trim();
    _hasAdminPin = true;
    _isUnlocked = true;
    _storage.writeLocalStorage('emr_admin_auth', jsonEncode({
      'name': _adminName,
      'pin': _adminPin,
    }));
    _logAudit('SECURITY', 'PIN_SETUP', 'Admin PIN initialized for $_adminName');
    notifyListeners();
  }

  final List<Patient> _patients = [];
  final List<RegisterDef> _registers = [];
  final List<RegisterEntry> _entries = [];
  final List<CustomFieldDef> _customPatientFields = [];
  final List<StandardReport> _standardReports = [];
  final List<AuditLog> _auditLogs = [];

  // Getters
  Facility get facility => _facility;
  UserRole get activeRole => _activeRole;
  bool get isUnlocked => _isUnlocked;
  bool get isReadOnly => _activeRole.isReadOnly;

  List<Patient> get patients => _patients.where((p) => !p.isDeleted).toList();
  List<Patient> get allPatients => List.unmodifiable(_patients);
  List<RegisterDef> get registers => List.unmodifiable(_registers);
  List<RegisterEntry> get entries => _entries.where((e) => !e.isDeleted).toList();
  List<RegisterEntry> get allEntries => List.unmodifiable(_entries);
  List<CustomFieldDef> get customPatientFields => List.unmodifiable(_customPatientFields);
  List<StandardReport> get standardReports => List.unmodifiable(_standardReports);
  List<AuditLog> get auditLogs => List.unmodifiable(_auditLogs);

  int get totalPatientsCount => patients.length;
  int get todayVisitsCount {
    final today = DateTime.now().toIso8601String().substring(0, 10);
    return entries.where((e) => e.timestamp.toIso8601String().startsWith(today)).length;
  }
  int get totalRegistersCount => _registers.length;
  int get unsyncedRecordsCount {
    final unsyncedP = _patients.where((p) => p.synced == 0).length;
    final unsyncedE = _entries.where((e) => e.synced == 0).length;
    return unsyncedP + unsyncedE;
  }

  void _initializeStore() {
    _registers.addAll(SeedRegisters.starterRegisters);
    _standardReports.addAll(StandardReportsCatalog.defaultReports);
    _seedSampleData();
  }

  void _seedSampleData() {
    // Three synthetic preview patients; no real contact details
    final p1 = Patient(
      id: 'pat_001',
      patientCode: PatientIdGenerator.generate(_facility, 'Demo Patient One', sequenceNumber: 1001),
      fullName: 'Demo Patient One',
      sex: 'Female',
      dob: DateTime.now().subtract(const Duration(days: 365 * 28)),
      estimatedAge: 28,
      phone: '000 000 0000',
      community: 'Service Area A',
      nextOfKinName: 'Demo Contact One',
      nextOfKinPhone: '000 000 0000',
      nhisNumber: '12345678',
      pregnancyStatus: 'Pregnant (ANC)',
      synced: 1,
    );

    final p2 = Patient(
      id: 'pat_002',
      patientCode: PatientIdGenerator.generate(_facility, 'Demo Patient Two', sequenceNumber: 1002),
      fullName: 'Demo Patient Two',
      sex: 'Male',
      dob: DateTime.now().subtract(const Duration(days: 365 * 45)),
      estimatedAge: 45,
      phone: '000 000 0000',
      community: 'Service Area B',
      nextOfKinName: 'Demo Contact Two',
      nextOfKinPhone: '000 000 0000',
      nhisNumber: '87654321',
      pregnancyStatus: 'Not Applicable',
      synced: 1,
    );

    final p3 = Patient(
      id: 'pat_003',
      patientCode: PatientIdGenerator.generate(_facility, 'Demo Patient Three', sequenceNumber: 1003),
      fullName: 'Demo Patient Three',
      sex: 'Female',
      dob: DateTime.now().subtract(const Duration(days: 365 * 3)),
      estimatedAge: 3,
      phone: '000 000 0000',
      community: 'Service Area A',
      nextOfKinName: 'Demo Contact Three',
      nextOfKinPhone: '000 000 0000',
      nhisNumber: '55667788',
      pregnancyStatus: 'Not Pregnant',
      synced: 1,
    );

    _patients.addAll([p1, p2, p3]);

    // Sample Encounters
    _entries.add(RegisterEntry(
      id: 'ent_001',
      registerId: 'reg_opd_encounter',
      registerName: 'OPD Consulting Room Register',
      programTag: 'OPD',
      patientId: p2.id,
      timestamp: DateTime.now().subtract(const Duration(hours: 2)),
      synced: 1,
      values: {
        'visit_type': 'New Attendance',
        'temp': '38.2',
        'sys_bp': '125',
        'dia_bp': '82',
        'weight': '68',
        'chief_complaint': 'Chills, bodily pains and headache x 3 days',
        'malaria_rdt': 'Positive',
        'primary_diagnosis': 'Uncomplicated Malaria',
        'act_given': 'true',
        'outcome': 'Treated & Discharged',
      },
    ));

    _entries.add(RegisterEntry(
      id: 'ent_002',
      registerId: 'reg_mch_anc',
      registerName: 'Maternal Antenatal Care (ANC) Register',
      programTag: 'MCH',
      patientId: p1.id,
      timestamp: DateTime.now().subtract(const Duration(hours: 3)),
      synced: 1,
      values: {
        'anc_visit_no': '1st Visit (Registrant)',
        'trimester_at_reg': '1st Trimester (<=12 wks)',
        'gest_weeks': '11',
        'bp_sys': '110',
        'bp_dia': '70',
        'hb_level': '11.8',
        'iptp_dose': 'None',
        'llin_issued': 'true',
        'iron_folate': 'true',
      },
    ));

    _entries.add(RegisterEntry(
      id: 'ent_003',
      registerId: 'reg_epi_vaccination',
      registerName: 'Child Immunisation (EPI) Vaccination Register',
      programTag: 'EPI',
      patientId: p3.id,
      timestamp: DateTime.now().subtract(const Duration(hours: 4)),
      synced: 1,
      values: {
        'vaccine_antigen': 'Measles-Rubella 2 (18m)',
        'dose_number': 'Dose 2',
        'batch_number': 'MR-2026-X4',
        'adverse_event_noted': 'false',
      },
    ));
  }

  // ------------------------------------------------------------------------
  // AUTHENTICATION & FACILITY CONFIGURATION
  // ------------------------------------------------------------------------
  bool unlock(String pin) {
    if (pin.trim() == _adminPin) {
      _isUnlocked = true;
      notifyListeners();
      return true;
    }
    return false;
  }

  void lock() {
    _isUnlocked = false;
    notifyListeners();
  }

  void changePin(String currentPin, String newPin) {
    if (currentPin.trim() != _adminPin) {
      throw Exception('Incorrect current PIN');
    }
    if (newPin.trim().length != 6) {
      throw Exception('New PIN must be exactly 6 digits');
    }
    _adminPin = newPin.trim();
    _logAudit('UPDATE', 'SECURITY', 'PIN changed successfully');
    notifyListeners();
  }

  void switchRole(UserRole newRole) {
    _activeRole = newRole;
    _logAudit('ROLE_CHANGE', 'USER', 'Switched active role to ${newRole.label}');
    notifyListeners();
  }

  void updateFacility(Facility updated) {
    _facility = updated;
    _logAudit('UPDATE', 'FACILITY', 'Updated facility setup: ${updated.name}');
    notifyListeners();
  }

  // ------------------------------------------------------------------------
  // PATIENT MANAGEMENT
  // ------------------------------------------------------------------------
  Patient? getPatientById(String id) {
    return _patients.cast<Patient?>().firstWhere(
          (p) => p != null && (p.id == id || p.patientCode == id),
          orElse: () => null,
        );
  }

  Patient registerPatient({
    required String fullName,
    required String sex,
    DateTime? dob,
    int? estimatedAge,
    String? phone,
    String? community,
    String? nextOfKinName,
    String? nextOfKinPhone,
    String? nhisNumber,
    String? pregnancyStatus,
    Map<String, String> customFields = const {},
  }) {
    if (isReadOnly) {
      throw Exception('Read-only supervisor cannot register patients');
    }

    final code = PatientIdGenerator.generate(_facility, fullName, sequenceNumber: _patients.length + 1000);
    final patient = Patient(
      patientCode: code,
      fullName: fullName.trim(),
      sex: sex,
      dob: dob,
      // Preserve old serialised records, but new registrations must never
      // contain both an exact birth date and a competing estimated age.
      estimatedAge: dob == null ? estimatedAge : null,
      phone: phone?.trim(),
      community: community?.trim(),
      nextOfKinName: nextOfKinName?.trim(),
      nextOfKinPhone: nextOfKinPhone?.trim(),
      nhisNumber: nhisNumber?.trim(),
      pregnancyStatus: pregnancyStatus,
      customFields: customFields,
      facilityId: _facility.id,
      synced: 0,
    );

    _patients.add(patient);
    _logAudit('CREATE', 'PATIENT', 'Registered patient ${patient.fullName} (${patient.patientCode})');
    notifyListeners();
    return patient;
  }

  void updatePatient(Patient updated) {
    if (isReadOnly) throw Exception('Read-only supervisor cannot edit patients');

    final index = _patients.indexWhere((p) => p.id == updated.id);
    if (index != -1) {
      _patients[index] = updated.copyWith(
        updatedAt: DateTime.now(),
        synced: 0,
      );
      _logAudit('UPDATE', 'PATIENT', 'Updated patient ${updated.fullName} (${updated.patientCode})');
      notifyListeners();
    }
  }

  void deletePatient(String id) {
    if (isReadOnly) throw Exception('Read-only supervisor cannot delete patients');

    final index = _patients.indexWhere((p) => p.id == id);
    if (index != -1) {
      _patients[index] = _patients[index].copyWith(
        isDeleted: true,
        updatedAt: DateTime.now(),
        synced: 0,
      );
      _logAudit('DELETE', 'PATIENT', 'Soft-deleted patient code: ${_patients[index].patientCode}');
      notifyListeners();
    }
  }

  void addCustomPatientField(CustomFieldDef field) {
    if (_customPatientFields.any((c) => c.key == field.key)) return;
    _customPatientFields.add(field);
    _logAudit('CREATE', 'SCHEMA', 'Added custom patient field: ${field.label}');
    notifyListeners();
  }

  // ------------------------------------------------------------------------
  // REGISTER DEFINITIONS & REGISTER STUDIO
  // ------------------------------------------------------------------------
  RegisterDef? getRegisterById(String id) {
    return _registers.cast<RegisterDef?>().firstWhere(
          (r) => r != null && r.id == id,
          orElse: () => null,
        );
  }

  void addRegister(RegisterDef register) {
    if (_activeRole != UserRole.admin) throw Exception('Only administrators can create registers');
    _registers.add(register);
    _logAudit('CREATE', 'REGISTER', 'Created register: ${register.name} (${register.programTag})');
    notifyListeners();
  }

  void updateRegister(RegisterDef register) {
    if (_activeRole != UserRole.admin) throw Exception('Only administrators can edit register structures');
    final index = _registers.indexWhere((r) => r.id == register.id);
    if (index != -1) {
      _registers[index] = register.copyWith(version: register.version + 1);
      _logAudit('UPDATE', 'REGISTER', 'Updated register: ${register.name}');
      notifyListeners();
    }
  }

  // ------------------------------------------------------------------------
  // REGISTER ENTRIES
  // ------------------------------------------------------------------------
  List<RegisterEntry> getEntriesForRegister(String registerId) {
    return _entries.where((e) => e.registerId == registerId && !e.isDeleted).toList();
  }

  List<RegisterEntry> getEntriesForPatient(String patientId) {
    return _entries
        .where((e) => (e.patientId == patientId) && !e.isDeleted)
        .toList()
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
  }

  RegisterEntry addEntry({
    required String registerId,
    String? patientId,
    required Map<String, dynamic> values,
  }) {
    if (isReadOnly) {
      throw Exception('Read-only supervisor cannot add register entries');
    }

    final reg = getRegisterById(registerId);
    if (reg == null) throw Exception('Register not found: $registerId');
    if (reg.allowedRoles.isNotEmpty && !reg.allowedRoles.contains(_activeRole.name)) {
      throw Exception('Current role is not allowed to enter data in this register');
    }

    final entry = RegisterEntry(
      registerId: reg.id,
      registerName: reg.name,
      programTag: reg.programTag,
      patientId: patientId,
      facilityId: _facility.id,
      createdBy: _activeRole.label,
      timestamp: DateTime.now(),
      synced: 0,
      values: values,
    );

    _entries.add(entry);
    _logAudit('CREATE', 'ENTRY', 'Recorded encounter in ${reg.name}');
    notifyListeners();
    return entry;
  }

  void deleteEntry(String id) {
    if (isReadOnly) throw Exception('Read-only supervisor cannot delete entries');
    final index = _entries.indexWhere((e) => e.id == id);
    if (index != -1) {
      _entries[index] = RegisterEntry(
        id: _entries[index].id,
        registerId: _entries[index].registerId,
        registerName: _entries[index].registerName,
        programTag: _entries[index].programTag,
        patientId: _entries[index].patientId,
        facilityId: _entries[index].facilityId,
        createdBy: _entries[index].createdBy,
        timestamp: _entries[index].timestamp,
        synced: 0,
        isDeleted: true,
        values: _entries[index].values,
      );
      _logAudit('DELETE', 'ENTRY', 'Deleted register entry ID: $id');
      notifyListeners();
    }
  }

  // ------------------------------------------------------------------------
  // SYNC & DATA MERGE
  // ------------------------------------------------------------------------
  SyncMergeResult mergeSyncPayload(Map<String, dynamic> payload) {
    int pAdded = 0;
    int pUpdated = 0;
    int eAdded = 0;
    int eUpdated = 0;
    int rAdded = 0;

    // Registers
    final rawRegs = payload['registers'];
    if (rawRegs is List) {
      for (final rMap in rawRegs) {
        if (rMap is Map<String, dynamic>) {
          final r = RegisterDef.fromMap(rMap);
          if (!_registers.any((existing) => existing.id == r.id)) {
            _registers.add(r);
            rAdded++;
          }
        }
      }
    }

    // Patients
    final rawPatients = payload['patients'];
    if (rawPatients is List) {
      for (final pMap in rawPatients) {
        if (pMap is Map<String, dynamic>) {
          final p = Patient.fromMap(pMap);
          final existingIdx = _patients.indexWhere((ex) => ex.id == p.id || ex.patientCode == p.patientCode);
          if (existingIdx == -1) {
            _patients.add(p.copyWith(synced: 1));
            pAdded++;
          } else {
            if (p.updatedAt.isAfter(_patients[existingIdx].updatedAt)) {
              _patients[existingIdx] = p.copyWith(synced: 1);
              pUpdated++;
            }
          }
        }
      }
    }

    // Entries
    final rawEntries = payload['entries'];
    if (rawEntries is List) {
      for (final enMap in rawEntries) {
        if (enMap is Map<String, dynamic>) {
          final en = RegisterEntry.fromMap(enMap);
          final existingIdx = _entries.indexWhere((ex) => ex.id == en.id);
          if (existingIdx == -1) {
            _entries.add(RegisterEntry(
              id: en.id,
              registerId: en.registerId,
              registerName: en.registerName,
              programTag: en.programTag,
              patientId: en.patientId,
              facilityId: en.facilityId,
              createdBy: en.createdBy,
              timestamp: en.timestamp,
              synced: 1,
              isDeleted: en.isDeleted,
              values: en.values,
            ));
            eAdded++;
          } else {
            if (en.timestamp.isAfter(_entries[existingIdx].timestamp)) {
              _entries[existingIdx] = en;
              eUpdated++;
            }
          }
        }
      }
    }

    _logAudit('SYNC', 'SYSTEM', 'Imported sync payload: +$pAdded patients, +$eAdded entries');
    notifyListeners();

    return SyncMergeResult(
      patientsAdded: pAdded,
      patientsUpdated: pUpdated,
      entriesAdded: eAdded,
      entriesUpdated: eUpdated,
      registersAdded: rAdded,
    );
  }

  void markAllSynced() {
    for (int i = 0; i < _patients.length; i++) {
      _patients[i] = _patients[i].copyWith(synced: 1);
    }
    for (int i = 0; i < _entries.length; i++) {
      _entries[i] = RegisterEntry(
        id: _entries[i].id,
        registerId: _entries[i].registerId,
        registerName: _entries[i].registerName,
        programTag: _entries[i].programTag,
        patientId: _entries[i].patientId,
        facilityId: _entries[i].facilityId,
        createdBy: _entries[i].createdBy,
        timestamp: _entries[i].timestamp,
        synced: 1,
        isDeleted: _entries[i].isDeleted,
        values: _entries[i].values,
      );
    }
    notifyListeners();
  }

  void _logAudit(String action, String entityType, String details) {
    _auditLogs.insert(
      0,
      AuditLog(
        userId: _activeRole.name,
        action: action,
        entityType: entityType,
        entityId: '',
        details: details,
      ),
    );
  }
}
