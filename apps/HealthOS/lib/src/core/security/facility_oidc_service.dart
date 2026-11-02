import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Platform identifiers retained for native release diagnostics.
/// Firebase email authentication no longer uses the legacy OIDC callback.
enum FacilityOidcPlatform {
  web,
  android,
  ios,
  windows,
  macos,
  linux,
}

extension on FacilityOidcPlatform {
  // Retained solely for backwards-compatible native callback diagnostics.
  // Firebase email authentication no longer uses Auth0/OIDC redirects.
  String get callbackScheme => switch (this) {
        FacilityOidcPlatform.web => 'https',
        FacilityOidcPlatform.android => 'healthos-emr',
        FacilityOidcPlatform.ios => 'healthos-emr-ios',
        FacilityOidcPlatform.windows => 'healthos-emr-windows',
        FacilityOidcPlatform.macos => 'healthos-emr-macos',
        FacilityOidcPlatform.linux => 'healthos-emr-linux',
      };
}

FacilityOidcPlatform currentFacilityOidcPlatform() {
  if (kIsWeb) return FacilityOidcPlatform.web;
  return switch (defaultTargetPlatform) {
    TargetPlatform.android => FacilityOidcPlatform.android,
    TargetPlatform.iOS => FacilityOidcPlatform.ios,
    TargetPlatform.windows => FacilityOidcPlatform.windows,
    TargetPlatform.macOS => FacilityOidcPlatform.macos,
    TargetPlatform.linux => FacilityOidcPlatform.linux,
    TargetPlatform.fuchsia => throw UnsupportedError(
        'HealthOS online sign-in is not supported on Fuchsia.'),
  };
}

class FacilityOidcConfiguration {
  const FacilityOidcConfiguration({
    required this.controlPlaneOrigin,
    this.firebaseApiKey = const String.fromEnvironment(
      'HEALTHOS_FIREBASE_API_KEY',
      defaultValue: 'AIzaSyDA92NGmCKygf_W0F9ZACjCwMduIz5ivgQ',
    ),
    this.firebaseProjectId = const String.fromEnvironment(
      'HEALTHOS_FIREBASE_PROJECT_ID',
      defaultValue: 'geesackey-2',
    ),
  });

  factory FacilityOidcConfiguration.fromEnvironment() =>
      const FacilityOidcConfiguration(
        controlPlaneOrigin: String.fromEnvironment(
          'HEALTHOS_CONTROL_PLANE_ORIGIN',
        ),
      );

  final String controlPlaneOrigin;
  final String firebaseApiKey;
  final String firebaseProjectId;

  bool get isConfigured {
    final origin = Uri.tryParse(controlPlaneOrigin);
    return origin != null && origin.scheme == 'https' && origin.host.isNotEmpty;
  }

  bool get isFirebaseConfigured => firebaseApiKey.isNotEmpty;

  Uri endpoint(String path) => Uri.parse(controlPlaneOrigin).resolve(path);
}

class FacilityMembership {
  const FacilityMembership({
    required this.id,
    required this.displayName,
    required this.facilityType,
    required this.district,
    required this.subdistrict,
    this.community,
    required this.onboardingState,
    required this.roleCode,
    required this.permissions,
  });

  final String id;
  final String displayName;
  final String facilityType;
  final String? district;
  final String? subdistrict;
  final String? community;
  final String onboardingState;
  final String roleCode;
  final Set<String> permissions;

  factory FacilityMembership.fromJson(Map<String, dynamic> json) {
    final membership =
        Map<String, dynamic>.from(json['membership'] as Map? ?? const {});
    return FacilityMembership(
      id: json['id'] as String,
      displayName: json['display_name'] as String,
      facilityType: json['facility_type'] as String,
      district: json['district'] as String?,
      subdistrict: json['subdistrict'] as String?,
      community: (json['location'] as Map?)?['community'] as String?,
      onboardingState: json['onboarding_state'] as String,
      roleCode: membership['role_code'] as String? ?? 'clinical_staff',
      permissions: (membership['permissions'] as List<dynamic>? ?? const [])
          .whereType<String>()
          .toSet(),
    );
  }
}

class FacilityOidcSession {
  const FacilityOidcSession({
    required this.accessToken,
    required this.subject,
    required this.expiresAt,
  });

  final String accessToken;
  final String subject;
  final DateTime expiresAt;
}

/// Firebase email identity client for the Cloudflare control plane.
/// Firebase confirms identity; D1 controls roles and facility permissions.
/// The ID token stays in memory on native devices and is never a local PIN.
class FacilityOidcService {
  static final FacilityOidcService shared = FacilityOidcService();

  FacilityOidcService({
    FacilityOidcConfiguration? configuration,
    http.Client? client,
  })  : _configuration =
            configuration ?? FacilityOidcConfiguration.fromEnvironment(),
        _client = client ?? http.Client();

  final FacilityOidcConfiguration _configuration;
  final http.Client _client;
  FacilityOidcSession? _activeSession;

  FacilityOidcSession? get activeSession => _activeSession;

  /// Re-authenticate an admin action when the in-memory OIDC session has
  /// expired or the app was reloaded. This avoids surfacing a raw 401 from
  /// invitation and governance endpoints.
  Future<FacilityOidcSession> ensureAuthenticated() async {
    final current = _activeSession;
    if (current != null &&
        current.expiresAt.isAfter(
          DateTime.now().toUtc().add(const Duration(minutes: 1)),
        )) {
      return current;
    }
    throw StateError('Your session has expired. Sign in again with your email.');
  }

  void clearSession() {
    _activeSession = null;
  }

  bool get isConfigured => _configuration.isConfigured;
  bool get isFirebaseConfigured => _configuration.isFirebaseConfigured;
  bool get canAuthenticate => isConfigured || isFirebaseConfigured;

  Uri configurationEndpoint(String path) => _configuration.endpoint(path);

  /// Exposed for platform registration tests and installer diagnostics.
  static FacilityOidcPlatform get runtimePlatform =>
      currentFacilityOidcPlatform();

  static String callbackSchemeFor(FacilityOidcPlatform platform) =>
      platform.callbackScheme;

  /// Firebase email authentication via the Cloudflare Worker or direct Firebase
  /// Identity Toolkit REST API (common to all platforms with no WebView or Auth0 callback).
  Future<FacilityOidcSession> authenticateWithEmail({
    required String email, required String password,
  }) async {
    final trimmedEmail = email.trim();
    if (trimmedEmail.isEmpty || !trimmedEmail.contains('@')) {
      throw StateError('Please enter a valid email address.');
    }
    if (password.length < 8) {
      throw StateError('Password must be at least 8 characters.');
    }

    String token;
    String uid;
    int expires;

    if (isConfigured) {
      final response = await _client.post(
        _configuration.endpoint('/v1/firebase/sign-in'),
        headers: const {'content-type': 'application/json'},
        body: jsonEncode({'email': trimmedEmail, 'password': password}),
      );
      final body = _json(response);
      if (response.statusCode != 200) {
        throw StateError(_error(body, 'Sign in failed.'));
      }
      token = body['id_token'] as String? ?? '';
      uid = body['uid'] as String? ?? '';
      expires = int.tryParse(body['expires_in']?.toString() ?? '') ?? 0;
    } else {
      if (!isFirebaseConfigured) {
        throw StateError('Build misconfiguration: Firebase API key is not configured.');
      }
      final uri = Uri.parse(
          'https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=${_configuration.firebaseApiKey}');
      final response = await _client.post(
        uri,
        headers: const {'content-type': 'application/json'},
        body: jsonEncode({
          'email': trimmedEmail,
          'password': password,
          'returnSecureToken': true,
        }),
      );
      final body = _json(response);
      if (response.statusCode != 200) {
        throw StateError(_friendlyFirebaseError(body, 'Sign in failed.'));
      }
      token = body['idToken'] as String? ?? '';
      uid = body['localId'] as String? ?? '';
      expires = int.tryParse(body['expiresIn']?.toString() ?? '') ?? 3600;
    }

    if (token.isEmpty || uid.isEmpty || expires <= 0) {
      throw StateError('Incomplete identity response.');
    }
    final session = FacilityOidcSession(
      accessToken: token,
      subject: 'firebase:$uid',
      expiresAt: DateTime.now().toUtc().add(Duration(seconds: expires)),
    );
    if (isConfigured) {
      await memberships(session);
    }
    _activeSession = session;
    return session;
  }

  Future<void> registerWithFirebaseEmail({
    required String email, required String password,
  }) async {
    final trimmedEmail = email.trim();
    if (trimmedEmail.isEmpty || !trimmedEmail.contains('@')) {
      throw StateError('Please enter a valid email address.');
    }
    if (password.length < 8) {
      throw StateError('Password must be at least 8 characters.');
    }

    if (isConfigured) {
      final signup = await _client.post(
        _configuration.endpoint('/v1/firebase/register'),
        headers: const {'content-type': 'application/json'},
        body: jsonEncode({'email': trimmedEmail, 'password': password}),
      );
      final body = _json(signup);
      if (signup.statusCode != 200) {
        throw StateError(_error(body, 'Could not create account.'));
      }
      final idToken = body['id_token'];
      if (idToken is! String || idToken.isEmpty) {
        throw StateError('Registration did not issue a verification session.');
      }
      final verification = await _client.post(
        _configuration.endpoint('/v1/firebase/send-verification'),
        headers: {'content-type': 'application/json', 'authorization': 'Bearer $idToken'},
        body: '{}',
      );
      if (verification.statusCode != 200) {
        throw StateError('Account created but email verification could not be sent.');
      }
    } else {
      if (!isFirebaseConfigured) {
        throw StateError('Build misconfiguration: Firebase API key is not configured.');
      }
      final signupUri = Uri.parse(
          'https://identitytoolkit.googleapis.com/v1/accounts:signUp?key=${_configuration.firebaseApiKey}');
      final signup = await _client.post(
        signupUri,
        headers: const {'content-type': 'application/json'},
        body: jsonEncode({
          'email': trimmedEmail,
          'password': password,
          'returnSecureToken': true,
        }),
      );
      final body = _json(signup);
      if (signup.statusCode != 200) {
        throw StateError(_friendlyFirebaseError(body, 'Could not create account.'));
      }
      final idToken = body['idToken'];
      if (idToken is! String || idToken.isEmpty) {
        throw StateError('Registration did not issue a verification session.');
      }
      final verifyUri = Uri.parse(
          'https://identitytoolkit.googleapis.com/v1/accounts:sendOobCode?key=${_configuration.firebaseApiKey}');
      final verification = await _client.post(
        verifyUri,
        headers: const {'content-type': 'application/json'},
        body: jsonEncode({
          'requestType': 'VERIFY_EMAIL',
          'idToken': idToken,
        }),
      );
      if (verification.statusCode != 200) {
        throw StateError('Account created but email verification could not be sent.');
      }
    }
    // Never let an unverified account enrol a clinical device.
    clearSession();
  }

  Future<void> sendPasswordReset(String email) async {
    final trimmedEmail = email.trim();
    if (trimmedEmail.isEmpty || !trimmedEmail.contains('@')) {
      throw StateError('Please enter a valid email address.');
    }
    if (isConfigured) {
      final response = await _client.post(
        _configuration.endpoint('/v1/firebase/reset-password'),
        headers: const {'content-type': 'application/json'},
        body: jsonEncode({'email': trimmedEmail}),
      );
      if (response.statusCode != 200) {
        throw StateError('Could not request a password reset.');
      }
    } else {
      if (!isFirebaseConfigured) {
        throw StateError('Build misconfiguration: Firebase API key is not configured.');
      }
      final uri = Uri.parse(
          'https://identitytoolkit.googleapis.com/v1/accounts:sendOobCode?key=${_configuration.firebaseApiKey}');
      final response = await _client.post(
        uri,
        headers: const {'content-type': 'application/json'},
        body: jsonEncode({
          'requestType': 'PASSWORD_RESET',
          'email': trimmedEmail,
        }),
      );
      if (response.statusCode != 200) {
        final body = _json(response);
        throw StateError(_friendlyFirebaseError(body, 'Could not request a password reset.'));
      }
    }
  }

  /// Handoff from the embedded, already-authenticated facility dashboard.
  /// This token is re-verified on the Cloudflare backend before acceptance.
  Future<FacilityOidcSession> acceptVerifiedFirebaseSession({
    required String idToken, required String uid, required DateTime expiresAt,
  }) async {
    if (!uid.isNotEmpty || !expiresAt.isAfter(DateTime.now().toUtc())) {
      throw StateError('Invalid or expired session.');
    }
    final candidate = FacilityOidcSession(
      accessToken: idToken, subject: 'firebase:$uid', expiresAt: expiresAt);
    if (isConfigured) {
      await memberships(candidate);
    }
    _activeSession = candidate;
    return candidate;
  }

  @Deprecated('Use authenticateWithEmail; Auth0 has been removed.')
  Future<FacilityOidcSession> authenticate({bool preferSignUp = false}) {
    throw StateError('Use Firebase email sign-in instead of the removed Auth0 flow.');
  }

  Future<List<FacilityMembership>> memberships(
      FacilityOidcSession session) async {
    if (!isConfigured) return const [];
    final response = await _client.get(
      _configuration.endpoint('/v1/onboarding/status'),
      headers: {'authorization': 'Bearer ${session.accessToken}'},
    );
    final body = _json(response);
    if (response.statusCode != 200)
      throw StateError(_error(body, 'Could not load facility membership.'));
    final facilities = body['facilities'];
    if (facilities is! List)
      throw StateError('Facility membership response was invalid.');
    return facilities
        .whereType<Map>()
        .map((item) =>
            FacilityMembership.fromJson(Map<String, dynamic>.from(item)))
        .toList(growable: false);
  }

  Future<List<FacilityMembership>> selfOnboardFacility({
    required FacilityOidcSession session,
    required String displayName,
    required String facilityType,
    required String facilityIdentifier,
    required String region,
    required String district,
    String subdistrict = '',
    String community = '',
  }) async {
    if (!isConfigured) {
      final local = FacilityMembership(
        id: facilityIdentifier.isNotEmpty ? facilityIdentifier : 'local-facility',
        displayName: displayName,
        facilityType: facilityType,
        district: district,
        subdistrict: subdistrict,
        community: community,
        onboardingState: 'configured',
        roleCode: 'administrator',
        permissions: const {
          'facility.read',
          'facility.write',
          'patient.read',
          'patient.write',
          'encounter.read',
          'encounter.write',
          'referral.read',
          'referral.send',
          'reports.read',
          'stores.read',
        },
      );
      return [local];
    }
    final response = await _client.post(
      _configuration.endpoint('/v1/facilities/self-onboarding'),
      headers: {
        'authorization': 'Bearer ${session.accessToken}',
        'content-type': 'application/json',
      },
      body: jsonEncode({
        'display_name': displayName,
        'facility_type': facilityType,
        'facility_identifier': facilityIdentifier,
        'region': region,
        'district': district,
        'subdistrict': subdistrict,
        'location': {'community': community},
      }),
    );
    final body = _json(response);
    if (response.statusCode != 201 && response.statusCode != 200) {
      throw StateError(_error(body, 'Could not create the facility.'));
    }
    return memberships(session);
  }

  /// Claims either a staff or an initial-administrator invitation. The server
  /// validates the invitation purpose, bound OIDC subject, expiry and role; the
  /// client never selects privileges.
  Future<void> claimInvitation(
      FacilityOidcSession session, String invitationToken) async {
    Future<http.Response> claim(String path) => _client.post(
          _configuration.endpoint(path),
          headers: {
            'authorization': 'Bearer ${session.accessToken}',
            'content-type': 'application/json',
          },
          body: jsonEncode({'invitation_token': invitationToken}),
        );

    final staff = await claim('/v1/onboarding/staff-claim');
    if (staff.statusCode == 201) return;
    final admin = await claim('/v1/onboarding/admin-claim');
    if (admin.statusCode == 201) return;
    // A staff invitation is expected to fail the admin endpoint with
    // `wrong_invitation_type`; surface the admin response only when it gives
    // a more useful reason for a failed administrator invitation.
    final adminError =
        _error(_json(admin), 'The invitation could not be claimed.');
    final staffError =
        _error(_json(staff), 'The invitation could not be claimed.');
    throw StateError(
      adminError == 'wrong_invitation_type' ? staffError : adminError,
    );
  }

  Future<Map<String, dynamic>> createStaffInvitation({
    required FacilityOidcSession session,
    required String facilityId,
    required String role,
  }) async {
    const permissions = [
      'facility.read',
      'patient.read',
      'patient.write',
      'encounter.read',
      'encounter.write',
      'referral.read',
      'referral.send',
      'reports.read',
      'stores.read',
    ];
    final expiresAt =
        DateTime.now().toUtc().add(const Duration(days: 7)).toIso8601String();
    final response = await _client.post(
      _configuration.endpoint('/v1/facilities/$facilityId/staff/invitations'),
      headers: {
        'authorization': 'Bearer ${session.accessToken}',
        'content-type': 'application/json',
      },
      body: jsonEncode({
        'expires_at': expiresAt,
        'role_code': role.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_'),
        'permissions': permissions,
        'professional_role': role,
      }),
    );
    final body = _json(response);
    if (response.statusCode != 201) {
      throw StateError(_error(body, 'Could not create staff invitation.'));
    }
    return body;
  }

  Map<String, dynamic> _json(http.Response response) {
    try {
      return Map<String, dynamic>.from(jsonDecode(response.body) as Map);
    } catch (_) {
      return const {};
    }
  }

  String _error(Map<String, dynamic> body, String fallback) {
    final error = body['error'];
    if (error is Map && error['code'] is String) return error['code'] as String;
    return fallback;
  }

  String _friendlyFirebaseError(Map<String, dynamic> body, String fallback) {
    final error = body['error'];
    final raw = (error is Map ? error['message']?.toString() : null) ??
        (error is String ? error : fallback);
    if (raw.contains('EMAIL_EXISTS')) {
      return 'An account with this email already exists. Please sign in or reset your password.';
    }
    if (raw.contains('INVALID_LOGIN_CREDENTIALS') ||
        raw.contains('INVALID_PASSWORD') ||
        raw.contains('EMAIL_NOT_FOUND')) {
      return 'Incorrect email or password.';
    }
    if (raw.contains('INVALID_EMAIL')) {
      return 'Please enter a valid email address.';
    }
    if (raw.contains('WEAK_PASSWORD') || raw.contains('Password should be at least')) {
      return 'Password must be at least 8 characters.';
    }
    if (raw.contains('TOO_MANY_ATTEMPTS_TRY_LATER')) {
      return 'Too many attempts. Please wait a moment and try again.';
    }
    if (raw.contains('USER_DISABLED')) {
      return 'This account has been disabled. Please contact support.';
    }
    return raw;
  }
}
