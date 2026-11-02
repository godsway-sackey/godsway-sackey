class StaffMembershipRequest {
  final String id;
  final String facilityId;
  final String applicantName;
  final String username;
  final String pin;
  final String requestedRole;
  final String deviceFingerprint;
  final String deviceDisplayName;
  final String status; // 'pending', 'approved', 'rejected'
  final DateTime requestedAt;
  final DateTime? reviewedAt;
  final String? reviewedBy;
  final String? assignedRole;

  const StaffMembershipRequest({
    required this.id,
    required this.facilityId,
    required this.applicantName,
    required this.username,
    required this.pin,
    required this.requestedRole,
    required this.deviceFingerprint,
    required this.deviceDisplayName,
    this.status = 'pending',
    required this.requestedAt,
    this.reviewedAt,
    this.reviewedBy,
    this.assignedRole,
  });

  bool get isPending => status == 'pending';
  bool get isApproved => status == 'approved';
  bool get isRejected => status == 'rejected';

  StaffMembershipRequest copyWith({
    String? id,
    String? facilityId,
    String? applicantName,
    String? username,
    String? pin,
    String? requestedRole,
    String? deviceFingerprint,
    String? deviceDisplayName,
    String? status,
    DateTime? requestedAt,
    DateTime? reviewedAt,
    String? reviewedBy,
    String? assignedRole,
  }) {
    return StaffMembershipRequest(
      id: id ?? this.id,
      facilityId: facilityId ?? this.facilityId,
      applicantName: applicantName ?? this.applicantName,
      username: username ?? this.username,
      pin: pin ?? this.pin,
      requestedRole: requestedRole ?? this.requestedRole,
      deviceFingerprint: deviceFingerprint ?? this.deviceFingerprint,
      deviceDisplayName: deviceDisplayName ?? this.deviceDisplayName,
      status: status ?? this.status,
      requestedAt: requestedAt ?? this.requestedAt,
      reviewedAt: reviewedAt ?? this.reviewedAt,
      reviewedBy: reviewedBy ?? this.reviewedBy,
      assignedRole: assignedRole ?? this.assignedRole,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'facilityId': facilityId,
        'applicantName': applicantName,
        'username': username,
        'pin': pin,
        'requestedRole': requestedRole,
        'deviceFingerprint': deviceFingerprint,
        'deviceDisplayName': deviceDisplayName,
        'status': status,
        'requestedAt': requestedAt.toIso8601String(),
        'reviewedAt': reviewedAt?.toIso8601String(),
        'reviewedBy': reviewedBy,
        'assignedRole': assignedRole,
      };

  factory StaffMembershipRequest.fromJson(Map<String, dynamic> json) =>
      StaffMembershipRequest(
        id: json['id'] as String? ?? '',
        facilityId: json['facilityId'] as String? ?? '',
        applicantName: json['applicantName'] as String? ?? '',
        username: json['username'] as String? ?? '',
        pin: json['pin'] as String? ?? '',
        requestedRole: json['requestedRole'] as String? ?? 'Clinical Worker',
        deviceFingerprint: json['deviceFingerprint'] as String? ?? '',
        deviceDisplayName:
            json['deviceDisplayName'] as String? ?? 'Mobile Device',
        status: json['status'] as String? ?? 'pending',
        requestedAt: json['requestedAt'] != null
            ? DateTime.tryParse(json['requestedAt'] as String) ?? DateTime.now()
            : DateTime.now(),
        reviewedAt: json['reviewedAt'] != null
            ? DateTime.tryParse(json['reviewedAt'] as String)
            : null,
        reviewedBy: json['reviewedBy'] as String?,
        assignedRole: json['assignedRole'] as String?,
      );
}

