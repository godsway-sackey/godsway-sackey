import 'package:flutter/foundation.dart';
import 'package:gs_storage/gs_storage.dart';
import '../models/user_role.dart';
import '../phone_formatter.dart';

class GsAuthService extends ChangeNotifier {
  GsAuthService({
    List<GsRole>? initialRoles,
    List<GsUser>? initialUsers,
    String? adminPin,
    this.sessionTimeout = const Duration(minutes: 15),
    DateTime Function()? clock,
  })  : _roles = List<GsRole>.from(initialRoles ?? GsRole.defaultRoles()),
        _users = List<GsUser>.from(initialUsers ?? []),
        _clock = clock ?? DateTime.now {
    final cleanPin = adminPin?.trim() ?? '';
    if (cleanPin.isNotEmpty) {
      final salt = GsPinHasher.generateSalt();
      _adminPinSalt = salt;
      _adminPinHash = GsPinHasher.hashPin(cleanPin, salt);
      if (_users.isEmpty) {
        _users.add(
          GsUser(
            id: 'user-admin-1',
            name: 'Administrator',
            phone: '024 000 0000',
            roleId: GsRole.admin.id,
            pinHash: _adminPinHash,
            pinSalt: _adminPinSalt,
          ),
        );
      }
    }
  }

  static const int maxAuditEvents = 250;
  static const int lockoutThreshold = 5;

  final List<GsRole> _roles;
  final List<GsUser> _users;
  final List<GsAuditEvent> _auditEvents = [];
  final DateTime Function() _clock;
  Duration sessionTimeout;

  String? _adminPinHash;
  String? _adminPinSalt;
  GsUser? _currentUser;
  bool _isUnlocked = false;
  int _failedAttempts = 0;
  DateTime? _lockedUntil;
  DateTime? _lastActivityAt;

  List<GsRole> get roles => List.unmodifiable(_roles);
  List<GsUser> get users => List.unmodifiable(_users);
  List<GsAuditEvent> get auditEvents => List.unmodifiable(_auditEvents);
  GsUser? get currentUser => _currentUser;
  bool get isUnlocked => _isUnlocked;
  bool get isInitialized =>
      (_adminPinHash != null && _adminPinHash!.isNotEmpty) || _users.isNotEmpty;
  int get failedAttempts => _failedAttempts;
  DateTime? get lockedUntil => _lockedUntil;

  bool get isLockedOut =>
      _lockedUntil != null && _clock().isBefore(_lockedUntil!);

  int get lockoutRemainingSeconds {
    if (!isLockedOut) return 0;
    final secs = _lockedUntil!.difference(_clock()).inSeconds;
    return secs <= 0 ? 1 : secs;
  }

  void touchActivity() {
    if (_isUnlocked) {
      _lastActivityAt = _clock();
    }
  }

  bool checkSessionExpiry() {
    if (!_isUnlocked || _lastActivityAt == null) return false;
    if (_clock().difference(_lastActivityAt!) > sessionTimeout) {
      lock(reason: 'idle_timeout');
      return true;
    }
    return false;
  }

  bool verifyUserPin(GsUser user, String candidatePin) =>
      user.verifyPin(candidatePin);

  GsRole? getRole(String roleId) {
    for (final role in _roles) {
      if (role.id == roleId) return role;
    }
    return null;
  }

  bool canAccess(String module) {
    if (!_isUnlocked || _currentUser == null) return false;
    if (_currentUser!.roleId == GsRole.admin.id) return true;
    final role = getRole(_currentUser!.roleId);
    return role?.canAccess(module) ?? false;
  }

  /// Asserts module permission at the repository/service boundary.
  void requireAccess(String module) {
    if (!canAccess(module)) {
      throw StateError(
        'Access denied: current role is not authorized for "$module".',
      );
    }
  }

  void initializeAdmin({
    required String pin,
    String name = 'Administrator',
    String phone = '024 000 0000',
  }) {
    final cleanPin = pin.trim();
    if (!RegExp(r'^\d{6}$').hasMatch(cleanPin)) {
      throw ArgumentError('PIN must be exactly 6 digits');
    }
    final adminUser = GsUser(
      id: 'user-admin-${_clock().millisecondsSinceEpoch}',
      name: name.trim().isEmpty ? 'Administrator' : name.trim(),
      phone: phone.trim().isEmpty ? '' : formatGhanaPhone(phone),
      roleId: GsRole.admin.id,
      pin: cleanPin,
      createdAt: _clock(),
    );
    _adminPinHash = adminUser.pinHash;
    _adminPinSalt = adminUser.pinSalt;
    _users.removeWhere((u) => u.roleId == GsRole.admin.id);
    _users.add(adminUser);
    _currentUser = adminUser;
    _isUnlocked = true;
    _failedAttempts = 0;
    _lockedUntil = null;
    _lastActivityAt = _clock();
    _recordAudit(
      action: 'auth.initialize_admin',
      detail: 'Initialized administrator "${adminUser.name}".',
      actor: adminUser,
    );
    notifyListeners();
  }

  bool unlockWithPin(String pin) {
    if (isLockedOut) {
      notifyListeners();
      return false;
    }
    final clean = pin.trim();
    if (!RegExp(r'^\d{6}$').hasMatch(clean)) {
      _registerFailedUnlock();
      return false;
    }

    for (final user in _users) {
      if (user.isActive && user.verifyPin(clean)) {
        _currentUser = user;
        _isUnlocked = true;
        _failedAttempts = 0;
        _lockedUntil = null;
        _lastActivityAt = _clock();
        _recordAudit(
          action: 'auth.unlock',
          detail: 'Unlocked session as "${user.name}" (${user.roleId}).',
          actor: user,
        );
        notifyListeners();
        return true;
      }
    }

    if (_adminPinHash != null &&
        _adminPinSalt != null &&
        GsPinHasher.verifyPin(
          clean,
          saltBase64: _adminPinSalt!,
          expectedHashBase64: _adminPinHash!,
        )) {
      final admin = _users.firstWhere(
        (u) => u.roleId == GsRole.admin.id && u.isActive,
        orElse: () => GsUser(
          id: 'admin',
          name: 'Administrator',
          phone: '',
          roleId: GsRole.admin.id,
          pinHash: _adminPinHash,
          pinSalt: _adminPinSalt,
          createdAt: _clock(),
        ),
      );
      _currentUser = admin;
      _isUnlocked = true;
      _failedAttempts = 0;
      _lockedUntil = null;
      _lastActivityAt = _clock();
      _recordAudit(
        action: 'auth.unlock',
        detail: 'Unlocked session via administrator PIN.',
        actor: admin,
      );
      notifyListeners();
      return true;
    }

    _registerFailedUnlock();
    return false;
  }

  void _registerFailedUnlock() {
    _failedAttempts += 1;
    if (_failedAttempts >= lockoutThreshold) {
      final durationSeconds = _failedAttempts >= 10
          ? 300
          : (_failedAttempts >= 8 ? 120 : 30);
      _lockedUntil = _clock().add(Duration(seconds: durationSeconds));
      _recordAudit(
        action: 'auth.lockout',
        detail:
            'PIN unlock throttled for ${durationSeconds}s after $_failedAttempts failed attempts.',
      );
    }
    notifyListeners();
  }

  void lock({String reason = 'manual'}) {
    final prev = _currentUser;
    _isUnlocked = false;
    _currentUser = null;
    _lastActivityAt = null;
    if (prev != null) {
      _recordAudit(
        action: 'auth.lock',
        detail: 'Session locked ($reason).',
        actor: prev,
      );
    }
    notifyListeners();
  }

  GsUser createUser({
    required String name,
    required String phone,
    required String roleId,
    required String pin,
  }) {
    final cleanName = name.trim();
    if (cleanName.isEmpty) throw ArgumentError('User name is required');
    final cleanPin = pin.trim();
    if (!RegExp(r'^\d{6}$').hasMatch(cleanPin)) {
      throw ArgumentError('PIN must be exactly 6 digits');
    }
    final cleanPhone = phone.trim().isEmpty ? '' : formatGhanaPhone(phone);
    final user = GsUser(
      id: 'user-${_clock().millisecondsSinceEpoch}-${_users.length + 1}',
      name: cleanName,
      phone: cleanPhone,
      roleId: roleId,
      pin: cleanPin,
      createdAt: _clock(),
    );
    _users.add(user);
    _recordAudit(
      action: 'user.create',
      detail: 'Created user "${user.name}" with role "${user.roleId}".',
    );
    notifyListeners();
    return user;
  }

  void updateUser(GsUser updated) {
    final index = _users.indexWhere((u) => u.id == updated.id);
    if (index >= 0) {
      final previous = _users[index];
      _users[index] = updated;
      if (_currentUser?.id == updated.id) {
        _currentUser = updated;
      }
      if (updated.roleId == GsRole.admin.id && updated.hasPin) {
        _adminPinHash = updated.pinHash;
        _adminPinSalt = updated.pinSalt;
      }
      final roleChanged = previous.roleId != updated.roleId;
      final pinChanged = previous.pinHash != updated.pinHash;
      _recordAudit(
        action: roleChanged
            ? 'user.role_change'
            : (pinChanged ? 'user.pin_change' : 'user.update'),
        detail:
            'Updated user "${updated.name}" (role: ${previous.roleId} -> ${updated.roleId}, pinChanged: $pinChanged).',
      );
      notifyListeners();
    }
  }

  /// Updates the profile of the currently signed-in user, optionally changing their 6-digit PIN.
  void updateCurrentUserProfile({
    required String name,
    required String phone,
    String? currentPin,
    String? newPin,
  }) {
    if (_currentUser == null) {
      throw StateError('No active user session');
    }
    final cleanName = name.trim();
    if (cleanName.isEmpty) {
      throw ArgumentError('Name cannot be empty');
    }
    final cleanPhone = phone.trim().isEmpty ? '' : formatGhanaPhone(phone);

    String? validatedNewPin;
    if (newPin != null && newPin.trim().isNotEmpty) {
      final cleanNewPin = newPin.trim();
      if (!RegExp(r'^\d{6}$').hasMatch(cleanNewPin)) {
        throw ArgumentError('New PIN must be exactly 6 digits');
      }
      if (currentPin == null || !_currentUser!.verifyPin(currentPin.trim())) {
        throw ArgumentError('Current PIN is incorrect');
      }
      validatedNewPin = cleanNewPin;
    }

    final updated = _currentUser!.copyWith(
      name: cleanName,
      phone: cleanPhone,
      pin: validatedNewPin,
    );

    updateUser(updated);
  }

  void toggleUserStatus(String userId) {
    final index = _users.indexWhere((u) => u.id == userId);
    if (index >= 0) {
      final user = _users[index];
      if (user.roleId == GsRole.admin.id &&
          user.isActive &&
          _users.where((u) => u.roleId == GsRole.admin.id && u.isActive).length <=
              1) {
        throw StateError('Cannot deactivate the sole active administrator');
      }
      final nextState = !user.isActive;
      _users[index] = user.copyWith(isActive: nextState);
      _recordAudit(
        action: 'user.status_toggle',
        detail:
            '${nextState ? "Activated" : "Deactivated"} user "${user.name}".',
      );
      notifyListeners();
    }
  }

  void deleteUser(String userId) {
    final user = _users.firstWhere(
      (u) => u.id == userId,
      orElse: () => throw ArgumentError('User not found'),
    );
    if (user.roleId == GsRole.admin.id &&
        _users.where((u) => u.roleId == GsRole.admin.id).length <= 1) {
      throw StateError('Cannot delete the sole administrator account');
    }
    _users.removeWhere((u) => u.id == userId);
    _recordAudit(
      action: 'user.delete',
      detail: 'Deleted user "${user.name}".',
    );
    if (_currentUser?.id == userId) {
      lock(reason: 'user_deleted');
    } else {
      notifyListeners();
    }
  }

  GsRole createRole({
    required String name,
    required String description,
    required Set<String> modules,
  }) {
    final cleanName = name.trim();
    if (cleanName.isEmpty) throw ArgumentError('Role name is required');
    final role = GsRole(
      id: 'role-${_clock().millisecondsSinceEpoch}-${_roles.length + 1}',
      name: cleanName,
      description: description.trim(),
      modules: modules.map((m) => m.toLowerCase()).toSet(),
      isSystem: false,
    );
    _roles.add(role);
    _recordAudit(
      action: 'role.create',
      detail: 'Created custom role "${role.name}" (${role.modules.join(", ")}).',
    );
    notifyListeners();
    return role;
  }

  void updateRole(GsRole updated) {
    final index = _roles.indexWhere((r) => r.id == updated.id);
    if (index >= 0) {
      _roles[index] = updated;
      _recordAudit(
        action: 'role.update',
        detail: 'Updated role "${updated.name}" (${updated.modules.join(", ")}).',
      );
      notifyListeners();
    }
  }

  void deleteRole(String roleId) {
    final role = getRole(roleId);
    if (role == null) return;
    if (role.isSystem) throw StateError('Cannot delete built-in system role');
    if (_users.any((u) => u.roleId == roleId)) {
      throw StateError(
        'Cannot delete role assigned to existing users. Reassign them first.',
      );
    }
    _roles.removeWhere((r) => r.id == roleId);
    _recordAudit(
      action: 'role.delete',
      detail: 'Deleted custom role "${role.name}".',
    );
    notifyListeners();
  }

  void _recordAudit({
    required String action,
    required String detail,
    GsUser? actor,
  }) {
    final effectiveActor = actor ?? _currentUser;
    _auditEvents.insert(
      0,
      GsAuditEvent(
        id: 'audit-${_clock().microsecondsSinceEpoch}-${_auditEvents.length}',
        timestamp: _clock(),
        actorId: effectiveActor?.id ?? 'system',
        actorName: effectiveActor?.name ?? 'System',
        action: action,
        detail: detail,
      ),
    );
    if (_auditEvents.length > maxAuditEvents) {
      _auditEvents.removeRange(maxAuditEvents, _auditEvents.length);
    }
  }

  Map<String, dynamic> toJson() => {
        'adminPinHash': _adminPinHash,
        'adminPinSalt': _adminPinSalt,
        'failedAttempts': _failedAttempts,
        'lockedUntil': _lockedUntil?.toIso8601String(),
        'roles': _roles.map((r) => r.toJson()).toList(),
        'users': _users.map((u) => u.toJson()).toList(),
        'auditEvents': _auditEvents.map((e) => e.toJson()).toList(),
      };

  void loadFromJson(Map<String, dynamic> json) {
    final legacyAdminPin = (json['adminPin'] as String?)?.trim() ?? '';
    final existingHash = (json['adminPinHash'] as String?)?.trim() ?? '';
    final existingSalt = (json['adminPinSalt'] as String?)?.trim() ?? '';

    if (existingHash.isNotEmpty && existingSalt.isNotEmpty) {
      _adminPinHash = existingHash;
      _adminPinSalt = existingSalt;
    } else if (legacyAdminPin.isNotEmpty) {
      final salt = GsPinHasher.generateSalt();
      _adminPinSalt = salt;
      _adminPinHash = GsPinHasher.hashPin(legacyAdminPin, salt);
    } else {
      _adminPinHash = null;
      _adminPinSalt = null;
    }

    _failedAttempts = (json['failedAttempts'] as num?)?.toInt() ?? 0;
    _lockedUntil = json['lockedUntil'] is String
        ? DateTime.tryParse(json['lockedUntil'] as String)
        : null;

    if (json['roles'] is List) {
      _roles.clear();
      for (final r in json['roles'] as List<dynamic>) {
        if (r is Map) {
          _roles.add(GsRole.fromJson(Map<String, dynamic>.from(r)));
        }
      }
    }
    if (json['users'] is List) {
      _users.clear();
      for (final u in json['users'] as List<dynamic>) {
        if (u is Map) {
          _users.add(GsUser.fromJson(Map<String, dynamic>.from(u)));
        }
      }
      if ((_adminPinHash == null || _adminPinHash!.isEmpty) && _users.isNotEmpty) {
        final adminUser = _users.firstWhere(
          (u) => u.roleId == GsRole.admin.id && u.hasPin,
          orElse: () => _users.first,
        );
        if (adminUser.hasPin) {
          _adminPinHash = adminUser.pinHash;
          _adminPinSalt = adminUser.pinSalt;
        }
      }
    }
    if (json['auditEvents'] is List) {
      _auditEvents.clear();
      for (final item in json['auditEvents'] as List<dynamic>) {
        if (item is Map) {
          _auditEvents.add(
            GsAuditEvent.fromJson(Map<String, dynamic>.from(item)),
          );
        }
      }
    }
    notifyListeners();
  }
}

// Backward compatibility aliases
typedef SoosAuthService = GsAuthService;
typedef gsAuthService = GsAuthService;
