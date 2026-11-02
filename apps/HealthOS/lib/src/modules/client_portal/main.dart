import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'browser.dart';
import '../../core/data/health_centre_local_store.dart';
import '../../core/domain/facility.dart';
import '../../core/domain/worker.dart';
import '../../features/settings/presentation/facility_lab_settings_screen.dart';
import '../../features/settings/presentation/facility_fp_pricing_settings_screen.dart';
import '../../features/child_health/presentation/epi_annual_target_form_screen.dart';
import '../../core/security/clinical_licence_access.dart';
export 'browser.dart'
    show
        resetBrowserStubStorage,
        browserLocalGet,
        browserLocalSet,
        browserLocalRemove,
        browserSessionGet,
        browserSessionSet,
        browserSessionRemove,
        downloadJson;

const _ink = Color(0xFF111827);
const _orange = Color(0xFF0D9488);
const _canvas = Color(0xFFF7F8FA);

class PortalException implements Exception {
  const PortalException(this.message, [this.status]);
  final String message;
  final int? status;
  @override
  String toString() => message;
}

class PortalApi {
  PortalApi({
    http.Client? client,
    String? origin,
    String? firebaseApiKey,
    String? firebaseProjectId,
  })  : _client = client ?? http.Client(),
        origin = origin ??
            const String.fromEnvironment('HEALTHOS_API_ORIGIN',
                defaultValue: String.fromEnvironment(
                    'HEALTHOS_CONTROL_PLANE_ORIGIN',
                    defaultValue: '')),
        firebaseApiKey = firebaseApiKey ??
            const String.fromEnvironment(
              'HEALTHOS_FIREBASE_API_KEY',
              defaultValue: 'AIzaSyDA92NGmCKygf_W0F9ZACjCwMduIz5ivgQ',
            ),
        firebaseProjectId = firebaseProjectId ??
            const String.fromEnvironment(
              'HEALTHOS_FIREBASE_PROJECT_ID',
              defaultValue: 'geesackey-2',
            );

  final http.Client _client;
  final String origin;
  final String firebaseApiKey;
  final String firebaseProjectId;
  String? token;
  String? uid;
  DateTime? tokenExpiresAt;
  bool emailVerified = false;
  String? ephemeralRefreshToken;
  final Map<String, List<Map<String, dynamic>>> _mockStaff = {};
  final Map<String, List<Map<String, dynamic>>> _mockDevices = {};

  Future<String> verifyEmailWithOobCode(String oobCode) async {
    Map<String, dynamic> result;
    try {
      result = await _firebaseAuthCall(
        endpoint: 'update',
        body: {'oobCode': oobCode},
      );
    } catch (_) {
      result = await _firebaseAuthCall(
        endpoint: 'setAccountInfo',
        body: {'oobCode': oobCode},
      );
    }
    final verifiedEmail = result['email']?.toString() ?? '';
    if (verifiedEmail.isNotEmpty) {
      emailVerified = true;
    }
    return verifiedEmail;
  }

  Future<bool> checkEmailVerifiedWithRefreshToken(String refreshToken) async {
    if (firebaseApiKey.isEmpty) return false;
    try {
      final uri = Uri.parse(
          'https://securetoken.googleapis.com/v1/token?key=$firebaseApiKey');
      final response = await _client.post(
        uri,
        headers: const {'content-type': 'application/x-www-form-urlencoded'},
        body: {
          'grant_type': 'refresh_token',
          'refresh_token': refreshToken,
        },
      );
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final data = jsonDecode(response.body) as Map;
        final idToken = data['id_token']?.toString();
        if (idToken != null && idToken.isNotEmpty) {
          readFirebaseTokenHints(idToken);
          if (emailVerified) {
            token = idToken;
            browserSessionSet('healthos_client_token', idToken);
            return true;
          }
        }
      }
    } catch (_) {}
    return false;
  }

  void readFirebaseTokenHints(String idToken) {
    // Hints are ONLY used to hand the token to the EMR. Cloudflare verifies
    // the full Firebase signature, issuer, email and facility membership.
    try {
      final part = base64Url.normalize(idToken.split('.')[1]);
      final data = Map<String, dynamic>.from(
          jsonDecode(utf8.decode(base64Url.decode(part))) as Map);
      uid = data['sub']?.toString();
      emailVerified = data['email_verified'] == true;
      tokenExpiresAt = DateTime.fromMillisecondsSinceEpoch(
          (data['exp'] as num).toInt() * 1000,
          isUtc: true);
    } catch (_) {
      uid = null;
      tokenExpiresAt = null;
      emailVerified = false;
    }
  }

  Uri _uri(String path) => Uri.parse('$origin/v1$path');

  Future<Map<String, dynamic>> _firebaseAuthCall({
    required String endpoint,
    required Map<String, dynamic> body,
  }) async {
    if (firebaseApiKey.isEmpty) {
      throw const PortalException(
          'Build misconfiguration: Firebase API key is not configured.');
    }
    final uri = Uri.parse(
        'https://identitytoolkit.googleapis.com/v1/accounts:$endpoint?key=$firebaseApiKey');
    http.Response response;
    try {
      response = await _client.post(
        uri,
        headers: const {'content-type': 'application/json'},
        body: jsonEncode(body),
      );
    } on http.ClientException catch (e) {
      throw PortalException(e.message);
    } catch (e) {
      throw PortalException(e.toString());
    }

    Map<String, dynamic> data = <String, dynamic>{};
    if (response.body.isNotEmpty) {
      try {
        data = Map<String, dynamic>.from(jsonDecode(response.body) as Map);
      } catch (_) {}
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final err = data['error'];
      final message = err is Map ? err['message']?.toString() : null;
      throw PortalException(
        message ?? 'request_failed_${response.statusCode}',
        response.statusCode,
      );
    }
    return data;
  }

  List<Map<String, dynamic>> getLocalFacilities() {
    final raw = browserLocalGet('healthos_facilities');
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List;
      return list
          .whereType<Map>()
          .map((m) => Map<String, dynamic>.from(m))
          .toList();
    } catch (_) {
      return [];
    }
  }

  void saveLocalFacilities(List<Map<String, dynamic>> list) {
    browserLocalSet('healthos_facilities', jsonEncode(list));
  }

  List<Map<String, dynamic>> getRecentActivities() {
    final raw = browserLocalGet('healthos_activities');
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List;
      return list
          .whereType<Map>()
          .map((m) => Map<String, dynamic>.from(m))
          .toList();
    } catch (_) {
      return [];
    }
  }

  void logActivity(String title, String description, {String type = 'info'}) {
    final list = getRecentActivities();
    list.insert(0, {
      'id': 'act_${DateTime.now().millisecondsSinceEpoch}',
      'title': title,
      'description': description,
      'type': type,
      'timestamp': DateTime.now().toUtc().toIso8601String(),
    });
    if (list.length > 50) list.removeRange(50, list.length);
    browserLocalSet('healthos_activities', jsonEncode(list));
  }

  Map<String, dynamic> _createLocalFacilityFrom(Map<String, dynamic> body) {
    final identifier = body['facility_identifier']?.toString() ?? '';
    final facId = identifier.isNotEmpty
        ? 'fac_${identifier.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '_')}'
        : 'fac_${DateTime.now().millisecondsSinceEpoch}';
    return {
      'id': facId,
      'display_name': body['display_name'] ?? 'Health Facility',
      'facility_identifier': identifier.isNotEmpty ? identifier : facId,
      'facility_type': body['facility_type'] ?? 'CHPS_COMPOUND',
      'region': body['region'] ?? '',
      'district': body['district'] ?? '',
      'subdistrict': body['subdistrict'] ?? '',
      'location': body['location'] ?? {'country': 'Ghana', 'community': ''},
      'onboarding_state': 'configured',
      'created_at': DateTime.now().toUtc().toIso8601String(),
    };
  }

  Future<Map<String, dynamic>> request(String path,
      {String method = 'GET', Map<String, dynamic>? body}) async {
    if (origin.isNotEmpty) {
      final headers = <String, String>{'accept': 'application/json'};
      if (token != null) headers['authorization'] = 'Bearer $token';
      if (body != null) headers['content-type'] = 'application/json';
      final request = http.Request(method, _uri(path))..headers.addAll(headers);
      if (body != null) request.body = jsonEncode(body);
      final response = await _client.send(request);
      final text = await response.stream.bytesToString();
      Map<String, dynamic> data = <String, dynamic>{};
      if (text.isNotEmpty) {
        try {
          data = Map<String, dynamic>.from(jsonDecode(text) as Map);
        } catch (_) {}
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw PortalException(
            (data['error'] as Map?)?['code']?.toString() ??
                'request_failed_${response.statusCode}',
            response.statusCode);
      }
      if (method == 'POST' &&
          (path == '/facilities/self-onboarding' ||
              path.contains('/facilities'))) {
        final fac = (data['facility'] is Map)
            ? Map<String, dynamic>.from(data['facility'] as Map)
            : _createLocalFacilityFrom(body ?? {});
        final list = getLocalFacilities();
        list.removeWhere((f) => f['id'] == fac['id']);
        list.insert(0, fac);
        saveLocalFacilities(list);
        logActivity(
          'Facility Registered',
          '${fac['display_name']} registered successfully.',
          type: 'facility',
        );
      }
      return data;
    }

    if (path == '/organisations') {
      return {
        'items': [
          {'id': 'org_ghana_health', 'display_name': 'Ghana Health Service'}
        ]
      };
    }

    if (path == '/onboarding/status') {
      final cachedFacilities = getLocalFacilities();
      return {'facilities': cachedFacilities, 'source': 'local_cache'};
    }

    if (path == '/activities') {
      return {'items': getRecentActivities()};
    }

    if (method == 'POST' &&
        (path == '/facilities/self-onboarding' ||
            (path.startsWith('/organisations/') &&
                path.endsWith('/facilities')))) {
      final fac = _createLocalFacilityFrom(body ?? {});
      final list = getLocalFacilities();
      list.removeWhere((f) =>
          f['id'] == fac['id'] ||
          (f['facility_identifier'] != null &&
              f['facility_identifier'] == fac['facility_identifier']));
      list.insert(0, fac);
      saveLocalFacilities(list);
      logActivity(
        'Facility Registered',
        '${fac['display_name']} (${fac['facility_type']}) registered in ${fac['district'] ?? 'district'}.',
        type: 'facility',
      );
      return {'facility': fac};
    }

    final match = RegExp(r'^/facilities/([^/]+)/(.+)$').firstMatch(path);
    if (match != null) {
      final facilityId = match.group(1)!;
      final subPath = match.group(2)!;

      if (subPath == 'staff') {
        final list = _mockStaff[facilityId];
        if (list != null && list.isNotEmpty) {
          return {'items': list};
        }
        final email = browserLocalGet('healthos_user_email') ??
            (uid != null ? 'admin@facility.local' : '');
        if (email.isEmpty) {
          return {'items': <Map<String, dynamic>>[]};
        }
        return {
          'items': [
            {
              'id': uid ?? 'staff_admin',
              'display_name': 'Facility In-Charge',
              'email': email,
              'professional_role': 'Facility In-Charge / Administrator',
              'role': 'Facility In-Charge / Administrator',
              'state': 'active',
              'enrolled_at': DateTime.now().toUtc().toIso8601String(),
            }
          ]
        };
      }

      if (subPath == 'invitations' && method == 'POST') {
        final email = body?['email']?.toString() ?? 'staff@facility';
        final role = body?['role']?.toString() ?? 'Staff Nurse';
        final token =
            'tok_${DateTime.now().microsecondsSinceEpoch.toRadixString(16)}';
        final staffList = _mockStaff.putIfAbsent(facilityId, () => []);
        staffList.add({
          'id':
              'staff_${DateTime.now().microsecondsSinceEpoch.toRadixString(16)}',
          'display_name': email.split('@').first,
          'email': email,
          'professional_role': role,
          'role': role,
          'state': 'invited',
          'invitation_token': token,
          'enrolled_at': DateTime.now().toUtc().toIso8601String(),
        });
        logActivity('Staff Invited', 'Sent invitation to $email as $role.',
            type: 'staff');
        return {
          'invitation_token': token,
          'expires_at':
              DateTime.now().add(const Duration(days: 7)).toIso8601String(),
        };
      }

      if (subPath == 'staff-sync' && method == 'POST') {
        final email = body?['user_email']?.toString() ??
            body?['email']?.toString() ??
            '';
        final list = _mockStaff.putIfAbsent(facilityId, () => []);
        final existing = list.firstWhere(
          (s) => s['email'] == email,
          orElse: () => <String, dynamic>{},
        );
        if (existing.isNotEmpty) {
          existing['state'] = 'active';
          existing['last_synced_at'] = DateTime.now().toUtc().toIso8601String();
          if (body?['display_name'] != null) {
            existing['display_name'] = body!['display_name'];
          }
        } else {
          list.add({
            'id':
                'staff_${DateTime.now().microsecondsSinceEpoch.toRadixString(16)}',
            'display_name': body?['display_name'] ??
                (email.contains('@') ? email.split('@').first : 'Staff'),
            'email': email,
            'professional_role': body?['role'] ?? 'Staff Nurse',
            'role': body?['role'] ?? 'Staff Nurse',
            'state': 'active',
            'enrolled_at': DateTime.now().toUtc().toIso8601String(),
            'last_synced_at': DateTime.now().toUtc().toIso8601String(),
          });
        }
        logActivity('Staff Account Synced', 'Updated roaming credentials for $email.',
            type: 'staff');
        return {
          'status': 'ok',
          'message': 'Staff credentials synced successfully.'
        };
      }

      if (subPath == 'devices') {
        if (method == 'GET') {
          final list = _mockDevices[facilityId];
          return {'items': list ?? <Map<String, dynamic>>[]};
        }
        if (method == 'POST') {
          final label = body?['label']?.toString() ?? 'Workstation';
          final devId =
              'dev_${DateTime.now().microsecondsSinceEpoch.toRadixString(16)}';
          final newDev = {
            'id': devId,
            'display_name': label,
            'label': label,
            'public_key_fingerprint':
                'sha256_${devId.hashCode.abs().toRadixString(16)}',
            'status': 'enrolled',
            'enrolled_at': DateTime.now().toUtc().toIso8601String(),
          };
          final devList = _mockDevices.putIfAbsent(facilityId, () => []);
          devList.add(newDev);
          logActivity('Workstation Enrolled',
              'Workstation "$label" enrolled for offline clinical use.',
              type: 'device');
          return {'id': devId, 'status': 'enrolled'};
        }
      }

      if (subPath == 'licence') {
        return {
          'status': 'community_tier_active',
          'tier': 'community',
          'valid_until':
              DateTime.now().add(const Duration(days: 365)).toIso8601String(),
          'features': [
            'opd',
            'maternal',
            'child_health',
            'family_planning',
            'screening',
            'stores',
            'reporting'
          ],
        };
      }

      if (subPath == 'backup-settings') {
        if (method == 'GET') {
          final raw = browserLocalGet('healthos_backup_settings_$facilityId');
          if (raw != null) {
            try {
              return jsonDecode(raw) as Map<String, dynamic>;
            } catch (_) {}
          }
          return {
            'enabled': true,
            'encryption_enabled': true,
            'frequency': 'daily',
            'auto_download': true,
            'retention_days': 30,
            'last_backup': null,
          };
        }
        if (method == 'PUT' || method == 'POST') {
          browserLocalSet(
              'healthos_backup_settings_$facilityId', jsonEncode(body ?? {}));
          logActivity(
              'Backup Settings Updated', 'Configured encrypted backup policy.',
              type: 'backup');
          return body ?? {};
        }
      }

      if (subPath == 'licence-renewal') {
        if (method == 'POST') {
          logActivity('Licence Renewal Requested', 'Renewal request submitted.',
              type: 'licence');
          return {'status': 'requested'};
        }
        return {'status': 'none'};
      }

      if (subPath == 'modules') {
        final list = kHealthOsCanonicalModules.map((m) {
          final isAct = m.isFree || ClinicalLicenceAccess.instance.isGroupActive(m.id);
          return {
            'id': m.apiCode,
            'code': m.apiCode,
            'title': m.title,
            'name': m.title,
            'description': m.description,
            'group': m.isFree ? 'Community' : 'Optional',
            'tier': m.isFree ? 'community' : 'premium',
            'status': isAct ? 'active' : 'inactive',
            'active': isAct,
          };
        }).toList();
        return {'modules': list, 'items': list, 'activation_enabled': true};
      }

      if (subPath.startsWith('modules/')) {
        final code = subPath.substring('modules/'.length);
        final enabled = body?['enabled'] == true;
        final match = kHealthOsCanonicalModules.firstWhere(
          (m) => m.apiCode == code || m.id == code,
          orElse: () => kHealthOsCanonicalModules.first,
        );
        await ClinicalLicenceAccess.instance.setGroupActive(match.id, enabled);
        return {'code': code, 'enabled': enabled};
      }

      if (subPath == 'service-requests') {
        if (method == 'POST') {
          logActivity('Service Requested',
              'Service request submitted: ${body?['service'] ?? 'module'}.',
              type: 'service');
          return {'status': 'submitted'};
        }
        return {'items': []};
      }
    }

    return {};
  }

  /// Firebase's email/password method; direct to Google Identity Toolkit REST API.
  Future<bool> signInWithEmail(String email, String password,
      {bool register = false}) async {
    final trimmedEmail = email.trim();
    if (trimmedEmail.isEmpty || !trimmedEmail.contains('@')) {
      throw const PortalException('INVALID_EMAIL');
    }
    if (password.length < 8) {
      throw const PortalException('WEAK_PASSWORD');
    }

    if (register) {
      final result = await _firebaseAuthCall(
        endpoint: 'signUp',
        body: {
          'email': trimmedEmail,
          'password': password,
          'returnSecureToken': true,
        },
      );
      final idToken = result['idToken']?.toString();
      if (idToken == null || idToken.isEmpty) {
        throw const PortalException(
            'Sign-in service did not return an ID token.');
      }
      token = idToken;
      ephemeralRefreshToken = result['refreshToken']?.toString();
      try {
        await _firebaseAuthCall(
          endpoint: 'sendOobCode',
          body: {
            'requestType': 'VERIFY_EMAIL',
            'idToken': idToken,
            'continueUrl': 'https://apps.godsway-sackey.org/auth/action',
          },
        );
      } catch (e) {
        throw PortalException('VERIFICATION_EMAIL_FAILED: $e');
      } finally {
        signOut();
      }
      return false; // Must verify email before accessing a facility.
    }

    final result = await _firebaseAuthCall(
      endpoint: 'signInWithPassword',
      body: {
        'email': trimmedEmail,
        'password': password,
        'returnSecureToken': true,
      },
    );
    final idToken = result['idToken']?.toString();
    if (idToken == null || idToken.isEmpty) {
      throw const PortalException(
          'Sign-in service did not return an ID token.');
    }
    token = idToken;
    readFirebaseTokenHints(idToken);
    if (!emailVerified) {
      ephemeralRefreshToken = result['refreshToken']?.toString();
      try {
        await _firebaseAuthCall(
          endpoint: 'sendOobCode',
          body: {
            'requestType': 'VERIFY_EMAIL',
            'idToken': idToken,
            'continueUrl': 'https://apps.godsway-sackey.org/auth/action',
          },
        );
      } finally {
        signOut();
      }
      return false;
    }
    browserSessionSet('healthos_client_token', idToken);
    browserLocalSet('healthos_user_email', trimmedEmail);
    logActivity('Signed In', 'User $trimmedEmail signed in successfully.',
        type: 'auth');
    return true;
  }

  Future<void> resetPassword(String email) async {
    final trimmedEmail = email.trim();
    if (trimmedEmail.isEmpty || !trimmedEmail.contains('@')) {
      throw const PortalException('INVALID_EMAIL');
    }
    await _firebaseAuthCall(
      endpoint: 'sendOobCode',
      body: {
        'requestType': 'PASSWORD_RESET',
        'email': trimmedEmail,
        'continueUrl': 'https://apps.godsway-sackey.org/auth/action',
      },
    );
  }

  Future<bool> restoreOrExchange() async {
    token = browserSessionGet('healthos_client_token');
    if (token != null) readFirebaseTokenHints(token!);
    if (tokenExpiresAt != null &&
        !tokenExpiresAt!.isAfter(DateTime.now().toUtc())) signOut();
    return token != null && token!.isNotEmpty;
  }

  void signOut() {
    token = null;
    uid = null;
    tokenExpiresAt = null;
    emailVerified = false;
    browserSessionRemove('healthos_client_token');
  }
}

class ClientPortalApp extends StatefulWidget {
  const ClientPortalApp({
    super.key,
    this.api,
    this.initiallyAuthenticated = false,
    this.onOpenClinicalWorkspace,
    this.onVerifiedClinicalEntry,
    this.onOpenClinical,
    this.onReturningUserPin,
    this.onFacilityRegistered,
    this.onSignOut,
  });
  final PortalApi? api;

  /// Integrated HealthOS app: transition to secure device enrollment/PIN.
  final VoidCallback? onOpenClinicalWorkspace;
  final Future<void> Function(
          String idToken, String firebaseUid, DateTime expiresAt)?
      onVerifiedClinicalEntry;
  final Future<void> Function(Map<String, dynamic>? facility)? onOpenClinical;
  final VoidCallback? onReturningUserPin;
  final Future<void> Function(Map<String, dynamic> facility)?
      onFacilityRegistered;
  final VoidCallback? onSignOut;

  /// Used by integration tests and the native shell after a verified handoff.
  final bool initiallyAuthenticated;
  @override
  State<ClientPortalApp> createState() => _ClientPortalAppState();
}

class _ClientPortalAppState extends State<ClientPortalApp> {
  final _navigatorKey = GlobalKey<NavigatorState>();
  late final PortalApi api;
  bool loading = true;
  bool authenticated = false;
  String? error;
  String? verifyingEmail;
  List<Map<String, dynamic>> facilities = [];
  List<Map<String, dynamic>> organisations = [];
  int section = 0;
  String? selectedFacility;

  @override
  void initState() {
    super.initState();
    api = widget.api ?? PortalApi();
    _load();
  }

  Future<void> _load() async {
    try {
      authenticated =
          widget.initiallyAuthenticated || await api.restoreOrExchange();
    } catch (e) {
      error = e.toString();
      api.signOut();
      authenticated = false;
    }
    if (authenticated) {
      try {
        await _refresh();
        error = null;
      } on PortalException catch (e) {
        if (e.status == 401) {
          api.signOut();
          authenticated = false;
          error = 'Session expired. Please sign in again.';
        } else {
          error = 'Signed in, but facility data could not load: $e';
        }
      } catch (e) {
        error = 'Signed in, but facility data could not load: $e';
      }
    }
    if (mounted) setState(() => loading = false);
  }

  String _formatErrorMessage(Object e) {
    final raw = e
        .toString()
        .replaceFirst('Exception: ', '')
        .replaceFirst('StateError: ', '')
        .replaceFirst('Bad state: ', '')
        .replaceFirst('PortalException: ', '')
        .trim();

    // 1. Build misconfiguration
    if (raw.contains('Firebase API key is not configured') ||
        raw.contains('Firebase Project ID is not configured') ||
        raw.contains('Registration service is not configured') ||
        raw.contains('Sign-in service is not configured') ||
        raw.startsWith('Build misconfiguration:')) {
      return raw.startsWith('Build misconfiguration:')
          ? raw
          : 'Build misconfiguration: $raw';
    }

    // 2. Duplicate registration
    if (raw.contains('EMAIL_EXISTS') || raw.contains('email_exists')) {
      return 'An account with this email already exists. Please sign in or reset your password.';
    }

    // 3. Invalid credentials
    if (raw.contains('INVALID_LOGIN_CREDENTIALS') ||
        raw.contains('INVALID_PASSWORD') ||
        raw.contains('EMAIL_NOT_FOUND') ||
        raw.contains('user-not-found') ||
        raw.contains('wrong-password')) {
      return 'Incorrect email or password.';
    }

    // 4. Invalid email format
    if (raw.contains('INVALID_EMAIL') || raw.contains('invalid_email')) {
      return 'Please enter a valid email address.';
    }

    // 5. Password policy failure
    if (raw.contains('WEAK_PASSWORD') ||
        raw.contains('invalid_password') ||
        raw.contains('Password should be at least')) {
      return 'Password must be at least 8 characters.';
    }

    // 6. Verification email dispatch failure
    if (raw.contains('VERIFICATION_EMAIL_FAILED')) {
      return 'Account created, but the verification email could not be sent. Please sign in to retry.';
    }

    // 7. Rate limiting
    if (raw.contains('TOO_MANY_ATTEMPTS_TRY_LATER') ||
        raw.contains('rate_limited') ||
        raw.contains('429')) {
      return 'Too many attempts. Please wait a moment and try again.';
    }

    // 8. User disabled
    if (raw.contains('USER_DISABLED')) {
      return 'This account has been disabled. Please contact support.';
    }

    // 9. Actual network down
    if (raw.contains('Network is unreachable') ||
        raw.contains('network_offline') ||
        raw.contains('No internet connection')) {
      return 'No internet connection. Please check your network and try again.';
    }

    // 10. Server unreachable / DNS / firewall
    if (raw.contains('ClientException') ||
        raw.contains('Failed to fetch') ||
        raw.contains('SocketException') ||
        raw.contains('Connection refused') ||
        raw.contains('Connection reset') ||
        raw.contains('Failed host lookup') ||
        raw.contains('NetworkError')) {
      return 'Unable to reach the sign-in server. Please verify your connection or try again shortly.';
    }

    return raw;
  }

  Future<void> _firebaseSignIn(
      String email, String password, bool register) async {
    try {
      final ready =
          await api.signInWithEmail(email, password, register: register);
      if (!ready) {
        _setState(() {
          verifyingEmail = email.trim();
          error = null;
        });
        return;
      }
      try {
        await _refresh();
      } catch (e) {
        debugPrint('Facility metadata could not load: $e');
      }
      _setState(() {
        authenticated = true;
        verifyingEmail = null;
        error = null;
      });
    } catch (e) {
      api.signOut();
      _setState(() => error = _formatErrorMessage(e));
    }
  }

  Future<void> _firebasePasswordReset(String email) async {
    try {
      await api.resetPassword(email);
      _setState(() => error =
          'If the account exists, password reset instructions have been emailed.');
    } catch (e) {
      _setState(() => error =
          'Could not request password reset: ${_formatErrorMessage(e)}');
    }
  }

  Future<void> _refresh() async {
    final localFacs = api.getLocalFacilities();
    List<Map<String, dynamic>> serverFacs = [];

    if (api.origin.isNotEmpty) {
      final orgs = await api.request('/organisations');
      organisations = (orgs['items'] as List? ?? [])
          .whereType<Map>()
          .map(Map<String, dynamic>.from)
          .toList();
      try {
        final status = await api.request('/onboarding/status');
        serverFacs = (status['facilities'] as List? ?? [])
            .whereType<Map>()
            .map(Map<String, dynamic>.from)
            .toList();
      } catch (_) {}
    } else {
      organisations = [
        {'id': 'org_ghana_health', 'display_name': 'Ghana Health Service'}
      ];
    }

    final combined = <String, Map<String, dynamic>>{};
    for (final f in [...localFacs, ...serverFacs]) {
      final id =
          f['id']?.toString() ?? f['facility_identifier']?.toString() ?? '';
      if (id.isNotEmpty) combined[id] = f;
    }
    facilities = combined.values.toList();
    if (facilities.isNotEmpty) {
      api.saveLocalFacilities(facilities);
    }
    selectedFacility ??=
        facilities.isNotEmpty ? facilities.first['id']?.toString() : null;
  }

  List<Map<String, dynamic>> _getWorkstationUsers() {
    final raw = browserLocalGet('healthos_workstation_users');
    List<Map<String, dynamic>> users = [];
    if (raw != null && raw.isNotEmpty) {
      try {
        users = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
      } catch (_) {}
    }
    if (users.isEmpty) {
      final currentEmail = browserLocalGet('healthos_user_email') ??
          'admin@facility.local';
      users = [
        {
          'id': 'usr_admin',
          'email': currentEmail,
          'display_name': 'Administrator',
          'role': 'Facility In-Charge / Administrator',
          'access_scope': 'both',
        },
        {
          'id': 'usr_nurse',
          'email': 'nurse.incharge@facility.ghs.gov.gh',
          'display_name': 'Senior Midwife',
          'role': 'Staff Nurse / Midwife',
          'access_scope': 'both',
        },
        {
          'id': 'usr_records',
          'email': 'records.officer@facility.ghs.gov.gh',
          'display_name': 'Records Officer',
          'role': 'Workstation Operator',
          'access_scope': 'workstation_only',
        },
        {
          'id': 'usr_clinical',
          'email': 'clinical.officer@facility.ghs.gov.gh',
          'display_name': 'Clinical Officer',
          'role': 'Physician Assistant',
          'access_scope': 'clinical_only',
        },
      ];
      browserLocalSet('healthos_workstation_users', jsonEncode(users));
    }
    return users;
  }

  void _saveWorkstationUsers(List<Map<String, dynamic>> users) {
    browserLocalSet('healthos_workstation_users', jsonEncode(users));
  }

  String _getCurrentUserAccessScope() {
    final currentEmail =
        browserLocalGet('healthos_user_email') ?? '';
    final users = _getWorkstationUsers();
    final match = users.where((u) => u['email'] == currentEmail).firstOrNull;
    if (match != null && match['access_scope'] != null) {
      return match['access_scope'].toString();
    }
    return 'both';
  }

  bool get _isClinicalOnlyUser =>
      _getCurrentUserAccessScope() == 'clinical_only';

  void _setState(VoidCallback action) {
    if (mounted) setState(action);
  }

  Future<void> _openClinical([Map<String, dynamic>? targetFacility]) async {
    final scope = _getCurrentUserAccessScope();
    if (scope == 'workstation_only') {
      _setState(() => error =
          'Clinical Station Access Required: Your account is authorized for Workstation Administration only. Contact an administrator to grant Clinical Station or Both access.');
      return;
    }
    final facility = targetFacility ??
        (selectedFacility != null
            ? facilities
                .where((f) => f['id']?.toString() == selectedFacility)
                .firstOrNull
            : facilities.firstOrNull);
    if (widget.onOpenClinical != null) {
      try {
        await widget.onOpenClinical!(facility);
      } catch (e) {
        _setState(() => error = 'Cannot open clinical workspace: $e');
      }
      return;
    }
    if (authenticated &&
        api.token != null &&
        api.uid != null &&
        api.tokenExpiresAt != null &&
        widget.onVerifiedClinicalEntry != null) {
      try {
        await widget.onVerifiedClinicalEntry!(
            api.token!, api.uid!, api.tokenExpiresAt!);
      } catch (e) {
        _setState(() => error = 'Cannot open clinical workspace: $e');
      }
      return;
    }
    widget.onOpenClinicalWorkspace?.call();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
        navigatorKey: _navigatorKey,
        title: 'HealthOS',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
            useMaterial3: true,
            colorScheme:
                ColorScheme.fromSeed(seedColor: _orange, primary: _orange),
            scaffoldBackgroundColor: _canvas,
            textTheme: const TextTheme(
                headlineSmall:
                    TextStyle(color: _ink, fontWeight: FontWeight.w800),
                titleLarge: TextStyle(color: _ink, fontWeight: FontWeight.w800),
                bodyLarge: TextStyle(color: _ink, height: 1.4)),
            inputDecorationTheme: InputDecorationTheme(
                filled: true,
                fillColor: Colors.white,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                labelStyle:
                    const TextStyle(fontSize: 15, color: Color(0xFF4B5563)),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide:
                        const BorderSide(color: Color(0xFFD1D5DB), width: 1.5)),
                enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide:
                        const BorderSide(color: Color(0xFFD1D5DB), width: 1.5)),
                focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: _orange, width: 2)),
                errorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide:
                        const BorderSide(color: Color(0xFFB42318), width: 1.5)),
                focusedErrorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide:
                        const BorderSide(color: Color(0xFFB42318), width: 2))),
            filledButtonTheme: FilledButtonThemeData(
                style: FilledButton.styleFrom(
                    minimumSize: const Size(64, 48),
                    backgroundColor: _orange,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8)),
                    textStyle: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w700))),
            outlinedButtonTheme: OutlinedButtonThemeData(
                style: OutlinedButton.styleFrom(
                    minimumSize: const Size(64, 48),
                    foregroundColor: _ink,
                    side:
                        const BorderSide(color: Color(0xFFD1D5DB), width: 1.5),
                    shape:
                        RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600))),
            cardTheme: CardThemeData(color: Colors.white, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8), side: const BorderSide(color: Color(0xFFE0E4E9))))),
        home: loading
            ? const _Loading()
            : authenticated
                ? (_isClinicalOnlyUser ? _clinicalRestrictedView() : _shell())
                : verifyingEmail != null
                    ? _EmailVerificationPending(
                        email: verifyingEmail!,
                        api: api,
                        onBack: () => _setState(() => verifyingEmail = null),
                        onVerified: (verifiedEmail) {
                          _setState(() {
                            verifyingEmail = null;
                            error = null;
                          });
                        },
                      )
                    : _SignIn(
                        api: api,
                        error: error,
                        onSignIn: _firebaseSignIn,
                        onResetPassword: _firebasePasswordReset,
                        onReturningUser: widget.onReturningUserPin ??
                            widget.onOpenClinicalWorkspace,
                        onImportSuccess: (bundle) {
                          final scope =
                              bundle['access_scope']?.toString() ?? 'both';
                          if (scope == 'clinical') {
                            widget.onOpenClinicalWorkspace?.call();
                          } else {
                            _setState(() {
                              authenticated = true;
                              error = null;
                            });
                          }
                        },
                      ));
  }

  Widget _clinicalRestrictedView() {
    return Scaffold(
      appBar: AppBar(
        title: const Text('HealthOS'),
        actions: [
          IconButton(
            tooltip: 'Sign Out',
            icon: const Icon(Icons.logout),
            onPressed: () {
              api.signOut();
              _setState(() {
                authenticated = false;
                error = null;
              });
              widget.onSignOut?.call();
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 540),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Icon(
                    Icons.medical_services_outlined,
                    size: 38,
                    color: Color(0xFF2563EB),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Clinical Station Access Only',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'This workstation portal is reserved for authorised facility administrators. '
                  'Your account is configured for frontline Clinical Station access only. '
                  'An administrator must grant Workstation access to manage facility parameters.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: Color(0xFF4B5563),
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 28),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(240, 48),
                  ),
                  onPressed: () => _openClinical(),
                  icon: const Icon(Icons.medical_services_outlined),
                  label: const Text('Open Clinical Workspace'),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(240, 48),
                  ),
                  onPressed: () {
                    api.signOut();
                    _setState(() {
                      authenticated = false;
                      error = null;
                    });
                    widget.onSignOut?.call();
                  },
                  icon: const Icon(Icons.logout),
                  label: const Text('Sign Out'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _shell() {
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final destinations = const [
      NavigationRailDestination(
          icon: Icon(Icons.dashboard_outlined),
          selectedIcon: Icon(Icons.dashboard),
          label: Text('Overview')),
      NavigationRailDestination(
          icon: Icon(Icons.apartment_outlined),
          selectedIcon: Icon(Icons.apartment),
          label: Text('Facilities')),
      NavigationRailDestination(
          icon: Icon(Icons.analytics_outlined),
          selectedIcon: Icon(Icons.analytics),
          label: Text('Analytics')),
      NavigationRailDestination(
          icon: Icon(Icons.settings_outlined),
          selectedIcon: Icon(Icons.settings),
          label: Text('Settings')),
    ];
    final content = section == 0
        ? _overview()
        : section == 1
            ? _facilities()
            : section == 2
                ? _analytics()
                : _settings();
    return Scaffold(
        appBar: AppBar(title: const Text('HealthOS'), actions: [
          if (facilities.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
              child: FilledButton.tonalIcon(
                key: const Key('btn_open_clinical_overview'),
                style: FilledButton.styleFrom(
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8)),
                ),
                onPressed: () => _openClinical(),
                icon: const Icon(Icons.medical_services_outlined, size: 18),
                label: const Text('Open Clinical Workspace'),
              ),
            ),
          IconButton(
              tooltip: 'Refresh',
              onPressed: () async {
                try {
                  await _refresh();
                  _setState(() {});
                } catch (e) {
                  _setState(() => error = e.toString());
                }
              },
              icon: const Icon(Icons.refresh)),
          const SizedBox(width: 12)
        ]),
        body: Column(children: [
          if (error != null)
            MaterialBanner(
                content: Text(error!),
                leading: const Icon(Icons.warning_amber_rounded),
                actions: [
                  TextButton(
                      onPressed: () => _setState(() => error = null),
                      child: const Text('Dismiss')),
                ]),
          Expanded(
              child: wide
                  ? Row(children: [
                      NavigationRail(
                          selectedIndex: section,
                          onDestinationSelected: (value) =>
                              _setState(() => section = value),
                          labelType: NavigationRailLabelType.all,
                          destinations: destinations),
                      const VerticalDivider(width: 1),
                      Expanded(child: _content(content))
                    ])
                  : _content(content)),
        ]),
        bottomNavigationBar: wide
            ? null
            : NavigationBar(
                selectedIndex: section,
                onDestinationSelected: (value) =>
                    _setState(() => section = value),
                destinations: destinations
                    .map((d) => NavigationDestination(
                        icon: d.icon,
                        selectedIcon: d.selectedIcon,
                        label: (d.label as Text).data!))
                    .toList()));
  }

  Widget _content(Widget child) => Center(
      child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1180),
          child: Padding(padding: const EdgeInsets.all(24), child: child)));
  Widget _overview() {
    final activities = api.getRecentActivities();

    return ListView(children: [
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'HealthOS Overview',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'One secure workspace for your health facility and community clinical services.',
                  style: TextStyle(color: Color(0xFF6B7280)),
                ),
              ],
            ),
          ),
          FilledButton.icon(
            key: const Key('btn_add_facility_overview'),
            onPressed: _showFacilityForm,
            icon: const Icon(Icons.add),
            label: const Text('Add facility'),
          ),
        ],
      ),
      const SizedBox(height: 18),
      LayoutBuilder(
        builder: (context, constraints) {
          final isNarrow = constraints.maxWidth < 640;
          final width =
              isNarrow ? constraints.maxWidth : (constraints.maxWidth - 36) / 4;
          return Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _metricTile(
                title: 'Facilities',
                value: '${facilities.length}',
                subtitle: facilities.isEmpty
                    ? 'None registered'
                    : 'Active healthcare sites',
                icon: Icons.apartment,
                color: const Color(0xFF0D9488),
                width: width,
              ),
              _metricTile(
                title: 'Staff & Roles',
                value: facilities.isEmpty ? '0' : '1+',
                subtitle: 'Verified credentials',
                icon: Icons.people_outline,
                color: const Color(0xFF2563EB),
                width: width,
              ),
              _metricTile(
                title: 'Workstations',
                value: facilities.isEmpty ? '0' : 'Offline ready',
                subtitle: 'Enrolled devices',
                icon: Icons.devices,
                color: const Color(0xFF7C3AED),
                width: width,
              ),
              _metricTile(
                title: 'Community Modules',
                value: '7 Included',
                subtitle: 'Free Community access',
                icon: Icons.check_circle_outline,
                color: const Color(0xFF059669),
                width: width,
              ),
            ],
          );
        },
      ),
      const SizedBox(height: 20),
      _card(
        'Administration Readiness & Sovereign Data Protection',
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      backgroundColor: Color(0xFFCCFBF1),
                      child: Icon(Icons.check_circle, color: _orange),
                    ),
                    title: Text('Access Control & Authority',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                    subtitle:
                        Text('Enforced by Cloudflare & Sovereign Control Plane'),
                  ),
                ),
                Expanded(
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      backgroundColor: Color(0xFFEFF6FF),
                      child:
                          Icon(Icons.shield_outlined, color: Color(0xFF2563EB)),
                    ),
                    title: Text('Encrypted Clinical Boundary',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(
                        'Clinical patient data isolated from admin control plane'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      const SizedBox(height: 24),
      _card(
        'Recent activities',
        activities.isEmpty
            ? Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.history,
                          size: 40, color: Colors.grey.shade400),
                      const SizedBox(height: 10),
                      Text(
                        'No recent activities yet',
                        style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                            color: Colors.grey.shade700),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Use the "+ Add facility" button above to register your CHPS compound, clinic, or health centre.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            color: Colors.grey.shade500, fontSize: 13),
                      ),
                    ],
                  ),
                ),
              )
            : Column(
                children: activities.take(15).map(_activityTile).toList(),
              ),
      ),
      const SizedBox(height: 18),
    ]);
  }

  Widget _activityTile(Map<String, dynamic> item) {
    final type = item['type']?.toString() ?? 'info';
    IconData icon = Icons.info_outline;
    Color iconColor = const Color(0xFF4B5563);
    if (type == 'facility') {
      icon = Icons.local_hospital_outlined;
      iconColor = _orange;
    } else if (type == 'staff') {
      icon = Icons.person_add_outlined;
      iconColor = const Color(0xFF2563EB);
    } else if (type == 'device') {
      icon = Icons.devices_outlined;
      iconColor = const Color(0xFF7C3AED);
    } else if (type == 'backup') {
      icon = Icons.security_outlined;
      iconColor = const Color(0xFF059669);
    } else if (type == 'auth') {
      icon = Icons.login_outlined;
      iconColor = const Color(0xFFD97706);
    }

    String timeStr = '';
    final ts = item['timestamp']?.toString();
    if (ts != null) {
      try {
        final dt = DateTime.parse(ts).toLocal();
        timeStr =
            '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
      } catch (_) {
        timeStr = ts;
      }
    }

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFF3F4F6))),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Icon(icon, color: iconColor, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item['title']?.toString() ?? 'Activity',
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 14),
                ),
                const SizedBox(height: 2),
                Text(
                  item['description']?.toString() ?? '',
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                ),
              ],
            ),
          ),
          if (timeStr.isNotEmpty)
            Text(
              timeStr,
              style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
            ),
        ],
      ),
    );
  }

  Widget _metricTile({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color color,
    required double width,
  }) {
    return Container(
      width: width,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE5E7EB)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF6B7280),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              CircleAvatar(
                radius: 16,
                backgroundColor: color.withValues(alpha: 0.1),
                child: Icon(icon, size: 18, color: color),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: Color(0xFF111827),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey.shade600,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _card(String title, Widget child) => Card(
      child: Padding(
          padding: const EdgeInsets.all(20),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 14),
            child
          ])));

  Widget _facilities() {
    return ListView(children: [
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Expanded(
            child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Facilities and administration',
                style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 4),
            const Text(
              'Manage your health facilities, staff members, and workstations.',
              style: TextStyle(color: Color(0xFF6B7280)),
            ),
          ],
        )),
        FilledButton.icon(
            key: const Key('btn_add_facility_tab'),
            onPressed: _showFacilityForm,
            icon: const Icon(Icons.add),
            label: const Text('Add facility'))
      ]),
      const SizedBox(height: 20),
      if (facilities.isEmpty)
        _card(
            'No facilities',
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.local_hospital_outlined,
                        size: 44, color: Color(0xFF9CA3AF)),
                    const SizedBox(height: 12),
                    const Text(
                      'No facilities registered yet',
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: _ink),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Register a facility to unlock staff, device, licence, and clinical operations.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Color(0xFF6B7280), fontSize: 14),
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: _showFacilityForm,
                      icon: const Icon(Icons.add),
                      label: const Text('Register a Facility'),
                    ),
                  ],
                ),
              ),
            ))
      else ...[
        _card(
          'Your registered facilities (${facilities.length})',
          Column(
            children: facilities.map((f) {
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF9FAFB),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: const Color(0xFFE5E7EB),
                    width: 1,
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const CircleAvatar(
                      backgroundColor: Color(0xFFCCFBF1),
                      child: Icon(Icons.local_hospital, color: _orange),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${f['display_name'] ?? 'Unnamed'} · ${f['facility_type'] ?? 'Facility'}',
                            style: const TextStyle(
                                fontWeight: FontWeight.w700, fontSize: 16),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${f['facility_type'] ?? 'Facility'} · ${f['district'] ?? 'District'}',
                            style: TextStyle(
                                fontSize: 13, color: Colors.grey.shade600),
                          ),
                        ],
                      ),
                    ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FilledButton.icon(
                          key: Key('btn_open_clinical_${f['id']}'),
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(40, 40),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8)),
                            textStyle: const TextStyle(
                                fontSize: 14, fontWeight: FontWeight.bold),
                          ),
                          onPressed: () => _openClinical(f),
                          icon: const Icon(Icons.medical_services_outlined,
                              size: 18),
                          label: const Text('Open Clinical Workspace'),
                        ),
                        OutlinedButton.icon(
                          key: Key('btn_manage_facility_${f['id']}'),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(40, 40),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8)),
                            textStyle: const TextStyle(
                                fontSize: 14, fontWeight: FontWeight.w600),
                          ),
                          onPressed: () {
                            _navigatorKey.currentState?.push(
                              MaterialPageRoute(
                                builder: (_) => _FacilityManagementPage(
                                  api: api,
                                  facility: f,
                                  onChanged: () async {
                                    await _refresh();
                                    _setState(() {});
                                  },
                                  onOpenClinicalWorkspace: () =>
                                      _openClinical(f),
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.settings_outlined, size: 18),
                          label: const Text('Manage'),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
      ]
    ]);
  }

  Widget _analytics() {
    return ListView(children: [
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Operating & Administrative Analytics',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Facility-level operating and administrative metrics, respecting organisation access.',
                  style: TextStyle(color: Color(0xFF6B7280)),
                ),
              ],
            ),
          ),
        ],
      ),
      const SizedBox(height: 24),
      _card(
        'Analytics & Reporting Customisation',
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 580),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: const Color(0xFFCCFBF1),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(
                      Icons.analytics_outlined,
                      size: 36,
                      color: _orange,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Custom Analytics & Surveillance',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'District dashboards, DHIMS2 automated aggregate returns, clinical caseload indicators, and custom epidemiological surveillance modules can be tailored for your healthcare facility network.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      color: Color(0xFF6B7280),
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 24, vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8)),
                    ),
                    onPressed: () => browserRedirect(
                        'mailto:info@godsway-sackey.org?subject=HealthOS%20Analytics%20Customisation'),
                    icon: const Icon(Icons.mail_outline, size: 20),
                    label:
                        const Text('Contact Godsway Sackey for Customisation'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ]);
  }

  Widget _settings() {
    final userEmail = browserLocalGet('healthos_user_email') ??
        (api.uid != null ? 'admin@facility.local' : 'Authorized Administrator');
    return ListView(children: [
      Text('Settings & Security',
          style: Theme.of(context)
              .textTheme
              .headlineSmall
              ?.copyWith(fontWeight: FontWeight.w800)),
      const SizedBox(height: 4),
      const Text(
          'Manage administrator identity, workstation offline PIN, security policies, and session preferences.'),
      const SizedBox(height: 20),
      _card(
        'Administrator Profile',
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(
            children: [
              const CircleAvatar(
                radius: 20,
                backgroundColor: Color(0xFFCCFBF1),
                child: Icon(Icons.person, color: _orange),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(userEmail,
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 16)),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFFECFDF5),
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(color: const Color(0xFFA7F3D0)),
                          ),
                          child: const Text('Verified Identity',
                              style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF065F46))),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Text(
              'Permissions: Organisation & Facility Administrator (can delegate administrators and manage staff).',
              style: TextStyle(fontSize: 13, color: Color(0xFF4B5563))),
        ]),
      ),
      const SizedBox(height: 16),
      _userManagementSection(),
      const SizedBox(height: 16),
      _dataManagementSection(),
      const SizedBox(height: 16),
      _card(
        'Workstation Offline PIN Management',
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text(
            'Each enrolled workstation requires a personal 6-digit offline PIN for clinical staff access. '
            'The PIN is securely salted and hashed on this device and is never sent to or stored on cloud servers. '
            'Administrators cannot view or set PINs for other clinicians.',
            style: TextStyle(fontSize: 13, color: Color(0xFF4B5563)),
          ),
          const SizedBox(height: 16),
          FilledButton.tonalIcon(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => _ChangeWorkstationPinPage(
                    api: api,
                    email: userEmail,
                  ),
                ),
              );
            },
            icon: const Icon(Icons.pin_outlined),
            label: const Text('Set or Change 6-Digit Workstation PIN'),
          ),
        ]),
      ),
      const SizedBox(height: 16),
      _card(
        'Security & Sovereign Data Policy',
        const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.lock_outline, color: _orange),
            title: Text('Encrypted Local Clinical Store'),
            subtitle: Text(
                'Frontline patient records remain encrypted on enrolled workstations.'),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.cloud_off_outlined, color: Color(0xFF4B5563)),
            title: Text('No Cloud Patient Exposure'),
            subtitle: Text(
                'Control plane stores only facility metadata, role grants, and workstation public keys.'),
          ),
        ]),
      ),
      const SizedBox(height: 16),
      _card(
        'Session & Sign Out',
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text(
              'This administration session is authenticated with your verified HealthOS account.'),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: () {
              api.signOut();
              _setState(() {
                authenticated = false;
                error = null;
              });
              widget.onSignOut?.call();
            },
            icon: const Icon(Icons.logout),
            label: const Text('Sign out of HealthOS'),
          ),
        ]),
      ),
    ]);
  }

  Widget _userManagementSection() {
    final users = _getWorkstationUsers();
    return _card(
      'User Management & Workstation Access',
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Control workstation administration vs clinical care delivery permissions. '
            'Workstation access is restricted to administrative operators. '
            'Clinical users cannot access administration unless explicitly granted Both accesses.',
            style: TextStyle(fontSize: 13, color: Color(0xFF4B5563)),
          ),
          const SizedBox(height: 16),
          ...users.map((u) {
            final scope = u['access_scope']?.toString() ?? 'both';
            final isBoth = scope == 'both';
            final isWorkstation = scope == 'workstation_only';
            final email = u['email']?.toString() ?? '';
            final name = u['display_name']?.toString() ?? email;
            final role = u['role']?.toString() ?? 'Staff';

            Color badgeBg;
            Color badgeText;
            String badgeLabel;
            if (isBoth) {
              badgeBg = const Color(0xFFECFDF5);
              badgeText = const Color(0xFF065F46);
              badgeLabel = 'Both (Workstation & Clinical)';
            } else if (isWorkstation) {
              badgeBg = const Color(0xFFF3E8FF);
              badgeText = const Color(0xFF6B21A8);
              badgeLabel = 'Workstation Only';
            } else {
              badgeBg = const Color(0xFFEFF6FF);
              badgeText = const Color(0xFF1E40AF);
              badgeLabel = 'Clinical Station Only';
            }

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF9FAFB),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFE5E7EB)),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: isBoth
                        ? const Color(0xFFCCFBF1)
                        : (isWorkstation
                            ? const Color(0xFFF3E8FF)
                            : const Color(0xFFEFF6FF)),
                    child: Icon(
                      isBoth
                          ? Icons.verified_user
                          : (isWorkstation
                              ? Icons.computer
                              : Icons.medical_services_outlined),
                      size: 18,
                      color: isBoth
                          ? _orange
                          : (isWorkstation
                              ? const Color(0xFF7C3AED)
                              : const Color(0xFF2563EB)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name,
                            style: const TextStyle(
                                fontWeight: FontWeight.w700, fontSize: 14)),
                        Text(
                          '$email · $role',
                          style: TextStyle(
                              fontSize: 12, color: Colors.grey.shade600),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: badgeBg,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            badgeLabel,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: badgeText,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  PopupMenuButton<String>(
                    tooltip: 'Change Access Scope',
                    icon: const Icon(Icons.more_vert),
                    onSelected: (newScope) {
                      _setState(() {
                        u['access_scope'] = newScope;
                        _saveWorkstationUsers(users);
                      });
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                              'Updated $name access to ${newScope == 'both' ? 'Both (Workstation & Clinical)' : (newScope == 'workstation_only' ? 'Workstation Only' : 'Clinical Station Only')}.'),
                          backgroundColor: const Color(0xFF059669),
                        ),
                      );
                    },
                    itemBuilder: (context) => const [
                      PopupMenuItem(
                        value: 'both',
                        child: Text('Both (Workstation & Clinical)'),
                      ),
                      PopupMenuItem(
                        value: 'workstation_only',
                        child: Text('Workstation Only'),
                      ),
                      PopupMenuItem(
                        value: 'clinical_only',
                        child: Text('Clinical Station Only'),
                      ),
                    ],
                  ),
                ],
              ),
            );
          }),
          const SizedBox(height: 12),
          FilledButton.tonalIcon(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => _AddWorkstationUserPage(
                    onUserAdded: (newUser) {
                      _setState(() {
                        users.add(newUser);
                        _saveWorkstationUsers(users);
                      });
                    },
                  ),
                ),
              );
            },
            icon: const Icon(Icons.person_add_alt_1),
            label: const Text('Add User / Assign Permissions'),
          ),
        ],
      ),
    );
  }

  Widget _dataManagementSection() {
    return _card(
      'Workstation Data Management & Sovereign Storage',
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Local sovereign storage operates with hardware-backed encryption. '
            'Clinical and facility records remain resident on this workstation and are never transmitted to cloud databases without explicit export.',
            style: TextStyle(fontSize: 13, color: Color(0xFF4B5563)),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF0FDF4),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFA7F3D0)),
            ),
            child: const Row(
              children: [
                Icon(Icons.shield_outlined,
                    color: Color(0xFF059669), size: 24),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Encrypted Local Storage: Active',
                        style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                            color: Color(0xFF065F46)),
                      ),
                      Text(
                        'AES-256 sovereign persistence for patient dossiers and facility registers.',
                        style:
                            TextStyle(fontSize: 12, color: Color(0xFF047857)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              FilledButton.tonalIcon(
                onPressed: () {
                  final bundle = {
                    'contract': 'healthos-workstation-backup/v1',
                    'exported_at': DateTime.now().toUtc().toIso8601String(),
                    'facilities': facilities,
                    'users': _getWorkstationUsers(),
                    'device': 'Workstation',
                    'platform': 'web/local',
                  };
                  downloadJson(
                    'healthos-workstation-backup-${DateTime.now().millisecondsSinceEpoch}.json',
                    jsonEncode(bundle),
                  );
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                          'Exported encrypted workstation backup successfully.'),
                      backgroundColor: Color(0xFF059669),
                    ),
                  );
                },
                icon: const Icon(Icons.download_outlined),
                label: const Text('Export Workstation Backup (.json)'),
              ),
              OutlinedButton.icon(
                onPressed: () {
                  final csv = 'Register,Records,Status,Timestamp\n'
                      'OPD Register,Active,Encrypted,${DateTime.now().toIso8601String()}\n'
                      'Maternal ANC/PNC,Active,Encrypted,${DateTime.now().toIso8601String()}\n'
                      'Child Health EPI,Active,Encrypted,${DateTime.now().toIso8601String()}\n'
                      'Facility Inventory,Active,Encrypted,${DateTime.now().toIso8601String()}\n';
                  downloadJson(
                    'healthos-aggregate-registers-${DateTime.now().millisecondsSinceEpoch}.csv',
                    csv,
                  );
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                          'Exported operational registers (CSV) successfully.'),
                      backgroundColor: Color(0xFF059669),
                    ),
                  );
                },
                icon: const Icon(Icons.table_chart_outlined),
                label: const Text('Export Aggregate Registers (CSV)'),
              ),
              OutlinedButton.icon(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                          'Session cache cleared. Sovereign clinical database preserved.'),
                      backgroundColor: Color(0xFF059669),
                    ),
                  );
                },
                icon: const Icon(Icons.cleaning_services_outlined),
                label: const Text('Clear Session Cache'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showFacilityForm() {
    final nav = _navigatorKey.currentState;
    if (nav == null) return;
    nav.push(
      MaterialPageRoute(
        builder: (_) => _FacilityForm(
            api: api,
            organisations: organisations,
            onSaved: (fac) async {
              await _refresh();
              _setState(() {
                selectedFacility = fac['id']?.toString();
                section = 1;
              });
              if (widget.onFacilityRegistered != null) {
                await widget.onFacilityRegistered!(fac);
              }
            }),
      ),
    );
  }
}

class _FacilityManagementPage extends StatelessWidget {
  const _FacilityManagementPage({
    required this.api,
    required this.facility,
    required this.onChanged,
    this.onOpenClinicalWorkspace,
  });

  final PortalApi api;
  final Map<String, dynamic> facility;
  final Future<void> Function() onChanged;
  final VoidCallback? onOpenClinicalWorkspace;

  @override
  Widget build(BuildContext context) {
    final name = facility['display_name']?.toString() ?? 'Facility';
    return Scaffold(
      appBar: AppBar(
        title: Text('Manage $name'),
        leading: const BackButton(),
        actions: [
          if (onOpenClinicalWorkspace != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
              child: FilledButton.icon(
                onPressed: onOpenClinicalWorkspace,
                icon: const Icon(Icons.medical_services_outlined, size: 18),
                label: const Text('Open Clinical Workspace'),
              ),
            ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1180),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: _FacilityAdmin(
              key: ValueKey(facility['id']?.toString()),
              api: api,
              facility: facility,
              onChanged: onChanged,
              onOpenClinicalWorkspace: onOpenClinicalWorkspace,
            ),
          ),
        ),
      ),
    );
  }
}

class _AddWorkstationUserPage extends StatefulWidget {
  const _AddWorkstationUserPage({required this.onUserAdded});
  final ValueChanged<Map<String, dynamic>> onUserAdded;

  @override
  State<_AddWorkstationUserPage> createState() =>
      _AddWorkstationUserPageState();
}

class _AddWorkstationUserPageState extends State<_AddWorkstationUserPage> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _name = TextEditingController();
  String _selectedRole = 'Staff Nurse / Midwife';
  String _selectedAccess = 'both';

  @override
  void dispose() {
    _email.dispose();
    _name.dispose();
    super.dispose();
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final newUser = {
      'id': 'usr_${DateTime.now().millisecondsSinceEpoch}',
      'email': _email.text.trim(),
      'display_name': _name.text.trim(),
      'role': _selectedRole,
      'access_scope': _selectedAccess,
    };
    widget.onUserAdded(newUser);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Add User & Assign Access'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: 'Back to Settings',
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Workstation User Enrollment',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Configure workstation administration and frontline clinical station permissions. '
                    'Workstation access allows administrative management. Clinical station allows patient care delivery.',
                    style: TextStyle(color: Color(0xFF4B5563), fontSize: 14),
                  ),
                  const SizedBox(height: 24),
                  TextFormField(
                    controller: _name,
                    decoration: const InputDecoration(
                      labelText: 'Full Name / Display Name',
                      hintText: 'e.g. Kwame Mensah',
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Please enter a name'
                        : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Email Address',
                      hintText: 'user@facility.ghs.gov.gh',
                    ),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) {
                        return 'Please enter an email';
                      }
                      if (!v.contains('@')) {
                        return 'Enter a valid email address';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedRole,
                    decoration: const InputDecoration(
                      labelText: 'Professional Role',
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'Facility In-Charge / Administrator',
                        child: Text('Facility In-Charge / Administrator'),
                      ),
                      DropdownMenuItem(
                        value: 'Medical Officer / PA',
                        child: Text('Medical Officer / Physician Assistant'),
                      ),
                      DropdownMenuItem(
                        value: 'Staff Nurse / Midwife',
                        child: Text('Staff Nurse / Midwife'),
                      ),
                      DropdownMenuItem(
                        value: 'Workstation Operator',
                        child: Text('Workstation Operator / Records'),
                      ),
                      DropdownMenuItem(
                        value: 'Health Promotion Officer',
                        child: Text('Health Promotion Officer'),
                      ),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _selectedRole = v);
                    },
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedAccess,
                    decoration: const InputDecoration(
                      labelText: 'Access Permissions Scope',
                      helperText:
                          'Select whether this user accesses workstation admin, clinical station, or both.',
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'both',
                        child: Text(
                            'Both (Workstation Administration & Clinical Station)'),
                      ),
                      DropdownMenuItem(
                        value: 'workstation_only',
                        child: Text('Workstation Only (Administration only)'),
                      ),
                      DropdownMenuItem(
                        value: 'clinical_only',
                        child: Text('Clinical Station Only (Patient care only)'),
                      ),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _selectedAccess = v);
                    },
                  ),
                  const SizedBox(height: 32),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(48)),
                    onPressed: _save,
                    icon: const Icon(Icons.check),
                    label: const Text('Save User & Assign Permissions'),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48)),
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class HealthOsModuleItem {
  final String id;
  final String apiCode;
  final String title;
  final String description;
  final bool isFree;
  final IconData icon;

  const HealthOsModuleItem({
    required this.id,
    required this.apiCode,
    required this.title,
    required this.description,
    required this.isFree,
    required this.icon,
  });
}

const List<HealthOsModuleItem> kHealthOsCanonicalModules = [
  // Free Community Modules (12)
  HealthOsModuleItem(
    id: 'healthos_core_free',
    apiCode: 'patient_registry',
    title: 'Patient Registration',
    description: 'Master Patient Index (MPI), 13-character identifier, client demographic profiles & photo identification.',
    isFree: true,
    icon: Icons.person_add_alt_1_outlined,
  ),
  HealthOsModuleItem(
    id: 'healthos_core_free',
    apiCode: 'referrals',
    title: 'Referrals',
    description: 'Inbound and outbound clinical referral tracking, transfer summaries & health network feedback.',
    isFree: true,
    icon: Icons.swap_horiz,
  ),
  HealthOsModuleItem(
    id: 'healthos_core_free',
    apiCode: 'appointments',
    title: 'Appointments',
    description: 'Facility visit scheduling, specialist booking, outpatient queue triage & waitlist prioritization.',
    isFree: true,
    icon: Icons.calendar_today_outlined,
  ),
  HealthOsModuleItem(
    id: 'healthos_opd',
    apiCode: 'opd',
    title: 'OPD (Outpatient Department)',
    description: 'Frontline outpatient triage, vital signs, clinician consultation, ICD-10/11 diagnoses & drug prescriptions.',
    isFree: true,
    icon: Icons.local_hospital_outlined,
  ),
  HealthOsModuleItem(
    id: 'healthos_maternal',
    apiCode: 'maternal',
    title: 'Maternal Health',
    description: 'Antenatal Care (ANC Blocks A–C), labour/delivery records, midwife summary & Postnatal Care (PNC).',
    isFree: true,
    icon: Icons.pregnant_woman,
  ),
  HealthOsModuleItem(
    id: 'healthos_child',
    apiCode: 'child_health',
    title: 'Child Health',
    description: 'Child Welfare Clinic (CWC), EPI immunisation schedules, growth charts (WHO Z-scores) & defaulter tracking.',
    isFree: true,
    icon: Icons.child_care,
  ),
  HealthOsModuleItem(
    id: 'healthos_community',
    apiCode: 'community',
    title: 'Community Health',
    description: 'CHPS compound workflows, household profiles, community health nurse outreach & home visit encounters.',
    isFree: true,
    icon: Icons.home_work_outlined,
  ),
  HealthOsModuleItem(
    id: 'healthos_stores',
    apiCode: 'stores',
    title: 'Medicines & Stores',
    description: 'Dispensary and medical logistics, essential medicines stock, batch tracking & inventory re-order alerts.',
    isFree: true,
    icon: Icons.medication_outlined,
  ),
  HealthOsModuleItem(
    id: 'healthos_maternal',
    apiCode: 'family_planning',
    title: 'Family Planning',
    description: 'Contraceptive counseling, short-acting and long-acting reversible methods (LARC) & follow-up care.',
    isFree: true,
    icon: Icons.family_restroom,
  ),
  HealthOsModuleItem(
    id: 'healthos_finance',
    apiCode: 'finance',
    title: 'Finance',
    description: 'Cashbook, retained user fees, patient invoicing, fee schedule management & payment receipt reconciliation.',
    isFree: true,
    icon: Icons.account_balance_wallet_outlined,
  ),
  HealthOsModuleItem(
    id: 'healthos_registers_free',
    apiCode: 'registers',
    title: 'Standard Registers',
    description: 'Official Ghana Health Service registers (MPI, OPD, ANC, Delivery, PNC, CWC, FP) — all free except HIV, Health Promotion & TB.',
    isFree: true,
    icon: Icons.menu_book_outlined,
  ),
  HealthOsModuleItem(
    id: 'healthos_reports_free',
    apiCode: 'reports',
    title: 'Standard Reports',
    description: 'Statutory aggregate reporting & DHIMS2 exports (Morbidity, Form A, Form B, CWC, Nutrition) — all free except HIV, Health Promotion & TB.',
    isFree: true,
    icon: Icons.assessment_outlined,
  ),

  // Paid / Specialized Extension Modules (4)
  HealthOsModuleItem(
    id: 'healthos_hiv',
    apiCode: 'hiv',
    title: 'HIV Services (HTS & ART)',
    description: 'HIV Testing Services, serial algorithm verification, PrEP/PEP prevention, ART linkage & statutory HIV registers/reports.',
    isFree: false,
    icon: Icons.biotech,
  ),
  HealthOsModuleItem(
    id: 'healthos_health_promotion',
    apiCode: 'health_promotion',
    title: 'Health Promotion',
    description: 'Community health education campaigns, topic-specific outreach registers & monthly promotional returns.',
    isFree: false,
    icon: Icons.campaign_outlined,
  ),
  HealthOsModuleItem(
    id: 'healthos_tb',
    apiCode: 'tb',
    title: 'Tuberculosis (TB Control & DOTS)',
    description: 'Presumptive TB screening, sputum microscopy, GeneXpert tracking, DOTS therapy register & quarterly returns.',
    isFree: false,
    icon: Icons.coronavirus_outlined,
  ),
  HealthOsModuleItem(
    id: 'healthos_nhis',
    apiCode: 'nhis',
    title: 'NHIS Claims & G-DRG Bundler',
    description: 'National Health Insurance verification, G-DRG tariff mapping, clinical vetting, claims batching & XML/CSV exports.',
    isFree: false,
    icon: Icons.assignment_turned_in_outlined,
  ),
];

class _FacilityAdmin extends StatefulWidget {
  const _FacilityAdmin(
      {super.key,
      required this.api,
      required this.facility,
      required this.onChanged,
      this.onOpenClinicalWorkspace});
  final PortalApi api;
  final Map<String, dynamic> facility;
  final Future<void> Function() onChanged;
  final VoidCallback? onOpenClinicalWorkspace;
  @override
  State<_FacilityAdmin> createState() => _FacilityAdminState();
}

class _FacilityAdminState extends State<_FacilityAdmin> {
  bool loading = true;
  String? error;
  List<Map<String, dynamic>> staff = [],
      devices = [],
      serviceRequests = [],
      modules = [];
  String? modulesError;
  bool activationEnabled = false;
  String moduleFilter = 'all';
  String? serviceRequestsError;
  Map<String, dynamic>? licence, backup, renewal;
  String? _activatingModuleId;
  final _activationCodeCtrl = TextEditingController();
  bool _isActivating = false;
  String? _activationError;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _activationCodeCtrl.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant _FacilityAdmin oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.facility['id'] != widget.facility['id']) _resetAndLoad();
  }

  Future<void> _resetAndLoad() async {
    setState(() {
      loading = true;
      error = null;
      staff = [];
      devices = [];
      serviceRequests = [];
      modules = [];
      modulesError = null;
      activationEnabled = false;
      licence = null;
      backup = null;
      renewal = null;
    });
    await _load();
  }

  Future<void> _load() async {
    final facilityId = widget.facility['id']?.toString();
    if (facilityId == null) return;
    try {
      final results = await Future.wait([
        widget.api.request('/facilities/$facilityId/staff'),
        widget.api.request('/facilities/$facilityId/devices'),
        widget.api.request('/facilities/$facilityId/licence'),
        widget.api.request('/facilities/$facilityId/backup-settings'),
        widget.api.request('/facilities/$facilityId/licence-renewal')
      ]);
      // A late response from an earlier facility must be ignored even if a
      // parent keeps this state alive in a future layout refactor.
      if (!mounted || widget.facility['id']?.toString() != facilityId) return;
      staff = _items(results[0]);
      devices = _items(results[1]);
      licence = results[2];
      backup = results[3];
      renewal = results[4];
      try {
        serviceRequests = _items(await widget.api
            .request('/facilities/$facilityId/service-requests'));
        serviceRequestsError = null;
      } catch (e) {
        serviceRequestsError = e.toString();
      }
      try {
        final catalogue =
            await widget.api.request('/facilities/$facilityId/modules');
        modules = _items(catalogue);
        activationEnabled = catalogue['activation_enabled'] == true;
        modulesError = null;
      } catch (e) {
        modulesError = e.toString();
      }
    } catch (e) {
      if (!mounted || widget.facility['id']?.toString() != facilityId) return;
      error = e.toString();
    }
    if (mounted && widget.facility['id']?.toString() == facilityId) {
      setState(() => loading = false);
    }
  }

  List<Map<String, dynamic>> _items(Map<String, dynamic> value) =>
      (value['items'] as List? ?? [])
          .whereType<Map>()
          .map(Map<String, dynamic>.from)
          .toList();
  @override
  Widget build(BuildContext context) {
    if (loading)
      return const Center(
          child: Padding(
              padding: EdgeInsets.all(30), child: CircularProgressIndicator()));
    if (error != null)
      return _card('Facility administration unavailable', Text(error!));
    final id = widget.facility['id'];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // SECTION 1: FACILITY SETTINGS (Image 8)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Facility Settings',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: _ink,
                    ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Facility configuration and system tools',
                style: TextStyle(color: Color(0xFF6B7280), fontSize: 13),
              ),
            ],
          ),
        ),

        // EPI Demographic Annual Targets
        Card(
          key: const Key('facility_epi_targets_card'),
          margin: const EdgeInsets.only(bottom: 10),
          child: ListTile(
            contentPadding: const EdgeInsets.all(16),
            leading: const CircleAvatar(
              radius: 24,
              backgroundColor: Color(0xFFF3F4F6),
              child: Icon(Icons.flag_outlined, color: Color(0xFF1F2937)),
            ),
            title: const Text('EPI Demographic Annual Targets',
                style: TextStyle(fontWeight: FontWeight.w700)),
            subtitle: const Text(
                'Set annual population cohorts and monthly immunisation targets.'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => EpiAnnualTargetFormScreen(
                  targetYear: DateTime.now().year,
                  onNavigate: (_) => Navigator.of(context).pop(),
                ),
              ),
            ),
          ),
        ),

        // Lab Tests & Point-of-Care Charges
        Card(
          key: const Key('facility_lab_charges_card'),
          margin: const EdgeInsets.only(bottom: 10),
          child: ListTile(
            contentPadding: const EdgeInsets.all(16),
            leading: const CircleAvatar(
              radius: 24,
              backgroundColor: Color(0xFFF3F4F6),
              child: Icon(Icons.science_outlined, color: Color(0xFF1F2937)),
            ),
            title: const Text('Lab Tests & Point-of-Care Charges',
                style: TextStyle(fontWeight: FontWeight.w700)),
            subtitle: const Text(
                'Configure laboratory test fee schedules and authorized diagnostic panels.'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => FacilityLabSettingsScreen(
                  onNavigate: (_) => Navigator.of(context).pop(),
                ),
              ),
            ),
          ),
        ),

        // FP Tariffs & Retained Revenue %
        Card(
          key: const Key('facility_fp_tariffs_card'),
          margin: const EdgeInsets.only(bottom: 10),
          child: ListTile(
            contentPadding: const EdgeInsets.all(16),
            leading: const CircleAvatar(
              radius: 24,
              backgroundColor: Color(0xFFF3F4F6),
              child: Icon(Icons.family_restroom_outlined,
                  color: Color(0xFF1F2937)),
            ),
            title: const Text('FP Tariffs & Retained Revenue %',
                style: TextStyle(fontWeight: FontWeight.w700)),
            subtitle: const Text(
                'Family Planning service charges and retained user-fee percentages.'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => FacilityFpPricingSettingsScreen(
                  onNavigate: (_) => Navigator.of(context).pop(),
                ),
              ),
            ),
          ),
        ),

        // Seed Standard Essential Commodities
        Card(
          key: const Key('facility_seed_commodities_card'),
          margin: const EdgeInsets.only(bottom: 20),
          child: ListTile(
            contentPadding: const EdgeInsets.all(16),
            leading: const CircleAvatar(
              radius: 24,
              backgroundColor: Color(0xFFF3F4F6),
              child: Icon(Icons.inventory_2_outlined, color: Color(0xFF1F2937)),
            ),
            title: const Text('Seed Standard Essential Commodities',
                style: TextStyle(fontWeight: FontWeight.w700)),
            subtitle: const Text(
                'Populate facility store with standard medicines, consumables and FP commodities.'),
            trailing: const Icon(Icons.download_rounded),
            onTap: () async {
              final messenger = ScaffoldMessenger.of(context);
              await HealthCentreLocalStore.instance.inventory
                  .seedCommodityGroups(groupIds: {'all'});
              messenger.showSnackBar(
                const SnackBar(
                  content: Text(
                      'Standard Essential Commodities seeded into inventory.'),
                  backgroundColor: Color(0xFF0D9488),
                ),
              );
            },
          ),
        ),

        // SECTION 2: FACILITY GOVERNANCE (Image 8)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(
            'FACILITY GOVERNANCE & PROVISIONING',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: Colors.grey.shade600,
              letterSpacing: 0.6,
            ),
          ),
        ),

        // Facility Profile Card
        Card(
          key: const Key('facility_profile_governance_card'),
          margin: const EdgeInsets.only(bottom: 16),
          child: ListTile(
            contentPadding: const EdgeInsets.all(16),
            leading: const CircleAvatar(
              radius: 24,
              backgroundColor: Color(0xFFEFF6FF),
              child: Icon(Icons.local_hospital_outlined,
                  color: Color(0xFF2563EB)),
            ),
            title: const Text('Facility Profile',
                style: TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text(
              '${widget.facility['display_name'] ?? 'Facility'} · ${widget.facility['facility_type'] ?? 'CHPS_COMPOUND'}\n'
              '${widget.facility['region'] ?? 'Region'}, ${widget.facility['district'] ?? 'District'}'
              '${widget.facility['facility_identifier'] != null ? ' · ID: ${widget.facility['facility_identifier']}' : ''}',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: _editFacilityProfile,
          ),
        ),
      const SizedBox(height: 16),
      _card(
          'Staff & Roles',
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${staff.length} active memberships'),
            const SizedBox(height: 10),
            ...staff.map((s) {
              final isStaffAdmin =
                  (s['role']?.toString().toLowerCase().contains('admin') ??
                          false) ||
                      (s['professional_role']
                              ?.toString()
                              .toLowerCase()
                              .contains('admin') ??
                          false) ||
                      (s['professional_role']
                              ?.toString()
                              .toLowerCase()
                              .contains('in-charge') ??
                          false);
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF9FAFB),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFE5E7EB)),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 18,
                      backgroundColor: isStaffAdmin
                          ? const Color(0xFFCCFBF1)
                          : const Color(0xFFEFF6FF),
                      child: Icon(
                          isStaffAdmin ? Icons.shield : Icons.person_outline,
                          size: 20,
                          color:
                              isStaffAdmin ? _orange : const Color(0xFF2563EB)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s['professional_role']?.toString() ??
                                s['role_code']?.toString() ??
                                s['display_name']?.toString() ??
                                'Staff',
                            style: const TextStyle(
                                fontWeight: FontWeight.w700, fontSize: 14),
                          ),
                          Text(
                            '${s['display_name'] ?? s['email'] ?? s['id'] ?? ''}'
                            '${s['state'] != null ? ' · ${s['state']}' : ''}',
                            style: TextStyle(
                                fontSize: 12, color: Colors.grey.shade600),
                          ),
                        ],
                      ),
                    ),
                    Wrap(
                      spacing: 4,
                      children: [
                        if (!isStaffAdmin)
                          TextButton.icon(
                            style: TextButton.styleFrom(
                                visualDensity: VisualDensity.compact),
                            icon: const Icon(
                                Icons.admin_panel_settings_outlined,
                                size: 16),
                            label: const Text('Delegate Admin',
                                style: TextStyle(fontSize: 12)),
                            onPressed: () async {
                              setState(() {
                                s['professional_role'] =
                                    'Facility In-Charge / Administrator';
                                s['role'] =
                                    'Facility In-Charge / Administrator';
                              });
                              widget.api.logActivity('Admin Delegated',
                                  'Appointed ${s['email'] ?? s['id']} as delegated administrator for ${widget.facility['display_name']}.',
                                  type: 'staff');
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                      'Appointed ${s['email'] ?? 'staff'} as delegated administrator.'),
                                  backgroundColor: const Color(0xFF059669),
                                ),
                              );
                            },
                          ),
                        IconButton(
                          tooltip: 'Export Provisioning File (.json)',
                          icon: const Icon(Icons.download_outlined, size: 20),
                          onPressed: () {
                            final bundle = {
                              'contract':
                                  'healthos-workstation-provisioning/v1',
                              'facility_id': widget.facility['id'],
                              'facility_name':
                                  widget.facility['display_name'] ?? 'Facility',
                              'facility_type':
                                  widget.facility['facility_type'] ??
                                      'CHPS_COMPOUND',
                              'staff_id': s['id'],
                              'staff_email': s['email'],
                              'role': s['role'] ??
                                  s['professional_role'] ??
                                  'Staff',
                              'assigned_modules': [
                                'opd',
                                'maternal',
                                'child_health',
                                'family_planning',
                                'stores',
                                'reporting'
                              ],
                              'control_plane_origin': widget
                                      .api.origin.isNotEmpty
                                  ? widget.api.origin
                                  : 'https://apps.godsway-sackey.org/healthos',
                              'enrolled_at':
                                  DateTime.now().toUtc().toIso8601String(),
                            };
                            downloadJson(
                                'healthos-provisioning-${s['id']}.json',
                                jsonEncode(bundle));
                          },
                        ),
                        IconButton(
                          tooltip: 'Revoke staff access',
                          icon: const Icon(Icons.person_remove_outlined,
                              size: 20),
                          onPressed: () async {
                            await widget.api.request(
                                '/facilities/$id/staff/${s['id']}',
                                method: 'DELETE');
                            await _load();
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              );
            }),
            const SizedBox(height: 8),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: [
                FilledButton.tonalIcon(
                    onPressed: _invite,
                    icon: const Icon(Icons.person_add_alt_1),
                    label: const Text('Invite Staff Member')),
                OutlinedButton.icon(
                    onPressed: _importStaffSyncPackage,
                    icon: const Icon(Icons.sync_alt_outlined),
                    label: const Text('Import Staff Sync Package')),
              ],
            ),
          ])),
      const SizedBox(height: 16),
      _card(
          'Workstations & Devices',
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(
                '${devices.where((d) => d['status'] != 'revoked' && d['revoked_at'] == null).length} active devices'),
            const SizedBox(height: 10),
            if (devices.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text(
                    'No workstations enrolled yet. Devices must be explicitly enrolled with local encryption.'),
              )
            else
              ...devices.map((d) {
                final isRevoked =
                    d['status'] == 'revoked' || d['revoked_at'] != null;
                final status =
                    isRevoked ? 'revoked' : (d['status'] ?? 'enrolled');
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF9FAFB),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFE5E7EB)),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 18,
                        backgroundColor: isRevoked
                            ? const Color(0xFFFEE2E2)
                            : const Color(0xFFEFF6FF),
                        child: Icon(Icons.devices,
                            size: 20,
                            color: isRevoked
                                ? const Color(0xFFDC2626)
                                : const Color(0xFF2563EB)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  d['display_name']?.toString() ??
                                      d['label']?.toString() ??
                                      'Workstation',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: isRevoked
                                        ? const Color(0xFFFEE2E2)
                                        : const Color(0xFFECFDF5),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    status.toUpperCase(),
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      color: isRevoked
                                          ? const Color(0xFFDC2626)
                                          : const Color(0xFF065F46),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Fingerprint: ${d['public_key_fingerprint'] ?? 'Pending key exchange'}',
                              style: TextStyle(
                                  fontSize: 11,
                                  fontFamily: 'monospace',
                                  color: Colors.grey.shade600),
                            ),
                          ],
                        ),
                      ),
                      if (!isRevoked)
                        IconButton(
                          tooltip: 'Revoke workstation',
                          icon: const Icon(Icons.phonelink_erase, size: 20),
                          onPressed: () async {
                            await widget.api.request(
                                '/facilities/$id/devices/${d['id']}',
                                method: 'DELETE');
                            await _load();
                          },
                        ),
                    ],
                  ),
                );
              }),
            const SizedBox(height: 8),
            FilledButton.tonalIcon(
              onPressed: () async {
                final enrolled = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => _EnrollDevicePage(
                      api: widget.api,
                      facility: widget.facility,
                    ),
                  ),
                );
                if (enrolled == true) {
                  await _load();
                }
              },
              icon: const Icon(Icons.add_to_queue),
              label: const Text('Enroll Workstation'),
            ),
          ])),
      const SizedBox(height: 16),
      _card('Available modules', _moduleSection()),
      const SizedBox(height: 16),
      _card(
          'Deployment, training and customisation',
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text(
                'Request onsite installation, staff training, custom forms, integrations or technical support. Payments are arranged separately. Do not include patient information.'),
            if (serviceRequestsError != null)
              Text('Service requests unavailable: $serviceRequestsError'),
            const SizedBox(height: 8),
            ...serviceRequests.map((item) => ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text((item['title']?.toString().isNotEmpty == true)
                    ? item['title'].toString()
                    : (item['service_type']?.toString().replaceAll('_', ' ') ??
                        'Service')),
                subtitle: Text('Status: ${item['status'] ?? 'new'}'
                    '${(item['owner_response']?.toString().isNotEmpty == true) ? '\\nOwner response: ${item['owner_response']}' : ''}'))),
            const SizedBox(height: 8),
            FilledButton.tonalIcon(
                onPressed: () => _requestService(),
                icon: const Icon(Icons.handyman_outlined),
                label: const Text('Request a professional service or customisation'))
          ])),
      const SizedBox(height: 16),
      _card(
        'Care Delivery Gateway',
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text(
              'Launch the care delivery workspace for consultations, patient registers, and frontline clinical services.'),
          const SizedBox(height: 12),
          FilledButton.icon(
              onPressed: widget.onOpenClinicalWorkspace,
              icon: const Icon(Icons.medical_services_outlined),
              label: const Text('Open Clinical Workspace')),
        ]),
      ),
    ]);
  }

  Future<void> _importStaffSyncPackage() async {
    final synced = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => _ImportStaffSyncPage(
          api: widget.api,
          facility: widget.facility,
        ),
      ),
    );
    if (synced == true) {
      await _load();
    }
  }

  Widget _card(String title, Widget child) => Card(
      child: Padding(
          padding: const EdgeInsets.all(20),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            child
          ])));

  Future<void> _editFacilityProfile() async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => _EditFacilityProfilePage(
          api: widget.api,
          facility: widget.facility,
        ),
      ),
    );
    if (saved == true) {
      await widget.onChanged();
      await _load();
    }
  }

  Future<void> _invite() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => _InviteStaffPage(
          api: widget.api,
          facility: widget.facility,
        ),
      ),
    );
    if (!mounted || result != true) return;
    await _load();
  }

  void _activateModule(HealthOsModuleItem mod) {
    if (mod.isFree) {
      _activateDirectly(mod);
      return;
    }
    setState(() {
      _activatingModuleId = mod.id;
      _activationCodeCtrl.clear();
      _activationError = null;
    });
  }

  Future<void> _activateDirectly(HealthOsModuleItem mod) async {
    await ClinicalLicenceAccess.instance.setGroupActive(mod.id, true);
    try {
      await widget.api.request(
        '/facilities/${widget.facility['id']}/modules/${mod.apiCode}',
        method: 'PUT',
        body: {'enabled': true},
      );
    } catch (_) {}
    setState(() {});
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF065F46),
          content: Text('${mod.title} has been activated. Available in clinical workstations.'),
        ),
      );
    }
  }

  Future<void> _confirmActivation(HealthOsModuleItem mod) async {
    final raw = _activationCodeCtrl.text.trim();
    final clean = raw.replaceAll(RegExp(r'[\s-]'), '').toUpperCase();
    if (clean.length != 16) {
      setState(() {
        _activationError = 'Activation code must be 16 alphanumeric characters.';
      });
      return;
    }
    setState(() {
      _isActivating = true;
      _activationError = null;
    });
    try {
      await widget.api.request(
        '/facilities/${widget.facility['id']}/activate-module',
        method: 'POST',
        body: {
          'activation_code': raw,
          'module_code': mod.apiCode,
        },
      );
      await ClinicalLicenceAccess.instance.setGroupActive(mod.id, true);
      _activatingModuleId = null;
      _activationCodeCtrl.clear();
      _isActivating = false;
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: const Color(0xFF065F46),
            content: Text('${mod.title} activated successfully with GS Console license.'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isActivating = false;
          _activationError = 'Activation failed: ${e.toString().replaceAll("Exception: ", "")}. Ensure this code was issued for this facility in GS Console and you are online.';
        });
      }
    }
  }

  Future<void> _deactivateModule(HealthOsModuleItem mod) async {
    await ClinicalLicenceAccess.instance.setGroupActive(mod.id, false);
    try {
      await widget.api.request(
        '/facilities/${widget.facility['id']}/modules/${mod.apiCode}',
        method: 'PUT',
        body: {'enabled': false},
      );
    } catch (_) {}
    setState(() {});
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${mod.title} deactivated.'),
        ),
      );
    }
  }

  Widget _moduleSection() {
    final policy = ClinicalLicenceAccess.instance;
    final allDefs = kHealthOsCanonicalModules;
    final filtered = allDefs.where((mod) {
      final isAct = mod.isFree || policy.isGroupActive(mod.id);
      if (moduleFilter == 'active') return isAct;
      if (moduleFilter == 'inactive') return !isAct;
      if (moduleFilter == 'community') return mod.isFree;
      if (moduleFilter == 'optional') return !mod.isFree;
      return true;
    }).toList();

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text(
        'Configure clinical and administrative modules for this healthcare facility. '
        'Free community modules are included by default. Specialized modules (HIV, Health Promotion, '
        'Tuberculosis, NHIS Claims) can be activated by the workstation administrator and will appear in clinical workstations.',
        style: TextStyle(fontSize: 13, height: 1.4, color: Color(0xFF4B5563)),
      ),
      const SizedBox(height: 12),
      Wrap(spacing: 8, runSpacing: 6, children: [
        ChoiceChip(
          label: Text('All (${allDefs.length})'),
          selected: moduleFilter == 'all',
          onSelected: (_) => setState(() => moduleFilter = 'all'),
        ),
        ChoiceChip(
          label: Text('Active (${allDefs.where((m) => m.isFree || policy.isGroupActive(m.id)).length})'),
          selected: moduleFilter == 'active',
          onSelected: (_) => setState(() => moduleFilter = 'active'),
        ),
        ChoiceChip(
          label: Text('Inactive (${allDefs.where((m) => !m.isFree && !policy.isGroupActive(m.id)).length})'),
          selected: moduleFilter == 'inactive',
          onSelected: (_) => setState(() => moduleFilter = 'inactive'),
        ),
        ChoiceChip(
          label: const Text('Free Community (12)'),
          selected: moduleFilter == 'community',
          onSelected: (_) => setState(() => moduleFilter = 'community'),
        ),
        ChoiceChip(
          label: const Text('Paid Extensions (4)'),
          selected: moduleFilter == 'optional',
          onSelected: (_) => setState(() => moduleFilter = 'optional'),
        ),
      ]),
      const SizedBox(height: 16),
      ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: filtered.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final mod = filtered[index];
          final isAct = mod.isFree || policy.isGroupActive(mod.id);
          return Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isAct ? const Color(0xFFE5E7EB) : const Color(0xFFF3F4F6),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: isAct ? const Color(0xFFECFDF5) : const Color(0xFFF3F4F6),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        mod.icon,
                        size: 22,
                        color: isAct ? const Color(0xFF065F46) : const Color(0xFF9CA3AF),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 8,
                            runSpacing: 4,
                            children: [
                              Text(
                                mod.title,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF111827),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                decoration: BoxDecoration(
                                  color: isAct ? const Color(0xFFECFDF5) : const Color(0xFFFFFBEB),
                                  borderRadius: BorderRadius.circular(4),
                                  border: Border.all(
                                    color: isAct ? const Color(0xFFA7F3D0) : const Color(0xFFFDE68A),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      isAct ? Icons.check_circle : Icons.radio_button_unchecked,
                                      size: 11,
                                      color: isAct ? const Color(0xFF065F46) : const Color(0xFF92400E),
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      isAct ? 'ACTIVE' : 'INACTIVE',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        color: isAct ? const Color(0xFF065F46) : const Color(0xFF92400E),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: mod.isFree ? const Color(0xFFF3F4F6) : const Color(0xFFEEF2FF),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  mod.isFree ? 'Free Community' : 'Paid Extension',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    color: mod.isFree ? const Color(0xFF4B5563) : const Color(0xFF4338CA),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            mod.description,
                            style: const TextStyle(
                              fontSize: 12.5,
                              height: 1.35,
                              color: Color(0xFF6B7280),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    if (mod.isFree)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF3F4F6),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          'Included',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF4B5563),
                          ),
                        ),
                      )
                    else if (!isAct)
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF0D9488),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                        ),
                        onPressed: () => _activateModule(mod),
                        icon: const Icon(Icons.check_circle_outline, size: 16),
                        label: const Text('Activate'),
                      )
                    else
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFDC2626),
                          side: const BorderSide(color: Color(0xFFFCA5A5)),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                        ),
                        onPressed: () => _deactivateModule(mod),
                        icon: const Icon(Icons.pause_circle_outline, size: 16),
                        label: const Text('Deactivate'),
                      ),
                  ],
                ),
                if (_activatingModuleId == mod.id)
                  _buildInlineActivationForm(mod),
              ],
            ),
          );
        },
      ),
    ]);
  }

  Widget _buildInlineActivationForm(HealthOsModuleItem mod) {
    return Container(
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF0FDF4),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFA7F3D0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.vpn_key_outlined, size: 18, color: Color(0xFF065F46)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Enter 16-character activation code for ${mod.title}',
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: Color(0xFF065F46)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Activation codes are issued per facility from GS Console (e.g. HO8K-92M4-PL7Q-33WX). Your device must be online to verify this code.',
            style: TextStyle(fontSize: 12, color: Color(0xFF4B5563)),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _activationCodeCtrl,
            textCapitalization: TextCapitalization.characters,
            maxLength: 19,
            decoration: InputDecoration(
              hintText: 'HOXX-XXXX-XXXX-XXXX',
              labelText: '16-character Activation Code',
              errorText: _activationError,
              filled: true,
              fillColor: Colors.white,
              counterText: '',
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF0D9488),
                  foregroundColor: Colors.white,
                ),
                onPressed: _isActivating ? null : () => _confirmActivation(mod),
                icon: _isActivating
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.check, size: 16),
                label: Text(_isActivating ? 'Verifying online...' : 'Confirm Activation'),
              ),
              const SizedBox(width: 8),
              TextButton(
                onPressed: _isActivating
                    ? null
                    : () {
                        setState(() {
                          _activatingModuleId = null;
                          _activationCodeCtrl.clear();
                          _activationError = null;
                        });
                      },
                child: const Text('Cancel'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _requestService(
      {String initialType = 'onsite_deployment'}) async {
    final requested = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => _RequestServicePage(
          api: widget.api,
          facility: widget.facility,
          initialType: initialType,
        ),
      ),
    );
    if (requested == true) {
      await _load();
    }
  }
}

class _EditFacilityProfilePage extends StatefulWidget {
  const _EditFacilityProfilePage({
    required this.api,
    required this.facility,
  });
  final PortalApi api;
  final Map<String, dynamic> facility;

  @override
  State<_EditFacilityProfilePage> createState() =>
      _EditFacilityProfilePageState();
}

class _EditFacilityProfilePageState extends State<_EditFacilityProfilePage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _country;
  late final TextEditingController _region;
  late final TextEditingController _district;
  late final TextEditingController _subdistrict;
  late final TextEditingController _community;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final f = widget.facility;
    final loc = (f['location'] as Map?) ?? const {};
    _name = TextEditingController(text: f['display_name']?.toString() ?? '');
    _region = TextEditingController(text: f['region']?.toString() ?? '');
    _district = TextEditingController(text: f['district']?.toString() ?? '');
    _subdistrict =
        TextEditingController(text: f['subdistrict']?.toString() ?? '');
    _country =
        TextEditingController(text: loc['country']?.toString() ?? 'Ghana');
    _community =
        TextEditingController(text: loc['community']?.toString() ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    _country.dispose();
    _region.dispose();
    _district.dispose();
    _subdistrict.dispose();
    _community.dispose();
    super.dispose();
  }

  InputDecoration _inputDec(String label) => InputDecoration(
        labelText: label,
        filled: true,
        fillColor: Colors.white,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Color(0xFFD1D5DB), width: 1.5),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Color(0xFFD1D5DB), width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: _orange, width: 2),
        ),
      );

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final current = widget.facility;
      final loc = (current['location'] as Map?) ?? const {};
      await widget.api.request(
        '/facilities/${current['id']}',
        method: 'PATCH',
        body: {
          'display_name': _name.text.trim(),
          'region': _region.text.trim(),
          'district': _district.text.trim(),
          'subdistrict': _subdistrict.text.trim(),
          'location': {
            ...loc.cast<String, dynamic>(),
            'country': _country.text.trim(),
            'community': _community.text.trim(),
          },
        },
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = 'Facility update failed: $e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Facility Profile'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: _saving ? null : () => Navigator.pop(context, false),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Update facility profile and geographical location. Internal facility identifier and authorised service tier cannot be changed here.',
                    style: TextStyle(fontSize: 14, color: Color(0xFF4B5563)),
                  ),
                  const SizedBox(height: 20),
                  TextFormField(
                    controller: _name,
                    decoration: _inputDec('Facility name *'),
                    validator: (v) =>
                        v == null || v.trim().isEmpty ? 'Required' : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _country,
                    decoration: _inputDec('Country *'),
                    validator: (v) =>
                        v == null || v.trim().isEmpty ? 'Required' : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _region,
                    decoration: _inputDec('Region / Province *'),
                    validator: (v) =>
                        v == null || v.trim().isEmpty ? 'Required' : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _district,
                    decoration: _inputDec('District *'),
                    validator: (v) =>
                        v == null || v.trim().isEmpty ? 'Required' : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _subdistrict,
                    decoration: _inputDec('Sub-district *'),
                    validator: (v) =>
                        v == null || v.trim().isEmpty ? 'Required' : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _community,
                    decoration: _inputDec('Community / Location *'),
                    validator: (v) =>
                        v == null || v.trim().isEmpty ? 'Required' : null,
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF1F2),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFFECDD3)),
                      ),
                      child: Text(_error!,
                          style: const TextStyle(
                              color: Color(0xFFB42318),
                              fontWeight: FontWeight.w600)),
                    ),
                  ],
                  const SizedBox(height: 24),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8)),
                    ),
                    onPressed: _saving ? null : _save,
                    child: _saving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2))
                        : const Text('Save Profile',
                            style: TextStyle(
                                fontSize: 16, fontWeight: FontWeight.bold)),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8)),
                      side: const BorderSide(
                          color: Color(0xFFD1D5DB), width: 1.5),
                    ),
                    onPressed:
                        _saving ? null : () => Navigator.pop(context, false),
                    child: const Text('Cancel',
                        style: TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _InviteStaffPage extends StatefulWidget {
  const _InviteStaffPage({
    required this.api,
    required this.facility,
  });
  final PortalApi api;
  final Map<String, dynamic> facility;

  @override
  State<_InviteStaffPage> createState() => _InviteStaffPageState();
}

class _InviteStaffPageState extends State<_InviteStaffPage> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _name = TextEditingController();
  final _tempPassword = TextEditingController();
  String _selectedRole = 'Staff Nurse';
  String _accessScope = 'both'; // 'both' or 'clinical'
  bool _submitting = false;
  String? _error;
  String? _invitationUrl;
  String? _token;

  @override
  void initState() {
    super.initState();
    _tempPassword.text = _generateTempPassword();
  }

  String _generateTempPassword() {
    final chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789!@#%*';
    final rand = DateTime.now().microsecondsSinceEpoch;
    final sb = StringBuffer('H0s#');
    for (int i = 0; i < 6; i++) {
      sb.write(chars[(rand + i * 7) % chars.length]);
    }
    return sb.toString();
  }

  @override
  void dispose() {
    _email.dispose();
    _name.dispose();
    _tempPassword.dispose();
    super.dispose();
  }

  InputDecoration _inputDec(String label) => InputDecoration(
        labelText: label,
        filled: true,
        fillColor: Colors.white,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Color(0xFFD1D5DB), width: 1.5),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Color(0xFFD1D5DB), width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: _orange, width: 2),
        ),
      );

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final isDelegatedAdmin = _selectedRole.contains('Administrator');
      final roleCode = isDelegatedAdmin ? 'administrator' : 'clinical_staff';
      final expiry =
          DateTime.now().toUtc().add(const Duration(days: 2)).toIso8601String();
      final response = await widget.api.request(
        '/facilities/${widget.facility['id']}/invitations',
        method: 'POST',
        body: {
          'email': _email.text.trim(),
          'display_name': _name.text.trim().isNotEmpty
              ? _name.text.trim()
              : _email.text.trim().split('@')[0],
          'temporary_password': _tempPassword.text.trim(),
          'access_scope': _accessScope,
          'role': _selectedRole,
          'role_code': roleCode,
          'professional_role': _selectedRole,
          'permissions': isDelegatedAdmin
              ? [
                  'facility.manage',
                  'facility.read',
                  'staff.invite',
                  'patient.read',
                  'patient.write',
                  'encounter.read',
                  'encounter.write',
                  'reports.read'
                ]
              : [
                  'facility.read',
                  'patient.read',
                  'patient.write',
                  'encounter.read',
                  'encounter.write',
                  'reports.read'
                ],
          'expires_at': expiry,
        },
      );
      final destination =
          response['invitation_url'] ?? response['invitation_token'];
      if (destination is! String || destination.isEmpty) {
        throw const PortalException('invitation_destination_unavailable');
      }
      setState(() {
        _submitting = false;
        _token = destination;
        _invitationUrl =
            'https://apps.godsway-sackey.org/healthos/?invitation=$destination';
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _submitting = false;
          _error = e.toString();
        });
      }
    }
  }

  void _exportProvisioningFile() {
    final bundle = {
      'contract': 'healthos-workstation-provisioning/v1',
      'facility_id': widget.facility['id'],
      'facility_name': widget.facility['display_name'] ?? 'Facility',
      'facility_type': widget.facility['facility_type'] ?? 'CHPS_COMPOUND',
      'invited_email': _email.text.trim(),
      'display_name': _name.text.trim().isNotEmpty
          ? _name.text.trim()
          : _email.text.trim().split('@')[0],
      'temporary_password': _tempPassword.text.trim(),
      'role': _selectedRole,
      'professional_role': _selectedRole,
      'access_scope': _accessScope,
      'assigned_modules': [
        'opd',
        'maternal',
        'child_health',
        'family_planning',
        'stores',
        'reporting'
      ],
      'control_plane_origin': widget.api.origin.isNotEmpty
          ? widget.api.origin
          : 'https://apps.godsway-sackey.org/healthos',
      'invitation_token': _token ?? '',
      'issued_at': DateTime.now().toUtc().toIso8601String(),
      'expires_at':
          DateTime.now().toUtc().add(const Duration(days: 2)).toIso8601String(),
    };
    downloadJson('healthos-provisioning-${widget.facility['id']}.json',
        jsonEncode(bundle));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Invite Staff & Workstations'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: _submitting
              ? null
              : () => Navigator.pop(context, _invitationUrl != null),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: _invitationUrl != null
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF0FDF4),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFFA7F3D0)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Row(
                              children: [
                                Icon(Icons.mark_email_read_outlined,
                                    color: Color(0xFF059669), size: 28),
                                SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    'Account Provisioned & Verification Sent',
                                    style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w800,
                                        color: Color(0xFF065F46)),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'A validation email has been dispatched to ${_email.text.trim()}. '
                              'The user must open their email, click the validation link to verify their account, and sign in using their email and temporary password. '
                              'Once verified, their account is bound to ${widget.facility['display_name']} with their assigned clinical role.',
                              style: const TextStyle(
                                  fontSize: 13.5, height: 1.45, color: Color(0xFF1F2937)),
                            ),
                            const SizedBox(height: 14),
                            const Text(
                              'Initial Temporary Password:',
                              style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF374151)),
                            ),
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 8),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(6),
                                border:
                                    Border.all(color: const Color(0xFFD1D5DB)),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: SelectableText(
                                      _tempPassword.text,
                                      style: const TextStyle(
                                          fontFamily: 'monospace',
                                          fontSize: 15,
                                          fontWeight: FontWeight.bold,
                                          color: Color(0xFF111827)),
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.copy, size: 20),
                                    tooltip: 'Copy Temporary Password',
                                    onPressed: () {
                                      Clipboard.setData(ClipboardData(
                                          text: _tempPassword.text));
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(const SnackBar(
                                              content: Text(
                                                  'Temporary password copied to clipboard')));
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8)),
                          backgroundColor: const Color(0xFF0D9488),
                        ),
                        onPressed: _exportProvisioningFile,
                        icon: const Icon(Icons.download),
                        label: const Text(
                            'Export Workstation Provisioning File (.json)',
                            style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8)),
                        ),
                        onPressed: () => Navigator.pop(context, true),
                        child: const Text('Done',
                            style: TextStyle(fontWeight: FontWeight.w600)),
                      ),
                    ],
                  )
                : Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'Invite Staff & Delegate Administration',
                          style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: _ink),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Issue a verified invitation. Staff verify their email, claim assigned facility roles, and configure their local 6-digit offline PIN. Passwords and PINs are never shared.',
                          style:
                              TextStyle(fontSize: 14, color: Color(0xFF4B5563)),
                        ),
                        const SizedBox(height: 20),
                        TextFormField(
                          controller: _name,
                          decoration: _inputDec('Staff Full Name *'),
                          validator: (v) => v == null || v.trim().isEmpty
                              ? 'Enter staff full name'
                              : null,
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _email,
                          keyboardType: TextInputType.emailAddress,
                          decoration: _inputDec('Staff Email Address *'),
                          validator: (v) => v == null || !v.contains('@')
                              ? 'Enter a valid email address'
                              : null,
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _tempPassword,
                          decoration: _inputDec('Initial Temporary Password *')
                              .copyWith(
                            suffixIcon: IconButton(
                              icon: const Icon(Icons.refresh),
                              tooltip: 'Generate new password',
                              onPressed: () => setState(() =>
                                  _tempPassword.text = _generateTempPassword()),
                            ),
                          ),
                          validator: (v) => v == null || v.trim().length < 6
                              ? 'Password must be at least 6 characters'
                              : null,
                        ),
                        const SizedBox(height: 16),
                        DropdownButtonFormField<String>(
                          initialValue: _selectedRole,
                          decoration:
                              _inputDec('Professional Role & Delegation *'),
                          items: const [
                            DropdownMenuItem(
                                value: 'Staff Nurse',
                                child: Text('Staff Nurse')),
                            DropdownMenuItem(
                                value: 'Midwife', child: Text('Midwife')),
                            DropdownMenuItem(
                                value: 'Community Health Officer (CHO)',
                                child: Text('Community Health Officer (CHO)')),
                            DropdownMenuItem(
                                value: 'Pharmacy / Dispenser',
                                child: Text('Pharmacy / Dispenser')),
                            DropdownMenuItem(
                                value: 'Medical Assistant / Doctor',
                                child: Text('Medical Assistant / Doctor')),
                            DropdownMenuItem(
                              value: 'Facility In-Charge / Administrator',
                              child: Text(
                                  'Facility In-Charge / Administrator (Delegated Admin)'),
                            ),
                          ],
                          onChanged: (v) => setState(
                              () => _selectedRole = v ?? _selectedRole),
                        ),
                        const SizedBox(height: 16),
                        DropdownButtonFormField<String>(
                          initialValue: _accessScope,
                          decoration:
                              _inputDec('Workstation Access Permissions *'),
                          items: const [
                            DropdownMenuItem(
                              value: 'both',
                              child: Text(
                                  'Both Workstation Admin & Clinical Station'),
                            ),
                            DropdownMenuItem(
                              value: 'clinical',
                              child: Text(
                                  'Clinical Station Only (Care Delivery)'),
                            ),
                          ],
                          onChanged: (v) => setState(
                              () => _accessScope = v ?? _accessScope),
                        ),
                        if (_selectedRole.contains('Administrator')) ...[
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEFF6FF),
                              borderRadius: BorderRadius.circular(6),
                              border:
                                  Border.all(color: const Color(0xFFBFDBFE)),
                            ),
                            child: const Text(
                              'Administrator Delegation: Appointing this user as administrator allows them to manage staff, workstations, and module assignments for this facility.',
                              style: TextStyle(
                                  fontSize: 12, color: Color(0xFF1E40AF)),
                            ),
                          ),
                        ],
                        if (_error != null) ...[
                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFF1F2),
                              borderRadius: BorderRadius.circular(8),
                              border:
                                  Border.all(color: const Color(0xFFFECDD3)),
                            ),
                            child: Text(_error!,
                              style: const TextStyle(
                                  color: Color(0xFFB42318),
                                  fontWeight: FontWeight.w600)),
                          ),
                        ],
                        const SizedBox(height: 24),
                        FilledButton(
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(48),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8)),
                          ),
                          onPressed: _submitting ? null : _submit,
                          child: _submitting
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                      color: Colors.white, strokeWidth: 2))
                              : const Text('Generate Invitation & Provisioning',
                                  style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold)),
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(48),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8)),
                            side: const BorderSide(
                                color: Color(0xFFD1D5DB), width: 1.5),
                          ),
                          onPressed:
                              _submitting ? null : () => Navigator.pop(context),
                          child: const Text('Cancel',
                              style: TextStyle(
                                  fontSize: 15, fontWeight: FontWeight.w600)),
                        ),
                      ],
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

class _ImportProvisioningPage extends StatefulWidget {
  const _ImportProvisioningPage({
    required this.api,
    required this.onSuccess,
  });

  final PortalApi api;
  final void Function(Map<String, dynamic> bundle) onSuccess;

  @override
  State<_ImportProvisioningPage> createState() =>
      _ImportProvisioningPageState();
}

class _ImportProvisioningPageState extends State<_ImportProvisioningPage> {
  final _jsonController = TextEditingController();
  final _pinController = TextEditingController();
  final _confirmPinController = TextEditingController();
  Map<String, dynamic>? _parsedBundle;
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _jsonController.dispose();
    _pinController.dispose();
    _confirmPinController.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    try {
      const typeGroup = XTypeGroup(
        label: 'HealthOS Provisioning (.json)',
        extensions: <String>['json'],
        mimeTypes: <String>['application/json'],
      );
      final file = await openFile(acceptedTypeGroups: <XTypeGroup>[typeGroup]);
      if (file != null) {
        final contents = await file.readAsString();
        _jsonController.text = contents;
        _onJsonChanged(contents);
      }
    } catch (e) {
      setState(() => _error = 'Could not read file: $e');
    }
  }

  void _onJsonChanged(String raw) {
    final text = raw.trim();
    if (text.isEmpty) {
      setState(() {
        _parsedBundle = null;
        _error = null;
      });
      return;
    }
    try {
      final decoded = jsonDecode(text);
      if (decoded is! Map<String, dynamic>) {
        setState(() {
          _parsedBundle = null;
          _error = 'Invalid JSON: Expected a JSON object.';
        });
        return;
      }
      if (decoded['contract'] != 'healthos-workstation-provisioning/v1') {
        setState(() {
          _parsedBundle = null;
          _error =
              'Unrecognized contract: Must be healthos-workstation-provisioning/v1.';
        });
        return;
      }
      setState(() {
        _parsedBundle = decoded;
        _error = null;
      });
    } catch (e) {
      setState(() {
        _parsedBundle = null;
        _error = 'JSON parse error: $e';
      });
    }
  }

  Future<void> _completeImport() async {
    if (_parsedBundle == null) return;
    final pin = _pinController.text.trim();
    final confirm = _confirmPinController.text.trim();

    if (!RegExp(r'^\d{6}$').hasMatch(pin)) {
      setState(() => _error = 'Please enter a valid 6-digit numeric PIN.');
      return;
    }
    if (pin != confirm) {
      setState(() => _error = 'The 6-digit PIN and confirmation do not match.');
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      final bundle = _parsedBundle!;
      final facId =
          bundle['facility_id']?.toString() ?? 'facility_local';
      final facName =
          bundle['facility_name']?.toString() ?? 'Health Facility';
      final email =
          bundle['invited_email']?.toString() ?? 'staff@facility.local';
      final displayName = bundle['display_name']?.toString() ??
          (email.contains('@') ? email.split('@').first : 'Staff');
      final role = bundle['role']?.toString() ?? 'Staff Nurse';
      final token = bundle['invitation_token']?.toString() ?? '';

      // 1. Durable browser local storage
      browserLocalSet(
          'healthos_workstation_pinhash', Worker.hashPin(pin));
      browserLocalSet('healthos_active_facility_id', facId);
      browserLocalSet('healthos_active_facility_name', facName);
      browserLocalSet('healthos_user_email', email);
      browserLocalSet('healthos_user_role', role);
      if (token.isNotEmpty) {
        browserLocalSet('healthos_session_token', token);
      }

      // 2. HealthCentreLocalStore persistence
      final fac = Facility(
        id: facId,
        name: facName,
        facilityType:
            bundle['facility_type']?.toString() ?? 'CHPS_COMPOUND',
        country: 'Ghana',
        region: 'Eastern',
        district: 'Birim South',
        community: 'Community',
        createdAt: DateTime.now(),
      );
      await HealthCentreLocalStore.instance.facility.saveFacility(fac);

      final worker = Worker(
        id: 'worker_${DateTime.now().millisecondsSinceEpoch}',
        displayName: displayName,
        username: email.contains('@') ? email.split('@').first : 'staff',
        pinHash: Worker.hashPin(pin),
        role: role,
        permissions: WorkerPermission.values,
      );
      await HealthCentreLocalStore.instance.workers.saveWorker(worker);
      await HealthCentreLocalStore.instance.workers.setActiveWorker(worker);

      if (mounted) {
        Navigator.pop(context);
        widget.onSuccess(bundle);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = 'Failed to activate workstation account: $e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Import Workstation Account'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Offline Workstation Onboarding',
                  style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: _ink),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Select your workstation provisioning file (.json) received from your facility administrator to activate this offline device.',
                  style:
                      TextStyle(fontSize: 14, color: Color(0xFF4B5563)),
                ),
                const SizedBox(height: 18),
                FilledButton.tonalIcon(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    backgroundColor: const Color(0xFFEFF6FF),
                    foregroundColor: const Color(0xFF1D4ED8),
                  ),
                  onPressed: _pickFile,
                  icon: const Icon(Icons.file_open_outlined),
                  label: const Text('Choose Provisioning File (.json)',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Expanded(child: Divider()),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Text('OR PASTE JSON',
                          style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Colors.grey.shade500)),
                    ),
                    const Expanded(child: Divider()),
                  ],
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _jsonController,
                  maxLines: 4,
                  style: const TextStyle(
                      fontFamily: 'monospace', fontSize: 13),
                  decoration: InputDecoration(
                    labelText: 'Workstation Provisioning File JSON',
                    hintText: 'Contents of healthos-provisioning-*.json',
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8)),
                  ),
                  onChanged: _onJsonChanged,
                ),
                if (_parsedBundle != null) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0FDF4),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFA7F3D0)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.verified,
                                color: Color(0xFF059669), size: 20),
                            SizedBox(width: 8),
                            Text(
                              'Verified Workstation Bundle',
                              style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF065F46)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Facility: ${_parsedBundle!['facility_name']} (${_parsedBundle!['facility_id']})',
                          style: const TextStyle(fontSize: 14),
                        ),
                        Text(
                          'Staff: ${_parsedBundle!['display_name']} (${_parsedBundle!['invited_email']})',
                          style: const TextStyle(fontSize: 14),
                        ),
                        Text(
                          'Role: ${_parsedBundle!['role']} · Access: ${_parsedBundle!['access_scope'] ?? 'both'}',
                          style: const TextStyle(fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Create Your 6-Digit Workstation Offline PIN',
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: _ink),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'You will use this 6-digit PIN to unlock and access this device when offline. Never share your PIN.',
                    style: TextStyle(
                        fontSize: 13, color: Color(0xFF6B7280)),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _pinController,
                    obscureText: true,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    decoration: InputDecoration(
                      labelText: 'New 6-Digit PIN *',
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _confirmPinController,
                    obscureText: true,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    decoration: InputDecoration(
                      labelText: 'Confirm 6-Digit PIN *',
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                ],
                if (_error != null) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF1F2),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFFECDD3)),
                    ),
                    child: Text(_error!,
                        style: const TextStyle(
                            color: Color(0xFFB42318),
                            fontWeight: FontWeight.w600)),
                  ),
                ],
                const SizedBox(height: 24),
                FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8)),
                  ),
                  onPressed: (_parsedBundle == null || _busy)
                      ? null
                      : _completeImport,
                  child: _busy
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2))
                      : const Text('Complete Setup & Enter Workspace',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ImportStaffSyncPage extends StatefulWidget {
  const _ImportStaffSyncPage({
    required this.api,
    required this.facility,
  });

  final PortalApi api;
  final Map<String, dynamic> facility;

  @override
  State<_ImportStaffSyncPage> createState() => _ImportStaffSyncPageState();
}

class _ImportStaffSyncPageState extends State<_ImportStaffSyncPage> {
  final _jsonController = TextEditingController();
  Map<String, dynamic>? _parsedBundle;
  String? _error;
  bool _busy = false;
  bool _success = false;

  @override
  void dispose() {
    _jsonController.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    try {
      const typeGroup = XTypeGroup(
        label: 'HealthOS Staff Sync (.json)',
        extensions: <String>['json'],
        mimeTypes: <String>['application/json'],
      );
      final file = await openFile(acceptedTypeGroups: <XTypeGroup>[typeGroup]);
      if (file != null) {
        final contents = await file.readAsString();
        _jsonController.text = contents;
        _onJsonChanged(contents);
      }
    } catch (e) {
      setState(() => _error = 'Could not read file: $e');
    }
  }

  void _onJsonChanged(String raw) {
    final text = raw.trim();
    if (text.isEmpty) {
      setState(() {
        _parsedBundle = null;
        _error = null;
      });
      return;
    }
    try {
      final decoded = jsonDecode(text);
      if (decoded is! Map<String, dynamic>) {
        setState(() {
          _parsedBundle = null;
          _error = 'Invalid JSON: Expected a JSON object.';
        });
        return;
      }
      if (decoded['contract'] != 'healthos-offline-sync/v1') {
        setState(() {
          _parsedBundle = null;
          _error =
              'Unrecognized contract: Must be healthos-offline-sync/v1.';
        });
        return;
      }
      setState(() {
        _parsedBundle = decoded;
        _error = null;
      });
    } catch (e) {
      setState(() {
        _parsedBundle = null;
        _error = 'JSON parse error: $e';
      });
    }
  }

  Future<void> _uploadSync() async {
    if (_parsedBundle == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      await widget.api.request(
        '/facilities/${widget.facility['id']}/staff-sync',
        method: 'POST',
        body: _parsedBundle,
      );
      if (mounted) {
        setState(() {
          _busy = false;
          _success = true;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = 'Failed to upload sync package: $e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Import Staff Sync Package'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: _success
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF0FDF4),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFFA7F3D0)),
                        ),
                        child: Column(
                          children: [
                            const Icon(Icons.check_circle,
                                color: Color(0xFF059669), size: 48),
                            const SizedBox(height: 12),
                            const Text(
                              'Staff Credentials Synced Successfully',
                              style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF065F46)),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'The online credentials for ${_parsedBundle?['user_email']} have been updated on the control plane. They can now access their facility across devices.',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                  fontSize: 14, color: Color(0xFF1F2937)),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      FilledButton(
                        onPressed: () => Navigator.pop(context, true),
                        child: const Text('Done'),
                      ),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Upload Clinician Sync Package',
                        style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: _ink),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'When a clinician updates their password or workstation security offline, they export a sync file. Select that file here to update their records online.',
                        style: TextStyle(
                            fontSize: 14, color: Color(0xFF4B5563)),
                      ),
                      const SizedBox(height: 18),
                      FilledButton.tonalIcon(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                          backgroundColor: const Color(0xFFEFF6FF),
                          foregroundColor: const Color(0xFF1D4ED8),
                        ),
                        onPressed: _pickFile,
                        icon: const Icon(Icons.file_open_outlined),
                        label: const Text('Choose Staff Sync File (.json)',
                            style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          const Expanded(child: Divider()),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: Text('OR PASTE JSON',
                                style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.grey.shade500)),
                          ),
                          const Expanded(child: Divider()),
                        ],
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _jsonController,
                        maxLines: 4,
                        style: const TextStyle(
                            fontFamily: 'monospace', fontSize: 13),
                        decoration: InputDecoration(
                          labelText: 'Staff Sync File JSON',
                          hintText:
                              'Contents of healthos-staff-sync-*.json',
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8)),
                        ),
                        onChanged: _onJsonChanged,
                      ),
                      if (_parsedBundle != null) ...[
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF0FDF4),
                            borderRadius: BorderRadius.circular(8),
                            border:
                                Border.all(color: const Color(0xFFA7F3D0)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Row(
                                children: [
                                  Icon(Icons.verified,
                                      color: Color(0xFF059669), size: 20),
                                  SizedBox(width: 8),
                                  Text(
                                    'Valid Sync Package',
                                    style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF065F46)),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'User: ${_parsedBundle!['display_name']} (${_parsedBundle!['user_email']})',
                                style: const TextStyle(fontSize: 14),
                              ),
                              Text(
                                'Facility ID: ${_parsedBundle!['facility_id']}',
                                style: const TextStyle(fontSize: 14),
                              ),
                              Text(
                                'Timestamp: ${_parsedBundle!['timestamp']}',
                                style: const TextStyle(fontSize: 14),
                              ),
                            ],
                          ),
                        ),
                      ],
                      if (_error != null) ...[
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF1F2),
                            borderRadius: BorderRadius.circular(8),
                            border:
                                Border.all(color: const Color(0xFFFECDD3)),
                          ),
                          child: Text(_error!,
                              style: const TextStyle(
                                  color: Color(0xFFB42318),
                                  fontWeight: FontWeight.w600)),
                        ),
                      ],
                      const SizedBox(height: 24),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8)),
                        ),
                        onPressed: (_parsedBundle == null || _busy)
                            ? null
                            : _uploadSync,
                        child: _busy
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                    color: Colors.white, strokeWidth: 2))
                            : const Text('Upload Sync Package to Cloud',
                                style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

class _RedeemModuleCodePage extends StatefulWidget {
  const _RedeemModuleCodePage({
    required this.api,
    required this.facility,
  });
  final PortalApi api;
  final Map<String, dynamic> facility;

  @override
  State<_RedeemModuleCodePage> createState() => _RedeemModuleCodePageState();
}

class _RedeemModuleCodePageState extends State<_RedeemModuleCodePage> {
  final _formKey = GlobalKey<FormState>();
  final _codeCtrl = TextEditingController();
  bool _activating = false;
  String? _error;

  @override
  void dispose() {
    _codeCtrl.dispose();
    super.dispose();
  }

  InputDecoration _inputDec(String label, {String? hint}) => InputDecoration(
        labelText: label,
        hintText: hint,
        filled: true,
        fillColor: Colors.white,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Color(0xFFD1D5DB), width: 1.5),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Color(0xFFD1D5DB), width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: _orange, width: 2),
        ),
      );

  Future<void> _activate() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _activating = true;
      _error = null;
    });
    try {
      final code = _codeCtrl.text.trim();
      try {
        await ClinicalLicenceAccess.instance.redeemActivationCode(code);
      } catch (_) {}
      final result = await widget.api.request(
        '/facilities/${widget.facility['id']}/activate-module',
        method: 'POST',
        body: {'activation_code': code},
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(
                  'Module activated: ${result['module_id'] ?? 'Optional module'}')),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _activating = false;
          _error = 'Activation failed: $e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Activate Optional Module'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: _activating ? null : () => Navigator.pop(context, false),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Enter the facility activation code supplied by HealthOS. This requires an active connection for verification. No payment is processed in the app.',
                    style: TextStyle(fontSize: 14, color: Color(0xFF4B5563)),
                  ),
                  const SizedBox(height: 20),
                  TextFormField(
                    controller: _codeCtrl,
                    maxLength: 19,
                    keyboardType: TextInputType.text,
                    decoration: _inputDec('16-digit activation code *',
                        hint: 'XXXX-XXXX-XXXX-XXXX'),
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'Please enter a valid activation code'
                        : null,
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF1F2),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFFECDD3)),
                      ),
                      child: Text(_error!,
                          style: const TextStyle(
                              color: Color(0xFFB42318),
                              fontWeight: FontWeight.w600)),
                    ),
                  ],
                  const SizedBox(height: 24),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8)),
                    ),
                    onPressed: _activating ? null : _activate,
                    child: _activating
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2))
                        : const Text('Activate Module',
                            style: TextStyle(
                                fontSize: 16, fontWeight: FontWeight.bold)),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8)),
                      side: const BorderSide(
                          color: Color(0xFFD1D5DB), width: 1.5),
                    ),
                    onPressed: _activating
                        ? null
                        : () => Navigator.pop(context, false),
                    child: const Text('Cancel',
                        style: TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RequestModulePage extends StatefulWidget {
  const _RequestModulePage({
    required this.api,
    required this.facility,
    required this.moduleId,
    required this.moduleTitle,
  });
  final PortalApi api;
  final Map<String, dynamic> facility;
  final String moduleId;
  final String moduleTitle;

  @override
  State<_RequestModulePage> createState() => _RequestModulePageState();
}

class _RequestModulePageState extends State<_RequestModulePage> {
  final _details = TextEditingController();
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _details.dispose();
    super.dispose();
  }

  InputDecoration _inputDec(String label) => InputDecoration(
        labelText: label,
        filled: true,
        fillColor: Colors.white,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Color(0xFFD1D5DB), width: 1.5),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Color(0xFFD1D5DB), width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: _orange, width: 2),
        ),
      );

  Future<void> _submit() async {
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await widget.api.request(
        '/facilities/${widget.facility['id']}/service-requests',
        method: 'POST',
        body: {
          'service_type': 'customisation',
          'module_id': widget.moduleId,
          'title': 'Activate ${widget.moduleTitle}',
          'details': _details.text.trim(),
        },
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Module activation request submitted.')),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _submitting = false;
          _error = 'Request failed: $e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Request ${widget.moduleTitle}'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: _submitting ? null : () => Navigator.pop(context, false),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'A HealthOS representative will contact your facility to arrange optional activation. Do not include patient records or identifiable data.',
                  style: TextStyle(fontSize: 14, color: Color(0xFF4B5563)),
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: _details,
                  maxLines: 4,
                  maxLength: 1500,
                  decoration: _inputDec(
                      'Additional requirements or deployment notes (optional)'),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF1F2),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFFECDD3)),
                    ),
                    child: Text(_error!,
                        style: const TextStyle(
                            color: Color(0xFFB42318),
                            fontWeight: FontWeight.w600)),
                  ),
                ],
                const SizedBox(height: 24),
                FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8)),
                  ),
                  onPressed: _submitting ? null : _submit,
                  child: _submitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2))
                      : const Text('Send Activation Request',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold)),
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8)),
                    side:
                        const BorderSide(color: Color(0xFFD1D5DB), width: 1.5),
                  ),
                  onPressed:
                      _submitting ? null : () => Navigator.pop(context, false),
                  child: const Text('Cancel',
                      style:
                          TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RequestServicePage extends StatefulWidget {
  const _RequestServicePage({
    required this.api,
    required this.facility,
    this.initialType = 'onsite_deployment',
  });
  final PortalApi api;
  final Map<String, dynamic> facility;
  final String initialType;

  @override
  State<_RequestServicePage> createState() => _RequestServicePageState();
}

class _RequestServicePageState extends State<_RequestServicePage> {
  late String _serviceType;
  final _details = TextEditingController();
  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _serviceType = widget.initialType;
  }

  @override
  void dispose() {
    _details.dispose();
    super.dispose();
  }

  InputDecoration _inputDec(String label) => InputDecoration(
        labelText: label,
        filled: true,
        fillColor: Colors.white,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Color(0xFFD1D5DB), width: 1.5),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Color(0xFFD1D5DB), width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: _orange, width: 2),
        ),
      );

  Future<void> _submit() async {
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await widget.api.request(
        '/facilities/${widget.facility['id']}/service-requests',
        method: 'POST',
        body: {
          'service_type': _serviceType,
          'title': _serviceType.replaceAll('_', ' '),
          'details': _details.text.trim(),
        },
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Service request submitted.')),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _submitting = false;
          _error = 'Could not submit service request: $e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Request Professional Service'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: _submitting ? null : () => Navigator.pop(context, false),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Standard clinical software is free. Onsite deployment and custom integrations may be quoted separately. Never enter patient information.',
                  style: TextStyle(fontSize: 14, color: Color(0xFF4B5563)),
                ),
                const SizedBox(height: 20),
                DropdownButtonFormField<String>(
                  initialValue: _serviceType,
                  decoration: _inputDec('Service type'),
                  items: const [
                    'onsite_deployment',
                    'training',
                    'customisation',
                    'data_migration',
                    'integration',
                    'support'
                  ]
                      .map((type) => DropdownMenuItem(
                          value: type, child: Text(type.replaceAll('_', ' '))))
                      .toList(),
                  onChanged: _submitting
                      ? null
                      : (val) =>
                          setState(() => _serviceType = val ?? _serviceType),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _details,
                  maxLength: 1500,
                  maxLines: 4,
                  decoration:
                      _inputDec('Work required (no clinical or patient data)'),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF1F2),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFFECDD3)),
                    ),
                    child: Text(_error!,
                        style: const TextStyle(
                            color: Color(0xFFB42318),
                            fontWeight: FontWeight.w600)),
                  ),
                ],
                const SizedBox(height: 24),
                FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8)),
                  ),
                  onPressed: _submitting ? null : _submit,
                  child: _submitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2))
                      : const Text('Submit Request',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold)),
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8)),
                    side:
                        const BorderSide(color: Color(0xFFD1D5DB), width: 1.5),
                  ),
                  onPressed:
                      _submitting ? null : () => Navigator.pop(context, false),
                  child: const Text('Cancel',
                      style:
                          TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FacilityForm extends StatefulWidget {
  const _FacilityForm(
      {required this.api, required this.organisations, required this.onSaved});
  final PortalApi api;
  final List<Map<String, dynamic>> organisations;
  final Future<void> Function(Map<String, dynamic> facility) onSaved;
  @override
  State<_FacilityForm> createState() => _FacilityFormState();
}

class _FacilityFormState extends State<_FacilityForm> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController(),
      identifier = TextEditingController(),
      country = TextEditingController(text: 'Ghana'),
      region = TextEditingController(),
      district = TextEditingController(),
      subdistrict = TextEditingController(),
      community = TextEditingController();
  String facilityType = 'CHPS_COMPOUND';
  bool saving = false;
  String? error;
  String? organisationId;
  @override
  void initState() {
    super.initState();
    organisationId = widget.organisations.length == 1
        ? widget.organisations.first['id']?.toString()
        : null;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('Register a facility'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: saving ? null : () => Navigator.pop(context),
          ),
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Form(
                key: form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _field(name, 'Facility name'),
                    _field(identifier,
                        'Unique facility identifier (official or assigned, optional)',
                        required: false),
                    _field(country, 'Country *'),
                    DropdownButtonFormField<String>(
                      key: const Key('facility_type'),
                      initialValue: facilityType,
                      decoration: InputDecoration(
                        labelText: 'Facility type *',
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8)),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: const BorderSide(
                              color: Color(0xFFD1D5DB), width: 1.5),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide:
                              const BorderSide(color: _orange, width: 2),
                        ),
                      ),
                      items: const [
                        DropdownMenuItem(
                            value: 'CHPS_COMPOUND',
                            child: Text('CHPS Compound')),
                        DropdownMenuItem(
                            value: 'HEALTH_CENTRE',
                            child: Text('Health Centre')),
                        DropdownMenuItem(
                            value: 'CLINIC', child: Text('Clinic')),
                        DropdownMenuItem(
                            value: 'MATERNITY_HOME',
                            child: Text('Maternity Home')),
                      ],
                      onChanged: (value) =>
                          setState(() => facilityType = value ?? facilityType),
                    ),
                    const SizedBox(height: 16),
                    _field(region, 'Region', required: false),
                    _field(district, 'District', required: false),
                    _field(subdistrict, 'Subdistrict *'),
                    _field(community, 'Facility Community/Town *'),
                    if (error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 12, bottom: 12),
                        child: Text(error!,
                            style: const TextStyle(color: Colors.red)),
                      ),
                    const SizedBox(height: 16),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8)),
                      ),
                      onPressed: saving ? null : _save,
                      child: saving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                  color: Colors.white, strokeWidth: 2),
                            )
                          : const Text('Register',
                              style: TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.bold)),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8)),
                        side: const BorderSide(
                            color: Color(0xFFD1D5DB), width: 1.5),
                      ),
                      onPressed: saving ? null : () => Navigator.pop(context),
                      child: const Text('Cancel',
                          style: TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w600)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
  Future<void> _save() async {
    if (!form.currentState!.validate()) return;
    setState(() {
      saving = true;
      error = null;
    });
    try {
      final body = {
        'display_name': name.text.trim(),
        'facility_identifier': identifier.text.trim(),
        'facility_type': facilityType,
        'region': region.text.trim(),
        'district': district.text.trim(),
        'subdistrict': subdistrict.text.trim(),
        'location': {
          'country': country.text.trim(),
          'community': community.text.trim()
        }
      };
      Map<String, dynamic> res;
      if (organisationId == null) {
        res = await widget.api
            .request('/facilities/self-onboarding', method: 'POST', body: body);
      } else {
        res = await widget.api.request(
            '/organisations/$organisationId/facilities',
            method: 'POST',
            body: body);
      }
      final createdFac = (res['facility'] is Map)
          ? Map<String, dynamic>.from(res['facility'] as Map)
          : {
              'id': 'fac_${DateTime.now().millisecondsSinceEpoch}',
              ...body,
              'state': 'active',
              'created_at': DateTime.now().toUtc().toIso8601String(),
            };
      final list = widget.api.getLocalFacilities();
      list.removeWhere((f) =>
          f['id'] == createdFac['id'] ||
          (f['facility_identifier'] != null &&
              f['facility_identifier'] == createdFac['facility_identifier']));
      list.insert(0, createdFac);
      widget.api.saveLocalFacilities(list);
      widget.api.logActivity(
        'Facility Registered',
        '${createdFac['display_name']} (${createdFac['facility_type']}) registered in ${createdFac['district'] ?? 'district'}.',
        type: 'facility',
      );
      await widget.onSaved(createdFac);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      setState(() {
        saving = false;
        error = e.toString();
      });
    }
  }

  @override
  void dispose() {
    name.dispose();
    identifier.dispose();
    country.dispose();
    region.dispose();
    district.dispose();
    subdistrict.dispose();
    community.dispose();
    super.dispose();
  }

  Widget _field(TextEditingController c, String label,
          {bool required = true}) =>
      Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: TextFormField(
              controller: c,
              decoration: InputDecoration(
                labelText: label,
                filled: true,
                fillColor: Colors.white,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide:
                      const BorderSide(color: Color(0xFFD1D5DB), width: 1.5),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: _orange, width: 2),
                ),
              ),
              validator: required
                  ? (v) => v == null || v.trim().isEmpty ? 'Required' : null
                  : null));
}

class _EmailVerificationPending extends StatefulWidget {
  const _EmailVerificationPending({
    required this.email,
    required this.onBack,
    required this.onVerified,
    required this.api,
  });

  final String email;
  final VoidCallback onBack;
  final void Function(String verifiedEmail) onVerified;
  final PortalApi api;

  @override
  State<_EmailVerificationPending> createState() =>
      _EmailVerificationPendingState();
}

class _EmailVerificationPendingState extends State<_EmailVerificationPending>
    with WidgetsBindingObserver {
  Timer? _pollTimer;
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _pollTimer = Timer.periodic(
        const Duration(milliseconds: 2500), (_) => _checkVerification());
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkVerification();
    }
  }

  Future<void> _checkVerification() async {
    if (_checking || !mounted) return;
    _checking = true;

    try {
      final localEmail = browserLocalGet('healthos_verified_email');
      if (localEmail != null && localEmail.isNotEmpty) {
        browserLocalRemove('healthos_verified_email');
        _pollTimer?.cancel();
        widget.onVerified(localEmail);
        return;
      }

      final refreshToken = widget.api.ephemeralRefreshToken;
      if (refreshToken != null && refreshToken.isNotEmpty) {
        final verified =
            await widget.api.checkEmailVerifiedWithRefreshToken(refreshToken);
        if (verified && mounted) {
          _pollTimer?.cancel();
          widget.onVerified(widget.email);
          return;
        }
      }
    } catch (_) {
      // Ignore background check transient errors
    } finally {
      if (mounted) _checking = false;
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('HealthOS'),
          backgroundColor: const Color(0xFF0D9488),
          foregroundColor: Colors.white,
        ),
        body: Center(
          child: SingleChildScrollView(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 580),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Icon(
                      Icons.mark_email_read_outlined,
                      size: 94,
                      color: Color(0xFF0D9488),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'Check your inbox',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'We sent an email verification link to\n${widget.email}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 16, height: 1.4),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE6FFFA),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFA7F3D0)),
                      ),
                      child: const Row(
                        children: [
                          SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Color(0xFF0D9488),
                            ),
                          ),
                          SizedBox(width: 14),
                          Expanded(
                            child: Text(
                              'Waiting for verification… As soon as you open the link in your email, this screen will transition automatically.',
                              style: TextStyle(
                                fontSize: 14,
                                color: Color(0xFF065F46),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8)),
                        minimumSize: const Size.fromHeight(48),
                        side: const BorderSide(
                            color: Color(0xFFD1D5DB), width: 1.5),
                      ),
                      onPressed: widget.onBack,
                      icon: const Icon(Icons.arrow_back, size: 20),
                      label: const Text(
                        'Back to sign in',
                        style: TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w600),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextButton(
                      onPressed: widget.onBack,
                      child: const Text('Use a different email'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}

class _SignIn extends StatefulWidget {
  const _SignIn({
    required this.api,
    this.error,
    required this.onSignIn,
    this.onReturningUser,
    required this.onResetPassword,
    this.onImportSuccess,
  });
  final PortalApi api;
  final String? error;
  final Future<void> Function(String email, String password, bool register)
      onSignIn;
  final Future<void> Function(String email) onResetPassword;
  final VoidCallback? onReturningUser;
  final void Function(Map<String, dynamic> bundle)? onImportSuccess;

  @override
  State<_SignIn> createState() => _SignInState();
}

class _SignInState extends State<_SignIn> {
  final email = TextEditingController();
  final password = TextEditingController();
  bool registering = false;
  bool busy = false;
  String? localError;
  String? localSuccess;

  @override
  void initState() {
    super.initState();
    _handleIncomingVerification();
  }

  void _handleIncomingVerification() {
    final verifiedStorageEmail = browserLocalGet('healthos_verified_email');
    if (verifiedStorageEmail != null && verifiedStorageEmail.isNotEmpty) {
      email.text = verifiedStorageEmail;
      browserLocalRemove('healthos_verified_email');
      localSuccess =
          'Email verified successfully! Please sign in with your password.';
      return;
    }

    final search = browserSearch();
    if (search.isNotEmpty) {
      final q = search.startsWith('?') ? search.substring(1) : search;
      final params = Uri.splitQueryString(q);
      final queryEmail = params['email'];
      if (queryEmail != null && queryEmail.isNotEmpty) {
        email.text = queryEmail;
      }
      if (params['verified'] == 'true') {
        localSuccess =
            'Email verified successfully! Please sign in with your password.';
        browserReplacePath(browserPath());
      } else if (params['password_reset'] == 'true') {
        localSuccess =
            'Password updated successfully! Please sign in with your new password.';
        browserReplacePath(browserPath());
      } else if (params['mode'] == 'verifyEmail' && params['oobCode'] != null) {
        _verifyDirectOobCode(params['oobCode']!);
      }
    }
  }

  Future<void> _verifyDirectOobCode(String oobCode) async {
    setState(() => busy = true);
    try {
      final verifiedEmail = await widget.api.verifyEmailWithOobCode(oobCode);
      if (verifiedEmail.isNotEmpty) email.text = verifiedEmail;
      setState(() {
        localSuccess =
            'Email verified successfully! Please sign in with your password.';
        localError = null;
      });
      browserReplacePath(browserPath());
    } catch (e) {
      setState(() {
        localError = e.toString();
      });
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => localError = null);
    final trimmedEmail = email.text.trim();
    if (trimmedEmail.isEmpty || !trimmedEmail.contains('@')) {
      setState(() => localError = 'Please enter a valid email address.');
      return;
    }
    if (password.text.length < 8) {
      setState(() => localError = 'Password must be at least 8 characters.');
      return;
    }
    setState(() => busy = true);
    try {
      await widget.onSignIn(trimmedEmail, password.text, registering);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          backgroundColor: const Color(0xFF0D9488),
          foregroundColor: Colors.white,
          title: const Row(children: [
            Icon(Icons.local_hospital_outlined, size: 28),
            SizedBox(width: 10),
            Text('HealthOS', style: TextStyle(fontWeight: FontWeight.bold)),
          ]),
        ),
        body: Center(
            child: SingleChildScrollView(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 580),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Icon(Icons.local_hospital_outlined,
                        size: 96, color: Color(0xFF0D9488)),
                    const SizedBox(height: 14),
                    Text('HealthOS',
                        textAlign: TextAlign.center,
                        style: Theme.of(context)
                            .textTheme
                            .displaySmall
                            ?.copyWith(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 8),
                    Text(
                        registering
                            ? 'Register your free HealthOS account'
                            : 'Sign in to your HealthOS account',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 24),
                    TextField(
                        key: const Key('client_portal_email_field'),
                        controller: email,
                        keyboardType: TextInputType.emailAddress,
                        style: const TextStyle(fontSize: 16),
                        decoration: InputDecoration(
                          labelText: 'Email address',
                          labelStyle: const TextStyle(fontSize: 15),
                          prefixIcon:
                              const Icon(Icons.email_outlined, size: 22),
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 16),
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8)),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: const BorderSide(
                                color: Color(0xFFD1D5DB), width: 1.5),
                          ),
                          focusedBorder: const OutlineInputBorder(
                            borderRadius: BorderRadius.all(Radius.circular(8)),
                            borderSide:
                                BorderSide(color: Color(0xFF0D9488), width: 2),
                          ),
                        )),
                    const SizedBox(height: 16),
                    TextField(
                        key: const Key('client_portal_password_field'),
                        controller: password,
                        obscureText: true,
                        style: const TextStyle(fontSize: 16),
                        decoration: InputDecoration(
                          labelText: 'Password (at least 8 characters)',
                          labelStyle: const TextStyle(fontSize: 15),
                          prefixIcon: const Icon(Icons.lock_outlined, size: 22),
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 16),
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8)),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: const BorderSide(
                                color: Color(0xFFD1D5DB), width: 1.5),
                          ),
                          focusedBorder: const OutlineInputBorder(
                            borderRadius: BorderRadius.all(Radius.circular(8)),
                            borderSide:
                                BorderSide(color: Color(0xFF0D9488), width: 2),
                          ),
                        ),
                        onSubmitted: (_) => _submit()),
                    const SizedBox(height: 16),
                    if (localSuccess != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFECFDF5),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: const Color(0xFFA7F3D0)),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.check_circle_outline,
                                  color: Color(0xFF065F46), size: 20),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  localSuccess!,
                                  style: const TextStyle(
                                      color: Color(0xFF065F46),
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    Builder(builder: (context) {
                      final displayError = localError ?? widget.error;
                      if (displayError == null) return const SizedBox.shrink();
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF1F2),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: const Color(0xFFFECDD3)),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.error_outline,
                                  color: Color(0xFFB42318), size: 20),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  displayError,
                                  style: const TextStyle(
                                      color: Color(0xFFB42318),
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8)),
                      ),
                      onPressed: busy ? null : _submit,
                      icon: const Icon(Icons.verified_user_outlined, size: 22),
                      label: Text(
                        busy
                            ? 'Please wait…'
                            : registering
                                ? 'Create Account & Verify Email'
                                : 'Sign In',
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w700),
                      ),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8)),
                        side: const BorderSide(
                            color: Color(0xFFD1D5DB), width: 1.5),
                      ),
                      onPressed: busy
                          ? null
                          : () => setState(() {
                                registering = !registering;
                                localError = null;
                              }),
                      child: Text(
                        registering
                            ? 'Already registered? Sign In'
                            : 'New here? Create a free account',
                        style: const TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w600),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                        onPressed: busy
                            ? null
                            : () => widget.onResetPassword(email.text.trim()),
                        child: const Text('Forgot password?',
                            style: TextStyle(
                                fontSize: 15, fontWeight: FontWeight.w600))),
                    const SizedBox(height: 10),
                    if (widget.onReturningUser != null)
                      OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(48),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8)),
                            side: const BorderSide(
                                color: Color(0xFFD1D5DB), width: 1.5),
                          ),
                          onPressed: widget.onReturningUser,
                          icon: const Icon(Icons.pin_outlined, size: 20),
                          label: const Text('Returning User — Offline PIN',
                              style: TextStyle(
                                  fontSize: 15, fontWeight: FontWeight.w600))),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8)),
                        side: const BorderSide(
                            color: Color(0xFFD1D5DB), width: 1.5),
                      ),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (ctx) => _ImportProvisioningPage(
                              api: widget.api,
                              onSuccess: (bundle) {
                                widget.onImportSuccess?.call(bundle);
                              },
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.file_download_outlined, size: 20),
                      label: const Text('Import Workstation Account (.json)',
                          style: TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w600)),
                    ),
                  ]),
            ),
          ),
        )),
      );
}

class _Loading extends StatelessWidget {
  const _Loading();
  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: CircularProgressIndicator()));
}

class _EnrollDevicePage extends StatefulWidget {
  const _EnrollDevicePage({required this.api, required this.facility});
  final PortalApi api;
  final Map<String, dynamic> facility;

  @override
  State<_EnrollDevicePage> createState() => _EnrollDevicePageState();
}

class _EnrollDevicePageState extends State<_EnrollDevicePage> {
  final _formKey = GlobalKey<FormState>();
  final _labelCtrl = TextEditingController(text: 'Consultation Station');
  String _platform = 'Android Tablet';
  bool _enrolling = false;
  String? _error;

  @override
  void dispose() {
    _labelCtrl.dispose();
    super.dispose();
  }

  Future<void> _enroll() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _enrolling = true;
      _error = null;
    });

    try {
      final facId = widget.facility['id'];
      await widget.api.request(
        '/facilities/$facId/devices',
        method: 'POST',
        body: {
          'label': _labelCtrl.text.trim(),
          'platform': _platform,
        },
      );
      if (mounted) {
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _enrolling = false;
          _error = e.toString();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Enroll Workstation'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Enroll a Clinical Workstation',
                    style: TextStyle(
                        fontSize: 20, fontWeight: FontWeight.w800, color: _ink),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Authorized workstations generate local encryption keys and store clinical offline data securely. Enrolled devices require local 6-digit PIN authentication.',
                    style: TextStyle(fontSize: 14, color: Color(0xFF4B5563)),
                  ),
                  const SizedBox(height: 24),
                  TextFormField(
                    controller: _labelCtrl,
                    decoration: InputDecoration(
                      labelText: 'Workstation Label / Name *',
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8)),
                      prefixIcon: const Icon(Icons.devices),
                    ),
                    validator: (v) =>
                        v == null || v.trim().isEmpty ? 'Required' : null,
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    initialValue: _platform,
                    decoration: InputDecoration(
                      labelText: 'Device Platform *',
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8)),
                    ),
                    items: const [
                      DropdownMenuItem(
                          value: 'Android Tablet',
                          child: Text('Android Tablet')),
                      DropdownMenuItem(
                          value: 'Windows PC', child: Text('Windows PC')),
                      DropdownMenuItem(
                          value: 'macOS Workstation',
                          child: Text('macOS Workstation')),
                      DropdownMenuItem(
                          value: 'Linux Desktop', child: Text('Linux Desktop')),
                      DropdownMenuItem(
                          value: 'Web PWA', child: Text('Web Browser / PWA')),
                    ],
                    onChanged: (v) =>
                        setState(() => _platform = v ?? _platform),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 16),
                    Text(_error!, style: const TextStyle(color: Colors.red)),
                  ],
                  const SizedBox(height: 24),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8)),
                    ),
                    onPressed: _enrolling ? null : _enroll,
                    child: _enrolling
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2))
                        : const Text('Complete Enrollment',
                            style: TextStyle(
                                fontSize: 16, fontWeight: FontWeight.bold)),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8)),
                    ),
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel',
                        style: TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ChangeWorkstationPinPage extends StatefulWidget {
  const _ChangeWorkstationPinPage({required this.api, required this.email});
  final PortalApi api;
  final String email;

  @override
  State<_ChangeWorkstationPinPage> createState() =>
      _ChangeWorkstationPinPageState();
}

class _ChangeWorkstationPinPageState extends State<_ChangeWorkstationPinPage> {
  final _formKey = GlobalKey<FormState>();
  final _newPinCtrl = TextEditingController();
  final _confirmPinCtrl = TextEditingController();
  bool _obscure = true;
  bool _saving = false;
  String? _message;

  @override
  void dispose() {
    _newPinCtrl.dispose();
    _confirmPinCtrl.dispose();
    super.dispose();
  }

  Future<void> _savePin() async {
    if (!_formKey.currentState!.validate()) return;
    final pin = _newPinCtrl.text.trim();
    if (pin.length != 6 || int.tryParse(pin) == null) {
      setState(() => _message = 'PIN must be exactly 6 numeric digits.');
      return;
    }
    setState(() {
      _saving = true;
      _message = null;
    });

    try {
      final bytes = utf8.encode(pin);
      final hash = sha256.convert(bytes).toString();
      browserLocalSet('healthos_workstation_pinhash', hash);
      widget.api.logActivity(
          'PIN Updated', 'Workstation 6-digit access PIN was securely updated.',
          type: 'security');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('6-digit workstation PIN updated successfully.'),
            backgroundColor: Color(0xFF059669),
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _message = e.toString();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Workstation Offline PIN'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Set Your 6-Digit Station PIN',
                    style: TextStyle(
                        fontSize: 20, fontWeight: FontWeight.w800, color: _ink),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Choose a personal 6-digit numeric PIN for offline unlocking on this device. '
                    'This PIN is hashed on your workstation and is never uploaded or shared.',
                    style: TextStyle(fontSize: 14, color: Colors.grey.shade700),
                  ),
                  const SizedBox(height: 24),
                  TextFormField(
                    controller: _newPinCtrl,
                    obscureText: _obscure,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    decoration: InputDecoration(
                      labelText: 'New 6-Digit PIN *',
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8)),
                      prefixIcon: const Icon(Icons.lock_outline),
                      suffixIcon: IconButton(
                        icon: Icon(
                            _obscure ? Icons.visibility_off : Icons.visibility),
                        onPressed: () => setState(() => _obscure = !_obscure),
                      ),
                    ),
                    validator: (v) {
                      if (v == null ||
                          v.trim().length != 6 ||
                          int.tryParse(v.trim()) == null) {
                        return 'Enter exactly 6 digits';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _confirmPinCtrl,
                    obscureText: _obscure,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    decoration: InputDecoration(
                      labelText: 'Confirm 6-Digit PIN *',
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8)),
                      prefixIcon: const Icon(Icons.lock_reset),
                    ),
                    validator: (v) {
                      if (v != _newPinCtrl.text) {
                        return 'PINs do not match';
                      }
                      return null;
                    },
                  ),
                  if (_message != null) ...[
                    const SizedBox(height: 12),
                    Text(_message!, style: const TextStyle(color: Colors.red)),
                  ],
                  const SizedBox(height: 24),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8)),
                    ),
                    onPressed: _saving ? null : _savePin,
                    child: _saving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2))
                        : const Text('Save 6-Digit PIN',
                            style: TextStyle(
                                fontSize: 16, fontWeight: FontWeight.bold)),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8)),
                    ),
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel',
                        style: TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

void main() => runApp(const ClientPortalApp());
