import 'dart:async';

import 'package:gs_mpi/gs_mpi.dart';

import '../models/diary_entry.dart';
import '../models/health_record.dart';
import '../models/myhealth_backup.dart';
import '../models/myhealth_family.dart';
import '../models/myhealth_preferences.dart';
import '../models/myhealth_share.dart';
import '../models/myhealth_snapshot.dart';
import '../models/paired_destination.dart';
import '../models/patient_profile.dart';
import '../models/resource_expense.dart';
import '../models/consent_grant.dart';
import '../models/trial_protocol.dart';
import 'myhealth_local_store.dart';
import 'myhealth_mpi_service.dart';

/// Application service managing portable health records, conversational diary,
/// master patient profile, and secure paired sharing.
class MyHealthService {
  /// Version recorded in vault backups.
  static const String appVersion = '0.2.0';

  final MyHealthLocalStore _store;
  MyHealthMpiService? _mpi;

  MyHealthService({required MyHealthLocalStore store}) : _store = store;

  MyHealthLocalStore get store => _store;

  /// MPI bridge for this device (created on first use).
  MyHealthMpiService get mpi => _mpi ??= MyHealthMpiService(store: _store);

  /// Pair / claim a verified screening package from Screening Passport.
  Result<HealthRecord, String> claimScreeningRecord(
    ScreeningDeliveryPackage package,
  ) {
    final outcomeAssessment =
        package.outcome['assessment'] as String? ?? 'Screening Completed';

    final record = HealthRecord(
      id: package.eventId,
      type: HealthRecordType.screening,
      title: 'Community Screening: $outcomeAssessment',
      summary:
          'Observations: ${package.observations.length} clinical measures recorded.',
      date: package.eventDate,
      isPatientEntered: false,
      provenance: package.provenance,
      details: {
        'observations': package.observations,
        'outcome': package.outcome,
        'claimCode': package.claimCode,
      },
    );

    _store.saveRecord(record);
    return Success(record);
  }

  /// Receive a verified clinical encounter record from ClinicOS.
  Result<HealthRecord, String> receiveClinicOSEncounter({
    required EntityId encounterId,
    required String title,
    required String clinicalSummary,
    required DateTime encounterDate,
    required ProvenanceMetadata provenance,
    Map<String, dynamic> clinicalDetails = const {},
  }) {
    final record = HealthRecord(
      id: encounterId,
      type: HealthRecordType.clinicalEncounter,
      title: title,
      summary: clinicalSummary,
      date: encounterDate,
      isPatientEntered: false,
      provenance: provenance,
      details: clinicalDetails,
    );

    _store.saveRecord(record);
    return Success(record);
  }

  /// Add a patient-generated health data (PGHD) entry in the diary offline.
  Result<DiaryEntry, String> addDiaryEntry({
    required String mood,
    int? systolicBp,
    int? diastolicBp,
    double? bloodGlucose,
    required String notes,
  }) {
    final entry = DiaryEntry(
      id: EntityId.generate('DIARY'),
      timestamp: DateTime.now().toUtc(),
      category: systolicBp != null ? 'vitals' : 'mental_wellbeing',
      mood: mood,
      systolicBp: systolicBp,
      diastolicBp: diastolicBp,
      bloodGlucose: bloodGlucose,
      notes: notes,
      isPatientEntered: true,
      dssResponse: generateSafeDssResponse(
        category: systolicBp != null ? 'vitals' : 'mental_wellbeing',
        mood: mood,
        systolicBp: systolicBp,
        diastolicBp: diastolicBp,
        bloodGlucose: bloodGlucose,
        notes: notes,
      ),
    );

    _store.saveDiaryEntry(entry);
    return Success(entry);
  }

  /// Add a categorized conversational diary check-in with safe DSS response.
  Result<DiaryEntry, String> addCategorizedDiaryEntry({
    required String category,
    String mood = 'Good',
    int? systolicBp,
    int? diastolicBp,
    int? heartRate,
    double? bloodGlucose,
    double? temperature,
    double? sleepHours,
    int? activityMinutes,
    required String notes,
    Map<String, dynamic> extraDetails = const {},
  }) {
    final dssResponse = generateSafeDssResponse(
      category: category,
      mood: mood,
      systolicBp: systolicBp,
      diastolicBp: diastolicBp,
      heartRate: heartRate,
      bloodGlucose: bloodGlucose,
      temperature: temperature,
      sleepHours: sleepHours,
      activityMinutes: activityMinutes,
      notes: notes,
      extraDetails: extraDetails,
    );

    final entry = DiaryEntry(
      id: EntityId.generate('DIARY'),
      timestamp: DateTime.now().toUtc(),
      category: category,
      mood: mood,
      systolicBp: systolicBp,
      diastolicBp: diastolicBp,
      heartRate: heartRate,
      bloodGlucose: bloodGlucose,
      temperature: temperature,
      sleepHours: sleepHours,
      activityMinutes: activityMinutes,
      notes: notes,
      dssResponse: dssResponse,
      extraDetails: extraDetails,
      isPatientEntered: true,
    );

    _store.saveDiaryEntry(entry);
    return Success(entry);
  }

  /// Generates a conversational DSS-style guidance summary that strictly avoids
  /// clinical diagnoses, clinical thresholds, or treatment instructions.
  static String generateSafeDssResponse({
    required String category,
    String mood = 'Good',
    int? systolicBp,
    int? diastolicBp,
    int? heartRate,
    double? bloodGlucose,
    double? temperature,
    double? sleepHours,
    int? activityMinutes,
    String notes = '',
    Map<String, dynamic> extraDetails = const {},
  }) {
    switch (category) {
      case 'vitals':
        final measures = <String>[];
        if (systolicBp != null && diastolicBp != null) {
          measures.add('blood pressure ($systolicBp/$diastolicBp mmHg)');
        }
        if (heartRate != null) {
          measures.add('heart rate ($heartRate bpm)');
        }
        if (bloodGlucose != null) {
          measures.add('blood glucose ($bloodGlucose mmol/L)');
        }
        if (temperature != null) {
          measures.add('temperature ($temperature °C)');
        }
        final measureSummary = measures.isNotEmpty
            ? measures.join(', ')
            : 'your vital readings';

        return 'Thank you for logging $measureSummary. '
            'Consistently recording your vital signs helps you and your care team observe your baseline trends over time. '
            'Remember: myHealth is for personal observation and does not replace medical advice. If you experience severe headache, dizziness, chest pressure, or shortness of breath, please consult a healthcare professional immediately.';

      case 'mental_wellbeing':
        return 'Thank you for checking in on your mental wellbeing today. '
            'Your mood was logged as "$mood". Taking a quiet moment to reflect on your energy and emotions supports your self-awareness. '
            'If you ever feel persistent sadness, anxiety, or stress that impacts your daily life, consider speaking with a trusted healthcare provider or counselor.';

      case 'symptoms':
        final symptomName = extraDetails['symptomName'] as String?;
        final severity = extraDetails['severity'] as String?;
        final symptomContext = symptomName != null && symptomName.isNotEmpty
            ? 'your observation of "$symptomName"${severity != null ? " ($severity severity)" : ""}'
            : 'your symptom notes';

        return 'We have securely saved $symptomContext to your personal diary. '
            'Tracking when symptoms appear and how they evolve gives your doctor valuable context during your next consultation. '
            'Please seek immediate medical care if you experience severe pain, difficulty breathing, high fever, or any symptom that causes urgent concern.';

      case 'activity_sleep':
        final restParts = <String>[];
        if (sleepHours != null) {
          restParts.add('$sleepHours hours of sleep');
        }
        if (activityMinutes != null) {
          restParts.add('$activityMinutes minutes of movement');
        }
        final summary = restParts.isNotEmpty
            ? restParts.join(' and ')
            : 'your rest and movement check-in';

        return 'Your activity and sleep log ($summary) has been saved. '
            'Balancing adequate sleep with gentle daily movement supports physical stamina and mental clarity over time.';

      default:
        return 'Thank you for completing your wellness check-in. '
            'Your personal observations are safely stored on your device and will be available whenever you review your health journey or consult your care team.';
    }
  }

  List<HealthRecord> getRecords() => _store.getAllRecords();

  List<DiaryEntry> getDiaryEntries() => _store.getAllDiaryEntries();

  /// Returns the single master patient profile on this device (or null).
  PatientProfile? getMasterPatientProfile() => _store.loadMasterProfile();

  /// Returns the currently active profile (the dependant if managing one, or master profile).
  PatientProfile? getActivePatientProfile() {
    if (isManagingDependant) {
      final dep = getActiveDependant();
      if (dep != null) return dep.toProfile();
    }
    return getMasterPatientProfile();
  }

  /// Creates the device's single master patient profile.
  Result<PatientProfile, String> createMasterPatientProfile({
    required String givenName,
    required String familyName,
    String? otherNames,
    DateTime? dateOfBirth,
    String gender = 'female',
    String? maritalStatus,
    String? phoneNumber,
    String? nationalId,
    String? nhisNumber,
    String? nhisStatus,
    DateTime? nhisExpiryDate,
    String? bloodGroup,
    String? allergies,
    String? emergencyContact,
    String? emergencyContactPhone,
    String? emergencyRelationship,
    String? residentialArea,
    String? region,
    String? district,
    String? community,
    String? residentialAddress,
    String? chronicConditions,
    String? currentMedications,
    String? pin,
    String? avatarPreset,
    String? avatarBase64,
    EntityId? boundUniversalPersonKey,
  }) {
    if (_store.loadMasterProfile() != null) {
      return Failure('A master patient profile already exists on this device.');
    }
    final now = DateTime.now().toUtc();
    String? pinHash;
    String? pinSalt;
    if (pin != null && pin.trim().isNotEmpty) {
      pinSalt = EntityId.generate('SALT').value;
      pinHash = PatientProfile.hashPin(pin.trim(), pinSalt);
    }
    final profile = PatientProfile(
      profileUuid: EntityId.generate('PROFILE'),
      boundUniversalPersonKey: boundUniversalPersonKey,
      givenName: givenName.trim(),
      familyName: familyName.trim(),
      otherNames: otherNames?.trim(),
      dateOfBirth: dateOfBirth,
      gender: PatientProfile.genders.contains(gender) ? gender : 'female',
      maritalStatus: maritalStatus?.trim(),
      phoneNumber: phoneNumber?.trim(),
      nationalId: nationalId?.trim(),
      nhisNumber: nhisNumber?.trim(),
      nhisStatus: nhisStatus?.trim(),
      nhisExpiryDate: nhisExpiryDate,
      bloodGroup: PatientProfile.bloodGroups.contains(bloodGroup ?? '')
          ? bloodGroup
          : null,
      allergies: allergies?.trim(),
      emergencyContact: emergencyContact?.trim(),
      emergencyContactPhone: emergencyContactPhone?.trim(),
      emergencyRelationship: emergencyRelationship?.trim(),
      residentialArea: residentialArea?.trim(),
      region: region?.trim(),
      district: district?.trim(),
      community: community?.trim(),
      residentialAddress: residentialAddress?.trim(),
      chronicConditions: chronicConditions?.trim(),
      currentMedications: currentMedications?.trim(),
      pinHash: pinHash,
      pinSalt: pinSalt,
      avatarPreset: avatarPreset,
      avatarBase64: avatarBase64,
      createdAt: now,
      updatedAt: now,
    );
    _store.saveMasterProfile(profile);
    return Success(profile);
  }

  /// Verifies the entered PIN against the master profile.
  bool verifyMasterPin(String pin) {
    final profile = getActivePatientProfile();
    if (profile == null) return false;
    return profile.verifyPin(pin);
  }

  /// Edits the existing master patient profile.
  Result<PatientProfile, String> updateMasterPatientProfile({
    String? givenName,
    String? familyName,
    String? otherNames,
    DateTime? dateOfBirth,
    String? gender,
    String? maritalStatus,
    String? phoneNumber,
    String? nationalId,
    String? nhisNumber,
    String? nhisStatus,
    DateTime? nhisExpiryDate,
    String? bloodGroup,
    String? allergies,
    String? emergencyContact,
    String? emergencyContactPhone,
    String? emergencyRelationship,
    String? residentialArea,
    String? region,
    String? district,
    String? community,
    String? residentialAddress,
    String? chronicConditions,
    String? currentMedications,
    String? newPin,
    String? avatarPreset,
    String? avatarBase64,
  }) {
    final current = _store.loadMasterProfile();
    if (current == null) {
      return Failure('Create a master patient profile before editing it.');
    }
    String? pinHash = current.pinHash;
    String? pinSalt = current.pinSalt;
    if (newPin != null && newPin.trim().isNotEmpty) {
      pinSalt = EntityId.generate('SALT').value;
      pinHash = PatientProfile.hashPin(newPin.trim(), pinSalt);
    }
    final effectiveGender = gender != null
        ? (PatientProfile.genders.contains(gender) ? gender : 'female')
        : current.gender;
    final updated = PatientProfile(
      profileUuid: current.profileUuid,
      boundUniversalPersonKey: current.boundUniversalPersonKey,
      givenName: givenName?.trim() ?? current.givenName,
      familyName: familyName?.trim() ?? current.familyName,
      otherNames: otherNames?.trim() ?? current.otherNames,
      dateOfBirth: dateOfBirth ?? current.dateOfBirth,
      gender: effectiveGender,
      maritalStatus: maritalStatus?.trim() ?? current.maritalStatus,
      phoneNumber: phoneNumber?.trim() ?? current.phoneNumber,
      nationalId: nationalId?.trim() ?? current.nationalId,
      nhisNumber: nhisNumber?.trim() ?? current.nhisNumber,
      nhisStatus: nhisStatus?.trim() ?? current.nhisStatus,
      nhisExpiryDate: nhisExpiryDate ?? current.nhisExpiryDate,
      bloodGroup: bloodGroup != null
          ? (PatientProfile.bloodGroups.contains(bloodGroup) ? bloodGroup : null)
          : current.bloodGroup,
      allergies: allergies?.trim() ?? current.allergies,
      emergencyContact: emergencyContact?.trim() ?? current.emergencyContact,
      emergencyContactPhone:
          emergencyContactPhone?.trim() ?? current.emergencyContactPhone,
      emergencyRelationship:
          emergencyRelationship?.trim() ?? current.emergencyRelationship,
      residentialArea: residentialArea?.trim() ?? current.residentialArea,
      region: region?.trim() ?? current.region,
      district: district?.trim() ?? current.district,
      community: community?.trim() ?? current.community,
      residentialAddress:
          residentialAddress?.trim() ?? current.residentialAddress,
      chronicConditions: chronicConditions?.trim() ?? current.chronicConditions,
      currentMedications:
          currentMedications?.trim() ?? current.currentMedications,
      pinHash: pinHash,
      pinSalt: pinSalt,
      avatarPreset: avatarPreset ?? current.avatarPreset,
      avatarBase64: avatarBase64 ?? current.avatarBase64,
      createdAt: current.createdAt,
      updatedAt: DateTime.now().toUtc(),
    );
    _store.saveMasterProfile(updated);
    return Success(updated);
  }

  // --- QR-based Paired Destinations ---

  List<PairedDestination> getPairedDestinations() =>
      _store.getAllPairedDestinations();

  void savePairedDestination(PairedDestination destination) =>
      _store.savePairedDestination(destination);

  void deletePairedDestination(EntityId id) =>
      _store.deletePairedDestination(id);

  /// Produces a user-selected, least-data share bundle addressed to a ClinicOS
  /// destination and records the consent locally.
  ///
  /// Requires a verified paired destination; production exchange is blocked
  /// without verified pairing.
  Result<MyHealthShareBundle, String> createShareBundle({
    required ShareDestination destination,
    required String purpose,
    Set<String> profileFields = const {},
    Set<EntityId> recordIds = const {},
    Set<EntityId> diaryEntryIds = const {},
    bool requireVerifiedPairing = true,
  }) {
    final profile = getActivePatientProfile();
    if (profile == null) {
      return Failure(
        'Create your master patient profile before sharing with a clinic.',
      );
    }
    if (destination.facilityName.trim().isEmpty) {
      return Failure('Select a verified destination facility.');
    }

    if (requireVerifiedPairing) {
      final paired = _store.getAllPairedDestinations();
      final isPaired = paired.any(
        (p) =>
            p.isVerified &&
            (p.facilityName.trim().toLowerCase() ==
                    destination.facilityName.trim().toLowerCase() ||
                (destination.facilityId != null &&
                    p.facilityId == destination.facilityId)),
      );
      if (!isPaired) {
        return Failure(
          'Production exchange is blocked: this destination is not verified or paired. Please pair via QR code first.',
        );
      }
    }

    if (profileFields.isEmpty && recordIds.isEmpty && diaryEntryIds.isEmpty) {
      return Failure('Select at least one detail to share.');
    }

    final allRecords = _store.getAllRecords();
    final allDiary = _store.getAllDiaryEntries();
    final selectedRecords = <Map<String, dynamic>>[
      for (final record in allRecords)
        if (recordIds.contains(record.id)) record.toJson(),
    ];
    final selectedDiary = <Map<String, dynamic>>[
      for (final entry in allDiary)
        if (diaryEntryIds.contains(entry.id)) entry.toJson(),
    ];

    final now = DateTime.now().toUtc();
    final bundle = MyHealthShareBundle(
      bundleId: EntityId.generate('SHARE'),
      patientProfileUuid: profile.profileUuid,
      generatedAt: now,
      destination: destination,
      purpose: purpose,
      profile: profile.toShareableJson(
        profileFields.intersection(PatientProfile.shareableFields),
      ),
      records: selectedRecords,
      diaryEntries: selectedDiary,
    );

    final consent = ShareConsent(
      id: bundle.bundleId,
      createdAt: now,
      destination: destination,
      purpose: purpose,
      bundle: bundle,
      payload: bundle.encodePayload(),
      status: 'queued',
    );
    _store.addShareConsent(consent);
    return Success(bundle);
  }

  /// Local audit history of every share bundle created on this device.
  List<ShareConsent> getShareHistory() => _store.getAllShareConsents();

  // --- Master Patient Index (MPI) ---

  /// Binds an authoritative MPI universal person key supplied by a
  /// participating facility.
  ///
  /// The existing profile key is retained as the local identity; only the
  /// binding changes, so previously issued provisional codes remain traceable.
  Result<PatientProfile, String> bindUniversalPersonKey(
    EntityId universalPersonKey,
  ) {
    final current = _store.loadMasterProfile();
    if (current == null) {
      return const Failure(
        'Create your master patient profile before binding an MPI key.',
      );
    }
    if (universalPersonKey.value.trim().isEmpty) {
      return const Failure('The supplied MPI key was empty.');
    }
    if (current.boundUniversalPersonKey == universalPersonKey) {
      return Success(current);
    }

    final updated = PatientProfile(
      profileUuid: current.profileUuid,
      boundUniversalPersonKey: universalPersonKey,
      givenName: current.givenName,
      familyName: current.familyName,
      dateOfBirth: current.dateOfBirth,
      gender: current.gender,
      phoneNumber: current.phoneNumber,
      bloodGroup: current.bloodGroup,
      allergies: current.allergies,
      emergencyContact: current.emergencyContact,
      createdAt: current.createdAt,
      updatedAt: DateTime.now().toUtc(),
    );
    _store.saveMasterProfile(updated);
    unawaitedIdentityRefresh(updated);
    return Success(updated);
  }

  /// Refreshes the local MPI registry entry without blocking the caller.
  void unawaitedIdentityRefresh(PatientProfile profile) {
    mpi.ensureIdentity(profile).ignore();
  }

  // --- Patient preferences (local only) ---

  MyHealthPreferences getPreferences() => _store.loadPreferences();

  void savePreferences(MyHealthPreferences preferences) =>
      _store.savePreferences(preferences);

  /// Applies an opt-in/opt-out change and records when it happened.
  MyHealthPreferences updatePreferences({
    Set<String>? trackedMeasurementIds,
    bool? healthPathEnabled,
    String? healthPathResearchConsentVersion,
    DateTime? healthPathResearchConsentedAt,
    DateTime? healthPathResearchWithdrawnAt,
    bool? researchMatching,
    bool? anonymisedDataLeasing,
    bool? aiModelTraining,
    bool? routineFacilityUpload,
    bool? publicHealthHeatmaps,
    bool? guardianCrossChecks,
    bool? emergencyDetailsInIdQr,
    int? shareTtlHours,
    String? themeMode,
    bool? cloudBackupEnabled,
    DateTime? lastCloudBackupAt,
  }) {
    final updated = getPreferences().copyWith(
      trackedMeasurementIds: trackedMeasurementIds,
      healthPathEnabled: healthPathEnabled,
      healthPathResearchConsentVersion: healthPathResearchConsentVersion,
      healthPathResearchConsentedAt: healthPathResearchConsentedAt,
      healthPathResearchWithdrawnAt: healthPathResearchWithdrawnAt,
      researchMatching: researchMatching,
      anonymisedDataLeasing: anonymisedDataLeasing,
      aiModelTraining: aiModelTraining,
      routineFacilityUpload: routineFacilityUpload,
      publicHealthHeatmaps: publicHealthHeatmaps,
      guardianCrossChecks: guardianCrossChecks,
      emergencyDetailsInIdQr: emergencyDetailsInIdQr,
      shareTtlHours: shareTtlHours,
      themeMode: themeMode,
      cloudBackupEnabled: cloudBackupEnabled,
      lastCloudBackupAt: lastCloudBackupAt,
      updatedAt: DateTime.now().toUtc(),
    );
    _store.savePreferences(updated);
    return updated;
  }

  bool get hasActiveHealthPathResearchConsent {
    final preferences = getPreferences();
    return preferences.healthPathResearchConsentedAt != null &&
        preferences.healthPathResearchWithdrawnAt == null;
  }

  void recordHealthPathResearchConsent({required String version}) {
    updatePreferences(
      healthPathResearchConsentVersion: version,
      healthPathResearchConsentedAt: DateTime.now().toUtc(),
    );
  }

  void withdrawHealthPathResearchConsent() =>
      updatePreferences(healthPathResearchWithdrawnAt: DateTime.now().toUtc());

  /// Retention window applied to newly generated offline share tokens.
  Duration get shareTtl => Duration(hours: getPreferences().shareTtlHours);

  // --- Active Profile / Subject Selection ---
  String? _activeSubjectId;
  String get activeSubjectId => _activeSubjectId ?? 'SELF';
  bool get isManagingDependant => _activeSubjectId != null && _activeSubjectId != 'SELF';

  void setActiveSubject(String? subjectId) {
    _activeSubjectId = (subjectId == null || subjectId == 'SELF') ? null : subjectId;
  }

  MyHealthDependant? getActiveDependant() {
    if (!isManagingDependant) return null;
    return getDependants().cast<MyHealthDependant?>().firstWhere(
      (d) => d?.dependantId.value == _activeSubjectId,
      orElse: () => null,
    );
  }

  // --- Linked dependants (master/sub keys) ---

  List<MyHealthDependant> getDependants() => _store.getAllDependants();

  /// Links a dependant under this account and registers their sub-key locally.
  Result<MyHealthDependant, String> addDependant({
    required String givenName,
    required String familyName,
    String? otherNames,
    String relationship = 'Child',
    String gender = 'female',
    DateTime? dateOfBirth,
    String? nationalId,
    String? nhisNumber,
    String? nhisStatus,
    DateTime? nhisExpiryDate,
    String? maritalStatus,
    String? phoneNumber,
    String? community,
    String? residentialAddress,
    String? emergencyContact,
    String? emergencyContactPhone,
    String? emergencyRelationship,
    String? chronicConditions,
    String? bloodGroup,
    String? allergies,
    String? notes,
  }) {
    if (givenName.trim().isEmpty && familyName.trim().isEmpty) {
      return const Failure('Enter the dependant name before linking them.');
    }

    final dependant = MyHealthDependant.create(
      givenName: givenName.trim(),
      familyName: familyName.trim(),
      otherNames: otherNames?.trim(),
      relationship: MyHealthDependant.relationships.contains(relationship)
          ? relationship
          : 'Other',
      gender: PatientProfile.genders.contains(gender) ? gender : 'female',
      dateOfBirth: dateOfBirth,
      nationalId: nationalId?.trim(),
      nhisNumber: nhisNumber?.trim(),
      nhisStatus: nhisStatus?.trim(),
      nhisExpiryDate: nhisExpiryDate,
      maritalStatus: maritalStatus?.trim(),
      phoneNumber: phoneNumber?.trim(),
      community: community?.trim(),
      residentialAddress: residentialAddress?.trim(),
      emergencyContact: emergencyContact?.trim(),
      emergencyContactPhone: emergencyContactPhone?.trim(),
      emergencyRelationship: emergencyRelationship?.trim(),
      chronicConditions: chronicConditions?.trim(),
      bloodGroup: PatientProfile.bloodGroups.contains(bloodGroup ?? '')
          ? bloodGroup
          : null,
      allergies: allergies?.trim(),
      notes: notes?.trim(),
    );

    _store.saveDependant(dependant);
    return Success(dependant);
  }

  /// Updates an existing dependant family profile.
  Result<MyHealthDependant, String> updateDependant(MyHealthDependant dependant) {
    _store.saveDependant(dependant);
    return Success(dependant);
  }

  /// Saves a personal height or weight observation in the shared offline
  /// observation timeline. Height is retained for subsequent BMI calculations;
  /// it is not copied into a separate HealthPath record store.
  Result<DiaryEntry, String> addBodyMeasurement({
    double? heightCm,
    double? weightKg,
    DateTime? timestamp,
    String notes = '',
  }) {
    if (heightCm == null && weightKg == null) {
      return const Failure('Enter a height, weight, or both.');
    }
    if ((heightCm != null && (heightCm <= 0 || heightCm > 300)) ||
        (weightKg != null && (weightKg <= 0 || weightKg > 700))) {
      return const Failure(
        'Enter measurements using centimetres and kilograms.',
      );
    }
    final entry = DiaryEntry(
      id: EntityId.generate('OBS'),
      timestamp: (timestamp ?? DateTime.now()).toUtc(),
      category: 'body_measurements',
      mood: 'Not recorded',
      notes: notes.trim(),
      extraDetails: {
        if (heightCm != null) 'heightCm': heightCm,
        if (weightKg != null) 'weightKg': weightKg,
        'origin': 'self-reported',
        'unitSystem': 'metric',
      },
    );
    _store.saveDiaryEntry(entry);
    return Success(entry);
  }

  /// A baseline is a timestamped observation and never overwrites later or
  /// earlier measurements. The flag only changes how HealthPath presents it.
  Result<DiaryEntry, String> saveHealthPathBaseline({
    double? heightCm,
    double? weightKg,
    String source = 'self-reported',
    String notes = '',
  }) {
    final result = addBodyMeasurement(
      heightCm: heightCm,
      weightKg: weightKg,
      notes: notes,
    );
    final entry = result.valueOrNull;
    if (entry == null) return result;
    final baseline = DiaryEntry(
      id: entry.id,
      timestamp: entry.timestamp,
      category: entry.category,
      mood: entry.mood,
      notes: entry.notes,
      extraDetails: {...entry.extraDetails, 'baseline': true, 'origin': source},
    );
    _store.saveDiaryEntry(baseline);
    return Success(baseline);
  }

  List<DiaryEntry> getHealthPathJourneys() => getDiaryEntries()
      .where((entry) => entry.category == 'healthpath_journey')
      .toList();

  DiaryEntry? get activeHealthPathJourney =>
      getHealthPathJourneys().cast<DiaryEntry?>().firstWhere(
        (entry) => entry?.extraDetails['status'] == 'active',
        orElse: () => null,
      );

  Result<DiaryEntry, String> createHealthPathJourney({
    required String goal,
    required String measure,
    required String approach,
    required int baselineDays,
    required int reminderDays,
    EntityId? targetSubjectId,
  }) {
    final masterProfile = getMasterPatientProfile();
    if (targetSubjectId != null &&
        masterProfile != null &&
        targetSubjectId != masterProfile.profileUuid) {
      return const Failure(
        'Ethical & Governance Boundary: N-of-1 personal research journeys cannot be initiated for family members or dependants through myHealth.',
      );
    }
    if (!hasActiveHealthPathResearchConsent) {
      return const Failure(
        'Research consent is required before starting a personal discovery journey.',
      );
    }
    if (goal.trim().isEmpty || measure.trim().isEmpty) {
      return const Failure('Enter a goal and what you will observe.');
    }
    if (activeHealthPathJourney != null) {
      return const Failure(
        'Complete or archive the active journey before starting another.',
      );
    }
    final entry = DiaryEntry(
      id: EntityId.generate('JOURNEY'),
      timestamp: DateTime.now().toUtc(),
      category: 'healthpath_journey',
      mood: 'Not recorded',
      notes: '',
      extraDetails: {
        'status': 'active',
        'goal': goal.trim(),
        'measure': measure.trim(),
        'approach': approach,
        'baselineDays': baselineDays,
        'reminderDays': reminderDays,
        'origin': 'user-configured',
      },
    );
    _store.saveDiaryEntry(entry);
    return Success(entry);
  }

  void updateHealthPathJourneyStatus(EntityId id, String status) {
    final existing = getHealthPathJourneys()
        .where((e) => e.id == id)
        .firstOrNull;
    if (existing == null) return;
    _store.saveDiaryEntry(
      DiaryEntry(
        id: existing.id,
        timestamp: existing.timestamp,
        category: existing.category,
        mood: existing.mood,
        notes: existing.notes,
        extraDetails: {
          ...existing.extraDetails,
          'status': status,
          'completedAt': DateTime.now().toUtc().toIso8601String(),
        },
      ),
    );
  }

  void deleteHealthPathJourney(EntityId id) {
    _store.deleteDiaryEntry(id);
  }

  void resetHealthPathJourney(EntityId id) {
    final existing = getHealthPathJourneys()
        .where((e) => e.id == id)
        .firstOrNull;
    if (existing == null) return;
    _store.saveDiaryEntry(
      DiaryEntry(
        id: existing.id,
        timestamp: DateTime.now().toUtc(),
        category: existing.category,
        mood: existing.mood,
        notes: existing.notes,
        extraDetails: {
          ...existing.extraDetails,
          'status': 'active',
          'resetAt': DateTime.now().toUtc().toIso8601String(),
        },
      ),
    );
  }

  /// Latest known height from the same profile's observation timeline.
  double? latestHeightCm() {
    for (final entry in getDiaryEntries()) {
      final value = entry.extraDetails['heightCm'];
      if (value is num) return value.toDouble();
    }
    return null;
  }

  void deleteDependant(EntityId dependantId) =>
      _store.deleteDependant(dependantId);

  /// Deliberately returns false until an identity/relationship verification
  /// workflow is supplied by an authorized facility. A local family entry
  /// alone never grants access to clinical records, research export, or proxy
  /// N-of-1 functionality.
  bool canRecordForDependant(EntityId dependantId) {
    final dependant = getDependants()
        .where((item) => item.dependantId == dependantId)
        .firstOrNull;
    return dependant?.authorizationStatus == 'routine_monitoring_authorized';
  }

  // --- Emergency contacts ---

  List<EmergencyContact> getEmergencyContacts() =>
      _store.getAllEmergencyContacts();

  Result<EmergencyContact, String> addEmergencyContact({
    required String name,
    required String relationship,
    required String phoneNumber,
    bool isPrimary = false,
  }) {
    if (name.trim().isEmpty || phoneNumber.trim().isEmpty) {
      return const Failure('A contact name and phone number are required.');
    }

    final contact = EmergencyContact.create(
      name: name.trim(),
      relationship: relationship.trim(),
      phoneNumber: phoneNumber.trim(),
      isPrimary: isPrimary,
    );

    if (isPrimary) {
      for (final existing in getEmergencyContacts()) {
        if (existing.isPrimary) {
          _store.saveEmergencyContact(
            EmergencyContact(
              id: existing.id,
              name: existing.name,
              relationship: existing.relationship,
              phoneNumber: existing.phoneNumber,
              isPrimary: false,
              createdAt: existing.createdAt,
            ),
          );
        }
      }
    }

    _store.saveEmergencyContact(contact);
    return Success(contact);
  }

  void deleteEmergencyContact(EntityId id) => _store.deleteEmergencyContact(id);

  /// Emergency subset used by the patient ID QR and the emergency card.
  ///
  /// Returns an empty summary when nothing is recorded, so no empty block is
  /// ever transmitted.
  MpiEmergencySummary emergencySummary({
    PatientProfile? profile,
    MyHealthDependant? dependant,
  }) {
    final contacts = getEmergencyContacts();
    EmergencyContact? primary;
    for (final contact in contacts) {
      if (contact.isPrimary) {
        primary = contact;
        break;
      }
    }
    if (primary == null && contacts.isNotEmpty) {
      primary = contacts.first;
    }

    final resolvedProfile = profile ?? _store.loadMasterProfile();

    return MpiEmergencySummary(
      bloodGroup: dependant?.bloodGroup ?? resolvedProfile?.bloodGroup,
      allergies: dependant?.allergies ?? resolvedProfile?.allergies,
      emergencyContact: primary?.smsLine ?? resolvedProfile?.emergencyContact,
    );
  }

  // --- Dashboard snapshot ---

  MyHealthSnapshot getSnapshot() => MyHealthSnapshot.derive(
    records: getRecords(),
    diaryEntries: getDiaryEntries(),
  );

  // --- Offline portability: vault export / restore ---

  /// Builds a portable backup of everything this device holds for the patient.
  MyHealthVaultBackup exportVault() {
    final profile = getActivePatientProfile();
    return MyHealthVaultBackup(
      exportedAt: DateTime.now().toUtc(),
      appVersion: appVersion,
      profile: profile?.toJson(),
      records: [for (final record in getRecords()) record.toJson()],
      diaryEntries: [for (final entry in getDiaryEntries()) entry.toJson()],
      shareConsents: [
        for (final consent in getShareHistory()) consent.toJson(),
      ],
      pairedDestinations: [
        for (final destination in getPairedDestinations()) destination.toJson(),
      ],
      dependants: [for (final dependant in getDependants()) dependant.toJson()],
      emergencyContacts: [
        for (final contact in getEmergencyContacts()) contact.toJson(),
      ],
      mpiIdentities: [
        for (final identity in _store.getAllMpiIdentities()) identity.toJson(),
      ],
      preferences: getPreferences().toJson(),
    );
  }

  /// Encoded JSON document for the exported vault.
  String exportVaultPayload() => exportVault().encode();

  /// Restores a vault backup produced by [exportVault].
  ///
  /// Items are merged by identifier: an existing record, entry, consent,
  /// destination, dependant, contact or MPI identity with the same id is
  /// replaced, everything else is preserved.
  Result<VaultRestoreReport, String> importVault(String raw) {
    final backup = MyHealthVaultBackup.tryDecode(raw);
    if (backup == null) {
      return const Failure(
        'That text is not a myHealth vault backup. Export a backup first, then paste its full contents here.',
      );
    }

    var profileRestored = false;
    if (backup.profile != null) {
      try {
        _store.saveMasterProfile(PatientProfile.fromJson(backup.profile!));
        profileRestored = true;
      } catch (_) {
        return const Failure('The backup master profile could not be read.');
      }
    }

    for (final json in backup.records) {
      _store.saveRecord(HealthRecord.fromJson(json));
    }
    for (final json in backup.diaryEntries) {
      _store.saveDiaryEntry(DiaryEntry.fromJson(json));
    }
    for (final json in backup.shareConsents) {
      _store.addShareConsent(ShareConsent.fromJson(json));
    }
    for (final json in backup.pairedDestinations) {
      _store.savePairedDestination(PairedDestination.fromJson(json));
    }
    for (final json in backup.dependants) {
      _store.saveDependant(MyHealthDependant.fromJson(json));
    }
    for (final json in backup.emergencyContacts) {
      _store.saveEmergencyContact(EmergencyContact.fromJson(json));
    }
    for (final json in backup.mpiIdentities) {
      _store.saveMpiIdentity(MpiPatientIdentity.fromJson(json));
    }

    var preferencesRestored = false;
    if (backup.preferences.isNotEmpty) {
      _store.savePreferences(MyHealthPreferences.fromJson(backup.preferences));
      preferencesRestored = true;
    }

    return Success(
      VaultRestoreReport(
        records: backup.records.length,
        diaryEntries: backup.diaryEntries.length,
        shareConsents: backup.shareConsents.length,
        pairedDestinations: backup.pairedDestinations.length,
        dependants: backup.dependants.length,
        emergencyContacts: backup.emergencyContacts.length,
        mpiIdentities: backup.mpiIdentities.length,
        profileRestored: profileRestored,
        preferencesRestored: preferencesRestored,
      ),
    );
  }

  /// Clears this device's local vault. Callers must confirm with the patient.
  void resetVault() => _store.resetVault();

  // --- Draft Management ---
  final Map<String, Map<String, dynamic>> _checkInDrafts = {};

  Map<String, dynamic>? getCheckInDraft({String? subjectId}) {
    final key = subjectId ?? getMasterPatientProfile()?.profileUuid.value ?? 'SELF';
    final existing = _checkInDrafts[key];
    if (existing == null) return null;
    return Map<String, dynamic>.from(existing);
  }

  void saveCheckInDraft({required Map<String, dynamic> draft, String? subjectId}) {
    final key = subjectId ?? getMasterPatientProfile()?.profileUuid.value ?? 'SELF';
    _checkInDrafts[key] = Map<String, dynamic>.from(draft);
  }

  void clearCheckInDraft({String? subjectId}) {
    final key = subjectId ?? getMasterPatientProfile()?.profileUuid.value ?? 'SELF';
    _checkInDrafts.remove(key);
  }

  // --- Resource & Cost Ledger (Doc 05) ---
  final List<ResourceExpense> _resourceExpenses = [];

  List<ResourceExpense> getResourceExpenses({String? subjectId}) {
    final sid = subjectId ?? getMasterPatientProfile()?.profileUuid.value ?? 'SELF';
    return _resourceExpenses.where((e) => e.subjectId == sid || e.subjectId == 'SELF').toList();
  }

  void addResourceExpense(ResourceExpense expense) {
    _resourceExpenses.removeWhere((e) => e.id == expense.id);
    _resourceExpenses.insert(0, expense);
  }

  // --- Consent & Sharing Ledger (Doc 06) ---
  final List<ConsentGrant> _consentGrants = [];

  List<ConsentGrant> getConsentGrants({String? subjectId}) {
    final sid = subjectId ?? getMasterPatientProfile()?.profileUuid.value ?? 'SELF';
    return _consentGrants.where((g) => g.subjectId == sid || g.subjectId == 'SELF').toList();
  }

  void addConsentGrant(ConsentGrant grant) {
    _consentGrants.removeWhere((g) => g.id == grant.id);
    _consentGrants.insert(0, grant);
  }

  void revokeConsentGrant(String grantId) {
    final idx = _consentGrants.indexWhere((g) => g.id.value == grantId);
    if (idx >= 0) {
      final old = _consentGrants[idx];
      _consentGrants[idx] = ConsentGrant(
        id: old.id,
        subjectId: old.subjectId,
        principalId: old.principalId,
        recipientType: old.recipientType,
        recipientId: old.recipientId,
        recipientName: old.recipientName,
        purpose: old.purpose,
        dataCategories: old.dataCategories,
        startDate: old.startDate,
        endDate: old.endDate,
        expiresAt: old.expiresAt,
        status: 'revoked',
        legalBasis: old.legalBasis,
        affirmativeConsentRecorded: old.affirmativeConsentRecorded,
        consentTextVersion: old.consentTextVersion,
        newModulesIncludedAutomatically: old.newModulesIncludedAutomatically,
        createdAt: old.createdAt,
        revokedAt: DateTime.now().toUtc(),
      );
    }
  }

  // --- Discovery N-of-1 Protocols (Doc 07) ---
  final List<TrialProtocol> _trialProtocols = [];

  List<TrialProtocol> getTrialProtocols({String? subjectId}) {
    final sid = subjectId ?? getMasterPatientProfile()?.profileUuid.value ?? 'SELF';
    return _trialProtocols.where((p) => p.subjectId == sid || p.subjectId == 'SELF').toList();
  }

  void addTrialProtocol(TrialProtocol protocol) {
    _trialProtocols.removeWhere((p) => p.id == protocol.id);
    _trialProtocols.insert(0, protocol);
  }
}
