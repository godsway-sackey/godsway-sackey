class StaffInvitation {
  final String id;
  final String facilityId;
  final String invitationToken;
  final String invitationUrl;
  final String targetRole;
  final Set<String> permissions;
  final DateTime expiresAt;
  final bool isUsed;

  const StaffInvitation({
    required this.id,
    required this.facilityId,
    required this.invitationToken,
    required this.invitationUrl,
    required this.targetRole,
    required this.permissions,
    required this.expiresAt,
    this.isUsed = false,
  });

  bool get isExpired => DateTime.now().isAfter(expiresAt);
  bool get isValid => !isUsed && !isExpired;

  StaffInvitation copyWith({
    String? id,
    String? facilityId,
    String? invitationToken,
    String? invitationUrl,
    String? targetRole,
    Set<String>? permissions,
    DateTime? expiresAt,
    bool? isUsed,
  }) {
    return StaffInvitation(
      id: id ?? this.id,
      facilityId: facilityId ?? this.facilityId,
      invitationToken: invitationToken ?? this.invitationToken,
      invitationUrl: invitationUrl ?? this.invitationUrl,
      targetRole: targetRole ?? this.targetRole,
      permissions: permissions ?? this.permissions,
      expiresAt: expiresAt ?? this.expiresAt,
      isUsed: isUsed ?? this.isUsed,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'facilityId': facilityId,
        'invitationToken': invitationToken,
        'invitationUrl': invitationUrl,
        'targetRole': targetRole,
        'permissions': permissions.toList(),
        'expiresAt': expiresAt.toIso8601String(),
        'isUsed': isUsed,
      };

  factory StaffInvitation.fromJson(Map<String, dynamic> json) =>
      StaffInvitation(
        id: json['id'] as String? ?? '',
        facilityId: json['facilityId'] as String? ?? '',
        invitationToken: json['invitationToken'] as String? ?? '',
        invitationUrl: json['invitationUrl'] as String? ?? '',
        targetRole: json['targetRole'] as String? ?? 'Clinical Worker',
        permissions: (json['permissions'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toSet() ??
            const {},
        expiresAt: json['expiresAt'] != null
            ? DateTime.tryParse(json['expiresAt'] as String) ??
                DateTime.now().add(const Duration(days: 7))
            : DateTime.now().add(const Duration(days: 7)),
        isUsed: json['isUsed'] as bool? ?? false,
      );
}

