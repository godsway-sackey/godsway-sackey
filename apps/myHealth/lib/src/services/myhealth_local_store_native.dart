import 'dart:convert';

import 'package:gs_mpi/gs_mpi.dart';
import 'package:sqlite3/sqlite3.dart';

import '../models/diary_entry.dart';
import '../models/health_record.dart';
import '../models/myhealth_family.dart';
import '../models/myhealth_preferences.dart';
import '../models/myhealth_share.dart';
import '../models/paired_destination.dart';
import '../models/patient_profile.dart';

/// SQLite-backed local store for native and Dart VM targets.
class MyHealthLocalStore {
  final Database _db;

  MyHealthLocalStore._(this._db);

  /// Storage persistence is native and inherently durable on SQLite.
  static Future<bool> requestStoragePersistence() async => true;

  /// Checks whether storage persistence is active (always true for native SQLite).
  static Future<bool> isStoragePersisted() async => true;

  factory MyHealthLocalStore.inMemory() {
    final db = sqlite3.openInMemory();
    _initSchema(db);
    return MyHealthLocalStore._(db);
  }

  factory MyHealthLocalStore.openFile(String path) {
    final db = sqlite3.open(path);
    _initSchema(db);
    return MyHealthLocalStore._(db);
  }

  static void _initSchema(Database db) {
    db.execute('''
      CREATE TABLE IF NOT EXISTS patient_records (
        id TEXT PRIMARY KEY, type TEXT NOT NULL, title TEXT NOT NULL,
        summary TEXT NOT NULL, date TEXT NOT NULL,
        is_patient_entered INTEGER NOT NULL DEFAULT 0,
        provenance_json TEXT NOT NULL, details_json TEXT NOT NULL
      );
    ''');
    db.execute('''
      CREATE TABLE IF NOT EXISTS diary_entries (
        id TEXT PRIMARY KEY, timestamp TEXT NOT NULL, mood TEXT NOT NULL,
        systolic_bp INTEGER, diastolic_bp INTEGER, blood_glucose REAL,
        notes TEXT NOT NULL, is_patient_entered INTEGER NOT NULL DEFAULT 1,
        category TEXT, heart_rate INTEGER, temperature REAL,
        sleep_hours REAL, activity_minutes INTEGER, dss_response TEXT,
        extra_details_json TEXT
      );
    ''');
    try {
      db.execute('ALTER TABLE diary_entries ADD COLUMN category TEXT;');
    } catch (_) {}
    try {
      db.execute('ALTER TABLE diary_entries ADD COLUMN heart_rate INTEGER;');
    } catch (_) {}
    try {
      db.execute('ALTER TABLE diary_entries ADD COLUMN temperature REAL;');
    } catch (_) {}
    try {
      db.execute('ALTER TABLE diary_entries ADD COLUMN sleep_hours REAL;');
    } catch (_) {}
    try {
      db.execute(
        'ALTER TABLE diary_entries ADD COLUMN activity_minutes INTEGER;',
      );
    } catch (_) {}
    try {
      db.execute('ALTER TABLE diary_entries ADD COLUMN dss_response TEXT;');
    } catch (_) {}
    try {
      db.execute(
        'ALTER TABLE diary_entries ADD COLUMN extra_details_json TEXT;',
      );
    } catch (_) {}

    db.execute('''
      CREATE TABLE IF NOT EXISTS master_profile (
        profile_uuid TEXT PRIMARY KEY,
        bound_universal_person_key TEXT,
        given_name TEXT NOT NULL, family_name TEXT NOT NULL,
        date_of_birth TEXT, gender TEXT, phone_number TEXT,
        blood_group TEXT, allergies TEXT, emergency_contact TEXT,
        created_at TEXT NOT NULL, updated_at TEXT NOT NULL
      );
    ''');
    for (final col in [
      'other_names TEXT',
      'national_id TEXT',
      'nhis_number TEXT',
      'nhis_status TEXT',
      'nhis_expiry_date TEXT',
      'emergency_contact_phone TEXT',
      'emergency_relationship TEXT',
      'residential_area TEXT',
      'region TEXT',
      'district TEXT',
      'community TEXT',
      'residential_address TEXT',
      'chronic_conditions TEXT',
      'current_medications TEXT',
      'pin_hash TEXT',
      'pin_salt TEXT',
      'avatar_preset TEXT',
      'avatar_base64 TEXT',
    ]) {
      try {
        db.execute('ALTER TABLE master_profile ADD COLUMN $col;');
      } catch (_) {}
    }
    db.execute('''
      CREATE TABLE IF NOT EXISTS share_consents (
        id TEXT PRIMARY KEY, created_at TEXT NOT NULL,
        destination_facility_id TEXT, destination_name TEXT NOT NULL,
        purpose TEXT NOT NULL, status TEXT NOT NULL,
        bundle_json TEXT NOT NULL, payload_json TEXT NOT NULL
      );
    ''');
    db.execute(
      'CREATE INDEX IF NOT EXISTS idx_share_consents_created ON share_consents (created_at);',
    );

    db.execute('''
      CREATE TABLE IF NOT EXISTS paired_destinations (
        id TEXT PRIMARY KEY,
        facility_name TEXT NOT NULL,
        facility_id TEXT,
        specialist_name TEXT,
        contact_hint TEXT,
        pairing_type TEXT NOT NULL,
        paired_at TEXT NOT NULL,
        pairing_token TEXT,
        is_verified INTEGER NOT NULL DEFAULT 1
      );
    ''');
    db.execute(
      'CREATE INDEX IF NOT EXISTS idx_paired_destinations_date ON paired_destinations (paired_at);',
    );

    db.execute('''
      CREATE TABLE IF NOT EXISTS dependants (
        id TEXT PRIMARY KEY,
        payload_json TEXT NOT NULL,
        linked_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      );
    ''');
    db.execute(
      'CREATE INDEX IF NOT EXISTS idx_dependants_linked ON dependants (linked_at);',
    );
    db.execute('''
      CREATE TABLE IF NOT EXISTS emergency_contacts (
        id TEXT PRIMARY KEY,
        payload_json TEXT NOT NULL,
        created_at TEXT NOT NULL
      );
    ''');
    db.execute('''
      CREATE TABLE IF NOT EXISTS mpi_identities (
        universal_person_key TEXT PRIMARY KEY,
        payload_json TEXT NOT NULL,
        registered_at TEXT NOT NULL
      );
    ''');
    db.execute('''
      CREATE TABLE IF NOT EXISTS preferences (
        id TEXT PRIMARY KEY,
        payload_json TEXT NOT NULL,
        updated_at TEXT NOT NULL
      );
    ''');
  }

  void close() => _db.close();

  void saveRecord(HealthRecord record) {
    _db.execute(
      '''INSERT INTO patient_records (id, type, title, summary, date, is_patient_entered, provenance_json, details_json)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?)
         ON CONFLICT(id) DO UPDATE SET title=excluded.title, summary=excluded.summary,
         date=excluded.date, provenance_json=excluded.provenance_json, details_json=excluded.details_json;''',
      [
        record.id.value,
        record.type.code,
        record.title,
        record.summary,
        record.date.toUtc().toIso8601String(),
        record.isPatientEntered ? 1 : 0,
        jsonEncode(record.provenance.toJson()),
        jsonEncode(record.details),
      ],
    );
  }

  List<HealthRecord> getAllRecords() => _db
      .select('SELECT * FROM patient_records ORDER BY date DESC;')
      .map(
        (row) => HealthRecord(
          id: EntityId(row['id'] as String),
          type: HealthRecordType.values.firstWhere(
            (type) => type.code == row['type'],
            orElse: () => HealthRecordType.clinicalEncounter,
          ),
          title: row['title'] as String,
          summary: row['summary'] as String,
          date: DateTime.parse(row['date'] as String).toUtc(),
          isPatientEntered: (row['is_patient_entered'] as int) == 1,
          provenance: ProvenanceMetadata.fromJson(
            jsonDecode(row['provenance_json'] as String)
                as Map<String, dynamic>,
          ),
          details:
              jsonDecode(row['details_json'] as String) as Map<String, dynamic>,
        ),
      )
      .toList();

  void saveDiaryEntry(DiaryEntry entry) {
    _db.execute(
      '''INSERT INTO diary_entries (id, timestamp, mood, systolic_bp, diastolic_bp, blood_glucose, notes, is_patient_entered, category, heart_rate, temperature, sleep_hours, activity_minutes, dss_response, extra_details_json)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
         ON CONFLICT(id) DO UPDATE SET timestamp=excluded.timestamp, mood=excluded.mood,
         systolic_bp=excluded.systolic_bp, diastolic_bp=excluded.diastolic_bp,
         blood_glucose=excluded.blood_glucose, notes=excluded.notes,
         category=excluded.category, heart_rate=excluded.heart_rate, temperature=excluded.temperature,
         sleep_hours=excluded.sleep_hours, activity_minutes=excluded.activity_minutes,
         dss_response=excluded.dss_response, extra_details_json=excluded.extra_details_json;''',
      [
        entry.id.value,
        entry.timestamp.toUtc().toIso8601String(),
        entry.mood,
        entry.systolicBp,
        entry.diastolicBp,
        entry.bloodGlucose,
        entry.notes,
        entry.isPatientEntered ? 1 : 0,
        entry.category,
        entry.heartRate,
        entry.temperature,
        entry.sleepHours,
        entry.activityMinutes,
        entry.dssResponse,
        jsonEncode(entry.extraDetails),
      ],
    );
  }

  void deleteDiaryEntry(EntityId id) {
    _db.execute('DELETE FROM diary_entries WHERE id = ?;', [id.value]);
  }

  List<DiaryEntry> getAllDiaryEntries() => _db
      .select('SELECT * FROM diary_entries ORDER BY timestamp DESC;')
      .map((row) {
        Map<String, dynamic> extraDetails = const {};
        if (row['extra_details_json'] != null &&
            (row['extra_details_json'] as String).isNotEmpty) {
          try {
            extraDetails = Map<String, dynamic>.from(
              jsonDecode(row['extra_details_json'] as String) as Map,
            );
          } catch (_) {}
        }
        return DiaryEntry(
          id: EntityId(row['id'] as String),
          timestamp: DateTime.parse(row['timestamp'] as String).toUtc(),
          category: row['category'] as String? ?? 'general',
          mood: row['mood'] as String,
          systolicBp: row['systolic_bp'] as int?,
          diastolicBp: row['diastolic_bp'] as int?,
          heartRate: row['heart_rate'] as int?,
          bloodGlucose: (row['blood_glucose'] as num?)?.toDouble(),
          temperature: (row['temperature'] as num?)?.toDouble(),
          sleepHours: (row['sleep_hours'] as num?)?.toDouble(),
          activityMinutes: row['activity_minutes'] as int?,
          notes: row['notes'] as String,
          dssResponse: row['dss_response'] as String?,
          extraDetails: extraDetails,
          isPatientEntered: (row['is_patient_entered'] as int) == 1,
        );
      })
      .toList();

  PatientProfile? loadMasterProfile() {
    final rows = _db.select(
      'SELECT * FROM master_profile ORDER BY updated_at DESC LIMIT 1;',
    );
    if (rows.isEmpty) return null;
    final row = rows.first;
    return PatientProfile(
      profileUuid: EntityId(row['profile_uuid'] as String),
      boundUniversalPersonKey: row['bound_universal_person_key'] != null
          ? EntityId(row['bound_universal_person_key'] as String)
          : null,
      givenName: row['given_name'] as String,
      familyName: row['family_name'] as String,
      otherNames: row['other_names'] as String?,
      dateOfBirth: row['date_of_birth'] != null
          ? DateTime.parse(row['date_of_birth'] as String).toUtc()
          : null,
      gender: row['gender'] as String? ?? 'unspecified',
      phoneNumber: row['phone_number'] as String?,
      nationalId: row['national_id'] as String?,
      nhisNumber: row['nhis_number'] as String?,
      nhisStatus: row['nhis_status'] as String?,
      nhisExpiryDate: row['nhis_expiry_date'] != null
          ? DateTime.parse(row['nhis_expiry_date'] as String).toUtc()
          : null,
      bloodGroup: row['blood_group'] as String?,
      allergies: row['allergies'] as String?,
      emergencyContact: row['emergency_contact'] as String?,
      emergencyContactPhone: row['emergency_contact_phone'] as String?,
      emergencyRelationship: row['emergency_relationship'] as String?,
      residentialArea: row['residential_area'] as String?,
      region: row['region'] as String?,
      district: row['district'] as String?,
      community: row['community'] as String?,
      residentialAddress: row['residential_address'] as String?,
      chronicConditions: row['chronic_conditions'] as String?,
      currentMedications: row['current_medications'] as String?,
      pinHash: row['pin_hash'] as String?,
      pinSalt: row['pin_salt'] as String?,
      avatarPreset: row['avatar_preset'] as String?,
      avatarBase64: row['avatar_base64'] as String?,
      createdAt: DateTime.parse(row['created_at'] as String).toUtc(),
      updatedAt: DateTime.parse(row['updated_at'] as String).toUtc(),
    );
  }

  void saveMasterProfile(PatientProfile profile) {
    _db.execute(
      '''INSERT INTO master_profile (
           profile_uuid, bound_universal_person_key, given_name, family_name, other_names,
           date_of_birth, gender, phone_number, national_id, nhis_number, nhis_status, nhis_expiry_date,
           blood_group, allergies, emergency_contact, emergency_contact_phone, emergency_relationship,
           residential_area, region, district, community, residential_address, chronic_conditions,
           current_medications, pin_hash, pin_salt, avatar_preset, avatar_base64, created_at, updated_at
         )
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
         ON CONFLICT(profile_uuid) DO UPDATE SET
           bound_universal_person_key=excluded.bound_universal_person_key,
           given_name=excluded.given_name, family_name=excluded.family_name, other_names=excluded.other_names,
           date_of_birth=excluded.date_of_birth, gender=excluded.gender, phone_number=excluded.phone_number,
           national_id=excluded.national_id, nhis_number=excluded.nhis_number, nhis_status=excluded.nhis_status,
           nhis_expiry_date=excluded.nhis_expiry_date, blood_group=excluded.blood_group,
           allergies=excluded.allergies, emergency_contact=excluded.emergency_contact,
           emergency_contact_phone=excluded.emergency_contact_phone, emergency_relationship=excluded.emergency_relationship,
           residential_area=excluded.residential_area, region=excluded.region, district=excluded.district,
           community=excluded.community, residential_address=excluded.residential_address,
           chronic_conditions=excluded.chronic_conditions, current_medications=excluded.current_medications,
           pin_hash=excluded.pin_hash, pin_salt=excluded.pin_salt, avatar_preset=excluded.avatar_preset,
           avatar_base64=excluded.avatar_base64, created_at=excluded.created_at, updated_at=excluded.updated_at;''',
      [
        profile.profileUuid.value,
        profile.boundUniversalPersonKey?.value,
        profile.givenName,
        profile.familyName,
        profile.otherNames,
        profile.dateOfBirth?.toUtc().toIso8601String(),
        profile.gender,
        profile.phoneNumber,
        profile.nationalId,
        profile.nhisNumber,
        profile.nhisStatus,
        profile.nhisExpiryDate?.toUtc().toIso8601String(),
        profile.bloodGroup,
        profile.allergies,
        profile.emergencyContact,
        profile.emergencyContactPhone,
        profile.emergencyRelationship,
        profile.residentialArea,
        profile.region,
        profile.district,
        profile.community,
        profile.residentialAddress,
        profile.chronicConditions,
        profile.currentMedications,
        profile.pinHash,
        profile.pinSalt,
        profile.avatarPreset,
        profile.avatarBase64,
        profile.createdAt.toUtc().toIso8601String(),
        profile.updatedAt.toUtc().toIso8601String(),
      ],
    );
  }

  void addShareConsent(ShareConsent consent) {
    _db.execute(
      '''INSERT INTO share_consents (id, created_at, destination_facility_id, destination_name, purpose, status, bundle_json, payload_json)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?)
         ON CONFLICT(id) DO UPDATE SET status=excluded.status,
         payload_json=excluded.payload_json, bundle_json=excluded.bundle_json;''',
      [
        consent.id.value,
        consent.createdAt.toUtc().toIso8601String(),
        consent.destination.facilityId,
        consent.destination.facilityName,
        consent.purpose,
        consent.status,
        jsonEncode(consent.bundle.toJson()),
        consent.payload,
      ],
    );
  }

  List<ShareConsent> getAllShareConsents() => _db
      .select('SELECT * FROM share_consents ORDER BY created_at DESC;')
      .map(
        (row) => ShareConsent(
          id: EntityId(row['id'] as String),
          createdAt: DateTime.parse(row['created_at'] as String).toUtc(),
          destination: ShareDestination(
            facilityName: row['destination_name'] as String,
            facilityId: row['destination_facility_id'] as String?,
          ),
          purpose: row['purpose'] as String,
          bundle: MyHealthShareBundle.fromJson(
            jsonDecode(row['bundle_json'] as String) as Map<String, dynamic>,
          ),
          payload: row['payload_json'] as String,
          status: row['status'] as String,
        ),
      )
      .toList();

  void savePairedDestination(PairedDestination destination) {
    _db.execute(
      '''INSERT INTO paired_destinations (id, facility_name, facility_id, specialist_name, contact_hint, pairing_type, paired_at, pairing_token, is_verified)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
         ON CONFLICT(id) DO UPDATE SET facility_name=excluded.facility_name,
         facility_id=excluded.facility_id, specialist_name=excluded.specialist_name,
         contact_hint=excluded.contact_hint, pairing_type=excluded.pairing_type,
         paired_at=excluded.paired_at, pairing_token=excluded.pairing_token,
         is_verified=excluded.is_verified;''',
      [
        destination.id.value,
        destination.facilityName,
        destination.facilityId,
        destination.specialistName,
        destination.contactHint,
        destination.pairingType,
        destination.pairedAt.toUtc().toIso8601String(),
        destination.pairingToken,
        destination.isVerified ? 1 : 0,
      ],
    );
  }

  List<PairedDestination> getAllPairedDestinations() => _db
      .select('SELECT * FROM paired_destinations ORDER BY paired_at DESC;')
      .map(
        (row) => PairedDestination(
          id: EntityId(row['id'] as String),
          facilityName: row['facility_name'] as String,
          facilityId: row['facility_id'] as String?,
          specialistName: row['specialist_name'] as String?,
          contactHint: row['contact_hint'] as String?,
          pairingType: row['pairing_type'] as String? ?? 'clinic',
          pairedAt: DateTime.parse(row['paired_at'] as String).toUtc(),
          pairingToken: row['pairing_token'] as String?,
          isVerified: (row['is_verified'] as int) == 1,
        ),
      )
      .toList();

  void deletePairedDestination(EntityId id) {
    _db.execute('DELETE FROM paired_destinations WHERE id = ?;', [id.value]);
  }

  // --- Linked dependants (master/sub keys) ---

  void saveDependant(MyHealthDependant dependant) {
    _db.execute(
      '''INSERT INTO dependants (id, payload_json, linked_at, updated_at)
         VALUES (?, ?, ?, ?)
         ON CONFLICT(id) DO UPDATE SET payload_json=excluded.payload_json,
         linked_at=excluded.linked_at, updated_at=excluded.updated_at;''',
      [
        dependant.dependantId.value,
        jsonEncode(dependant.toJson()),
        dependant.linkedAt.toUtc().toIso8601String(),
        dependant.updatedAt.toUtc().toIso8601String(),
      ],
    );
  }

  List<MyHealthDependant> getAllDependants() => _db
      .select('SELECT * FROM dependants ORDER BY linked_at DESC;')
      .map(
        (row) => MyHealthDependant.fromJson(
          jsonDecode(row['payload_json'] as String) as Map<String, dynamic>,
        ),
      )
      .toList();

  void deleteDependant(EntityId id) {
    _db.execute('DELETE FROM dependants WHERE id = ?;', [id.value]);
  }

  // --- Emergency contacts ---

  void saveEmergencyContact(EmergencyContact contact) {
    _db.execute(
      '''INSERT INTO emergency_contacts (id, payload_json, created_at)
         VALUES (?, ?, ?)
         ON CONFLICT(id) DO UPDATE SET payload_json=excluded.payload_json;''',
      [
        contact.id.value,
        jsonEncode(contact.toJson()),
        contact.createdAt.toUtc().toIso8601String(),
      ],
    );
  }

  List<EmergencyContact> getAllEmergencyContacts() => _db
      .select('SELECT * FROM emergency_contacts ORDER BY created_at ASC;')
      .map(
        (row) => EmergencyContact.fromJson(
          jsonDecode(row['payload_json'] as String) as Map<String, dynamic>,
        ),
      )
      .toList();

  void deleteEmergencyContact(EntityId id) {
    _db.execute('DELETE FROM emergency_contacts WHERE id = ?;', [id.value]);
  }

  // --- Local MPI identity registry (offline provisional keys) ---

  void saveMpiIdentity(MpiPatientIdentity identity) {
    _db.execute(
      '''INSERT INTO mpi_identities (universal_person_key, payload_json, registered_at)
         VALUES (?, ?, ?)
         ON CONFLICT(universal_person_key) DO UPDATE SET
         payload_json=excluded.payload_json, registered_at=excluded.registered_at;''',
      [
        identity.universalPersonKey.value,
        jsonEncode(identity.toJson()),
        DateTime.now().toUtc().toIso8601String(),
      ],
    );
  }

  List<MpiPatientIdentity> getAllMpiIdentities() => _db
      .select('SELECT * FROM mpi_identities ORDER BY registered_at DESC;')
      .map(
        (row) => MpiPatientIdentity.fromJson(
          jsonDecode(row['payload_json'] as String) as Map<String, dynamic>,
        ),
      )
      .toList();

  MpiPatientIdentity? loadMostRecentMpiIdentity() {
    final identities = getAllMpiIdentities();
    return identities.isEmpty ? null : identities.first;
  }

  // --- Preferences ---

  MyHealthPreferences loadPreferences() {
    final rows = _db.select("SELECT * FROM preferences WHERE id = 'local';");
    if (rows.isEmpty) return MyHealthPreferences.defaults();
    try {
      return MyHealthPreferences.fromJson(
        jsonDecode(rows.first['payload_json'] as String)
            as Map<String, dynamic>,
      );
    } catch (_) {
      return MyHealthPreferences.defaults();
    }
  }

  void savePreferences(MyHealthPreferences preferences) {
    _db.execute(
      '''INSERT INTO preferences (id, payload_json, updated_at)
         VALUES ('local', ?, ?)
         ON CONFLICT(id) DO UPDATE SET payload_json=excluded.payload_json,
         updated_at=excluded.updated_at;''',
      [
        jsonEncode(preferences.toJson()),
        preferences.updatedAt.toUtc().toIso8601String(),
      ],
    );
  }

  /// Clears every patient-owned table on this device.
  ///
  /// Used only after explicit user confirmation (vault reset / hand-over of the
  /// device). Received records and consent history are removed with the rest of
  /// the local vault.
  void resetVault() {
    for (final table in const [
      'patient_records',
      'diary_entries',
      'master_profile',
      'share_consents',
      'paired_destinations',
      'dependants',
      'emergency_contacts',
      'mpi_identities',
      'preferences',
    ]) {
      _db.execute('DELETE FROM $table;');
    }
  }
}
