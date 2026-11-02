abstract final class NhisClassification {
  static const String chps = 'CHPS';
  static const String healthCentre = 'Health Centre';
  static const String clinic = 'Clinic';
  static const String maternityHome = 'Maternity Home';

  static const List<String> all = [
    chps,
    healthCentre,
    clinic,
    maternityHome,
  ];
}

abstract final class FacilityOwnership {
  static const String government = 'Government';
  static const String chag = 'CHAG';
  static const String private = 'Private';

  static const List<String> all = [
    government,
    chag,
    private,
  ];
}

class FacilityNhisConfig {
  final String hiCode;
  final String accreditationStatus;
  final String claimsClassification;
  final String ownership;
  final String verificationMode;
  final String evidenceReference;

  const FacilityNhisConfig({
    this.hiCode = '',
    this.accreditationStatus = 'unverified',
    this.claimsClassification = NhisClassification.chps,
    this.ownership = FacilityOwnership.government,
    this.verificationMode = 'Manual Provider Verification',
    this.evidenceReference = '',
  });

  bool get isAccredited => accreditationStatus == 'verified';

  FacilityNhisConfig copyWith({
    String? hiCode,
    String? accreditationStatus,
    String? claimsClassification,
    String? ownership,
    String? verificationMode,
    String? evidenceReference,
  }) {
    return FacilityNhisConfig(
      hiCode: hiCode ?? this.hiCode,
      accreditationStatus: accreditationStatus ?? this.accreditationStatus,
      claimsClassification:
          claimsClassification ?? this.claimsClassification,
      ownership: ownership ?? this.ownership,
      verificationMode: verificationMode ?? this.verificationMode,
      evidenceReference: evidenceReference ?? this.evidenceReference,
    );
  }

  Map<String, dynamic> toJson() => {
        'hiCode': hiCode,
        'accreditationStatus': accreditationStatus,
        'claimsClassification': claimsClassification,
        'ownership': ownership,
        'verificationMode': verificationMode,
        'evidenceReference': evidenceReference,
      };

  factory FacilityNhisConfig.fromJson(Map<String, dynamic> json) {
    String classification =
        json['claimsClassification'] as String? ?? NhisClassification.chps;
    // Backwards compatibility migration for legacy combined values
    if (classification == 'Level A (CHPS)') {
      classification = NhisClassification.chps;
    } else if (classification == 'Level B1 (Health Centre)') {
      classification = NhisClassification.healthCentre;
    } else if (classification == 'CHAG Health Centre / Clinic') {
      classification = NhisClassification.healthCentre;
    }

    String ownership =
        json['ownership'] as String? ?? FacilityOwnership.government;
    if (json['ownership'] == null &&
        (json['claimsClassification'] as String? ?? '').contains('CHAG')) {
      ownership = FacilityOwnership.chag;
    }

    return FacilityNhisConfig(
      hiCode: json['hiCode'] as String? ?? '',
      accreditationStatus:
          json['accreditationStatus'] as String? ?? 'unverified',
      claimsClassification: classification,
      ownership: ownership,
      verificationMode:
          json['verificationMode'] as String? ?? 'Manual Provider Verification',
      evidenceReference: json['evidenceReference'] as String? ?? '',
    );
  }
}

class FacilityHefraConfig {
  final String licenceNumber;
  final bool isVerified;
  final bool deliveryAuthorised;

  const FacilityHefraConfig({
    this.licenceNumber = '',
    this.isVerified = false,
    this.deliveryAuthorised = false,
  });

  FacilityHefraConfig copyWith({
    String? licenceNumber,
    bool? isVerified,
    bool? deliveryAuthorised,
  }) {
    return FacilityHefraConfig(
      licenceNumber: licenceNumber ?? this.licenceNumber,
      isVerified: isVerified ?? this.isVerified,
      deliveryAuthorised: deliveryAuthorised ?? this.deliveryAuthorised,
    );
  }

  Map<String, dynamic> toJson() => {
        'licenceNumber': licenceNumber,
        'isVerified': isVerified,
        'deliveryAuthorised': deliveryAuthorised,
      };

  factory FacilityHefraConfig.fromJson(Map<String, dynamic> json) =>
      FacilityHefraConfig(
        licenceNumber: json['licenceNumber'] as String? ?? '',
        isVerified: json['isVerified'] as bool? ?? false,
        deliveryAuthorised: json['deliveryAuthorised'] as bool? ?? false,
      );
}

class SoftwareLicenceConfig {
  /// Short, deliberately time-boxed window used by evaluation builds.
  static const int defaultTestingDays = 7;

  final String status;
  final String edition;
  final String expiresAt;
  final int allowedDevices;
  final String disclaimer;
  final String? lastCloudBackupAt;
  final String? lastCloudSyncAt;
  final String? activeRenewalKey;

  const SoftwareLicenceConfig({
    this.status = 'active',
    this.edition = 'HealthOS Field Testing Edition (7-Day Operational Window)',
    this.expiresAt = '',
    this.allowedDevices = 5,
    this.disclaimer =
        'HealthOS software entitlement governs application operation only; independent of HeFRA statutory licensing and NHIA provider accreditation.',
    this.lastCloudBackupAt,
    this.lastCloudSyncAt,
    this.activeRenewalKey,
  });

  /// Calculates a standard YYYY-MM-DD date string [days] into the future.
  static String calculateDefaultTestingExpiry(
      [int days = defaultTestingDays, DateTime? fromDate]) {
    final start = fromDate ?? DateTime.now();
    // The start date counts as day one and the entitlement remains valid
    // through the expiry date. The stored date is date-only, so this keeps
    // the seven-day evaluation window stable across restarts and time zones.
    final startOfDay = DateTime(start.year, start.month, start.day);
    // The start date is day one. Because the stored value is an inclusive
    // date-only expiry, a seven-day window ends six calendar days later.
    final exp = startOfDay.add(Duration(days: days - 1));
    return '${exp.year.toString().padLeft(4, '0')}-${exp.month.toString().padLeft(2, '0')}-${exp.day.toString().padLeft(2, '0')}';
  }

  /// Factory creating an initial seven-day field testing licence.
  static SoftwareLicenceConfig defaultTestingLicence(
      [int days = defaultTestingDays, DateTime? fromDate]) {
    return SoftwareLicenceConfig(
      status: 'active',
      edition: 'HealthOS Field Testing Edition (7-Day Operational Window)',
      expiresAt: calculateDefaultTestingExpiry(days, fromDate),
      allowedDevices: 5,
      disclaimer:
          'HealthOS software entitlement governs application operation only; independent of HeFRA statutory licensing and NHIA provider accreditation.',
    );
  }

  String get effectiveExpiresAt {
    if (expiresAt.isNotEmpty) return expiresAt;
    return calculateDefaultTestingExpiry();
  }

  DateTime? get expirationDate {
    if (expiresAt.isNotEmpty) {
      return DateTime.tryParse(expiresAt);
    }
    return DateTime.parse(calculateDefaultTestingExpiry());
  }

  bool get isExpired {
    if (status == 'unlimited' || status == 'perpetual') return false;
    final exp = expirationDate;
    if (exp == null) return false;
    final endOfDay = DateTime(exp.year, exp.month, exp.day, 23, 59, 59);
    return DateTime.now().isAfter(endOfDay);
  }

  int get daysRemaining {
    final exp = expirationDate;
    if (exp == null) return defaultTestingDays;
    final now = DateTime.now();
    final expiryDay = DateTime(exp.year, exp.month, exp.day);
    final today = DateTime(now.year, now.month, now.day);
    final diff = expiryDay.difference(today).inDays + 1;
    return diff < 0 ? 0 : diff;
  }

  bool get isActive => !isExpired && (status == 'active' || status == 'trial');

  SoftwareLicenceConfig copyWith({
    String? status,
    String? edition,
    String? expiresAt,
    int? allowedDevices,
    String? disclaimer,
    String? lastCloudBackupAt,
    String? lastCloudSyncAt,
    String? activeRenewalKey,
  }) {
    return SoftwareLicenceConfig(
      status: status ?? this.status,
      edition: edition ?? this.edition,
      expiresAt: expiresAt ?? this.expiresAt,
      allowedDevices: allowedDevices ?? this.allowedDevices,
      disclaimer: disclaimer ?? this.disclaimer,
      lastCloudBackupAt: lastCloudBackupAt ?? this.lastCloudBackupAt,
      lastCloudSyncAt: lastCloudSyncAt ?? this.lastCloudSyncAt,
      activeRenewalKey: activeRenewalKey ?? this.activeRenewalKey,
    );
  }

  Map<String, dynamic> toJson() => {
        'status': status,
        'edition': edition,
        'expiresAt': effectiveExpiresAt,
        'allowedDevices': allowedDevices,
        'disclaimer': disclaimer,
        if (lastCloudBackupAt != null) 'lastCloudBackupAt': lastCloudBackupAt,
        if (lastCloudSyncAt != null) 'lastCloudSyncAt': lastCloudSyncAt,
        if (activeRenewalKey != null) 'activeRenewalKey': activeRenewalKey,
      };

  factory SoftwareLicenceConfig.fromJson(Map<String, dynamic> json) {
    var exp = json['expiresAt'] as String?;
    if (exp == '2027-12-31' || exp == null || exp.isEmpty) {
      exp = SoftwareLicenceConfig.calculateDefaultTestingExpiry();
    }
    return SoftwareLicenceConfig(
      status: json['status'] as String? ?? 'active',
      edition: json['edition'] as String? ??
          'HealthOS Field Testing Edition (7-Day Operational Window)',
      expiresAt: exp,
      allowedDevices: json['allowedDevices'] as int? ?? 5,
      disclaimer: json['disclaimer'] as String? ??
          'HealthOS software entitlement governs application operation only; independent of HeFRA statutory licensing and NHIA provider accreditation.',
      lastCloudBackupAt: json['lastCloudBackupAt'] as String?,
      lastCloudSyncAt: json['lastCloudSyncAt'] as String?,
      activeRenewalKey: json['activeRenewalKey'] as String?,
    );
  }
}
