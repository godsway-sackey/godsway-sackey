import 'dart:convert';
import 'dart:js_interop';

import 'package:gs_mpi/gs_mpi.dart';
import 'package:web/web.dart' as web;

import '../models/diary_entry.dart';
import '../models/health_record.dart';
import '../models/myhealth_family.dart';
import '../models/myhealth_preferences.dart';
import '../models/myhealth_share.dart';
import '../models/paired_destination.dart';
import '../models/patient_profile.dart';

/// Browser-local persistence for the web build. Native targets retain SQLite.
class MyHealthLocalStore {
  static const _storagePrefix = 'gs-myhealth-store:';
  static var _memoryCounter = 0;

  final String _key;
  final bool _persistent;
  final Map<String, HealthRecord> _records;
  final Map<String, DiaryEntry> _diaryEntries;
  PatientProfile? _masterProfile;
  final List<ShareConsent> _shareConsents;
  final Map<String, PairedDestination> _pairedDestinations;
  final Map<String, MyHealthDependant> _dependants;
  final Map<String, EmergencyContact> _emergencyContacts;
  final Map<String, MpiPatientIdentity> _mpiIdentities;
  MyHealthPreferences? _preferences;

  MyHealthLocalStore._({
    required String key,
    required bool persistent,
    Map<String, HealthRecord>? records,
    Map<String, DiaryEntry>? diaryEntries,
    PatientProfile? masterProfile,
    List<ShareConsent>? shareConsents,
    Map<String, PairedDestination>? pairedDestinations,
    Map<String, MyHealthDependant>? dependants,
    Map<String, EmergencyContact>? emergencyContacts,
    Map<String, MpiPatientIdentity>? mpiIdentities,
    MyHealthPreferences? preferences,
  }) : _key = key,
       _persistent = persistent,
       _records = records ?? {},
       _diaryEntries = diaryEntries ?? {},
       _masterProfile = masterProfile,
       _shareConsents = shareConsents ?? [],
       _pairedDestinations = pairedDestinations ?? {},
       _dependants = dependants ?? {},
       _emergencyContacts = emergencyContacts ?? {},
       _mpiIdentities = mpiIdentities ?? {},
       _preferences = preferences;

  /// Requests persistent storage permission in modern web browsers so localStorage / IndexedDB
  /// is not evicted when disk space is constrained or after 7 days on iOS Safari.
  static Future<bool> requestStoragePersistence() async {
    try {
      final storage = web.window.navigator.storage;
      final result = await storage.persist().toDart;
      return result.toDart;
    } catch (_) {
      return false;
    }
  }

  /// Checks whether storage persistence is already granted.
  static Future<bool> isStoragePersisted() async {
    try {
      final storage = web.window.navigator.storage;
      final result = await storage.persisted().toDart;
      return result.toDart;
    } catch (_) {
      return false;
    }
  }

  factory MyHealthLocalStore.inMemory() => MyHealthLocalStore._(
    key: 'memory-${_memoryCounter++}',
    persistent: false,
  );

  factory MyHealthLocalStore.openFile(String path) {
    // Request storage persistence in background
    requestStoragePersistence().ignore();

    final stored = web.window.localStorage.getItem('$_storagePrefix$path');
    if (stored == null) {
      return MyHealthLocalStore._(key: path, persistent: true);
    }
    final json = jsonDecode(stored) as Map<String, dynamic>;
    final records = <String, HealthRecord>{
      for (final item in json['records'] as List<dynamic>? ?? const [])
        (item as Map<String, dynamic>)['id'] as String: HealthRecord.fromJson(
          Map<String, dynamic>.from(item),
        ),
    };
    final diaryEntries = <String, DiaryEntry>{
      for (final item in json['diaryEntries'] as List<dynamic>? ?? const [])
        (item as Map<String, dynamic>)['id'] as String: DiaryEntry.fromJson(
          Map<String, dynamic>.from(item),
        ),
    };
    final shareConsents = (json['shareConsents'] as List<dynamic>? ?? const [])
        .map((item) => ShareConsent.fromJson(Map<String, dynamic>.from(item)))
        .toList();
    final pairedDestinations = <String, PairedDestination>{
      for (final item
          in json['pairedDestinations'] as List<dynamic>? ?? const [])
        (item as Map<String, dynamic>)['id'] as String:
            PairedDestination.fromJson(Map<String, dynamic>.from(item)),
    };
    final masterProfile = json['masterProfile'] != null
        ? PatientProfile.fromJson(
            Map<String, dynamic>.from(json['masterProfile'] as Map),
          )
        : null;
    final dependants = <String, MyHealthDependant>{
      for (final item in json['dependants'] as List<dynamic>? ?? const [])
        (item as Map<String, dynamic>)['dependantId'] as String:
            MyHealthDependant.fromJson(Map<String, dynamic>.from(item)),
    };
    final emergencyContacts = <String, EmergencyContact>{
      for (final item
          in json['emergencyContacts'] as List<dynamic>? ?? const [])
        (item as Map<String, dynamic>)['id'] as String:
            EmergencyContact.fromJson(Map<String, dynamic>.from(item)),
    };
    final mpiIdentities = <String, MpiPatientIdentity>{
      for (final item in json['mpiIdentities'] as List<dynamic>? ?? const [])
        (item as Map<String, dynamic>)['universalPersonKey'] as String:
            MpiPatientIdentity.fromJson(Map<String, dynamic>.from(item)),
    };
    final preferences = json['preferences'] != null
        ? MyHealthPreferences.fromJson(
            Map<String, dynamic>.from(json['preferences'] as Map),
          )
        : null;
    return MyHealthLocalStore._(
      key: path,
      persistent: true,
      records: records,
      diaryEntries: diaryEntries,
      masterProfile: masterProfile,
      shareConsents: shareConsents,
      pairedDestinations: pairedDestinations,
      dependants: dependants,
      emergencyContacts: emergencyContacts,
      mpiIdentities: mpiIdentities,
      preferences: preferences,
    );
  }

  void close() {}

  void saveRecord(HealthRecord record) {
    _records[record.id.value] = record;
    _persist();
  }

  List<HealthRecord> getAllRecords() {
    final records = _records.values.toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    return records;
  }

  void saveDiaryEntry(DiaryEntry entry) {
    _diaryEntries[entry.id.value] = entry;
    _persist();
  }

  void deleteDiaryEntry(EntityId id) {
    _diaryEntries.remove(id.value);
    _persist();
  }

  List<DiaryEntry> getAllDiaryEntries() {
    final entries = _diaryEntries.values.toList()
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return entries;
  }

  PatientProfile? loadMasterProfile() => _masterProfile;

  void saveMasterProfile(PatientProfile profile) {
    _masterProfile = profile;
    _persist();
  }

  void addShareConsent(ShareConsent consent) {
    _shareConsents.removeWhere((c) => c.id == consent.id);
    _shareConsents.add(consent);
    _persist();
  }

  List<ShareConsent> getAllShareConsents() {
    final consents = _shareConsents.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return consents;
  }

  void savePairedDestination(PairedDestination destination) {
    _pairedDestinations[destination.id.value] = destination;
    _persist();
  }

  List<PairedDestination> getAllPairedDestinations() {
    final list = _pairedDestinations.values.toList()
      ..sort((a, b) => b.pairedAt.compareTo(a.pairedAt));
    return list;
  }

  void deletePairedDestination(EntityId id) {
    _pairedDestinations.remove(id.value);
    _persist();
  }

  // --- Linked dependants (master/sub keys) ---

  void saveDependant(MyHealthDependant dependant) {
    _dependants[dependant.dependantId.value] = dependant;
    _persist();
  }

  List<MyHealthDependant> getAllDependants() {
    final list = _dependants.values.toList()
      ..sort((a, b) => b.linkedAt.compareTo(a.linkedAt));
    return list;
  }

  void deleteDependant(EntityId id) {
    _dependants.remove(id.value);
    _persist();
  }

  // --- Emergency contacts ---

  void saveEmergencyContact(EmergencyContact contact) {
    _emergencyContacts[contact.id.value] = contact;
    _persist();
  }

  List<EmergencyContact> getAllEmergencyContacts() {
    final list = _emergencyContacts.values.toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return list;
  }

  void deleteEmergencyContact(EntityId id) {
    _emergencyContacts.remove(id.value);
    _persist();
  }

  // --- Local MPI identity registry (offline provisional keys) ---

  void saveMpiIdentity(MpiPatientIdentity identity) {
    _mpiIdentities.remove(identity.universalPersonKey.value);
    _mpiIdentities[identity.universalPersonKey.value] = identity;
    _persist();
  }

  List<MpiPatientIdentity> getAllMpiIdentities() =>
      _mpiIdentities.values.toList().reversed.toList();

  MpiPatientIdentity? loadMostRecentMpiIdentity() =>
      _mpiIdentities.isEmpty ? null : _mpiIdentities.values.last;

  // --- Preferences ---

  MyHealthPreferences loadPreferences() =>
      _preferences ?? MyHealthPreferences.defaults();

  void savePreferences(MyHealthPreferences preferences) {
    _preferences = preferences;
    _persist();
  }

  /// Clears every patient-owned collection in this browser vault.
  void resetVault() {
    _records.clear();
    _diaryEntries.clear();
    _masterProfile = null;
    _shareConsents.clear();
    _pairedDestinations.clear();
    _dependants.clear();
    _emergencyContacts.clear();
    _mpiIdentities.clear();
    _preferences = null;
    _persist();
  }

  void _persist() {
    if (!_persistent) return;
    web.window.localStorage.setItem(
      '$_storagePrefix$_key',
      jsonEncode({
        'records': _records.values.map((record) => record.toJson()).toList(),
        'diaryEntries': _diaryEntries.values
            .map((entry) => entry.toJson())
            .toList(),
        if (_masterProfile != null) 'masterProfile': _masterProfile!.toJson(),
        'shareConsents': _shareConsents
            .map((consent) => consent.toJson())
            .toList(),
        'pairedDestinations': _pairedDestinations.values
            .map((p) => p.toJson())
            .toList(),
        'dependants': _dependants.values.map((d) => d.toJson()).toList(),
        'emergencyContacts': _emergencyContacts.values
            .map((c) => c.toJson())
            .toList(),
        'mpiIdentities': _mpiIdentities.values.map((i) => i.toJson()).toList(),
        if (_preferences != null) 'preferences': _preferences!.toJson(),
      }),
    );
  }
}
