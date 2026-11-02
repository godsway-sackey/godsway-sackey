class EnrolledDevice {
  final String id;
  final String facilityId;
  final String principalId;
  final String deviceFingerprint;
  final String displayName;
  final String roleName;
  final String platform;
  final DateTime enrolledAt;
  final DateTime? lastSeenAt;
  final bool isRevoked;

  const EnrolledDevice({
    required this.id,
    required this.facilityId,
    required this.principalId,
    required this.deviceFingerprint,
    required this.displayName,
    this.roleName = 'Clinical Worker',
    this.platform = 'android',
    required this.enrolledAt,
    this.lastSeenAt,
    this.isRevoked = false,
  });

  EnrolledDevice copyWith({
    String? id,
    String? facilityId,
    String? principalId,
    String? deviceFingerprint,
    String? displayName,
    String? roleName,
    String? platform,
    DateTime? enrolledAt,
    DateTime? lastSeenAt,
    bool? isRevoked,
  }) {
    return EnrolledDevice(
      id: id ?? this.id,
      facilityId: facilityId ?? this.facilityId,
      principalId: principalId ?? this.principalId,
      deviceFingerprint: deviceFingerprint ?? this.deviceFingerprint,
      displayName: displayName ?? this.displayName,
      roleName: roleName ?? this.roleName,
      platform: platform ?? this.platform,
      enrolledAt: enrolledAt ?? this.enrolledAt,
      lastSeenAt: lastSeenAt ?? this.lastSeenAt,
      isRevoked: isRevoked ?? this.isRevoked,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'facilityId': facilityId,
        'principalId': principalId,
        'deviceFingerprint': deviceFingerprint,
        'displayName': displayName,
        'roleName': roleName,
        'platform': platform,
        'enrolledAt': enrolledAt.toIso8601String(),
        'lastSeenAt': lastSeenAt?.toIso8601String(),
        'isRevoked': isRevoked,
      };

  factory EnrolledDevice.fromJson(Map<String, dynamic> json) => EnrolledDevice(
        id: json['id'] as String? ?? '',
        facilityId: json['facilityId'] as String? ?? '',
        principalId: json['principalId'] as String? ?? '',
        deviceFingerprint: json['deviceFingerprint'] as String? ?? '',
        displayName: json['displayName'] as String? ?? 'Frontline Device',
        roleName: json['roleName'] as String? ?? 'Clinical Worker',
        platform: json['platform'] as String? ?? 'android',
        enrolledAt: json['enrolledAt'] != null
            ? DateTime.tryParse(json['enrolledAt'] as String) ?? DateTime.now()
            : DateTime.now(),
        lastSeenAt: json['lastSeenAt'] != null
            ? DateTime.tryParse(json['lastSeenAt'] as String)
            : null,
        isRevoked: json['isRevoked'] as bool? ?? false,
      );
}

