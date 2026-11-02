import 'dart:convert';
import 'package:http/http.dart' as http;

/// Result of an online authentication or registration against a facility cloud backend.
class FacilityCloudAuthResult {
  final String userId;
  final String facilityId;
  final String username;
  final String displayName;
  final String role;
  final List<String> permissions;
  final String facilityName;
  final String facilityType;
  final String district;
  final String community;
  final List<String> capabilities;
  final String token;
  final String salt;
  final String keyCipher;

  const FacilityCloudAuthResult({
    required this.userId,
    required this.facilityId,
    required this.username,
    required this.displayName,
    required this.role,
    required this.permissions,
    required this.facilityName,
    required this.facilityType,
    required this.district,
    required this.community,
    required this.capabilities,
    required this.token,
    required this.salt,
    required this.keyCipher,
  });

  factory FacilityCloudAuthResult.fromJson(Map<String, dynamic> json) {
    final user = Map<String, dynamic>.from(json['user'] as Map? ?? {});
    final facility = Map<String, dynamic>.from(json['facility'] as Map? ?? {});
    final keyMat = Map<String, dynamic>.from(json['facility_key_material'] as Map? ?? {});
    final caps = (facility['capabilities'] as List<dynamic>? ?? []).map((e) => e.toString()).toList();
    final perms = (user['permissions'] as List<dynamic>? ?? []).map((e) => e.toString()).toList();

    return FacilityCloudAuthResult(
      userId: user['id'] as String? ?? '',
      facilityId: user['facility_id'] as String? ?? facility['id'] as String? ?? '',
      username: user['username'] as String? ?? '',
      displayName: user['display_name'] as String? ?? user['displayName'] as String? ?? '',
      role: user['role'] as String? ?? 'Community Health Officer (CHO)',
      permissions: perms,
      facilityName: facility['name'] as String? ?? facility['display_name'] as String? ?? 'Frontline Facility',
      facilityType: facility['type'] as String? ?? facility['facility_type'] as String? ?? 'CHPS_COMPOUND',
      district: facility['district'] as String? ?? '',
      community: facility['community'] as String? ?? facility['subdistrict'] as String? ?? '',
      capabilities: caps,
      token: json['token'] as String? ?? '',
      salt: keyMat['salt'] as String? ?? '',
      keyCipher: keyMat['key_cipher'] as String? ?? '',
    );
  }
}

/// Service for authenticating frontline health workers against the facility cloud backend.
///
/// On first-ever application launch, the worker authenticates online.
/// The service retrieves the bound facility identity, staff profile, and cryptographic
/// facility key derivation parameters, persisting them for offline frontline operation.
class FacilityCloudAuthService {
  static const String defaultCloudUrl = 'https://healthos-api.geesackey.workers.dev';

  final http.Client _client;

  FacilityCloudAuthService({http.Client? client}) : _client = client ?? http.Client();

  /// Normalizes base URL so that trailing slashes are removed.
  static String normalizeUrl(String url) {
    var u = url.trim();
    if (u.endsWith('/')) {
      u = u.substring(0, u.length - 1);
    }
    if (!u.startsWith('http://') && !u.startsWith('https://')) {
      u = 'https://$u';
    }
    return u;
  }

  /// Sets up a new facility online and creates its initial Administrator account.
  Future<FacilityCloudAuthResult> setupFacility({
    required String serverUrl,
    required String facilityId,
    required String facilityName,
    required String facilityType,
    required String district,
    required String community,
    required String adminUsername,
    required String adminPin,
    required String adminDisplayName,
    String adminRole = 'Facility In-Charge / Administrator',
    List<String>? capabilities,
  }) async {
    final base = normalizeUrl(serverUrl);
    final uri = Uri.parse('$base/v1/facilities/setup');
    final response = await _client.post(
      uri,
      headers: {'content-type': 'application/json'},
      body: jsonEncode({
        'facility_id': facilityId,
        'facility_name': facilityName,
        'facility_type': facilityType,
        'district': district,
        'community': community,
        'admin_username': adminUsername,
        'admin_pin': adminPin,
        'admin_display_name': adminDisplayName,
        'admin_role': adminRole,
        if (capabilities != null) 'capabilities': capabilities,
      }),
    ).timeout(const Duration(seconds: 15));

    if (response.statusCode == 201) {
      final map = jsonDecode(response.body) as Map<String, dynamic>;
      return FacilityCloudAuthResult.fromJson(map);
    } else {
      throw StateError(_parseError(response.body));
    }
  }

  /// Authenticates an existing facility staff member online.
  Future<FacilityCloudAuthResult> login({
    required String serverUrl,
    required String username,
    required String pin,
    String? facilityId,
  }) async {
    final base = normalizeUrl(serverUrl);
    final uri = Uri.parse('$base/v1/auth/login');
    final response = await _client.post(
      uri,
      headers: {'content-type': 'application/json'},
      body: jsonEncode({
        'username': username,
        'pin': pin,
        if (facilityId != null && facilityId.isNotEmpty) 'facility_id': facilityId,
      }),
    ).timeout(const Duration(seconds: 15));

    if (response.statusCode == 200) {
      final map = jsonDecode(response.body) as Map<String, dynamic>;
      return FacilityCloudAuthResult.fromJson(map);
    } else {
      throw StateError(_parseError(response.body));
    }
  }

  /// Registers a new staff account bound to a facility online.
  Future<FacilityCloudAuthResult> register({
    required String serverUrl,
    required String facilityId,
    required String username,
    required String pin,
    required String displayName,
    required String role,
    List<String>? permissions,
  }) async {
    final base = normalizeUrl(serverUrl);
    final uri = Uri.parse('$base/v1/auth/register');
    final response = await _client.post(
      uri,
      headers: {'content-type': 'application/json'},
      body: jsonEncode({
        'facility_id': facilityId,
        'username': username,
        'pin': pin,
        'display_name': displayName,
        'role': role,
        if (permissions != null) 'permissions': permissions,
      }),
    ).timeout(const Duration(seconds: 15));

    if (response.statusCode == 201) {
      final map = jsonDecode(response.body) as Map<String, dynamic>;
      return FacilityCloudAuthResult.fromJson(map);
    } else {
      throw StateError(_parseError(response.body));
    }
  }

  static String _parseError(String body) {
    try {
      final map = jsonDecode(body) as Map<String, dynamic>;
      final err = map['error'];
      if (err is Map) {
        return err['message']?.toString() ?? err['code']?.toString() ?? 'Authentication failed';
      }
      return map['message']?.toString() ?? 'Authentication failed';
    } catch (_) {
      return 'Server error ($body)';
    }
  }
}

