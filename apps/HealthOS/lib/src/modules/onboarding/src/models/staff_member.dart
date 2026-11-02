class StaffMember {
  final String id;
  final String name;
  final String username;
  final String pin;
  final String professionalRole;
  final Set<String> permissions;
  final bool isActive;
  final bool isInitialAdmin;
  final String qualificationSummary;

  /// A work contact for care-team references, never a patient contact.
  final String? telephone;

  const StaffMember({
    required this.id,
    required this.name,
    required this.username,
    required this.pin,
    required this.professionalRole,
    required this.permissions,
    this.isActive = true,
    this.isInitialAdmin = false,
    this.qualificationSummary = '',
    this.telephone,
  });

  bool get isAdmin =>
      isInitialAdmin ||
      professionalRole == StandardRoles.facilityAdmin ||
      professionalRole.toLowerCase().contains('admin') ||
      professionalRole.toLowerCase().contains('in-charge') ||
      permissions.contains('facility.admin') ||
      permissions.contains('facility.write') ||
      permissions.contains('facility.manage') ||
      permissions.contains('staff.manage') ||
      permissions.contains('*');

  bool get canPerformDelivery =>
      professionalRole.toLowerCase() == 'midwife' &&
      permissions.contains('rch.delivery');

  bool hasPermission(String permission) =>
      isAdmin || permissions.contains(permission) || permissions.contains('*');

  StaffMember copyWith({
    String? id,
    String? name,
    String? username,
    String? pin,
    String? professionalRole,
    Set<String>? permissions,
    bool? isActive,
    bool? isInitialAdmin,
    String? qualificationSummary,
    String? telephone,
  }) {
    return StaffMember(
      id: id ?? this.id,
      name: name ?? this.name,
      username: username ?? this.username,
      pin: pin ?? this.pin,
      professionalRole: professionalRole ?? this.professionalRole,
      permissions: permissions ?? this.permissions,
      isActive: isActive ?? this.isActive,
      isInitialAdmin: isInitialAdmin ?? this.isInitialAdmin,
      qualificationSummary: qualificationSummary ?? this.qualificationSummary,
      telephone: telephone ?? this.telephone,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'username': username,
        'pin': pin,
        'professionalRole': professionalRole,
        'permissions': permissions.toList(),
        'isActive': isActive,
        'isInitialAdmin': isInitialAdmin,
        'qualificationSummary': qualificationSummary,
        if (telephone != null) 'telephone': telephone,
      };

  factory StaffMember.fromJson(Map<String, dynamic> json) => StaffMember(
        id: json['id'] as String? ?? '',
        name: json['name'] as String? ?? '',
        username: json['username'] as String? ?? '',
        pin: json['pin'] as String? ?? '',
        professionalRole: json['professionalRole'] as String? ?? 'nurse',
        permissions: (json['permissions'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toSet() ??
            {},
        isActive: json['isActive'] as bool? ?? true,
        isInitialAdmin: json['isInitialAdmin'] as bool? ?? false,
        qualificationSummary: json['qualificationSummary'] as String? ?? '',
        telephone: json['telephone'] as String?,
      );
}

class StandardRoles {
  static const String facilityAdmin = 'Facility Administrator';
  static const String communityHealthOfficer = 'Community Health Officer (CHO)';
  static const String communityHealthNurse = 'Community Health Nurse (CHN)';
  static const String staffNurse = 'Staff Nurse';
  static const String midwife = 'Midwife';
  static const String claimsOfficer = 'Claims / Records Officer';
  static const String physicianAssistant = 'Physician Assistant';

  static const List<String> allRoles = [
    facilityAdmin,
    communityHealthOfficer,
    communityHealthNurse,
    staffNurse,
    midwife,
    claimsOfficer,
    physicianAssistant,
  ];

  static Set<String> defaultPermissionsFor(String role) {
    switch (role) {
      case facilityAdmin:
        return {
          'facility.admin',
          'facility.manage',
          'facility.read',
          'facility.write',
          'staff.manage',
          'claims.review',
          'reports.generate',
          'patient.write',
        };
      case communityHealthOfficer:
      case communityHealthNurse:
        return {
          'facility.read',
          'patient.write',
          'opd.consult',
          'rch.anc',
          'rch.cwc',
          'rch.fp',
          'community.outreach',
          'stores.dispense',
          'reports.generate',
        };
      case staffNurse:
        return {
          'facility.read',
          'patient.write',
          'opd.consult',
          'rch.cwc',
          'stores.dispense',
        };
      case midwife:
        return {
          'facility.read',
          'patient.write',
          'opd.consult',
          'rch.anc',
          'rch.pnc',
          'rch.delivery',
          'rch.fp',
          'stores.dispense',
        };
      case claimsOfficer:
        return {
          'facility.read',
          'patient.write',
          'claims.prepare',
          'claims.review',
          'reports.generate',
        };
      case physicianAssistant:
        return {
          'facility.read',
          'patient.write',
          'opd.consult',
          'referral.send',
          'rch.anc',
          'stores.dispense',
          'reports.generate',
        };
      default:
        return {'facility.read', 'patient.write'};
    }
  }
}
