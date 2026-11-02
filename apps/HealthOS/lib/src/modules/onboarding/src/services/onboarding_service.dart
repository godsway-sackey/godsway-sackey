import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:health_centre_app/gs_healthos_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/onboarding_facility.dart';
import '../models/staff_member.dart';
import '../models/service_capability_config.dart';
import '../models/nhis_and_licence_config.dart';
import '../models/audit_event.dart';
import '../models/onboarding_state.dart';
import '../models/enrolled_device.dart';
import '../models/staff_membership_request.dart';
import '../models/staff_invitation.dart';
import 'offline_token_file_helper.dart';

/// Outcome of registering the facility directory entry with the cloud.
enum FacilitySyncStatus { synced, alreadyRegistered, pendingOffline, failed }

class FacilitySyncResult {
  final FacilitySyncStatus status;
  final String message;
  const FacilitySyncResult(this.status, this.message);
  bool get isRegistered =>
      status == FacilitySyncStatus.synced ||
      status == FacilitySyncStatus.alreadyRegistered;
}

class OnboardingService {
  static const String _keyOfflineToken = 'healthos_offline_device_token';
  static const String _keyFacilityKey = 'healthos_offline_facility_key';
  static const String _keyAdminPassword = 'healthos_admin_cloud_password';

  static const String _keyIsOnboarded = 'healthos_facility_is_onboarded';
  static const String _keyFacility = 'healthos_facility_profile';
  static const String _keyServices = 'healthos_facility_services';
  static const String _keyStaff = 'healthos_facility_staff';
  static const String _keyActiveWorker = 'healthos_active_worker';
  static const String _keyNhis = 'healthos_facility_nhis';
  static const String _keyHefra = 'healthos_facility_hefra';
  static const String _keyLicence = 'healthos_software_licence';
  static const String _keyAudits = 'healthos_facility_audits';
  static const String _keyDraftStep = 'healthos_onboarding_draft_step';
  static const String _keyEnrolledDevices =
      'healthos_facility_enrolled_devices';
  static const String _keyMembershipRequests =
      'healthos_facility_membership_requests';
  static const String _keyStaffInvitations =
      'healthos_facility_staff_invitations';

  static OnboardingService? _instance;
  static OnboardingService get instance => _instance ??= OnboardingService();

  SharedPreferences? _prefs;

  OnboardingFacility? _facility;
  Set<ServiceCapability> _services = {};
  List<StaffMember> _staff = [];
  StaffMember? _activeWorker;
  FacilityNhisConfig _nhisConfig = const FacilityNhisConfig();
  FacilityHefraConfig _hefraConfig = const FacilityHefraConfig();
  SoftwareLicenceConfig _softwareLicence = const SoftwareLicenceConfig();
  final List<AuditEvent> _audits = [];
  final List<EnrolledDevice> _enrolledDevices = [];
  final List<StaffMembershipRequest> _membershipRequests = [];
  final List<StaffInvitation> _staffInvitations = [];
  bool _isOnboarded = false;

  bool get isInitialized => _prefs != null;
  bool get isOnboarded => _isOnboarded;
  OnboardingFacility? get facility => _facility;
  Set<ServiceCapability> get services => Set.unmodifiable(_services);
  List<StaffMember> get staff => List.unmodifiable(_staff);
  StaffMember? get activeWorker => _activeWorker;
  FacilityNhisConfig get nhisConfig => _nhisConfig;
  FacilityHefraConfig get hefraConfig => _hefraConfig;
  SoftwareLicenceConfig get softwareLicence => _softwareLicence;
  List<AuditEvent> get audits => List.unmodifiable(_audits);
  List<EnrolledDevice> get enrolledDevices =>
      List.unmodifiable(_enrolledDevices);
  List<StaffMembershipRequest> get membershipRequests =>
      List.unmodifiable(_membershipRequests);
  List<StaffInvitation> get staffInvitations =>
      List.unmodifiable(_staffInvitations);

  Future<void> init({SharedPreferences? prefs}) async {
    if (_prefs != null) return;
    if (prefs != null) {
      _prefs = prefs;
      await _prefs!.remove(_keyAdminPassword);
      await _loadFromStorage();
      return;
    }
    try {
      _prefs = await SharedPreferences.getInstance()
          .timeout(const Duration(milliseconds: 250));
      await _prefs!.remove(_keyAdminPassword);
      await _loadFromStorage();
    } catch (_) {
      // In test harness without mocked SharedPreferences channel, do not hang
    }
  }

  static const Set<String> _legacyHardcodedDeviceIds = {
    'dev-nurse-01',
    'dev-midwife-01',
    'dev-admin-01',
  };

  static const Set<String> _legacyHardcodedFingerprints = {
    'FP-NRSE-8912',
    'FP-MDWF-4410',
    'FP-ADMN-0001',
  };

  static const Set<String> _legacyHardcodedStaffUsernames = {
    'akmens',
    'akosua.owusu',
    'emmanuel.boateng',
    'grace.afriyie',
    'daniel.addo',
    'janet.mensah',
  };

  Future<void> _loadFromStorage() async {
    if (_prefs == null) return;
    _isOnboarded = _prefs!.getBool(_keyIsOnboarded) ?? false;

    final facJson = _prefs!.getString(_keyFacility);
    if (facJson != null) {
      try {
        _facility = OnboardingFacility.fromJson(
            jsonDecode(facJson) as Map<String, dynamic>);
      } catch (_) {}
    }

    final servicesList = _prefs!.getStringList(_keyServices);
    if (servicesList != null) {
      _services = servicesList.map((code) {
        return ServiceCapabilityCatalog.items
            .firstWhere((item) => item.code == code,
                orElse: () => ServiceCapabilityCatalog.items.first)
            .capability;
      }).toSet();
    }

    final staffJson = _prefs!.getString(_keyStaff);
    if (staffJson != null) {
      try {
        final list = jsonDecode(staffJson) as List<dynamic>;
        final loadedStaff = list
            .map((e) => StaffMember.fromJson(e as Map<String, dynamic>))
            .toList();
        _staff = loadedStaff
            .where((s) =>
                s.isInitialAdmin ||
                !_legacyHardcodedStaffUsernames
                    .contains(s.username.trim().toLowerCase()))
            .toList();
        if (_staff.length != loadedStaff.length) {
          await _prefs!.setString(
            _keyStaff,
            jsonEncode(_staff.map((s) => s.toJson()).toList()),
          );
        }
      } catch (_) {}
    }

    final activeWorkerJson = _prefs!.getString(_keyActiveWorker);
    if (activeWorkerJson != null) {
      try {
        _activeWorker = StaffMember.fromJson(
            jsonDecode(activeWorkerJson) as Map<String, dynamic>);
      } catch (_) {}
    }

    final nhisJson = _prefs!.getString(_keyNhis);
    if (nhisJson != null) {
      try {
        _nhisConfig = FacilityNhisConfig.fromJson(
            jsonDecode(nhisJson) as Map<String, dynamic>);
      } catch (_) {}
    }

    final hefraJson = _prefs!.getString(_keyHefra);
    if (hefraJson != null) {
      try {
        _hefraConfig = FacilityHefraConfig.fromJson(
            jsonDecode(hefraJson) as Map<String, dynamic>);
      } catch (_) {}
    }

    final licenceJson = _prefs!.getString(_keyLicence);
    if (licenceJson != null) {
      try {
        _softwareLicence = SoftwareLicenceConfig.fromJson(
            jsonDecode(licenceJson) as Map<String, dynamic>);
      } catch (_) {}
    }

    final auditJson = _prefs!.getString(_keyAudits);
    if (auditJson != null) {
      try {
        final list = jsonDecode(auditJson) as List<dynamic>;
        _audits.clear();
        _audits.addAll(list
            .map((e) => AuditEvent.fromJson(e as Map<String, dynamic>))
            .toList());
      } catch (_) {}
    }

    final devicesJson = _prefs!.getString(_keyEnrolledDevices);
    if (devicesJson != null) {
      try {
        final list = jsonDecode(devicesJson) as List<dynamic>;
        final loadedDevices = list
            .map((e) => EnrolledDevice.fromJson(e as Map<String, dynamic>))
            .toList();
        _enrolledDevices.clear();
        _enrolledDevices.addAll(loadedDevices.where((d) =>
            !_legacyHardcodedDeviceIds.contains(d.id) &&
            !_legacyHardcodedFingerprints.contains(d.deviceFingerprint)));
        if (_enrolledDevices.length != loadedDevices.length) {
          await _prefs!.setString(
            _keyEnrolledDevices,
            jsonEncode(_enrolledDevices.map((d) => d.toJson()).toList()),
          );
        }
      } catch (_) {}
    }

    final requestsJson = _prefs!.getString(_keyMembershipRequests);
    if (requestsJson != null) {
      try {
        final list = jsonDecode(requestsJson) as List<dynamic>;
        _membershipRequests.clear();
        _membershipRequests.addAll(list.map(
            (e) => StaffMembershipRequest.fromJson(e as Map<String, dynamic>)));
      } catch (_) {}
    }

    final invitesJson = _prefs!.getString(_keyStaffInvitations);
    if (invitesJson != null) {
      try {
        final list = jsonDecode(invitesJson) as List<dynamic>;
        _staffInvitations.clear();
        _staffInvitations.addAll(list
            .map((e) => StaffInvitation.fromJson(e as Map<String, dynamic>)));
      } catch (_) {}
    }
  }

  int getSavedDraftStep() {
    return _prefs?.getInt(_keyDraftStep) ?? 0;
  }

  Future<void> saveDraftStep(int step) async {
    await _prefs?.setInt(_keyDraftStep, step);
  }

  Future<StaffMember?> authenticate(String username, String pin) async {
    final trimmedUsername = username.trim().toLowerCase();
    final trimmedPin = pin.trim();

    for (final s in _staff) {
      if (s.username.toLowerCase() == trimmedUsername && s.pin == trimmedPin) {
        if (!s.isActive) return null;
        _activeWorker = s;
        await _prefs?.setString(_keyActiveWorker, jsonEncode(s.toJson()));
        await recordAuditEvent(AuditEvent(
          id: 'aud-${DateTime.now().millisecondsSinceEpoch}',
          timestamp: DateTime.now(),
          actorId: s.id,
          actorName: s.name,
          action: 'auth.login',
          resource: 'session',
          decision: 'allow',
          details: 'Staff member ${s.name} logged in successfully.',
        ));
        return s;
      }
    }
    return null;
  }

  Future<void> logout() async {
    final worker = _activeWorker;
    if (worker != null) {
      await recordAuditEvent(AuditEvent(
        id: 'aud-${DateTime.now().millisecondsSinceEpoch}',
        timestamp: DateTime.now(),
        actorId: worker.id,
        actorName: worker.name,
        action: 'auth.logout',
        resource: 'session',
        decision: 'allow',
        details: 'Staff member signed out.',
      ));
    }
    _activeWorker = null;
    await _prefs?.remove(_keyActiveWorker);
  }

  Future<void> setActiveWorker(StaffMember? worker) async {
    _activeWorker = worker;
    if (worker != null) {
      final idx = _staff.indexWhere((s) =>
          s.username.toLowerCase() == worker.username.toLowerCase() ||
          s.id == worker.id);
      if (idx >= 0) {
        _staff[idx] = worker;
      } else {
        _staff.add(worker);
      }
      await _prefs?.setString(_keyActiveWorker, jsonEncode(worker.toJson()));
      await _prefs?.setString(
          _keyStaff, jsonEncode(_staff.map((s) => s.toJson()).toList()));
    } else {
      await _prefs?.remove(_keyActiveWorker);
    }
  }

  Future<void> syncActiveWorker({
    required String id,
    required String name,
    required String username,
    required String role,
    required Set<String> permissions,
    bool isInitialAdmin = false,
  }) async {
    final bool isAdmin = isInitialAdmin ||
        role.toLowerCase().contains('admin') ||
        role.toLowerCase().contains('in-charge') ||
        permissions.contains('facility.manage') ||
        permissions.contains('facility.admin') ||
        permissions.contains('facility.write');

    final effectivePerms = Set<String>.from(permissions);
    if (isAdmin) {
      effectivePerms.addAll({
        'facility.admin',
        'facility.manage',
        'facility.read',
        'facility.write',
        'staff.manage',
        'claims.review',
        'reports.generate',
      });
    }

    final member = StaffMember(
      id: id,
      name: name,
      username: username,
      pin: '',
      professionalRole: role,
      permissions: effectivePerms,
      isActive: true,
      isInitialAdmin: isAdmin,
    );
    await setActiveWorker(member);
  }

  Future<void> completeOnboarding(OnboardingState state) async {
    _facility = state.facility.copyWith(isOnboarded: true);
    _services = Set<ServiceCapability>.from(state.enabledServices);

    final combinedStaff = <StaffMember>[];
    if (state.initialAdmin != null) {
      combinedStaff.add(state.initialAdmin!);
    }
    for (final member in state.staffMembers) {
      if (!combinedStaff.any((s) => s.username == member.username)) {
        combinedStaff.add(member);
      }
    }
    _staff = combinedStaff;
    _activeWorker = state.initialAdmin ?? combinedStaff.firstOrNull;

    _enrolledDevices.clear();
    _membershipRequests.clear();
    _staffInvitations.clear();
    if (_activeWorker != null) {
      _enrolledDevices.add(
        EnrolledDevice(
          id: 'dev-${_activeWorker!.id}',
          facilityId: _facility!.id,
          principalId: _activeWorker!.id,
          deviceFingerprint: 'FP-${_facility!.displayFacilityCode}-HUB',
          displayName: '${_activeWorker!.name} Hub',
          roleName: _activeWorker!.professionalRole,
          platform: 'Facility Hub Workstation',
          enrolledAt: DateTime.now(),
          lastSeenAt: DateTime.now(),
        ),
      );
    }

    _nhisConfig = state.nhisConfig;
    _hefraConfig = state.hefraConfig;
    var lic = state.softwareLicence;
    if (lic.expiresAt.isEmpty || lic.expiresAt == '2027-12-31') {
      lic = SoftwareLicenceConfig.defaultTestingLicence();
    }
    _softwareLicence = lic;
    _isOnboarded = true;

    // Record audit event
    final audit = AuditEvent(
      id: 'aud-${DateTime.now().millisecondsSinceEpoch}',
      timestamp: DateTime.now(),
      actorId: state.initialAdmin?.id ?? 'installer',
      actorName: state.initialAdmin?.name ?? 'Authorised Installer',
      action: 'facility.onboarding_completed',
      resource: 'facility',
      decision: 'allow',
      details:
          'Facility ${_facility!.name} (${_facility!.identifier}) successfully configured.',
    );
    _audits.insert(0, audit);

    // Persist all
    await _prefs?.setBool(_keyIsOnboarded, true);
    await _prefs?.setString(_keyFacility, jsonEncode(_facility!.toJson()));
    await _prefs?.setStringList(
      _keyServices,
      _services.map((s) {
        return ServiceCapabilityCatalog.items
            .firstWhere((item) => item.capability == s,
                orElse: () => ServiceCapabilityCatalog.items.first)
            .code;
      }).toList(),
    );
    await _prefs?.setString(
      _keyStaff,
      jsonEncode(_staff.map((s) => s.toJson()).toList()),
    );
    await _prefs?.setString(
      _keyEnrolledDevices,
      jsonEncode(_enrolledDevices.map((d) => d.toJson()).toList()),
    );
    await _prefs?.setString(_keyMembershipRequests, jsonEncode(const []));
    await _prefs?.setString(_keyStaffInvitations, jsonEncode(const []));
    if (_activeWorker != null) {
      await _prefs?.setString(
          _keyActiveWorker, jsonEncode(_activeWorker!.toJson()));
    }
    await _prefs?.setString(_keyNhis, jsonEncode(_nhisConfig.toJson()));
    await _prefs?.setString(_keyHefra, jsonEncode(_hefraConfig.toJson()));
    await _prefs?.setString(_keyLicence, jsonEncode(_softwareLicence.toJson()));
    await _prefs?.setString(
      _keyAudits,
      jsonEncode(_audits.map((a) => a.toJson()).toList()),
    );
    await _prefs?.remove(_keyDraftStep);
  }

  Future<StaffMember> addStaffMember(
    StaffMember newMember, {
    required StaffMember requester,
  }) async {
    if (!requester.isAdmin) {
      await recordAuditEvent(AuditEvent(
        id: 'aud-${DateTime.now().millisecondsSinceEpoch}',
        timestamp: DateTime.now(),
        actorId: requester.id,
        actorName: requester.name,
        action: 'staff.create',
        resource: 'staff',
        decision: 'deny',
        details:
            'Unauthorized attempt to add staff member by ${requester.name}.',
      ));
      throw Exception('Permission denied: Only administrators can add staff.');
    }

    // Privilege escalation prevention
    if (newMember.permissions.contains('*') &&
        !requester.permissions.contains('*')) {
      throw Exception(
          'Privilege escalation denied: Cannot grant wildcard permissions.');
    }

    // Check duplicate username
    if (_staff.any(
        (s) => s.username.toLowerCase() == newMember.username.toLowerCase())) {
      throw Exception('Staff username "${newMember.username}" already exists.');
    }

    _staff.add(newMember);
    await _prefs?.setString(
      _keyStaff,
      jsonEncode(_staff.map((s) => s.toJson()).toList()),
    );

    await recordAuditEvent(AuditEvent(
      id: 'aud-${DateTime.now().millisecondsSinceEpoch}',
      timestamp: DateTime.now(),
      actorId: requester.id,
      actorName: requester.name,
      action: 'staff.create',
      resource: 'staff',
      decision: 'allow',
      details:
          'Staff member ${newMember.name} (${newMember.professionalRole}) created.',
    ));

    return newMember;
  }

  Future<void> removeStaffMember(
    String staffId, {
    required StaffMember requester,
  }) async {
    if (!requester.isAdmin) {
      throw Exception(
          'Permission denied: Only administrators can remove staff accounts.');
    }
    final target = _staff.where((s) => s.id == staffId).firstOrNull;
    if (target == null) return;
    if (target.isInitialAdmin) {
      throw Exception('The initial facility administrator cannot be removed.');
    }
    _staff.removeWhere((s) => s.id == staffId);
    await _prefs?.setString(
      _keyStaff,
      jsonEncode(_staff.map((s) => s.toJson()).toList()),
    );
    await recordAuditEvent(AuditEvent(
      id: 'aud-${DateTime.now().millisecondsSinceEpoch}',
      timestamp: DateTime.now(),
      actorId: requester.id,
      actorName: requester.name,
      action: 'staff.remove',
      resource: 'staff',
      decision: 'allow',
      details:
          'Staff member ${target.name} (@${target.username}) removed by ${requester.name}.',
    ));
  }

  Future<void> updateFacilityProfile(
    OnboardingFacility updated, {
    StaffMember? requester,
  }) async {
    _facility = updated;
    await _prefs?.setString(_keyFacility, jsonEncode(_facility!.toJson()));
    await recordAuditEvent(AuditEvent(
      id: 'aud-${DateTime.now().millisecondsSinceEpoch}',
      timestamp: DateTime.now(),
      actorId: requester?.id ?? 'admin',
      actorName: requester?.name ?? 'Facility Administrator',
      action: 'facility.profile_update',
      resource: 'facility',
      decision: 'allow',
      details:
          'Updated facility profile: ${updated.name} (${updated.region}, ${updated.district}, ${updated.subdistrict}).',
    ));
  }

  Future<void> updateFacilityServices(
    Set<ServiceCapability> updatedServices, {
    required StaffMember requester,
  }) async {
    if (!requester.isAdmin) {
      throw Exception(
          'Permission denied: Only administrators can update services.');
    }
    _services = Set<ServiceCapability>.from(updatedServices);
    await _prefs?.setStringList(
      _keyServices,
      _services.map((s) {
        return ServiceCapabilityCatalog.items
            .firstWhere((item) => item.capability == s,
                orElse: () => ServiceCapabilityCatalog.items.first)
            .code;
      }).toList(),
    );

    await recordAuditEvent(AuditEvent(
      id: 'aud-${DateTime.now().millisecondsSinceEpoch}',
      timestamp: DateTime.now(),
      actorId: requester.id,
      actorName: requester.name,
      action: 'facility.services_update',
      resource: 'facility',
      decision: 'allow',
      details:
          'Updated facility service capabilities (${_services.length} active).',
    ));
  }

  Future<void> updateNhisConfig(
    FacilityNhisConfig config, {
    required StaffMember requester,
  }) async {
    if (!requester.isAdmin) {
      throw Exception(
          'Permission denied: Only administrators can update NHIS configuration.');
    }
    _nhisConfig = config;
    await _prefs?.setString(_keyNhis, jsonEncode(_nhisConfig.toJson()));

    await recordAuditEvent(AuditEvent(
      id: 'aud-${DateTime.now().millisecondsSinceEpoch}',
      timestamp: DateTime.now(),
      actorId: requester.id,
      actorName: requester.name,
      action: 'nhis.config_update',
      resource: 'nhis_profile',
      decision: 'allow',
      details:
          'Updated NHIS profile: HI Code ${config.hiCode}, status ${config.accreditationStatus}.',
    ));
  }

  Future<void> updateHefraConfig(
    FacilityHefraConfig config, {
    required StaffMember requester,
  }) async {
    if (!requester.isAdmin) {
      throw Exception(
          'Permission denied: Only administrators can update HeFRA configuration.');
    }
    _hefraConfig = config;
    await _prefs?.setString(_keyHefra, jsonEncode(_hefraConfig.toJson()));

    await recordAuditEvent(AuditEvent(
      id: 'aud-${DateTime.now().millisecondsSinceEpoch}',
      timestamp: DateTime.now(),
      actorId: requester.id,
      actorName: requester.name,
      action: 'hefra.licence_update',
      resource: 'hefra_profile',
      decision: 'allow',
      details:
          'Updated HeFRA licence: ${config.licenceNumber}, verified: ${config.isVerified}.',
    ));
  }

  Future<void> updateSoftwareLicence(
    SoftwareLicenceConfig config, {
    required StaffMember requester,
  }) async {
    if (!requester.isAdmin) {
      throw Exception(
          'Permission denied: Only administrators can update licensing configuration.');
    }
    _softwareLicence = config;
    await _prefs?.setString(_keyLicence, jsonEncode(_softwareLicence.toJson()));

    await recordAuditEvent(AuditEvent(
      id: 'aud-${DateTime.now().millisecondsSinceEpoch}',
      timestamp: DateTime.now(),
      actorId: requester.id,
      actorName: requester.name,
      action: 'licence.config_update',
      resource: 'software_licence',
      decision: 'allow',
      details:
          'Updated software licence: status ${config.status}, expires ${config.expiresAt}.',
    ));
  }

  Future<bool> renewSoftwareLicence({
    required String renewalKey,
    int days = SoftwareLicenceConfig.defaultTestingDays,
  }) async {
    final trimmedKey = renewalKey.trim().toUpperCase();
    if (!trimmedKey.startsWith('HEALTHOS-LIC-') &&
        trimmedKey != 'HEALTHOS-RENEW-7' &&
        !trimmedKey.startsWith('HEALTHOS-7D-')) {
      return false;
    }

    final newExpiry = SoftwareLicenceConfig.calculateDefaultTestingExpiry(days);
    _softwareLicence = _softwareLicence.copyWith(
      status: 'active',
      expiresAt: newExpiry,
      activeRenewalKey: trimmedKey,
    );
    await _prefs?.setString(_keyLicence, jsonEncode(_softwareLicence.toJson()));

    final actor = _activeWorker;
    await recordAuditEvent(AuditEvent(
      id: 'aud-${DateTime.now().millisecondsSinceEpoch}',
      timestamp: DateTime.now(),
      actorId: actor?.id ?? 'licence_engine',
      actorName: actor?.name ?? 'Facility Administrator',
      action: 'licence.renew',
      resource: 'software_licence',
      decision: 'allow',
      details:
          'Software licence renewed for $days days until $newExpiry using key $trimmedKey.',
    ));
    return true;
  }

  /// Remotely queries the HealthOS central server for an updated/renewed facility licence.
  Future<bool> syncRemoteLicence({
    String? cloudUrl,
    http.Client? client,
  }) async {
    final facilityId = _facility?.identifier ?? _facility?.id;
    if (facilityId == null || facilityId.isEmpty) return false;

    final url = cloudUrl ?? FacilityCloudAuthService.defaultCloudUrl;
    final base = FacilityCloudAuthService.normalizeUrl(url);
    final uri = Uri.parse('$base/v1/facilities/$facilityId/licence');

    final httpClient = client ?? http.Client();
    try {
      final response = await httpClient.get(
        uri,
        headers: {'accept': 'application/json'},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final status = data['status'] as String? ?? 'active';
        final expiresAt =
            data['expires_at'] as String? ?? data['expiresAt'] as String?;
        final edition = data['edition'] as String?;
        final remoteKey = data['active_renewal_key'] as String? ??
            data['activeRenewalKey'] as String?;

        if (expiresAt != null && expiresAt.isNotEmpty) {
          _softwareLicence = _softwareLicence.copyWith(
            status: status,
            expiresAt: expiresAt,
            edition: edition ?? _softwareLicence.edition,
            lastCloudSyncAt: DateTime.now().toUtc().toIso8601String(),
            activeRenewalKey: remoteKey ?? _softwareLicence.activeRenewalKey,
          );
          await _prefs?.setString(
              _keyLicence, jsonEncode(_softwareLicence.toJson()));

          final actor = _activeWorker;
          await recordAuditEvent(AuditEvent(
            id: 'aud-${DateTime.now().millisecondsSinceEpoch}',
            timestamp: DateTime.now(),
            actorId: actor?.id ?? 'remote_sync',
            actorName: actor?.name ?? 'Cloud Sync Engine',
            action: 'licence.remote_sync',
            resource: 'software_licence',
            decision: 'allow',
            details:
                'Software licence remotely renewed from central server until $expiresAt.',
          ));
          return true;
        }
      }
    } catch (_) {
      // Offline fallback
    } finally {
      if (client == null) httpClient.close();
    }
    return false;
  }

  Future<void> recordCloudBackupTimestamp({String? timestamp}) async {
    final ts = timestamp ?? DateTime.now().toUtc().toIso8601String();
    _softwareLicence = _softwareLicence.copyWith(lastCloudBackupAt: ts);
    await _prefs?.setString(_keyLicence, jsonEncode(_softwareLicence.toJson()));

    final actor = _activeWorker;
    await recordAuditEvent(AuditEvent(
      id: 'aud-${DateTime.now().millisecondsSinceEpoch}',
      timestamp: DateTime.now(),
      actorId: actor?.id ?? 'backup_engine',
      actorName: actor?.name ?? 'System Safeguard',
      action: 'facility.backup_cloud',
      resource: 'cloud_storage',
      decision: 'allow',
      details: 'Encrypted backup synchronized to cloud at $ts.',
    ));
  }

  Future<void> recordAuditEvent(AuditEvent event) async {
    _audits.insert(0, event);
    if (_audits.length > 100) {
      _audits.removeLast();
    }
    await _prefs?.setString(
      _keyAudits,
      jsonEncode(_audits.map((a) => a.toJson()).toList()),
    );
  }

  /// Delivery is available at every enrolled facility while this temporary
  /// rollout policy is active. HeFRA and qualification data remain metadata,
  /// not runtime access gates.
  bool canRecordDelivery(StaffMember worker) {
    return worker.isActive;
  }

  // --- DEVICE ENROLMENT & LOCAL HUB ---

  Future<EnrolledDevice> enrollDevice(
    EnrolledDevice device, {
    StaffMember? requester,
  }) async {
    final existingIdx = _enrolledDevices.indexWhere(
      (d) =>
          d.id == device.id ||
          (d.deviceFingerprint.isNotEmpty &&
              d.deviceFingerprint == device.deviceFingerprint),
    );
    if (existingIdx >= 0) {
      _enrolledDevices[existingIdx] = device;
    } else {
      _enrolledDevices.add(device);
    }
    await _prefs?.setString(
      _keyEnrolledDevices,
      jsonEncode(_enrolledDevices.map((d) => d.toJson()).toList()),
    );
    await recordAuditEvent(AuditEvent(
      id: 'aud-${DateTime.now().millisecondsSinceEpoch}',
      timestamp: DateTime.now(),
      actorId: requester?.id ?? 'system',
      actorName: requester?.name ?? 'Device Enrolment Hub',
      action: 'device.enroll',
      resource: 'device',
      decision: 'allow',
      details: 'Device "${device.displayName}" (${device.roleName}) enrolled.',
    ));
    return device;
  }

  Future<void> revokeDevice(
    String deviceId, {
    required StaffMember requester,
  }) async {
    if (!requester.isAdmin) {
      throw Exception(
          'Permission denied: Only administrators can revoke devices.');
    }
    final idx = _enrolledDevices.indexWhere((d) => d.id == deviceId);
    if (idx < 0) {
      throw Exception('Device not found: $deviceId');
    }
    final dev = _enrolledDevices[idx].copyWith(isRevoked: true);
    _enrolledDevices[idx] = dev;
    await _prefs?.setString(
      _keyEnrolledDevices,
      jsonEncode(_enrolledDevices.map((d) => d.toJson()).toList()),
    );
    await recordAuditEvent(AuditEvent(
      id: 'aud-${DateTime.now().millisecondsSinceEpoch}',
      timestamp: DateTime.now(),
      actorId: requester.id,
      actorName: requester.name,
      action: 'device.revoke',
      resource: 'device',
      decision: 'allow',
      details: 'Device "${dev.displayName}" revoked by ${requester.name}.',
    ));
  }

  // --- STAFF MEMBERSHIP REQUESTS ---

  Future<StaffMembershipRequest> submitMembershipRequest(
    StaffMembershipRequest request,
  ) async {
    if (request.applicantName.trim().isEmpty) {
      throw Exception('Applicant full name is required.');
    }
    if (request.username.trim().isEmpty) {
      throw Exception('Username is required.');
    }
    if (request.pin.trim().length != 6) {
      throw Exception('A 6-digit PIN is required.');
    }
    final existingIdx = _membershipRequests.indexWhere(
      (r) => r.username.toLowerCase() == request.username.toLowerCase(),
    );
    if (existingIdx >= 0) {
      _membershipRequests[existingIdx] = request;
    } else {
      _membershipRequests.add(request);
    }
    await _prefs?.setString(
      _keyMembershipRequests,
      jsonEncode(_membershipRequests.map((r) => r.toJson()).toList()),
    );
    await recordAuditEvent(AuditEvent(
      id: 'aud-${DateTime.now().millisecondsSinceEpoch}',
      timestamp: DateTime.now(),
      actorId: 'applicant',
      actorName: request.applicantName,
      action: 'membership.request',
      resource: 'facility',
      decision: 'allow',
      details:
          'Membership requested by ${request.applicantName} (@${request.username}) for role ${request.requestedRole}.',
    ));
    return request;
  }

  Future<StaffMember> approveMembershipRequest(
    String requestId, {
    required StaffMember reviewer,
    String? assignedRole,
    Set<String>? permissions,
  }) async {
    if (!reviewer.isAdmin) {
      throw Exception(
          'Permission denied: Only administrators can approve membership requests.');
    }
    final idx = _membershipRequests.indexWhere((r) => r.id == requestId);
    if (idx < 0) {
      throw Exception('Membership request not found: $requestId');
    }
    final req = _membershipRequests[idx];
    final role = assignedRole ?? req.requestedRole;
    final approvedReq = req.copyWith(
      status: 'approved',
      reviewedAt: DateTime.now(),
      reviewedBy: reviewer.name,
      assignedRole: role,
    );
    _membershipRequests[idx] = approvedReq;
    await _prefs?.setString(
      _keyMembershipRequests,
      jsonEncode(_membershipRequests.map((r) => r.toJson()).toList()),
    );

    final effectivePerms = permissions ??
        {
          'facility.read',
          'patient.read',
          'patient.write',
          'encounter.read',
          'encounter.write',
        };

    final newStaff = StaffMember(
      id: 'staff-${DateTime.now().millisecondsSinceEpoch}',
      name: req.applicantName,
      username: req.username,
      pin: req.pin,
      professionalRole: role,
      permissions: effectivePerms,
      isActive: true,
      isInitialAdmin: false,
    );

    await addStaffMember(newStaff, requester: reviewer);

    if (req.deviceFingerprint.isNotEmpty) {
      final enrolled = EnrolledDevice(
        id: 'dev-${DateTime.now().millisecondsSinceEpoch}',
        facilityId: _facility?.id ?? req.facilityId,
        principalId: newStaff.id,
        deviceFingerprint: req.deviceFingerprint,
        displayName: req.deviceDisplayName.isNotEmpty
            ? req.deviceDisplayName
            : '${req.applicantName}\'s Device',
        roleName: role,
        platform: 'mobile',
        enrolledAt: DateTime.now(),
        lastSeenAt: DateTime.now(),
      );
      await enrollDevice(enrolled, requester: reviewer);
    }

    return newStaff;
  }

  Future<void> rejectMembershipRequest(
    String requestId, {
    required StaffMember reviewer,
    String? reason,
  }) async {
    if (!reviewer.isAdmin) {
      throw Exception(
          'Permission denied: Only administrators can reject membership requests.');
    }
    final idx = _membershipRequests.indexWhere((r) => r.id == requestId);
    if (idx < 0) {
      throw Exception('Membership request not found: $requestId');
    }
    final req = _membershipRequests[idx];
    _membershipRequests[idx] = req.copyWith(
      status: 'rejected',
      reviewedAt: DateTime.now(),
      reviewedBy: reviewer.name,
    );
    await _prefs?.setString(
      _keyMembershipRequests,
      jsonEncode(_membershipRequests.map((r) => r.toJson()).toList()),
    );
    await recordAuditEvent(AuditEvent(
      id: 'aud-${DateTime.now().millisecondsSinceEpoch}',
      timestamp: DateTime.now(),
      actorId: reviewer.id,
      actorName: reviewer.name,
      action: 'membership.reject',
      resource: 'facility',
      decision: 'deny',
      details:
          'Membership request for ${req.applicantName} rejected by ${reviewer.name}${reason != null ? ": $reason" : ""}.',
    ));
  }

  // --- STAFF INVITATIONS ---

  Future<StaffInvitation> createStaffInvitation({
    required StaffMember requester,
    String targetRole = 'Clinical Worker',
    Set<String>? permissions,
    Duration duration = const Duration(days: 7),
  }) async {
    if (!requester.isAdmin) {
      throw Exception(
          'Permission denied: Only administrators can generate staff invitations.');
    }
    final fac = _facility;
    final fid = fac?.id ?? 'fac-default';
    final rawToken =
        'inv-${DateTime.now().millisecondsSinceEpoch}-${_staffInvitations.length + 1}';
    final domain = 'https://healthos-api.geesackey.workers.dev';
    final invUrl = '$domain/f/$fid/join?token=$rawToken';

    final effectivePerms = permissions ??
        {
          'facility.read',
          'patient.read',
          'patient.write',
          'encounter.read',
          'encounter.write',
        };

    final invitation = StaffInvitation(
      id: 'inv-${DateTime.now().millisecondsSinceEpoch}',
      facilityId: fid,
      invitationToken: rawToken,
      invitationUrl: invUrl,
      targetRole: targetRole,
      permissions: effectivePerms,
      expiresAt: DateTime.now().add(duration),
    );

    _staffInvitations.insert(0, invitation);
    await _prefs?.setString(
      _keyStaffInvitations,
      jsonEncode(_staffInvitations.map((i) => i.toJson()).toList()),
    );

    await recordAuditEvent(AuditEvent(
      id: 'aud-${DateTime.now().millisecondsSinceEpoch}',
      timestamp: DateTime.now(),
      actorId: requester.id,
      actorName: requester.name,
      action: 'staff.invite_created',
      resource: 'invitation',
      decision: 'allow',
      details:
          'Invitation created for role $targetRole (valid for ${duration.inDays} days).',
    ));

    return invitation;
  }

  StaffInvitation? validateInvitation(String token) {
    final clean = token.trim();
    for (final inv in _staffInvitations) {
      if (inv.invitationToken == clean && inv.isValid) {
        return inv;
      }
    }
    return null;
  }

  // --- HYBRID ONLINE FACILITY REGISTRATION ---

  Future<bool> registerFacilityOnline({
    String? cloudUrl,
    required StaffMember requester,
  }) async {
    if (!requester.isAdmin) {
      throw Exception(
          'Permission denied: Only administrators can register facility online.');
    }
    final current = _facility;
    if (current == null) return false;

    final targetUrl = cloudUrl ??
        'https://healthos-api.geesackey.workers.dev/f/${current.id}';
    _facility = current.copyWith(
      isCloudRegistered: true,
      cloudUrl: targetUrl,
    );
    await _prefs?.setString(_keyFacility, jsonEncode(_facility!.toJson()));

    await recordAuditEvent(AuditEvent(
      id: 'aud-${DateTime.now().millisecondsSinceEpoch}',
      timestamp: DateTime.now(),
      actorId: requester.id,
      actorName: requester.name,
      action: 'facility.cloud_register',
      resource: 'facility',
      decision: 'allow',
      details:
          'Facility registered online with Cloudflare directory at $targetUrl.',
    ));
    return true;
  }

  // --- POST-SETUP: CLOUD SYNC & OFFLINE TOKEN ---

  /// The most recent offline device-transfer token issued for this facility.
  String? get offlineToken => _prefs?.getString(_keyOfflineToken);

  /// Legacy compatibility hook. Online identity is OIDC and must never be
  /// persisted as a password in preferences.
  Future<void> setAdminCloudPassword(String password) async {
    await _prefs?.remove(_keyAdminPassword);
  }

  String? get adminCloudPassword => null;

  /// Registers the facility directory entry (identity and non-clinical
  /// metadata only; never patient data). Safe to repeat: an existing
  /// registration is reported as [FacilitySyncStatus.alreadyRegistered], and a
  /// missing connection leaves the facility fully usable, to be retried later.
  Future<FacilitySyncResult> syncFacilityToCloud({
    String? cloudUrl,
    http.Client? client,
  }) async {
    final fac = _facility;
    final admin = _staff.where((s) => s.isInitialAdmin).firstOrNull ??
        _staff.where((s) => s.isAdmin).firstOrNull;
    if (fac == null || admin == null) {
      return const FacilitySyncResult(
          FacilitySyncStatus.failed, 'No facility is set up on this device.');
    }
    final service = FacilityCloudAuthService(client: client);
    final url = cloudUrl ?? FacilityCloudAuthService.defaultCloudUrl;
    final cloudCred =
        (adminCloudPassword != null && adminCloudPassword!.isNotEmpty)
            ? adminCloudPassword!
            : admin.pin;
    try {
      var wasAlreadyRegistered = fac.isCloudRegistered;
      if (!fac.isCloudRegistered) {
        try {
          await service.setupFacility(
            serverUrl: url,
            facilityId: fac.id,
            facilityName: fac.name,
            facilityType: fac.tier.code,
            district: fac.district,
            community: fac.communityOrTown,
            adminUsername: admin.username,
            adminPin: cloudCred,
            adminDisplayName: admin.name,
            adminRole: admin.professionalRole,
          );
          await registerFacilityOnline(requester: admin);
        } on StateError catch (e) {
          final msg = e.message.toString();
          if (msg.toLowerCase().contains('already') ||
              msg.toLowerCase().contains('exists') ||
              msg.toLowerCase().contains('conflict')) {
            wasAlreadyRegistered = true;
            await registerFacilityOnline(requester: admin);
          } else {
            return FacilitySyncResult(FacilitySyncStatus.failed, msg);
          }
        }
      }

      // Sync any non-initial-admin staff accounts created locally
      for (final member in _staff) {
        if (member.id == admin.id || member.username == admin.username)
          continue;
        if (member.pin.trim().isEmpty) continue;
        try {
          await service.register(
            serverUrl: url,
            facilityId: fac.id,
            username: member.username,
            pin: member.pin.trim(),
            displayName: member.name,
            role: member.professionalRole,
            permissions: member.permissions.toList(),
          );
        } catch (_) {
          // Ignore 409 already registered for individual staff members
        }
      }

      return wasAlreadyRegistered
          ? const FacilitySyncResult(FacilitySyncStatus.alreadyRegistered,
              'Facility and staff accounts synced online.')
          : const FacilitySyncResult(FacilitySyncStatus.synced,
              'Facility details synced to the cloud.');
    } catch (_) {
      return const FacilitySyncResult(FacilitySyncStatus.pendingOffline,
          'No connection. The facility works offline and will sync when online.');
    }
  }

  /// Registers a single staff member's username and password in the cloud so
  /// they can sign in online on a new device. If offline, returns
  /// [FacilitySyncStatus.pendingOffline] while keeping the local account active.
  Future<FacilitySyncResult> syncStaffMemberToCloud(
    StaffMember member, {
    String? cloudUrl,
    http.Client? client,
  }) async {
    final fac = _facility;
    if (fac == null) {
      return const FacilitySyncResult(
          FacilitySyncStatus.failed, 'No facility is set up on this device.');
    }
    if (!fac.isCloudRegistered) {
      final facSync =
          await syncFacilityToCloud(cloudUrl: cloudUrl, client: client);
      if (!facSync.isRegistered) {
        return const FacilitySyncResult(
          FacilitySyncStatus.pendingOffline,
          'Offline — account saved locally and offline token generated. Cloud sign-in will activate once synced online.',
        );
      }
    }
    final service = FacilityCloudAuthService(client: client);
    final url = cloudUrl ?? FacilityCloudAuthService.defaultCloudUrl;
    try {
      await service.register(
        serverUrl: url,
        facilityId: fac.id,
        username: member.username,
        pin: member.pin.trim(),
        displayName: member.name,
        role: member.professionalRole,
        permissions: member.permissions.toList(),
      );
      return FacilitySyncResult(
        FacilitySyncStatus.synced,
        'Cloud login activated for @${member.username}.',
      );
    } on StateError catch (e) {
      final msg = e.message.toString();
      if (msg.toLowerCase().contains('already') ||
          msg.toLowerCase().contains('exists') ||
          msg.toLowerCase().contains('conflict')) {
        return FacilitySyncResult(
          FacilitySyncStatus.alreadyRegistered,
          'Cloud login is already active for @${member.username}.',
        );
      }
      return FacilitySyncResult(FacilitySyncStatus.failed, msg);
    } catch (_) {
      return const FacilitySyncResult(
        FacilitySyncStatus.pendingOffline,
        'Offline — account saved locally and offline token generated. Cloud sign-in will activate once synced online.',
      );
    }
  }

  /// Issues (or returns the existing) signed offline device token and keeps it
  /// on this device so further tablets can be enrolled without internet.
  Future<String?> ensureOfflineToken({
    StaffMember? worker,
    bool forceNew = false,
  }) async {
    final fac = _facility;
    final target = worker ??
        _staff.where((s) => s.isInitialAdmin).firstOrNull ??
        _staff.where((s) => s.isAdmin).firstOrNull ??
        _activeWorker;
    if (fac == null || target == null) return null;
    if (worker == null && !forceNew) {
      final existing = offlineToken;
      if (existing != null) {
        try {
          if (!OfflineDeviceTransferToken.parse(existing).isExpired()) {
            return existing;
          }
        } catch (_) {}
      }
    }
    final random = Random.secure();
    List<int> bytes(int n) => List<int>.generate(n, (_) => random.nextInt(256));
    final storedKey = _prefs?.getString(_keyFacilityKey);
    final keyBytes = storedKey != null ? base64Decode(storedKey) : bytes(32);
    await _prefs?.setString(_keyFacilityKey, base64Encode(keyBytes));
    final rawSecret = target.pin.trim().isNotEmpty
        ? target.pin.trim()
        : (adminCloudPassword ?? '000000');
    final token = OfflineDeviceTransferToken.issue(
      facilityId: fac.id,
      facilityName: fac.name,
      facilityType: fac.tier.code,
      district: fac.district,
      community: fac.communityOrTown,
      capabilities: _services.map((s) => s.name).toList(),
      workerId: target.id,
      workerName: target.name,
      workerUsername: target.username,
      workerPinHash: sha256.convert(utf8.encode(rawSecret)).toString(),
      workerRole: target.professionalRole,
      workerPermissions: target.permissions.toList(),
      facilityKeyBytes: keyBytes,
      saltBytes: bytes(16),
    );
    final exported = token.exportToken();
    if (worker == null || target.isInitialAdmin) {
      await _prefs?.setString(_keyOfflineToken, exported);
    }
    await recordAuditEvent(AuditEvent(
      id: 'aud-${DateTime.now().millisecondsSinceEpoch}',
      timestamp: DateTime.now(),
      actorId: target.id,
      actorName: target.name,
      action: 'device.offline_token_issued',
      resource: 'device',
      decision: 'allow',
      details:
          'Offline device token issued for @${target.username} (valid 30 days).',
    ));
    return exported;
  }

  /// Builds an encrypted [OfflineTokenFileBundle] for [worker] (or the active/admin
  /// staff member), encapsulating their signed token, facility configuration, and
  /// optional [storeSnapshot] data from this device.
  Future<OfflineTokenFileBundle?> buildOfflineTokenBundle({
    StaffMember? worker,
    String? recipientDeviceSecret,
    Map<String, dynamic>? storeSnapshot,
    bool forceNew = false,
  }) async {
    final fac = _facility;
    final targetWorker = worker ??
        _activeWorker ??
        _staff.where((s) => s.isInitialAdmin).firstOrNull ??
        _staff.where((s) => s.isAdmin).firstOrNull;
    if (fac == null || targetWorker == null) return null;

    final rawToken = await ensureOfflineToken(
      worker: targetWorker,
      forceNew: forceNew || worker != null,
    );
    if (rawToken == null) return null;

    final rawPass = recipientDeviceSecret ??
        (targetWorker.pin.trim().length >= 12
            ? targetWorker.pin.trim()
            : adminCloudPassword);
    if (rawPass == null || rawPass.trim().length < 12) {
      throw StateError(
        'A recipient device secret of at least 12 characters is required before exporting an entitlement.',
      );
    }
    final passHash = sha256.convert(utf8.encode(rawPass.trim())).toString();

    return OfflineTokenFileBundle(
      deviceToken: rawToken,
      facilityId: fac.id,
      facilityCode: fac.displayFacilityCode,
      facilityName: fac.name,
      username: targetWorker.username,
      recipientDeviceSecret: rawPass.trim(),
      passwordHash: passHash,
      facilityJson: fac.toJson(),
      staffJson: targetWorker.toJson(),
      // Staff entitlements must not carry clinical-store snapshots.
      createdAt: DateTime.now().toUtc(),
    );
  }

  /// Generates and automatically downloads the encrypted `.healthos` offline token
  /// file to the user's device.
  Future<OfflineTokenFileBundle?> autoDownloadOfflineTokenFile({
    StaffMember? worker,
    String? recipientDeviceSecret,
    Map<String, dynamic>? storeSnapshot,
    bool forceNew = false,
  }) async {
    final bundle = await buildOfflineTokenBundle(
      worker: worker,
      recipientDeviceSecret: recipientDeviceSecret,
      storeSnapshot: storeSnapshot,
      forceNew: forceNew,
    );
    if (bundle == null) return null;
    await OfflineTokenFileHelper.downloadBundle(bundle);
    return bundle;
  }

  /// Probes the embedded local LAN Hub node (active in the Windows `.exe` or
  /// dedicated local hub server) and registers the facility identity so the
  /// local node address (`http://<LAN-IP>:8443`) and pairing code are
  /// displayed immediately after installation and setup.
  Future<String> activateLocalHubNode({http.Client? client}) async {
    final fac = _facility;
    if (fac == null) return 'http://192.168.1.10:8443';

    final httpClient = client ?? http.Client();
    String resolvedEndpoint = fac.displayHubAddress;
    try {
      // A hosted PWA must not probe localhost: browsers report the failed
      // cross-origin request noisily and it makes an optional LAN feature look
      // like a startup failure. Native apps and a PWA served by the local hub
      // may still probe their same-machine endpoint.
      final candidates = <Uri>[
        if (!kIsWeb) Uri.parse('http://127.0.0.1:8443/api/lan-node/info'),
        if (Uri.base.scheme.startsWith('http') &&
            (Uri.base.host == '127.0.0.1' || Uri.base.host == 'localhost'))
          Uri.base.replace(path: '/api/lan-node/info', query: ''),
      ];
      for (final uri in candidates) {
        try {
          final res = await httpClient
              .get(uri)
              .timeout(const Duration(milliseconds: 500));
          if (res.statusCode == 200) {
            final data = jsonDecode(res.body) as Map<String, dynamic>;
            final primary = data['primaryNodeUrl'] as String?;
            if (primary != null && primary.trim().isNotEmpty) {
              resolvedEndpoint = primary.trim();
            }
            // Register this facility with the local LAN hub node
            final regUri = uri.replace(path: '/api/lan-node/register-facility');
            await httpClient
                .post(
                  regUri,
                  headers: {'content-type': 'application/json'},
                  body: jsonEncode({
                    'facilityId': fac.id,
                    'facilityCode': fac.displayFacilityCode,
                    'facilityName': fac.name,
                    'facilityType': fac.tier.code,
                    'district': fac.district,
                    'community': fac.communityOrTown,
                    'pairingCode': fac.displayPairingCode,
                  }),
                )
                .timeout(const Duration(milliseconds: 500));
            break;
          }
        } catch (_) {}
      }
    } finally {
      if (client == null) httpClient.close();
    }

    if (fac.hubAddress != resolvedEndpoint) {
      _facility = fac.copyWith(hubAddress: resolvedEndpoint);
      await _prefs?.setString(_keyFacility, jsonEncode(_facility!.toJson()));
    }
    return resolvedEndpoint;
  }
}
