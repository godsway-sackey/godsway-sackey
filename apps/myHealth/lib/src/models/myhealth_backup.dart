import 'dart:convert';

/// Outcome of importing a vault backup.
class VaultRestoreReport {
  final int records;
  final int diaryEntries;
  final int shareConsents;
  final int pairedDestinations;
  final int dependants;
  final int emergencyContacts;
  final int mpiIdentities;
  final bool profileRestored;
  final bool preferencesRestored;

  const VaultRestoreReport({
    this.records = 0,
    this.diaryEntries = 0,
    this.shareConsents = 0,
    this.pairedDestinations = 0,
    this.dependants = 0,
    this.emergencyContacts = 0,
    this.mpiIdentities = 0,
    this.profileRestored = false,
    this.preferencesRestored = false,
  });

  int get totalItems =>
      records +
      diaryEntries +
      shareConsents +
      pairedDestinations +
      dependants +
      emergencyContacts +
      mpiIdentities +
      (profileRestored ? 1 : 0) +
      (preferencesRestored ? 1 : 0);

  /// Patient-facing summary of what the restore changed.
  String get summary {
    final parts = <String>[
      if (profileRestored) 'master profile',
      if (records > 0) '$records records',
      if (diaryEntries > 0) '$diaryEntries diary entries',
      if (shareConsents > 0) '$shareConsents consent entries',
      if (pairedDestinations > 0) '$pairedDestinations paired destinations',
      if (dependants > 0) '$dependants dependants',
      if (emergencyContacts > 0) '$emergencyContacts emergency contacts',
      if (mpiIdentities > 0) '$mpiIdentities MPI identities',
      if (preferencesRestored) 'preferences',
    ];
    return parts.isEmpty ? 'Nothing to restore' : parts.join(', ');
  }
}

/// A portable, versioned export of this device's myHealth vault.
///
/// The export contains only patient-owned local state: the master profile,
/// received records, patient diary entries, local consent audit, paired
/// destinations, dependants, emergency contacts and preferences. It never
/// contains institutional database content and is intended for device
/// migration and offline rescue, not for clinical exchange (use the
/// `myhealth-share/v1` bundle for that).
class MyHealthVaultBackup {
  static const String formatName = 'myhealth-vault-backup';
  static const int currentVersion = 1;

  final DateTime exportedAt;
  final String appVersion;
  final Map<String, dynamic>? profile;
  final List<Map<String, dynamic>> records;
  final List<Map<String, dynamic>> diaryEntries;
  final List<Map<String, dynamic>> shareConsents;
  final List<Map<String, dynamic>> pairedDestinations;
  final List<Map<String, dynamic>> dependants;
  final List<Map<String, dynamic>> emergencyContacts;
  final List<Map<String, dynamic>> mpiIdentities;
  final Map<String, dynamic> preferences;

  const MyHealthVaultBackup({
    required this.exportedAt,
    required this.appVersion,
    this.profile,
    this.records = const [],
    this.diaryEntries = const [],
    this.shareConsents = const [],
    this.pairedDestinations = const [],
    this.dependants = const [],
    this.emergencyContacts = const [],
    this.mpiIdentities = const [],
    this.preferences = const {},
  });

  int get totalItems =>
      (profile == null ? 0 : 1) +
      records.length +
      diaryEntries.length +
      shareConsents.length +
      pairedDestinations.length +
      dependants.length +
      emergencyContacts.length +
      mpiIdentities.length;

  Map<String, dynamic> toJson() => {
        'format': formatName,
        'version': currentVersion,
        'exportedAt': exportedAt.toUtc().toIso8601String(),
        'appVersion': appVersion,
        'summary': {
          'records': records.length,
          'diaryEntries': diaryEntries.length,
          'shareConsents': shareConsents.length,
          'pairedDestinations': pairedDestinations.length,
          'dependants': dependants.length,
          'emergencyContacts': emergencyContacts.length,
        },
        'vault': {
          if (profile != null) 'profile': profile,
          'records': records,
          'diaryEntries': diaryEntries,
          'shareConsents': shareConsents,
          'pairedDestinations': pairedDestinations,
          'dependants': dependants,
          'emergencyContacts': emergencyContacts,
          'mpiIdentities': mpiIdentities,
          'preferences': preferences,
        },
      };

  /// Readable encoding used for the exported file.
  String encode() => const JsonEncoder.withIndent('  ').convert(toJson());

  /// Whether [raw] looks like a myHealth vault backup document.
  static bool looksLike(String raw) {
    final trimmed = raw.trim();
    return trimmed.contains('"format"') && trimmed.contains(formatName);
  }

  /// Decodes a backup document, returning null when it is not a myHealth
  /// backup or is malformed.
  static MyHealthVaultBackup? tryDecode(String raw) {
    if (!looksLike(raw)) return null;
    try {
      final json = jsonDecode(raw.trim());
      if (json is! Map) return null;
      return MyHealthVaultBackup.fromJson(Map<String, dynamic>.from(json));
    } catch (_) {
      return null;
    }
  }

  factory MyHealthVaultBackup.fromJson(Map<String, dynamic> json) {
    final vault = Map<String, dynamic>.from(json['vault'] as Map? ?? const {});
    List<Map<String, dynamic>> listOf(String key) =>
        (vault[key] as List<dynamic>? ?? const [])
            .whereType<Map>()
            .map((item) => Map<String, dynamic>.from(item))
            .toList();

    return MyHealthVaultBackup(
      exportedAt:
          DateTime.tryParse(json['exportedAt'] as String? ?? '')?.toUtc() ??
              DateTime.now().toUtc(),
      appVersion: json['appVersion'] as String? ?? 'unknown',
      profile: vault['profile'] is Map
          ? Map<String, dynamic>.from(vault['profile'] as Map)
          : null,
      records: listOf('records'),
      diaryEntries: listOf('diaryEntries'),
      shareConsents: listOf('shareConsents'),
      pairedDestinations: listOf('pairedDestinations'),
      dependants: listOf('dependants'),
      emergencyContacts: listOf('emergencyContacts'),
      mpiIdentities: listOf('mpiIdentities'),
      preferences: Map<String, dynamic>.from(
        vault['preferences'] as Map? ?? const {},
      ),
    );
  }
}
