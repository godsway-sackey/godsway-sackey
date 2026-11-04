import 'package:meta/meta.dart';
import 'package:gs_storage/gs_storage.dart' show GsPinHasher;
import 'package:health_centre_app/gs_healthos_onboarding.dart';

enum WorkerPermission {
  facilityManage('facility.manage'),
  patientRead('patient.read'),
  patientWrite('patient.write'),
  encounterWrite('encounter.write'),
  diagnosticsOrder('diagnostics.order'),
  diagnosticsProcess('diagnostics.process'),
  diagnosticsVerify('diagnostics.verify'),
  maternalWrite('maternal.write'),
  deliveryWrite('delivery.write'),
  childHealthWrite('child_health.write'),
  screeningWrite('screening.write'),
  stockManage('stock.manage'),
  stockDispense('stock.dispense'),
  nhisPrepare('nhis.prepare'),
  reportsRead('reports.read');

  final String value;
  const WorkerPermission(this.value);

  /// Unknown future/legacy values are not permissions. Never silently
  /// convert an unrecognised entitlement into patient-read access.
  static WorkerPermission? tryFromValue(String value) {
    for (final permission in WorkerPermission.values) {
      if (permission.value == value) return permission;
    }
    return null;
  }

  static WorkerPermission fromValue(String value) =>
      tryFromValue(value) ??
      (throw FormatException('Unknown worker permission: $value'));
}

@immutable
class Worker {
  final String id;
  final String displayName;
  final String username;
  final String pinHash;
  final List<WorkerPermission> permissions;
  final bool active;
  final String role;
  final String accessScope;

  const Worker({
    required this.id,
    required this.displayName,
    required this.username,
    required this.pinHash,
    required this.permissions,
    this.active = true,
    this.role = 'Physician Assistant (In-Charge)',
    this.accessScope = 'both',
  });

  /// All newly provisioned HealthOS accounts use the same salted PBKDF2
  /// algorithm as GS Admin. No old real HealthOS accounts need migration.
  static String hashPin(String pin) {
    final salt = GsPinHasher.generateSalt();
    final digest = GsPinHasher.hashPin(pin, salt);
    return 'pbkdf2-sha256:${GsPinHasher.defaultIterations}:$salt:$digest';
  }

  static String hashNewPin(String pin) => hashPin(pin);

  bool verifyPin(String pin) {
    if (!pinHash.startsWith('pbkdf2-sha256:')) return false;
    final parts = pinHash.split(':');
    if (parts.length != 4) return false;
    final iterations = int.tryParse(parts[1]);
    if (iterations == null || iterations < 25000 || iterations > 100000) {
      return false;
    }
    return GsPinHasher.verifyPin(
      pin,
      saltBase64: parts[2],
      expectedHashBase64: parts[3],
      iterations: iterations,
    );
  }

  bool get isAdmin {
    final lowerRole = role.toLowerCase();
    final lowerUser = username.toLowerCase();
    return lowerUser == 'admin' ||
        lowerRole.contains('admin') ||
        lowerRole.contains('in-charge') ||
        permissions.contains(WorkerPermission.facilityManage);
  }

  /// Role permissions determine whether a user can open Administration;
  /// a scope label alone must never grant administrator privileges.
  bool get canAccessAdministration =>
      active && isAdmin && accessScope != 'clinical_only';

  bool get canAccessClinical =>
      active && accessScope != 'admin_only' &&
      hasPermission(WorkerPermission.patientRead);

  bool get hasBothAccess =>
      canAccessAdministration && canAccessClinical;

  bool hasPermission(WorkerPermission permission) {
    if (permission == WorkerPermission.facilityManage && isAdmin) return true;
    return permissions.contains(permission);
  }

  /// Delivery capture is open to every active clinical workstation during the
  /// current rollout. Role, delegation and qualification remain audit data.
  bool get canRecordDelivery => active;

  StaffMember toStaffMember() => StaffMember(
        id: id,
        name: displayName,
        username: username,
        pin: '',
        professionalRole: role,
        permissions: {
          ...permissions.map((p) => p.value),
          if (isAdmin) ...{
            'facility.manage',
            'facility.write',
            'facility.admin',
            'staff.manage',
          },
        },
        isInitialAdmin: isAdmin,
        isActive: active,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'displayName': displayName,
        'username': username,
        'pinHash': pinHash,
        'permissions': permissions.map((p) => p.value).toList(),
        'active': active,
        'role': role,
        'accessScope': accessScope,
      };

  factory Worker.fromJson(Map<String, dynamic> json) => Worker(
        id: json['id'] as String,
        displayName: json['displayName'] as String,
        username: json['username'] as String,
        pinHash: json['pinHash'] as String,
        permissions: (json['permissions'] as List<dynamic>? ?? [])
            .map((p) => WorkerPermission.tryFromValue(p.toString()))
            .whereType<WorkerPermission>()
            .toList(),
        active: json['active'] as bool? ?? true,
        role: json['role'] as String? ?? 'Physician Assistant (In-Charge)',
        accessScope: json['accessScope'] as String? ??
            json['access_scope'] as String? ??
            'both',
      );
}
