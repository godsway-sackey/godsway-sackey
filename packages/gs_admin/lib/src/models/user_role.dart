import 'package:gs_storage/gs_storage.dart';

class GsRole {
  const GsRole({
    required this.id,
    required this.name,
    required this.description,
    required this.modules,
    this.isSystem = false,
  });

  final String id;
  final String name;
  final String description;
  final Set<String> modules;
  final bool isSystem;

  bool canAccess(String module) =>
      id == 'role-admin' ||
      modules.contains('*') ||
      modules.contains('all') ||
      modules.contains(module.toLowerCase());

  GsRole copyWith({
    String? name,
    String? description,
    Set<String>? modules,
    bool? isSystem,
  }) =>
      GsRole(
        id: id,
        name: name ?? this.name,
        description: description ?? this.description,
        modules: modules ?? this.modules,
        isSystem: isSystem ?? this.isSystem,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'modules': modules.toList(),
        'isSystem': isSystem,
      };

  factory GsRole.fromJson(Map<String, dynamic> json) => GsRole(
        id: json['id'] as String,
        name: json['name'] as String,
        description: (json['description'] as String?) ?? '',
        modules: ((json['modules'] as List<dynamic>?) ?? [])
            .map((e) => (e as String).toLowerCase())
            .toSet(),
        isSystem: (json['isSystem'] as bool?) ?? false,
      );

  static const GsRole admin = GsRole(
    id: 'role-admin',
    name: 'Administrator',
    description: 'Full administrative access to all modules, users and settings',
    modules: {'attendance', 'people', 'finance', 'settings'},
    isSystem: true,
  );

  static const GsRole pastor = GsRole(
    id: 'role-pastor',
    name: 'Pastor / Elder',
    description: 'Pastoral care, attendance records, member and visitor directories',
    modules: {'attendance', 'people'},
    isSystem: true,
  );

  static const GsRole treasurer = GsRole(
    id: 'role-treasurer',
    name: 'Treasurer / Financial Secretary',
    description: 'Manage contributions, expenses, and generate periodic finance reports',
    modules: {'finance'},
    isSystem: true,
  );

  static const GsRole usher = GsRole(
    id: 'role-usher',
    name: 'Usher / Attendance Officer',
    description: 'Mark attendance for members and visitors during services',
    modules: {'attendance'},
    isSystem: true,
  );

  // Store-specific presets
  static const GsRole storeOwner = GsRole(
    id: 'role-admin',
    name: 'Shop Owner / Administrator',
    description: 'Full control over sales, stock, credit, finance, and settings',
    modules: {'sell', 'pos', 'stock', 'credit', 'finance', 'settings'},
    isSystem: true,
  );

  static const GsRole storeCashier = GsRole(
    id: 'role-cashier',
    name: 'Cashier',
    description: 'Process point-of-sale checkouts, shifts, and customer credit repayments',
    modules: {'sell', 'pos', 'credit'},
    isSystem: true,
  );

  static const GsRole storeStockClerk = GsRole(
    id: 'role-stock-clerk',
    name: 'Stock Clerk',
    description: 'Manage product catalogue, restocking, and stock adjustments',
    modules: {'stock'},
    isSystem: true,
  );

  static const GsRole storeBookkeeper = GsRole(
    id: 'role-bookkeeper',
    name: 'Bookkeeper',
    description: 'Review shop income, expenses, credit ledger, and financial summaries',
    modules: {'finance', 'credit'},
    isSystem: true,
  );

  // Extract-specific presets
  static const GsRole extractAdmin = GsRole(
    id: 'role-admin',
    name: 'Administrator',
    description: 'Full access to capture, structured review, templates, exports, and settings',
    modules: {'capture', 'jobs', 'templates', 'export', 'settings'},
    isSystem: true,
  );

  static const GsRole extractReviewer = GsRole(
    id: 'role-reviewer',
    name: 'Data Reviewer',
    description: 'Review extracted fields, approve records, and download exports',
    modules: {'capture', 'jobs', 'export'},
    isSystem: true,
  );

  static const GsRole extractOperator = GsRole(
    id: 'role-operator',
    name: 'Capture Operator',
    description: 'Capture document images and transcribe structured records for review',
    modules: {'capture', 'jobs'},
    isSystem: true,
  );

  // EMR-specific presets
  static const GsRole emrAdmin = GsRole(
    id: 'role-admin',
    name: 'Facility Administrator',
    description: 'Full clinical, pharmacy, reporting, and facility administration access',
    modules: {'patients', 'encounters', 'pharmacy', 'reports', 'settings'},
    isSystem: true,
  );

  static const GsRole emrClinician = GsRole(
    id: 'role-clinician',
    name: 'Clinician',
    description: 'Register patients, record clinical encounters, vitals, diagnoses, and orders',
    modules: {'patients', 'encounters', 'pharmacy'},
    isSystem: true,
  );

  static const GsRole emrRecordsOfficer = GsRole(
    id: 'role-records',
    name: 'Records Officer',
    description: 'Manage patient registration and aggregate non-clinical reports',
    modules: {'patients', 'reports'},
    isSystem: true,
  );

  static List<GsRole> defaultRoles() => [admin, pastor, treasurer, usher];

  static List<GsRole> defaultsForApp(String appId) {
    final normalized = appId.trim().toLowerCase().replaceFirst(RegExp(r'^gs-'), '');
    switch (normalized) {
      case 'church':
      case 'openchurch':
        return [admin, pastor, treasurer, usher];
      case 'store':
      case 'openshop':
        return [storeOwner, storeCashier, storeStockClerk, storeBookkeeper];
      case 'extract':
        return [extractAdmin, extractReviewer, extractOperator];
      case 'emr':
        return [emrAdmin, emrClinician, emrRecordsOfficer];
      default:
        return [
          const GsRole(
            id: 'role-admin',
            name: 'Administrator',
            description: 'Full local device access',
            modules: {'all'},
            isSystem: true,
          ),
        ];
    }
  }
}

class GsUser {
  factory GsUser({
    required String id,
    required String name,
    required String phone,
    required String roleId,
    String pin = '',
    String? pinHash,
    String? pinSalt,
    bool isActive = true,
    DateTime? createdAt,
  }) {
    var resolvedSalt = (pinSalt ?? '').trim();
    var resolvedHash = (pinHash ?? '').trim();
    final cleanPin = pin.trim();
    if (cleanPin.isNotEmpty) {
      resolvedSalt = GsPinHasher.generateSalt();
      resolvedHash = GsPinHasher.hashPin(cleanPin, resolvedSalt);
    }
    return GsUser._(
      id: id,
      name: name,
      phone: phone,
      roleId: roleId,
      pinHash: resolvedHash,
      pinSalt: resolvedSalt,
      isActive: isActive,
      createdAt: createdAt ?? DateTime.now(),
    );
  }

  const GsUser._({
    required this.id,
    required this.name,
    required this.phone,
    required this.roleId,
    required this.pinHash,
    required this.pinSalt,
    required this.isActive,
    required this.createdAt,
  });

  final String id;
  final String name;
  final String phone;
  final String roleId;
  final String pinHash;
  final String pinSalt;
  final bool isActive;
  final DateTime createdAt;

  /// Plaintext PIN is never retained in memory or serialized at rest.
  String get pin => '';

  bool get hasPin => pinHash.isNotEmpty && pinSalt.isNotEmpty;

  bool verifyPin(String candidatePin) {
    if (!hasPin) return false;
    return GsPinHasher.verifyPin(
      candidatePin,
      saltBase64: pinSalt,
      expectedHashBase64: pinHash,
    );
  }

  GsUser withNewPin(String newPin) {
    final clean = newPin.trim();
    if (!RegExp(r'^\d{6}$').hasMatch(clean)) {
      throw ArgumentError('PIN must be exactly 6 digits');
    }
    return copyWith(pin: clean);
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'phone': phone,
        'roleId': roleId,
        'pinHash': pinHash,
        'pinSalt': pinSalt,
        'isActive': isActive,
        'createdAt': createdAt.toIso8601String(),
      };

  factory GsUser.fromJson(Map<String, dynamic> json) {
    final legacyPin = (json['pin'] as String?)?.trim() ?? '';
    final existingHash = (json['pinHash'] as String?)?.trim() ?? '';
    final existingSalt = (json['pinSalt'] as String?)?.trim() ?? '';
    return GsUser(
      id: json['id'] as String,
      name: json['name'] as String,
      phone: (json['phone'] as String?) ?? '',
      roleId: json['roleId'] as String,
      pin: existingHash.isEmpty ? legacyPin : '',
      pinHash: existingHash.isNotEmpty ? existingHash : null,
      pinSalt: existingSalt.isNotEmpty ? existingSalt : null,
      isActive: (json['isActive'] as bool?) ?? true,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'] as String) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  GsUser copyWith({
    String? name,
    String? phone,
    String? roleId,
    String? pin,
    String? pinHash,
    String? pinSalt,
    bool? isActive,
  }) {
    final cleanNewPin = pin?.trim() ?? '';
    if (cleanNewPin.isNotEmpty) {
      final freshSalt = GsPinHasher.generateSalt();
      final freshHash = GsPinHasher.hashPin(cleanNewPin, freshSalt);
      return GsUser._(
        id: id,
        name: name ?? this.name,
        phone: phone ?? this.phone,
        roleId: roleId ?? this.roleId,
        pinHash: freshHash,
        pinSalt: freshSalt,
        isActive: isActive ?? this.isActive,
        createdAt: createdAt,
      );
    }
    return GsUser._(
      id: id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      roleId: roleId ?? this.roleId,
      pinHash: pinHash ?? this.pinHash,
      pinSalt: pinSalt ?? this.pinSalt,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt,
    );
  }
}

class GsAuditEvent {
  const GsAuditEvent({
    required this.id,
    required this.timestamp,
    required this.actorId,
    required this.actorName,
    required this.action,
    required this.detail,
  });

  final String id;
  final DateTime timestamp;
  final String actorId;
  final String actorName;
  final String action;
  final String detail;

  Map<String, dynamic> toJson() => {
        'id': id,
        'timestamp': timestamp.toIso8601String(),
        'actorId': actorId,
        'actorName': actorName,
        'action': action,
        'detail': detail,
      };

  factory GsAuditEvent.fromJson(Map<String, dynamic> json) => GsAuditEvent(
        id: (json['id'] as String?) ?? 'audit',
        timestamp: DateTime.tryParse((json['timestamp'] as String?) ?? '') ??
            DateTime.fromMillisecondsSinceEpoch(0),
        actorId: (json['actorId'] as String?) ?? 'system',
        actorName: (json['actorName'] as String?) ?? 'System',
        action: (json['action'] as String?) ?? 'event',
        detail: (json['detail'] as String?) ?? '',
      );
}

// Backward compatibility aliases
typedef SoosRole = GsRole;
typedef SoosUser = GsUser;
typedef gsRole = GsRole;
typedef gsUser = GsUser;
