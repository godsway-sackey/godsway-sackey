import 'dart:convert';
import 'package:crypto/crypto.dart';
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

  static WorkerPermission fromValue(String value) {
    return WorkerPermission.values.firstWhere(
      (p) => p.value == value,
      orElse: () => WorkerPermission.patientRead,
    );
  }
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

  static String hashPin(String pin) {
    final bytes = utf8.encode(pin.trim());
    return sha256.convert(bytes).toString();
  }

  /// New HealthOS accounts use per-account random salt and PBKDF2.
  /// The old unsalted SHA-256 encoding remains read-only for legacy users
  /// until a separately tested rehash-on-unlock migration is implemented.
  static String hashNewPin(String pin) {
    final salt = GsPinHasher.generateSalt();
    final digest = GsPinHasher.hashPin(pin, salt);
    return 'pbkdf2-sha256:${GsPinHasher.defaultIterations}:$salt:$digest';
  }

  bool verifyPin(String pin) {
    if (pinHash.startsWith('pbkdf2-sha256:')) {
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
    return pinHash == hashPin(pin);
  }

  bool get isAdmin {
    final lowerRole = role.toLowerCase();
    final lowerUser = username.toLowerCase();
    return lowerUser == 'admin' ||
        lowerRole.contains('admin') ||
        lowerRole.contains('in-charge') ||
        permissions.contains(WorkerPermission.facilityManage);
  }

  bool get hasBothAccess => accessScope == 'both';
  bool get canAccessAdministration => accessScope == 'both' || accessScope == 'workstation_only';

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
            .map((p) => WorkerPermission.fromValue(p.toString()))
            .toList(),
        active: json['active'] as bool? ?? true,
        role: json['role'] as String? ?? 'Physician Assistant (In-Charge)',
        accessScope: json['accessScope'] as String? ??
            json['access_scope'] as String? ??
            'both',
      );
}
