import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:meta/meta.dart';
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

  bool verifyPin(String pin) => pinHash == hashPin(pin);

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
