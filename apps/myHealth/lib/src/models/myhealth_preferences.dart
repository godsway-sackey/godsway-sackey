/// Patient-controlled preferences that are stored locally on this device.
///
/// Every opt-in here defaults to **off**: research matching, anonymised data
/// leasing and public-health sharing only ever happen when the patient turns
/// them on, and turning one on records the change time for the local consent
/// audit trail.
class MyHealthPreferences {
  final Set<String> trackedMeasurementIds;

  /// HealthPath is an optional personal tracking workspace. It is never
  /// required to create, pair, or share a myHealth profile.
  final bool healthPathEnabled;

  /// Consent for the separately governed HealthPath research workflow. This is
  /// never implied by enabling personal tracking or any other optional use.
  final String? healthPathResearchConsentVersion;
  final DateTime? healthPathResearchConsentedAt;
  final DateTime? healthPathResearchWithdrawnAt;

  /// Opt in to anonymous matching against approved clinical studies.
  final bool researchMatching;

  /// Opt in to licensing strictly anonymised health trends.
  final bool anonymisedDataLeasing;

  /// Opt in to AI model training on anonymized data (strictly OFF by default).
  final bool aiModelTraining;

  /// Opt in to automatic routine facility PGHD upload (strictly OFF by default).
  final bool routineFacilityUpload;

  /// Opt in to contributing anonymised symptom trends to public-health maps.
  final bool publicHealthHeatmaps;

  /// Opt in to cross-product medication/lab safety checks where the ecosystem
  /// supports them.
  final bool guardianCrossChecks;

  /// Include the emergency subset (blood group, allergies, emergency contact)
  /// in the standard patient ID QR code.
  final bool emergencyDetailsInIdQr;

  /// Retention window applied to new offline share tokens.
  final int shareTtlHours;

  /// Active brand theme palette ('godsway' or 'sackey').
  final String themeMode;

  /// Whether encrypted cloud/KV account & vault backup is enabled for multi-device use.
  final bool cloudBackupEnabled;

  /// Timestamp of the last successful encrypted KV backup sync.
  final DateTime? lastCloudBackupAt;

  final DateTime updatedAt;

  const MyHealthPreferences({
    this.trackedMeasurementIds = const {},
    this.healthPathEnabled = false,
    this.healthPathResearchConsentVersion,
    this.healthPathResearchConsentedAt,
    this.healthPathResearchWithdrawnAt,
    this.researchMatching = false,
    this.anonymisedDataLeasing = false,
    this.aiModelTraining = false,
    this.routineFacilityUpload = false,
    this.publicHealthHeatmaps = false,
    this.guardianCrossChecks = false,
    this.emergencyDetailsInIdQr = false,
    this.shareTtlHours = 24,
    this.themeMode = 'godsway',
    this.cloudBackupEnabled = true,
    this.lastCloudBackupAt,
    required this.updatedAt,
  });

  /// Least-data defaults for a fresh install.
  factory MyHealthPreferences.defaults({DateTime? now}) =>
      MyHealthPreferences(updatedAt: (now ?? DateTime.now().toUtc()).toUtc());

  /// Any opt-in that transmits data beyond this device is enabled.
  bool get hasAnySharingOptIn =>
      researchMatching || anonymisedDataLeasing || publicHealthHeatmaps;

  MyHealthPreferences copyWith({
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
    DateTime? updatedAt,
  }) {
    return MyHealthPreferences(
      trackedMeasurementIds:
          trackedMeasurementIds ?? this.trackedMeasurementIds,
      healthPathEnabled: healthPathEnabled ?? this.healthPathEnabled,
      healthPathResearchConsentVersion:
          healthPathResearchConsentVersion ??
          this.healthPathResearchConsentVersion,
      healthPathResearchConsentedAt:
          healthPathResearchConsentedAt ?? this.healthPathResearchConsentedAt,
      healthPathResearchWithdrawnAt:
          healthPathResearchWithdrawnAt ?? this.healthPathResearchWithdrawnAt,
      researchMatching: researchMatching ?? this.researchMatching,
      anonymisedDataLeasing:
          anonymisedDataLeasing ?? this.anonymisedDataLeasing,
      aiModelTraining: aiModelTraining ?? this.aiModelTraining,
      routineFacilityUpload:
          routineFacilityUpload ?? this.routineFacilityUpload,
      publicHealthHeatmaps: publicHealthHeatmaps ?? this.publicHealthHeatmaps,
      guardianCrossChecks: guardianCrossChecks ?? this.guardianCrossChecks,
      emergencyDetailsInIdQr:
          emergencyDetailsInIdQr ?? this.emergencyDetailsInIdQr,
      shareTtlHours: shareTtlHours ?? this.shareTtlHours,
      themeMode: themeMode ?? this.themeMode,
      cloudBackupEnabled: cloudBackupEnabled ?? this.cloudBackupEnabled,
      lastCloudBackupAt: lastCloudBackupAt ?? this.lastCloudBackupAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'healthPathEnabled': healthPathEnabled,
    'trackedMeasurementIds': trackedMeasurementIds.toList(),
    if (healthPathResearchConsentVersion != null)
      'healthPathResearchConsentVersion': healthPathResearchConsentVersion,
    if (healthPathResearchConsentedAt != null)
      'healthPathResearchConsentedAt': healthPathResearchConsentedAt!
          .toUtc()
          .toIso8601String(),
    if (healthPathResearchWithdrawnAt != null)
      'healthPathResearchWithdrawnAt': healthPathResearchWithdrawnAt!
          .toUtc()
          .toIso8601String(),
    'researchMatching': researchMatching,
    'anonymisedDataLeasing': anonymisedDataLeasing,
    'aiModelTraining': aiModelTraining,
    'routineFacilityUpload': routineFacilityUpload,
    'publicHealthHeatmaps': publicHealthHeatmaps,
    'guardianCrossChecks': guardianCrossChecks,
    'emergencyDetailsInIdQr': emergencyDetailsInIdQr,
    'shareTtlHours': shareTtlHours,
    'themeMode': themeMode,
    'cloudBackupEnabled': cloudBackupEnabled,
    if (lastCloudBackupAt != null)
      'lastCloudBackupAt': lastCloudBackupAt!.toUtc().toIso8601String(),
    'updatedAt': updatedAt.toUtc().toIso8601String(),
  };

  factory MyHealthPreferences.fromJson(Map<String, dynamic> json) {
    return MyHealthPreferences(
      trackedMeasurementIds:
          (json['trackedMeasurementIds'] as List<dynamic>? ?? const [])
              .cast<String>()
              .toSet(),
      healthPathEnabled: json['healthPathEnabled'] as bool? ?? false,
      healthPathResearchConsentVersion:
          json['healthPathResearchConsentVersion'] as String?,
      healthPathResearchConsentedAt:
          json['healthPathResearchConsentedAt'] != null
          ? DateTime.tryParse(
              json['healthPathResearchConsentedAt'] as String,
            )?.toUtc()
          : null,
      healthPathResearchWithdrawnAt:
          json['healthPathResearchWithdrawnAt'] != null
          ? DateTime.tryParse(
              json['healthPathResearchWithdrawnAt'] as String,
            )?.toUtc()
          : null,
      researchMatching: json['researchMatching'] as bool? ?? false,
      anonymisedDataLeasing: json['anonymisedDataLeasing'] as bool? ?? false,
      aiModelTraining: json['aiModelTraining'] as bool? ?? false,
      routineFacilityUpload: json['routineFacilityUpload'] as bool? ?? false,
      publicHealthHeatmaps: json['publicHealthHeatmaps'] as bool? ?? false,
      guardianCrossChecks: json['guardianCrossChecks'] as bool? ?? false,
      emergencyDetailsInIdQr: json['emergencyDetailsInIdQr'] as bool? ?? false,
      shareTtlHours: json['shareTtlHours'] as int? ?? 24,
      themeMode: json['themeMode'] as String? ?? 'godsway',
      cloudBackupEnabled: json['cloudBackupEnabled'] as bool? ?? true,
      lastCloudBackupAt: json['lastCloudBackupAt'] != null
          ? DateTime.tryParse(json['lastCloudBackupAt'] as String)?.toUtc()
          : null,
      updatedAt: json['updatedAt'] != null
          ? DateTime.parse(json['updatedAt'] as String).toUtc()
          : DateTime.now().toUtc(),
    );
  }
}
